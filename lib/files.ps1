# File helpers: config copies, JSON, $PROFILE blocks. Needs lib/print.ps1.
#
# No symlinks on Windows (they need admin or Developer Mode): configs are
# copied, and AutoSync re-copies them on every `mywindows update`.

# UTF-8 without a BOM unless asked: Windows Terminal, Claude Code and most
# tools want plain UTF-8, while Windows PowerShell 5.1 needs the BOM in scripts.
function Write-TextFile([string]$Path, [string]$Content, [switch]$Bom) {
    $dir = Split-Path $Path -Parent
    if ($dir -and -not (Test-Path $dir)) { New-Item -ItemType Directory -Path $dir -Force | Out-Null }
    [IO.File]::WriteAllText($Path, $Content, [Text.UTF8Encoding]::new([bool]$Bom))
}

function Test-FileBom([string]$Path) {
    if (-not (Test-Path $Path)) { return $false }
    $b = [IO.File]::ReadAllBytes($Path)
    $b.Length -ge 3 -and $b[0] -eq 0xEF -and $b[1] -eq 0xBB -and $b[2] -eq 0xBF
}

# Move <path> aside to <path>.backup.<date>; returns the backup's file name.
function Backup-File([string]$Path) {
    $backup = "$Path.backup.$(Get-Date -Format 'yyyyMMdd_HHmmss')"
    Move-Item -LiteralPath $Path -Destination $backup -Force
    Split-Path $backup -Leaf
}

# Copy-ConfigFile <source> <destination> [-Backup]: an identical copy is left
# alone; with -Backup a different file is moved aside first, otherwise it is
# overwritten.
function Copy-ConfigFile([string]$Source, [string]$Destination, [switch]$Backup) {
    $name = Split-Path $Destination -Leaf
    if (-not (Test-Path $Source)) {
        Write-Warn "Source not found: $Source"
        return $false
    }
    if (Test-Path $Destination) {
        if ((Get-FileHash $Source).Hash -eq (Get-FileHash $Destination).Hash) {
            Write-Ok "$name already configured"
            return $true
        }
        if ($Backup) {
            Write-Status "Backed up existing $name to: $(Backup-File $Destination)"
        }
    }
    $dir = Split-Path $Destination -Parent
    if (-not (Test-Path $dir)) { New-Item -ItemType Directory -Path $dir -Force | Out-Null }
    Copy-Item -LiteralPath $Source -Destination $Destination -Force
    Write-Ok "Installed $name"
    return $true
}

# Read-JsonFile <path>: the parsed object, or an empty object for a missing or
# empty file. Throws on invalid JSON so callers never overwrite what they
# couldn't read.
function Read-JsonFile([string]$Path) {
    if (-not (Test-Path $Path)) { return [pscustomobject]@{} }
    $text = [IO.File]::ReadAllText($Path)
    if ([string]::IsNullOrWhiteSpace($text)) { return [pscustomobject]@{} }
    $text | ConvertFrom-Json -ErrorAction Stop
}

function Write-JsonFile([string]$Path, $Object) {
    Write-TextFile $Path (($Object | ConvertTo-Json -Depth 32) + "`n")
}

# Add-JsonDefaults <path> <defaults>: fills in only the top-level keys the file
# lacks, and writes nothing if none are missing. Throws on invalid JSON.
# JsonNode, not ConvertFrom-Json: ~\.claude.json is Claude Code's own state, and
# ConvertFrom-Json rewrites dates and rejects keys that differ only in case.
function Add-JsonDefaults([string]$Path, $Defaults) {
    $text = if (Test-Path $Path) { [IO.File]::ReadAllText($Path) } else { '' }
    if ([string]::IsNullOrWhiteSpace($text)) { $text = '{}' }
    # Assigned directly: PowerShell unrolls a JsonObject a function returns
    $node = [System.Text.Json.Nodes.JsonNode]::Parse($text).AsObject()
    $changed = $false
    foreach ($p in $Defaults.PSObject.Properties) {
        if ($node.ContainsKey($p.Name)) { continue }
        $node[$p.Name] = [System.Text.Json.Nodes.JsonNode]::Parse((ConvertTo-Json -InputObject $p.Value -Compress -Depth 32))
        $changed = $true
    }
    if (-not $changed) { return }
    $options = [System.Text.Json.JsonSerializerOptions]::new()
    $options.WriteIndented = $true
    $options.Encoder = [System.Text.Encodings.Web.JavaScriptEncoder]::UnsafeRelaxedJsonEscaping
    # Swapped in whole, so a running Claude never reads half a file
    $tmp = "$Path.$PID.tmp"
    Write-TextFile $tmp ($node.ToJsonString($options) + "`n")
    [IO.File]::Move($tmp, $Path, $true)
}

# Set a property on a parsed JSON object. An existing key keeps its place in
# the file, so a re-run doesn't reshuffle the user's settings.
function Set-JsonProperty($Object, [string]$Name, $Value) {
    if ($Object.PSObject.Properties[$Name]) {
        $Object.$Name = $Value
    } else {
        $Object | Add-Member -MemberType NoteProperty -Name $Name -Value $Value
    }
}

function Remove-JsonProperty($Object, [string]$Name) {
    if ($null -ne $Object -and $Object.PSObject.Properties[$Name]) {
        $Object.PSObject.Properties.Remove($Name)
        return $true
    }
    return $false
}

# ---- $PROFILE blocks ----
# A block is a "# <Name>" marker line followed by one line of code, the same
# shape mypctools writes into ~/.bashrc.

function Read-ProfileText([string]$Path) {
    if (Test-Path $Path) { [IO.File]::ReadAllText($Path) } else { '' }
}

# Keep the profile's BOM state: never re-encode a file the user owns
function Write-ProfileText([string]$Path, [string]$Text) {
    Write-TextFile $Path $Text -Bom:(Test-FileBom $Path)
}

# Add-ProfileBlock <name> <line> [-Path]: appends the block unless <line> is
# already there.
function Add-ProfileBlock([string]$Name, [string]$Line, [string]$Path = $PROFILE) {
    $text = Read-ProfileText $Path
    if ($text.Contains($Line)) {
        Write-Status "$Name already in `$PROFILE"
        return
    }
    if ($text) {
        if (-not $text.EndsWith("`n")) { $text += "`r`n" }
        $text += "`r`n"
    }
    $text += "# $Name`r`n$Line`r`n"
    Write-ProfileText $Path $text
    Write-Ok "Added $Name to `$PROFILE"
}

# Remove-ProfileBlock <name> <regex> [-Path]: deletes the marker line and any
# line matching <regex>. True if anything was removed.
function Remove-ProfileBlock([string]$Name, [string]$Pattern, [string]$Path = $PROFILE) {
    if (-not (Test-Path $Path)) { return $false }
    $lines = [IO.File]::ReadAllLines($Path)
    $kept = @($lines | Where-Object { $_ -ne "# $Name" -and $_ -notmatch $Pattern })
    if ($kept.Count -eq $lines.Count) { return $false }
    # Drop the blank lines the removed block leaves at the end
    $end = $kept.Count
    while ($end -gt 0 -and [string]::IsNullOrWhiteSpace($kept[$end - 1])) { $end-- }
    $text = if ($end -gt 0) { ($kept[0..($end - 1)] -join "`r`n") + "`r`n" } else { '' }
    Write-ProfileText $Path $text
    return $true
}
