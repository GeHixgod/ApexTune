function Invoke-UndoRow($r) {
    switch ($r.Type) {

        'reg' {
            if ($r.Old -eq '<absent>') {
                Remove-ItemProperty -LiteralPath $r.Target -Name $r.Name -ErrorAction SilentlyContinue
            } else {
                if (-not (Test-Path -LiteralPath $r.Target)) { New-Item -Path $r.Target -Force | Out-Null }
                # тип, який був до ApexTune; у старих журналах його немає
                $kind = if ($r.OldKind) { $r.OldKind } else { $r.Kind }
                $v = switch ($kind) {
                    'DWord'       { [int]$r.Old }
                    'QWord'       { [long]$r.Old }
                    'Binary'      { , [byte[]]@($r.Old -split ',' | Where-Object { $_ -ne '' }) }
                    'MultiString' { , [string[]]@($r.Old -split "`n") }
                    default       { [string]$r.Old }
                }
                Set-ItemProperty -LiteralPath $r.Target -Name $r.Name -Value $v -Type $kind -ErrorAction Stop
            }
            if ($r.Target -like '*\Themes\Personalize') { Send-ThemeChange }
            Info (Tr 'uReg' $r.Target $r.Name)
        }

        'regkey' {
            Remove-Item -LiteralPath $r.Target -Recurse -Force -ErrorAction SilentlyContinue
            Info (Tr 'uKey' $r.Target)
        }

        'fileval' { Write-RegMark $r.Target $r.Name $r.Old; Info "reg: $($r.Target) $($r.Name)" }

        'filekey' {
            if ($r.Old -eq '<present>') { (Open-RegKey $r.Target -Create).Close() }
            elseif (-not (Remove-EmptyKey $r.Target)) { $script:UndoLeft = $true }
        }

        'service' {
            switch ($r.Old) {
                'AutomaticDelayed' { sc.exe config $r.Target start= delayed-auto | Out-Null }
                'Automatic'        { Set-Service -Name $r.Target -StartupType Automatic -ErrorAction Stop }
                'Manual'           { Set-Service -Name $r.Target -StartupType Manual -ErrorAction Stop }
                'Disabled'         { Set-Service -Name $r.Target -StartupType Disabled -ErrorAction Stop }
                default            { }
            }
            # служба працювала до ApexTune: запускаємо її знову, не чекаючи перезавантаження
            if ($r.Kind -eq 'Running') { Start-Service -Name $r.Target -ErrorAction SilentlyContinue }
            Info (Tr 'uSvc' $r.Target $r.Old)
        }

        'task' {
            Enable-ScheduledTask -TaskPath $r.Target -TaskName $r.Name -ErrorAction Stop | Out-Null
            Info (Tr 'uTask' $r.Name)
        }

        'action' {
            switch ($r.Target) {
                'hibernate_on' { powercfg /hibernate on; Info (Tr 'uHib') }
                'dynamictick'  { bcdedit /deletevalue disabledynamictick 2>$null | Out-Null; Info (Tr 'uTick') }
                'powerplan'    { powercfg /setactive $r.Old; Info (Tr 'uPlan' $r.Old) }
                'waketimer'    { if ((Get-WakeTimers $r.Name) -ne $r.Old) { Set-WakeTimers $r.Name $r.Old }; Info 'powercfg: RTCWAKE' }
                'mmagent_on'   { Enable-MMAgent -MemoryCompression -ErrorAction Stop; Info (Tr 'uMM') }
                'netpm'        { Enable-NetAdapterPowerManagement -Name $r.Name -NoRestart -ErrorAction Stop; Info (Tr 'uNet' $r.Name) }
                'smb1srv_on'   { if (Ask-YN (Tr 'smbAsk')) { Set-SmbServerConfiguration -EnableSMB1Protocol $true -Force -ErrorAction Stop; Info (Tr 'smbOn') } else { $script:UndoKept = $true; Info (Tr 'smbKeep') } }
                'firewall'     { $o = $r.Old -split ','; $null = Set-NetFirewallProfile -Name $r.Name -Enabled $o[0] -DefaultInboundAction $o[1] -ErrorAction Stop }
                'bcdtimer'     { bcdedit /set '{current}' $r.Name $r.Old | Out-Null }
                'applock'      { Unlock-Folder $r.Name; Info "icacls: $($r.Name)" }
                'storesearch'  { icacls.exe $r.Name /remove:d '*S-1-1-0' | Out-Null }
                'rstorage_on'  { Set-WindowsReservedStorageState -State Enabled -ErrorAction Stop | Out-Null }
                { $_ -in 'mp_samples', 'mp_cloud' } { Set-DefenderValue $r.Target ([int]$r.Old); Info "Defender: $(Get-UndoLabel $r)" }
                'recall_on'    { Enable-WindowsOptionalFeature -Online -FeatureName Recall -NoRestart -ErrorAction Stop | Out-Null; Info (Tr 'uRecall') }
                'wmi_power_on' {
                    Get-CimInstance -Namespace root\wmi -ClassName MSPower_DeviceEnable -ErrorAction SilentlyContinue | ForEach-Object {
                        $_.Enable = $true
                        Set-CimInstance -InputObject $_ -ErrorAction SilentlyContinue
                    }
                    Info (Tr 'uWmi')
                }
                'smb1_on' {
                    if (Ask-YN (Tr 'smbAsk')) {
                        Enable-WindowsOptionalFeature -Online -FeatureName SMB1Protocol -NoRestart -ErrorAction Stop | Out-Null
                        Info (Tr 'smbOn')
                    } else { $script:UndoKept = $true; Info (Tr 'smbKeep') }
                }
            }
        }
    }
}

