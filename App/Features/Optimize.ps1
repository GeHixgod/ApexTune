# Пункти, які в цій Windows нічого не змінять: ключ -> чому
function Get-UselessTweaks {
    $list = @{}
    if ($script:EditionId -like 'Core*') {
        $list.NOUPDATE = 'Windows Home не дає відкладати оновлення функцій.'
        $list.PR_SYNC = 'У Windows Home ця політика не діє. Вимкнути синхронізацію можна в «Параметри» → «Облікові записи».'
    }
    if ($script:EditionId -match 'EnterpriseS') { $list.NOUPDATE = 'Windows LTSC і так не отримує щорічних оновлень функцій.' }
    if ($script:WinBuild -and $script:WinBuild -lt 22000) { $list.TB_LEFT = 'У Windows 10 значки й так ліворуч.'; $list.TB_TRAY = 'Цей перелік значків є лише у Windows 11.' }
    if ($script:WinBuild -and $script:WinBuild -lt 22621) { $list.QL_ENDTASK = 'Ця функція з''явилася у Windows 11 22H2.' }
    if ($script:WinBuild -and $script:WinBuild -lt 26100) { $list.AI_PAGE = 'Ця сторінка з''явилася у Windows 11 24H2.' }
    if ($script:WinBuild -and $script:WinBuild -lt 22631) { $list.EX_GALLERY = '«Галерея» з''явилася у Windows 11 23H2.' }
    if ($script:WinBuild -and ($script:WinBuild -lt 26100 -or ($script:WinBuild -le 26200 -and $script:WinPatch -lt 7019))) { $list.TB_BATTERY = 'Відсоток заряду з''явився в оновленнях Windows 11 24H2 і 25H2 за осінь 2025 року. Спершу оновіть Windows.' }
    if (-not (Test-DefenderRuns)) { $list.DF_SAMPLES = $list.DF_CLOUD = 'Microsoft Defender зараз не працює: його замінює інший антивірус або його вимкнено.' }
    return $list
}

# Стан пункту. State: on (застосовано), off (ні), unknown (Windows не відповіла), none (на цьому ПК не діє). Why: пояснення
function Read-Tweak([string]$Key) {
    # Windows Security may turn Memory Integrity off manually and remove the
    # Enabled value. In that case, verify the actual Device Guard HVCI state.
    if ($Key -eq 'COREISO') {
        $on = Get-RegValue 'HKLM:\SYSTEM\CurrentControlSet\Control\DeviceGuard\Scenarios\HypervisorEnforcedCodeIntegrity' 'Enabled'
        $off = if ($null -ne $on) { [int]$on -eq 0 } elseif ($null -ne $script:SlowState.HvciOff) { [bool]$script:SlowState.HvciOff } else {
            try {
                $dg = Get-CimInstance -Namespace 'root\Microsoft\Windows\DeviceGuard' -ClassName Win32_DeviceGuard -ErrorAction Stop
                if ($dg) { -not (@($dg.SecurityServicesConfigured) -contains 2) -and -not (@($dg.SecurityServicesRunning) -contains 2) }
            } catch { }
        }
        if ($null -eq $off) { return @{ State = 'unknown'; Why = "Windows не повідомила, чи працює «Цілісність пам'яті»." } }
        return @{ State = $(if ($off) { 'on' } else { 'off' }); Why = '' }
    }
    $script:Pending = 0; $script:Unsure = ''; $script:NoUse = ''; $script:NotYet = @()
    $script:Scan = $true
    try { $null = & $Blocks[$Key] } catch { if (-not $script:Unsure) { $script:Unsure = "$($_.Exception.Message)".Trim() } } finally { $script:Scan = $false }
    if ($script:NoUse) { return @{ State = 'none'; Why = $script:NoUse } }
    if ($script:Pending) { return @{ State = 'off'; Why = (@($script:NotYet | Select-Object -Unique) -join ', ') } }
    if ($script:Unsure) { return @{ State = 'unknown'; Why = $script:Unsure } }
    return @{ State = 'on'; Why = '' }
}

