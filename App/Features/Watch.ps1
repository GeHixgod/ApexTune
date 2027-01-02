# Те, про що ApexTune попереджає сам: скинуті налаштування, нова версія, стан дисків.

# Виконує повільну перевірку поза вікном. $Work працює в окремому середовищі й не бачить
# функцій програми; $Done отримує результат уже в головному вікні.
# $Functions: функції програми, потрібні роботі, $Values: її змінні. Другим аргументом $Done отримує причину невдачі.
# $Seconds: скільки чекати, перш ніж вважати, що Windows не відповідає.
# скільки таких перевірок працює просто зараз
$BackWork = @{ N = 0 }
function Start-Background([scriptblock]$Work, [object[]]$Arguments, [scriptblock]$Done, [string[]]$Functions, [hashtable]$Values, [int]$Seconds) {
    $ps = [PowerShell]::Create()
    if ($Functions -or $Values) {
        # блоки коду передаємо текстом: інакше вони виконувалися б у вікні, яке має лишатися вільним
        $code = @{}; $data = @{}
        foreach ($n in $Functions) { $code[$n] = [string](Get-Item -LiteralPath "function:$n").Definition }
        foreach ($n in @($Values.Keys | Where-Object { $_ })) { if ($Values[$n] -is [scriptblock]) { $data[$n] = @{ Code = $Values[$n].ToString() } } else { $data[$n] = @{ Value = $Values[$n] } } }
        [void]$ps.AddScript({
            param($Code, $Data)
            foreach ($n in $Code.Keys) { Set-Item -LiteralPath "function:global:$n" -Value ([scriptblock]::Create($Code[$n])) }
            foreach ($n in $Data.Keys) { Set-Variable -Name $n -Scope Global -Value $(if ($Data[$n].ContainsKey('Code')) { [scriptblock]::Create($Data[$n].Code) } else { , $Data[$n].Value }) }
        }.ToString()).AddArgument($code).AddArgument($data)
        [void]$ps.AddStatement()
    }
    [void]$ps.AddScript($Work.ToString())
    foreach ($a in $Arguments) { [void]$ps.AddArgument($a) }
    $timer = New-Object Windows.Threading.DispatcherTimer
    $timer.Interval = [TimeSpan]::FromMilliseconds(250)
    $timer.Tag = @{ Shell = $ps; Wait = $ps.BeginInvoke(); Done = $Done; End = $(if ($Seconds) { (Get-Date).AddSeconds($Seconds) }) }
    $BackWork.N++
    $timer.Add_Tick({
        $task = $this.Tag; $result = @(); $why = ''
        if (-not $task.Wait.IsCompleted) {
            if (-not $task.End -or (Get-Date) -lt $task.End) { return }
            $this.Stop()
            # чекати на зупинку теж не можна: вона може тривати стільки ж
            try { $null = $task.Shell.BeginStop($null, $null) } catch { }
            $why = 'Windows не відповідає.'
        } else {
            $this.Stop()
            try { $result = @($task.Shell.EndInvoke($task.Wait)) } catch { $e = $_.Exception; while ($e.InnerException) { $e = $e.InnerException }; $why = $e.Message }
            $task.Shell.Dispose()
        }
        $BackWork.N--
        try { & $task.Done $result $why } catch { Save-Fault 'Відповідь фонової перевірки' $_ }
    })
    $timer.Start()
}

# --- перезавантаження ---
function Test-RestartPending {
    (Test-Path 'HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Component Based Servicing\RebootPending') -or
    (Test-Path 'HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\WindowsUpdate\Auto Update\RebootRequired')
}

