$Root = Split-Path (Split-Path $PSScriptRoot -Parent) -Parent
. "$Root\lib\print.ps1"

$markerDir = Join-Path $HOME '.local\share\firefox-prefs'
$marker = Join-Path $markerDir 'profile'

if (Test-Path $marker) {
    $profileDir = "$(Get-Content -LiteralPath $marker -TotalCount 1)".Trim()
    if ($profileDir -and (Test-Path -LiteralPath (Join-Path $profileDir 'user.js'))) {
        Remove-Item -LiteralPath (Join-Path $profileDir 'user.js') -Force
        Write-Ok 'Removed user.js'
    }
}
Remove-Item $markerDir -Recurse -Force -ErrorAction SilentlyContinue
Write-Host 'Firefox keeps the preferences it already applied. Reset them in about:config, or make a new profile.'