function Test-Applied([string]$Key) { (Read-Tweak $Key).State -eq 'on' }

# Після кроку перечитуємо стан: «Виконано» лише тоді, коли Windows справді показує нове значення
function Confirm-Step([string]$Key) {
    # разові дії перевіряти нічим, а APPS перечитує список програм сам
    if ($Key -in $OneShot -or $Key -eq 'APPS' -or $script:StepErrors -or $script:StepWarnings) { return }
    $now = Read-Tweak $Key
    if ($now.State -eq 'unknown') { Log "Команду виконано без помилок, але перевірити результат не вдалося. $($now.Why)" 'DarkYellow' }
    elseif ($now.State -eq 'on') { $script:StepBoot = $Key -in $RebootItems }
    elseif ($Key -in $LateItems) { $script:StepBoot = $true; $script:StepInfo = 'Windows покаже новий стан після перезавантаження.' }
    elseif ($now.State -eq 'off') { Log "Windows не повідомила про помилку, але зміна не збереглася$(if ($now.Why) { ": $($now.Why)" }). Її могла повернути інша програма, антивірус або правило організації." 'DarkYellow' }
}

function Do-Step([string]$Key) {
    if ($script:T[$Key] -ne 1 -or $script:Cancelled) { return }
    if (-not (Wait-JobControl)) { $script:Cancelled = $true; return }
    [Console]::Out.WriteLine("##P|$($script:Num)|$($script:Total)|RUN|$(Tr "q_$Key")"); [Console]::Out.Flush()
    Start-Step
    Log "> $(Tr "q_$Key")" 'Cyan'
    $script:CurrentItem = $Key
    try { & $Blocks[$Key] | Out-Host } catch { Log (Tr 'warnStep' ($_.Exception.Message)) 'Red' }
    $script:CurrentItem = ''
    Confirm-Step $Key
    $null = Complete-Step $Key (Tr "q_$Key")
    # якщо роботу обірвуть далі, історія вже знатиме про цей крок
    if ($script:UndoPath) { Save-UndoRun (Split-Path $script:UndoPath) $false }
    $script:Num++
    [Console]::Out.WriteLine("##P|$($script:Num)|$($script:Total)|DONE|$(Tr "q_$Key")"); [Console]::Out.Flush()
}

# ---------------------------------------------------------------------
#  ТОЧКА ВІДНОВЛЕННЯ
# ---------------------------------------------------------------------
$RestoreKey = 'HKLM:\SOFTWARE\Microsoft\Windows NT\CurrentVersion\SystemRestore'

function Get-LastPoint { $n = @(Get-ComputerRestorePoint -ErrorAction Stop | ForEach-Object { [int]$_.SequenceNumber } | Sort-Object); if ($n.Count) { $n[-1] } else { 0 } }

# Старіші версії ApexTune знімали обмеження частоти точок і лишали його знятим
function Test-OldFrequency {
    foreach ($d in @(Get-ChildItem -LiteralPath $BackupRoot -Directory -Filter 'Backup_*' -ErrorAction SilentlyContinue)) {
        try { if (@(([IO.File]::ReadAllText((Join-Path $d.FullName 'run.json')) | ConvertFrom-Json).Items | Where-Object { $_.K -eq 'RP' }).Count) { return $true } } catch { }
    }
    return $false
}

