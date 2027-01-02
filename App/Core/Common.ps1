# Для запуску з консолі. У фоновому завданні Progress.ps1 навмисно замінює її вікном із кнопками
function Ask-YN([string]$Text) {
    $a = Read-Host "$Text [Y/N]"
    return ($a -match '^[YyТт]')
}

function Info([string]$m, [string]$c = 'Gray') {
    if ($script:Ctl) {
        $kind = switch -Regex ($c) { 'Green' { 'success'; break } 'Red' { 'error'; break } 'Cyan' { 'step'; break } 'DarkYellow' { 'warning'; break } default { 'info' } }
        [Console]::Out.WriteLine("##L|$kind|$m"); [Console]::Out.Flush()
    } else { Write-Host $m -ForegroundColor $c }
}

$cv = Get-ItemProperty 'HKLM:\SOFTWARE\Microsoft\Windows NT\CurrentVersion' -ErrorAction SilentlyContinue
$script:WinBuild = [int]$cv.CurrentBuildNumber
$script:WinPatch = [int]$cv.UBR
$script:EditionId = [string]$cv.EditionID
$script:WinLabel = "$($cv.DisplayVersion) (build $($cv.CurrentBuildNumber).$($cv.UBR))"

# ---------------------------------------------------------------------
#  Допоміжні функції
# ---------------------------------------------------------------------
function Log([string]$Msg, [string]$Color = 'Gray') {
    # текст помилки Windows буває на кілька рядків, а рядок журналу один
    $Msg = $Msg -replace '\s*[\r\n]+\s*', ' '
    if ($script:Ctl) {
        $kind = switch -Regex ($Color) {
            'Green' { 'success'; break }
            'Red' { 'error'; break }
           
            'Cyan' { 'step'; break }
            'DarkYellow' { 'warning'; break }
            default { 'info' }
        }
        # зауваження поточного кроку потрапляють у підсумок
        if ($kind -eq 'error') { $script:StepErrors += @($Msg.Trim()) }
        elseif ($kind -eq 'warning') { $script:StepWarnings += @($Msg.Trim()) }
        [Console]::Out.WriteLine("##L|$kind|$Msg")
        [Console]::Out.Flush()
    } else { Write-Host $Msg -ForegroundColor $Color }
    if ($script:LogPath) {
        Add-Content -LiteralPath $script:LogPath -Value ("[{0}] {1}" -f (Get-Date -Format 'HH:mm:ss'), $Msg) -Encoding UTF8
    }
}

# Запис для відкату робиться ДО зміни: якщо роботу обірвуть, буде видно, що могло змінитися.
# Old і New: що було і що ставить ApexTune. Порожній Time означає недописаний рядок.
function Add-Undo([string]$Type, [string]$Target, [string]$Name = '', [string]$Kind = '', [string]$Old = '', [string]$New = '', [string]$OldKind = '') {
    [pscustomobject]@{ Type = $Type; Target = $Target; Name = $Name; Kind = $Kind; Old = $Old; Item = $script:CurrentItem
                       New = $New; OldKind = $OldKind; Undone = ''; Time = (Get-Date).ToString('s') } |
        Export-Csv -LiteralPath $script:UndoPath -Append -NoTypeInformation -Encoding UTF8 -ErrorAction Stop
}

# Значення реєстру як текст для журналу: без розгортання %змінних% і разом із типом
function Read-RegText([string]$Path, [string]$Name) {
    $key = try { Open-RegKey $Path } catch { $null }
    if (-not $key) { return @{ Text = '<absent>'; Kind = '' } }
    try {
        $value = $key.GetValue($Name, $null, 'DoNotExpandEnvironmentNames')
        if ($null -eq $value) { return @{ Text = '<absent>'; Kind = '' } }
        $kind = [string]$key.GetValueKind($Name)
        $text = switch ($kind) { 'Binary' { @($value) -join ',' } 'MultiString' { @($value) -join "`n" } default { [string]$value } }
        return @{ Text = $text; Kind = $kind }
    } finally { $key.Close() }
}

