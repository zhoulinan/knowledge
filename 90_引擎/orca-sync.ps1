param(
  [string]$Root = 'C:\workspace',
  [string]$Out = 'C:\workspace\knowledge\07_输出\巡检报告\orca-sync-report.md',
  [switch]$Json
)

$ErrorActionPreference = 'Stop'
$utf8NoBom = New-Object System.Text.UTF8Encoding($false)

function Norm-Path([string]$p) {
  if ([string]::IsNullOrWhiteSpace($p)) { return '' }
  return ($p.Trim() -replace '\\', '/').TrimEnd('/').ToLowerInvariant()
}

$orcaCmd = if ($env:ORCA_CLI_COMMAND) { $env:ORCA_CLI_COMMAND } else { 'C:\Users\Administrator\AppData\Local\Programs\orca\resources\bin\orca.exe' }
if (-not (Test-Path -LiteralPath $orcaCmd)) {
  $msg = "Orca CLI not found: $orcaCmd"
  if ($Json) { [pscustomobject]@{ ok = $false; error = $msg } | ConvertTo-Json -Depth 4 } else { Write-Output "  ! $msg" }
  exit 1
}

function Invoke-OrcaJson([string[]]$ArgsList) {
  # PS 5.1 decodes native stdout via [Console]::OutputEncoding (GBK on zh-CN),
  # which corrupts orca's UTF-8 JSON. Force UTF-8 decoding for native output.
  $prevEnc = [Console]::OutputEncoding
  [Console]::OutputEncoding = [System.Text.Encoding]::UTF8
  try {
    $raw = & $orcaCmd @ArgsList 2>&1
  } finally {
    [Console]::OutputEncoding = $prevEnc
  }
  if ($LASTEXITCODE -ne 0) { throw "orca $($ArgsList -join ' ') failed: $raw" }
  $parsed = ($raw | Out-String) | ConvertFrom-Json
  if (-not $parsed.ok) { throw "orca $($ArgsList -join ' ') returned ok=false" }
  return $parsed.result
}

$drifts = New-Object System.Collections.Generic.List[string]
$warnings = New-Object System.Collections.Generic.List[string]
$synced = New-Object System.Collections.Generic.List[string]

try {
  $orcaRepos = (Invoke-OrcaJson @('repo', 'list', '--json')).repos
  $orcaWorktrees = (Invoke-OrcaJson @('worktree', 'list', '--limit', '1000', '--json')).worktrees
  $orcaBots = (Invoke-OrcaJson @('bot', 'list', '--json')).bots
  $orcaAuto = Invoke-OrcaJson @('automations', 'list', '--json')
} catch {
  $msg = "Orca unreachable or error: $($_.Exception.Message)"
  if ($Json) { [pscustomobject]@{ ok = $false; error = $msg } | ConvertTo-Json -Depth 4 } else { Write-Output "  ! $msg" }
  exit 1
}

# 1. Parse knowledge/01_项目/projects.yaml
$projectsYaml = Join-Path $Root 'knowledge\01_项目\projects.yaml'
$regProjects = @()
$cur = $null
foreach ($line in (Get-Content -Encoding UTF8 $projectsYaml)) {
  if ($line -match '^\s*-\s*id:\s*(.+)$') {
    if ($cur) { $regProjects += [pscustomobject]$cur }
    $cur = @{ id = $Matches[1].Trim(); name = ''; repo = ''; worktreeBase = ''; defaultBase = 'main' }
  } elseif ($cur -and $line -match '^\s*(name|repo|worktreeBase|defaultBase):\s*(.+)$') {
    $cur[$Matches[1]] = $Matches[2].Trim()
  }
}
if ($cur) { $regProjects += [pscustomobject]$cur }