# Створює точку й повертає Windows її обмеження частоти. Невдача: виняток
function New-RestorePoint {
    $name = 'SystemRestorePointCreationFrequency'
    $was = Get-RegValue $RestoreKey $name
    if ($was -eq 0 -and (Test-OldFrequency)) { $was = $null }
    $off = (Get-RegValue $RestoreKey 'RPSessionInterval') -eq 0
    try {
        # без цього Windows мовчки пропускає другу точку за добу
        if (-not (Test-Path -LiteralPath $RestoreKey)) { $null = New-Item -Path $RestoreKey -Force -ErrorAction Stop }
        Set-ItemProperty -LiteralPath $RestoreKey -Name $name -Value 0 -Type DWord -ErrorAction Stop
        Enable-ComputerRestore -Drive "$env:SystemDrive\" -ErrorAction SilentlyContinue -ErrorVariable refused
        $before = try { Get-LastPoint } catch { $null }
        try { Checkpoint-Computer -Description 'Before ApexTune optimization' -RestorePointType MODIFY_SETTINGS -ErrorAction Stop -WarningAction SilentlyContinue -WarningVariable said }
        catch { throw "$($_.Exception.Message)$(if ($refused) { " $($refused[0].Exception.Message)" })" }
        # Windows не вважає помилкою пропуск точки, а лише попереджає
        if ($said) { throw "$said" }
        if ($null -ne $before) {
            $after = $before
            for ($n = 0; $n -lt 5 -and $after -le $before; $n++) { if ($n) { Start-Sleep -Seconds 1 }; try { $after = Get-LastPoint } catch { break } }
            if ($after -le $before) { throw 'Windows не повідомила про помилку, але нової точки в списку немає.' }
        } else { Log 'Точку створено, але переглянути список точок Windows не дала.' 'DarkYellow' }
        if ($off) { $script:StepInfo = "Захист системи на диску $env:SystemDrive було вимкнено. ApexTune увімкнув його, бо без нього точок не буває." }
    } finally {
        try { if ($null -eq $was) { Remove-ItemProperty -LiteralPath $RestoreKey -Name $name -ErrorAction Stop } else { Set-ItemProperty -LiteralPath $RestoreKey -Name $name -Value ([int]$was) -Type DWord -ErrorAction Stop } }
        catch { Log "Не вдалося повернути обмеження частоти точок відновлення: $($_.Exception.Message)" 'DarkYellow' }
    }
}

# Крок перед усіма змінами. $Count: скільки пунктів після нього. $false: людина вирішила не продовжувати
function Invoke-RestorePoint([int]$Count) {
    $script:Stamp = Get-Date -Format 'yyyyMMdd_HHmmss'
    $script:LogPath = Join-Path $LogDir "ApexTune_log_$($script:Stamp).txt"
    (Tr 'logHeader' $script:Stamp) | Out-File -LiteralPath $script:LogPath -Encoding utf8
    $title = 'Точка відновлення Windows'
    [Console]::Out.WriteLine("##P|0|$($Count + 1)|RUN|$title"); [Console]::Out.Flush()
    Start-Step; Log "> $title" 'Cyan'
    try { New-RestorePoint } catch { Log (Tr 'warnStep' ($_.Exception.Message)) 'Red' }
    $state = Complete-Step 'POINT' $title
    [Console]::Out.WriteLine("##P|1|$($Count + 1)|DONE|$title"); [Console]::Out.Flush()
    if ($state -ne 'fail') { return $true }
    if (Ask-YN "Точку відновлення створити не вдалося, тому повернути всю систему до поточного стану не вийде.`n`nПродовжити без неї? Журнал відкату для окремих пунктів усе одно буде.") { return $true }
    Log 'Зупинено: точку відновлення не створено, зміни не застосовано.' 'DarkYellow'
    return $false
}

