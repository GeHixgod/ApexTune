# Скільки тривають кроки саме на цьому ПК: для рівної шкали й напису «Залишилося».
# Data\Times.json: ключ кроку («install|7zip.7zip») -> останні заміри: S секунд, B байтів (для очищення).
$TimesFile = Join-Path $Root 'Data\Times.json'

# Звична тривалість у секундах, доки власних замірів немає. Вона лише рухає шкалу рівніше: у «Залишилося» здогадок не показуємо
$UsualTime = @{
    'tweak|POINT' = 15; 'tweak|APPS' = 40; 'tweak|EDGEOFF' = 25; 'tweak|ONEDRIVE' = 20; 'tweak|AI_CORE' = 10; 'tweak|SYSREPAIR' = 900; 'tweak|TRIM' = 60; 'tweak|RSTORAGE' = 10
    'tweak|PCREPORT' = 20; 'tweak|NETTEST' = 20; 'tweak|HD_SMB1' = 20; 'tweak|PR_RECALL' = 20; 'back|HD_SMB1' = 20; 'back|PR_RECALL' = 20; 'clean|temp' = 10; 'clean|update' = 15; 'setup|GPU' = 120
}
$UsualKind = @{ start = 5; tweak = 1; back = 1; install = 40; update = 40; uninstall = 25; clean = 4; setup = 45; winsxs = 600; updateall = 180; edgeback = 90; fixupdate = 10 }

function Get-StepKind([string]$Key) { ($Key -split '\|', 2)[0] }

function Read-StepTimes {
    $all = @{}
    try {
        $data = [IO.File]::ReadAllText($TimesFile) | ConvertFrom-Json -ErrorAction Stop
        foreach ($p in $data.PSObject.Properties) {
            $list = @($p.Value | Where-Object { $_ -and [double]$_.S -ge 0 } | ForEach-Object { @{ S = [double]$_.S; B = [long]$_.B } })
            if ($list.Count) { $all[$p.Name] = $list }
        }
    } catch { }
    return $all
}

# $New: заміри @{ K; S; B }. Лишаємо п'ять останніх: ПК, мережа й програми змінюються
function Save-StepTimes([hashtable]$Times, $New) {
    if (-not @($New).Count) { return }
    foreach ($n in $New) { $Times[$n.K] = @(@($Times[$n.K] | Where-Object { $_ }) + @{ S = [Math]::Round([double]$n.S, 1); B = [long]$n.B } | Select-Object -Last 5) }
    try { Set-FileSafely $TimesFile ($Times | ConvertTo-Json -Depth 4 -Compress) } catch { }
}

function Get-MiddleTime([double[]]$Numbers) {
    $s = @($Numbers | Sort-Object)
    if ($s.Count % 2) { return $s[($s.Count - 1) / 2] }
    return ($s[$s.Count / 2 - 1] + $s[$s.Count / 2]) / 2.0
}

# Sec: чого чекати від кроку. Known: за замірами на цьому ПК, а не здогад
function Get-StepGuess([hashtable]$Times, [string]$Key, [long]$Bytes = 0) {
    $own = @($Times[$Key] | Where-Object { $_ }); $kind = Get-StepKind $Key
    if ($own.Count) {
        $big = @($own | Where-Object { $_.B -gt 50MB })
        if ($kind -eq 'clean' -and $Bytes -gt 50MB -and $big.Count) {
            # очищення триває довше, коли файлів більше
            $sec = 0.0; $size = 0.0; foreach ($x in $big) { $sec += $x.S; $size += $x.B }
            return @{ Sec = [Math]::Max(1.0, $sec / $size * $Bytes); Known = $true }
        }
        return @{ Sec = [Math]::Max(0.2, (Get-MiddleTime @($own | ForEach-Object { $_.S }))); Known = $true }
    }
    # програму ще не ставили: беремо звичний час інших
    if ($kind -in 'install', 'update', 'uninstall') {
        $like = @(foreach ($k in $Times.Keys) { if ((Get-StepKind $k) -eq $kind) { Get-MiddleTime @($Times[$k] | ForEach-Object { $_.S }) } })
        if ($like.Count -ge 3) { return @{ Sec = [Math]::Max(1.0, (Get-MiddleTime $like)); Known = $true } }
    }
    $sec = if ($UsualTime[$Key]) { $UsualTime[$Key] } elseif ($UsualKind[$kind]) { $UsualKind[$kind] } else { 10 }
    return @{ Sec = [double]$sec; Known = $false }
}

