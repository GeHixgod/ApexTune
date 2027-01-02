# Синій екран після застосування твіків: одне попередження з відкатом, а не список збоїв.
# Вимкнення світла чи утримання кнопки живлення збоєм не вважаємо: у них немає коду помилки.
$CrashFile = Join-Path $Root 'Data\Crash.json'
# скільки днів після змін збій може бути з ними пов'язаний і за скільки днів до них шукаємо такі самі
$CrashDays = 7; $CrashBefore = 30

# Твіки, які змінюють роботу драйверів, ядра, пам'яті чи живлення. Решта синього екрана зазвичай не спричиняє
$CrashItems = 'COREISO', 'GM_HAGS', 'GM_WINDOW', 'ES_MPO', 'ES_MEMCOMP', 'POWERPLAN', 'FASTBOOT', 'DV_WPBT', 'TM_NVIDIA'

# 0xE2 і 0x1C8 людина викликає сама: особливими клавішами або довгим натисканням кнопки живлення
$CrashByHand = 0xE2, 0x1C8
$CrashNames = @{
    0x0A = 'IRQL_NOT_LESS_OR_EQUAL'; 0x1A = 'MEMORY_MANAGEMENT'; 0x1E = 'KMODE_EXCEPTION_NOT_HANDLED'; 0x3B = 'SYSTEM_SERVICE_EXCEPTION'; 0x50 = 'PAGE_FAULT_IN_NONPAGED_AREA'
    0x7B = 'INACCESSIBLE_BOOT_DEVICE'; 0x7E = 'SYSTEM_THREAD_EXCEPTION_NOT_HANDLED'; 0x9F = 'DRIVER_POWER_STATE_FAILURE'; 0xD1 = 'DRIVER_IRQL_NOT_LESS_OR_EQUAL'; 0xEF = 'CRITICAL_PROCESS_DIED'
    0x116 = 'VIDEO_TDR_FAILURE'; 0x124 = 'WHEA_UNCORRECTABLE_ERROR'; 0x133 = 'DPC_WATCHDOG_VIOLATION'; 0x139 = 'KERNEL_SECURITY_CHECK_FAILURE'; 0x154 = 'UNEXPECTED_STORE_EXCEPTION'
}

# Працює у фоні, в окремому середовищі. Обидва записи з'являються вже після перезапуску: 41 має код десятковим числом, 1001 текстом
$CrashCheck = {
    param([datetime]$From)
    foreach ($q in @('Microsoft-Windows-Kernel-Power', 41), @('Microsoft-Windows-WER-SystemErrorReporting', 1001)) {
        # коли таких записів немає, Windows повертає помилку: для нас це просто порожньо
        $list = try { @(Get-WinEvent -FilterHashtable @{ LogName = 'System'; ProviderName = $q[0]; Id = $q[1]; StartTime = $From } -MaxEvents 50 -ErrorAction Stop) } catch { @() }
        foreach ($e in $list) {
            $d = @{}; foreach ($x in ([xml]$e.ToXml()).Event.EventData.Data) { $d[[string]$x.Name] = [string]$x.'#text' }
            [long]$code = 0
            if ($q[1] -eq 41) { [void][long]::TryParse($d.BugcheckCode, [ref]$code) } elseif ($d.param1 -match '^\s*0x([0-9a-fA-F]{1,8})') { $code = [Convert]::ToInt64($Matches[1], 16) }
            if ($code) { [pscustomobject]@{ Time = $e.TimeCreated; Code = $code } }
        }
    }
}

# Один збій лишає два записи з різницею в хвилини: беремо ранній
function Join-Crashes($List) {
    $last = $null
    foreach ($c in @($List | Where-Object { $_ -and $_.Code -notin $CrashByHand } | Sort-Object Time)) {
        if ($last -and ($c.Time - $last.Time).TotalMinutes -lt 10 -and $c.Code -eq $last.Code) { continue }
        $last = $c; $c
    }
}

# Запуски, які ще можна повернути на цьому ПК
function Get-CrashRuns($Runs) { @($Runs | Where-Object { $_ -and $_.Left -and -not $_.Foreign }) }

