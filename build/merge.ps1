# WinTrash-CN build: merge src/ modules (build/manifest.json order) into root WinTrash.ps1
# Usage: powershell -NoProfile -File build/merge.ps1
$ErrorActionPreference = 'Stop'
$repoRoot = Split-Path -Parent $PSScriptRoot
$manifest = Get-Content -LiteralPath (Join-Path $PSScriptRoot 'manifest.json') -Raw -Encoding UTF8 | ConvertFrom-Json
$banner = [System.IO.File]::ReadAllText((Join-Path $PSScriptRoot 'banner.txt')).TrimEnd()
$sb = [System.Text.StringBuilder]::new()
[void]$sb.Append([string][char]0xFEFF)
[void]$sb.Append($banner)
[void]$sb.Append([char]10)
foreach ($rel in $manifest) {
    $p = Join-Path $repoRoot $rel
    if (-not (Test-Path -LiteralPath $p)) { throw ('missing src file: ' + $rel) }
    [void]$sb.Append([System.IO.File]::ReadAllText($p))
}
$outPath = Join-Path $repoRoot 'WinTrash.ps1'
[System.IO.File]::WriteAllText($outPath, $sb.ToString(), [System.Text.UTF8Encoding]::new($false))
Write-Host ('built: ' + $outPath + '  bytes: ' + (Get-Item -LiteralPath $outPath).Length)
