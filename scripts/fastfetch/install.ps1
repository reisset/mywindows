# Fastfetch: package and config

$Root = Split-Path (Split-Path $PSScriptRoot -Parent) -Parent
. "$Root\lib\print.ps1"
. "$Root\lib\pkg.ps1"
. "$Root\lib\files.ps1"

if (-not (Install-Tool -Name 'fastfetch' -Winget 'Fastfetch-cli.Fastfetch' -Scoop 'fastfetch')) {
    Write-Err 'Failed to install fastfetch'
    exit 1
}

# Our copy starts with a "Managed by mywindows" line: one without it was
# written by hand, so it is backed up instead of overwritten.
$src = Join-Path $PSScriptRoot 'config.jsonc'
$dest = Join-Path $HOME '.config\fastfetch\config.jsonc'
$foreign = (Test-Path $dest) -and ((Get-Content $dest -TotalCount 1) -notmatch 'Managed by mywindows')
if (-not (Copy-ConfigFile $src $dest -Backup:$foreign)) { exit 1 }

Write-Host ''
Write-Ok "Installation complete! Run 'fastfetch' to see it."