# ---------------------------------------------------------------------
#  ІСТОРІЯ ЗМІН
#  Один запуск = папка Backup_<час>: undo.csv (що було, що стало) і run.json (ким, коли, чи завершено).
#  Скасовані записи лишаються в журналі з датою в стовпці Undone.
# ---------------------------------------------------------------------
$UndoColumns = 'Type', 'Target', 'Name', 'Kind', 'Old', 'Item', 'New', 'OldKind', 'Undone', 'Time'

# Чого відкат не повертає: показуємо до застосування й в історії
$OneWayItems = [ordered]@{
    APPS      = 'Видалені програми не повернуться самі. Частину можна встановити знову з Microsoft Store.'
    ONEDRIVE  = 'OneDrive не повернеться сам. Його можна встановити знову з сайту Microsoft.'
    EDGEOFF   = 'Edge можна встановити знову кнопкою «Повернути Edge» на його картці. Видалені дані Edge не повернуться.'
    AI_CORE   = 'Пакет CoreAI не повернути через ApexTune. Його може знову встановити оновлення Windows.'
    CLEAN     = 'Видалені тимчасові файли не повернути.'
    CLEANPLUS = 'Видалений кеш не повернути. Windows та ігри створять його знову.'
}
# Повертається налаштування, але не дані
$PartWayItems = @{
    PR_INK   = 'Збір знову ввімкнеться, але слова з особистого словника не повернуться.'
    CL_SENSE = 'Повернуться попередні налаштування, але вже прибрані файли не повернуться.'
}
# Діє лише після перезавантаження, навіть коли значення вже записано
$RebootItems = 'COREISO', 'GM_HAGS', 'DV_WPBT', 'HD_SMB1', 'PR_RECALL', 'ES_MPO', 'ES_RESP', 'QL_NUMLOCK', 'FS', 'DV_LONGPATH', 'DV_BSOD', 'TM_NVIDIA'

# Провідник читає ці налаштування лише під час свого запуску
$ExplorerItems = 'CTX', 'EX_HIDDEN', 'EX_EXT', 'EX_GALLERY', 'FOLDERS', 'RECENT', 'TB_BATTERY', 'AP_PHOTO'

# Разові дії: змінювати у Windows їм нічого, тож і стану «застосовано» в них немає
$OneShot = 'DNSFLUSH', 'NETTEST', 'TRIM', 'SYSREPAIR', 'PCREPORT'
# Новий стан Windows може показати лише після перезавантаження
$LateItems = 'ES_MEMCOMP', 'HD_SMB1', 'PR_RECALL'

function Get-PcIdentity {
    if (-not $script:PcIdentity) {
        $script:PcIdentity = @{ User = [Security.Principal.WindowsIdentity]::GetCurrent().User.Value; Machine = [string](Get-RegValue 'HKLM:\SOFTWARE\Microsoft\Cryptography' 'MachineGuid') }
    }
    return $script:PcIdentity
}