# Розділ реєстру без командлетів: так у багато разів швидше, і назви з «/» та «*» читаються правильно.
# Шлях: HKCU:\…, HKLM:\…, HKEY_…\… або Registry::HKEY_…\…. Якщо розділу немає, повертає $null; відмову в доступі не ховає
$RegHives = @{ HKCU = 'CurrentUser'; HKEY_CURRENT_USER = 'CurrentUser'; HKLM = 'LocalMachine'; HKEY_LOCAL_MACHINE = 'LocalMachine'; HKEY_CLASSES_ROOT = 'ClassesRoot'; HKEY_USERS = 'Users'; HKEY_CURRENT_CONFIG = 'CurrentConfig' }
function Open-RegKey([string]$Path, [switch]$Write, [switch]$Create) {
    $hive, $rest = ($Path -replace '^(Microsoft\.PowerShell\.Core\\)?Registry::', '') -split '\\', 2
    $hive = $RegHives[$hive.TrimEnd(':')]
    if (-not $hive) { throw "Невідомий розділ реєстру: $Path" }
    $base = [Microsoft.Win32.RegistryKey]::OpenBaseKey([Microsoft.Win32.RegistryHive]$hive, [Microsoft.Win32.RegistryView]::Default)
    if (-not $rest) { return $base }
    try { if ($Create) { return $base.CreateSubKey($rest) }; return $base.OpenSubKey($rest, [bool]$Write) } finally { $base.Close() }
}