# Копії кількох розділів реєстру та налаштувань завантаження: запасний захист, якщо журнал відкату не допоможе.
# Кожен файл перевіряємо: повідомляти про копію, якої немає, не можна
$SafetyCopies = @(
    @{ Key = 'HKCU\Control Panel\Mouse';    File = 'Mouse.reg';    T = 'миша' }
    @{ Key = 'HKCU\Control Panel\Keyboard'; File = 'Keyboard.reg'; T = 'клавіатура' }
    @{ Key = 'HKCU\Control Panel\Desktop';  File = 'Desktop.reg';  T = 'робочий стіл' }
    @{ Key = 'HKCU\Software\Microsoft\Windows\CurrentVersion\Start'; File = 'Start.reg'; T = 'меню «Пуск»' }
    @{ Key = 'HKLM\SYSTEM\CurrentControlSet\Control\DeviceGuard'; File = 'DeviceGuard.reg'; T = 'захист ядра' }
    @{ Key = ''; File = 'bcd.bak'; T = 'завантаження Windows' }
)
# Копії роблять окремі програми Windows: запускаємо їх разом, а не одну за одною
function Save-SafetyCopies([string]$Folder, $List = $SafetyCopies) {
    $good = 0; $bad = @(); $jobs = @{}
    foreach ($c in $List) {
        if ($c.Key -and -not (Test-Path -LiteralPath ($c.Key -replace '^(HK\w\w)\\', '$1:\'))) { continue }
        $file = Join-Path $Folder $c.File; $info = New-Object Diagnostics.ProcessStartInfo
        $info.FileName = Join-Path ([Environment]::SystemDirectory) $(if ($c.Key) { 'reg.exe' } else { 'bcdedit.exe' })
        $info.Arguments = if ($c.Key) { "export `"$($c.Key)`" `"$file`" /y" } else { "/export `"$file`"" }
        $info.UseShellExecute = $false; $info.CreateNoWindow = $true
        $info.RedirectStandardOutput = $true; $info.RedirectStandardError = $true
        $jobs[$c.File] = try { [Diagnostics.Process]::Start($info) } catch { $_.Exception.GetBaseException().Message }
    }
    foreach ($c in $List) {
        $file = Join-Path $Folder $c.File
        if (-not $jobs.ContainsKey($c.File)) { Log "  Копія «$($c.T)» не потрібна: такого розділу у Windows немає." 'DarkGray'; continue }
        try {
            $p = $jobs[$c.File]
            if ($p -is [string]) { throw $p }
            # обидві програми пишуть лише один рядок, тому переповнити вивід не можуть
            if (-not $p.WaitForExit(60000)) { try { $p.Kill() } catch { }; throw 'Windows не відповіла за хвилину' }
            $code = $p.ExitCode; $p.Dispose()
            if ($code -ne 0) { throw "код $code" }
            if (-not (Test-Path -LiteralPath $file) -or -not (Get-Item -LiteralPath $file -Force).Length) { throw 'файла немає або він порожній' }
            $good++
        } catch { $bad += $c.T; Log "  Копія «$($c.T)» не збереглася: $($_.Exception.Message)" }
    }
    if ($bad.Count) {
        $note = "Не збереглися копії: $($bad -join ', '). На відкат через «Історію змін» це не впливає."
        Log $note 'DarkYellow'; Add-Result 'COPY' 'Резервні копії' 'warn' $note
    } else { Log "  Копії збережено й перевірено: $good." }
}

# ---------------------------------------------------------------------
#  ОПТИМІЗАЦІЯ
# ---------------------------------------------------------------------
function Invoke-Optimize {
    $script:RunDone = $false
    if (-not $script:GuiSel -or @($script:GuiSel).Count -eq 0) {
        return
    }
    # точку відновлення вже створено: журнал той самий
    $TS = if ($script:Stamp) { $script:Stamp } else { Get-Date -Format 'yyyyMMdd_HHmmss' }
    $script:LogPath   = Join-Path $LogDir "ApexTune_log_$TS.txt"
    $BackupDir        = Join-Path $BackupRoot "Backup_$TS"
    # відкат в одному завданні із застосуванням уже міг додати свої результати
    $script:RunFirst  = @($script:Results | Where-Object { $_ }).Count
    $script:UndoPath  = Join-Path $BackupDir "undo.csv"
    New-Item -ItemType Directory -Path $BackupDir -Force | Out-Null
    if (-not $script:Stamp) { (Tr 'logHeader' $TS) | Out-File -LiteralPath $script:LogPath -Encoding utf8 }

    Write-Host ""
    Write-Host (Tr 'scanning') -ForegroundColor DarkGray
    $Applied = @{}; $unknown = @()
    foreach ($i in $Items) {
        $now = if ($script:Known -and $script:Known[$i.K]) { $script:Known[$i.K] } else { (Read-Tweak $i.K).State }
        $Applied[$i.K] = $now -eq 'on'
        if ($now -eq 'unknown') { $unknown += $i.K }
    }

    $script:T = @{}
    foreach ($i in $Items) { $script:T[$i.K] = [int]($i.K -in $script:GuiSel -and -not $Applied[$i.K]) }
    foreach ($i in $Items) { if ($i.K -in $script:GuiSel -and $Applied[$i.K]) { Add-Result $i.K $i.Q 'skip' } }
    $hasChanges = @($script:T.Values | Where-Object { $_ -eq 1 }).Count -gt 0
    if (-not $hasChanges) { Log 'Усе вибране вже застосовано.'; return }
    $script:Total = @($script:T.Values | Where-Object { $_ -eq 1 }).Count
    $script:Num = 0

    Clear-Host
    Log (Tr 'startLog' 'GUI') 'Yellow'

    # Автоматичний JSON-бекап поточного стану твіків перед застосуванням змін
    try {
        $autoBackupPath = Join-Path $BackupRoot "Settings_auto_$TS.json"
        $autoBackup = [ordered]@{
            App = 'ApexTune'
            Type = 'SettingsBackup'
            Trigger = 'BeforeApply'
            Version = $AppVersion
            Created = (Get-Date).ToString('o')
            Applied = @($Applied.Keys | Where-Object { $Applied[$_] } | Sort-Object)
            Unknown = @($unknown | Sort-Object)
            PendingSelection = @($script:GuiSel | Sort-Object)
            Choices = Get-PicksFor @(@($Applied.Keys | Where-Object { $Applied[$_] }) + $script:GuiSel)
        }
        $autoBackup | ConvertTo-Json -Depth 4 | Set-Content -LiteralPath $autoBackupPath -Encoding UTF8
        Log "Автобекап налаштувань збережено: $autoBackupPath" 'DarkGray'
    } catch {
        Log ("Не вдалося зберегти автобекап налаштувань: {0}" -f $_.Exception.Message) 'DarkYellow'
    }

    # поки Finished не стане істиною, історія показує цей запуск як перерваний
    Save-UndoRun $BackupDir $false
    Log "> $(Tr 'sBackup')" 'Cyan'
    Save-SafetyCopies $BackupDir

    # Виконуються лише обрані користувачем кроки
    foreach ($i in $Items) { Do-Step $i.K }

    Save-UndoRun $BackupDir $true
    if ($script:Cancelled) {
        $did = @($script:Results | ForEach-Object { $_.Id })
        foreach ($i in $Items) { if ($script:T[$i.K] -eq 1 -and $i.K -notin $did) { Add-Result $i.K $i.Q 'cancel' } }
        Save-UndoRun $BackupDir $true
        Log "Скасовано: виконано $($script:Num) з $($script:Total) кроків. Решту не змінено." 'DarkYellow'
        Log (Tr 'logLine' $script:LogPath) 'Yellow'
        Log (Tr 'backupLine' $BackupDir) 'Yellow'
        return
    }

    Log ""
    Log "====================================================" 'Green'
    Log (Tr 'done') 'Green'
    Log "====================================================" 'Green'
    Log (Tr 'logLine' $script:LogPath) 'Yellow'
    Log (Tr 'backupLine' $BackupDir) 'Yellow'
    Log (Tr 'undoHint') 'Yellow'
    Log (Tr 'notUndoable') 'Yellow'
    $script:RunDone = $true
}