# Пише файл поруч і підміняє ним старий: обірваний запис не зіпсує того, що вже було
function Set-FileSafely([string]$Path, [string]$Text) {
    $tmp = "$Path.new"
    [IO.File]::WriteAllText($tmp, $Text, (New-Object Text.UTF8Encoding($true)))
    if ([IO.File]::Exists($Path)) { [IO.File]::Replace($tmp, $Path, [NullString]::Value) } else { [IO.File]::Move($tmp, $Path) }
}

function Save-UndoRun([string]$Folder, [bool]$Finished) {
    $me = Get-PcIdentity
    $done = @($script:Results | Where-Object { $_ } | Select-Object -Skip ([int]$script:RunFirst) | ForEach-Object { [ordered]@{ K = $_.Id; State = $_.State } })
    $run = [ordered]@{ App = 'ApexTune'; Format = 2; Version = $AppVersion; Created = (Get-Date).ToString('s'); Windows = $script:WinLabel
                       User = $me.User; Machine = $me.Machine; Finished = $Finished; Pid = $PID; Items = $done; Lost = @($script:RegLost | Where-Object { $_ }); Apps = @($script:AppsPick | Where-Object { $_ }) }
    try { Set-FileSafely (Join-Path $Folder 'run.json') ($run | ConvertTo-Json -Depth 4) } catch { Log "Не вдалося записати відомості про запуск: $($_.Exception.Message)" 'DarkYellow' }
}

function Save-UndoRows($Run) {
    $rows = @($Run.Rows | ForEach-Object { $_.Data } | Select-Object -Property $UndoColumns)
    Set-FileSafely $Run.File ((@($rows | ConvertTo-Csv -NoTypeInformation) -join "`r`n") + "`r`n")
}

# Усі запуски, новіші першими. Rows: записи, які ще можна читати; Data: рядок журналу як він є
function Get-UndoRuns {
    $me = Get-PcIdentity; $seen = @{}
    foreach ($d in @(Get-ChildItem -LiteralPath $SearchDirs -Directory -Filter 'Backup_*' -ErrorAction SilentlyContinue | Sort-Object Name -Descending)) {
        if ($seen[$d.FullName]) { continue }
        $seen[$d.FullName] = $true
        $file = Join-Path $d.FullName 'undo.csv'
        # головне вікно питає історію кілька разів поспіль: незмінені папки вдруге не читаємо
        $mark = if ($script:RunCache) { @(foreach ($n in 'undo.csv', 'run.json') { $x = [IO.FileInfo](Join-Path $d.FullName $n); if ($x.Exists) { "$($x.Length):$($x.LastWriteTimeUtc.Ticks)" } else { '-' } }) -join '|' }
        if ($mark -and $script:RunCache[$d.FullName] -and $script:RunCache[$d.FullName].Mark -eq $mark) { $script:RunCache[$d.FullName].Run; continue }
        $meta = try { Get-Content -LiteralPath (Join-Path $d.FullName 'run.json') -Raw -Encoding UTF8 -ErrorAction Stop | ConvertFrom-Json } catch { $null }
        $rows = @(); $broken = $false
        if (Test-Path -LiteralPath $file) {
            try {
                $list = @(Import-Csv -LiteralPath $file -Encoding UTF8 -ErrorAction Stop)
                # стовпці в усіх рядків файлу однакові, тому вистачає глянути на перший
                $miss = @(if ($list.Count) { $has = $list[0].PSObject.Properties; foreach ($c in $UndoColumns) { if (-not $has[$c]) { $c } } })
                $rows = @(foreach ($r in $list) {
                    foreach ($c in $miss) { $r | Add-Member -NotePropertyName $c -NotePropertyValue '' }
                    # останній рядок могло обірвати посеред запису: зміни після нього ще не було
                    if (-not $r.Type -or ($meta -and -not $r.Time)) { continue }
                    @{ Data = $r; Key = $(if ($script:Children[[string]$r.Item]) { [string](Get-ItemKey $r) } else { [string]$r.Item }); Folder = $d.FullName; Id = "$($r.Type)|$($r.Target)|$($r.Name)".ToLowerInvariant() }
                })
            } catch { $broken = $true }
        }
        $oneWay = @($meta.Items | Where-Object { $_.State -in 'ok', 'warn' -and $OneWayItems.Contains([string]$_.K) } | ForEach-Object { [string]$_.K })
        if (-not $rows.Count -and -not $oneWay.Count -and -not $broken) { if ($mark) { $script:RunCache[$d.FullName] = @{ Mark = $mark; Run = @() } }; continue }
        $time = $d.LastWriteTime
        if ($d.Name -match '^Backup_(\d{8}_\d{6})') { try { $time = [datetime]::ParseExact($Matches[1], 'yyyyMMdd_HHmmss', [Globalization.CultureInfo]::InvariantCulture) } catch { } }
        $keys = @{}; $left = 0
        foreach ($r in $rows) { $keys[$r.Key] = $true; if (-not $r.Data.Undone) { $left++ } }
        $run = [pscustomobject]@{
            Folder = $d.FullName; File = $file; Time = $time; Rows = $rows; OneWay = $oneWay; Apps = @($meta.Apps | Where-Object { $_ }); Broken = $broken
            Lost = @($meta.Lost | Where-Object { $_ })
            Seen = [bool]$meta.Seen; Pid = [int]$meta.Pid; Created = [string]$meta.Created
            Old = -not $meta; Finished = (-not $meta -or [bool]$meta.Finished)
            # інший ПК або перевстановлена Windows: старі значення звідти тут не підходять
            Foreign = [bool]($meta -and $meta.Machine -and $me.Machine -and $meta.Machine -ne $me.Machine)
            OtherUser = [bool]($meta -and $meta.User -and $meta.User -ne $me.User)
            Count = $keys.Count + $oneWay.Count
            Left = $left
        }
        # пошкоджений файл міг бути просто зайнятий: наступного разу спробуємо ще
        if ($mark -and -not $broken) { $script:RunCache[$d.FullName] = @{ Mark = $mark; Run = $run } }
        $run
    }
}

