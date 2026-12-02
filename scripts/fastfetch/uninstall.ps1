$Root = Split-Path (Split-Path $PSScriptRoot -Parent) -Parent
. "$Root\lib\print.ps1"

$dir = Join-Path $HOME '.config\fastfetch'
$config = Join-Path $dir 'config.jsonc'

if (Test-Path $config) {
    if ((Get-Content $config -TotalCount 1) -match 'Managed by mywindows') {
        Remove-Item $config -Force
        Write-Ok 'Removed the fastfetch config'
    } else {
        Write-Warn 'The config is not ours (edited by hand?)'
        if (Confirm-Choice 'Remove it anyway?' 'n') {
            Remove-Item $config -Force
            Write-Ok 'Removed the fastfetch config'
        }
    }
}
if ((Test-Path $dir) -and -not (Get-ChildItem $dir -Force)) { Remove-Item $dir }
Write-Host 'The fastfetch package is still installed (winget uninstall Fastfetch-cli.Fastfetch).'
