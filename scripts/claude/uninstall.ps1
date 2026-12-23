$Root = Split-Path (Split-Path $PSScriptRoot -Parent) -Parent
. "$Root\lib\print.ps1"
. "$Root\lib\files.ps1"

$ClaudeDir = Join-Path $HOME '.claude'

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

Remove-Item (Join-Path $ClaudeDir 'statusline.sh') -Force -ErrorAction SilentlyContinue

# The statusline setting goes only if it is still one of ours
$settingsPath = Join-Path $ClaudeDir 'settings.json'
if (Test-Path $settingsPath) {
    try {
        $settings = Read-JsonFile $settingsPath
        $changed = $false
        if ($settings.statusLine.command -match 'statusline\.sh|claude-powerline') {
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

Write-Ok 'Removed the Claude config, statusline and cdsp shortcut. Your preferences stay. Restart your shell.'
