# Windows Terminal helpers and the theme list, shared by install.ps1,
# uninstall.ps1 and theme.ps1. Needs lib/print.ps1 and lib/files.ps1.

$LitePSHDir = $PSScriptRoot

# id = Windows Terminal scheme name (configs: windows-terminal.json, starship-<id>.toml)
$Themes = [ordered]@{
    tokyo    = 'Tokyo Night'
    htb      = 'Hack The Box'
    matrix   = 'Matrix'
    kanagawa = 'Kanagawa'
    ubuntu   = 'Ubuntu'
}

$WTFont = 'JetBrainsMono Nerd Font'
$WTFontSize = 15
$WTPadding = '10'

function Find-WTSettings {
    $packaged = Get-ChildItem "$env:LOCALAPPDATA\Packages\Microsoft.WindowsTerminal_*\LocalState\settings.json" -ErrorAction SilentlyContinue |
        Select-Object -First 1
    if ($packaged) { return $packaged.FullName }
    # scoop and other unpackaged installs
    $unpackaged = "$env:LOCALAPPDATA\Microsoft\Windows Terminal\settings.json"
    if (Test-Path $unpackaged) { return $unpackaged }
    return $null
}

function Get-RepoSchemes {
    (Get-Content (Join-Path $LitePSHDir 'windows-terminal.json') -Raw | ConvertFrom-Json).schemes
}

function Get-WTDefaults($Settings) {
    if (-not $Settings.PSObject.Properties['profiles']) { Set-JsonProperty $Settings 'profiles' ([pscustomobject]@{}) }
    if (-not $Settings.profiles.PSObject.Properties['defaults']) {
        Set-JsonProperty $Settings.profiles 'defaults' ([pscustomobject]@{})
    }
    $Settings.profiles.defaults
}

# Register every LitePSH scheme, replacing older copies so color edits in the
# repo take effect. Only adds options: the active scheme is left alone.
function Register-WTSchemes($Settings, [string[]]$Only) {
    if (-not $Settings.PSObject.Properties['schemes']) { Set-JsonProperty $Settings 'schemes' @() }
    foreach ($scheme in Get-RepoSchemes) {
        if ($Only -and $scheme.name -notin $Only) { continue }
        $Settings.schemes = @($Settings.schemes | Where-Object { $_.name -ne $scheme.name }) + $scheme
    }
}

# Activate a scheme for every profile; -Font also sets the Nerd Font and padding
function Set-WTScheme($Settings, [string]$Scheme, [switch]$Font) {
    $defaults = Get-WTDefaults $Settings
    Set-JsonProperty $defaults 'colorScheme' $Scheme
    if ($Font) {
        if (-not $defaults.PSObject.Properties['font']) { Set-JsonProperty $defaults 'font' ([pscustomobject]@{}) }
        Set-JsonProperty $defaults.font 'face' $WTFont
        Set-JsonProperty $defaults.font 'size' $WTFontSize
        Set-JsonProperty $defaults 'padding' $WTPadding
    }
}

# Remove our schemes and the defaults we set, leaving anything the user changed
function Remove-WTCustomizations($Settings) {
    $removed = @()
    $names = @($Themes.Values)
    if ($Settings.PSObject.Properties['schemes']) {
        $before = @($Settings.schemes).Count
        $Settings.schemes = @($Settings.schemes | Where-Object { $_.name -notin $names })
        if ($Settings.schemes.Count -lt $before) { $removed += "$($before - $Settings.schemes.Count) color scheme(s)" }
    }
    $defaults = $Settings.profiles.defaults
    if ($defaults) {
        if ($defaults.colorScheme -in $names -and (Remove-JsonProperty $defaults 'colorScheme')) { $removed += 'colorScheme' }
        if ($defaults.font) {
            if ($defaults.font.face -eq $WTFont -and (Remove-JsonProperty $defaults.font 'face')) { $removed += 'font face' }
            if ($defaults.font.size -eq $WTFontSize -and (Remove-JsonProperty $defaults.font 'size')) { $removed += 'font size' }
            if (-not $defaults.font.PSObject.Properties.Name) { $null = Remove-JsonProperty $defaults 'font' }
        }
        if ($defaults.padding -eq $WTPadding -and (Remove-JsonProperty $defaults 'padding')) { $removed += 'padding' }
    }
    $removed
}
