# Відкат імпортованих .reg: перед імпортом записуємо в історію, що файл змінить.
# Два види записів: fileval (значення, «тип|текст») і filekey (сам розділ: <present> або <absent>).

# Значення разом із типом: "1" і dword:1 це різні речі. Помилка доступу тут не те саме, що «немає», тому виняток не ховаємо
function Read-RegMark([string]$Path, [string]$Name) {
    $key = Open-RegKey $Path
    if (-not $key) { return '<absent>' }
    try { return Get-KeyMark $key $Name } finally { $key.Close() }
}
function Get-KeyMark($Key, [string]$Name) {
    $value = $Key.GetValue($Name, $null, 'DoNotExpandEnvironmentNames')
    if ($null -eq $value) { return '<absent>' }
    $kind = [string]$Key.GetValueKind($Name)
    $text = if ($kind -eq 'MultiString') { @($value) -join "`n" } elseif ($value -is [byte[]]) { $value -join ',' } else { [string]$value }
    return "$kind|$text"
}

function Write-RegMark([string]$Path, [string]$Name, [string]$Mark) {
    if ($Mark -eq '<absent>') {
        $key = Open-RegKey $Path -Write
        if ($key) { try { $key.DeleteValue($Name, $false) } finally { $key.Close() } }
        return
    }
    $kind, $text = $Mark -split '\|', 2
    $value = switch ($kind) {
        'DWord'       { [int]$text }
        'QWord'       { [long]$text }
        'MultiString' { , [string[]]@(if ($text -ne '') { $text -split "`n" }) }
        { $_ -in 'Binary', 'None' } { , [byte[]]@($text -split ',' | Where-Object { $_ -ne '' }) }
        default       { $text }
    }
    $key = Open-RegKey $Path -Create
    try { $key.SetValue($Name, $value, [Microsoft.Win32.RegistryValueKind]$kind) } finally { $key.Close() }
}

