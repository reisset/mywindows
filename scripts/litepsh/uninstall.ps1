# LitePSH uninstaller: removes the profile hook and config, and the Windows
# Terminal changes and CLI tools if asked. Every question defaults to no.

$Root = Split-Path (Split-Path $PSScriptRoot -Parent) -Parent
. "$Root\lib\print.ps1"
. "$Root\lib\pkg.ps1"
. "$Root\lib\files.ps1"
. "$PSScriptRoot\wt.ps1"

# label | winget id | scoop package
$Tools = @(
    'zoxide|ajeetdsouza.zoxide|zoxide'
    'fzf|junegunn.fzf|fzf'
    'eza|eza-community.eza|eza'
    'ripgrep|BurntSushi.ripgrep.MSVC|ripgrep'
    'bat||bat'
    'fd||fd'
    'micro|zyedidia.micro|micro'
    'tealdeer|dbrgn.tealdeer|tealdeer'
    'gh|GitHub.cli|gh'
)

if (Remove-ProfileBlock 'LitePSH' 'litepsh\\litepsh\.ps1') {
    Write-Ok 'Removed LitePSH from $PROFILE'
}
# The stub, the saved theme and the generated init all live here
Remove-Item (Join-Path $HOME '.local\share\litepsh') -Recurse -Force -ErrorAction SilentlyContinue

$wt = Find-WTSettings
if ($wt -and (Confirm-Choice 'Remove the LitePSH themes and font settings from Windows Terminal?' 'n')) {
    try {
        $settings = Read-JsonFile $wt
        $removed = @(Remove-WTCustomizations $settings)
        if ($removed) {
            Write-JsonFile $wt $settings
            Write-Ok "Windows Terminal: removed $($removed -join ', ')"
        } else {
            Write-Status 'No LitePSH settings found in Windows Terminal'
        }
    } catch {
        Write-Err "Could not update Windows Terminal: $_"
    }
}

Write-Host ''
if (Confirm-Choice 'Uninstall the CLI tools and the PSFzf module?' 'n') {
    foreach ($entry in $Tools) {
        $name, $winget, $scoop = $entry -split '\|'
        Uninstall-Tool -Name $name -Winget $winget -Scoop $scoop
    }
    try {
        Uninstall-Module PSFzf -AllVersions -Force -ErrorAction Stop
        Write-Ok 'Uninstalled PSFzf'
    } catch {
        Write-Status 'PSFzf was not installed'
    }
} else {
    Write-Status 'Tools left in place.'
}
Write-Status 'JetBrainsMono Nerd Font is kept.'

Write-Host ''
Write-Ok 'LitePSH removed. Open a new tab.'