# Найновіший перерваний запуск, про який людина ще не вирішила. Завдання, яке досі працює, перерваним не вважаємо
function Get-BrokenRun($Runs) {
    foreach ($run in $Runs) {
        if ($run.Finished -or $run.Seen -or $run.Foreign -or -not $run.Left) { continue }
        $p = if ($run.Pid) { Get-Process -Id $run.Pid -ErrorAction SilentlyContinue }
        # той самий номер міг дістатися іншому процесу, запущеному пізніше
        if ($p -and $p.ProcessName -match 'powershell|pwsh' -and $(try { $p.StartTime -le ([datetime]$run.Created).AddSeconds(1) } catch { $false })) { continue }
        return $run
    }
}

# Людина вирішила лишити зміни перерваного запуску: більше не питаємо
function Set-RunSeen($Run) {
    $file = Join-Path $Run.Folder 'run.json'
    $meta = Get-Content -LiteralPath $file -Raw -Encoding UTF8 -ErrorAction Stop | ConvertFrom-Json
    $meta | Add-Member -NotePropertyName Seen -NotePropertyValue $true -Force
    Set-FileSafely $file ($meta | ConvertTo-Json -Depth 4)
}

# Чи можна повертати цей запис тут і зараз
function Test-UndoRow($Run, $Row) {
    -not $Row.Data.Undone -and -not $Run.Foreign -and -not ($Run.OtherUser -and $Row.Data.Target -like 'HKCU:*')
}

function Get-RevertableKeys {
    $have = [ordered]@{}
    foreach ($run in @(Get-UndoRuns)) { foreach ($r in $run.Rows) { if ($r.Key -and -not $have.Contains($r.Key) -and (Test-UndoRow $run $r)) { $have[$r.Key] = $true } } }
    return @($have.Keys)
}

# Значок у треї: коли IsPromoted видалено, Провідник одразу сам записує 0. Для нього це те саме: значок сховано
function ConvertTo-UndoMark($Data, [string]$Text) {
    if ($Text -eq '0' -and $Data.Type -eq 'reg' -and $Data.Name -eq 'IsPromoted') { return '<absent>' }
    return $Text
}

