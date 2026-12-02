# Security Policy

mywindows installs third-party software and edits per-user configuration. This page
lists exactly what it touches, so you can decide whether to trust it.

## What gets installed, and from where

- **winget** (Microsoft's package manager) is the first choice for every tool.
- **scoop** (community manifests) is the fallback, and the source of bat, fd and the
  JetBrainsMono Nerd Font. The LitePSH installer offers to install scoop itself.
- **PowerShell Gallery**: the PSReadLine and PSFzf modules.
- **npm**: `@owloops/claude-powerline` (Claude bundle), pinned to major version 1 and
  refused if it needs a newer Node.js than the one installed.
- **GitHub**: the bootstrap clones this repository; `mywindows update` fetches from it.

No executables are downloaded directly.

## Privileges

- Nothing runs as administrator: the bootstrap and the launcher (menu, `install`,
  `uninstall`, `update`) refuse to run elevated.
- The bootstrap installs **Git** and **PowerShell 7** through winget when they are
  missing. Those two are machine-wide installers, so Windows may show a UAC prompt for
  them once. Everything else installs per user.

## What gets modified

| Where | What | Bundle |
|-------|------|--------|
| `~\.local\share\mywindows` | The installed copy of this repo, force-synced by `update` | bootstrap |
| `~\.local\bin\mywindows.cmd` | The `mywindows` command | bootstrap |
| User `PATH` | `~\.local\bin` is prepended if missing | bootstrap |
| `$PROFILE` | A `# LitePSH` block and a `# Claude Code shortcut` block | LitePSH, Claude |
| Execution policy | CurrentUser set to RemoteSigned, only if scripts can't run | LitePSH |
| `~\.local\share\litepsh` | Profile stub (the install marker) | LitePSH |
| `~\.config\starship.toml` | Prompt theme | LitePSH |
| Windows Terminal `settings.json` | Five color schemes, default scheme, font, padding (merged, other keys kept) | LitePSH |
| `~\.config\fastfetch\config.jsonc` | Config; a hand-written one is backed up first | Fastfetch |
| `~\.claude\CLAUDE.md`, `~\.claude\agents\` | Global instructions and agents; an edited `CLAUDE.md` is backed up first | Claude |
| `~\.claude\settings.json` | `statusLine` and `env.CLAUDE_CODE_SUBAGENT_MODEL` (merged, other keys kept) | Claude |
| `~\.config\claude-powerline\config.json` | Statusline look | Claude |

Every bundle has an uninstaller that reverses its own changes. Questions that remove
tools or settings default to **no**.

## Recommended practice

1. Read `install.ps1` before piping it into `iex`, or clone the repo and run it locally.
2. Back up your profile first if it holds anything you care about:
   `Copy-Item $PROFILE "$PROFILE.backup"`.
3. Personal additions belong in `$PROFILE`, not in the installed copy: `update` resets
   the copy to GitHub's `main` branch.

## Privacy

mywindows sends no telemetry and contacts nothing besides the package sources above and
GitHub. Individual tools may have their own telemetry; see their documentation.

## Reporting a vulnerability

Please don't open a public issue. Email nick.tessier@proton.me with a description, steps
to reproduce, and the impact.
