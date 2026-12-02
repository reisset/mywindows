# New-tab benchmark: opens real (minimized) pwsh windows, so the profile runs
# exactly as it does in a Windows Terminal tab, and prints medians in ms:
#   startup  process start -> profile done
#   first    the host's first prompt call (starship paid its spawn here)
#   ready    startup + first: when the tab can take input
#   prompt   one prompt render after the first
# Compare with -NoProfile, the floor. Start it from a fresh tab: the windows
# inherit its PATH, and LitePSH keeps one generated init per PATH.

param([int]$Runs = 7, [switch]$NoProfile, [string]$Out)

if ($Out) {
    # Inside a window, right after the profile
    $startup = ([DateTime]::Now - (Get-Process -Id $PID).StartTime).TotalMilliseconds
    $sw = [Diagnostics.Stopwatch]::StartNew()
    $null = prompt
    $first = $sw.Elapsed.TotalMilliseconds
    $times = 1..21 | ForEach-Object { (Measure-Command { $null = prompt }).TotalMilliseconds } | Sort-Object
    "$startup;$first;$($times[10]);$($Error.Count)" | Set-Content $Out
    exit
}

function Get-Median($Values) {
    $sorted = @($Values | Sort-Object)
    $sorted[[int][Math]::Floor($sorted.Count / 2)]
}

$rows = foreach ($i in 0..$Runs) {
    $file = Join-Path $env:TEMP "litepsh-bench-$PID-$i.txt"
    $argv = @('-NoLogo') + $(if ($NoProfile) { '-NoProfile' }) + @('-NoExit', '-File', "`"$PSCommandPath`"", '-Out', "`"$file`"")
    $p = Start-Process pwsh -ArgumentList $argv -WindowStyle Minimized -PassThru
    $deadline = (Get-Date).AddSeconds(30)
    while (-not (Test-Path $file) -and (Get-Date) -lt $deadline) { Start-Sleep -Milliseconds 50 }
    Start-Sleep -Milliseconds 200
    Stop-Process -Id $p.Id -Force -ErrorAction SilentlyContinue
    if (-not (Test-Path $file)) { Write-Warning "Run $i timed out"; continue }
    $f = (Get-Content $file) -split ';'
    Remove-Item $file -Force
    # Run 0 only warms the disk cache and LitePSH's generated init
    if ($i -gt 0) {
        [pscustomobject]@{ Startup = [double]$f[0]; First = [double]$f[1]; Prompt = [double]$f[2]; Errors = [int]$f[3] }
    }
}
if (-not $rows) { Write-Error 'No run finished'; exit 1 }

'startup {0:N0}  first {1:N0}  ready {2:N0}  prompt {3:N2}  (median of {4}{5})' -f
    (Get-Median $rows.Startup), (Get-Median $rows.First), (Get-Median ($rows | ForEach-Object { $_.Startup + $_.First })),
    (Get-Median $rows.Prompt), @($rows).Count, $(if (($rows.Errors | Measure-Object -Maximum).Maximum) { ', profile errors!' } else { '' })
