param(
  [string]$Root = 'C:\workspace',
  [string]$Out = 'C:\workspace\knowledge\07_输出\巡检报告\template-drift.md'
)
$ErrorActionPreference = 'Stop'
$utf8NoBom = New-Object System.Text.UTF8Encoding($false)
$lines = @('# 项目规范基线检查报告', '', "- 生成时间：$(Get-Date -Format 'yyyy-MM-dd HH:mm:ss')", '')
foreach ($proj in Get-ChildItem -LiteralPath "$Root\projects" -Directory) {
  $missing = @()
  foreach ($req in @('AGENTS.md', 'orca.yaml', '.worktreeinclude', 'tools')) {
    if (-not (Test-Path -LiteralPath (Join-Path $proj.FullName $req))) { $missing += $req }
  }
  if ($missing.Count -eq 0) { $lines += "- $($proj.Name): sync" } else { $lines += "- $($proj.Name): missing ($($missing -join ', '))" }
}
$outDir = Split-Path -Parent $Out
if ($outDir -and -not (Test-Path -LiteralPath $outDir)) { New-Item -ItemType Directory -Force -Path $outDir | Out-Null }
[System.IO.File]::WriteAllLines($Out, $lines, $utf8NoBom)
Write-Output "wrote $Out"