# Що варто знати до застосування. Нічого не забороняє, лише попереджає
function Get-ApplyAlerts {
    if (Test-ManagedPc) { 'Цим ПК керує робота або навчальний заклад. Їхні правила можуть повернути частину налаштувань.' }
    if (Test-RestartPending) { 'Windows чекає на перезавантаження, щоб завершити оновлення або встановлення. Краще спершу перезавантажити ПК, а потім застосовувати.' }
    try {
        $free = (New-Object IO.DriveInfo $env:SystemDrive).AvailableFreeSpace
        if ($free -lt 5GB) { "На диску $($env:SystemDrive) вільно лише $(Format-Size $free). Точка відновлення може не створитися." }
    } catch { }
    try {
        Add-Type -AssemblyName System.Windows.Forms
        $power = [Windows.Forms.SystemInformation]::PowerStatus
        if ([string]$power.PowerLineStatus -eq 'Offline') { "ПК працює від батареї ($([int](100 * $power.BatteryLifePercent))%). Підключіть живлення, щоб робота не обірвалася." }
    } catch { }
}

# Що чекає на перезавантаження: наші пункти, змінені або повернені після останнього запуску Windows, і сама Windows
function Get-RestartNeed($Runs) {
    if (-not $script:BootTime) { $script:BootTime = try { (Get-CimInstance Win32_OperatingSystem -ErrorAction Stop).LastBootUpTime } catch { $null } }
    $keys = @(if ($script:BootTime) {
        foreach ($run in $Runs) {
            foreach ($row in $run.Rows) {
                if ($row.Key -notin $RebootItems) { continue }
                $set = try { [datetime]$row.Data.Time } catch { $run.Time }
                $undone = try { [datetime]$row.Data.Undone } catch { $null }
                # змінено й повернено без перезавантаження між ними: чекати нічого
                if (($set -gt $script:BootTime) -ne ($undone -and $undone -gt $script:BootTime)) { $row.Key }
            }
        }
    }) | Select-Object -Unique
    return @{ Keys = @($keys | Where-Object { $_ }); Windows = (Test-RestartPending); Known = [bool]$script:BootTime }
}

# --- налаштування, які злетіли ---
# Data\State.json пам'ятає, що було застосовано минулого разу і на якій збірці Windows.
function Get-TweakState {
    try { return Get-Content -LiteralPath (Join-Path $Root 'Data\State.json') -Raw -Encoding UTF8 -ErrorAction Stop | ConvertFrom-Json } catch { return $null }
}

function Save-TweakState([string[]]$Keys) {
    try {
        [ordered]@{ App = 'ApexTune'; Windows = $script:WinLabel; Applied = @($Keys | Where-Object { $_ } | Sort-Object -Unique); Choices = Get-PicksFor $Keys } |
            ConvertTo-Json | Set-Content -LiteralPath (Join-Path $Root 'Data\State.json') -Encoding UTF8 -ErrorAction Stop
    } catch { Save-Fault 'Список застосованих пунктів' $_ }
}

# До 2026.12.20 ES_RESP ставив 0, а тепер ставить 10. Нуль на місці означає старе значення, а не те, що його скинула Windows
function Test-OldResponse { (Get-RegValue 'HKLM:\SOFTWARE\Microsoft\Windows NT\CurrentVersion\Multimedia\SystemProfile' 'SystemResponsiveness') -eq 0 }

# Повертає @{ Keys; Updated }: чого вже немає та чи змінилася з того часу Windows
function Get-LostTweaks([string[]]$Now, [string[]]$Known) {
    $state = Get-TweakState
    # програму видалили: її правила нікуди не злетіли
    $gone = @(Get-AbsentApps)
    $lost = @(if ($state) { $state.Applied | Where-Object { $_ -in $Known -and $_ -notin $Now -and $_ -notin $gone -and -not ($_ -eq 'ES_RESP' -and (Test-OldResponse)) } })
    return @{ Keys = $lost; Picks = $(if ($state) { Read-Picks $state.Choices }); Updated = [bool]($state -and $state.Windows -ne $script:WinLabel) }
}

# --- вбудовані програми, які повернулися ---
# Data\RemovedApps.json пам'ятає, що ApexTune видалив і на якій збірці Windows
function Read-RemovedApps {
    try { return Get-Content -LiteralPath (Join-Path $Root 'Data\RemovedApps.json') -Raw -Encoding UTF8 -ErrorAction Stop | ConvertFrom-Json } catch { return $null }
}