# 2. Reconcile projects & Git worktrees vs Orca
foreach ($p in $regProjects) {
  $normRepo = Norm-Path $p.repo
  $normWtBase = Norm-Path $p.worktreeBase
  $matchRepo = $orcaRepos | Where-Object { (Norm-Path $_.path) -eq $normRepo } | Select-Object -First 1

  if (-not $matchRepo) {
    $drifts.Add("项目 $($p.name) ($($p.repo)) 未在 Orca 中注册")
    continue
  }

  $orcaWtBase = Norm-Path $matchRepo.worktreeBasePath
  if ([string]::IsNullOrWhiteSpace($orcaWtBase)) {
    $drifts.Add("项目 $($p.name) 在 Orca 中缺少 worktreeBasePath（期望：$($p.worktreeBase)）")
  } elseif ($orcaWtBase -ne $normWtBase) {
    $drifts.Add("项目 $($p.name) Orca worktreeBasePath 漂移：实际 $($matchRepo.worktreeBasePath) != 期望 $($p.worktreeBase)")
  } else {
    $synced.Add("项目 $($p.name) repo 与 worktreeBasePath 一致")
  }

  if (Test-Path -LiteralPath (Join-Path $p.repo '.git')) {
    $wtLines = git -C $p.repo worktree list --porcelain
    $wtPaths = $wtLines | Where-Object { $_ -match '^worktree\s+(.+)$' } | ForEach-Object { $Matches[1].Trim() }
    foreach ($wtp in $wtPaths) {
      $nwtp = Norm-Path $wtp
      if ($nwtp -eq $normRepo) { continue }
      if (-not $nwtp.StartsWith($normWtBase + '/')) {
        $drifts.Add("项目 $($p.name) 存在越界 Worktree：$wtp（未落入 $($p.worktreeBase)）")
      }
    }
  }
}

# 3. Check Orca worktree errors
foreach ($wt in $orcaWorktrees) {
  if ($wt.firstAgentMessageRenameError) {
    $warnings.Add("Worktree $($wt.displayName) Agent 报错：$($wt.firstAgentMessageRenameError.Split("`n")[0])")
  }
  if ($wt.removalError) {
    $warnings.Add("Worktree $($wt.displayName) 清理受阻：$($wt.removalError)")
  }
}

# 4. Report Orca Bots & Automations directly (Single Source of Truth)
$synced.Add("Orca 在线 Bot：$($orcaBots.Count) 个（$((($orcaBots | ForEach-Object { "$($_.name):$($_.agent)" }) -join ', '))）")

$autoMap = @{}
foreach ($a in $orcaAuto.automations) { $autoMap[$a.id] = $a }
foreach ($item in $orcaAuto.items) {
  $a = $autoMap[$item.automationId]
  $aName = if ($a) { $a.name } else { $item.automationId }
  $st = $item.usageSummary.lastRunStatus
  if ($st -and $st -ne 'completed') {
    $warnings.Add("自动化 '$aName' 最近运行状态异常：$st")
  } else {
    $synced.Add("自动化 '$aName' 运行正常 ($st)")
  }
}

$now = Get-Date -Format 'yyyy-MM-dd HH:mm:ss'
$report = @(
  '# Orca ↔ Git ↔ 观局大脑 三方对账报告',
  '',
  "- 生成时间：$now",
  "- 一致项：$($synced.Count)",
  "- 漂移项：$($drifts.Count)",
  "- 告警项：$($warnings.Count)",
  ''
)
$report += '## 漂移项（需修正）'
if ($drifts.Count -eq 0) { $report += '- 无' } else { $drifts | ForEach-Object { $report += "- $_" } }
$report += ''
$report += '## 告警项（需关注）'
if ($warnings.Count -eq 0) { $report += '- 无' } else { $warnings | ForEach-Object { $report += "- $_" } }
$report += ''
$report += '## 运行态快照（Orca 为唯一事实源）'
$synced | ForEach-Object { $report += "- $_" }

$outDir = Split-Path -Parent $Out
if ($outDir -and -not (Test-Path -LiteralPath $outDir)) { New-Item -ItemType Directory -Force -Path $outDir | Out-Null }
[System.IO.File]::WriteAllLines($Out, $report, $utf8NoBom)

if ($Json) {
  [pscustomobject]@{
    ok = ($drifts.Count -eq 0)
    synced = $synced.ToArray()
    drifts = $drifts.ToArray()
    warnings = $warnings.ToArray()
    report = $Out
  } | ConvertTo-Json -Depth 4
} else {
  $synced | ForEach-Object { "  v $_" }
  $warnings | ForEach-Object { "  ! $_" }
  $drifts | ForEach-Object { "  x $_" }
  Write-Output "报告已写入：$Out"
}
if ($drifts.Count -gt 0) { exit 1 }
