# Claude Code: global CLAUDE.md, Explore/maker agents, claude-powerline
# statusline and the cdsp shortcut.

$Root = Split-Path (Split-Path $PSScriptRoot -Parent) -Parent
. "$Root\lib\print.ps1"
. "$Root\lib\pkg.ps1"
. "$Root\lib\files.ps1"

$ClaudeDir = Join-Path $HOME '.claude'
$PowerlinePkg = '@owloops/claude-powerline'

function Main {
    # Node runs the statusline
    if (-not ((Test-Tool 'node') -and (Test-Tool 'npm'))) {
        $null = Install-Tool -Name 'node' -Winget 'OpenJS.NodeJS.LTS' -Scoop 'nodejs-lts'
    }
    if (-not ((Test-Tool 'node') -and (Test-Tool 'npm'))) {
        Write-Err 'Node.js is required but could not be installed'
        return 1
    }

    # The repo copy is named CLAUDE.global.md so Claude Code doesn't load it as
    # this directory's own CLAUDE.md. Updates overwrite ~\.claude\CLAUDE.md; a
    # copy edited on this machine is moved aside first.
    $null = Copy-ConfigFile (Join-Path $PSScriptRoot 'CLAUDE.global.md') (Join-Path $ClaudeDir 'CLAUDE.md') -Backup
    $agentsDir = Join-Path $ClaudeDir 'agents'
    New-Item -ItemType Directory -Path $agentsDir -Force | Out-Null
    Copy-Item (Join-Path $PSScriptRoot 'agents\*.md') $agentsDir -Force
    Write-Ok 'Installed the Explore and maker agents'

    # Runs on every update (autosync), so updating mywindows updates
    # claude-powerline too. @1 because a new major can change the config
    # format. --engine-strict refuses a release that needs a newer Node,
    # keeping the working one. npm.cmd, not npm: npm.ps1 trips over the
    # execution policy. The default global prefix (%APPDATA%\npm) is per user.
    npm.cmd install --global --engine-strict --no-fund --no-audit --update-notifier=false --loglevel=error "$PowerlinePkg@1"
    if ($LASTEXITCODE -ne 0) {
        Write-Err 'Could not install claude-powerline'
        return 1
    }
    $shim = Join-Path (npm.cmd prefix --global).Trim() 'claude-powerline.cmd'

    # The stock look. ~\.claude\claude-powerline.json (what /powerline writes)
    # takes precedence over this file, so a machine's own tweaks survive updates.
    $null = Copy-ConfigFile (Join-Path $PSScriptRoot 'claude-powerline.json') (Join-Path $HOME '.config\claude-powerline\config.json')

    # Prove it runs before pointing Claude Code at it
    '{}' | & $shim *> $null
    if ($LASTEXITCODE -ne 0) {
        Write-Err "claude-powerline is installed but doesn't run (Node $(node --version))"
        return 1
    }

    $settingsPath = Join-Path $ClaudeDir 'settings.json'
    try {
        $settings = Read-JsonFile $settingsPath
    } catch {
        Write-Err "Could not update $settingsPath (is it valid JSON?)"
        return 1
    }
    # Quoted, with forward slashes: the path has spaces on most machines, and
    # the command must work from both cmd and Git Bash.
    $command = '"' + ($shim -replace '\\', '/') + '"'
    $previous = $settings.statusLine.command
    Set-JsonProperty $settings 'statusLine' ([pscustomobject]@{ type = 'command'; command = $command; padding = 0 })
    if (-not $settings.PSObject.Properties['env']) { Set-JsonProperty $settings 'env' ([pscustomobject]@{}) }
    Set-JsonProperty $settings.env 'CLAUDE_CODE_SUBAGENT_MODEL' 'sonnet'
    Write-JsonFile $settingsPath $settings
    if ($previous -and $previous -notmatch 'claude-powerline') {
        Write-Status "Replaced the previous statusline: $previous"
    }
    Write-Ok 'Installed the statusline'

    Add-ProfileBlock 'Claude Code shortcut' 'function cdsp { claude --dangerously-skip-permissions @args }'

    Write-Host ''
    Write-Ok 'Done. Restart your shell and Claude Code.'
    return 0
}

$code = Main
exit [int]($code | Select-Object -Last 1)
