# mywindows uninstaller. ASCII-only and 5.1-compatible, like install.ps1.

& {
    $InstallDir = Join-Path $HOME '.local\share\mywindows'
    $Shim = Join-Path $HOME '.local\bin\mywindows.cmd'

    if (Test-Path $Shim) {
        Remove-Item $Shim -Force
        Write-Host '  Removed the mywindows command'
    }
    if (Test-Path $InstallDir) {
        Remove-Item $InstallDir -Recurse -Force
        Write-Host "  Removed $InstallDir"
    }
    Write-Host 'mywindows is uninstalled. Bundles you installed stay; uninstall them first if you want them gone.'
}
