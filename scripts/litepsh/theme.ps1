# Save the LitePSH theme and apply its Windows Terminal color scheme.
# The profile's `theme` function calls this, then recolors its own prompt.

param([Parameter(Mandatory)][string]$Theme)

$Root = Split-Path (Split-Path $PSScriptRoot -Parent) -Parent
. "$Root\lib\print.ps1"
. "$Root\lib\files.ps1"
. "$PSScriptRoot\wt.ps1"

if (-not $Themes.Contains($Theme)) {
    Write-Err "Unknown theme: $Theme (choose from: $($Themes.Keys -join ', '))"
    exit 1
}
$scheme = $Themes[$Theme]
Save-Theme $Theme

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
