$Root = Split-Path (Split-Path $PSScriptRoot -Parent) -Parent
. "$Root\lib\print.ps1"

$dir = Join-Path $HOME '.local\share\gnome'
$script = Join-Path $dir 'gnome.ahk'

# Only the copy running our script: other AutoHotkey scripts are left alone
Get-CimInstance Win32_Process -Filter "Name LIKE 'AutoHotkey%.exe'" |
    Where-Object { $_.CommandLine -and $_.CommandLine.Contains($script, [StringComparison]::OrdinalIgnoreCase) } |
    ForEach-Object { Stop-Process -Id $_.ProcessId -Force -ErrorAction SilentlyContinue }
Remove-ItemProperty 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Run' -Name 'mywindows-gnome' -ErrorAction SilentlyContinue
if (Test-Path $script) { Remove-Item $script -Force }
Write-Ok 'Removed GNOME keybinds'

$saved = Join-Path $dir 'taskbar'
if (Test-Path $saved) {
    . "$PSScriptRoot\taskbar.ps1"
    [MyWindows.AppBar]::SetState([int](Get-Content -LiteralPath $saved -TotalCount 1))
    Remove-Item $saved -Force
    Write-Ok 'Taskbar setting restored'
}

# exceptions.txt stays if the user added anything to it
$exceptions = Join-Path $dir 'exceptions.txt'
if ((Test-Path $exceptions) -and -not (Get-Content $exceptions | Where-Object { $_.Trim() -and $_.Trim() -notlike ';*' })) {
    Remove-Item $exceptions -Force
}
if ((Test-Path $dir) -and -not (Get-ChildItem $dir -Force)) { Remove-Item $dir }
Write-Host 'The AutoHotkey package is still installed (winget uninstall AutoHotkey.AutoHotkey).'
