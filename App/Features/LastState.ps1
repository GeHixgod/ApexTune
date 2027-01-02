# Стан пунктів із минулої перевірки: вікно показує його одразу, а Windows перевіряє вже у фоні.
# Data\Seen.json лише для показу. Перед застосуванням вибрані пункти завжди перевіряються наново.
$SeenFile = Join-Path $Root 'Data\Seen.json'

# $State: At (коли перевірено), Applied, Unsure і Useless (ключ -> чому), Picks, Laptop, Pc
function Save-LastState([hashtable]$State) {
    try {
        $me = Get-PcIdentity
        Set-FileSafely $SeenFile ([ordered]@{
            App = 'ApexTune'; User = $me.User; Machine = $me.Machine; Language = $script:Language; At = ([datetime]$State.At).ToString('s')
            Applied = @($State.Applied | Where-Object { $_ } | Sort-Object); Unsure = $State.Unsure; Useless = $State.Useless; Picks = $State.Picks; Laptop = [bool]$State.Laptop; Pc = $State.Pc; Daily = $State.Daily
        } | ConvertTo-Json -Depth 4)
    } catch { Save-Fault 'Стан для наступного запуску' $_ }
}

# $null, якщо показувати нічого: перший запуск, інший обліковий запис чи ПК або зіпсований файл
function Read-LastState([string[]]$Keys) {
    if (-not [IO.File]::Exists($SeenFile)) { return $null }
    try {
        $s = [IO.File]::ReadAllText($SeenFile) | ConvertFrom-Json -ErrorAction Stop
        $me = Get-PcIdentity
        if ($s.App -ne 'ApexTune' -or $s.User -ne $me.User -or $s.Machine -ne $me.Machine -or $null -eq $s.PSObject.Properties['Applied']) { return $null }
        $at = [datetime]::ParseExact($(if ($s.At -is [datetime]) { $s.At.ToString('s') } else { [string]$s.At }), 's', [Globalization.CultureInfo]::InvariantCulture)
        $out = @{ At = $at; Applied = @($s.Applied | Where-Object { $_ -and $_ -in $Keys }); Unsure = @{}; Useless = @{}; Picks = $s.Picks; Laptop = [bool]$s.Laptop; Pc = $s.Pc; Daily = @{} }
        foreach ($n in 'Free', 'Clean', 'Disks') { if ($null -ne $s.Daily.$n) { $out.Daily[$n] = if ($s.Daily.$n -is [datetime]) { $s.Daily.$n.ToString('s') } else { $s.Daily.$n } } }
        # пояснення записано мовою, яка була тоді
        if ($s.Language -eq $script:Language) {
            foreach ($n in 'Unsure', 'Useless') { foreach ($p in @($s.$n.PSObject.Properties)) { if ($p -and $p.Name -in $Keys) { $out[$n][$p.Name] = [string]$p.Value } } }
        }
        return $out
    } catch { return $null }
}

# «о 18:30» для сьогодні, інакше з датою
function Format-CheckTime([datetime]$At) { if ($At.Date -eq (Get-Date).Date) { "о $($At.ToString('HH:mm'))" } else { "$($At.ToString('dd.MM')) о $($At.ToString('HH:mm'))" } }
