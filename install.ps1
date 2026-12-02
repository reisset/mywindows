# mywindows installer
#   irm https://raw.githubusercontent.com/reisset/mywindows/main/install.ps1 | iex
#
# Clones the repo to ~\.local\share\mywindows and puts a `mywindows` command
# in ~\.local\bin. Re-running is safe.
#
# A fresh machine runs this in Windows PowerShell 5.1 through iex: keep it
# ASCII-only and 5.1-compatible, and never call exit (it would close the
# window). MYWINDOWS_REPO overrides the clone URL, for testing.

& {
    $ErrorActionPreference = 'Continue'
    $Repo = if ($env:MYWINDOWS_REPO) { $env:MYWINDOWS_REPO } else { 'https://github.com/reisset/mywindows.git' }
    $InstallDir = Join-Path $HOME '.local\share\mywindows'
    $BinDir = Join-Path $HOME '.local\bin'

    function Info([string]$m) { Write-Host '[*] ' -ForegroundColor Cyan -NoNewline; Write-Host $m }
    function Success([string]$m) { Write-Host '[+] ' -ForegroundColor Green -NoNewline; Write-Host $m }

    function Update-SessionPath {
        $machine = [Environment]::GetEnvironmentVariable('Path', 'Machine')
        $user = [Environment]::GetEnvironmentVariable('Path', 'User')
        $env:Path = (@($machine, $user) | Where-Object { $_ }) -join ';'
    }

    # git clones the repo; PowerShell 7 runs the launcher and bundles. Both are
    # machine-wide installs, so Windows may ask for approval (UAC) once.
    function Install-Dependency([string]$Command, [string]$Id) {
        if (Get-Command $Command -ErrorAction SilentlyContinue) { return }
        if (-not (Get-Command winget -ErrorAction SilentlyContinue)) {
            throw "winget is missing: install 'App Installer' from the Microsoft Store, then re-run."
        }
        Info "Installing $Command..."
        winget install --id $Id --exact --source winget --silent --disable-interactivity `
            --accept-source-agreements --accept-package-agreements | Out-Null
        Update-SessionPath
        if (-not (Get-Command $Command -ErrorAction SilentlyContinue)) {
            throw "$Command is still unavailable after installing it"
        }
    }

    # Prepend ~\.local\bin to the user PATH in the registry, keeping the value's
    # type so %VARIABLE% entries stay unexpanded.
    function Add-UserPath([string]$Dir) {
        $key = [Microsoft.Win32.Registry]::CurrentUser.OpenSubKey('Environment', $true)
        $raw = [string]$key.GetValue('Path', '', 'DoNotExpandEnvironmentNames')
        if (($raw -split ';') -contains $Dir) { $key.Close(); return $false }
        $kind = if ($raw) { $key.GetValueKind('Path') } else { [Microsoft.Win32.RegistryValueKind]::ExpandString }
        $value = if ($raw) { "$Dir;$raw" } else { $Dir }
        $key.SetValue('Path', $value, $kind)
        $key.Close()
        # SetEnvironmentVariable broadcasts the change, so terminals opened from
        # now on see the new PATH without signing out
        [Environment]::SetEnvironmentVariable('MYWINDOWS_PATH_REFRESH', '1', 'User')
        [Environment]::SetEnvironmentVariable('MYWINDOWS_PATH_REFRESH', $null, 'User')
        return $true
    }

    try {
        $principal = [Security.Principal.WindowsPrincipal][Security.Principal.WindowsIdentity]::GetCurrent()
        if ($principal.IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)) {
            throw 'Do not run as administrator. Use your normal user.'
        }

        Install-Dependency 'git' 'Git.Git'
        Install-Dependency 'pwsh' 'Microsoft.PowerShell'

        # This checkout is a read-only mirror, so it is force-synced rather than
        # merged: a plain pull cannot recover if the remote history is rewritten.
        if (Test-Path (Join-Path $InstallDir '.git')) {
            Info 'Updating mywindows...'
            git -C $InstallDir remote set-url origin $Repo
            if ((git -C $InstallDir rev-parse --is-shallow-repository) -eq 'true') {
                git -C $InstallDir fetch --unshallow --prune --quiet origin
            } else {
                git -C $InstallDir fetch --prune --quiet origin
            }
            if ($LASTEXITCODE -ne 0) { throw 'Could not fetch the repository.' }
            git -C $InstallDir reset --hard --quiet origin/main
            if ($LASTEXITCODE -ne 0) { throw 'Could not reset to origin/main.' }
        } else {
            Info 'Cloning mywindows...'
            if (Test-Path $InstallDir) { Remove-Item $InstallDir -Recurse -Force }
            git clone --quiet --branch main $Repo $InstallDir
            if ($LASTEXITCODE -ne 0) { throw 'Could not clone the repository.' }
        }
        Success "Repository ready at $InstallDir"

        New-Item -ItemType Directory -Path $BinDir -Force | Out-Null
        $shim = "@echo off`r`npwsh -NoProfile -ExecutionPolicy Bypass -File `"%USERPROFILE%\.local\share\mywindows\mywindows.ps1`" %*`r`n"
        [IO.File]::WriteAllText((Join-Path $BinDir 'mywindows.cmd'), $shim, (New-Object Text.UTF8Encoding $false))
        Success "Created $BinDir\mywindows.cmd"

        if (Add-UserPath $BinDir) { Info "Added $BinDir to your PATH" }
        if (($env:Path -split ';') -notcontains $BinDir) { $env:Path = "$BinDir;$env:Path" }

        Write-Host ''
        Success 'Installation complete!'
        Write-Host ''
        Info "Run 'mywindows' to open the menu, or 'mywindows --help'"
        Write-Host ''
    } catch {
        Write-Host '[x] ' -ForegroundColor Red -NoNewline
        Write-Host $_.Exception.Message
    }
}