# Яка частина кроку вже позаду. Без точних відсотків: рівно за звичний час, а потім дедалі повільніше, але без зупинки
function Get-StepPart([double]$Elapsed, [double]$Guess, [double]$Percent = 0) {
    $far = $Elapsed - $Guess
    $part = if ($far -le 0) { 0.8 * $Elapsed / $Guess } else { 0.8 + 0.19 * $far / ($far + 2 * $Guess + 10) }
    return [Math]::Max($part, 0.0095 * $Percent)
}

# Частка всієї роботи від 0 до 1: наполовину за кількістю пунктів, наполовину за часом.
# Лише за кількістю шкала стояла б на довгому пункті, а лише за часом розходилася б із лічильником посередині.
# $Rows: Over (вже позаду), Now (виконується), Guess, Took. $More: кроки, назв яких ще не знаємо
function Get-RunShare($Rows, [double]$Elapsed, [double]$Percent, [int]$More = 0, [double]$Start = 0) {
    $over = 0; $all = $More; $part = 0.0; $now = $null; $asked = $Start; $spent = $Start; $rest = 0.0; $sum = 0.0
    foreach ($r in $Rows) {
        $all++; $sum += $r.Guess
        if ($r.Over) { $over++; $asked += $r.Guess; $spent += $r.Took } elseif ($r.Now -and -not $now) { $now = $r } else { $rest += $r.Guess }
    }
    if (-not $all) { return 0.0 }
    # про решту знаємо лише кількість: вважаємо їх такими самими
    if ($More) { $rest += $More * $(if ($all -gt $More) { $sum / ($all - $More) } else { 5.0 }) }
    $w = 0.0; $long = 0.0
    # здогад про незнайомий пункт буває замалим: на ньому рухаємося повільніше, щоб не стати завчасно
    if ($now) { $part = Get-StepPart $Elapsed $(if ($now.Known) { $now.Guess } else { [Math]::Max(8.0, $now.Guess) }) $Percent; $w = $now.Guess; $long = [Math]::Max($w, $Elapsed) }
    $a = ($asked + $w * $part) / [Math]::Max(0.1, $asked + $w + $rest)
    # крок довший, ніж чекали: зважуємо його справжнім часом
    $b = ($spent + $long * $part) / [Math]::Max(0.1, $spent + $long + $rest)
    return [Math]::Min(0.99, 0.5 * ($over + $part) / $all + 0.5 * [Math]::Max($a, $b))
}

# Скільки секунд лишилося; -1: ще невідомо, -2: поточний крок триває довше, ніж зазвичай
function Get-TimeLeft($Rows, [double]$Elapsed, [double]$Percent, [int]$More = 0) {
    if ($More) { return -1.0 }
    $left = 0.0; $seen = $false
    foreach ($r in $Rows) {
        if ($r.Over) { continue }
        # короткі пункти без замірів на відповідь не впливають
        if ($r.Known) { $seen = $true } elseif ($r.Guess -gt 2) { if (-not $r.Now -or $Percent -lt 5 -or $Elapsed -lt 5) { return -1.0 } }
        if (-not $r.Now) { $left += $r.Guess }
        elseif ($Percent -ge 5 -and $Elapsed -ge 5) { $seen = $true; $left += $Elapsed * (100 - $Percent) / $Percent }
        elseif ($Elapsed -gt 2 * $r.Guess -and $Elapsed -gt $r.Guess + 30) { return -2.0 }
        else { $left += [Math]::Max(1.0, $r.Guess - $Elapsed) }
    }
    if (-not $seen) { return -1.0 }
    return $left
}

function Format-TimeLeft([double]$Sec) {
    if ($Sec -lt 50) { return 'менше хвилини' }
    $min = [int][Math]::Ceiling($Sec / 60)
    if ($min -lt 60) { return "≈ $min хв" }
    return "≈ $([Math]::Floor($min / 60)) год $($min % 60) хв"
}
