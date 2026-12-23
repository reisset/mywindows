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
│   ├── litepsh/                # Profile (litepsh.ps1), prompt (prompt.ps1, themes.ps1), WT (wt.ps1, theme.ps1), bench.ps1
│   ├── fastfetch/              # Fastfetch config
│   ├── firefox/                # user.js, uBlock Origin backup
│   ├── gnome/                  # gnome.ahk, exceptions.txt, taskbar.ps1
│   └── claude/                 # CLAUDE.global.md, agents, statusline.sh, defaults.json, cdsp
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

**Claude statusline is statusline.sh**: our own two-line bash script. Claude Code runs it through Git Bash; it needs only jq and git, and `.gitattributes` keeps it LF. A refresh costs ~250 ms. Don't bring back a plugin or anything needing Node.

**Claude defaults live in defaults.json**: `settings` goes to `~\.claude\settings.json` and `state` to `~\.claude.json`, both through `Add-JsonDefaults`, which only fills unset keys. Keep permissions, plugins and secrets out of it.

**Firefox is a copied user.js**: a hand-written one is backed up first. It needs a profile (Firefox opened once) and never installs or launches Firefox. Search engine, Sync and uBlock restore are manual. DNS over HTTPS is set in Firefox, not as a system resolver.

**Global CLAUDE.md and agents live in the repo**: `scripts/claude/CLAUDE.global.md` installs to `~\.claude\CLAUDE.md` (not named `CLAUDE.md` here, or Claude Code would load it as this repo's memory). A locally edited copy is moved to `.backup.<date>`, not lost. `maker` also gets the PowerShell tool. Settings get `env.CLAUDE_CODE_SUBAGENT_MODEL=sonnet`.

**Fastfetch config is marked**: its first line says it's managed by mywindows. A config without that line was written by hand and is backed up instead of overwritten. No command modules: spawning a shell from fastfetch costs ~150 ms on Windows.

**GNOME is AutoHotkey on native virtual desktops**: not a tiling WM, which would replace window management and add config to maintain; one small script gets the GNOME habits. The last desktop is read from the registry, so there's no undocumented COM to break between builds. The taskbar is set only on first install, so `update` keeps a later choice. Hotkeys don't work while an elevated window has focus (the script never runs elevated).

**Themes stay in LitePSH**: five themes (tokyo, htb, matrix, kanagawa, ubuntu). `themes.ps1` holds each one's prompt colors (ANSI codes, so the terminal scheme picks the shade) and its Windows Terminal scheme name; the schemes themselves are in `windows-terminal.json`. The active theme is saved in `~\.local\share\litepsh\theme`. The installer registers every scheme and keeps the current theme as the default, so reinstalls don't reset it. `theme <name>` saves it, re-syncs that scheme from the repo in place (color edits apply without reinstalling) and recolors the open session.

**Native prompt, no starship**: starship cost 130–150 ms per Enter and ~160 ms for the first prompt, mostly process spawns. `prompt.ps1` draws the same two-line look in PowerShell and never starts a process: the branch comes from reading `.git\HEAD` (following a `.git` file for worktrees), never from git.exe. Glyphs are written as code points because editors drop Nerd Font characters. PSReadLine options are set on its live options object (`$LitePSHReadLine`), not through `Set-PSReadLineOption`. starship and `~\.config\starship.toml` are left installed for other shells (Windows PowerShell may still use them).

**Directory changes are handled in the prompt**: when the prompt sees a new directory (never on a tab's first prompt), it runs `zoxide add` without waiting and lists the directory with eza, which shares the console so colors and icons work. This covers `cd`, `z`, `..` and `Pop-Location` alike without wrapping `cd`, so zoxide's own prompt hook is off (`--hook none`).

**Generated init, one per PATH**: tool lookups (which aliases to define) and `zoxide init` are written to `~\.local\share\litepsh\init-<hash>.ps1`. The hash covers PATH, `litepsh.ps1`'s timestamp and the week, so freshness is a single `Exists` check, an `update` rebuilds it, and hosts with different PATHs (Windows Terminal, VS Code) don't keep replacing each other's. A rebuild costs ~130 ms. The interactive half (prompt, PSReadLine, PSFzf keys) is skipped when PSReadLine isn't loaded, as in `pwsh -Command`.

**No system maintenance, no yazi**: package upgrades are a `winget upgrade --all` away; yazi was dropped as unused.

## Performance

Measure, don't guess: starting a process costs ~23 ms on Windows (versus ~1 ms on Linux), so nothing on the startup or prompt path starts one. Reference machine, pwsh 7.6, PSReadLine 2.4.5, medians in ms from `scripts/litepsh/bench.ps1`:

| | startup | first prompt | ready | each prompt |
|---|---|---|---|---|
| Floor (`-NoProfile`) | 373 | 9 | 381 | 0.02 |
| Empty profile | 385 | 8 | 393 | 0.02 |
| LitePSH with starship | 577 | 160 | 738 | 132 |
| LitePSH, native prompt | 500 | 37 | 536 | 0.5 |

What the remaining ~150 ms is: loading any profile at all (policy check, AMSI; the empty row, 10–60 ms depending on the run); PSReadLine's one-time init (~30 ms, which a bare shell pays at its first keypress instead); PowerShell compiling the prompt on its first call (~30 ms); and parsing `litepsh.ps1` / `prompt.ps1`, the init key, the theme and PSFzf's key handlers (~10 ms each). Profiling showed nothing left that's worth more moving parts.

How to measure:

```powershell
.\scripts\litepsh\bench.ps1              # real minimized windows, median of 7
.\scripts\litepsh\bench.ps1 -NoProfile   # the floor
```

Run it from a fresh tab: the windows inherit its PATH, and a stale PATH means a different init. `pwsh -Command` and re-sourcing `$PROFILE` in a warm shell are not startup measurements. To find what's slow, time each top-level statement of `litepsh.ps1` in a real window (`-NoExit -File`), not with redirected output: PSReadLine behaves differently there.
## Testing

- `.\mywindows.ps1 --help | list | -v`; `install bogus` must exit 1 without running anything; `update` must refuse in a checkout.
- `.\mywindows.ps1 install litepsh fastfetch firefox claude`, then open a new tab: no errors, `theme htb`, `micro`, `tldr`, `fastfetch`.
- Prompt: git repo, worktree / detached HEAD (short sha), non-repo, home (`~`), deep path (last 3 parts), `HKCU:\`, red `❯` after a failure, `took 3s` after `Start-Sleep 3`, venv. `cd` / `z` / `..` / `Pop-Location` list the directory and add it to `zoxide query -l`; a new tab doesn't.
- `gnome`: Win tap opens Task View (not Start) and `Win+E` still works; `Ctrl+Alt+Right` makes a desktop only when the last one has a window; `Win+Q` does nothing on the desktop; new apps open maximized, dialogs and `exceptions.txt` entries don't; uninstall restores the taskbar.
- `.\scripts\litepsh\bench.ps1`: no "profile errors", numbers in line with the table above.
- `.\mywindows.ps1 uninstall ...`: `$PROFILE` blocks, stub, configs and settings keys gone; reinstall.
- Bootstrap: commit, push the branch as `main` to a scratch bare repo, run `install.ps1` under Windows PowerShell 5.1 with `MYWINDOWS_REPO` pointing at it.

## Releasing

Push to main. CI lints it; machines pick it up at their next `mywindows update`.

## Commit Co-Authoring

Always add `Co-Authored-By: Claude Opus 5.6 <noreply@anthropic.com>` to commit messages.