function Save-RemovedApps([string[]]$Names) {
    try {
        Set-FileSafely (Join-Path $Root 'Data\RemovedApps.json') ([ordered]@{ App = 'ApexTune'; Windows = $script:WinLabel; Apps = @($Names | Where-Object { $_ -and $BundledApps.Contains($_) } | Sort-Object -Unique) } | ConvertTo-Json)
    } catch { Save-Fault 'Список видалених програм' $_ }
}

# Після видалення: запам'ятовуємо лише те, чого справді вже немає
function Add-RemovedApps([string[]]$Names) {
    $here = @(Get-BundledApps); $old = Read-RemovedApps
    Save-RemovedApps @(@($old.Apps) + $Names | Where-Object { $_ -and $_ -notin $here })
}

# Повертає @{ Apps; Updated }: що з видаленого знову встановлено та чи змінилася з того часу Windows
function Get-ReturnedApps($Runs) {
    $here = @(Get-BundledApps); $saved = Read-RemovedApps
    if (-not $saved) {
        # перший запуск із цією можливістю: список беремо з історії змін
        $names = @(foreach ($run in $Runs) { if ('APPS' -in $run.OneWay) { $run.Apps } })
        if ($names.Count) { Save-RemovedApps @($names | Where-Object { $_ -notin $here }) }
        return @{ Apps = @(); Updated = $false }
    }
    $back = @($saved.Apps | Where-Object { $_ -and $_ -in $here })
    $updated = $saved.Windows -ne $script:WinLabel
    if ($updated -and -not $back.Count) { Save-RemovedApps @($saved.Apps) }
    return @{ Apps = $back; Updated = $updated }
}

# --- нова версія ApexTune ---
# Номер для людини: 2027.1.1.1 (виправлення 2027.1.1) у вікні лишається 2027.1.1
function Get-ShownVersion([string]$Version) { ($Version -split '\.' | Select-Object -First 3) -join '.' }

$ReleaseCheck = {
    param($Current)
    [Net.ServicePointManager]::SecurityProtocol = [Net.ServicePointManager]::SecurityProtocol -bor [Net.SecurityProtocolType]::Tls12
    $r = Invoke-RestMethod 'https://api.github.com/repos/GeHixgod/ApexTune/releases/latest' -UseBasicParsing -TimeoutSec 10 -UserAgent 'ApexTune' -ErrorAction Stop
    $new = [string]$r.tag_name -replace '^v', ''
    if ([version]$new -gt [version]$Current) { 
        $file = $r.assets | Where-Object { $_.name -eq 'ApexTune.zip' } | Select-Object -First 1
        # суму рахує сам GitHub; без неї програма лише відкриє сторінку релізу
        $sum = if ([string]$file.digest -match '^sha256:([0-9a-fA-F]{64})$') { $Matches[1] } else { '' }
        [pscustomobject]@{ Version = $new; Url = [string]$r.html_url; File = [string]$file.browser_download_url; Sha256 = $sum }
    }
}

# --- диски ---
$DiskCheck = {
    foreach ($d in @(Get-PhysicalDisk -ErrorAction SilentlyContinue)) {
        $c = $d | Get-StorageReliabilityCounter -ErrorAction SilentlyContinue
        [pscustomobject]@{ Kind = 'disk'; Name = [string]$d.FriendlyName; Type = [string]$d.MediaType; Health = [string]$d.HealthStatus; Size = [long]$d.Size
            Temperature = [int]$c.Temperature; Wear = [int]$c.Wear; Hours = [int]$c.PowerOnHours }
    }
    foreach ($v in @(Get-CimInstance Win32_LogicalDisk -Filter 'DriveType=3' -ErrorAction SilentlyContinue | Where-Object { $_.Size -gt 0 })) {
        [pscustomobject]@{ Kind = 'volume'; Name = [string]$v.DeviceID; Label = [string]$v.VolumeName; Size = [long]$v.Size; Free = [long]$v.FreeSpace }
    }
}

