# Output and prompt helpers shared by every script. Dot-source it.

$script:UseColor = -not $env:NO_COLOR

function Write-Line([string]$Prefix, [string]$Message, [string]$Color) {
    if ($script:UseColor) {
        Write-Host $Prefix -ForegroundColor $Color -NoNewline
        Write-Host " $Message"
    } else {
        Write-Host "$Prefix $Message"
    }
}

function Write-Status([string]$Message) { Write-Line '[*]' $Message Cyan }
function Write-Ok([string]$Message)     { Write-Line '[✓]' $Message Green }
function Write-Warn([string]$Message)   { Write-Line '[!]' $Message Yellow }
function Write-Err([string]$Message)    { Write-Line '[✗]' $Message Red }

function Test-Network {
    try {
        $null = Invoke-WebRequest -Uri 'https://github.com' -Method Head -TimeoutSec 10 -UseBasicParsing -ErrorAction Stop
        return $true
    } catch {
        return $false
    }
}

function Test-Admin {
    $id = [Security.Principal.WindowsIdentity]::GetCurrent()
    ([Security.Principal.WindowsPrincipal]$id).IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)
}

# True when prompts must be skipped: an explicit flag from a headless caller
# (the CLI, which has a console but must not ask), or no console on stdin
# (update, which re-runs AutoSync bundles with stdin redirected).
function Test-NonInteractive {
    [bool]$env:MYWINDOWS_NONINTERACTIVE -or [Console]::IsInputRedirected
}

# Confirm-Choice <question> [-Default y|n]: $true for yes. Non-interactive and
# an empty answer take the default.
function Confirm-Choice([string]$Question, [ValidateSet('y', 'n')][string]$Default = 'n') {
    if (Test-NonInteractive) { return $Default -eq 'y' }
    $suffix = if ($Default -eq 'y') { '[Y/n]' } else { '[y/N]' }
    $reply = Read-Host "$Question $suffix"
    if ([string]::IsNullOrWhiteSpace($reply)) { $reply = $Default }
    return $reply -match '^[Yy]'
}

# Select-Option <prompt> <option>...: numbered menu, returns the chosen option.
# Non-interactive and an empty answer take the first option.
function Select-Option([string]$Prompt, [string[]]$Options) {
    Write-Host $Prompt -ForegroundColor Cyan
    for ($i = 0; $i -lt $Options.Count; $i++) {
        Write-Host "  $($i + 1)) $($Options[$i])"
    }
    if (Test-NonInteractive) { return $Options[0] }
    while ($true) {
        $choice = Read-Host 'Enter number'
        if ([string]::IsNullOrWhiteSpace($choice)) { return $Options[0] }
        $n = 0
        if ([int]::TryParse($choice, [ref]$n) -and $n -ge 1 -and $n -le $Options.Count) {
            return $Options[$n - 1]
        }
        Write-Host "Invalid selection. Enter 1-$($Options.Count)."
    }
}
