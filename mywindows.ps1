# mywindows: menu and CLI for the script bundles in this repo.
#
# The launcher lives in the repo, so updating the repo updates it too: no
# binary, no release step. PowerShell parses the whole file before running
# it, so an update can rewrite this file mid-run.

$Root = $PSScriptRoot
$Mirror = Join-Path $HOME '.local\share\mywindows'
$Pwsh = (Get-Process -Id $PID).Path

. "$Root\lib\print.ps1"

# id|name|description|marker (relative to $HOME)|autosync
# AutoSync bundles are config-only and safe to re-run silently, so `update`
# re-runs them; leave it "no" for anything with prompts or big installs.
$Bundles = @(
    'litepsh|LitePSH|PowerShell + modern CLI tools|.local\share\litepsh\litepsh.ps1|no'
    'fastfetch|Fastfetch|system info config|.config\fastfetch\config.jsonc|yes'
    'firefox|Firefox|privacy and UI preferences|.local\share\firefox-prefs\profile|yes'
    'gnome|GNOME|workspaces, keybinds, maximized apps|.local\share\gnome\gnome.ahk|yes'
    'claude|Claude|CLAUDE.md, agents, statusline|.claude\statusline.sh|yes'
)

# ---- Registry helpers ----

function Get-Bundles {
    foreach ($entry in $Bundles) {
        $f = $entry -split '\|'
        [pscustomobject]@{ Id = $f[0]; Name = $f[1]; Desc = $f[2]; Marker = $f[3]; AutoSync = $f[4] -eq 'yes' }
    }
}

function Find-Bundle([string]$Id) { Get-Bundles | Where-Object Id -eq $Id | Select-Object -First 1 }

function Test-Installed($B) { Test-Path (Join-Path $HOME $B.Marker) }

function Get-BundleScript($B, [string]$Action) { Join-Path $Root "scripts\$($B.Id)\$Action.ps1" }