# Поточний стан у тому самому вигляді, що й Old і New. '<unknown>': прочитати не вдалося, '<gone>': цього вже немає у Windows
function Get-UndoNow($Data) {
    try {
        switch ($Data.Type) {
            'reg'     { return (ConvertTo-UndoMark $Data (Read-RegText $Data.Target $Data.Name).Text) }
            'regkey'  { return $(if (Test-Path -LiteralPath $Data.Target) { '<present>' } else { '<absent>' }) }
            'fileval' { return Read-RegMark $Data.Target $Data.Name }
            'filekey' { $k = Open-RegKey $Data.Target; if ($k) { $k.Close(); return '<present>' }; return '<absent>' }
            'service' {
                $s = Get-Service -Name $Data.Target -ErrorAction SilentlyContinue
                if (-not $s) { return '<gone>' }
                if ([string]$s.StartType -eq 'Automatic' -and (Get-RegValue "HKLM:\SYSTEM\CurrentControlSet\Services\$($Data.Target)" 'DelayedAutostart') -eq 1) { return 'AutomaticDelayed' }
                return [string]$s.StartType
            }
            'task' {
                $t = Get-ScheduledTask -TaskPath $Data.Target -TaskName $Data.Name -ErrorAction SilentlyContinue
                if (-not $t) { return '<gone>' }
                return $(if ([string]$t.State -eq 'Disabled') { 'Disabled' } else { 'Enabled' })
            }
            'action' {
                switch ($Data.Target) {
                    'hibernate_on' { return [string][int](Get-RegValue 'HKLM:\SYSTEM\CurrentControlSet\Control\Power' 'HibernateEnabled') }
                    'powerplan'    { if ((powercfg.exe /getactivescheme 2>$null | Out-String) -match '([0-9a-fA-F-]{36})') { return $Matches[1] } }
                    'waketimer'    { return (Get-WakeTimers $Data.Name) }
                    'applock'      { return $(if (Test-FolderLocked $Data.Name) { 'locked' } else { 'open' }) }
                    'mmagent_on'   { return [string][bool](Get-MMAgent -ErrorAction Stop).MemoryCompression }
                    'smb1srv_on'   { return [string][bool](Get-SmbServerConfiguration -ErrorAction Stop).EnableSMB1Protocol }
                    'smb1_on'      { if ($script:FeatureStateCache) { $script:FeatureStateCache.Remove('SMB1Protocol') }; return (Get-FeatureState 'SMB1Protocol') }
                    'recall_on'    { if ($script:FeatureStateCache) { $script:FeatureStateCache.Remove('Recall') }; return (Get-FeatureState 'Recall') }
                    { $_ -in 'mp_samples', 'mp_cloud' } { return (Get-DefenderValue $Data.Target) }
                    'rstorage_on'  { return [string](Get-WindowsReservedStorageState -ErrorAction Stop).ReservedStorageState }
                    'firewall'     { $p = Get-NetFirewallProfile -Name $Data.Name -ErrorAction Stop; return "$($p.Enabled),$($p.DefaultInboundAction)" }
                }
            }
        }
    } catch { }
    return '<unknown>'
}

# У журналах старих версій для завдань і дій попереднє значення не записане
function Get-UndoOld($Data) {
    if ($Data.Old -ne '') { return (ConvertTo-UndoMark $Data $Data.Old) }
    switch ("$($Data.Type)|$($Data.Target)") {
        { $_ -like 'regkey|*' } { return '<absent>' }
        { $_ -like 'task|*' }   { return 'Enabled' }
        'action|hibernate_on'   { return '1' }
        { $_ -in 'action|mmagent_on', 'action|smb1srv_on' } { return 'True' }
        { $_ -in 'action|smb1_on', 'action|recall_on', 'action|rstorage_on' } { return 'Enabled' }
        { $_ -like 'action|*' } { return '<unknown>' }
    }
    return ''
}