# Прибирає розділ, який створив файл. $false: у ньому вже є чужі дані, тому його лишено
function Remove-EmptyKey([string]$Path) {
    $key = Open-RegKey $Path
    if (-not $key) { return $true }
    try { if ($key.SubKeyCount -or $key.ValueCount) { return $false } } finally { $key.Close() }
    $up = Open-RegKey (Split-RegPath $Path).Up -Write
    try { $up.DeleteSubKey((Split-RegPath $Path).Leaf, $false) } finally { $up.Close() }
    return $true
}
# Split-Path вважає «/» роздільником, а в реєстрі це звичайна літера
function Split-RegPath([string]$Path) { $n = $Path.LastIndexOf('\'); @{ Up = $Path.Substring(0, $n); Leaf = $Path.Substring($n + 1) } }

# Що змінить файл, порівняно з реєстром зараз. Rows: Type, Target, Name, Old, New; Lost: скільки змін повернути не вийде.
# Розділи йдуть від батьківських до вкладених, значення після них: відкат читає список з кінця
function Get-RegUndoRows([string]$File, [int]$Limit = 20000) {
    $read = Read-RegFile $File
    $out = @{ Rows = @(); Lost = [int]$read.Unread }
    if ($read.Bad) { return $out }
    $keys = [ordered]@{}; $vals = [ordered]@{}
    $there = { param($p) if ($keys.Contains($p)) { return $keys[$p].New }; $k = Open-RegKey $p; if ($k) { $k.Close(); $true } else { $false } }
    $touch = {
        param($p, $n)
        $id = "$p|$n"
        if (-not $vals.Contains($id)) { $was = Read-RegMark $p $n; $vals[$id] = @{ Path = $p; Name = $n; Old = $was; New = $was } }
        $vals[$id]
    }
    foreach ($a in $read.Acts) {
        $path = ([string]$a.Path) -replace '^(HKEY_CURRENT_USER|HKCU)(?=\\|$)', 'HKCU:' -replace '^(HKEY_LOCAL_MACHINE|HKLM)(?=\\|$)', 'HKLM:' -replace '^HKCR(?=\\|$)', 'HKEY_CLASSES_ROOT' -replace '^HKU(?=\\|$)', 'HKEY_USERS' -replace '^HKCC(?=\\|$)', 'HKEY_CURRENT_CONFIG' -replace '^HKEY_', 'Registry::HKEY_'
        if ($a.Op -eq 'delkey') {
            $todo = New-Object 'Collections.Generic.Stack[string]'; $todo.Push($path)
            while ($todo.Count) {
                $p = $todo.Pop(); $k = Open-RegKey $p
                if (-not $k) { continue }
                try {
                    if ($keys.Contains($p)) { $keys[$p].New = $false } else { $keys[$p] = @{ Path = $p; Old = $true; New = $false } }
                    foreach ($n in $k.GetValueNames()) { $id = "$p|$n"; if (-not $vals.Contains($id)) { $vals[$id] = @{ Path = $p; Name = $n; Old = (Get-KeyMark $k $n); New = '' } } }
                    foreach ($n in $k.GetSubKeyNames()) { $todo.Push("$p\$n") }
                } finally { $k.Close() }
                if ($vals.Count + $keys.Count -gt $Limit) { throw 'файл видаляє завеликий розділ реєстру' }
            }
            foreach ($x in $keys.Values) { if ("$($x.Path)\".StartsWith("$path\", [StringComparison]::OrdinalIgnoreCase)) { $x.New = $false } }
            foreach ($x in $vals.Values) { if ("$($x.Path)\".StartsWith("$path\", [StringComparison]::OrdinalIgnoreCase)) { $x.New = '<absent>' } }
            continue
        }
        if ($a.Op -eq 'del') { (& $touch $path $a.Name).New = '<absent>'; continue }
        # розділ разом із батьківськими, яких ще немає
        $new = @(); $p = $path
        while ($p.Contains('\') -and -not (& $there $p)) { $new = @($p) + $new; $p = (Split-RegPath $p).Up }
        foreach ($n in $new) { if ($keys.Contains($n)) { $keys[$n].New = $true } else { $keys[$n] = @{ Path = $n; Old = $false; New = $true } } }
        if ($a.Op -eq 'set') { (& $touch $path $a.Name).New = "$($a.Kind)|$($a.Text)" }
    }
    $say = { param([bool]$On) if ($On) { '<present>' } else { '<absent>' } }
    $out.Rows = @(
        foreach ($x in $keys.Values) { if ($x.Old -ne $x.New) { @{ Type = 'filekey'; Target = $x.Path; Name = ''; Old = (& $say $x.Old); New = (& $say $x.New) } } }
        foreach ($x in $vals.Values) {
            if ($x.Old -ceq $x.New) { continue }
            # рідкісні службові типи .NET записати не вміє
            if ($x.Old -like 'Unknown|*') { $out.Lost++; continue }
            @{ Type = 'fileval'; Target = $x.Path; Name = $x.Name; Old = $x.Old; New = $x.New }
        })
    return $out
}

# Записує зміни файлу в журнал ДО імпорту. $Key: під цим іменем файл видно в історії
function Save-RegUndo([string]$File, [string]$Key) {
    $plan = Get-RegUndoRows $File
    if ($plan.Lost) { $script:RegLost = @($script:RegLost | Where-Object { $_ }) + @([ordered]@{ K = $Key; N = $plan.Lost }) }
    if (-not $plan.Rows.Count) { return $plan }
    $time = (Get-Date).ToString('s')
    $plan.Rows | ForEach-Object { [pscustomobject]@{ Type = $_.Type; Target = $_.Target; Name = $_.Name; Kind = ''; Old = $_.Old; Item = $Key; New = $_.New; OldKind = ''; Undone = ''; Time = $time } } |
        Export-Csv -LiteralPath $script:UndoPath -Append -NoTypeInformation -Encoding UTF8 -ErrorAction Stop
    return $plan
}
