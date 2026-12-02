# LitePSH Quick Reference

PowerShell's own commands are untouched: `Get-ChildItem`/`gci`, `Get-Content`/`gc`,
`Select-String`/`sls` and `Set-Location`/`cd` work as on any Windows machine.

## Replacements
| Command | Tool | Description |
|---------|------|-------------|
| `ls` | eza | Listing with icons |
| `ll` | eza -al | Long listing, directories first |
| `la` | eza -a | Include hidden files |
| `lt` | eza --tree | Tree view, 2 levels |
| `cat` | bat | Syntax highlighting |
| `grep` | rg | ripgrep (rg flags, not grep's) |
| `find` | fd | Fast file finder (fd flags) |
| `vim` / `nano` | micro | Easy editor |

## Standalone Tools
| Command | Description |
|---------|-------------|
| `z <dir>` | Smart jump (zoxide) |
| `zi` | Interactive jump (zoxide + fzf) |
| `tldr <cmd>` | Quick examples (tealdeer) |
| `gh` | GitHub CLI |
| `theme <name>` | tokyo, htb, matrix, kanagawa, ubuntu |

## Keys
- `Ctrl+R` = fuzzy history search (fzf)
- `Ctrl+T` = fuzzy file picker (fzf)
- `→` / `End` = accept the grey history suggestion

## Navigation
`..` `...` `....` = up 1/2/3 levels

Changing directory (`cd`, `z`, `..`, `Pop-Location`) lists the new one with eza
and teaches zoxide about it.