# Що зробить відкат, без жодних змін. $Runs: вибрані запуски, $All: усі, $Keys: лише ці пункти.
# State пункту: back повернеться, same уже повернено, changed змінено після ApexTune, newer змінено пізнішим запуском,
# unknown поточний стан невідомий, gone у Windows цього вже немає, foreign інший обліковий запис або ПК
function Get-UndoPlan($Runs, $All, [string[]]$Keys, [hashtable]$Cache = @{}) {
    $chosen = @{}; foreach ($r in $Runs) { $chosen[$r.Folder] = $true }
    $later = @{}; $sim = @{}; $items = [ordered]@{}
    foreach ($run in $All) {
        foreach ($r in @($run.Rows)[($run.Rows.Count - 1)..0]) {
            if (-not $r) { continue }
            $d = $r.Data; $id = $r.Id; $can = Test-UndoRow $run $r
            if (-not $chosen[$run.Folder] -or ($Keys -and $r.Key -notin $Keys)) { if ($can) { $later[$id] = $true }; continue }
            if (-not $items.Contains($r.Key)) { $items[$r.Key] = @{ Key = $r.Key; Rows = [ordered]@{}; States = @(); Runs = @() } }
            $item = $items[$r.Key]
            if (-not $Cache.ContainsKey($id)) { $Cache[$id] = Get-UndoNow $d }
            if (-not $sim.ContainsKey($id)) { $sim[$id] = $Cache[$id] }
            $now = $sim[$id]; $old = Get-UndoOld $d
            $state = if ($d.Undone) { 'same' } elseif (-not $can) { 'foreign' } elseif ($now -eq '<gone>') { 'gone' } elseif ($now -eq '<unknown>') { 'unknown' }
                elseif ($now -eq $old) { 'same' } elseif ($d.New -ne '' -and $now -eq $d.New) { 'back' }
                elseif ($later[$id]) { 'newer' } elseif ($d.New -eq '') { 'back' } else { 'changed' }
            $item.States += $state
            if (-not $item.Rows.Contains($id)) { $item.Rows[$id] = @{ Data = $d; Now = $Cache[$id]; Was = $old; Will = $Cache[$id]; State = $state; List = @() } }
            $view = $item.Rows[$id]
            if ($can) {
                $view.List += @{ Row = $r; Run = $run }
                if ($state -in 'back', 'unknown') { $sim[$id] = $old }
                if ($state -ne 'gone') { $view.Was = $old; $view.Will = $old }
                if ($state -notin 'same', 'gone') { $view.State = $state }
                if ($run.Folder -notin $item.Runs) { $item.Runs += $run.Folder }
            }
        }
    }
    foreach ($item in $items.Values) {
        $item.State = foreach ($s in 'changed', 'newer', 'unknown', 'back', 'foreign', 'gone', 'same') { if ($s -in $item.States) { $s; break } }
        $item.Title = if ($item.Key -like 'REG:*') { "Ваш файл $($item.Key.Substring(4))" } elseif ($item.Key) { (Tr "q_$($item.Key)") -replace '\s*\[[^\]]+\]\s*$', '' } else { 'Інші зміни' }
        [pscustomobject]$item
    }
}