# HKCU: і HKLM: читаємо напряму: командлети PowerShell у багато разів повільніші, а пунктів десятки
function Get-RegValue([string]$Path, [string]$Name) {
    try {
        if ($Path -match '^HK(CU|LM):\\') {
            $hive = if ($Matches[1] -eq 'CU') { 'HKEY_CURRENT_USER\' } else { 'HKEY_LOCAL_MACHINE\' }
            return [Microsoft.Win32.Registry]::GetValue($hive + $Path.Substring(6), $(if ($Name -eq '(default)') { '' } else { $Name }), $null)
        }
    } catch { return $null }
    try { return (Get-ItemProperty -LiteralPath $Path -Name $Name -ErrorAction Stop).$Name } catch { return $null }
}

# Значення для журналу: коротко й одним рядком
function Format-RegValue($Value) {
    if ($null -eq $Value -or [string]$Value -in '', '<absent>') { return 'немає' }
    $text = @($Value) -join ','
    if ($text.Length -gt 60) { $text = $text.Substring(0, 57) + '...' }
    return $text
}

function Set-Reg {
    param([string]$Path, [string]$Name, $Value, [string]$Kind = 'DWord', [switch]$NoUndo)
    if ($script:Tracing) { Add-Trace 'reg' $Path $Name $Kind (@($Value) -join ','); return }
    try {
        $curVal = Get-RegValue $Path $Name
        if ($null -ne $curVal) {
            $same = switch ($Kind) {
                'DWord'  { ($curVal -as [int64]) -eq ([int64]$Value) }
                'Binary' { (@($curVal) -join ',') -eq (@($Value) -join ',') }
                default  { [string]$curVal -eq [string]$Value }
            }
            if ($same) { $script:Skipped++; return }
        }
        if ($script:Scan) { Add-Pending $Name; return }
        if (-not (Test-Path -LiteralPath $Path)) { New-Item -Path $Path -Force | Out-Null }
        $was = Read-RegText $Path $Name
        if (-not $NoUndo) { Add-Undo 'reg' $Path $Name $Kind $was.Text $(@($Value) -join ',') $was.Kind }
        Log "reg: $Path\${Name}: $(Format-RegValue $was.Text) → $(Format-RegValue $Value)"
        Set-ItemProperty -LiteralPath $Path -Name $Name -Value $Value -Type $Kind -ErrorAction Stop
    } catch {
        if ($script:Scan) { Set-Unsure $_.Exception.Message; return }
        Log (Tr 'warnReg' $Path $Name ($_.Exception.Message)) 'DarkYellow'
    }
}

function Disable-Svc([string]$Name) {
    if ($script:Tracing) { Add-Trace 'service' $Name '' '' 'Disabled'; return }
    try {
        $s = Get-Service -Name $Name -ErrorAction SilentlyContinue -ErrorVariable miss
        if (-not $s -and (Test-NoAnswer $miss)) { throw $miss[0] }
        if (-not $s -or $s.StartType -eq 'Disabled') { $script:Skipped++; return }
        if ($script:Scan) { Add-Pending $Name; return }
        $kind = [string]$s.StartType
        if ($kind -eq 'Automatic') {
            $d = (Get-ItemProperty "HKLM:\SYSTEM\CurrentControlSet\Services\$Name" -ErrorAction SilentlyContinue).DelayedAutostart
            if ($d -eq 1) { $kind = 'AutomaticDelayed' }
        }
        # Kind: чи служба працювала, щоб відкат запустив її знову
        Add-Undo 'service' $Name '' $(if ($s.Status -eq 'Running') { 'Running' }) $kind 'Disabled'
        Stop-Service -Name $Name -Force -ErrorAction SilentlyContinue
        Set-Service -Name $Name -StartupType Disabled -ErrorAction Stop
        Log (Tr 'svcOff' $Name)
    } catch {
        if ($script:Scan) { Set-Unsure $_.Exception.Message; return }
        Log (Tr 'warnSvc' $Name ($_.Exception.Message)) 'DarkYellow'
    }
}

function Disable-Task([string]$Path, [string]$Name) {
    if ($script:Tracing) { Add-Trace 'task' $Path $Name '' 'Disabled'; return }
    try {
        if ($script:Scan -and $script:SlowState.Tasks) {
            $state = $script:SlowState.Tasks["$Path$Name"]
            if (-not $state -or $state -eq 'Disabled') { $script:Skipped++ } else { Add-Pending $Name }
            return
        }
        $t = Get-ScheduledTask -TaskPath $Path -TaskName $Name -ErrorAction SilentlyContinue -ErrorVariable miss
        if (-not $t -and (Test-NoAnswer $miss)) { throw $miss[0] }
        if (-not $t -or $t.State -eq 'Disabled') { $script:Skipped++; return }
        if ($script:Scan) { Add-Pending $Name; return }
        Add-Undo 'task' $Path $Name '' 'Enabled' 'Disabled'
        Log "task: вимкнути $Path$Name"
        Disable-ScheduledTask -InputObject $t -ErrorAction Stop | Out-Null
    } catch {
        if ($script:Scan) { Set-Unsure $_.Exception.Message; return }
        Log (Tr 'warnStep' ($_.Exception.Message)) 'DarkYellow'
    }
}

# Розмір папок у байтах; посилання на інші місця не рахуємо
$FolderSize = {
    param([string[]]$Paths)
    [long]$sum = 0
    $stack = New-Object 'Collections.Generic.Stack[string]'
    foreach ($p in $Paths) { if ([IO.File]::Exists($p)) { $sum += (New-Object IO.FileInfo($p)).Length } else { $stack.Push($p) } }
    while ($stack.Count) {
        try {
            foreach ($e in (New-Object IO.DirectoryInfo($stack.Pop())).EnumerateFileSystemInfos()) {
                if ($e.Attributes -band [IO.FileAttributes]::ReparsePoint) { continue }
                if ($e -is [IO.DirectoryInfo]) { $stack.Push($e.FullName) } else { $sum += $e.Length }
            }
        } catch { }
    }
    return $sum
}
function Get-FolderSize([string[]]$Paths) { & $FolderSize $Paths }

function Format-Size([long]$Bytes) {
    if ($Bytes -ge 1TB) { return '{0:0.0} ТБ' -f ($Bytes / 1TB) }
    if ($Bytes -ge 1GB) { return '{0:0.0} ГБ' -f ($Bytes / 1GB) }
    if ($Bytes -ge 1MB) { return '{0:0} МБ' -f ($Bytes / 1MB) }
    return '{0:0} КБ' -f [Math]::Ceiling($Bytes / 1KB)
}

# --- чого про стан пункту не можна сказати «застосовано» чи «ні» ---
# Windows не відповіла: стан невідомий, а не «застосовано». Поза перевіркою це помилка кроку
function Set-Unsure([string]$Why) {
    if ($script:Tracing) { return }
    if (-not $script:Scan) { throw $Why }
    if (-not $script:Unsure) { $script:Unsure = $Why.Trim() }
}
# На цьому ПК пункт нічого не змінить
function Set-NoUse([string]$Why) {
    if ($script:Tracing) { return }
    if ($script:Scan) { $script:NoUse = $Why } else { Log $Why 'DarkYellow' }
}
# Ще не так, як ставить ApexTune. Назви потрібні журналу, якщо Windows не прийняла зміну
function Add-Pending([string]$What) { $script:Pending++; if ($What) { $script:NotYet += @($What) } }
# Командлет нічого не повернув: такого у Windows немає чи вона не відповіла?
function Test-NoAnswer($Errors) { [bool]@($Errors | Where-Object { $_ -and $_.CategoryInfo -and [string]$_.CategoryInfo.Category -ne 'ObjectNotFound' }).Count }

function Act([bool]$Needed, [scriptblock]$Do) {
    if ($script:Tracing) { return }
    if (-not $Needed) { $script:Skipped++; return }
    if ($script:Scan) { $script:Pending++; return }
    & $Do
}

function Begin-Group { $script:Skipped = 0 }
function End-Group { if ($script:Skipped -gt 0) { Log (Tr 'skipInfo' $script:Skipped) 'DarkGray' } }

# Результати кроків для підсумку: ok / boot (чекає на перезавантаження) / warn / fail / skip / cancel
function Start-Step { $script:StepErrors = @(); $script:StepWarnings = @(); $script:StepInfo = ''; $script:StepBoot = $false }
function Add-Result([string]$Id, [string]$Title, [string]$State, [string]$Note = '') {
    $script:Results += @([pscustomobject]@{ Id = $Id; Title = $Title; State = $State; Note = $Note })
}
function Complete-Step([string]$Id, [string]$Title) {
    if ($script:StepErrors) { Add-Result $Id $Title 'fail' ($script:StepErrors -join "`n") }
    elseif ($script:StepWarnings) { Add-Result $Id $Title 'warn' ($script:StepWarnings -join "`n") }
    else { Add-Result $Id $Title $(if ($script:StepBoot) { 'boot' } else { 'ok' }) $script:StepInfo }
    return $script:Results[-1].State
}

# План продуктивності шукаємо за GUID: назви у powercfg перекладені.
# Копії «Максимальної продуктивності» мають інший GUID, але зберігають посилання на назву в реєстрі.
function Find-PerformancePlan([string[]]$Guids, [hashtable]$Names) {
    foreach ($p in @(@('e9a42b02-d5df-448d-aa00-03f14749eb61', 'Ultimate Performance|Максимальна продуктивність|Максимальная производительность'),
                     @('8c5e7fda-e8bf-4a96-9a85-a6e23a8c635c', 'High performance|Висока продуктивність|Высокая производительность'))) {
        if ($Guids -contains $p[0]) { return $p[0] }
        $hit = $Guids | Where-Object { $Names[$_] -match $p[1] } | Select-Object -First 1
        if ($hit) { return $hit }
    }
    return $null
}

# Активний план живлення і той, який поставить ApexTune
function Get-PowerPlans {
    $said = if ($script:SlowState.Plans) { $script:SlowState.Plans } else { @{ Active = (powercfg.exe /getactivescheme 2>$null | Out-String); List = (powercfg.exe /list 2>$null | Out-String) } }
    $active = if ($said.Active -match '([0-9a-fA-F-]{36})') { $Matches[1] } else { $null }
    $guids = @([regex]::Matches($said.List, '[0-9a-fA-F]{8}(-[0-9a-fA-F]{4}){3}-[0-9a-fA-F]{12}') | ForEach-Object { $_.Value })
    $names = @{}
    foreach ($g in $guids) { $names[$g] = [string](Get-RegValue "HKLM:\SYSTEM\CurrentControlSet\Control\Power\User\PowerSchemes\$g" 'FriendlyName') }
    return @{ Active = $active; Known = $guids.Count -gt 0; Target = (Find-PerformancePlan $guids $names) }
}

# --- таймери пробудження: дозвіл окремо для кожного плану, від мережі та від батареї ---
# 0 заборонено, 1 дозволено, 2 лише важливі
$WakeSub = '238c9fa8-0aad-41ed-83f4-97be242c8f20'; $WakeId = 'bd3b718a-0680-4d9d-8ab2-e1d2b4ac806d'
$PlansKey = 'HKLM:\SYSTEM\CurrentControlSet\Control\Power\User\PowerSchemes'
function Get-ActivePlan {
    $id = [string](Get-RegValue $PlansKey 'ActivePowerScheme')
    if (-not $id) { $id = [string](Get-PowerPlans).Active }
    return $id.ToLowerInvariant()
}
function Get-PlanIds {
    $key = Open-RegKey $PlansKey
    if (-not $key) { return }
    try { $key.GetSubKeyNames() | Where-Object { $_ -match '^[0-9a-fA-F-]{36}$' } | ForEach-Object { $_.ToLowerInvariant() } } finally { $key.Close() }
}
# «від мережі,від батареї», наприклад 1,2. '<gone>': такого плану вже немає, '<unknown>': Windows не відповіла
function Get-WakeTimers([string]$Plan) {
    if ($Plan -notin @(Get-PlanIds)) { return '<gone>' }
    $ref = [guid].MakeByRefType(); $out = [uint32].MakeByRefType()
    $api = New-NativeType 'Power' @(
        @('powrprof.dll', 'PowerReadACValueIndex', [uint32], @([IntPtr], $ref, $ref, $ref, $out)),
        @('powrprof.dll', 'PowerReadDCValueIndex', [uint32], @([IntPtr], $ref, $ref, $ref, $out))
    )
    $p = [guid]$Plan; $s = [guid]$WakeSub; $i = [guid]$WakeId; $ac = [uint32]0; $dc = [uint32]0
    try { if ($api::PowerReadACValueIndex([IntPtr]::Zero, [ref]$p, [ref]$s, [ref]$i, [ref]$ac) -or $api::PowerReadDCValueIndex([IntPtr]::Zero, [ref]$p, [ref]$s, [ref]$i, [ref]$dc)) { return '<unknown>' } } catch { return '<unknown>' }
    return "$ac,$dc"
}
function Set-WakeTimers([string]$Plan, [string]$Value) {
    $ac, $dc = $Value -split ','
    powercfg.exe /setacvalueindex $Plan $WakeSub $WakeId $ac
    if ($LASTEXITCODE -ne 0) { throw "Windows не змінила таймери пробудження (powercfg, код $LASTEXITCODE)." }
    powercfg.exe /setdcvalueindex $Plan $WakeSub $WakeId $dc
    if ($LASTEXITCODE -ne 0) { throw "Windows не змінила таймери пробудження (powercfg, код $LASTEXITCODE)." }
    # активний план Windows перечитує лише тоді, коли його вмикають знову
    if ($Plan -eq (Get-ActivePlan)) { powercfg.exe /setactive $Plan }
}

# Те, на що Windows відповідає повільно. Під час запуску питаємо про це у фоні, щоб вікно не завмирало.
# Працює в окремому середовищі. Чого не вдалося дізнатися, того в таблиці немає: тоді пункт перевіриться звичайним способом.
$SlowCheck = {
    $r = @{}
    try {
        $f = @{ Recall = 'NotPresent'; SMB1Protocol = 'NotPresent' }
        foreach ($x in @(Get-CimInstance Win32_OptionalFeature -Filter "Name='Recall' OR Name='SMB1Protocol'" -ErrorAction Stop)) {
            if ($x.InstallState -eq 1) { $f[[string]$x.Name] = 'Enabled' } elseif ($x.InstallState -eq 2) { $f[[string]$x.Name] = 'Disabled' }
        }
        $r.Features = $f
    } catch { }
    try {
        $dg = Get-CimInstance -Namespace 'root\Microsoft\Windows\DeviceGuard' -ClassName Win32_DeviceGuard -ErrorAction Stop
        $r.HvciOff = -not (@($dg.SecurityServicesConfigured) -contains 2) -and -not (@($dg.SecurityServicesRunning) -contains 2)
    } catch { }
    try {
        $t = @{}
        foreach ($p in '\Microsoft\Windows\Application Experience\', '\Microsoft\Windows\Customer Experience Improvement Program\') {
            foreach ($x in @(Get-ScheduledTask -TaskPath $p -ErrorAction Stop)) { $t["$p$($x.TaskName)"] = [string]$x.State }
        }
        # завдання AMD лежить у корені; чого не знайдено, того в таблиці немає
        foreach ($x in @(Get-ScheduledTask -TaskPath '\' -TaskName 'StartAUEP' -ErrorAction SilentlyContinue)) { $t["\$($x.TaskName)"] = [string]$x.State }
        if ($t.Count) { $r.Tasks = $t }
    } catch { }
    try {
        $p = @{ Active = (powercfg.exe /getactivescheme 2>$null | Out-String); List = (powercfg.exe /list 2>$null | Out-String) }
        if ($p.Active -and $p.List) { $r.Plans = $p }
    } catch { }
    try { $r.Boot = (Get-CimInstance Win32_OperatingSystem -ErrorAction Stop).LastBootUpTime } catch { }
    try { $r.Agent = @{ MemoryCompression = [bool](Get-MMAgent -ErrorAction Stop).MemoryCompression } } catch { }
    try { $r.Smb = @{ EnableSMB1Protocol = [bool](Get-SmbServerConfiguration -ErrorAction Stop).EnableSMB1Protocol } } catch { }
    try {
        $p = @(Get-NetFirewallProfile -ErrorAction Stop | Where-Object { $_ } | ForEach-Object { @{ Name = [string]$_.Name; Enabled = [string]$_.Enabled; DefaultInboundAction = [string]$_.DefaultInboundAction } })
        if ($p.Count) { $r.Firewall = $p }
    } catch { }
    try { $p = [string](Get-WindowsReservedStorageState -ErrorAction Stop).ReservedStorageState; if ($p) { $r.Reserved = [pscustomobject]@{ ReservedStorageState = $p } } } catch { }
    try {
        # тип системи та корпусу з BIOS, як у Test-Laptop
        $r.System = Get-CimInstance Win32_ComputerSystem -ErrorAction Stop
        $r.Laptop = $r.System.PCSystemType -eq 2 -or
            [bool]@(@((Get-CimInstance Win32_SystemEnclosure -ErrorAction Stop).ChassisTypes) | Where-Object { $_ -in 8, 9, 10, 11, 14, 30, 31, 32 }).Count
    } catch { }
    $r
}
# Пункти, які чекають на цю відповідь
$SlowKeys = 'COREISO', 'PR_CEIP', 'POWERPLAN', 'PR_RECALL', 'HD_SMB1', 'ES_MEMCOMP', 'HD_FIREWALL', 'RSTORAGE', 'TM_AMD'

# Клас із функціями Windows. Add-Type щоразу запускав би компілятор, а це найдовша частина запуску.
# Methods: бібліотека, функція, що повертає, типи параметрів
function New-NativeType([string]$Name, [object[]]$Methods) {
    if (-not $script:Native) { $script:Native = @{} }
    # ключ із назвами функцій: два набори з однаковою назвою не повинні підміняти один одного
    $id = "$Name $(@($Methods | ForEach-Object { $_[1] }) -join ' ')"
    if (-not $script:Native[$id]) {
        $box = [Reflection.Emit.AssemblyBuilder]::DefineDynamicAssembly((New-Object Reflection.AssemblyName "ApexTune.$Name"), [Reflection.Emit.AssemblyBuilderAccess]::Run)
        $class = $box.DefineDynamicModule($Name).DefineType("ApexTune.$Name", [Reflection.TypeAttributes]'Public, Class')
        foreach ($m in $Methods) {
            $f = $class.DefinePInvokeMethod($m[1], $m[0], [Reflection.MethodAttributes]'Public, Static, PinvokeImpl', [Reflection.CallingConventions]::Standard,
                $m[2], [type[]]$m[3], [Runtime.InteropServices.CallingConvention]::Winapi, [Runtime.InteropServices.CharSet]::Unicode)
            $f.SetImplementationFlags([Reflection.MethodImplAttributes]::PreserveSig)
        }
        $script:Native[$id] = $class.CreateType()
    }
    return $script:Native[$id]
}

# Кошик: розмір, очищення й переміщення до нього
function Get-BinApi {
    New-NativeType 'RecycleBin' @(
        @('shell32.dll', 'SHQueryRecycleBinW', [int], @([IntPtr], [IntPtr])),
        @('shell32.dll', 'SHEmptyRecycleBinW', [int], @([IntPtr], [IntPtr], [int])),
        @('shell32.dll', 'SHFileOperationW', [int], @([IntPtr]))
    )
}

function Get-ShellApi {
    New-NativeType 'Shell' @(
        @('shell32.dll', 'SetCurrentProcessExplicitAppUserModelID', [int], @([string])),
        @('kernel32.dll', 'GetConsoleWindow', [IntPtr], @()),
        @('user32.dll', 'LoadImageW', [IntPtr], @([IntPtr], [string], [int], [int], [int], [int])),
        @('user32.dll', 'SendMessageW', [IntPtr], @([IntPtr], [int], [IntPtr], [IntPtr])),
        @('dwmapi.dll', 'DwmSetWindowAttribute', [int], @([IntPtr], [int], [int].MakeByRefType(), [int]))
    )
}

# Темний рядок заголовка; старі Windows цього не вміють
function Set-DarkTitle($Window) {
    try {
        $on = 1
        [void](Get-ShellApi)::DwmSetWindowAttribute((New-Object Windows.Interop.WindowInteropHelper($Window)).Handle, 20, [ref]$on, 4)
    } catch { }
}

# Кеш CIM для швидкого старту (без повторних повільних запитів)
function Get-ComputerSystemCached {
    if ($null -eq $script:ComputerSystemCache) {
        $script:ComputerSystemCache = Get-CimInstance Win32_ComputerSystem -ErrorAction SilentlyContinue
    }
    return $script:ComputerSystemCache
}

function Preload-FeatureStates([string[]]$Names) {
    if (-not $script:FeatureStateCache) { $script:FeatureStateCache = @{} }
    $missing = @($Names | Where-Object { $_ -and -not $script:FeatureStateCache.ContainsKey($_) })
    if (-not $missing.Count) { return }
    $filter = ($missing | ForEach-Object { "Name='$_'" }) -join ' OR '
    foreach ($n in $missing) { $script:FeatureStateCache[$n] = 'Unknown' }
    try { $list = @(Get-CimInstance Win32_OptionalFeature -Filter $filter -ErrorAction Stop) } catch { return }
    foreach ($n in $missing) { $script:FeatureStateCache[$n] = 'NotPresent' }
    foreach ($f in $list) {
        if ($f.InstallState -eq 1) { $script:FeatureStateCache[$f.Name] = 'Enabled' }
        elseif ($f.InstallState -eq 2) { $script:FeatureStateCache[$f.Name] = 'Disabled' }
    }
}

# CIM набагато швидший за Get-WindowsOptionalFeature (DISM)
function Get-FeatureState([string]$Name) {
    if (-not $script:FeatureStateCache) { $script:FeatureStateCache = @{} }
    if ($script:FeatureStateCache.ContainsKey($Name)) { return $script:FeatureStateCache[$Name] }
    Preload-FeatureStates @($Name)
    return $script:FeatureStateCache[$Name]
}

# Після зміни питаємо DISM: лише він знає стан «вимкнеться після перезавантаження»
function Update-FeatureState([string]$Name) {
    $state = try { [string](Get-WindowsOptionalFeature -Online -FeatureName $Name -ErrorAction Stop).State } catch { '' }
    if (-not $script:FeatureStateCache) { $script:FeatureStateCache = @{} }
    $script:FeatureStateCache[$Name] = if ($state) { $state } else { 'Unknown' }
}

function Get-RecallState { Get-FeatureState 'Recall' }

function Get-OneDriveSetup {
    foreach ($p in "$env:SystemRoot\System32\OneDriveSetup.exe", "$env:SystemRoot\SysWOW64\OneDriveSetup.exe") {
        if (Test-Path -LiteralPath $p) { return $p }
    }
    return $null
}

function Test-OneDriveInstalled {
    foreach ($p in "$env:LOCALAPPDATA\Microsoft\OneDrive\OneDrive.exe",
                   "$env:ProgramFiles\Microsoft OneDrive\OneDrive.exe",
                   "${env:ProgramFiles(x86)}\Microsoft OneDrive\OneDrive.exe") {
        if (Test-Path -LiteralPath $p) { return $true }
    }
    return $false
}

function Set-AdsOff {
    $cdm = 'HKCU:\Software\Microsoft\Windows\CurrentVersion\ContentDeliveryManager'
    foreach ($n in 'SubscribedContent-338387Enabled', 'SubscribedContent-338388Enabled', 'SubscribedContent-338389Enabled',
                   'SubscribedContent-353694Enabled', 'SubscribedContent-353696Enabled', 'SubscribedContent-310093Enabled',
                   'SystemPaneSuggestionsEnabled', 'SoftLandingEnabled', 'RotatingLockScreenOverlayEnabled',
                   'SilentInstalledAppsEnabled', 'OemPreInstalledAppsEnabled', 'PreInstalledAppsEnabled') {
        Set-Reg $cdm $n 0
    }
}


# Фактичний стан HAGS від графічного драйвера (коли в реєстрі немає значення)
function Test-HagsOn {
    try {
        $api = New-NativeType 'Hags' @(@('gdi32.dll', 'D3DKMTEnumAdapters2', [int], @([IntPtr])), @('gdi32.dll', 'D3DKMTQueryAdapterInfo', [int], @([IntPtr])))
        $m = [Runtime.InteropServices.Marshal]; $word = [IntPtr]::Size; $one = 20
        # список: кількість, далі адреса масиву; адаптер: 20 байтів, номер на початку; запит: номер, тип, адреса відповіді, її розмір
        $list = $m::AllocHGlobal(2 * $word); $query = $m::AllocHGlobal(8 + 2 * $word); $answer = $m::AllocHGlobal(4); $all = [IntPtr]::Zero
        try {
            $m::WriteInt32($list, 0, 0); $m::WriteIntPtr($list, $word, [IntPtr]::Zero)
            if ($api::D3DKMTEnumAdapters2($list) -ne 0) { return $false }
            $count = $m::ReadInt32($list)
            if ($count -le 0) { return $false }
            $all = $m::AllocHGlobal($one * $count); $m::WriteIntPtr($list, $word, $all)
            if ($api::D3DKMTEnumAdapters2($list) -ne 0) { return $false }
            for ($i = 0; $i -lt [Math]::Min($count, $m::ReadInt32($list)); $i++) {
                $m::WriteInt32($answer, 0)
                $m::WriteInt32($query, 0, $m::ReadInt32($all, $i * $one)); $m::WriteInt32($query, 4, 70)
                $m::WriteIntPtr($query, 8, $answer); $m::WriteInt32($query, 8 + $word, 4)
                if ($api::D3DKMTQueryAdapterInfo($query) -eq 0 -and ($m::ReadInt32($answer) -band 2)) { return $true }
            }
            return $false
        } finally { foreach ($p in $list, $query, $answer, $all) { if ($p -ne [IntPtr]::Zero) { $m::FreeHGlobal($p) } } }
    } catch { return $false }
}

# Каже відкритим вікнам, що змінилися кольори Windows: інакше темна тема з'явилася б лише після входу
function Send-ThemeChange {
    try {
        $api = New-NativeType 'Colors' @(, @('user32.dll', 'SendMessageTimeoutW', [IntPtr], @([IntPtr], [int], [IntPtr], [string], [int], [int], [IntPtr])))
        [void]$api::SendMessageTimeoutW([IntPtr]0xFFFF, 0x1A, [IntPtr]::Zero, 'ImmersiveColorSet', 2, 1000, [IntPtr]::Zero)
    } catch { }
}

# Кооперативне керування фоновим завданням. Перевіряється лише між
# системними кроками: активну системну команду примусово не перериваємо.
function Wait-JobControl {
    if (-not $script:Ctl) { return $true }
    while ((Test-Path -LiteralPath "$($script:Ctl).pause") -and -not (Test-Path -LiteralPath "$($script:Ctl).cancel")) { Start-Sleep -Milliseconds 250 }
    if (Test-Path -LiteralPath "$($script:Ctl).cancel") {
        Log 'Скасування запитано. Поточний безпечний крок завершено; наступні кроки не запускатимуться.' 'Yellow'
        return $false
    }
    return $true
}
