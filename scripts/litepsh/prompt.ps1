# LitePSH prompt, pure PowerShell:
#
#   ┌─ 󰍲 user in ~\repo\dir on  branch  venv took 3s
#   └─❯
#
# It never starts a process to draw itself: the git branch comes from reading
# .git\HEAD, not from git.exe. starship took 65-140 ms per Enter on Windows;
# this takes well under a millisecond. Glyphs are code points because editors
# silently drop Nerd Font characters (the old starship configs lost theirs).

$LitePSHGlyph = @{
    Os     = [char]::ConvertFromUtf32(0xF0372)  # nf-md-microsoft_windows
    Branch = [string][char]0xE0A0               # nf-pl-branch
    Venv   = [string][char]0xE73C               # nf-dev-python
    Arrow  = [string][char]0x276F               # heavy right angle
    Line   = [string][char]0x2500
    Dot    = [string][char]0x2219
}
$LitePSHCorners = @{
    square = @([string][char]0x250C, [string][char]0x2514)
    round  = @([string][char]0x256D, [string][char]0x2570)
}

# PSReadLine's live options: setting a property here costs nothing, while
# Set-PSReadLineOption is a cmdlet call
$LitePSHReadLine = [Microsoft.PowerShell.PSConsoleReadLine]::GetOptions()

# The prompt's pieces, pre-rendered for the current theme. The profile runs in
# the global scope, so filling this table (not reassigning it) reaches the
# prompt from anywhere, including the `theme` function.
$LitePSHStyle = @{}

function Set-LitePSHTheme([string]$Name) {
    if (-not $LitePSHThemes.Contains($Name)) { $Name = 'tokyo' }
    $t = $LitePSHThemes[$Name]
    $c = $LitePSHCorners[$t.Corner]
    $e = [char]27
    $g = $LitePSHGlyph
    $LitePSHStyle.Theme = $Name
    $LitePSHStyle.Top = "$e[$($t.Frame)m$($c[0])$($g.Line)$e[0m $e[$($t.Os)m$($g.Os)$e[0m $e[$($t.User)m$env:USERNAME$e[0m in $e[$($t.Dir)m"
    $LitePSHStyle.Branch = "$e[0m on $e[$($t.Branch)m$($g.Branch) "
    $LitePSHStyle.Venv = "$e[0m $e[$($t.Venv)m$($g.Venv) "
    $LitePSHStyle.Took = "$e[0m took $e[1;33m"
    $LitePSHStyle.Ok = "$e[0m`n$e[$($t.Frame)m$($c[1])$($g.Line)$e[1;32m$($g.Arrow)$e[0m "
    $LitePSHStyle.Fail = "$e[0m`n$e[$($t.Frame)m$($c[1])$($g.Line)$e[1;31m$($g.Arrow)$e[0m "
}

# The repo root and git dir above $Dir, following a .git file (worktrees,
# submodules) to the real git dir
function Find-LitePSHGit([string]$Dir) {
    while ($Dir) {
        $dotGit = [IO.Path]::Combine($Dir, '.git')
        if ([IO.Directory]::Exists($dotGit)) { return @($Dir, $dotGit) }
        if ([IO.File]::Exists($dotGit)) {
            $text = [IO.File]::ReadAllText($dotGit).Trim()
            if ($text.StartsWith('gitdir:')) {
                $gitDir = $text.Substring(7).Trim()
                if (-not [IO.Path]::IsPathRooted($gitDir)) { $gitDir = [IO.Path]::GetFullPath([IO.Path]::Combine($Dir, $gitDir)) }
                return @($Dir, $gitDir)
            }
        }
        $Dir = [IO.Path]::GetDirectoryName($Dir)
    }
}

# Branch name, or the short commit when HEAD is detached
function Get-LitePSHBranch([string]$GitDir) {
    $headFile = [IO.Path]::Combine($GitDir, 'HEAD')
    if (-not [IO.File]::Exists($headFile)) { return }
    $head = [IO.File]::ReadAllText($headFile).Trim()
    if ($head.StartsWith('ref: refs/heads/')) { return $head.Substring(16) }
    if ($head.StartsWith('ref: ')) { return $head.Substring(5) }
    if ($head.Length -ge 7) { return $head.Substring(0, 7) }
}

