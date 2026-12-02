# LitePSH installer: PowerShell with modern CLI tools.
#
# Not fail-fast: the profile hook and theme must still happen when an optional
# tool fails. Failures are collected and reported in the exit code.

$Root = Split-Path (Split-Path $PSScriptRoot -Parent) -Parent
. "$Root\lib\print.ps1"
. "$Root\lib\pkg.ps1"
. "$Root\lib\files.ps1"
. "$PSScriptRoot\wt.ps1"

$StubDir = Join-Path $HOME '.local\share\litepsh'
$Stub = Join-Path $StubDir 'litepsh.ps1'
# $PROFILE points at the stub, never at a repo path, so it keeps working when
# the bundle moves between a dev checkout and the installed mirror.
$ProfileLine = 'if (Test-Path "$HOME\.local\share\litepsh\litepsh.ps1") { . "$HOME\.local\share\litepsh\litepsh.ps1" }'

# command | winget id | scoop package
$Tools = @(
    'zoxide|ajeetdsouza.zoxide|zoxide'
    'fzf|junegunn.fzf|fzf'
    'eza|eza-community.eza|eza'
    'rg|BurntSushi.ripgrep.MSVC|ripgrep'
    'bat||bat'
    'fd||fd'
    'micro|zyedidia.micro|micro'
    'tldr|dbrgn.tealdeer|tealdeer'
    'gh|GitHub.cli|gh'
)

# mypowershell (v2 and older) hooked the repo's profile.ps1 straight into
# $PROFILE: clear that, and its caches, before adding LitePSH. starship and
# ~\.config\starship.toml stay: other shells (Windows PowerShell) may use them.
function Remove-LegacyMyPowerShell {
    $text = Read-ProfileText $PROFILE
    $pattern = '(?ms)^# ={70,}\s*\r?\n# MyPowerShell Configuration\s*\r?\n# ={70,}\s*\r?\n(?:#[^\r\n]*\r?\n)*\. [^\r\n]*profile\.ps1[^\r\n]*\r?\n?'
    if ($text -match $pattern) {
        $text = ($text -replace $pattern, '').TrimEnd()
        Write-ProfileText $PROFILE $(if ($text) { "$text`r`n" } else { '' })
        Write-Status 'Removed the old MyPowerShell hook from $PROFILE'
    }
    Remove-Item "$env:TEMP\mypowershell-*" -Force -ErrorAction SilentlyContinue
}

# $PROFILE only loads under RemoteSigned or looser. Group Policy wins over
# anything set here, so that case is only reported.
function Set-ProfilePolicy {
    $list = @{}
    Get-ExecutionPolicy -List | ForEach-Object { $list["$($_.Scope)"] = "$($_.ExecutionPolicy)" }
    $effective = 'RemoteSigned'  # pwsh's default when nothing is set
    foreach ($scope in 'MachinePolicy', 'UserPolicy', 'CurrentUser', 'LocalMachine') {
        if ($list[$scope] -and $list[$scope] -ne 'Undefined') { $effective = $list[$scope]; break }
    }
    if ($effective -notin 'Restricted', 'AllSigned') { return $true }
    if ($list['MachinePolicy'] -ne 'Undefined' -or $list['UserPolicy'] -ne 'Undefined') {
        Write-Warn "Group Policy sets the execution policy to ${effective}: `$PROFILE won't load"
        return $false
    }
    Set-ExecutionPolicy RemoteSigned -Scope CurrentUser -Force -ErrorAction SilentlyContinue
    if ((Get-ExecutionPolicy -Scope CurrentUser) -eq 'RemoteSigned') {
        Write-Ok 'Set the execution policy to RemoteSigned (current user)'
        return $true
    }
    Write-Warn 'Could not set the execution policy. Run: Set-ExecutionPolicy RemoteSigned -Scope CurrentUser'
    return $false
}

# PSReadLine 2.2.6 turns on inline history prediction by default, so the
# profile doesn't have to
function Install-Modules {
    $ok = $true
    foreach ($m in @(@{ Name = 'PSReadLine'; Min = '2.2.6' }, @{ Name = 'PSFzf'; Min = $null })) {
        $have = Get-Module -ListAvailable -Name $m.Name | Sort-Object Version -Descending | Select-Object -First 1
        if ($have -and (-not $m.Min -or $have.Version -ge [Version]$m.Min)) {
            Write-Ok "$($m.Name) $($have.Version) already installed"
            continue
        }
        Write-Status "Installing $($m.Name)..."
        try {
            Install-Module $m.Name -Scope CurrentUser -Force -AllowClobber -ErrorAction Stop
            Write-Ok "Installed $($m.Name)"
        } catch {
            Write-Warn "Could not install $($m.Name): $_"
            $ok = $false
        }
    }
    $ok
}

