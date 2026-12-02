# Switch the LitePSH theme: Windows Terminal color scheme + starship colors.
# Called by the profile's `theme` function: theme <tokyo|htb|matrix|kanagawa|ubuntu>

param(
    [Parameter(Mandatory)]
    [ValidateSet('tokyo', 'htb', 'matrix', 'kanagawa', 'ubuntu')]
    [string]$Theme
)

$Root = Split-Path (Split-Path $PSScriptRoot -Parent) -Parent
. "$Root\lib\print.ps1"
. "$Root\lib\files.ps1"
. "$PSScriptRoot\wt.ps1"

$scheme = $Themes[$Theme]

$src = Join-Path $PSScriptRoot "starship-$Theme.toml"
$dest = Join-Path $HOME '.config\starship.toml'
New-Item -ItemType Directory -Path (Split-Path $dest -Parent) -Force | Out-Null
Copy-Item -LiteralPath $src -Destination $dest -Force

$wt = Find-WTSettings
if (-not $wt) {
    Write-Warn 'Windows Terminal settings not found: prompt updated, terminal colors unchanged.'
} else {
    try {
        $settings = Read-JsonFile $wt
        # Re-sync the scheme from the repo, so color edits apply without reinstalling
        Register-WTSchemes $settings -Only $scheme
        Set-WTScheme $settings $scheme
        Write-JsonFile $wt $settings
    } catch {
        Write-Err "Could not update Windows Terminal: $_"
        exit 1
    }
}

Write-Ok "Theme: $scheme"
Write-Host 'Run . $PROFILE (or open a new tab) to recolor the prompt.' -ForegroundColor DarkGray
