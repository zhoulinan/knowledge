param([string]$Root = 'C:\workspace')
$ErrorActionPreference = 'Stop'
$kRoot = Join-Path $Root 'knowledge'
$index = Join-Path $kRoot '06_地图\索引.md'
$content = Get-Content -Raw -Encoding UTF8 $index
$issues = @()
Get-ChildItem -LiteralPath $kRoot -Recurse -File -Filter '*.md' | ForEach-Object {
  $name = $_.Name
  if ($name -match '^(知识|记忆|数据)-' -and -not $content.Contains($name)) { $issues += $name }
}
if ($issues.Count) { "未登记：$($issues -join ', ')"; exit 1 } else { '知识库索引检查通过' }