function Test-NerdFont {
    foreach ($key in 'HKCU:\Software\Microsoft\Windows NT\CurrentVersion\Fonts', 'HKLM:\SOFTWARE\Microsoft\Windows NT\CurrentVersion\Fonts') {
        $fonts = Get-ItemProperty $key -ErrorAction SilentlyContinue
        if ($fonts -and ($fonts.PSObject.Properties.Name -match '^JetBrainsMono.*Nerd')) { return $true }
    }
    $false
}

function Install-NerdFont {
    if (Test-NerdFont) {
        Write-Ok "$WTFont already installed"
        return $true
    }
    if (-not (Confirm-Choice "Install $WTFont? (needed for icons)" 'y')) { return $true }
    if (-not (Test-Tool 'scoop')) {
        Write-Warn 'scoop is unavailable: install the font from https://www.nerdfonts.com/'
        return $false
    }
    Write-Status "Installing $WTFont..."
    scoop bucket add nerd-fonts *> $null
    scoop install JetBrainsMono-NF *> $null
    if (Test-NerdFont) {
        Write-Ok "Installed $WTFont (restart Windows Terminal to use it)"
        return $true
    }
    Write-Warn "Could not install $WTFont"
    $false
}

# Register every scheme, then activate the chosen one. The current theme (saved,
# else the active Windows Terminal scheme) is the default, so a reinstall or a
# headless run keeps it.
function Set-Theme {
    $wt = Find-WTSettings
    $settings = $null
    $current = Get-SavedTheme
    if ($wt) {
        try {
            $settings = Read-JsonFile $wt
        } catch {
            Write-Warn "Windows Terminal settings are not valid JSON, leaving them alone: $_"
            $wt = $null
        }
    } else {
        Write-Status 'Windows Terminal not found: skipping its color schemes'
    }
    if (-not $current -and $settings) {
        $active = $settings.profiles.defaults.colorScheme
        $match = $Themes.Keys | Where-Object { $Themes[$_] -eq $active } | Select-Object -First 1
        if ($match) { $current = $match }
    }
    if (-not $current) { $current = 'tokyo' }

    $ids = @($current) + @($Themes.Keys | Where-Object { $_ -ne $current })
    $label = Select-Option 'Theme:' @($ids | ForEach-Object { $Themes[$_] })
    $theme = $ids | Where-Object { $Themes[$_] -eq $label } | Select-Object -First 1

    if ($settings) {
        Register-WTSchemes $settings
        Set-WTScheme $settings $Themes[$theme] -Font
        Write-JsonFile $wt $settings
        Write-Ok "Windows Terminal: $($Themes[$theme]), $WTFont $WTFontSize"
    }

    Save-Theme $theme
    Write-Ok "Prompt theme: $($Themes[$theme])"
}

function Main {
    $failed = $false

    if (-not (Test-Network)) {
        Write-Err 'No network access to GitHub: check your connection and retry.'
        return 1
    }
    Remove-LegacyMyPowerShell
    if (-not (Set-ProfilePolicy)) { $failed = $true }

    if (Confirm-Choice 'Install scoop if missing? (bat, fd and the Nerd Font come from it)' 'y') {
        $null = Initialize-Scoop
    }

    Write-Status 'Installing CLI tools...'
    foreach ($entry in $Tools) {
        $name, $winget, $scoop = $entry -split '\|'
        $null = Install-Tool -Name $name -Winget $winget -Scoop $scoop
    }
    $missing = @($Tools | ForEach-Object { ($_ -split '\|')[0] } | Where-Object { -not (Test-Tool $_) })
    if ($missing) {
        Write-Warn "Missing after install: $($missing -join ' ')"
        $failed = $true
    } else {
        Write-Ok 'All CLI tools installed'
    }

    if (-not (Install-Modules)) { $failed = $true }
    if (-not (Install-NerdFont)) { $failed = $true }
    Set-Theme

    # The profile's generated init caches tool lookups: rebuild it on the next tab
    Remove-Item (Join-Path $StubDir 'init-*.ps1') -Force -ErrorAction SilentlyContinue

    # The stub is the install marker. It checks the path first, so deleting the
    # repo leaves a quiet shell instead of an error on every new tab.
    $entry = (Join-Path $PSScriptRoot 'litepsh.ps1').Replace("'", "''")
    Write-TextFile $Stub "# LitePSH: written by mywindows`r`nif (Test-Path '$entry') { . '$entry' }`r`n"
    Add-ProfileBlock 'LitePSH' $ProfileLine

    Write-Host ''
    if ($failed) { Write-Warn 'Installed with errors (see above).' } else { Write-Ok 'Installation complete!' }
    Write-Host ''
    Write-Host 'Open a new tab, or run: . $PROFILE'
    if ($failed) { return 1 }
    return 0
}

$code = Main
exit [int]($code | Select-Object -Last 1)
