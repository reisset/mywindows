# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## Project Context

mywindows (formerly MyPowerShell) is a personal set of PowerShell script bundles for setting up fresh Windows machines, with a small launcher (`mywindows.ps1`) for a menu and CLI. It is the Windows sibling of [mypctools](https://github.com/reisset/mypctools) and follows the same design: bootstrap a machine, install a few bundles, then largely leave it alone. Favour future-proofing, unattended operation and fewer moving parts over features.

## UI/UX Principles

Default to minimal and concise for all UI text. Never add verbose descriptions to standard menu items. Less is more. No emojis unless asked.

## Workflow

When implementing UI changes from a plan, show a preview of text content (labels, menu items, copy) BEFORE writing code. Ask for approval on wording before implementing.

## Architecture

```
mywindows/
├── mywindows.ps1               # Launcher: menu, CLI, update
├── install.ps1                 # Bootstrap (irm | iex): Git + pwsh 7, clone, shim, PATH
├── uninstall.ps1               # Removes the installed copy and the shim
├── scripts/                    # Bundles, each with install.ps1 / uninstall.ps1
│   ├── litepsh/                # Profile (litepsh.ps1), tools, Nerd Font, WT themes (wt.ps1, theme.ps1)
│   ├── fastfetch/              # Fastfetch config
│   └── claude/                 # CLAUDE.global.md, agents, claude-powerline config, cdsp
├── lib/
│   ├── print.ps1               # Write-Status/Ok/Warn/Err, Confirm-Choice, Select-Option, Test-NonInteractive
│   ├── pkg.ps1                 # Install-Tool (winget → scoop), Initialize-Scoop, Update-SessionPath
│   └── files.ps1               # Copy-ConfigFile, Read/Write-JsonFile, Add/Remove-ProfileBlock
└── .github/workflows/lint.yml  # Parse + encoding + PSScriptAnalyzer on every push to main
```

## Key Patterns

**Adding a bundle**: create `scripts/<name>/install.ps1` (and optionally `uninstall.ps1`), then add one line to `$Bundles` in `mywindows.ps1`. Set autosync to `yes` only for bundles that are safe to re-run silently; leave `no` for bundles with prompts or big installs.

**Bundle scripts**: dot-source `lib/*.ps1` via `$Root = Split-Path (Split-Path $PSScriptRoot -Parent) -Parent`. Exit non-zero on failure; the launcher reports it and carries on. Prompts go through `Confirm-Choice` / `Select-Option`, which take their default when headless. Use the `$code = Main; exit [int]($code | Select-Object -Last 1)` ending so stray pipeline output can't break the exit code.

**Installing tools**: always `Install-Tool -Name <command> -Winget <id> -Scoop <pkg>`, never raw winget/scoop. It refreshes PATH from the registry before and after installing, so a tool is usable at once.

**JSON files we merge into** (Windows Terminal, Claude Code settings): `Read-JsonFile` throws on invalid JSON, so a broken file is never overwritten; `Set-JsonProperty` keeps existing keys in place; `Write-JsonFile` writes UTF-8 without a BOM.

**`$PROFILE`**: only through `Add-ProfileBlock` / `Remove-ProfileBlock` (a `# <Name>` marker line plus one line), which keep the file's BOM state.

## Design Decisions

**No compiled launcher, no release step**: the launcher lives in the repo, so updating the repo updates everything. PowerShell parses the whole script before running it, so `update` can rewrite `mywindows.ps1` mid-run.

**Installed copy is a mirror, never merged**: the bootstrap clones to `~\.local\share\mywindows` and writes `~\.local\bin\mywindows.cmd`. `mywindows update` force-syncs that clone (fetch, unshallow if needed, `reset --hard origin/main`). `update` refuses to run anywhere else, so it can't wipe a dev checkout. Running `.\mywindows.ps1` from a checkout uses that checkout's scripts, which is how to test changes. `MYWINDOWS_REPO` overrides the bootstrap's clone URL for testing.

**PowerShell 7 for everything but the bootstrap**: the shim runs `pwsh`, and bundles run in a child `pwsh -NoProfile -ExecutionPolicy Bypass -File` for clean exit codes. The bootstrap runs on a fresh machine's Windows PowerShell 5.1 through `iex`, so it stays ASCII-only, 5.1-compatible, wrapped in `& { }`, and never calls `exit`.

**No symlinks**: they need admin or Developer Mode. The LitePSH profile is dot-sourced straight from the repo, so `update` changes it live (the flip side: local edits to it are wiped; personal additions belong in `$PROFILE`). Other configs are copied, and AutoSync re-copies them on `update`.

**Never elevated**: the launcher refuses an admin shell for menu/install/uninstall/update (scoop refuses admin, and per-user files written as admin get the wrong owner). The bootstrap only triggers UAC through winget for Git and PowerShell 7.

**Headless is signalled explicitly**: `Test-NonInteractive` is true when `MYWINDOWS_NONINTERACTIVE=1` **or** stdin is redirected. The CLI has a console but must not ask; `update` re-runs AutoSync bundles with stdin redirected.

**Encoding**: a `.ps1` containing non-ASCII must start with a UTF-8 BOM (Windows PowerShell 5.1 reads BOM-less files as ANSI). CI enforces it.

**Install markers**: a bundle is installed when its marker path (relative to `$HOME`) exists. LitePSH's marker is its stub, `~\.local\share\litepsh\litepsh.ps1`, which dot-sources the repo's `litepsh.ps1` if it exists; `$PROFILE` only references the stub, so the hook survives moving between a dev checkout and the mirror.

**Claude statusline is claude-powerline**: npm-installed (`npm.cmd`, not `npm`, which hits `npm.ps1` and the execution policy) into the default per-user prefix `%APPDATA%\npm`, pinned `@1` with `--engine-strict`, smoke-tested with `'{}' |` before `settings.json` points at it. The command is the quoted forward-slash path to `claude-powerline.cmd`, which works from both cmd and Git Bash. Kept on purpose for its look; Node is the accepted price. A machine's own `~\.claude\claude-powerline.json` (from `/powerline`) takes precedence over the stock config. Uninstall only removes `statusLine` if it still points at claude-powerline.

**Global CLAUDE.md and agents live in the repo**: `scripts/claude/CLAUDE.global.md` installs to `~\.claude\CLAUDE.md` (not named `CLAUDE.md` here, or Claude Code would load it as this repo's memory). A locally edited copy is moved to `.backup.<date>`, not lost. `maker` also gets the PowerShell tool. Settings get `env.CLAUDE_CODE_SUBAGENT_MODEL=sonnet`.

**Fastfetch config is marked**: its first line says it's managed by mywindows. A config without that line was written by hand and is backed up instead of overwritten. No command modules: spawning a shell from fastfetch costs ~150 ms on Windows.

**Themes stay in LitePSH**: five themes (tokyo, htb, matrix, kanagawa, ubuntu). The installer registers all Windows Terminal schemes from `windows-terminal.json` and keeps the current one as the default, so reinstalls don't reset it. `theme <name>` re-syncs the scheme from the repo, so color edits apply without reinstalling.

**No system maintenance, no yazi**: package upgrades are a `winget upgrade --all` away; yazi was dropped as unused.

## Performance

Measure, don't guess: process spawns are expensive on Windows (~23 ms each, versus ~1 ms on Linux). Baseline on the reference machine (pwsh 7.6):

- `pwsh -NoProfile` floor: ~220 ms (not fixable)
- Profile, cold: ~+450 ms. starship init alone is 187 ms: it loads PSReadLine and spawns starship.exe once at startup.
- starship, per prompt: 65–127 ms

How to measure:

```powershell
# New-tab cost: median of 5, with and without the profile
1..5 | % { (Measure-Command { pwsh -NoLogo -Command exit }).TotalMilliseconds }
1..5 | % { (Measure-Command { pwsh -NoProfile -NoLogo -Command exit }).TotalMilliseconds }

# Cold profile body in a fresh process (PSReadLine pre-loaded, as in an interactive tab)
pwsh -NoProfile -Command 'Import-Module PSReadLine; (Measure-Command { . $PROFILE }).TotalMilliseconds'

# Per-prompt cost, inside an interactive tab
1..20 | % { (Measure-Command { prompt }).TotalMilliseconds } | Sort-Object | Select-Object -Index 10
```

Re-sourcing `$PROFILE` in a warm shell is not a startup measurement.

## Testing

- `.\mywindows.ps1 --help | list | -v`; `install bogus` must exit 1 without running anything; `update` must refuse in a checkout.
- `.\mywindows.ps1 install litepsh fastfetch claude`, then open a new tab: no errors, `theme htb`, `micro`, `tldr`, `fastfetch`.
- `.\mywindows.ps1 uninstall ...`: `$PROFILE` blocks, stub, configs and settings keys gone; reinstall.
- Bootstrap: commit, push the branch as `main` to a scratch bare repo, run `install.ps1` under Windows PowerShell 5.1 with `MYWINDOWS_REPO` pointing at it.

## Releasing

Push to main. CI lints it; machines pick it up at their next `mywindows update`.

## Commit Co-Authoring

Always add `Co-Authored-By: Claude Sonnet 4.6 <noreply@anthropic.com>` to commit messages.
