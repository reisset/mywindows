# Changelog

All notable changes to mywindows (formerly MyPowerShell) are documented in this file.

The format is based on [Keep a Changelog](https://keepachangelog.com/en/1.0.0/),
and this project adheres to [Semantic Versioning](https://semver.org/spec/v2.0.0.html).

## [Unreleased]

### Added
- **GNOME bundle**: an AutoHotkey v2 script for GNOME-style workspaces (`Ctrl+Alt+Left`/`Right`),
  Win tap for Task View, `Win+Q` to close and new apps opening maximized. The taskbar is set to
  auto-hide on first install.

## [3.1.0] - 2026-12-23

### Added
- **Firefox bundle** (ported from mypctools): `user.js` for the default profile. A
  hand-written `user.js` is backed up.
- **Claude default preferences**: applied only where a preference is unset.

### Changed
- **Claude statusline**: our own `statusline.sh`, run through Git Bash with jq, replaces
  claude-powerline. The next `mywindows update` removes claude-powerline. Node is no
  longer needed, but is not uninstalled.

## [3.0.0] - 2026-12-02

MyPowerShell becomes **mywindows**: the launcher-and-bundles design of
[mypctools](https://github.com/reisset/mypctools), ported to Windows.

### Added
- **`mywindows` launcher**: a menu, plus `install`, `uninstall`, `list`, `update` and `--version`.
  The CLI checks every bundle name before running anything, tries every bundle, and exits
  non-zero if any failed.
- **Bootstrap installer**: `irm …/install.ps1 | iex` installs Git and PowerShell 7 if
  missing, clones the repo to `~\.local\share\mywindows` and adds `~\.local\bin\mywindows.cmd`.
- **`mywindows update`**: force-syncs the installed copy to `origin/main`, then quietly
  re-runs installed AutoSync bundles (Fastfetch, Claude).
- **Claude bundle** (ported from mypctools): global `CLAUDE.md`, Explore and maker agents
  (maker can also use the PowerShell tool), the claude-powerline statusline,
  `CLAUDE_CODE_SUBAGENT_MODEL=sonnet`, and a `cdsp` shortcut.
- **Fastfetch bundle** (ported from mypctools): tree-style config, with Windows disk paths.
- **LitePSH native prompt**: the same two-line look, drawn by PowerShell without starting
  a process. Each Enter takes under 1 ms instead of ~130 ms with starship, and a new tab
  can take input ~200 ms sooner (738 → 536 ms on the reference machine).
  `theme <name>` now recolors the open session too.
- **LitePSH auto-ls**: changing directory (`cd`, `z`, `..`, `Pop-Location`) lists the new
  one with eza, and zoxide learns it in the background.
- **LitePSH**: micro (also behind `vim`/`nano`), tealdeer (`tldr`) and gh.
- `scripts/litepsh/bench.ps1`: a new-tab benchmark that runs in real console windows.
- **CI**: every script must parse, pass PSScriptAnalyzer, and follow the encoding rule.

### Changed
- The shell setup is now the **LitePSH** bundle (`scripts/litepsh/`). Its configs moved there
  from `configs/` and `docs/`. `$PROFILE` now loads a small stub in `~\.local\share\litepsh`
  instead of a repo path, and the installer removes the old MyPowerShell hook itself.
- Reinstalling (or running headless) keeps the current Windows Terminal theme instead of
  resetting it to Tokyo Night.
- Uninstalling runs in a child process, so it asks you to open a new tab instead of
  resetting the current one.
- JSON files (Windows Terminal, Claude Code) are written as UTF-8 without a BOM.
- LitePSH caches its tool aliases and zoxide's init in `~\.local\share\litepsh`, one file
  per PATH, instead of 7-day caches in `%TEMP%`.
- LitePSH needs PSReadLine 2.2.6 or later, which turns inline history prediction on by default.

### Removed
- **yazi** and its `y` wrapper. If you no longer want it, run `scoop uninstall yazi`.
- **starship** and the five `starship-*.toml` configs. LitePSH no longer installs or loads
  starship. An existing install and `~\.config\starship.toml` are left alone, since other
  shells may use them. To remove it, run `winget uninstall Starship.Starship`.
- The monolithic `install.ps1` / `uninstall.ps1` at the repo root. Those names now belong to
  the bootstrap.

### Fixed
- `ls` now runs eza. `ls` is a built-in PowerShell alias, and aliases win over functions, so
  the old `function ls` was never reached.
- `theme <name>` no longer reorders Windows Terminal's color schemes.
- The profile no longer errors on every `pwsh -Command` call. Inline prediction is only
  enabled when output goes to a real console.

## [2.2.0] and earlier

MyPowerShell, the single-script predecessor: one `install.ps1` that set up starship,
zoxide, yazi and the Windows Terminal themes. Those entries described files that no
longer exist; they are in the git history before `88c561b`.
