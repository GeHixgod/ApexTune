# Перегляд .reg до імпорту: що додасться, зміниться й зникне. Файл лише читаємо.

function ConvertFrom-RegHex([string]$Type, [string]$Hex, [bool]$Ansi) {
    $clean = $Hex -replace '[\s\\]', ''
    if ($clean -notmatch '^([0-9a-fA-F]{1,2}(,[0-9a-fA-F]{1,2})*,?)?$') { return $null }
    [byte[]]$bytes = @($clean -split ',' | Where-Object { $_ } | ForEach-Object { [Convert]::ToByte($_, 16) })
    $enc = if ($Ansi) { [Text.Encoding]::Default } else { [Text.Encoding]::Unicode }
    switch ($Type) {
        '1' { return @{ Kind = 'String'; Text = $enc.GetString($bytes).TrimEnd([char]0) } }
        '2' { return @{ Kind = 'ExpandString'; Text = $enc.GetString($bytes).TrimEnd([char]0) } }
        '7' { return @{ Kind = 'MultiString'; Text = $enc.GetString($bytes).TrimEnd([char]0) -replace "`0", "`n" } }
        '4' { if ($bytes.Count -eq 4) { return @{ Kind = 'DWord'; Text = [string][BitConverter]::ToInt32($bytes, 0) } } }
        'b' { if ($bytes.Count -eq 8) { return @{ Kind = 'QWord'; Text = [string][BitConverter]::ToInt64($bytes, 0) } } }
    }
    return @{ Kind = 'Binary'; Text = $bytes -join ',' }
}