# Короткі попередження про диски
function Get-DiskWarnings($Data) {
    foreach ($d in $Data | Where-Object { $_.Kind -eq 'disk' -and $_.Health -in 'Warning', 'Unhealthy' }) { "Диск $($d.Name) може вийти з ладу. Скопіюйте важливі файли." }
    foreach ($v in $Data | Where-Object { $_.Kind -eq 'volume' -and $_.Name -eq $env:SystemDrive -and $_.Free / $_.Size -lt 0.1 }) { "На диску $($v.Name) лишилося $(Format-Size $v.Free)." }
}

function Show-DiskInfo($Panel, $Data) {
    $Panel.Children.Clear()
    $add = {
        param($Text, $Color, $Size, $Margin)
        $t = New-Object Windows.Controls.TextBlock
        $t.Text = $Text; $t.Foreground = $Color; $t.FontSize = $Size; $t.Margin = $Margin; $t.TextWrapping = 'Wrap'
        [void]$Panel.Children.Add($t)
    }
    if (-not @($Data).Count) { & $add 'Windows не повернула відомостей про диски.' $Theme.Muted 13 '0'; return }
    foreach ($d in $Data | Where-Object { $_.Kind -eq 'disk' }) {
        $state, $color = switch ($d.Health) {
            'Healthy'   { 'справний', $Theme.AccentText }
            'Warning'   { 'є ознаки несправності: скопіюйте важливі файли', $Theme.Warn }
            'Unhealthy' { 'несправний: скопіюйте важливі файли якнайшвидше', $Theme.Bad }
            default     { 'стан невідомий', $Theme.Muted }
        }
        & $add $d.Name $Theme.Text 14 '0,6,0,0'
        & $add "Стан: $state" $color 13 '0,2,0,0'
        $parts = @($(if ($d.Type -in 'SSD', 'HDD') { $d.Type }), (Format-Size $d.Size), $(if ($d.Temperature -gt 0) { "$($d.Temperature) °C" }), $(if ($d.Wear -gt 0) { "знос $($d.Wear)%" }), $(if ($d.Hours -gt 0) { "відпрацював $($d.Hours) год" }))
        & $add (@($parts | Where-Object { $_ }) -join '  ·  ') $Theme.Muted 13 '0,2,0,8'
    }
    foreach ($v in $Data | Where-Object { $_.Kind -eq 'volume' }) {
        $low = $v.Free / $v.Size -lt 0.1
        & $add "$($v.Name) $($v.Label)  ·  вільно $(Format-Size $v.Free) з $(Format-Size $v.Size)" $(if ($low) { $Theme.Warn } else { $Theme.Text }) 13 '0,8,0,5'
        $bar = New-Object Windows.Controls.ProgressBar
        $bar.Height = 6; $bar.Maximum = 100; $bar.Value = 100 * ($v.Size - $v.Free) / $v.Size
        [void]$Panel.Children.Add($bar)
    }
}

# --- чужий обліковий запис ---
# Якщо права адміністратора дала інша людина, HKCU і папки профілю належать їй, а не тому, хто за ПК.
$AccountCheck = {
    $me = [Security.Principal.WindowsIdentity]::GetCurrent()
    $session = [Diagnostics.Process]::GetCurrentProcess().SessionId
    $desk = @(Get-CimInstance Win32_Process -Filter "Name='explorer.exe'" -ErrorAction SilentlyContinue | Where-Object { $_.SessionId -eq $session })
    $owners = @(foreach ($p in $desk) {
        $sid = Invoke-CimMethod -InputObject $p -MethodName GetOwnerSid -ErrorAction SilentlyContinue
        if (-not $sid.Sid) { continue }
        $name = Invoke-CimMethod -InputObject $p -MethodName GetOwner -ErrorAction SilentlyContinue
        [pscustomobject]@{ Sid = [string]$sid.Sid; Name = [string]$name.User }
    })
    if ($owners.Count -and $me.User.Value -notin @($owners | ForEach-Object { $_.Sid })) {
        [pscustomobject]@{ Desk = $owners[0].Name; Admin = ($me.Name -split '\\')[-1] }
    }
}

