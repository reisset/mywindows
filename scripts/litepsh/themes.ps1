# LitePSH themes: prompt colors plus the Windows Terminal scheme they go with.
# Used by the prompt (litepsh.ps1) and by the installers through wt.ps1.
#
# Colors are ANSI SGR codes (1;36 = bold cyan), so each Windows Terminal
# scheme decides the actual shade. Corners: square = ┌─ └─, round = ╭─ ╰─.

# Read by prompt.ps1 and wt.ps1, so unused here
[Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSUseDeclaredVarsMoreThanAssignments', '')]
param()

$LitePSHThemes = [ordered]@{
    tokyo    = @{ Scheme = 'Tokyo Night';  Corner = 'square'; Frame = '1;36'; Os = '1;37'; User = '1;32'; Dir = '1;34'; Branch = '1;35'; Venv = '33' }
    htb      = @{ Scheme = 'Hack The Box'; Corner = 'square'; Frame = '1;32'; Os = '1;32'; User = '1;32'; Dir = '1;36'; Branch = '1;32'; Venv = '32' }
    matrix   = @{ Scheme = 'Matrix';       Corner = 'square'; Frame = '1;32'; Os = '1;32'; User = '1;32'; Dir = '1;32'; Branch = '1;32'; Venv = '32' }
    kanagawa = @{ Scheme = 'Kanagawa';     Corner = 'round';  Frame = '1;36'; Os = '1;33'; User = '1;37'; Dir = '1;34'; Branch = '1;35'; Venv = '33' }
    ubuntu   = @{ Scheme = 'Ubuntu';       Corner = 'square'; Frame = '1;36'; Os = '1;37'; User = '1;32'; Dir = '1;34'; Branch = '1;35'; Venv = '33' }
}