# Виконує відкат. $Picks: @{ Folder; Key; Force }. Порожній Folder означає всі запуски.
# Без Force не чіпаємо того, що після ApexTune змінила людина або пізніший запуск.
function Invoke-Undo($Picks) {
    $script:RunDone = $false
    $script:LogPath = Join-Path $LogDir "ApexTune_undo_$(Get-Date -Format 'yyyyMMdd_HHmmss').txt"
    $all = @(Get-UndoRuns); $force = @{}; $wanted = @{}
    foreach ($p in $Picks) {
        foreach ($run in $all) { if (-not $p.Folder -or $run.Folder -eq $p.Folder) { $wanted[$run.Folder] = $true } }
        if ($p.Force) { $force[[string]$p.Key] = $true }
    }
    $runs = @($all | Where-Object { $wanted[$_.Folder] })
    $names = @($Picks | ForEach-Object { [string]$_.Key } | Select-Object -Unique)
    $plan = @(if ($runs.Count) { Get-UndoPlan $runs $all $names })
    $step = 0; $total = $plan.Count; $bad = 0; $skipped = 0; $boot = 0
    foreach ($item in $plan) {
        if (-not (Wait-JobControl)) { foreach ($rest in $plan[$step..($total - 1)]) { Add-Result $rest.Key $rest.Title 'backcancel' }; break }
        [Console]::Out.WriteLine("##P|$step|$total|RUN|$($item.Title)"); [Console]::Out.Flush()
        Log "> $($item.Title)" 'Cyan'
        $state = 'back'; $notes = @()
        if ($item.State -eq 'gone') { $state = 'backskip' }
        if ($item.State -in 'changed', 'newer' -and -not $force[$item.Key]) {
            $state = 'backskip'
            $notes += if ($item.State -eq 'changed') { 'Значення змінили вже після ApexTune, тому їх не чіпали.' } else { 'Ці значення змінив пізніший запуск ApexTune.' }
            $notes += 'Повернути все одно можна в «Налаштування» → «Історія змін».'
        } elseif ($item.State -eq 'foreign') { $state = 'backskip'; $notes += 'Зміни зроблено в іншому обліковому записі або в іншій Windows.' }
        else {
            $touched = @{}; $wrong = 0; $kept = 0; $late = $item.Key -in $RebootItems -and $item.State -ne 'same'
            foreach ($view in $item.Rows.Values) {
                if ($view.State -eq 'gone') { $notes += "$(Get-UndoLabel $view.Data): у Windows цього вже немає."; continue }
                $script:UndoKept = $false; $script:UndoLeft = $false; $error_ = ''
                # новіші записи першими: останнім лишається найдавніше значення
                foreach ($x in $view.List) {
                    if ((Get-UndoNow $x.Row.Data) -eq (Get-UndoOld $x.Row.Data)) { continue }
                    try { Invoke-UndoRow $x.Row.Data } catch { $error_ = $_.Exception.Message }
                    if ($error_ -or $script:UndoKept) { break }
                }
                if (-not $view.List.Count) { continue }
                # перечитуємо: повернено лише те, що справді має попереднє значення
                $now = Get-UndoNow $view.Data
                if ($script:UndoKept) { $state = 'backskip'; $notes += 'Залишено вимкненим за вашою відповіддю.'; continue }
                # розділ створив ваш .reg, але відтоді в ньому з'явилося щось інше
                if ($script:UndoLeft -and -not $error_) { $kept++ }
                elseif ($now -ne $view.Will) {
                    if ($now -eq '<unknown>' -and -not $error_) { $notes += "$(Get-UndoLabel $view.Data): значення записано, але перевірити його не вдалося." }
                    elseif (-not $error_ -and $view.Data.Target -in 'smb1_on', 'recall_on') { $late = $true }
                    else {
                        $wrong++; $why = if ($error_) { $error_ } else { "зараз $(Format-UndoValue $view.Data $now), а мало бути $(Format-UndoValue $view.Data $view.Will)" }
                        $notes += "$(Get-UndoLabel $view.Data): $why"; Log "  [!] $($view.Data.Target) $($view.Data.Name): $why" 'Red'
                        continue
                    }
                }
                if ($view.Data.Type -eq 'service' -and $view.Data.Kind -eq 'Running' -and [string](Get-Service -Name $view.Data.Target -ErrorAction SilentlyContinue).Status -ne 'Running') { $late = $true }
                foreach ($x in $view.List) { $x.Row.Data.Undone = (Get-Date).ToString('s'); $touched[$x.Run.Folder] = $x.Run }
            }
            if ($kept) { $notes += "Лишилося розділів реєстру, у яких уже є інші дані: $kept." }
            foreach ($run in $touched.Values) {
                try { Save-UndoRows $run } catch { $notes += "Значення повернено, але позначку в історії записати не вдалося: $($_.Exception.Message)" }
            }
            if ($wrong) { $state = 'backfail' } elseif ($late -and $state -eq 'back') { $state = 'backboot' }
            if ('foreign' -in $item.States) { $notes += 'Частину змін зроблено в іншому обліковому записі або в іншій Windows, їх не чіпали.' }
            if ($PartWayItems[$item.Key]) { $notes += $PartWayItems[$item.Key] }
        }
        if ($state -eq 'backfail') { $bad++ } elseif ($state -eq 'backskip') { $skipped++ } elseif ($state -eq 'backboot') { $boot++ }
        Add-Result $item.Key $item.Title $state ($notes -join "`n")
        $step++
        [Console]::Out.WriteLine("##P|$step|$total|DONE|$($item.Title)"); [Console]::Out.Flush()
    }
    if ($step -lt $total) { Log "Відкат скасовано: оброблено $step з $total." 'DarkYellow'; return }
    if (-not $total) { Log 'Повертати нічого: усе вже скасовано раніше.'; return }
    if ($bad) { Log "Повернуто не все. Не вдалося: $bad з $total. Ці записи лишилися в історії." 'DarkYellow' }
    elseif ($skipped) { Log "Повернено: $($total - $skipped) з $total, решту пропущено." }
    elseif ($boot) { Log 'Усе повернено. Перезавантажте ПК, щоб зміни набули чинності.' 'Green' }
    else { Log 'Усе повернено й перевірено.' 'Green' }
    $script:RunDone = $true
}