# starship's directory rules: inside a repo the path starts at the repo's
# folder, otherwise ~ stands for home; then the last 3 parts are kept.
function Format-LitePSHPath([string]$Path, [string]$RepoRoot) {
    if ($RepoRoot) {
        $Path = [IO.Path]::GetFileName($RepoRoot) + $Path.Substring($RepoRoot.Length)
    } elseif ($Path.StartsWith($HOME, [StringComparison]::OrdinalIgnoreCase) -and
              ($Path.Length -eq $HOME.Length -or $Path[$HOME.Length] -eq '\')) {
        $Path = '~' + $Path.Substring($HOME.Length)
    }
    $parts = $Path.Split([char]'\', [StringSplitOptions]::RemoveEmptyEntries)
    if ($parts.Count -gt 3) { return $parts[-3..-1] -join '\' }
    $Path
}

function Format-LitePSHDuration([TimeSpan]$D) {
    $s = ''
    if ($D.Days) { $s += "$($D.Days)d" }
    if ($D.Hours) { $s += "$($D.Hours)h" }
    if ($D.Minutes) { $s += "$($D.Minutes)m" }
    $s + "$($D.Seconds)s"
}

# A process started without redirection shares this console, so eza still
# sees a terminal (colors, icons). zoxide gets no window and isn't waited on.
function Start-LitePSHProcess([string]$Exe, [string]$Arguments, [string]$Dir, [switch]$Wait) {
    $psi = [Diagnostics.ProcessStartInfo]::new($Exe, $Arguments)
    $psi.UseShellExecute = $false
    $psi.WorkingDirectory = $Dir
    if (-not $Wait) { $psi.CreateNoWindow = $true }
    try {
        $p = [Diagnostics.Process]::Start($psi)
        if ($Wait) { $p.WaitForExit() }
    } catch { }
}

# Runs once per directory change (cd, z, zi, .., Push/Pop-Location), never on
# the first prompt: teach zoxide the directory, then list it like LiteBash does.
function Invoke-LitePSHDirChange([string]$Path) {
    if ($LitePSHZoxide) {
        # A trailing backslash would escape the closing quote (C:\)
        $quoted = if ($Path.EndsWith('\')) { "`"$Path\`"" } else { "`"$Path`"" }
        Start-LitePSHProcess $LitePSHZoxide "add -- $quoted" $Path
    }
    if ($LitePSHEza) {
        Start-LitePSHProcess $LitePSHEza '-lh --group-directories-first --icons=auto .' $Path -Wait
    }
}

# History is always empty while the profile runs
$LitePSHPromptState = @{
    Dir     = if ($PWD.Provider.Name -eq 'FileSystem') { $PWD.ProviderPath } else { $PWD.Path }
    History = $null
}

function global:prompt {
    $ok = $?
    $state = $LitePSHPromptState
    $style = $LitePSHStyle
    $here = $PWD
    $fs = $here.Provider.Name -eq 'FileSystem'
    $path = if ($fs) { $here.ProviderPath } else { $here.Path }

    if ($path -ne $state.Dir) {
        $state.Dir = $path
        if ($fs) { Invoke-LitePSHDirChange $path }
    }

    # A blank line between prompts, but not at the top of a cleared screen
    $top = try { $Host.UI.RawUI.CursorPosition.Y -gt 0 } catch { $true }
    $out = [Text.StringBuilder]::new()
    if ($top) { [void]$out.Append("`n") }

    $git = if ($fs) { Find-LitePSHGit $path }
    [void]$out.Append($style.Top).Append((Format-LitePSHPath $path $(if ($git) { $git[0] })))
    if ($git) {
        $branch = Get-LitePSHBranch $git[1]
        if ($branch) { [void]$out.Append($style.Branch).Append($branch) }
    }
    if ($env:VIRTUAL_ENV) { [void]$out.Append($style.Venv).Append([IO.Path]::GetFileName($env:VIRTUAL_ENV)) }

    $last = Get-History -Count 1
    if ($last -and $last.Id -ne $state.History) {
        $state.History = $last.Id
        $took = $last.EndExecutionTime - $last.StartExecutionTime
        if ($took.TotalSeconds -ge 2) { [void]$out.Append($style.Took).Append((Format-LitePSHDuration $took)) }
    }
    [void]$out.Append($(if ($ok) { $style.Ok } else { $style.Fail }))

    # PSReadLine redraws from the prompt's first line, so it must know how many
    # lines sit above the input line
    $LitePSHReadLine.ExtraPromptLineCount = if ($top) { 2 } else { 1 }
    $out.ToString()
}
