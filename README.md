<div align="center">

# mywindows

**PowerShell scripts for setting up fresh Windows machines.**

[![License](https://img.shields.io/badge/license-MIT-blue?style=for-the-badge&labelColor=0a0a0c)](LICENSE)

</div>

---

## Quick Start

```powershell
irm https://raw.githubusercontent.com/reisset/mywindows/main/install.ps1 | iex
mywindows
```

Or skip the menu and install bundles directly:

```powershell
mywindows install litepsh fastfetch claude
mywindows list
mywindows update
```

Rather read it first? `git clone https://github.com/reisset/mywindows`, look through
`install.ps1`, then run it: it sets up the same installed copy.

Uninstall: `irm https://raw.githubusercontent.com/reisset/mywindows/main/uninstall.ps1 | iex`

---

## My Scripts

- **LitePSH** — PowerShell with modern CLI tools (eza, bat, fzf, ripgrep, fd, zoxide, micro, tealdeer, gh), a native prompt that renders in under a millisecond, `ls` after every `cd`, JetBrainsMono Nerd Font and five themes for Windows Terminal: `theme tokyo|htb|matrix|kanagawa|ubuntu`.
- **Fastfetch** — Tree-style layout, nerd font icons.
- **Firefox** — `user.js` for the default profile: no telemetry, AI features or sponsored content, HTTPS-only, encrypted DNS (Quad9), ProtonPass instead of the password manager. Re-synced on update. Open Firefox once first.
- **Claude Setup** — Claude Code global `CLAUDE.md`, Explore/maker agents, statusline, default preferences and `cdsp` shortcut.

### LitePSH cheat sheet

| Command | Runs |
|---------|------|
| `ls` / `ll` / `la` / `lt` | eza: icons / long / hidden / tree |
| `cat` | bat |
| `grep` | rg (rg flags) |
| `find` | fd (fd flags) |
| `vim` / `nano` | micro |
| `z <dir>` / `zi` | zoxide jump / interactive |
| `tldr <cmd>` | tealdeer |
| `..` `...` `....` | up 1/2/3 levels |
| `theme <name>` | tokyo, htb, matrix, kanagawa, ubuntu |

`Ctrl+R` fuzzy history, `Ctrl+T` fuzzy file picker, `→` accepts the grey suggestion.
PowerShell's own commands (`gci`, `gc`, `sls`, `cd`) are untouched.

---

## Requirements

Windows 11 (or 10) with winget. The installer adds Git and PowerShell 7 if they're
missing; Windows may ask once to approve those two. Everything else installs per user,
and nothing runs as administrator.

---

<div align="center">
MIT — <a href="https://github.com/reisset">Reisset</a>
</div>
