# Claude Code: global CLAUDE.md, Explore/maker agents, statusline, default
# preferences and the cdsp shortcut.

$Root = Split-Path (Split-Path $PSScriptRoot -Parent) -Parent
. "$Root\lib\print.ps1"
. "$Root\lib\pkg.ps1"
. "$Root\lib\files.ps1"

$ClaudeDir = Join-Path $HOME '.claude'

function Main {
    # statusline.sh needs jq every time it runs
    if (-not (Install-Tool -Name 'jq' -Winget 'jqlang.jq' -Scoop 'jq')) {
        Write-Err 'jq is required but could not be installed'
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

    if (-not (Copy-ConfigFile (Join-Path $PSScriptRoot 'statusline.sh') (Join-Path $ClaudeDir 'statusline.sh') -Backup)) {
        return 1
    }

    # Defaults only fill in keys that are unset, so your own choices survive
    $defaults = Read-JsonFile (Join-Path $PSScriptRoot 'defaults.json')
    $settingsPath = Join-Path $ClaudeDir 'settings.json'
    $statePath = Join-Path $HOME '.claude.json'
    try {
        Add-JsonDefaults $settingsPath $defaults.settings
        $settings = Read-JsonFile $settingsPath
    } catch {
        Write-Err "Could not update $settingsPath (is it valid JSON?)"
        return 1
    }
    try {
        Add-JsonDefaults $statePath $defaults.state
    } catch {
        Write-Err "Could not update $statePath (is it valid JSON?)"
        return 1
    }

    # Claude Code runs the command through Git Bash, which expands ~
    $previous = $settings.statusLine.command
    Set-JsonProperty $settings 'statusLine' ([pscustomobject]@{ type = 'command'; command = '~/.claude/statusline.sh'; padding = 0; refreshInterval = 60 })
    if (-not $settings.PSObject.Properties['env']) { Set-JsonProperty $settings 'env' ([pscustomobject]@{}) }
    Set-JsonProperty $settings.env 'CLAUDE_CODE_SUBAGENT_MODEL' 'sonnet'
    Write-JsonFile $settingsPath $settings
    if ($previous -and $previous -notmatch 'claude-powerline|statusline\.sh') {
        Write-Status "Replaced the previous statusline: $previous"
    }
    Write-Ok 'Applied default preferences'

    # Remove the claude-powerline statusline this bundle used to install (its
    # config is the marker). Only now that settings.json no longer points at it.
    # Node stays installed.
    $powerlineDir = Join-Path $HOME '.config\claude-powerline'
    if (Test-Path (Join-Path $powerlineDir 'config.json')) {
        if (Test-Tool 'npm') {
            npm.cmd uninstall --global --loglevel=error '@owloops/claude-powerline'
            if ($LASTEXITCODE -ne 0) { Write-Warn 'Could not uninstall claude-powerline' }
        }
        foreach ($dir in $powerlineDir, (Join-Path $ClaudeDir 'powerline')) {
            Remove-Item $dir -Recurse -Force -ErrorAction SilentlyContinue
        }
    }
    Write-Ok 'Installed the statusline'

    Add-ProfileBlock 'Claude Code shortcut' 'function cdsp { claude --dangerously-skip-permissions @args }'

    Write-Host ''
    Write-Ok 'Done. Restart your shell and Claude Code.'
    return 0
}

$code = Main
exit [int]($code | Select-Object -Last 1)
