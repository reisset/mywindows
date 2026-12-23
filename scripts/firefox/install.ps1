# Firefox: copies user.js into the default profile. Firefox needn't be closed;
# it applies user.js at its next launch.

$Root = Split-Path (Split-Path $PSScriptRoot -Parent) -Parent
. "$Root\lib\print.ps1"
. "$Root\lib\files.ps1"

# The profile Firefox opens: its install's Default= in profiles.ini, else any
# default profile it has run in. Classic location, then the Microsoft Store.
function Find-FirefoxProfile {
    $roots = "$env:APPDATA\Mozilla\Firefox",
        "$env:LOCALAPPDATA\Packages\Mozilla.Firefox_n80bbvh6b1yt2\LocalCache\Roaming\Mozilla\Firefox"
    foreach ($base in $roots) {
        $ini = Join-Path $base 'profiles.ini'
        if (-not (Test-Path $ini)) { continue }
        $inInstall = $false
        foreach ($line in Get-Content -LiteralPath $ini) {
            if ($line -match '^\[') {
                $inInstall = $line -match '^\[Install'
            } elseif ($inInstall -and $line -match '^Default=(.+)$') {
                $dir = [IO.Path]::GetFullPath([IO.Path]::Combine($base, $Matches[1]))
                if (Test-Path -LiteralPath (Join-Path $dir 'prefs.js')) { return $dir }
            }
        }
        foreach ($candidate in Get-ChildItem (Join-Path $base 'Profiles') -Directory -Filter '*.default*' -ErrorAction SilentlyContinue) {
            if (Test-Path -LiteralPath (Join-Path $candidate.FullName 'prefs.js')) { return $candidate.FullName }
        }
    }
}

$profileDir = Find-FirefoxProfile
if (-not $profileDir) {
    Write-Err 'No Firefox profile found. Open Firefox once, then re-run.'
    exit 1
}

# Our copy says "The Firefox bundle copies this": one without it was written by
# hand, so it is backed up instead of overwritten.
$src = Join-Path $PSScriptRoot 'user.js'
$dest = Join-Path $profileDir 'user.js'
try {
    $foreign = (Test-Path -LiteralPath $dest) -and -not (Select-String -LiteralPath $dest -SimpleMatch 'The Firefox bundle copies this' -Quiet)
    if (-not (Copy-ConfigFile $src $dest -Backup:$foreign)) { exit 1 }
    Write-TextFile (Join-Path $HOME '.local\share\firefox-prefs\profile') $profileDir
} catch {
    Write-Err "Could not write ${dest}: $_"
    exit 1
}
Write-Ok "Preferences installed to $profileDir"

Write-Host ''
Write-Host "Applied at Firefox's next launch. Then, by hand:"
Write-Host '  1. Sign in to Firefox Sync and Proton Pass'
Write-Host '  2. Settings > Search: DuckDuckGo'
Write-Host "  3. uBlock Origin > Settings > Restore from file: $PSScriptRoot\ublock-backup.txt"
