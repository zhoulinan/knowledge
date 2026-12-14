param(
  [string]$Root = 'C:\workspace',
  [switch]$SkipOrca,
  [switch]$Json
)

$ErrorActionPreference = 'Stop'
$issues = New-Object System.Collections.Generic.List[string]
$warnings = New-Object System.Collections.Generic.List[string]
$ok = New-Object System.Collections.Generic.List[string]

function Test-PathOrIssue($path, $label) {
  if (Test-Path -LiteralPath $path) { $ok.Add("$label ok") } else { $issues.Add("$label missing: $path") }
}

function Check-GitRepo($repoPath, $label) {
  if (-not (Test-Path -LiteralPath "$repoPath\.git")) {
    $issues.Add("git repo missing: $repoPath")
    return
  }
  $ok.Add("git repo ok: $repoPath")
  $dirty = git -C $repoPath status --short
  if ($dirty) {
    $count = ($dirty | Measure-Object).Count
    $warnings.Add("git uncommitted changes ($count) in $label ($repoPath)")
  }
  $remotes = git -C $repoPath remote
  if (-not $remotes) {
    $warnings.Add("git remote not configured in $label ($repoPath)")
  }
}

# 1. Core top-level & knowledge PARA structure
Test-PathOrIssue "$Root\AGENTS.md" 'root AGENTS.md'
foreach ($d in @('knowledge', 'projects', 'archive')) {
  Test-PathOrIssue "$Root\$d" $d
}
foreach ($kd in @('00_收件箱', '01_项目', '02_领域', '03_资源', '04_归档', '05_资产', '06_地图', '07_输出', '90_引擎', '99_模板')) {
  Test-PathOrIssue "$Root\knowledge\$kd" "knowledge\$kd"
}

# 2. Knowledge Git repo & key brain files
Check-GitRepo "$Root\knowledge" 'knowledge'
foreach ($kf in @('00_收件箱\收件箱.md', '01_项目\projects.yaml', '05_资产\校准账本.md', '05_资产\已排除清单.md', '06_地图\索引.md', '06_地图\运行总图.md')) {
  Test-PathOrIssue "$Root\knowledge\$kf" "brain file $kf"
}

# 3. Registered projects
$projectsYaml = "$Root\knowledge\01_项目\projects.yaml"
if (Test-Path -LiteralPath $projectsYaml) {
  $content = Get-Content -Raw -Encoding UTF8 $projectsYaml
  $repoMatches = [regex]::Matches($content, '(?m)^\s*repo:\s*(.+)$')
  foreach ($m in $repoMatches) {
    $repoPath = $m.Groups[1].Value.Trim()
    Test-PathOrIssue $repoPath "registered repo $repoPath"
    Check-GitRepo $repoPath (Split-Path -Leaf $repoPath)
    foreach ($need in @('AGENTS.md', 'orca.yaml', 'docs\specs', 'tools')) {
      Test-PathOrIssue (Join-Path $repoPath $need) "project file $need"
    }
  }
}

# 4. Index check
$idxCheck = "$Root\knowledge\90_引擎\index-check.ps1"
if (Test-Path -LiteralPath $idxCheck) {
  $vOut = & powershell -ExecutionPolicy Bypass -File $idxCheck -Root $Root 2>&1
  if ($LASTEXITCODE -eq 0) { $ok.Add("knowledge index ok") } else { $issues.Add("knowledge index check failed: $vOut") }
}

# 4.5 知识代谢三查（观局内环落地检查）
$engDir = "$Root\knowledge\02_领域\工程规范"
foreach ($pf in @('task-flow.md', 'single-track-boundary.md', 'worktree-policy.md', 'growth-policy.md', 'lane-split.md', 'audit-policy.md', '复盘分类与处置.md')) {
  Test-PathOrIssue (Join-Path $engDir $pf) "规则文档 $pf"
}
$ledger = "$Root\knowledge\05_资产\校准账本.md"
if (Test-Path -LiteralPath $ledger) {
  $ledgerRows = (Select-String -LiteralPath $ledger -Pattern '^\| 20' -Encoding UTF8 | Measure-Object).Count
  if ($ledgerRows -ge 1) { $ok.Add("知识代谢: 校准账本有 $ledgerRows 条复盘回写") } else { $warnings.Add("知识代谢停滞: 校准账本无复盘回写行") }
} else {
  $issues.Add("校准账本 missing: $ledger")
}
$domainFiles = (Get-ChildItem -LiteralPath "$Root\knowledge\02_领域" -Recurse -File -ErrorAction SilentlyContinue | Where-Object { $_.Extension -in '.md','.yaml','.json' } | Measure-Object).Count
if ($domainFiles -ge 4) { $ok.Add("知识代谢: 02_领域有 $domainFiles 个知识条目") } else { $warnings.Add("知识代谢停滞: 02_领域知识条目仅 $domainFiles 个（<4）") }

# 5. Orca 3-way sync
$orcaSync = "$Root\knowledge\90_引擎\orca-sync.ps1"
if (-not $SkipOrca -and (Test-Path -LiteralPath $orcaSync)) {
  try {
    $syncRaw = & powershell -ExecutionPolicy Bypass -File $orcaSync -Root $Root -Json 2>&1
    $syncObj = ($syncRaw | Out-String) | ConvertFrom-Json
    if ($syncObj.error) {
      $warnings.Add("orca-sync skipped: $($syncObj.error)")
    } else {
      foreach ($s in $syncObj.synced) { $ok.Add("orca: $s") }
      foreach ($w in $syncObj.warnings) { $warnings.Add("orca: $w") }
      foreach ($d in $syncObj.drifts) { $warnings.Add("orca drift: $d") }
    }
  } catch {
    $warnings.Add("orca-sync failed: $($_.Exception.Message)")
  }
}

if ($Json) {
  [pscustomobject]@{
    ok = $ok.ToArray()
    warnings = $warnings.ToArray()
    issues = $issues.ToArray()
    pass = ($issues.Count -eq 0)
  } | ConvertTo-Json -Depth 4
} else {
  $ok | ForEach-Object { "  v $_" }
  $warnings | ForEach-Object { "  ! $_" }
  $issues | ForEach-Object { "  x $_" }
  if ($issues.Count -eq 0) {
    "结论：观局大脑体检通过（告警 $($warnings.Count) 项）"
  } else {
    "结论：观局大脑体检失败（阻断 $($issues.Count) 项，告警 $($warnings.Count) 项）"
  }
}

if ($issues.Count -gt 0) { exit 1 }
