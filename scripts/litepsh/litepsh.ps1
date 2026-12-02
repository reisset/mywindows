# LitePSH: speed-focused PowerShell profile. Part of mywindows.
# Dot-sourced from $PROFILE through ~\.local\share\litepsh\litepsh.ps1.
# Edits here reach every machine at its next `mywindows update`, so guard
# for tools that may be missing; personal additions belong in $PROFILE.

$LitePSHDir = $PSScriptRoot
$cacheMaxAge = 7  # days

# ---- Tool availability (one Get-Command, cached for a week) ----

$toolCachePath = "$env:TEMP\litepsh-tools.json"
$cacheValid = $false
if ([System.IO.File]::Exists($toolCachePath)) {
    $cacheAge = ((Get-Date) - [System.IO.File]::GetLastWriteTime($toolCachePath)).TotalDays
    if ($cacheAge -lt $cacheMaxAge) {
        try {
            $cacheData = [System.IO.File]::ReadAllText($toolCachePath) | ConvertFrom-Json
            $ToolsAvailable = @{}
            foreach ($prop in $cacheData.PSObject.Properties) { $ToolsAvailable[$prop.Name] = $prop.Value }
            $cacheValid = $true
        } catch { }
    }
}
if (-not $cacheValid) {
    $toolNames = @('starship', 'zoxide', 'fzf', 'eza', 'bat', 'fd', 'rg', 'micro')
    $found = @(Get-Command -Name $toolNames -CommandType Application -ErrorAction Ignore).Name
    $ToolsAvailable = @{}
    foreach ($tool in $toolNames) { $ToolsAvailable[$tool] = ($found -contains $tool) -or ($found -contains "$tool.exe") }
    $ToolsAvailable['PSFzf'] = $null -ne (Get-Module -ListAvailable -Name PSFzf)
    try { $ToolsAvailable | ConvertTo-Json | Set-Content $toolCachePath -Force -ErrorAction Stop } catch { }
}

# ---- Aliases: these add commands; PowerShell's own (gci, gc, sls) stay ----

if ($ToolsAvailable.eza) {
    # ls is a built-in alias, and aliases win over functions
    Remove-Item Alias:ls -Force -ErrorAction Ignore
    function ls { eza --icons @args }
    function ll { eza -al --icons --group-directories-first @args }
    function la { eza -a --icons --group-directories-first @args }
    function lt { eza --tree --level=2 --icons @args }
}
if ($ToolsAvailable.bat) { Set-Alias -Name cat -Value bat -Option AllScope -ErrorAction SilentlyContinue }
if ($ToolsAvailable.rg) { Set-Alias -Name grep -Value rg -Option AllScope -ErrorAction SilentlyContinue }
if ($ToolsAvailable.fd) { Set-Alias -Name find -Value fd -Option AllScope -ErrorAction SilentlyContinue }
if ($ToolsAvailable.micro) {
    Set-Alias -Name vim -Value micro -ErrorAction SilentlyContinue
    Set-Alias -Name nano -Value micro -ErrorAction SilentlyContinue
}

function .. { Set-Location .. }
function ... { Set-Location ..\.. }
function .... { Set-Location ..\..\.. }

function theme {
    param([ValidateSet('tokyo', 'htb', 'matrix', 'kanagawa', 'ubuntu')][string]$Name)
    if (-not $Name) {
        Write-Host 'Usage: theme <tokyo|htb|matrix|kanagawa|ubuntu>' -ForegroundColor Yellow
        return
    }
    & (Join-Path $LitePSHDir 'theme.ps1') -Theme $Name
}

# ---- Cached init scripts (starship/zoxide spawn a process to print them) ----

function Import-LitePSHInit([string]$Name, [scriptblock]$Generate) {
    $cache = "$env:TEMP\litepsh-$Name-init.ps1"
    $age = if ([System.IO.File]::Exists($cache)) { ((Get-Date) - [System.IO.File]::GetLastWriteTime($cache)).TotalDays } else { 999 }
    if ($age -ge $cacheMaxAge) {
        try {
            $out = & $Generate
            if ($out) { $out | Set-Content $cache -Force -ErrorAction Stop }
        } catch { }
    }
    if ([System.IO.File]::Exists($cache)) { . $cache } else { Invoke-Expression ((& $Generate) -join "`n") }
}

if ($ToolsAvailable.starship) {
    $env:STARSHIP_CONFIG = "$HOME\.config\starship.toml"
    . Import-LitePSHInit 'starship' { starship init powershell --print-full-init }
}
if ($ToolsAvailable.zoxide) {
    . Import-LitePSHInit 'zoxide' { zoxide init powershell }  # defines z and zi
}

# ---- fzf: PSFzf loads on first Ctrl+R / Ctrl+T, not at startup ----

if ($ToolsAvailable.fzf -and $ToolsAvailable.PSFzf) {
    function global:Initialize-PSFzf {
        if (-not (Get-Module PSFzf)) {
            Import-Module PSFzf -ErrorAction SilentlyContinue
            Set-PsFzfOption -PSReadlineChordProvider 'Ctrl+t' -ErrorAction SilentlyContinue
            Set-PsFzfOption -PSReadlineChordReverseHistory 'Ctrl+r' -ErrorAction SilentlyContinue
        }
    }
    Set-PSReadLineKeyHandler -Key 'Ctrl+t' -ScriptBlock { Initialize-PSFzf; Invoke-FzfTabCompletion }
    Set-PSReadLineKeyHandler -Key 'Ctrl+r' -ScriptBlock { Initialize-PSFzf; Invoke-FuzzyHistory }
}

# ---- PSReadLine: inline history prediction ("ghost text") ----
# Needs a real console: it errors when output is redirected (pwsh -Command).
if (-not [Console]::IsOutputRedirected -and (Get-Module PSReadLine).Version -ge [Version]'2.2.0') {
    Set-PSReadLineOption -PredictionSource History -PredictionViewStyle InlineView
}