# Розбирає файл на дії. Bad: Windows такий файл не імпортує. Unread: рядки, які розпізнати не вдалося
function Read-RegFile([string]$Path) {
    $out = @{ Name = Split-Path $Path -Leaf; Bad = $false; Unread = 0; Acts = New-Object Collections.ArrayList }
    try { $bytes = [IO.File]::ReadAllBytes($Path) } catch { $out.Bad = $true; return $out }
    $enc = if ($bytes.Length -gt 1 -and $bytes[0] -eq 0xFF -and $bytes[1] -eq 0xFE) { [Text.Encoding]::Unicode }
        elseif ($bytes.Length -gt 2 -and $bytes[0] -eq 0xEF -and $bytes[1] -eq 0xBB) { [Text.Encoding]::UTF8 } else { [Text.Encoding]::Default }
    $lines = $enc.GetString($bytes).TrimStart([char]0xFEFF) -split '\r?\n'
    $at = 0; while ($at -lt $lines.Count -and -not $lines[$at].Trim()) { $at++ }
    $head = if ($at -lt $lines.Count) { $lines[$at].Trim() } else { '' }
    if ($head -notin 'Windows Registry Editor Version 5.00', 'REGEDIT4') { $out.Bad = $true; return $out }
    $ansi = $head -eq 'REGEDIT4'; $key = $null
    $plain = { param($Text) $Text -replace '\\(["\\])', '$1' }
    for ($at++; $at -lt $lines.Count; $at++) {
        $line = $lines[$at].Trim()
        if (-not $line -or $line.StartsWith(';')) { continue }
        if ($line -match '^\[(-?)((?:HKEY_|HK)[^\\\]]+(?:\\.*)?)\]\s*(;.*)?$') {
            $key = $Matches[2].TrimEnd('\')
            [void]$out.Acts.Add(@{ Op = $(if ($Matches[1]) { 'delkey' } else { 'key' }); Path = $key })
            if ($Matches[1]) { $key = $null }
            continue
        }
        if (-not $key -or $line -notmatch '^(@|"((?:[^"\\]|\\.)*)")\s*=\s*(.*)$') { $out.Unread++; continue }
        $name = if ($Matches[1] -eq '@') { '' } else { & $plain $Matches[2] }
        $value = $Matches[3]; $got = $null
        if ($value -match '^-\s*(;.*)?$') { [void]$out.Acts.Add(@{ Op = 'del'; Path = $key; Name = $name }); continue }
        if ($value -match '^"((?:[^"\\]|\\.)*)"\s*(;.*)?$') { $got = @{ Kind = 'String'; Text = & $plain $Matches[1] } }
        elseif ($value -match '^dword:\s*([0-9a-fA-F]{1,8})\s*(;.*)?$') { $got = @{ Kind = 'DWord'; Text = [string][BitConverter]::ToInt32([BitConverter]::GetBytes([Convert]::ToUInt32($Matches[1], 16)), 0) } }
        elseif ($value -match '^hex(?:\(([0-9a-fA-F]+)\))?:(.*)$') {
            $type = ([string]$Matches[1]).ToLowerInvariant(); $hex = $Matches[2]
            # довгі значення продовжуються на наступному рядку після «\»
            while ($hex.TrimEnd().EndsWith('\') -and $at + 1 -lt $lines.Count) { $at++; $hex = $hex.TrimEnd().TrimEnd('\') + $lines[$at].Trim() }
            $got = ConvertFrom-RegHex $type ($hex -replace ';.*$', '') $ansi
        }
        if ($got) { [void]$out.Acts.Add(@{ Op = 'set'; Path = $key; Name = $name; Kind = $got.Kind; Text = $got.Text }) } else { $out.Unread++ }
    }
    return $out
}

# Порівнює файли з реєстром у порядку імпорту: наступний файл уже бачить зміни попереднього.
# What: add, change, del, delkey, newkey, same
function Get-RegPreview([string[]]$Files) {
    $sim = @{}; $dead = New-Object Collections.ArrayList; $made = @{}
    $under = { param($Path) foreach ($d in $dead) { if ("$Path\".StartsWith("$d\", [StringComparison]::OrdinalIgnoreCase)) { return $true } }; return $false }
    foreach ($file in $Files) {
        $read = Read-RegFile $file; $rows = New-Object Collections.ArrayList; $filled = @{}
        foreach ($a in $read.Acts) { if ($a.Op -eq 'set') { $filled[$a.Path] = $true } }
        foreach ($a in $read.Acts) {
            $real = "Registry::$($a.Path -replace '^HKLM', 'HKEY_LOCAL_MACHINE' -replace '^HKCU', 'HKEY_CURRENT_USER' -replace '^HKCR', 'HKEY_CLASSES_ROOT' -replace '^HKU(?=\\|$)', 'HKEY_USERS' -replace '^HKCC', 'HKEY_CURRENT_CONFIG')"
            $there = $made[$real] -or (-not (& $under $real) -and (Test-Path -LiteralPath $real))
            if ($a.Op -eq 'delkey') {
                if ($there) { [void]$rows.Add([pscustomobject]@{ What = 'delkey'; Path = $a.Path; Name = ''; Now = ''; New = '' }) } else { [void]$rows.Add([pscustomobject]@{ What = 'same'; Path = $a.Path; Name = ''; Now = ''; New = '' }) }
                foreach ($id in @($sim.Keys | Where-Object { $_.StartsWith("$real\", [StringComparison]::OrdinalIgnoreCase) -or $_.StartsWith("$real|", [StringComparison]::OrdinalIgnoreCase) })) { $sim.Remove($id) }
                foreach ($id in @($made.Keys | Where-Object { "$_\".StartsWith("$real\", [StringComparison]::OrdinalIgnoreCase) })) { $made.Remove($id) }
                [void]$dead.Add($real); continue
            }
            if ($a.Op -eq 'key') {
                if (-not $there -and -not $filled[$a.Path]) { [void]$rows.Add([pscustomobject]@{ What = 'newkey'; Path = $a.Path; Name = ''; Now = ''; New = '' }) }
                $made[$real] = $true; continue
            }
            $id = "$real|$($a.Name)"
            $now = if ($sim.ContainsKey($id)) { $sim[$id] } elseif (& $under $real) { @{ Text = '<absent>'; Kind = '' } } else { Read-RegText $real $a.Name }
            $new = if ($a.Op -eq 'del') { @{ Text = '<absent>'; Kind = '' } } else { @{ Text = $a.Text; Kind = $a.Kind } }
            $what = if ($now.Text -ceq $new.Text -and $now.Kind -eq $new.Kind) { 'same' } elseif ($new.Text -eq '<absent>') { 'del' } elseif ($now.Text -eq '<absent>') { 'add' } else { 'change' }
            [void]$rows.Add([pscustomobject]@{ What = $what; Path = $a.Path; Name = $a.Name; Now = $now.Text; New = $new.Text })
            $sim[$id] = $new
        }
        [pscustomobject]@{ Name = $read.Name; Bad = $read.Bad; Unread = $read.Unread; Rows = @($rows) }
    }
}