# Лише вказані пункти, з усіх запусків
function Invoke-Revert([string[]]$Keys) { Invoke-Undo @($Keys | ForEach-Object { @{ Folder = ''; Key = $_; Force = $false } }) }

# --- людські назви та значення для вікна історії ---
function Get-UndoLabel($Data) {
    switch ($Data.Type) {
        'reg'     { if ($Data.Name) { return $Data.Name }; return Split-Path $Data.Target -Leaf }
        'regkey'  { return 'Розділ реєстру' }
        'fileval' { return $(if ($Data.Name) { $Data.Name } else { '(типове значення)' }) }
        'filekey' { return "Розділ $((Split-RegPath $Data.Target).Leaf)" }
        'service' { return "Служба $($Data.Target)" }
        'task'    { return "Завдання $($Data.Name)" }
    }
    switch ($Data.Target) {
        'hibernate_on' { return 'Гібернація' }
        'powerplan'    { return 'План живлення' }
        'waketimer'    { return "Таймери пробудження ($(Get-PlanName $Data.Name))" }
        'applock'      { return "Папка $($Data.Name)" }
        'mmagent_on'   { return 'Стиснення пам''яті' }
        'smb1_on'      { return 'Компонент SMBv1' }
        'smb1srv_on'   { return 'Сервер SMBv1' }
        'recall_on'    { return 'Recall' }
        'rstorage_on'  { return 'Reserved Storage' }
        'mp_samples'   { return 'Надсилання зразків файлів' }
        'mp_cloud'     { return 'Хмарний захист' }
        'firewall'     { return "Брандмауер ($($Data.Name))" }
    }
    return $Data.Target
}

# назва плану живлення, а без неї початок його номера
function Get-PlanName([string]$Id) {
    $name = [string](Get-RegValue "$PlansKey\$Id" 'FriendlyName')
    if ($name) { return ($name -split ',')[-1].Trim() }
    return $Id.Substring(0, [Math]::Min(8, $Id.Length))
}

function Format-UndoValue($Data, [string]$Value) {
    switch ($Value) {
        '<absent>'         { return $(if ($Data.Type -in 'reg', 'fileval') { 'не задано' } else { 'немає' }) }
        '<present>'        { return 'є' }
        '<gone>'           { return 'немає у Windows' }
        '<unknown>'        { return 'невідомо' }
    }
    if ($Data.Type -eq 'reg') { return Format-RegValue $Value }
    if ($Data.Type -eq 'fileval') { $text = $Value -replace '^\w+\|', '' -replace "`n", ','; return $(if ($text) { Format-RegValue $text } else { 'порожньо' }) }
    if ($Data.Target -eq 'waketimer') {
        $names = @{ '0' = 'заборонено'; '1' = 'дозволено'; '2' = 'лише важливі' }; $ac, $dc = $Value -split ','
        return $(if ($ac -eq $dc) { [string]$names[$ac] } else { "від мережі $($names[$ac]), від батареї $($names[$dc])" })
    }
    if ($Data.Target -eq 'powerplan') {
        return (Get-PlanName $Value)
    }
    if ($Data.Target -eq 'mp_samples') { return $(switch ($Value) { '0' { 'щоразу питати' } '1' { 'лише безпечні зразки' } '2' { 'не надсилати' } '3' { 'усі зразки' } default { $Value } }) }
    if ($Data.Target -eq 'mp_cloud') { return $(switch ($Value) { '0' { 'вимкнено' } '1' { 'базовий' } '2' { 'увімкнено' } default { $Value } }) }
    if ($Data.Target -eq 'firewall') {
        $on, $rule = $Value -split ','
        return "$(if ($on -eq 'True') { 'увімкнено' } else { 'вимкнено' }), $(switch ($rule) { 'Block' { 'вхідні заблоковано' } 'Allow' { 'вхідні дозволено' } default { 'типове правило' } })"
    }
    switch ($Value) {
        { $_ -in 'Enabled', 'True', '1' }   { return 'увімкнено' }
        { $_ -in 'Disabled', 'False', '0' } { return 'вимкнено' }
        'Automatic'        { return 'автоматично' }
        'AutomaticDelayed' { return 'автоматично, із затримкою' }
        'Manual'           { return 'вручну' }
        'locked'           { return 'заблоковано' }
        'open'             { return 'не заблоковано' }
        'NotPresent'       { return 'немає у Windows' }
    }
    return $Value
}
