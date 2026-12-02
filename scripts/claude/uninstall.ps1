$Root = Split-Path (Split-Path $PSScriptRoot -Parent) -Parent
. "$Root\lib\print.ps1"
. "$Root\lib\pkg.ps1"
. "$Root\lib\files.ps1"

$ClaudeDir = Join-Path $HOME '.claude'

if (Test-Tool 'npm') {
    npm.cmd uninstall --global --loglevel=error '@owloops/claude-powerline'
}
$powerlineDir = Join-Path $HOME '.config\claude-powerline'
Remove-Item (Join-Path $powerlineDir 'config.json') -Force -ErrorAction SilentlyContinue
if ((Test-Path $powerlineDir) -and -not (Get-ChildItem $powerlineDir -Force)) { Remove-Item $powerlineDir }

$claudeMd = Join-Path $ClaudeDir 'CLAUDE.md'
if (Test-Path $claudeMd) {
    if ((Get-FileHash $claudeMd).Hash -eq (Get-FileHash (Join-Path $PSScriptRoot 'CLAUDE.global.md')).Hash) {
        Remove-Item $claudeMd -Force
    } else {
        Write-Warn 'Kept ~\.claude\CLAUDE.md: it was edited'
    }
}
$agentsDir = Join-Path $ClaudeDir 'agents'
foreach ($agent in Get-ChildItem (Join-Path $PSScriptRoot 'agents\*.md')) {
    Remove-Item (Join-Path $agentsDir $agent.Name) -Force -ErrorAction SilentlyContinue
}
if ((Test-Path $agentsDir) -and -not (Get-ChildItem $agentsDir -Force)) { Remove-Item $agentsDir }

# The statusline goes only if it is still claude-powerline
$settingsPath = Join-Path $ClaudeDir 'settings.json'
if (Test-Path $settingsPath) {
    try {
        $settings = Read-JsonFile $settingsPath
        $changed = $false
        if ($settings.statusLine.command -match 'claude-powerline') {
            $changed = Remove-JsonProperty $settings 'statusLine'
        }
        if ($settings.env -and (Remove-JsonProperty $settings.env 'CLAUDE_CODE_SUBAGENT_MODEL')) {
            $changed = $true
            if (-not $settings.env.PSObject.Properties.Name) { $null = Remove-JsonProperty $settings 'env' }
        }
        if ($changed) { Write-JsonFile $settingsPath $settings }
    } catch {
        Write-Warn "Left $settingsPath alone: it is not valid JSON"
    }
}

$null = Remove-ProfileBlock 'Claude Code shortcut' '^function cdsp '

Write-Ok 'Removed the Claude config, statusline and cdsp shortcut. Restart your shell.'