function Test-SamePath([string]$A, [string]$B) {
    [IO.Path]::GetFullPath($A).TrimEnd('\') -ieq [IO.Path]::GetFullPath($B).TrimEnd('\')
}

# Run a script in a child pwsh attached to this console, so it can prompt and
# keep its colors. Returns the exit code.
function Start-Script([string]$Path) {
    $argv = @('-NoProfile', '-ExecutionPolicy', 'Bypass', '-File', "`"$Path`"")
    $p = Start-Process -FilePath $Pwsh -ArgumentList $argv -NoNewWindow -PassThru
    $null = $p.Handle  # without this ExitCode is empty after WaitForExit
    $p.WaitForExit()
    $p.ExitCode
}

# Invoke-Bundle <bundle> <install|uninstall> [-Headless]
function Invoke-Bundle($B, [string]$Action, [switch]$Headless) {
    $script = Get-BundleScript $B $Action
    if (-not (Test-Path $script)) {
        Write-Err "No such script: $script"
        return 1
    }
    $old = $env:MYWINDOWS_NONINTERACTIVE
    if ($Headless) { $env:MYWINDOWS_NONINTERACTIVE = '1' }
    try {
        Start-Script $script
    } finally {
        $env:MYWINDOWS_NONINTERACTIVE = $old
    }
}

function Clear-Screen { if (-not [Console]::IsOutputRedirected) { Clear-Host } }

function Wait-Enter { $null = Read-Host 'Press Enter to continue' }

function Write-Stderr([string]$Message) { [Console]::Error.WriteLine($Message) }

# ---- Update ----

# Re-run installed AutoSync bundles headless, so changes to their installers
# take effect. Bundles removed from the repo are skipped.
function Sync-Installed {
    $ok = @(); $bad = @()
    foreach ($b in Get-Bundles) {
        if (-not ($b.AutoSync -and (Test-Installed $b))) { continue }
        $script = Get-BundleScript $b 'install'
        if (-not (Test-Path $script)) { continue }
        $env:MYWINDOWS_NONINTERACTIVE = '1'
        $null | & $Pwsh -NoProfile -ExecutionPolicy Bypass -File $script *> $null
        $rc = $LASTEXITCODE
        $env:MYWINDOWS_NONINTERACTIVE = $null
        if ($rc -eq 0) { $ok += $b.Name } else { $bad += $b.Name }
    }
    if ($ok) { Write-Ok "Re-synced: $($ok -join ', ')" }
    if ($bad) { Write-Warn "Re-sync failed: $($bad -join ', ') (run them from the menu to see why)" }
}

# The installed copy is a read-only mirror, so it is force-synced, never
# merged: a plain pull can't recover once upstream history is rewritten.
function Update-Repo {
    if (-not (Test-SamePath $Root $Mirror)) {
        Write-Err "update only runs from the installed copy ($Mirror)."
        Write-Stderr 'This is a dev checkout: use git here.'
        return 1
    }

    Write-Status 'Updating mywindows...'
    $fetch = @('fetch', '--prune', '--quiet', 'origin')
    if ((git -C $Root rev-parse --is-shallow-repository) -eq 'true') {
        $fetch = @('fetch', '--unshallow', '--prune', '--quiet', 'origin')
    }
    git -C $Root @fetch
    if ($LASTEXITCODE -ne 0) {
        Write-Err 'Could not reach GitHub, nothing changed.'
        return 1
    }

    $incoming = @(git -C $Root log --oneline HEAD..origin/main)
    git -C $Root reset --hard --quiet origin/main
    if ($LASTEXITCODE -ne 0) {
        Write-Err 'Could not reset to origin/main.'
        return 1
    }

    if (-not $incoming) {
        Write-Ok 'Already up to date'
        return 0
    }
    $incoming | ForEach-Object { Write-Host "  $_" }
    Sync-Installed
    Write-Ok 'Up to date'
    return 0
}

# Commits waiting on origin/main; 0 when offline or in a dev checkout
function Get-UpdateCount {
    if (-not (Test-SamePath $Root $Mirror)) { return 0 }
    try {
        $argv = @('-C', "`"$Root`"", 'fetch', '--quiet', 'origin', 'main')
        $p = Start-Process git -ArgumentList $argv -WindowStyle Hidden -PassThru
        $null = $p.Handle
        if (-not $p.WaitForExit(3000)) {
            $p.Kill()
            return 0
        }
        if ($p.ExitCode -ne 0) { return 0 }
        [int](git -C $Root rev-list --count HEAD..origin/main 2>$null)
    } catch {
        0
    }
}

# ---- Menu ----

function Get-WindowsName {
    try {
        $build = [int](Get-ItemPropertyValue 'HKLM:\SOFTWARE\Microsoft\Windows NT\CurrentVersion' 'CurrentBuild')
        $name = if ($build -ge 22000) { 'Windows 11' } else { 'Windows 10' }
        "$name ($build)"
    } catch {
        'Windows'
    }
}

function Invoke-Reported($B, [string]$Action) {
    $past = if ($Action -eq 'uninstall') { 'uninstalled' } else { 'installed' }
    Write-Host ''
    $rc = Invoke-Bundle $B $Action
    Write-Host ''
    if ($rc -eq 0) {
        Write-Ok "$($B.Name) $past"
    } else {
        Write-Err "$($B.Name) $Action failed (exit $rc)"
    }
    Wait-Enter
}

function Show-BundleMenu($B) {
    $state = 'not installed'; $label = 'Install'; $canUninstall = $false
    if (Test-Installed $B) {
        $state = 'installed'
        $label = 'Reinstall'
        $canUninstall = Test-Path (Get-BundleScript $B 'uninstall')
    }

    Clear-Screen
    Write-Host $B.Name -ForegroundColor Blue -NoNewline
    Write-Host " · $state"
    Write-Host ''
    Write-Host "  1) $label"
    if ($canUninstall) { Write-Host '  2) Uninstall' }
    Write-Host '  b) Back'
    Write-Host ''
    $choice = Read-Host 'Select'

    switch ($choice) {
        '1' { Invoke-Reported $B 'install' }
        '2' { if ($canUninstall) { Invoke-Reported $B 'uninstall' } }
    }
}

function Show-Menu {
    $os = Get-WindowsName
    $count = Get-UpdateCount
    $list = @(Get-Bundles)

    while ($true) {
        Clear-Screen
        Write-Host 'mywindows' -ForegroundColor Blue -NoNewline
        Write-Host " · $os"
        Write-Host ''
        for ($i = 0; $i -lt $list.Count; $i++) {
            $b = $list[$i]
            Write-Host ('  {0}) {1,-13} {2,-35} ' -f ($i + 1), $b.Name, $b.Desc) -NoNewline
            if (Test-Installed $b) { Write-Host '✓' -ForegroundColor Green } else { Write-Host '' }
        }
        Write-Host ''
        if ($count -gt 0) {
            Write-Host "  u) Update ($count new)    q) Quit"
        } else {
            Write-Host '  u) Update    q) Quit'
        }
        Write-Host ''
        # EOF quits: never act on input that isn't there
        $choice = Read-Host 'Select'
        if ($null -eq $choice) { Write-Host ''; return 0 }

        switch -Regex ($choice) {
            '^[qQ]$' { return 0 }
            '^[uU]$' {
                Write-Host ''
                $rc = Update-Repo
                Wait-Enter
                # Restart on the updated launcher
                if ($rc -eq 0) { return (Start-Script (Join-Path $Root 'mywindows.ps1')) }
            }
            '^\d+$' {
                $n = [int]$choice
                if ($n -ge 1 -and $n -le $list.Count) { Show-BundleMenu $list[$n - 1] }
            }
        }
    }
}

# ---- CLI ----

# Install or uninstall each named bundle in order. Every bundle is attempted
# even if an earlier one fails, so a fresh machine gets as far as it can.
function Invoke-Cli([string]$Action, [string[]]$Names) {
    if (-not $Names) {
        Write-Stderr "Usage: mywindows $Action <bundle>..."
        Write-Stderr "Run 'mywindows list' to see available bundles."
        return 1
    }

    # Resolve everything up front so a typo can't half-configure a machine
    $ids = [Collections.Generic.List[string]]::new()
    foreach ($id in $Names) {
        if ($ids.Contains($id)) { continue }
        if (-not (Find-Bundle $id)) {
            Write-Stderr "Unknown bundle: $id"
            Write-Stderr "Run 'mywindows list' to see available bundles."
            return 1
        }
        $ids.Add($id)
    }

    $verb = 'Installing'; $past = 'Installed'
    if ($Action -eq 'uninstall') { $verb = 'Uninstalling'; $past = 'Uninstalled' }

    $failed = @(); $n = 0
    foreach ($id in $ids) {
        $b = Find-Bundle $id
        $n++
        Write-Host ''
        Write-Host "==> $verb $($b.Name) ($n/$($ids.Count))"
        if ((Invoke-Bundle $b $Action -Headless) -ne 0) {
            Write-Stderr "==> $($b.Name) $Action failed"
            $failed += $id
        }
    }

    if ($failed) {
        Write-Stderr ''
        Write-Stderr "$past $($ids.Count - $failed.Count) of $($ids.Count). Failed: $($failed -join ' ')"
        return 1
    }
    if ($ids.Count -gt 1) {
        Write-Host ''
        Write-Host "$past $($ids.Count) of $($ids.Count)."
    }
    return 0
}

function Show-List {
    Write-Host 'Bundles (✓ = installed):'
    Write-Host ''
    foreach ($b in Get-Bundles) {
        $mark = if (Test-Installed $b) { '✓' } else { ' ' }
        Write-Host ('  {0} {1,-14} {2}' -f $mark, $b.Id, $b.Desc)
    }
    return 0
}

function Show-Usage {
    Write-Host @'
Usage: mywindows [command]

  (no command)           open the menu
  install <bundle>...    install bundles without the menu
  uninstall <bundle>...  uninstall bundles without the menu
  list                   show bundles and what's installed
  update                 update mywindows and re-sync configs
  -v, --version          show the installed version

Example: mywindows install litepsh fastfetch claude
'@
    return 0
}

# Everything that installs refuses an elevated shell: scoop won't run as
# admin, and per-user config written as admin lands with the wrong owner.
function Assert-NotAdmin {
    if (Test-Admin) {
        Write-Stderr 'Do not run as administrator. Use your normal user.'
        return $false
    }
    return $true
}

function Main([string[]]$Argv) {
    $cmd = if ($Argv) { $Argv[0] } else { '' }
    $rest = @($Argv | Select-Object -Skip 1)
    switch ($cmd) {
        '' { if (-not (Assert-NotAdmin)) { return 1 }; return (Show-Menu) }
        { $_ -in 'install', 'uninstall' } { if (-not (Assert-NotAdmin)) { return 1 }; return (Invoke-Cli $cmd $rest) }
        'list' { return (Show-List) }
        'update' { if (-not (Assert-NotAdmin)) { return 1 }; return (Update-Repo) }
        { $_ -in '-h', '--help', 'help' } { return (Show-Usage) }
        { $_ -in '-v', '--version' } {
            Write-Host "mywindows $(git -C $Root log -1 --format='%h (%cs)' 2>$null)"
            return 0
        }
        default {
            Write-Stderr "Unknown command: $cmd"
            Write-Stderr "Run 'mywindows --help' for usage."
            return 1
        }
    }
}

$code = Main $args
exit [int]($code | Select-Object -Last 1)