# З якого дня питати Windows. $null: повертати нічого або зміни вже давні
function Get-CrashStart($Runs) {
    $mine = @(Get-CrashRuns $Runs | Sort-Object Time)
    if (-not $mine.Count -or $mine[-1].Time -lt (Get-Date).AddDays(-2 * $CrashDays)) { return $null }
    return (Get-Date).AddDays(-2 * $CrashDays - $CrashBefore)
}

function Save-CrashSeen($Crash) {
    try { Set-FileSafely $CrashFile ([ordered]@{ App = 'ApexTune'; Seen = $Crash.Time.ToString('o') } | ConvertTo-Json) } catch { Save-Fault 'Позначка про синій екран' $_ }
}
function Read-CrashSeen {
    # PowerShell 7 сам перетворює дату з JSON, 5.1 лишає текстом
    try { $v = ([IO.File]::ReadAllText($CrashFile) | ConvertFrom-Json).Seen; if ($v -is [datetime]) { return $v }; return [datetime]::Parse($v, [Globalization.CultureInfo]::InvariantCulture, 'RoundtripKind') } catch { return [datetime]::MinValue }
}

# Останній збій, що стався протягом тижня після змін, які ще діють, або $null.
# Keys: ці зміни, Likely: ті з них, що могли вплинути, Before: скільки збоїв було до них
function Find-TweakCrash($Crashes, $Runs) {
    $all = @(Join-Crashes $Crashes)
    if (-not $all.Count) { return $null }
    $c = $all[-1]
    if ($c.Time -le (Read-CrashSeen) -or $c.Time -lt (Get-Date).AddDays(-2 * $CrashDays)) { return $null }
    $mine = @(Get-CrashRuns $Runs | Where-Object { $_.Time -lt $c.Time -and ($c.Time - $_.Time).TotalDays -le $CrashDays } | Sort-Object Time -Descending)
    if (-not $mine.Count) { return $null }
    $keys = @($mine | ForEach-Object { $_.Rows } | Where-Object { -not $_.Data.Undone } | ForEach-Object { $_.Key } | Where-Object { $_ } | Select-Object -Unique)
    $first = $mine[-1].Time
    $before = if ($null -ne $c.Before) { $c.Before } else { @($all | Where-Object { $_.Time -lt $first -and $_.Time -ge $first.AddDays(-$CrashBefore) }).Count }
    return [pscustomobject]@{ Time = $c.Time; Code = $c.Code; Run = $mine[0]; First = $first; Keys = $keys; Likely = @($keys | Where-Object { $_ -in $CrashItems -or $_ -like 'REG:*' }); Before = $before }
}

function Get-CrashText($Crash, [hashtable]$Names) {
    $code = '0x{0:X}' -f $Crash.Code; $name = if ($Crash.Code -le 0xFFFF) { $CrashNames[[int]$Crash.Code] }
    $parts = @("Після ваших змін від $($Crash.First.ToString('dd.MM.yyyy HH:mm')) Windows упала в синій екран. ПК знову запустився $($Crash.Time.ToString('dd.MM.yyyy HH:mm')). Код: $code$(if ($name) { ", $name" }).")
    if ($Crash.Likely.Count) {
        $list = @($Crash.Likely | ForEach-Object { if ($Names[$_]) { $Names[$_] } elseif ($_ -like 'REG:*') { "Ваш файл $($_.Substring(4))" } else { $_ } }) -join "`n•  "
        $parts += "На роботу драйверів, пам'яті чи живлення можуть впливати такі з цих змін:`n•  $list"
    } else { $parts += "Серед цих змін немає тих, що впливають на драйвери, пам'ять чи живлення, тому причина, найімовірніше, інша." }
    if ($Crash.Before) { $parts += "Сині екрани були й за місяць до змін: $($Crash.Before). Це теж вказує на іншу причину." }
    $parts += 'Такий збій часто спричиняють драйвер, оновлення Windows або несправна деталь. Якщо він повторюється, поверніть зміни й подивіться, чи зникне.'
    return $parts -join "`n`n"
}
