# GNOME keybinds: AutoHotkey, the script, run at login, auto-hiding taskbar

$Root = Split-Path (Split-Path $PSScriptRoot -Parent) -Parent
. "$Root\lib\print.ps1"
. "$Root\lib\pkg.ps1"

# AutoHotkey's installer doesn't add it to PATH
$exes = "$env:LOCALAPPDATA\Programs\AutoHotkey\v2\AutoHotkey64.exe",
        "$env:ProgramFiles\AutoHotkey\v2\AutoHotkey64.exe"
# User scope needs no UAC. No scoop fallback: it's in the extras bucket.
$null = Install-Tool -Name 'AutoHotkey' -Winget 'AutoHotkey.AutoHotkey' -Scope user -Path $exes
$exe = $exes | Where-Object { Test-Path -LiteralPath $_ } | Select-Object -First 1
if (-not $exe) {
    Write-Err 'AutoHotkey v2 not found'
    exit 1
}

$ErrorActionPreference = 'Stop'
$dir = Join-Path $HOME '.local\share\gnome'
$script = Join-Path $dir 'gnome.ahk'
New-Item -ItemType Directory -Path $dir -Force | Out-Null
Copy-Item -LiteralPath "$PSScriptRoot\gnome.ahk" -Destination $script -Force
# The user's to edit, so never overwritten
$exceptions = Join-Path $dir 'exceptions.txt'
if (-not (Test-Path $exceptions)) {
    Copy-Item -LiteralPath "$PSScriptRoot\exceptions.txt" -Destination $exceptions
}

Set-ItemProperty 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Run' -Name 'mywindows-gnome' -Value "`"$exe`" `"$script`""
# #SingleInstance Force replaces a running copy
Start-Process -FilePath $exe -ArgumentList "`"$script`""
Write-Ok 'Installed GNOME keybinds'

# First install only, so `update` never overrides a later choice. The file holds
# the previous state for uninstall.
$saved = Join-Path $dir 'taskbar'
if (-not (Test-Path $saved)) {
    . "$PSScriptRoot\taskbar.ps1"
    $state = [MyWindows.AppBar]::GetState()
    Set-Content -LiteralPath $saved -Value $state
    # 1 = ABS_AUTOHIDE
    [MyWindows.AppBar]::SetState($state -bor 1)
    Write-Ok 'Taskbar set to auto-hide'
}

Write-Host ''
Write-Ok 'Installation complete! Try Ctrl+Alt+Right.'
