# Package helpers: winget first, scoop as the fallback. Needs lib/print.ps1.
# Everything installs per user; nothing here needs admin.

# winget and scoop write PATH to the registry, not to this process: rebuild it
# so a tool is usable the moment it's installed.
function Update-SessionPath {
    $machine = [Environment]::GetEnvironmentVariable('Path', 'Machine')
    $user = [Environment]::GetEnvironmentVariable('Path', 'User')
    $env:Path = (@($machine, $user) | Where-Object { $_ }) -join ';'
}

# $Path: exe locations that also count, for installers that skip PATH
function Test-Tool([string]$Name, [string[]]$Path) {
    if ($Path | Where-Object { $_ -and (Test-Path -LiteralPath $_) }) { return $true }
    [bool](Get-Command $Name -CommandType Application -ErrorAction SilentlyContinue)
}

function Initialize-Scoop {
    if (Test-Tool 'scoop') { return $true }
    Write-Status 'Installing scoop...'
    try {
        Invoke-RestMethod -Uri 'https://get.scoop.sh' -UseBasicParsing | Invoke-Expression
    } catch {
        Write-Warn "Could not install scoop: $_"
    }
    Update-SessionPath
    if (-not (Test-Tool 'scoop')) {
        Write-Warn 'scoop is unavailable; tools that need it will be skipped'
        return $false
    }
    Write-Ok 'Installed scoop'
    return $true
}

# Install-Tool -Name <command> [-Winget <id>] [-Scoop <package>] [-Path <exe>...] [-Scope <scope>]
# Returns $true once <command> is on PATH or one of <exe> exists.
function Install-Tool {
    param(
        [Parameter(Mandatory)][string]$Name,
        [string]$Winget,
        [string]$Scoop,
        [string[]]$Path,
        [string]$Scope
    )
    # A shell opened before an earlier install has a stale PATH
    if (-not (Test-Tool $Name $Path)) { Update-SessionPath }
    if (Test-Tool $Name $Path) {
        Write-Ok "$Name already installed"
        return $true
    }

    if ($Winget -and (Test-Tool 'winget')) {
        Write-Status "Installing $Name (winget)..."
        $extra = if ($Scope) { '--scope', $Scope } else { @() }
        winget install --id $Winget @extra --exact --source winget --silent --disable-interactivity `
            --accept-source-agreements --accept-package-agreements *> $null
        Update-SessionPath
        if (Test-Tool $Name $Path) {
            Write-Ok "Installed $Name"
            return $true
        }
    }

    if ($Scoop -and (Test-Tool 'scoop')) {
        Write-Status "Installing $Name (scoop)..."
        scoop install $Scoop *> $null
        Update-SessionPath
        if (Test-Tool $Name $Path) {
            Write-Ok "Installed $Name"
            return $true
        }
    }

    Write-Warn "Could not install $Name"
    return $false
}

# Uninstall-Tool -Name <label> [-Winget <id>] [-Scoop <package>]: winget, then
# scoop. Quiet when the tool was never installed.
function Uninstall-Tool {
    param(
        [Parameter(Mandatory)][string]$Name,
        [string]$Winget,
        [string]$Scoop
    )
    if ($Winget -and (Test-Tool 'winget')) {
        winget uninstall --id $Winget --exact --silent --disable-interactivity *> $null
        if ($LASTEXITCODE -eq 0) {
            Write-Ok "Uninstalled $Name"
            return
        }
    }
    if ($Scoop -and (Test-Tool 'scoop')) {
        $out = scoop uninstall $Scoop 2>&1 | Out-String
        if ($LASTEXITCODE -eq 0 -and $out -notmatch "isn't installed") {
            Write-Ok "Uninstalled $Name"
            return
        }
    }
    Write-Status "$Name was not installed"
}