# --- перезапуск Провідника ---
# Windows сама запускає Провідник знову, від імені людини. Якщо за 5 секунд він не з'явився, запускаємо ми
function Restart-Explorer {
    $find = { $own = [Diagnostics.Process]::GetCurrentProcess().SessionId; @(Get-Process -Name explorer -ErrorAction SilentlyContinue | Where-Object { $_.SessionId -eq $own }) }
    foreach ($p in @(& $find)) { try { Stop-Process -Id $p.Id -Force -ErrorAction Stop } catch { } }
    $timer = New-Object Windows.Threading.DispatcherTimer
    $timer.Interval = [TimeSpan]::FromSeconds(5)
    $timer.Add_Tick({ $this.Stop(); if (-not @(& $find).Count) { Start-Process explorer.exe } }.GetNewClosure())
    $timer.Start()
}

# --- старі копії та журнали ---
# Журнали відкату (undo.csv) не чіпаємо ніколи: без них зміни вже не повернути.
function Get-OldFiles([int]$Days = 30) {
    $since = (Get-Date).AddDays(-$Days)
    $pick = { param($List, [int]$Keep) @($List | Sort-Object LastWriteTime -Descending | Select-Object -Skip $Keep | Where-Object { $_.LastWriteTime -lt $since }) }
    & $pick @(Get-ChildItem -LiteralPath $LogDir -File -ErrorAction SilentlyContinue | Where-Object { $_.Name -match '^ApexTune_.*\.(txt|json)$' }) 20
    & $pick @(Get-ChildItem -LiteralPath $ReportDir -File -ErrorAction SilentlyContinue | Where-Object { $_.Name -like 'ApexTune_*.txt' }) 3
    & $pick @(Get-ChildItem -LiteralPath $BackupRoot -File -ErrorAction SilentlyContinue | Where-Object { $_.Name -like 'Settings_auto_*.json' }) 5
    & $pick @(Get-ChildItem -LiteralPath $BackupRoot -Directory -ErrorAction SilentlyContinue | Where-Object {
        $_.Name -match '^(Uninstall|Startup)_' -or ($_.Name -like 'Backup_*' -and -not (Test-Path -LiteralPath (Join-Path $_.FullName 'undo.csv'))) }) 0
}

# --- картка ПК на «Огляді» ---
# Лише те, що не змінюється щосекунди: процесор, відеокарта, пам'ять і системний диск
$PcCheck = {
    $tidy = { param($Name) (([string]$Name -replace '\((R|TM|C)\)', '' -replace '\s+(CPU|Processor)\b', '' -replace '\s+\d+-Core\b', '' -replace '\s+@.*$', '' -replace '\s+with Radeon.*$', '') -replace '\s+', ' ').Trim() }
    $cpu = Get-CimInstance Win32_Processor -ErrorAction SilentlyContinue | Select-Object -First 1
    $gpu = @(Get-CimInstance Win32_VideoController -ErrorAction SilentlyContinue | Where-Object { $_.Name -and $_.PNPDeviceID -like 'PCI*' } | ForEach-Object { & $tidy $_.Name } | Select-Object -Unique)
    $chips = @(Get-CimInstance Win32_PhysicalMemory -ErrorAction SilentlyContinue)
    $ram = ($chips | Measure-Object -Property Capacity -Sum).Sum
    if (-not $ram) { $ram = (Get-CimInstance Win32_ComputerSystem -ErrorAction SilentlyContinue).TotalPhysicalMemory }
    $kind = switch ([int]($chips | Select-Object -First 1).SMBIOSMemoryType) { 24 { 'DDR3' } 26 { 'DDR4' } 30 { 'LPDDR4' } 34 { 'DDR5' } 35 { 'LPDDR5' } default { '' } }
    $disk = Get-CimInstance Win32_LogicalDisk -Filter "DeviceID='$env:SystemDrive'" -ErrorAction SilentlyContinue | Select-Object -First 1
    [pscustomobject]@{ Cpu = & $tidy $cpu.Name; Cores = [int]$cpu.NumberOfCores; Gpu = $gpu -join ' + '; Ram = [long]$ram; RamKind = $kind; RamSpeed = [int]($chips | Select-Object -First 1).ConfiguredClockSpeed
        Disk = [string]$disk.DeviceID; Size = [long]$disk.Size; Free = [long]$disk.FreeSpace }
}
