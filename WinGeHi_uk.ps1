#Requires -Version 5.1
# =====================================================================
#  WinGeHi 0.6 (UA) - збалансована оптимізація Windows 11
#  0.6: ігрові налаштування, керування автозавантаженням через Windows Settings, розширене очищення кешу.
#  Одноразові інструменти обслуговування запускаються лише вручну та можуть не мати відкату.
#  Графічне вікно: позначте потрібні твіки та натисніть «Застосувати» або «Відкат змін»
#
#  Запуск у PowerShell від імені Адміністратора:
#     Set-ExecutionPolicy -Scope Process Bypass; .\WinGeHi_uk.ps1
# =====================================================================

[Console]::OutputEncoding = [System.Text.Encoding]::UTF8

$Strings = @{
    'errAdmin'     = '[ПОМИЛКА] Запустіть цей скрипт від імені Адміністратора!'
    'pressEnter'   = 'Натисніть Enter для виходу'
    'choice'       = 'Ваш вибір [{0}]'
    'alreadyTag'   = 'вже застосовано / не потрібно'
    'cont'         = 'Продовжити'
    'scanning'     = 'Перевіряю поточний стан системи...'
    'recallNone'   = 'Recall: не виявлено на цьому ПК'
    'recallOn'     = 'Recall: виявлено, УВІМКНЕНО'
    'recallOffSt'  = 'Recall: виявлено, вимкнено'
    'logHeader'    = 'WinGeHi 0.6 (UA), запуск {0}'
    'warnReg'      = '  [!] Не вдалося записати {0}\{1} : {2}'
    'svcOff'       = '  служба {0} вимкнена'
    'warnSvc'      = '  [!] Служба {0}: {1}'
    'warnStep'     = '  [!] Помилка: {0}'
    'skipInfo'     = '  вже було встановлено, пропущено: {0}'
    'sBackup'      = 'Резервні копії реєстру та BCD'
    'sInput'       = 'Введення: без акселерації миші, швидка клавіатура'
    'sBase'        = 'Пошук, телеметрія, Game DVR'
    'cleanSkip'    = '  [!] Скрипт лежить у папці Temp. Очистку пропущено, щоб не видалити бекап і лог.'
    'ramSkip'      = '  [!] RAM {0} ГБ (<16): DisablePagingExecutive і вимкнення стиснення пам''яті пропущено.'
    'recallDis'    = '  Recall вимкнено (діє після перезавантаження)'
    'done'         = "   ГОТОВО! ПЕРЕЗАВАНТАЖТЕ КОМП'ЮТЕР"
    'logLine'      = 'Лог:             {0}'
    'backupLine'   = 'Папка відкату:   {0}'
    'undoHint'     = 'Відкат змін:     у головному вікні натисніть «Відкат змін»'
    'finishQ'      = 'Що далі?'
    'finish1'      = '  [1] Повернутися до головного вікна'
    'finish2'      = '  [2] Закрити скрипт'
    'noBackups'    = 'Не знайдено жодної папки Backup_* з файлом undo.csv (шукав у: {0}).'
    'avail'        = 'Доступні резервні копії (новіші зверху):'
    'whichUndo'    = 'Яку відкотити? [Enter = найновішу]'
    'undoing'      = 'Відкат {0} записів із {1} ...'
    'uReg'         = 'реєстр: {0}\{1}'
    'uKey'         = 'ключ видалено: {0}'
    'uSvc'         = 'служба: {0} -> {1}'
    'uTask'        = 'завдання увімкнено: {0}'
    'uHib'         = 'гібернацію увімкнено'
    'uTick'        = 'dynamic tick повернуто'
    'uPlan'        = 'план живлення повернуто: {0}'
    'uMM'          = 'стиснення пам''яті увімкнено'
    'uNet'         = 'енергозбереження адаптера: {0}'
    'uWmi'         = 'енергозбереження пристроїв повернуто'
    'uRecall'      = 'Recall увімкнено'
    'smbAsk'       = 'SMBv1 небезпечний. Справді увімкнути знову'
    'smbOn'        = 'SMBv1 увімкнено'
    'smbKeep'      = 'SMBv1 залишено вимкненим'
    'uWarn'        = '  [!] {0} {1} {2}: {3}'
    'undoDone'     = "Готово. Перезавантажте комп'ютер."
    'undoFiles'    = 'Резервні .reg-файли та bcd.bak лежать у {0}'
    'baseList'     = '  - базові (застосовуються завжди): миша/клавіатура, Bing-пошук, Game DVR, телеметрія, платформні таймери'
    'startLog'     = 'Запуск оптимізації. Режим: {0}'
    'sTele'        = 'Телеметрія'
    'odRedirect'   = '  [!] Робочий стіл або документи лежать у папці OneDrive. Файли залишаться там (онлайн-файли лише в хмарі). Все одно видалити'
    'odFail'       = '  [!] OneDrive не видалено.'
    'notUndoable'  = 'Не відкочується: видалення OneDrive та вбудованих програм, очистка Temp.'
    'undoNot'      = 'Не відкочується: видалення OneDrive (встановіть знову з сайту Microsoft) та вбудованих програм (частину можна повернути з Microsoft Store), очистка Temp.'

    'q_SYSREPAIR'  = 'Обслуговування: DISM RestoreHealth + SFC Scannow'
    'q_TRIM'       = 'Оптимізація системного диска (SSD TRIM / HDD)'
    'q_DNSFLUSH'   = 'Очистити кеш DNS'
    'q_PCREPORT'   = 'Створити звіт про конфігурацію ПК'
    'q_NETTEST'    = 'Діагностика мережі: шлюз, DNS та інтернет'
    'q_POWERPLAN'  = 'План живлення: висока продуктивність'
    'q_STARTUP'    = 'Керування автозавантаженням (відкрити налаштування Windows)'
    'q_CLEANPLUS'  = 'Розширене очищення: тимчасові файли та кеш шейдерів'
    'q_RP'         = 'Створити точку відновлення'
    'q_CTX'        = 'Класичне контекстне меню (як у Windows 10)'
    'q_FAST'       = 'Швидкий інтерфейс (без затримки меню, швидше закриття програм)'
    'q_EDGE'       = 'Вимкнути фонову роботу й Startup Boost у Edge'
    'q_CLEAN'      = 'Очистити Temp і DNS-кеш'
    'q_DRV'        = 'Заборонити встановлення драйверів через Windows Update'
    'q_FS'         = 'NTFS: не оновлювати час останнього доступу до файлів'
    'q_EXPL'       = 'Провідник: приховані файли, розширення, відкривати "Цей ПК"'
    'q_ESPORTS'    = 'Кіберспорт: MPO вимк., DisablePagingExecutive, без стиснення пам''яті (потрібно 16+ ГБ RAM)'
    'q_BG'         = 'Заборонити фонову роботу програм'
    'q_INDEX'      = 'Вимкнути індексацію пошуку Windows Search (пошук стане повільнішим)'
    'q_UI'         = 'Прибрати рекламу, поради, Widgets і Copilot'
    'q_MAINT'      = 'Вимкнути автоматичне обслуговування Windows'
    'q_PRIVACY'    = 'Приватність: вимкнути Recall (якщо є на ПК), рекламний ID та історію активності'
    'q_GAMEBAR'    = 'Вимкнути Xbox Game Bar (кнопка контролера, стартова панель)'
    'q_STARTCLEAN' = 'Чисте меню Пуск (без рекомендацій та нещодавніх)'
    'q_PHONE'      = 'Вимкнути "Продовжити на телефоні" та Phone Link'
    'q_COREISO'    = 'Вимкнути Memory integrity (ізоляція ядра) [знижує захист]'
    'q_QOL'        = 'Зручності: End Task на панелі завдань, NumLock'
    'q_HARD'       = 'Захист від підключень: вимкнути RDP, віддалену допомогу, SMBv1; брандмауер'
    'q_VISUAL'     = 'Візуальні ефекти (власний набір)'
    'q_SERV'       = 'Вимкнути зайві служби (карти, факс, демо, геолокація тощо)'
    'q_NOUPDATE'   = 'Вимкнути автоматичні оновлення Windows [оновлення безпеки вручну]'
    'q_AI'         = 'Вимкнути Click to Do, службу ШІ та ШІ в Notepad, Paint, Edge'
    'q_EXTRA'      = 'Без затримки автозавантаження, залипання клавіш і Drag Tray; наведення 100 мс'
    'q_DEVICE'     = 'Без авто-шифрування BitLocker, WPBT і програм пристроїв; довгі шляхи'
    'q_DELIVERY'   = 'Вимкнути Delivery Optimization між ПК'
    'q_FOLDERS'    = 'Провідник: без автовизначення типу папок'
    'q_STORESEARCH'= 'Прибрати рекомендації Store з пошуку'
    'q_GAMES'      = 'Увімкнути Game Mode, HAGS і оптимізацію віконних ігор'
    'q_RSTORAGE'   = 'Вимкнути Reserved Storage'
    'q_ONEDRIVE'   = 'Видалити OneDrive [не відкочується]'
    'q_HIBER'      = 'Вимкнути гібернацію (разом зі швидким запуском)'
    'q_FASTBOOT'   = 'Вимкнути швидкий запуск (гібернація лишається)'
    'q_RECENT'     = 'Провідник: прибрати недавні файли та часті папки'
    'q_APPS'       = 'Видалити вбудовані програми та їх залишки  [не відкочується]'
}

function Tr([string]$Key) {
    $s = $Strings[$Key]
    if ($null -eq $s) { return $Key }
    if ($args.Count -gt 0) { return ($s -f $args) }
    return $s
}

function Ask-YN([string]$Text) {
    $a = Read-Host "$Text [Y/N]"
    return ($a -match '^[YyТт]')
}

function Info([string]$m, [string]$c = 'Gray') { Write-Host $m -ForegroundColor $c }

# ---------------------------------------------------------------------
#  Перевірка прав Адміністратора
# ---------------------------------------------------------------------
if (-not ([Security.Principal.WindowsPrincipal][Security.Principal.WindowsIdentity]::GetCurrent()).IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)) {
    Write-Host (Tr 'errAdmin') -ForegroundColor Red
    Read-Host (Tr 'pressEnter') | Out-Null
    Exit
}

$DataDir    = Join-Path $env:ProgramData 'WinGeHi'
$OldDirs    = @((Join-Path $env:ProgramData 'GeHi-Optimizer'))
$Root       = if ($PSScriptRoot) { $PSScriptRoot } else { $DataDir }
$SearchDirs = @($Root, $DataDir) + $OldDirs | Select-Object -Unique

$script:GuidRx = '[0-9a-fA-F]{8}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{12}'
$script:Scan = $false; $script:Pending = 0; $script:Skipped = 0
$script:RunDone = $false; $script:RecallOn = $false

$cv = Get-ItemProperty 'HKLM:\SOFTWARE\Microsoft\Windows NT\CurrentVersion' -ErrorAction SilentlyContinue
$script:WinBuild = [int]$cv.CurrentBuildNumber
$script:WinLabel = "$($cv.DisplayVersion) (build $($cv.CurrentBuildNumber).$($cv.UBR))"

# ---------------------------------------------------------------------
#  Допоміжні функції
# ---------------------------------------------------------------------
function Log([string]$Msg, [string]$Color = 'Gray') {
    Write-Host $Msg -ForegroundColor $Color
    if ($script:LogPath) {
        Add-Content -Path $script:LogPath -Value ("[{0}] {1}" -f (Get-Date -Format 'HH:mm:ss'), $Msg) -Encoding UTF8
    }
}

function Add-Undo([string]$Type, [string]$Target, [string]$Name = '', [string]$Kind = '', [string]$Old = '') {
    [pscustomobject]@{ Type = $Type; Target = $Target; Name = $Name; Kind = $Kind; Old = $Old; Item = $script:CurrentItem } |
        Export-Csv -Path $script:UndoPath -Append -NoTypeInformation -Encoding UTF8
}

function Get-RegValue([string]$Path, [string]$Name) {
    try { return (Get-ItemProperty -LiteralPath $Path -Name $Name -ErrorAction Stop).$Name } catch { return $null }
}

function Set-Reg {
    param([string]$Path, [string]$Name, $Value, [string]$Kind = 'DWord', [switch]$NoUndo)
    try {
        $old = '<absent>'
        $exists = Test-Path -LiteralPath $Path
        if ($exists) {
            $cur = Get-ItemProperty -LiteralPath $Path -Name $Name -ErrorAction SilentlyContinue
            if ($null -ne $cur -and $null -ne $cur.$Name) {
                $curVal = $cur.$Name
                $same = switch ($Kind) {
                    'DWord'  { ($curVal -as [int64]) -eq ([int64]$Value) }
                    'Binary' { (@($curVal) -join ',') -eq (@($Value) -join ',') }
                    default  { [string]$curVal -eq [string]$Value }
                }
                if ($same) { $script:Skipped++; return }
                $old = if ($Kind -eq 'Binary') { @($curVal) -join ',' } else { [string]$curVal }
            }
        }
        if ($script:Scan) { $script:Pending++; return }
        if (-not $exists) { New-Item -Path $Path -Force | Out-Null }
        if (-not $NoUndo) { Add-Undo 'reg' $Path $Name $Kind $old }
        Set-ItemProperty -LiteralPath $Path -Name $Name -Value $Value -Type $Kind -ErrorAction Stop
    } catch {
        Log (Tr 'warnReg' $Path $Name ($_.Exception.Message)) 'DarkYellow'
    }
}

function Disable-Svc([string]$Name) {
    try {
        $s = Get-Service -Name $Name -ErrorAction SilentlyContinue
        if (-not $s -or $s.StartType -eq 'Disabled') { $script:Skipped++; return }
        if ($script:Scan) { $script:Pending++; return }
        $kind = [string]$s.StartType
        if ($kind -eq 'Automatic') {
            $d = (Get-ItemProperty "HKLM:\SYSTEM\CurrentControlSet\Services\$Name" -ErrorAction SilentlyContinue).DelayedAutostart
            if ($d -eq 1) { $kind = 'AutomaticDelayed' }
        }
        Add-Undo 'service' $Name '' '' $kind
        Stop-Service -Name $Name -Force -ErrorAction SilentlyContinue
        Set-Service -Name $Name -StartupType Disabled -ErrorAction Stop
        Log (Tr 'svcOff' $Name)
    } catch {
        Log (Tr 'warnSvc' $Name ($_.Exception.Message)) 'DarkYellow'
    }
}

function Disable-Task([string]$Path, [string]$Name) {
    try {
        $t = Get-ScheduledTask -TaskPath $Path -TaskName $Name -ErrorAction SilentlyContinue
        if (-not $t -or $t.State -eq 'Disabled') { $script:Skipped++; return }
        if ($script:Scan) { $script:Pending++; return }
        Add-Undo 'task' $Path $Name
        Disable-ScheduledTask -InputObject $t -ErrorAction Stop | Out-Null
    } catch {
        Log (Tr 'warnStep' ($_.Exception.Message)) 'DarkYellow'
    }
}

function Act([bool]$Needed, [scriptblock]$Do) {
    if (-not $Needed) { $script:Skipped++; return }
    if ($script:Scan) { $script:Pending++; return }
    & $Do
}

function Begin-Group { $script:Skipped = 0 }
function End-Group { if ($script:Skipped -gt 0) { Log (Tr 'skipInfo' $script:Skipped) 'DarkGray' } }

function Get-RecallState {
    try {
        $f = Get-WindowsOptionalFeature -Online -FeatureName Recall -ErrorAction Stop
        if ($f) { return [string]$f.State }
        return 'NotPresent'
    } catch { return 'NotPresent' }
}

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

# ---------------------------------------------------------------------
#  Блоки твіків
# ---------------------------------------------------------------------
$Blocks = @{

    'RP' = {
        Act $true {
            Set-Reg 'HKLM:\SOFTWARE\Microsoft\Windows NT\CurrentVersion\SystemRestore' 'SystemRestorePointCreationFrequency' 0 -NoUndo
            Enable-ComputerRestore -Drive "$env:SystemDrive" -ErrorAction SilentlyContinue
            Checkpoint-Computer -Description "Before WinGehi optimization" -RestorePointType MODIFY_SETTINGS -ErrorAction Stop
        }
    }

    'CTX' = {
        $clsid = 'HKCU:\Software\Classes\CLSID\{86ca1aa0-34aa-4e8b-a509-50c905bae2a2}'
        Act (-not (Test-Path -LiteralPath $clsid)) {
            Add-Undo 'regkey' $clsid
            New-Item -Path "$clsid\InprocServer32" -Force | Out-Null
            Set-ItemProperty -LiteralPath "$clsid\InprocServer32" -Name '(default)' -Value '' -ErrorAction SilentlyContinue
        }
    }

    'COREISO' = {
        Set-Reg 'HKLM:\SYSTEM\CurrentControlSet\Control\DeviceGuard\Scenarios\HypervisorEnforcedCodeIntegrity' 'Enabled' 0
    }

    'FAST' = {
        Set-Reg 'HKCU:\Control Panel\Desktop' 'MenuShowDelay' '0' -Kind String
        Set-Reg 'HKCU:\Control Panel\Desktop' 'WaitToKillAppTimeout' '2000' -Kind String
    }

    'EDGE' = {
        Set-Reg 'HKLM:\SOFTWARE\Policies\Microsoft\Edge' 'StartupBoostEnabled' 0
        Set-Reg 'HKLM:\SOFTWARE\Policies\Microsoft\Edge' 'BackgroundModeEnabled' 0
    }

    'CLEAN' = {
        Act $true {
            $tmp = [string]$env:TEMP
            $wt  = "$env:SystemRoot\Temp"
            if ($Root.StartsWith($tmp, [StringComparison]::OrdinalIgnoreCase) -or $Root.StartsWith($wt, [StringComparison]::OrdinalIgnoreCase)) {
                Log (Tr 'cleanSkip') 'DarkYellow'
            } else {
                Remove-Item "$tmp\*" -Recurse -Force -ErrorAction SilentlyContinue
                Remove-Item "$wt\*"  -Recurse -Force -ErrorAction SilentlyContinue
            }
            ipconfig /flushdns | Out-Null
        }
    }

    'QOL' = {
        Set-Reg 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Explorer\Advanced\TaskbarDeveloperSettings' 'TaskbarEndTask' 1
        Set-Reg 'HKCU:\Control Panel\Keyboard' 'InitialKeyboardIndicators' '2' -Kind String
        Set-Reg 'Registry::HKEY_USERS\.DEFAULT\Control Panel\Keyboard' 'InitialKeyboardIndicators' '2' -Kind String
    }

    'DRV' = {
        Set-Reg 'HKLM:\SOFTWARE\Policies\Microsoft\Windows\WindowsUpdate' 'ExcludeWUDriversInQualityUpdate' 1
    }

    'HARD' = {
        Set-Reg 'HKLM:\SYSTEM\CurrentControlSet\Control\Terminal Server' 'fDenyTSConnections' 1
        Set-Reg 'HKLM:\SYSTEM\CurrentControlSet\Control\Remote Assistance' 'fAllowToGetHelp' 0
        $f = Get-WindowsOptionalFeature -Online -FeatureName SMB1Protocol -ErrorAction SilentlyContinue
        Act ([bool]($f -and $f.State -eq 'Enabled')) {
            Disable-WindowsOptionalFeature -Online -FeatureName SMB1Protocol -NoRestart -ErrorAction Stop | Out-Null
            Add-Undo 'action' 'smb1_on'
        }
        $smb = Get-SmbServerConfiguration -ErrorAction SilentlyContinue
        Act ([bool]($smb -and $smb.EnableSMB1Protocol)) {
            Set-SmbServerConfiguration -EnableSMB1Protocol $false -Force -ErrorAction Stop
            Add-Undo 'action' 'smb1srv_on'
        }
        foreach ($p in @(Get-NetFirewallProfile -ErrorAction SilentlyContinue)) {
            Act (([string]$p.Enabled -ne 'True') -or ([string]$p.DefaultInboundAction -ne 'Block')) {
                $old = "$($p.Enabled),$($p.DefaultInboundAction)"
                Set-NetFirewallProfile -Name $p.Name -Enabled True -DefaultInboundAction Block -ErrorAction Stop
                Add-Undo 'action' 'firewall' $p.Name '' $old
            }
        }
    }

    'FS' = {
        Set-Reg 'HKLM:\SYSTEM\CurrentControlSet\Control\FileSystem' 'NtfsDisableLastAccessUpdate' 1
    }

    'EXPL' = {
        $adv = 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Explorer\Advanced'
        Set-Reg $adv 'Hidden' 1
        Set-Reg $adv 'HideFileExt' 0
        Set-Reg $adv 'LaunchTo' 1
    }

    'ESPORTS' = {
        Set-Reg 'HKLM:\SOFTWARE\Microsoft\Windows NT\CurrentVersion\Multimedia\SystemProfile' 'SystemResponsiveness' 0
        Set-Reg 'HKLM:\SOFTWARE\Microsoft\Windows\Dwm' 'OverlayTestMode' 5
        $ram = [math]::Round((Get-CimInstance Win32_ComputerSystem).TotalPhysicalMemory / 1GB)
        if ($ram -ge 16) {
            Set-Reg 'HKLM:\SYSTEM\CurrentControlSet\Control\Session Manager\Memory Management' 'DisablePagingExecutive' 1
            $mm = (Get-MMAgent -ErrorAction SilentlyContinue).MemoryCompression
            Act ([bool]$mm) {
                Disable-MMAgent -MemoryCompression -ErrorAction SilentlyContinue
                Add-Undo 'action' 'mmagent_on'
            }
        } elseif (-not $script:Scan) {
            Log (Tr 'ramSkip' $ram) 'DarkYellow'
        }
    }

    'VISUAL' = {
        $d   = 'HKCU:\Control Panel\Desktop'
        $adv = 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Explorer\Advanced'
        $dwm = 'HKCU:\Software\Microsoft\Windows\DWM'
        Set-Reg 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Explorer\VisualEffects' 'VisualFXSetting' 3
        Set-Reg $d 'UserPreferencesMask' ([byte[]](0x90,0x12,0x03,0x80,0x10,0x00,0x00,0x00)) -Kind Binary
        Set-Reg "$d\WindowMetrics" 'MinAnimate' '0' -Kind String
        Set-Reg $adv 'TaskbarAnimations' 0
        Set-Reg $dwm 'EnableAeroPeek' 0
        Set-Reg $dwm 'AlwaysHibernateThumbnails' 0
        Set-Reg $d 'DragFullWindows' '1' -Kind String
        Set-Reg $d 'FontSmoothing' '2' -Kind String
        Set-Reg $adv 'IconsOnly' 0
        Set-Reg $adv 'ListviewAlphaSelect' 1
        Set-Reg $adv 'ListviewShadow' 1
    }

    'BG' = {
        Set-Reg 'HKCU:\Software\Microsoft\Windows\CurrentVersion\BackgroundAccessApplications' 'GlobalUserDisabled' 1
        Set-Reg 'HKLM:\SOFTWARE\Policies\Microsoft\Windows\AppPrivacy' 'LetAppsRunInBackground' 2
    }

    'SERV' = {
        foreach ($s in 'MapsBroker', 'Fax', 'RetailDemo', 'RemoteRegistry', 'lfsvc', 'WMPNetworkSvc', 'wisvc', 'WpcMonSvc', 'TrkWks', 'WalletService', 'SEMgrSvc', 'SmsRouter') { Disable-Svc $s }
    }

    'INDEX' = { Disable-Svc 'WSearch' }

    'UI' = {
        Set-AdsOff
        Set-Reg 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Explorer\Advanced' 'Start_IrisRecommendations' 0
        Set-Reg 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Explorer\Advanced' 'ShowSyncProviderNotifications' 0
        Set-Reg 'HKLM:\SOFTWARE\Policies\Microsoft\Dsh' 'AllowNewsAndInterests' 0
        Set-Reg 'HKCU:\Software\Policies\Microsoft\Windows\WindowsCopilot' 'TurnOffWindowsCopilot' 1
    }

    'MAINT' = {
        Set-Reg 'HKLM:\SOFTWARE\Microsoft\Windows NT\CurrentVersion\Schedule\Maintenance' 'MaintenanceDisabled' 1
    }

    'NOUPDATE' = {
        Set-Reg 'HKLM:\SOFTWARE\Policies\Microsoft\Windows\WindowsUpdate\AU' 'NoAutoUpdate' 1
    }

    'TELE' = {
        $pol = 'HKLM:\SOFTWARE\Policies\Microsoft'
        $dc  = "$pol\Windows\DataCollection"
        Set-Reg $dc 'DoNotShowFeedbackNotifications' 1
        Set-Reg $dc 'LimitDiagnosticLogCollection' 1
        Set-Reg $dc 'LimitDumpCollection' 1
        Set-Reg "$pol\Windows\TabletPC" 'PreventHandwritingDataSharing' 1
        Set-Reg "$pol\Windows\HandwritingErrorReports" 'PreventHandwritingErrorReports' 1
        Set-Reg "$pol\Windows\AppCompat" 'DisableInventory' 1
        Set-Reg "$pol\Windows\AppCompat" 'AITEnable' 0
        Set-Reg "$pol\Windows\AppCompat" 'DisableUAR' 1
        Set-Reg "$pol\SQMClient\Windows" 'CEIPEnable' 0
        Set-Reg "$pol\Windows\Windows Error Reporting" 'Disabled' 1
        Set-Reg "$pol\Windows\CloudContent" 'DisableWindowsConsumerFeatures' 1
        Set-Reg "$pol\Windows\System" 'AllowCrossDeviceClipboard' 0
        Set-Reg 'HKCU:\Software\Microsoft\Input\TIPC' 'Enabled' 0
        Set-Reg 'HKCU:\Software\Microsoft\InputPersonalization' 'RestrictImplicitInkCollection' 1
        Set-Reg 'HKCU:\Software\Microsoft\InputPersonalization' 'RestrictImplicitTextCollection' 1
        Set-Reg 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Privacy' 'TailoredExperiencesWithDiagnosticDataEnabled' 0
        Set-Reg 'HKCU:\Software\Policies\Microsoft\Windows\CloudContent' 'DisableTailoredExperiencesWithDiagnosticData' 1
        Set-Reg 'HKCU:\Software\Microsoft\Siuf\Rules' 'NumberOfSIUFInPeriod' 0
        $ss = 'HKCU:\Software\Microsoft\Windows\CurrentVersion\SearchSettings'
        Set-Reg $ss 'IsDynamicSearchBoxEnabled' 0
        Set-Reg $ss 'IsMSACloudSearchEnabled' 0
        Set-Reg $ss 'IsAADCloudSearchEnabled' 0
        foreach ($n in 'MetricsReportingEnabled', 'UserFeedbackAllowed', 'PersonalizationReportingEnabled',
                       'SpotlightExperiencesAndRecommendationsEnabled', 'ShowRecommendationsEnabled',
                       'PromotionalTabsEnabled', 'ShowMicrosoftRewards', 'EdgeShoppingAssistantEnabled', 'DiagnosticData') {
            Set-Reg "$pol\Edge" $n 0
        }
        Set-Reg $dc 'DisableOneSettingsDownloads' 1
        Set-Reg $dc 'AllowDeviceNameInTelemetry' 0
        Set-Reg 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Explorer\Advanced' 'Start_TrackProgs' 0
        Set-Reg 'HKCU:\Software\Policies\Microsoft\office\common\clienttelemetry' 'SendTelemetry' 3
        Set-Reg 'HKLM:\SYSTEM\CurrentControlSet\Control\Session Manager\Environment' 'POWERSHELL_TELEMETRY_OPTOUT' '1' -Kind String
        Disable-Svc 'diagsvc'
        Disable-Svc 'diagnosticshub.standardcollector.service'
        Disable-Task '\Microsoft\Windows\Autochk\' 'Proxy'
        Disable-Task '\Microsoft\Windows\DiskDiagnostic\' 'Microsoft-Windows-DiskDiagnosticDataCollector'
        Disable-Task '\Microsoft\Windows\Windows Error Reporting\' 'QueueReporting'
        Disable-Svc 'WerSvc'
        Set-Reg $dc 'AllowTelemetry' 0
        Disable-Svc 'DiagTrack'
        Disable-Svc 'dmwappushservice'
        Disable-Task '\Microsoft\Windows\Application Experience\' 'Microsoft Compatibility Appraiser'
        Disable-Task '\Microsoft\Windows\Application Experience\' 'ProgramDataUpdater'
        Disable-Task '\Microsoft\Windows\Customer Experience Improvement Program\' 'Consolidator'
        Disable-Task '\Microsoft\Windows\Customer Experience Improvement Program\' 'UsbCeip'
        Disable-Task '\Microsoft\Windows\Customer Experience Improvement Program\' 'KernelCeipTask'
        Disable-Task '\Microsoft\Windows\Feedback\Siuf\' 'DmClient'
        Disable-Task '\Microsoft\Windows\Feedback\Siuf\' 'DmClientOnScenarioDownload'
    }

    'PRIVACY' = {
        Set-Reg 'HKCU:\Software\Microsoft\Windows\CurrentVersion\AdvertisingInfo' 'Enabled' 0
        Set-Reg 'HKLM:\SOFTWARE\Policies\Microsoft\Windows\AdvertisingInfo' 'DisabledByGroupPolicy' 1
        $sys = 'HKLM:\SOFTWARE\Policies\Microsoft\Windows\System'
        Set-Reg $sys 'EnableActivityFeed' 0
        Set-Reg $sys 'PublishUserActivities' 0
        Set-Reg $sys 'UploadUserActivities' 0
        Act ([bool]$script:RecallOn) {
            Set-Reg 'HKLM:\SOFTWARE\Policies\Microsoft\Windows\WindowsAI' 'DisableAIDataAnalysis' 1
            Set-Reg 'HKLM:\SOFTWARE\Policies\Microsoft\Windows\WindowsAI' 'AllowRecallEnablement' 0
            Disable-WindowsOptionalFeature -Online -FeatureName Recall -NoRestart -ErrorAction Stop | Out-Null
            Add-Undo 'action' 'recall_on'
            Log (Tr 'recallDis')
        }
    }

    'GAMEBAR' = {
        $gb = 'HKCU:\Software\Microsoft\GameBar'
        Set-Reg $gb 'UseNexusForGameBarEnabled' 0
        Set-Reg $gb 'ShowStartupPanel' 0
        Set-Reg $gb 'GamePanelStartupTipIndex' 3
        Set-Reg 'HKCU:\System\GameConfigStore' 'GameDVR_Enabled' 0
        Set-Reg 'HKCU:\Software\Microsoft\Windows\CurrentVersion\GameDVR' 'AppCaptureEnabled' 0
        Set-Reg 'HKLM:\SOFTWARE\Policies\Microsoft\Windows\GameDVR' 'AllowGameDVR' 0
    }

    'STARTCLEAN' = {
        $adv = 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Explorer\Advanced'
        $st  = 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Start'
        Set-Reg $adv 'Start_Layout' 1
        Set-Reg $adv 'Start_TrackDocs' 0
        Set-Reg $adv 'Start_IrisRecommendations' 0
        Set-Reg $adv 'Start_AccountNotifications' 0
        Set-Reg $st 'ShowRecentList' 0
        Set-Reg $st 'ShowFrequentList' 0
        Set-AdsOff
        [byte[]]$places = 0xBC,0x24,0x8A,0x14,0x0C,0xD6,0x89,0x42,0xA0,0x80,0x6E,0xD9,0xBB,0xA2,0x48,0x82,
                          0x86,0x08,0x73,0x52,0xAA,0x51,0x43,0x42,0x9F,0x7B,0x27,0x76,0x58,0x46,0x59,0xD4
        Set-Reg $st 'VisiblePlaces' $places -Kind Binary
    }

    'PHONE' = {
        Set-Reg 'HKLM:\SOFTWARE\Policies\Microsoft\Windows\System' 'EnableMmx' 0
        Set-Reg 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Mobility' 'CrossDeviceEnabled' 0
        Set-Reg 'HKCU:\Software\Microsoft\Windows\CurrentVersion\CDP' 'CdpSessionUserAuthzPolicy' 0
    }

    'AI' = {
        foreach ($h in 'HKLM:\SOFTWARE', 'HKCU:\Software') { Set-Reg "$h\Policies\Microsoft\Windows\WindowsAI" 'DisableClickToDo' 1 }
        Disable-Svc 'WSAIFabricSvc'
        Set-Reg 'HKLM:\SOFTWARE\Policies\WindowsNotepad' 'DisableAIFeatures' 1
        $paint = 'HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Policies\Paint'
        foreach ($n in 'DisableCocreator', 'DisableGenerativeFill', 'DisableImageCreator', 'DisableGenerativeErase', 'DisableRemoveBackground') { Set-Reg $paint $n 1 }
        $edge = 'HKLM:\SOFTWARE\Policies\Microsoft\Edge'
        foreach ($n in 'CopilotCDPPageContext', 'CopilotPageContext', 'HubsSidebarEnabled', 'ComposeInlineEnabled', 'EdgeHistoryAISearchEnabled', 'NewTabPageBingChatEnabled') { Set-Reg $edge $n 0 }
        Set-Reg $edge 'GenAILocalFoundationalModelSettings' 1
    }

    'EXTRA' = {
        $ser = 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Explorer\Serialize'
        Set-Reg $ser 'StartupDelayInMSec' 0
        Set-Reg $ser 'WaitForIdleState' 0
        Set-Reg 'HKCU:\Control Panel\Accessibility\StickyKeys' 'Flags' '506' -Kind String
        Set-Reg 'HKCU:\Software\Microsoft\Windows\CurrentVersion\CDP' 'DragTrayEnabled' 0
        Set-Reg 'HKCU:\Control Panel\Mouse' 'MouseHoverTime' '100' -Kind String
    }

    'DEVICE' = {
        Set-Reg 'HKLM:\SYSTEM\CurrentControlSet\Control\BitLocker' 'PreventDeviceEncryption' 1
        Set-Reg 'HKLM:\SYSTEM\CurrentControlSet\Control\Session Manager' 'DisableWpbtExecution' 1
        Set-Reg 'HKLM:\SOFTWARE\Policies\Microsoft\Windows\Device Metadata' 'PreventDeviceMetadataFromNetwork' 1
        Set-Reg 'HKLM:\SYSTEM\CurrentControlSet\Control\FileSystem' 'LongPathsEnabled' 1
    }

    'DELIVERY' = {
        Set-Reg 'HKLM:\SOFTWARE\Policies\Microsoft\Windows\DeliveryOptimization' 'DODownloadMode' 0
    }

    'FOLDERS' = {
        Set-Reg 'HKCU:\Software\Classes\Local Settings\Software\Microsoft\Windows\Shell\Bags\AllFolders\Shell' 'FolderType' 'NotSpecified' -Kind String
    }

    'STORESEARCH' = {
        $db = "$env:LOCALAPPDATA\Packages\Microsoft.WindowsStore_8wekyb3d8bbwe\LocalState\store.db"
        $need = $false
        if (Test-Path -LiteralPath $db) {
            $acl = Get-Acl -LiteralPath $db -ErrorAction SilentlyContinue
            $need = -not ($acl -and @($acl.Access | Where-Object { $_.AccessControlType -eq 'Deny' }).Count)
        }
        Act $need {
            icacls.exe $db /deny '*S-1-1-0:F' | Out-Null
            if ($LASTEXITCODE -eq 0) { Add-Undo 'action' 'storesearch' $db }
        }
    }

    'GAMES' = {
        Set-Reg 'HKCU:\Software\Microsoft\GameBar' 'AutoGameModeEnabled' 1
        Set-Reg 'HKLM:\SYSTEM\CurrentControlSet\Control\GraphicsDrivers' 'HwSchMode' 2
        $dx  = 'HKCU:\Software\Microsoft\DirectX\UserGpuPreferences'
        $cur = [string](Get-RegValue $dx 'DirectXUserGlobalSettings')
        if ($cur -notmatch 'SwapEffectUpgradeEnable=1;') {
            $val = ($cur -replace 'SwapEffectUpgradeEnable=\d;', '') + 'SwapEffectUpgradeEnable=1;'
            Set-Reg $dx 'DirectXUserGlobalSettings' $val -Kind String
        } else { $script:Skipped++ }
    }

    'RSTORAGE' = {
        $st = Get-WindowsReservedStorageState -ErrorAction SilentlyContinue
        Act ([bool]($st -and [string]$st.ReservedStorageState -eq 'Enabled')) {
            Set-WindowsReservedStorageState -State Disabled -ErrorAction Stop | Out-Null
            Add-Undo 'action' 'rstorage_on'
        }
    }

    'ONEDRIVE' = {
        $setup = Get-OneDriveSetup
        Act ([bool]($setup -and (Test-OneDriveInstalled))) {
            if ($env:OneDrive) {
                $used = @([Environment]::GetFolderPath('Desktop'), [Environment]::GetFolderPath('MyDocuments')) |
                        Where-Object { $_ -and $_.StartsWith($env:OneDrive, [StringComparison]::OrdinalIgnoreCase) }
                if ($used -and -not (Ask-YN (Tr 'odRedirect'))) { return }
            }
            Stop-Process -Name OneDrive -Force -ErrorAction SilentlyContinue
            $args_ = @('/uninstall')
            if (Test-Path -LiteralPath "$env:ProgramFiles\Microsoft OneDrive\OneDrive.exe") { $args_ += '/allusers' }
            Start-Process -FilePath $setup -ArgumentList $args_ -Wait
            Start-Sleep -Seconds 5
            if (Test-OneDriveInstalled) { Log (Tr 'odFail') 'DarkYellow' }
        }
    }

    'FASTBOOT' = {
        Set-Reg 'HKLM:\SYSTEM\CurrentControlSet\Control\Session Manager\Power' 'HiberbootEnabled' 0
    }

    'RECENT' = {
        $ex = 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Explorer'
        Set-Reg $ex 'ShowRecent' 0
        Set-Reg $ex 'ShowFrequent' 0
        Set-Reg $ex 'ShowCloudFilesInQuickAccess' 0
    }

    'APPS' = {
        $names = 'Clipchamp.Clipchamp', 'Microsoft.BingNews', 'Microsoft.BingWeather', 'Microsoft.BingSearch',
                 'Microsoft.MicrosoftSolitaireCollection', 'Microsoft.WindowsFeedbackHub', 'Microsoft.GetHelp',
                 'Microsoft.Getstarted', 'Microsoft.Windows.DevHome', 'Microsoft.549981C3F5F10', 'Microsoft.Copilot',
                 'Microsoft.MicrosoftOfficeHub', 'Microsoft.Todos', 'Microsoft.PowerAutomateDesktop', 'MicrosoftTeams',
                 'MSTeams', 'Microsoft.OutlookForWindows', 'MicrosoftCorporationII.QuickAssist',
                 'MicrosoftCorporationII.MicrosoftFamily', 'Microsoft.People', 'Microsoft.ZuneVideo',
                 'Microsoft.WindowsMaps', 'Microsoft.MixedReality.Portal'
        $found = @(Get-AppxPackage -AllUsers -ErrorAction SilentlyContinue | Where-Object { $names -contains $_.Name })
        $prov  = @(Get-AppxProvisionedPackage -Online -ErrorAction SilentlyContinue | Where-Object { $names -contains $_.DisplayName })
        Act (($found.Count + $prov.Count) -gt 0) {
            $list = @($found.Name) + @($prov.DisplayName) | Where-Object { $_ } | Sort-Object -Unique
            Log ("Буде видалено:`n  " + ($list -join "`n  ")) 'Yellow'
            if (-not (Ask-YN 'Видалити ці програми разом з їхніми даними')) { return }
            foreach ($p in $prov) {
                try { Remove-AppxProvisionedPackage -Online -AllUsers -PackageName $p.PackageName -ErrorAction Stop | Out-Null }
                catch { Log (Tr 'warnStep' "$($p.DisplayName): $($_.Exception.Message)") 'DarkYellow' }
            }
            foreach ($a in $found) {
                try {
                    Remove-AppxPackage -Package $a.PackageFullName -AllUsers -ErrorAction Stop
                    # leftovers: the app's own data folder of the current user
                    $data = Join-Path $env:LOCALAPPDATA "Packages\$($a.PackageFamilyName)"
                    if ($a.PackageFamilyName -and (Test-Path -LiteralPath $data)) { Remove-Item -LiteralPath $data -Recurse -Force -ErrorAction SilentlyContinue }
                    Log "  - $($a.Name)"
                } catch { Log (Tr 'warnStep' "$($a.Name): $($_.Exception.Message)") 'DarkYellow' }
            }
        }
    }

    'HIBER' = {
        $hib = Get-RegValue 'HKLM:\SYSTEM\CurrentControlSet\Control\Power' 'HibernateEnabled'
        Act ($hib -ne 0) {
            powercfg /hibernate off
            if ($hib -eq 1) { Add-Undo 'action' 'hibernate_on' }
        }
    }
    # Одноразові інструменти обслуговування. Вони не змінюють постійні
    # параметри системи, тому не мають автоматичного відкату.
    'SYSREPAIR' = {
        Act $true {
            Log 'DISM: перевірка та відновлення сховища компонентів...' 'Cyan'
            & dism.exe /Online /Cleanup-Image /RestoreHealth
            if ($LASTEXITCODE -ne 0) { throw "DISM завершився з кодом $LASTEXITCODE" }
            Log 'SFC: перевірка системних файлів...' 'Cyan'
            & sfc.exe /scannow
            if ($LASTEXITCODE -ne 0) { Log "SFC завершився з кодом $LASTEXITCODE; перегляньте результат вище." 'DarkYellow' }
        }
    }

    'TRIM' = {
        Act $true {
            $letter = $env:SystemDrive.TrimEnd(':')
            $part = Get-Partition -DriveLetter $letter -ErrorAction Stop
            $disk = Get-Disk -Number $part.DiskNumber -ErrorAction Stop
            if ([string]$disk.MediaType -match 'SSD') {
                Log "Оптимізація SSD $($env:SystemDrive): ReTrim..." 'Cyan'
                Optimize-Volume -DriveLetter $letter -ReTrim -Verbose -ErrorAction Stop
            } elseif ([string]$disk.MediaType -match 'HDD') {
                Log "Оптимізація HDD $($env:SystemDrive): дефрагментація..." 'Cyan'
                Optimize-Volume -DriveLetter $letter -Defrag -Verbose -ErrorAction Stop
            } else {
                Log "Тип носія не визначено ($($disk.MediaType)); операцію пропущено для безпеки." 'DarkYellow'
            }
        }
    }

    'DNSFLUSH' = {
        Act $true {
            Log 'Очищення кешу DNS...' 'Cyan'
            & ipconfig.exe /flushdns
            if ($LASTEXITCODE -ne 0) { throw "ipconfig завершився з кодом $LASTEXITCODE" }
        }
    }

    'PCREPORT' = {
        Act $true {
            $reportPath = Join-Path $Root ("WinGeHi_PC_Report_{0}.txt" -f (Get-Date -Format 'yyyyMMdd_HHmmss'))
            $cpu = Get-CimInstance Win32_Processor -ErrorAction SilentlyContinue | Select-Object -First 1
            $gpu = Get-CimInstance Win32_VideoController -ErrorAction SilentlyContinue | ForEach-Object { $_.Name }
            $computer = Get-CimInstance Win32_ComputerSystem -ErrorAction Stop
            $ram = [math]::Round($computer.TotalPhysicalMemory / 1GB, 1)
            $os = Get-CimInstance Win32_OperatingSystem -ErrorAction SilentlyContinue
            $cpuLoad = [math]::Round((Get-CimInstance Win32_Processor -ErrorAction SilentlyContinue | Measure-Object -Property LoadPercentage -Average).Average, 0)
            $ramUsed = if ($os -and $os.TotalVisibleMemorySize) { [math]::Round(100 * ($os.TotalVisibleMemorySize - $os.FreePhysicalMemory) / $os.TotalVisibleMemorySize, 1) } else { 'н/д' }
            $sysDrive = Get-PSDrive -Name $env:SystemDrive.TrimEnd(':') -ErrorAction SilentlyContinue
            $disks = Get-PhysicalDisk -ErrorAction SilentlyContinue | Select-Object FriendlyName, MediaType, HealthStatus, @{N='SizeGB';E={[math]::Round($_.Size/1GB,1)}}
            $lines = @(
                'WinGeHi — звіт конфігурації ПК', ('Дата: {0}' -f (Get-Date)), ('Windows: {0}' -f $script:WinLabel),
                ('CPU: {0}' -f $cpu.Name), ('RAM: {0} GB (використання на момент звіту: {1}%)' -f $ram, $ramUsed), ('CPU load на момент звіту: {0}%' -f $cpuLoad), ('GPU: {0}' -f ($gpu -join '; ')),
                ('Системний диск: вільно {0} GB' -f $(if ($sysDrive) {[math]::Round($sysDrive.Free/1GB,1)} else {'н/д'})),
                ('Материнська плата: {0} {1}' -f (Get-CimInstance Win32_BaseBoard -ErrorAction SilentlyContinue | Select-Object -First 1 -ExpandProperty Manufacturer), (Get-CimInstance Win32_BaseBoard -ErrorAction SilentlyContinue | Select-Object -First 1 -ExpandProperty Product)),
                '', 'Фізичні диски:'
            )
            $lines += @($disks | Format-Table -AutoSize | Out-String)
            $lines += @('', 'Мережеві адаптери:', (Get-NetAdapter -ErrorAction SilentlyContinue | Format-Table -AutoSize | Out-String))
            $lines | Out-File -FilePath $reportPath -Encoding UTF8
            Log "Звіт створено: $reportPath" 'Green'
            Start-Process notepad.exe -ArgumentList @('"' + $reportPath + '"')
        }
    }

    'NETTEST' = {
        Act $true {
            Log 'Перевірка мережевого підключення...' 'Cyan'
            $cfg = Get-NetIPConfiguration -ErrorAction SilentlyContinue | Where-Object { $_.IPv4DefaultGateway } | Select-Object -First 1
            if (-not $cfg) { Log 'Активний IPv4-шлюз не знайдено.' 'DarkYellow' }
            else {
                $gw = $cfg.IPv4DefaultGateway.NextHop
                $okGw = Test-Connection -ComputerName $gw -Count 2 -Quiet -ErrorAction SilentlyContinue
                Log ("Шлюз {0}: {1}" -f $gw, $(if ($okGw) {'доступний'} else {'немає відповіді'})) $(if ($okGw) {'Green'} else {'DarkYellow'})
            }
            try { Resolve-DnsName www.microsoft.com -ErrorAction Stop | Select-Object -First 1 | Out-Null; Log 'DNS: працює (www.microsoft.com).' 'Green' }
            catch { Log ("DNS: помилка — {0}" -f $_.Exception.Message) 'DarkYellow' }
            $internet = Test-Connection -ComputerName 1.1.1.1 -Count 2 -Quiet -ErrorAction SilentlyContinue
            Log ("Зовнішнє з'єднання (1.1.1.1): {0}" -f $(if ($internet) {'доступне'} else {'немає відповіді'})) $(if ($internet) {'Green'} else {'DarkYellow'})
            Log 'Це базовий тест доступності; ICMP може блокуватися мережею або провайдером.' 'DarkGray'
        }
    }
    'POWERPLAN' = {
        $activeText = powercfg.exe /getactivescheme 2>$null | Out-String
        $activeGuid = if ($activeText -match '([0-9a-fA-F-]{36})') { $Matches[1] } else { $null }
        $plans = powercfg.exe /list 2>$null | Out-String
        $targetGuid = $null
        if ($plans -match '(?im)^.*([0-9a-fA-F-]{36}).*(Ultimate Performance|Максимальна продуктивність)') { $targetGuid = $Matches[1] }
        elseif ($plans -match '(?im)^.*([0-9a-fA-F-]{36}).*(High performance|Висока продуктивність)') { $targetGuid = $Matches[1] }
        if (-not $targetGuid) { Log 'План високої продуктивності не знайдено; нічого не змінено.' 'DarkYellow' }
        elseif ($activeGuid -and $activeGuid -ieq $targetGuid) { Log 'Вже активний план високої продуктивності.' 'DarkGray' }
        else {
            Act ([bool]$activeGuid) {
                powercfg.exe /setactive $targetGuid
                if ($LASTEXITCODE -ne 0) { throw "Не вдалося активувати план живлення (код $LASTEXITCODE)." }
                Add-Undo 'action' 'powerplan' '' '' $activeGuid
                Log 'Активовано план високої продуктивності. Повернення попереднього плану доступне через «Відкат змін».' 'Green'
            }
        }
    }

    'STARTUP' = {
        Act $true {
            Log 'Відкриваю системні налаштування автозавантаження. Зміни виконуйте вручну: вимикайте лише програми, призначення яких вам відоме.' 'Cyan'
            Start-Process 'ms-settings:startupapps'
        }
    }

    'CLEANPLUS' = {
        Act $true {
            $targets = @(
                (Join-Path $env:LOCALAPPDATA 'Temp'),
                (Join-Path $env:WINDIR 'Temp'),
                (Join-Path $env:LOCALAPPDATA 'D3DSCache')
            ) | Select-Object -Unique
            foreach ($folder in $targets) {
                if (-not (Test-Path -LiteralPath $folder)) { continue }
                $before = @(Get-ChildItem -LiteralPath $folder -Force -ErrorAction SilentlyContinue).Count
                Get-ChildItem -LiteralPath $folder -Force -ErrorAction SilentlyContinue |
                    Remove-Item -Recurse -Force -ErrorAction SilentlyContinue
                $after = @(Get-ChildItem -LiteralPath $folder -Force -ErrorAction SilentlyContinue).Count
                Log ("Очищення {0}: видалено/звільнено елементів орієнтовно {1}." -f $folder, [math]::Max(0, ($before - $after))) 'Gray'
            }
            Log 'Кеш шейдерів буде створено повторно під час наступного запуску ігор; перший запуск може бути довшим.' 'DarkYellow'
            Log 'Файли, які використовуються системою або програмами, пропущено.' 'Green'
        }
    }

}

# Описи та рекомендації для кожного пункту (RecType: yes / maybe / no)
$Items = @(
    @{
        K='RP'; D=1; Ask=$false; RecType='yes'
        Desc='Що робить: вмикає захист системного диска, знімає обмеження частоти та створює точку відновлення Windows перед змінами.'
        Rec='Рекомендація: Так (обов''язково). Додаткова страховка окрім вбудованого журналу відкату.'
    },
    @{
        K='CTX'; D=0; Ask=$false; RecType='yes'
        Desc='Що робить: повертає повне контекстне меню правої кнопки миші зі зразка Windows 10 без кнопки «Показати більше параметрів».'
        Rec='Рекомендація: Так (більшості користувачів значно зручніше).'
    },
    @{
        K='COREISO'; D=0; Ask=$false; RecType='no'
        Desc='Що робить: вимикає HVCI (цілісність пам''яті на базі гіпервізора). Зменшує навантаження на CPU/RAM, але знижує захист ядра.'
        Rec='Рекомендація: Ні для звичайного ПК. Можна вибрати лише на чисто ігровому ПК заради кількох % FPS.'
    },
    @{
        K='FAST'; D=0; Ask=$false; RecType='yes'
        Desc='Що робить: прибирає затримку відкриття вкладених меню (0 мс) та скорочує очікування завислих програм при вимкненні з 20 до 2 с.'
        Rec='Рекомендація: Так (будьте уважні з незбереженими проєктами перед вимкненням ПК).'
    },
    @{
        K='EDGE'; D=1; Ask=$false; RecType='yes'
        Desc='Що робить: забороняє Microsoft Edge працювати у фоні після закриття та запускатися разом із Windows (Startup Boost).'
        Rec='Рекомендація: Так, особливо якщо ви користуєтеся іншим браузером.'
    },
    @{
        K='CLEAN'; D=1; Ask=$false; RecType='yes'
        Desc='Що робить: очищає тимчасові файли з %TEMP% та C:\Windows\Temp і скидає кеш DNS (ipconfig /flushdns).'
        Rec='Рекомендація: Так. Безпечне прибирання сміття.'
    },
    @{
        K='QOL'; D=1; Ask=$false; RecType='yes'
        Desc='Що робить: додає пункт «Завершити завдання» в меню панелі завдань і вмикає NumLock при старті Windows.'
        Rec='Рекомендація: Так. Дуже зручні дрібниці без жодних мінусів.'
    },
    @{
        K='DRV'; D=1; Ask=$false; RecType='yes'
        Desc='Що робить: забороняє Windows Update автоматично завантажувати та перезаписувати драйвери (зокрема відеодрайвери).'
        Rec='Рекомендація: Так. Windows не поставить старий драйвер поверх свіжого від NVIDIA/AMD/Intel.'
    },
    @{
        K='HARD'; D=1; Ask=$false; RecType='yes'
        Desc='Що робить: вимикає RDP, віддалену допомогу та застарілий SMBv1; вмикає брандмауер із блокуванням непрошених вхідних підключень.'
        Rec='Рекомендація: Так, якщо не користуєтеся віддаленим робочим столом (RDP) або старим NAS на SMBv1.'
    },
    @{
        K='FS'; D=1; Ask=$false; RecType='yes'
        Desc='Що робить: вимикає оновлення мітки часу останнього доступу до файлів у NTFS (NtfsDisableLastAccessUpdate = 1).'
        Rec='Рекомендація: Так. Зменшує зайві операції запису на SSD без жодних мінусів.'
    },
    @{
        K='EXPL'; D=0; Ask=$false; RecType='yes'
        Desc='Що робить: показує приховані файли та розширення (.exe, .txt тощо), відкриває Провідник одразу на «Цей ПК».'
        Rec='Рекомендація: Так. Робить Провідник зручнішим і безпечнішим.'
    },
    @{
        K='ESPORTS'; D=0; Ask=$false; RecType='maybe'
        Desc='Що робить: SystemResponsiveness=0, вимикає MPO; при 16+ ГБ RAM вимикає стиснення пам''яті та вивантаження ядра у файл підкачки.'
        Rec='Рекомендація: Залежить від ПК. Для потужного ігрового ПК (16–32+ ГБ RAM) можна; при важкому фоні може швидше забитись RAM.'
    },
    @{
        K='VISUAL'; D=1; Ask=$false; RecType='yes'
        Desc='Що робить: вимикає зайві анімації, згасання та Aero Peek, але залишає згладжування шрифтів, ескізи та тіні значків.'
        Rec='Рекомендація: Так, якщо хочете різкий і чутливий інтерфейс.'
    },
    @{
        K='BG'; D=0; Ask=$false; RecType='no'
        Desc='Що робить: глобально забороняє UWP/Store-додаткам працювати у фоновому режимі.'
        Rec='Рекомендація: Ні. Можуть перестати приходити сповіщення з додатків Microsoft Store (звичайні .exe не чіпає).'
    },
    @{
        K='SERV'; D=0; Ask=$false; RecType='yes'
        Desc='Що робить: вимикає 9 рідко потрібних служб (Карти, Факс, Демо, Віддалений реєстр, Геолокація, WMP, Insider, Батьківський контроль, TrkWks).'
        Rec='Рекомендація: Так, якщо не користуєтеся батьківським контролем, Insider чи геолокацією.'
    },
    @{
        K='INDEX'; D=0; Ask=$false; RecType='no'
        Desc='Що робить: повністю вимикає службу індексації Windows Search (WSearch). Пошук файлів і програм стане повільнішим.'
        Rec='Рекомендація: Ні на сучасному SSD (користь мінімальна, а пошук погіршується). Ставте лише якщо маєте Everything.'
    },
    @{
        K='UI'; D=0; Ask=$false; RecType='yes'
        Desc='Що робить: прибирає рекламні блоки, поради, банери OneDrive у Провіднику, Віджети (новини/погода) та Copilot.'
        Rec='Рекомендація: Так. Прибирає майже весь візуальний спам із Windows 11.'
    },
    @{
        K='MAINT'; D=0; Ask=$false; RecType='no'
        Desc='Що робить: вимикає планове автоматичне обслуговування Windows у простої (діагностика, оптимізація дисків).'
        Rec='Рекомендація: Ні. Воно працює в простої й підтримує систему в нормальному стані.'
    },
    @{
        K='NOUPDATE'; D=0; Ask=$false; RecType='no'
        Desc='Що робить: повністю вимикає автоматичне оновлення Windows (NoAutoUpdate = 1).'
        Rec='Рекомендація: Ні. Система не отримуватиме патчі безпеки. Ставте лише якщо точно оновлюєтеся вручну.'
    },
    @{
        K='PRIVACY'; D=1; Ask=$false; RecType='yes'
        Desc='Що робить: вимикає рекламний ID, збір/синхронізацію історії активності та повністю деактивує Windows Recall (якщо він є).'
        Rec='Рекомендація: Так. Прибирає зайве стеження без впливу на програми.'
    },
    @{
        K='AI'; D=1; Ask=$false; RecType='yes'
        Desc='Що робить: вимикає Click to Do, службу WSAIFabricSvc та вбудований ШІ в Блокноті, Paint і Edge.'
        Rec='Рекомендація: Так, якщо не користуєтеся вбудованим ШІ в Paint/Блокноті/Edge.'
    },
    @{
        K='EXTRA'; D=1; Ask=$false; RecType='yes'
        Desc='Що робить: прибирає 10-секундну паузу автозавантаження, вимикає залипання клавіш (5x Shift) і Drag Tray; наведення миші 100 мс.'
        Rec='Рекомендація: Так. Робить систему приємнішою в щоденній роботі.'
    },
    @{
        K='DEVICE'; D=1; Ask=$false; RecType='yes'
        Desc='Що робить: вимикає авто-шифрування BitLocker, WPBT (нав''язане ПЗ з BIOS), авто-додатки пристроїв; вмикає довгі шляхи >260 символів.'
        Rec='Рекомендація: Так (окрім випадку, якщо на ноутбуці вам критично потрібен автоматичний BitLocker).'
    },
    @{
        K='DELIVERY'; D=1; Ask=$false; RecType='yes'
        Desc='Що робить: вимикає P2P-обмін оновленнями Windows з іншими ПК (Delivery Optimization).'
        Rec='Рекомендація: Так. Заощаджує трафік і ресурси диска.'
    },
    @{
        K='FOLDERS'; D=1; Ask=$false; RecType='yes'
        Desc='Що робить: вимикає автоматичне визначення типу папок (музика/фото) у Провіднику.'
        Rec='Рекомендація: Так. Папки з великою кількістю файлів відкриватимуться миттєво.'
    },
    @{
        K='STORESEARCH'; D=1; Ask=$false; RecType='yes'
        Desc='Що робить: блокує доступ до store.db, щоб у пошуку Windows не показувалися рекомендації Microsoft Store.'
        Rec='Рекомендація: Так, якщо дратують пропозиції магазину в пошуку.'
    },
    @{
        K='GAMES'; D=1; Ask=$false; RecType='yes'
        Desc='Що робить: вмикає Game Mode, апаратне планування GPU (HAGS) та оптимізацію віконних ігор (менша затримка кадру).'
        Rec='Рекомендація: Так для сучасних відеокарт (RTX 20xx+, RX 6000+).'
    },
    @{
        K='RSTORAGE'; D=1; Ask=$false; RecType='yes'
        Desc='Що робить: вимикає зарезервоване сховище Windows для оновлень, звільняючи ~7+ ГБ на диску C:.'
        Rec='Рекомендація: Так, особливо якщо на системному диску небагато місця.'
    },
    @{
        K='ONEDRIVE'; D=1; Ask=$false; RecType='maybe'
        Desc='Що робить: повністю видаляє OneDrive із системи (запитає підтвердження, якщо там лежать Робочий стіл/Документи).'
        Rec='Рекомендація: Так, якщо не користуєтеся OneDrive. Ні, якщо зберігаєте там файли (не відкочується автоматично).'
    },
    @{
        K='GAMEBAR'; D=0; Ask=$false; RecType='yes'
        Desc='Що робить: вимикає оверлей Xbox Game Bar, кнопку контролера та стартову панель.'
        Rec='Рекомендація: Так (окрім власників Ryzen 7900X3D/7950X3D/9950X3D, де Game Bar іноді потрібен для паркування ядер).'
    },
    @{
        K='STARTCLEAN'; D=0; Ask=$false; RecType='yes'
        Desc='Що робить: прибирає рекомендації, нещодавні файли й часті програми з меню Пуск; лишає лише папки «Провідник» і «Налаштування».'
        Rec='Рекомендація: Так, якщо хочете чистий і мінімалістичний Пуск.'
    },
    @{
        K='PHONE'; D=0; Ask=$false; RecType='yes'
        Desc='Що робить: вимикає «Продовжити на телефоні» та інтеграцію зі смартфоном (Phone Link).'
        Rec='Рекомендація: Так, якщо не користуєтеся Phone Link. Ні, якщо синхронізуєте телефон із ПК.'
    },
    @{
        K='FASTBOOT'; D=1; Ask=$false; RecType='yes'
        Desc='Що робить: вимикає швидкий запуск, тому «Вимкнення» повністю перезапускає ядро. Гібернація не змінюється.'
        Rec='Рекомендація: Так. Холодний старт може стати трохи довшим.'
    },
    @{
        K='RECENT'; D=1; Ask=$false; RecType='yes'
        Desc='Що робить: прибирає недавні файли, часті папки та хмарні файли з головної сторінки Провідника.'
        Rec='Рекомендація: Так, якщо не відкриваєте файли з цього списку.'
    },
    @{
        K='APPS'; D=0; Ask=$false; RecType='maybe'
        Desc='Що робить: видаляє Clipchamp, News, Weather, Bing Search, Solitaire, Feedback Hub, Get Help, Get Started, Dev Home, Cortana, Copilot, Office Hub, To Do, Power Automate, Teams, новий Outlook, Quick Assist, Family, People, Films & TV, Maps, Mixed Reality та їхні дані.'
        Rec='Рекомендація: Перегляньте список. Перед видаленням у консолі буде запит.'
    },
    @{
        K='SYSREPAIR'; D=0; Ask=$true; RecType='maybe'
        Desc='Що робить: запускає DISM RestoreHealth, а потім SFC Scannow для перевірки та відновлення компонентів і системних файлів Windows. Може тривати довго та потребує інтернету для частини сценаріїв DISM.'
        Rec='Рекомендація: Запускати при підозрі на пошкодження Windows або після невдалих оновлень. Це обслуговування, а не прискорення FPS. Не вимикайте ПК під час виконання.'
    },
    @{
        K='TRIM'; D=0; Ask=$true; RecType='maybe'
        Desc='Що робить: визначає тип системного диска та запускає ReTrim для SSD або Optimize-Volume -Defrag для HDD. Працює лише із системним томом.'
        Rec='Рекомендація: Періодично або після проблем із оптимізацією диска. Windows зазвичай виконує це автоматично; ручний запуск не гарантує приросту швидкості.'
    },
    @{
        K='DNSFLUSH'; D=0; Ask=$true; RecType='maybe'
        Desc='Що робить: очищає локальний кеш DNS через ipconfig /flushdns. Не змінює DNS-сервери та не скидає мережеві налаштування.'
        Rec='Рекомендація: Лише якщо виникають проблеми з відкриттям сайтів або застарілим DNS-кешем.'
    },
    @{
        K='HIBER'; D=0; Ask=$true; RecType='maybe'
        Desc='Що робить: вимикає гібернацію (видаляє hiberfil.sys і звільняє кілька ГБ). Разом із нею зникає й швидкий запуск.'
        Rec='Рекомендація: Для стаціонарного ПК — Так. Для ноутбука — Ні, якщо користуєтеся гібернацією при закритті кришки.'
    },
    @{
        K='PCREPORT'; D=0; Ask=$true; RecType='maybe'
        Desc='Що робить: збирає відомості про Windows, процесор, оперативну пам''ять, відеокарти, фізичні диски та мережеві адаптери у TXT-звіт.'
        Rec='Рекомендація: Використовуйте перед налаштуванням ПК або коли потрібно надіслати конфігурацію для діагностики.'
    },
    @{
        K='NETTEST'; D=0; Ask=$true; RecType='maybe'
        Desc='Що робить: перевіряє доступність локального шлюзу, DNS-розв''язання та зовнішнього IP. Не змінює мережеві параметри.'
        Rec='Рекомендація: Запускайте при проблемах із мережею. ICMP може блокуватися роутером або провайдером.'
    },
    @{
        K='POWERPLAN'; D=0; Ask=$true; RecType='maybe'
        Desc='Що робить: перемикає Windows на наявний план «Висока продуктивність» або «Максимальна продуктивність». Попередній план зберігається у журналі відкату.'
        Rec='Рекомендація: Не є обов''язковим для ігор. На ноутбуках може збільшити нагрівання, шум і витрату батареї; сучасний збалансований план часто достатній.'
    }
    ,@{
        K='STARTUP'; D=0; Ask=$true; RecType='maybe'
        Desc='Що робить: відкриває штатну сторінку Windows 11 «Програми автозавантаження». Тут можна вимкнути зайві програми без видалення їх із ПК.'
        Rec='Рекомендація: Перевіряйте назву та призначення програми. Не вимикайте драйвери, засоби безпеки, аудіо/тачпад утиліти та невідомі системні компоненти.'
    }
    ,@{
        K='CLEANPLUS'; D=0; Ask=$true; RecType='maybe'
        Desc='Що робить: очищає тимчасові файли користувача й Windows, а також кеш Direct3D шейдерів. Файли, які зайняті системою, пропускаються.'
        Rec='Рекомендація: Запускайте за потреби, коли потрібно звільнити місце. Кеш шейдерів буде створено повторно, тому після очищення перший запуск окремих ігор може бути довшим. Операція не має повного відкату.'
    }
)
foreach ($i in $Items) { $i.Q = Tr "q_$($i.K)" }

function Test-Applied([string]$Key) {
    $script:Scan = $true; $script:Pending = 0
    try { $null = & $Blocks[$Key] } catch { $script:Pending++ }
    $script:Scan = $false
    return ($script:Pending -eq 0)
}

function Do-Step([string]$Key) {
    if ($script:T[$Key] -ne 1) { return }
    Log "> $(Tr "q_$Key")" 'Cyan'
    Begin-Group
    $script:CurrentItem = $Key
    try { $null = & $Blocks[$Key] } catch { Log (Tr 'warnStep' ($_.Exception.Message)) 'Red' }
    $script:CurrentItem = ''
    End-Group
}

# ---------------------------------------------------------------------
#  ОПТИМІЗАЦІЯ
# ---------------------------------------------------------------------
function Invoke-Optimize {
    $script:RunDone = $false
    $TS = Get-Date -Format "yyyyMMdd_HHmmss"
    $script:LogPath   = Join-Path $Root "WinGeHi_log_$TS.txt"
    $BackupDir        = Join-Path $Root "Backup_$TS"
    $script:UndoPath  = Join-Path $BackupDir "undo.csv"
    New-Item -ItemType Directory -Path $BackupDir -Force | Out-Null
    (Tr 'logHeader' $TS) | Out-File -FilePath $script:LogPath -Encoding utf8

    Write-Host ""
    Write-Host (Tr 'scanning') -ForegroundColor DarkGray
    $recallState = Get-RecallState
    $script:RecallOn = ($recallState -in 'Enabled', 'EnablePending')
    $Applied = @{}
    foreach ($i in $Items) {
        $Applied[$i.K] = $false
        if ($i.K -in 'RP', 'CLEAN') { continue }
        $Applied[$i.K] = Test-Applied $i.K
    }

    $script:T = @{}
    foreach ($i in $Items) { $script:T[$i.K] = [int]($i.K -in $script:GuiSel) }
    $skipped = @($Items | Where-Object { $Applied[$_.K] })

    Clear-Host
    Log (Tr 'startLog' 'GUI (UA)') 'Yellow'
    foreach ($i in $skipped) { Log "  - $($i.Q) [$(Tr 'alreadyTag')]" 'DarkGray' }

    Do-Step 'RP'

    Log "> $(Tr 'sBackup')" 'Cyan'
    reg export "HKCU\Control Panel\Mouse"    "$BackupDir\Mouse.reg"      /y >$null 2>&1
    reg export "HKCU\Control Panel\Keyboard" "$BackupDir\Keyboard.reg"   /y >$null 2>&1
    reg export "HKCU\Control Panel\Desktop"  "$BackupDir\Desktop.reg"    /y >$null 2>&1
    reg export "HKCU\Software\Microsoft\Windows\CurrentVersion\Start" "$BackupDir\Start.reg" /y >$null 2>&1
    reg export "HKLM\SYSTEM\CurrentControlSet\Control\DeviceGuard" "$BackupDir\DeviceGuard.reg" /y >$null 2>&1
    bcdedit /export "$BackupDir\bcd.bak" >$null 2>&1

    Log "> $(Tr 'sInput')" 'Cyan'
    Begin-Group
    Set-Reg 'HKCU:\Control Panel\Keyboard' 'KeyboardDelay' '0' -Kind String
    Set-Reg 'HKCU:\Control Panel\Keyboard' 'KeyboardSpeed' '31' -Kind String
    Set-Reg 'HKCU:\Control Panel\Mouse' 'MouseSpeed' '0' -Kind String
    Set-Reg 'HKCU:\Control Panel\Mouse' 'MouseThreshold1' '0' -Kind String
    Set-Reg 'HKCU:\Control Panel\Mouse' 'MouseThreshold2' '0' -Kind String
    Set-Reg 'HKCU:\Control Panel\Mouse' 'MouseSensitivity' '10' -Kind String
    End-Group

    Log "> $(Tr 'sBase')" 'Cyan'
    Begin-Group
    Set-Reg 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Search' 'BingSearchEnabled' 0
    Set-Reg 'HKCU:\Software\Policies\Microsoft\Windows\Explorer' 'DisableSearchBoxSuggestions' 1
    Set-Reg 'HKLM:\SOFTWARE\Policies\Microsoft\Windows\Windows Search' 'DisableWebSearch' 1
    Set-Reg 'HKLM:\SOFTWARE\Policies\Microsoft\Windows\Windows Search' 'AllowCloudSearch' 0
    Set-Reg 'HKCU:\System\GameConfigStore' 'GameDVR_Enabled' 0
    Set-Reg 'HKCU:\Software\Microsoft\Windows\CurrentVersion\GameDVR' 'AppCaptureEnabled' 0
    Set-Reg 'HKLM:\SOFTWARE\Policies\Microsoft\Windows\GameDVR' 'AllowGameDVR' 0
    End-Group

    $bcd = (bcdedit /enum '{current}' 2>$null | Out-String)
    foreach ($t in 'useplatformclock', 'useplatformtick') {
        if ($bcd -match "(?m)^$t\s+(\S+)") {
            $old = if ($Matches[1] -match '^(yes|on|true|1|так|да)$') { 'yes' } else { 'no' }
            bcdedit /deletevalue '{current}' $t 2>$null | Out-Null
            if ($LASTEXITCODE -eq 0) { Add-Undo 'action' 'bcdtimer' $t '' $old }
        }
    }

    Log "> $(Tr 'sTele')" 'Cyan'
    Begin-Group
    try { $null = & $Blocks['TELE'] } catch { Log (Tr 'warnStep' ($_.Exception.Message)) 'Red' }
    End-Group

    foreach ($i in $Items) { if ($i.K -notin 'RP', 'CLEAN') { Do-Step $i.K } }
    Do-Step 'CLEAN'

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

function Invoke-UndoRow($r) {
    switch ($r.Type) {

        'reg' {
            if ($r.Old -eq '<absent>') {
                Remove-ItemProperty -LiteralPath $r.Target -Name $r.Name -ErrorAction SilentlyContinue
            } else {
                if (-not (Test-Path -LiteralPath $r.Target)) { New-Item -Path $r.Target -Force | Out-Null }
                if ($r.Kind -eq 'DWord') { $v = [int]$r.Old }
                elseif ($r.Kind -eq 'Binary') { [byte[]]$v = @($r.Old -split ',' | ForEach-Object { [byte]$_ }) }
                else { $v = $r.Old }
                Set-ItemProperty -LiteralPath $r.Target -Name $r.Name -Value $v -Type $r.Kind -ErrorAction Stop
            }
            Info (Tr 'uReg' $r.Target $r.Name)
        }

        'regkey' {
            Remove-Item -LiteralPath $r.Target -Recurse -Force -ErrorAction SilentlyContinue
            Info (Tr 'uKey' $r.Target)
        }

        'service' {
            switch ($r.Old) {
                'AutomaticDelayed' { sc.exe config $r.Target start= delayed-auto | Out-Null }
                'Automatic'        { Set-Service -Name $r.Target -StartupType Automatic -ErrorAction Stop }
                'Manual'           { Set-Service -Name $r.Target -StartupType Manual -ErrorAction Stop }
                default            { }
            }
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
                'mmagent_on'   { Enable-MMAgent -MemoryCompression -ErrorAction Stop; Info (Tr 'uMM') }
                'netpm'        { Enable-NetAdapterPowerManagement -Name $r.Name -NoRestart -ErrorAction Stop; Info (Tr 'uNet' $r.Name) }
                'smb1srv_on'   { if (Ask-YN (Tr 'smbAsk')) { Set-SmbServerConfiguration -EnableSMB1Protocol $true -Force -ErrorAction Stop; Info (Tr 'smbOn') } else { Info (Tr 'smbKeep') } }
                'firewall'     { $o = $r.Old -split ','; Set-NetFirewallProfile -Name $r.Name -Enabled $o[0] -DefaultInboundAction $o[1] -ErrorAction Stop }
                'bcdtimer'     { bcdedit /set '{current}' $r.Name $r.Old | Out-Null }
                'storesearch'  { icacls.exe $r.Name /remove:d '*S-1-1-0' | Out-Null }
                'rstorage_on'  { Set-WindowsReservedStorageState -State Enabled -ErrorAction Stop | Out-Null }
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
                    } else { Info (Tr 'smbKeep') }
                }
            }
        }
    }
}

# Journals that hold changes of single tweaks (made by this version or newer)
function Get-UndoJournals {
    Get-ChildItem -Path $SearchDirs -Directory -Filter 'Backup_*' -ErrorAction SilentlyContinue |
        Sort-Object Name -Descending |
        ForEach-Object { Join-Path $_.FullName 'undo.csv' } |
        Where-Object { Test-Path -LiteralPath $_ }
}

function Get-RevertableKeys {
    Get-UndoJournals | ForEach-Object { Import-Csv -LiteralPath $_ -Encoding UTF8 } |
        ForEach-Object { $_.Item } | Where-Object { $_ } | Select-Object -Unique
}

# Undo only the chosen tweaks: newest changes first, so the oldest value wins
function Invoke-Revert([string[]]$Keys) {
    foreach ($journal in @(Get-UndoJournals)) {
        $rows = @(Import-Csv -LiteralPath $journal -Encoding UTF8)
        $done = @()
        for ($n = $rows.Count - 1; $n -ge 0; $n--) {
            $r = $rows[$n]
            if (-not $r.Item -or $r.Item -notin $Keys) { continue }
            try { Invoke-UndoRow $r; $done += $n }
            catch { Write-Host (Tr 'uWarn' $r.Type $r.Target $r.Name ($_.Exception.Message)) -ForegroundColor DarkYellow }
        }
        if ($done.Count -eq 0) { continue }
        # reverted entries leave the journal
        $left = @(for ($n = 0; $n -lt $rows.Count; $n++) { if ($n -notin $done) { $rows[$n] } })
        if ($left) { $left | Export-Csv -LiteralPath $journal -NoTypeInformation -Encoding UTF8 }
        else { Remove-Item -LiteralPath $journal -Force }
    }
    Write-Host ''
    Write-Host 'Вибрані твіки відкочено. Перезавантажте ПК.' -ForegroundColor Green
    $script:RunDone = $true
}

# ---------------------------------------------------------------------
#  ВІДНОВЛЕННЯ (ВІДКАТ)
# ---------------------------------------------------------------------
function Invoke-Restore {
    $script:RunDone = $false
    $folders = @(Get-ChildItem -Path $SearchDirs -Directory -Filter 'Backup_*' -ErrorAction SilentlyContinue |
                 Where-Object { Test-Path (Join-Path $_.FullName 'undo.csv') } |
                 Sort-Object Name -Descending)
    if ($folders.Count -eq 0) {
        Write-Host (Tr 'noBackups' ($SearchDirs -join ', ')) -ForegroundColor Red
        Read-Host (Tr 'pressEnter') | Out-Null
        return
    }

    Write-Host (Tr 'avail') -ForegroundColor Yellow
    for ($k = 0; $k -lt $folders.Count; $k++) { Write-Host ("  [{0}] {1}" -f ($k + 1), $folders[$k].FullName) }
    $sel = Read-Host (Tr 'whichUndo')
    $idx = 0
    if ($sel -match '^\d+$' -and [int]$sel -ge 1 -and [int]$sel -le $folders.Count) { $idx = [int]$sel - 1 }
    $Dir = $folders[$idx].FullName

    $rows = @(Import-Csv -Path (Join-Path $Dir 'undo.csv') -Encoding UTF8)
    [array]::Reverse($rows)
    Write-Host (Tr 'undoing' $rows.Count $Dir) -ForegroundColor Cyan

    foreach ($r in $rows) {
        try { Invoke-UndoRow $r }
        catch { Write-Host (Tr 'uWarn' $r.Type $r.Target $r.Name ($_.Exception.Message)) -ForegroundColor DarkYellow }
    }

    Write-Host ""
    Write-Host (Tr 'undoDone') -ForegroundColor Green
    Write-Host (Tr 'undoNot') -ForegroundColor Yellow
    Write-Host (Tr 'undoFiles' $Dir) -ForegroundColor Yellow
    $script:RunDone = $true
}

function Ask-Finish {
    Write-Host ""
    Write-Host (Tr 'finishQ') -ForegroundColor Yellow
    Write-Host (Tr 'finish1')
    Write-Host (Tr 'finish2')
    do { $c = Read-Host (Tr 'choice' '1-2') } until ($c -in '1', '2')
    return ($c -eq '1')
}

function Get-SystemSummary {
    try {
        $cpu = (Get-CimInstance Win32_Processor -ErrorAction Stop | Select-Object -First 1).Name
        $ram = [math]::Round((Get-CimInstance Win32_ComputerSystem -ErrorAction Stop).TotalPhysicalMemory / 1GB)
        $gpu = (Get-CimInstance Win32_VideoController -ErrorAction SilentlyContinue | Select-Object -First 1).Name
        if ($gpu -and $gpu.Length -gt 42) { $gpu = $gpu.Substring(0,39) + '...' }
        return ("{0} | RAM {1} ГБ | {2}" -f $cpu, $ram, $gpu)
    } catch { return "Windows $($script:WinLabel)" }
}

# ---------------------------------------------------------------------
#  ПЕРШИЙ СТАРТ: початкове налаштування чистої Windows
#  Файли лежать у папці Setup поруч зі скриптом (працює без інтернету)
# ---------------------------------------------------------------------
$SetupDir = Join-Path $Root 'Setup'

$SetupSteps = @(
    @{ K='REG';     Dir='1_Reg';     Ext='*.reg';                  T='1. Свої .reg-твіки';            D='Імпортує всі .reg з папки (наприклад, заборону драйверів через Windows Update). Відкату для них скрипт не робить.' },
    @{ K='LAN';     Dir='2_LAN';     Ext='*.inf','*.exe','*.msi';  T='2. Драйвер мережі';             D='Папка з .inf встановлюється через pnputil, інсталятор .exe або .msi запускається як є. Працює без інтернету.' },
    @{ K='CHIPSET'; Dir='3_Chipset'; Ext='*.exe','*.msi';          T='3. Драйвери чипсета';           D='Визначає процесор (AMD чи Intel). Запускає інсталятор з папки, інакше відкриває сайт виробника.' },
    @{ K='GPU';     Dir='4_GPU';     Ext='*.exe';                  T='4. Драйвер відеокарти';         D='Визначає відеокарту (NVIDIA, AMD, Intel). Запускає відповідний файл з папки, інакше відкриває сайт.' },
    @{ K='DIRECTX'; Dir='5_DirectX'; Ext='*.exe';                  T='5. DirectX (June 2010)';        D='Додає старі бібліотеки DirectX для ігор. Запускає redist з папки, інакше відкриває сайт Microsoft.' },
    @{ K='VCREDIST';Dir='6_VCRedist';Ext='*.exe';                  T='6. Visual C++ 2005–2022 x86/x64'; D='Офлайн: інсталятори в підпапках 2005, 2008, 2010, 2012, 2013, 2015+. Без файлів відкриває сайт Microsoft.' }
)

# Hardware detection: works on a clean Windows without vendor drivers (PCI vendor IDs)
function Get-Hardware {
    $hw = @{ Cpu = ''; Gpu = @(); Board = '' }
    try {
        $m = (Get-CimInstance Win32_Processor -ErrorAction Stop | Select-Object -First 1).Manufacturer
        if ($m -match 'AMD') { $hw.Cpu = 'AMD' } elseif ($m -match 'Intel') { $hw.Cpu = 'Intel' }
    } catch { }
    try {
        $ids = @(Get-CimInstance Win32_VideoController -ErrorAction Stop | ForEach-Object { $_.PNPDeviceID })
        if ($ids -match 'VEN_10DE') { $hw.Gpu += 'NVIDIA' }
        if ($ids -match 'VEN_1002') { $hw.Gpu += 'AMD' }
        if ($ids -match 'VEN_8086') { $hw.Gpu += 'Intel' }
    } catch { }
    try {
        $b = Get-CimInstance Win32_BaseBoard -ErrorAction Stop
        $hw.Board = "$($b.Manufacturer) $($b.Product)".Trim()
    } catch { }
    return $hw
}

$Sites = @{
    ChipsetAMD   = 'https://www.amd.com/en/support/download/drivers.html'
    ChipsetIntel = 'https://www.intel.com/content/www/us/en/support/detect.html'
    NVIDIA       = 'https://www.techpowerup.com/download/techpowerup-nvcleanstall/', 'https://www.nvidia.com/en-us/drivers/'
    AMD          = 'https://www.amd.com/en/support/download/drivers.html'
    Intel        = 'https://www.intel.com/content/www/us/en/download-center/home.html'
    DirectX      = 'https://www.microsoft.com/en-us/download/details.aspx?id=8109'
    VCRedist     = 'https://learn.microsoft.com/en-us/cpp/windows/latest-supported-vc-redist'
}

function Open-Site([string[]]$Urls) {
    foreach ($u in $Urls) { Log "    Відкриваю: $u" 'Yellow'; Start-Process $u }
}

function Select-Vendor([string]$What, [string[]]$Options) {
    Write-Host "    Не вдалося визначити $What."
    for ($i = 0; $i -lt $Options.Count; $i++) { Write-Host "      [$($i + 1)] $($Options[$i])" }
    $c = Read-Host '    Ваш вибір (Enter - пропустити)'
    if ($c -match '^\d$' -and [int]$c -ge 1 -and [int]$c -le $Options.Count) { return $Options[[int]$c - 1] }
}

function Get-SetupFiles($Step) {
    $dir = Join-Path $SetupDir $Step.Dir
    if (-not (Test-Path -LiteralPath $dir)) { return }
    foreach ($ext in $Step.Ext) { Get-ChildItem -LiteralPath $dir -Filter $ext -File -Recurse -ErrorAction SilentlyContinue }
}

function Start-Installer([string]$Path, [string[]]$Params = @()) {
    Log "  > $(Split-Path $Path -Leaf)"
    $a = @{ Wait = $true; PassThru = $true; WorkingDirectory = (Split-Path $Path -Parent) }
    if ($Path -like '*.msi') { $a.FilePath = 'msiexec.exe'; $a.ArgumentList = @('/i', "`"$Path`"") + $Params }
    else { $a.FilePath = $Path; if ($Params.Count) { $a.ArgumentList = $Params } }
    $p = Start-Process @a
    switch ($p.ExitCode) {
        0       { Log '    Готово.' 'Green' }
        3010    { Log '    Готово, потрібне перезавантаження.' 'Yellow' }
        1638    { Log '    Уже встановлена новіша версія.' 'DarkGray' }
        default { Log "    Код завершення: $($p.ExitCode). Перевірте результат." 'DarkYellow' }
    }
}

function Invoke-SetupStep($Step) {
    Log "> $($Step.T)" 'Cyan'
    $files = @(Get-SetupFiles $Step | Sort-Object FullName)
    $hw = Get-Hardware
    switch ($Step.K) {
        'REG' {
            if (-not $files) { Log "    Немає .reg у Setup\$($Step.Dir)." 'DarkYellow'; return }
            $files | ForEach-Object { Log "    $($_.Name)" }
            if (-not (Ask-YN 'Імпортувати ці файли в реєстр (без відкату)')) { return }
            $failed = 0
            foreach ($f in $files) {
                reg.exe import "$($f.FullName)"
                if ($LASTEXITCODE -ne 0) { $failed++; Log "    Помилка імпорту: $($f.Name)" 'Red' }
            }
            if ($failed -eq 0) {
                $msg = "Реєстр імпортовано. Тепер можна вмикати інтернет.`n`nЯкщо мережа не з'являється, виконайте крок 2 (драйвер мережі)."
                Log '    Тепер можна вмикати інтернет.' 'Green'
                [Windows.MessageBox]::Show($msg, 'WinGeHi', 'OK', 'Information') | Out-Null
            }
        }
        'LAN' {
            if (-not $files) {
                Log "    Немає драйвера в Setup\$($Step.Dir)." 'DarkYellow'
                if ($hw.Board) {
                    Log "    Ваша плата: $($hw.Board). Драйвер мережі є на сайті її виробника (без інтернету завантажте з іншого пристрою)." 'Yellow'
                    Open-Site ('https://www.google.com/search?q=' + [uri]::EscapeDataString("$($hw.Board) LAN driver support"))
                }
                return
            }
            if ($files | Where-Object Extension -eq '.inf') {
                pnputil.exe /add-driver (Join-Path (Join-Path $SetupDir $Step.Dir) '*.inf') /subdirs /install
                Log "    pnputil: код $LASTEXITCODE (0 або 3010 означає успіх)."
            } else { foreach ($f in $files) { Start-Installer $f.FullName } }
        }
        'CHIPSET' {
            $cpu = $hw.Cpu
            if (-not $cpu) { $cpu = Select-Vendor 'процесор' 'AMD', 'Intel' }
            if (-not $cpu) { return }
            Log "    Процесор: $cpu"
            # skip an installer that is clearly for the other vendor
            $other = if ($cpu -eq 'AMD') { 'intel' } else { 'amd' }
            $fit = @($files | Where-Object Name -notmatch $other)
            if ($fit) { foreach ($f in $fit) { Start-Installer $f.FullName } }
            else { Open-Site $Sites["Chipset$cpu"] }
        }
        'GPU' {
            $gpus = @($hw.Gpu)
            if (-not $gpus) { $gpus = @(Select-Vendor 'відеокарту' 'NVIDIA', 'AMD', 'Intel' | Where-Object { $_ }) }
            $mark = @{ NVIDIA = 'nvcleanstall|nvidia|desktop-win|notebook-win'; AMD = 'amd|adrenalin|radeon'; Intel = 'intel|gfx_win' }
            foreach ($g in $gpus) {
                # integrated graphics next to a discrete card: its driver is optional
                if ($g -eq 'Intel' -and $gpus.Count -gt 1 -and -not (Ask-YN '    Встановити також драйвер вбудованої графіки Intel')) { continue }
                Log "    Відеокарта: $g"
                $fit = @($files | Where-Object Name -match $mark[$g])
                if ($fit.Count -gt 1) { $fit = @($fit | Select-Object -First 1); Log "    Запускаю лише один файл: $($fit[0].Name)" }
                if ($fit) { Start-Installer $fit[0].FullName } else { Open-Site $Sites[$g] }
            }
        }
        'DIRECTX' {
            $setup  = $files | Where-Object Name -eq 'DXSETUP.exe' | Select-Object -First 1
            $redist = $files | Where-Object Name -like 'directx*redist*.exe' | Select-Object -First 1
            if ($setup) { Start-Installer $setup.FullName @('/silent') }
            elseif ($redist) {
                $tmp = Join-Path $env:TEMP 'WinGeHi_DirectX'
                New-Item -ItemType Directory -Path $tmp -Force | Out-Null
                Start-Installer $redist.FullName @('/Q', "/T:`"$tmp`"")
                Start-Installer (Join-Path $tmp 'DXSETUP.exe') @('/silent')
                Remove-Item -LiteralPath $tmp -Recurse -Force -ErrorAction SilentlyContinue
            } else { Open-Site $Sites.DirectX }
        }
        'VCREDIST' {
            if (-not $files) { Open-Site $Sites.VCRedist; return }
            foreach ($f in $files) {
                # each generation has its own silent switches; the year comes from the path
                $rel = $f.FullName.Substring($SetupDir.Length)
                $p = if ($rel -match '2005') { @('/Q') }
                     elseif ($rel -match '2008') { @('/q') }
                     elseif ($rel -match '2010') { @('/q', '/norestart') }
                     else { @('/install', '/quiet', '/norestart') }
                Start-Installer $f.FullName $p
            }
        }
    }
}

function Invoke-Setup([string[]]$Keys) {
    $script:LogPath = Join-Path $Root "WinGeHi_setup_$(Get-Date -Format 'yyyyMMdd_HHmmss').txt"
    foreach ($s in $SetupSteps) {
        if ($s.K -notin $Keys) { continue }
        try { Invoke-SetupStep $s } catch { Log "    Помилка: $($_.Exception.Message)" 'Red' }
    }
    Read-Host 'Готово. Натисніть Enter, щоб повернутися у вікно' | Out-Null

    # once every step has been run, suggest moving on to the tweaks
    $script:DoneSteps = @(@($script:DoneSteps) + $Keys | Where-Object { $_ } | Select-Object -Unique)
    if ($script:DoneSteps.Count -ge $SetupSteps.Count) {
        $msg = "Усі кроки першого старту запущено. Перевірте в консолі, чи не було помилок.`n`nРадимо перезавантажити ПК, а потім налаштувати Windows твіками WinGeHi.`n`nПерейти до твіків зараз?"
        if ([Windows.MessageBox]::Show($msg, 'WinGeHi', 'YesNo', 'Information') -eq 'Yes') { $script:OnSetup = $false }
        $script:DoneSteps = @()
    }
}

# ---------------------------------------------------------------------
#  Рівень сповіщень UAC (ті самі чотири положення, що й у повзунку Windows)
# ---------------------------------------------------------------------
$UacKey = 'HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Policies\System'
$UacLevels = @(
    @{ Admin = 2; Desk = 1; T = 'Завжди сповіщати'; D = 'Найсуворіший: запит і від програм, і коли ви самі змінюєте налаштування.' },
    @{ Admin = 5; Desk = 1; T = 'Лише коли програми вносять зміни (за замовчуванням)'; D = 'Рекомендовано для більшості.' },
    @{ Admin = 5; Desk = 0; T = 'Те саме, але без затемнення екрана'; D = 'Трохи слабший захист: вікно запиту не ізольоване від інших програм.' },
    @{ Admin = 0; Desk = 0; T = 'Ніколи не сповіщати'; D = 'Небезпечно: програми отримують права адміністратора без запиту.' }
)

function Get-UacLevel {
    $a = Get-RegValue $UacKey 'ConsentPromptBehaviorAdmin'
    $d = Get-RegValue $UacKey 'PromptOnSecureDesktop'
    for ($n = 0; $n -lt $UacLevels.Count; $n++) {
        if ($UacLevels[$n].Admin -eq $a -and $UacLevels[$n].Desk -eq $d) { return $n }
    }
    return -1
}

function Set-UacLevel([int]$Index) {
    $dir = Join-Path $Root "Backup_$(Get-Date -Format 'yyyyMMdd_HHmmss')_uac"
    New-Item -ItemType Directory -Path $dir -Force | Out-Null
    $script:UndoPath = Join-Path $dir 'undo.csv'
    $script:CurrentItem = 'UAC'
    try {
        Set-Reg $UacKey 'ConsentPromptBehaviorAdmin' $UacLevels[$Index].Admin
        Set-Reg $UacKey 'PromptOnSecureDesktop' $UacLevels[$Index].Desk
    } finally { $script:CurrentItem = '' }
}

# ---------------------------------------------------------------------
#  Графічне вікно (WPF). Повертає 'apply', 'restore' або 'exit'
# ---------------------------------------------------------------------
function Show-Gui {
    Add-Type -AssemblyName PresentationFramework
    Write-Host (Tr 'scanning') -ForegroundColor DarkGray
    $script:RecallOn = ((Get-RecallState) -in 'Enabled', 'EnablePending')

    [xml]$xaml = @'
<Window xmlns="http://schemas.microsoft.com/winfx/2006/xaml/presentation"
        xmlns:x="http://schemas.microsoft.com/winfx/2006/xaml"
        Title="WinGeHi 0.6 (UA)" Width="1320" Height="860" MinWidth="980" MinHeight="620"
        WindowStartupLocation="CenterScreen" Background="#0E1014" Foreground="#ECEEF2"
        FontFamily="Segoe UI" FontSize="15" UseLayoutRounding="True" TextOptions.TextFormattingMode="Display">
  <Window.Resources>
    <Style TargetType="Button">
      <Setter Property="Padding" Value="18,10"/><Setter Property="Background" Value="#232832"/>
      <Setter Property="Foreground" Value="#ECEEF2"/><Setter Property="FontWeight" Value="SemiBold"/>
      <Setter Property="Cursor" Value="Hand"/><Setter Property="Margin" Value="8,0,0,0"/>
      <Setter Property="Template"><Setter.Value>
        <ControlTemplate TargetType="Button">
          <Border x:Name="b" Background="{TemplateBinding Background}" CornerRadius="10" Padding="{TemplateBinding Padding}">
            <ContentPresenter HorizontalAlignment="Center" VerticalAlignment="Center"/>
          </Border>
          <ControlTemplate.Triggers>
            <Trigger Property="IsMouseOver" Value="True"><Setter TargetName="b" Property="Opacity" Value="0.82"/></Trigger>
            <Trigger Property="IsKeyboardFocused" Value="True"><Setter TargetName="b" Property="Opacity" Value="0.7"/></Trigger>
            <Trigger Property="IsEnabled" Value="False"><Setter TargetName="b" Property="Opacity" Value="0.4"/></Trigger>
          </ControlTemplate.Triggers>
        </ControlTemplate>
      </Setter.Value></Setter>
    </Style>
    <Style x:Key="Nav" TargetType="RadioButton">
      <Setter Property="Cursor" Value="Hand"/><Setter Property="Margin" Value="0,0,0,4"/>
      <Setter Property="Template"><Setter.Value>
        <ControlTemplate TargetType="RadioButton">
          <Border x:Name="b" Background="Transparent" CornerRadius="10" Padding="12,11">
            <ContentPresenter/>
          </Border>
          <ControlTemplate.Triggers>
            <Trigger Property="IsMouseOver" Value="True"><Setter TargetName="b" Property="Background" Value="#1B1F27"/></Trigger>
            <Trigger Property="IsKeyboardFocused" Value="True"><Setter TargetName="b" Property="Background" Value="#1B1F27"/></Trigger>
            <Trigger Property="IsChecked" Value="True"><Setter TargetName="b" Property="Background" Value="#1E3A29"/></Trigger>
          </ControlTemplate.Triggers>
        </ControlTemplate>
      </Setter.Value></Setter>
    </Style>
    <Style TargetType="CheckBox">
      <Setter Property="Cursor" Value="Hand"/><Setter Property="Margin" Value="0,0,12,12"/>
      <Setter Property="Template"><Setter.Value>
        <ControlTemplate TargetType="CheckBox">
          <Border x:Name="card" Background="#171A21" BorderBrush="#252A34" BorderThickness="1" CornerRadius="14" Padding="18,16">
            <Grid>
              <Grid.ColumnDefinitions><ColumnDefinition Width="*"/><ColumnDefinition Width="Auto"/></Grid.ColumnDefinitions>
              <ContentPresenter Margin="0,0,16,0"/>
              <Border x:Name="track" Grid.Column="1" Width="46" Height="26" CornerRadius="13" Background="#3A414E" VerticalAlignment="Top">
                <Ellipse x:Name="dot" Width="20" Height="20" Fill="White" HorizontalAlignment="Left" Margin="3,0"/>
              </Border>
            </Grid>
          </Border>
          <ControlTemplate.Triggers>
            <Trigger Property="IsMouseOver" Value="True"><Setter TargetName="card" Property="Background" Value="#1D212A"/></Trigger>
            <Trigger Property="IsChecked" Value="True">
              <Setter TargetName="track" Property="Background" Value="#2FA85A"/>
              <Setter TargetName="dot" Property="HorizontalAlignment" Value="Right"/>
              <Setter TargetName="card" Property="BorderBrush" Value="#2F7A4A"/>
            </Trigger>
            <Trigger Property="IsKeyboardFocused" Value="True"><Setter TargetName="card" Property="BorderBrush" Value="#8AB4F8"/></Trigger>
            <Trigger Property="IsEnabled" Value="False"><Setter TargetName="card" Property="Opacity" Value="0.5"/></Trigger>
          </ControlTemplate.Triggers>
        </ControlTemplate>
      </Setter.Value></Setter>
    </Style>
    <Style TargetType="ScrollBar">
      <Setter Property="Width" Value="8"/><Setter Property="MinWidth" Value="8"/>
      <Setter Property="Template"><Setter.Value>
        <ControlTemplate TargetType="ScrollBar">
          <Track x:Name="PART_Track" IsDirectionReversed="True">
            <Track.Thumb>
              <Thumb><Thumb.Template><ControlTemplate TargetType="Thumb">
                <Border Background="#3A414E" CornerRadius="4"/>
              </ControlTemplate></Thumb.Template></Thumb>
            </Track.Thumb>
          </Track>
        </ControlTemplate>
      </Setter.Value></Setter>
    </Style>
  </Window.Resources>

  <Grid>
    <Grid.ColumnDefinitions><ColumnDefinition Width="270"/><ColumnDefinition Width="*"/></Grid.ColumnDefinitions>
    <Grid.RowDefinitions><RowDefinition Height="*"/><RowDefinition Height="Auto"/></Grid.RowDefinitions>

    <Border Grid.RowSpan="2" Background="#12151B" Padding="14,20">
      <DockPanel>
        <StackPanel DockPanel.Dock="Top" Margin="12,0,0,20">
          <TextBlock Text="WinGeHi" FontSize="28" FontWeight="Bold"/>
          <TextBlock x:Name="WinInfo" Foreground="#8B93A3" FontSize="13"/>
        </StackPanel>
        <ScrollViewer VerticalScrollBarVisibility="Auto"><StackPanel x:Name="Nav"/></ScrollViewer>
      </DockPanel>
    </Border>

    <DockPanel Grid.Column="1" Margin="24,20,12,0">
      <Grid x:Name="Toolbar" DockPanel.Dock="Top" Margin="0,0,12,16">
        <Grid.ColumnDefinitions><ColumnDefinition Width="*"/><ColumnDefinition Width="Auto"/></Grid.ColumnDefinitions>
        <Border Background="#171A21" BorderBrush="#252A34" BorderThickness="1" CornerRadius="10">
          <Grid>
            <TextBlock x:Name="Hint" Text="Пошук твіка: Edge, BitLocker, OneDrive…" Foreground="#6C7484" Margin="16,0" VerticalAlignment="Center" IsHitTestVisible="False"/>
            <TextBox x:Name="Search" Background="Transparent" BorderThickness="0" Foreground="#ECEEF2" CaretBrush="#ECEEF2" Padding="13,10" VerticalContentAlignment="Center"/>
          </Grid>
        </Border>
        <StackPanel Grid.Column="1" Orientation="Horizontal">
          <Button x:Name="BtnHide"/>
          <Button x:Name="BtnCat" Content="Вибрати категорію"/>
          <Button x:Name="BtnAuto" Content="Рекомендовані"/>
          <Button x:Name="BtnSaveProfile" Content="Зберегти профіль"/>
          <Button x:Name="BtnLoadProfile" Content="Завантажити профіль"/>
          <Button x:Name="BtnNone" Content="Зняти все"/>
        </StackPanel>
      </Grid>
      <TextBlock DockPanel.Dock="Top" x:Name="PageTitle" FontSize="22" FontWeight="SemiBold" Margin="2,0,0,14"/>
      <ScrollViewer x:Name="Scroll" VerticalScrollBarVisibility="Auto">
        <StackPanel>
          <StackPanel x:Name="UacPanel" Visibility="Collapsed" Margin="0,0,12,12"/>
          <StackPanel x:Name="SetupPanel" Visibility="Collapsed" Margin="0,0,12,12"/>
          <UniformGrid x:Name="Cards" Columns="2" VerticalAlignment="Top"/>
          <TextBlock x:Name="Empty" Text="Нічого не знайдено" Foreground="#8B93A3" Visibility="Collapsed"/>
        </StackPanel>
      </ScrollViewer>
    </DockPanel>

    <Border Grid.Row="1" Grid.Column="1" BorderBrush="#252A34" BorderThickness="0,1,0,0" Padding="24,14">
      <DockPanel LastChildFill="False">
        <Button x:Name="BtnUndo" DockPanel.Dock="Left" Content="Відкат змін" Margin="0"/>
        <Button x:Name="BtnApply" DockPanel.Dock="Right" Background="#238B4A" Padding="40,12" FontSize="17"/>
        <TextBlock x:Name="Warn" DockPanel.Dock="Right" Foreground="#E5B567" VerticalAlignment="Center" Margin="0,0,16,0"/>
      </DockPanel>
    </Border>
  </Grid>
</Window>
'@
    $win = [Windows.Markup.XamlReader]::Load((New-Object System.Xml.XmlNodeReader $xaml))
    $brush = New-Object Windows.Media.BrushConverter
    $ui = @{}
    foreach ($n in 'WinInfo', 'Nav', 'Hint', 'Search', 'BtnAuto', 'BtnHide', 'BtnCat', 'Toolbar', 'UacPanel', 'SetupPanel', 'BtnSaveProfile', 'BtnLoadProfile', 'BtnNone', 'PageTitle', 'Scroll', 'Cards', 'Empty', 'BtnUndo', 'BtnApply', 'Warn') {
        $ui[$n] = $win.FindName($n)
    }
    $ui.WinInfo.Text = (Get-SystemSummary)

    $categories = @(
        @{ T = 'Перший старт';          I = 0xE7C1; K = @(); Setup = $true; G = 'ПОЧАТОК' },
        @{ T = 'Усі твіки';             I = 0xE71D; K = @(); G = 'ОПТИМІЗАЦІЯ' },
        @{ T = 'Ігри';                  I = 0xE7FC; K = 'GAMES', 'ESPORTS', 'GAMEBAR' },
        @{ T = 'Продуктивність';        I = 0xEC4A; K = 'FASTBOOT', 'HIBER', 'POWERPLAN', 'BG', 'EDGE', 'SERV', 'INDEX', 'FS', 'STARTUP' },
        @{ T = 'Інтерфейс';             I = 0xE771; K = 'VISUAL', 'STARTCLEAN', 'UI', 'CTX', 'QOL', 'EXTRA', 'FAST' },
        @{ T = 'Провідник';             I = 0xE8B7; K = 'EXPL', 'FOLDERS', 'RECENT' },
        @{ T = 'Приватність і ШІ';      I = 0xE890; K = 'PRIVACY', 'AI', 'STORESEARCH', 'PHONE' },
        @{ T = 'Оновлення та система';  I = 0xE895; K = 'NOUPDATE', 'DRV', 'DELIVERY', 'MAINT', 'DEVICE'; G = 'СИСТЕМА' },
        @{ T = 'Безпека та мережа';     I = 0xE72E; K = 'HARD', 'COREISO', 'DNSFLUSH', 'NETTEST' },
        @{ T = 'Диски та програми';     I = 0xEDA2; K = 'CLEAN', 'CLEANPLUS', 'TRIM', 'RSTORAGE', 'APPS', 'ONEDRIVE' },
        @{ T = 'Відновлення та звіти';  I = 0xE90F; K = 'RP', 'SYSREPAIR', 'PCREPORT' }
    )
    $categories[1].K = @($categories | ForEach-Object { $_.K })

    function New-Text([string]$Text, [string]$Color, [double]$Size = 15) {
        $t = New-Object Windows.Controls.TextBlock
        $t.Text = $Text; $t.FontSize = $Size; $t.TextWrapping = 'Wrap'
        $t.Foreground = $brush.ConvertFromString($Color)
        return $t
    }

    # cards
    $boxes = @{}
    $applied = @{}; $pills = @{}
    $revertable = @(Get-RevertableKeys)
    foreach ($key in $categories[1].K) {
        $item = $Items | Where-Object { $_.K -eq $key }
        $done = ($key -notin 'RP', 'CLEAN') -and (Test-Applied $key)
        $panel = New-Object Windows.Controls.StackPanel

        $title = New-Text $item.Q '#FFFFFF' 16
        $title.FontWeight = 'SemiBold'
        [void]$panel.Children.Add($title)

        $desc = New-Text ($item.Desc -replace '^Що робить:\s*', '') '#A7AFBD' 14
        $desc.Margin = '0,6,0,10'
        [void]$panel.Children.Add($desc)

        $label, $fg, $bg = switch ($item.RecType) {
            'yes'   { 'Радимо',       '#6EE7A0', '#173324' }
            'maybe' { 'За бажанням',  '#F0C674', '#35290F' }
            default { 'Обережно',     '#FF8B94', '#3A1A1F' }
        }
        if ($done) {
            $label = if ($key -in $revertable) { '✓ Застосовано' } else { '✓ Застосовано · без окремого відкату' }
            $fg, $bg = '#8AB4F8', '#1B2A44'
        }
        $pill = New-Object Windows.Controls.Border
        $pill.Background = $brush.ConvertFromString($bg)
        $pill.CornerRadius = '6'; $pill.Padding = '8,2'; $pill.HorizontalAlignment = 'Left'
        $pill.Child = New-Text $label $fg 12.5
        [void]$panel.Children.Add($pill)

        $cb = New-Object Windows.Controls.CheckBox
        $cb.Content = $panel
        $cb.ToolTip = $item.Rec
        [Windows.Automation.AutomationProperties]::SetName($cb, $item.Q)
        $cb.Tag = "$($item.Q) $($item.Desc) $key"
        $cb.IsChecked = $done -or ($item.D -eq 1)
        $cb.Uid = $key
        if ($done) { $applied[$key] = $true; $pills[$key] = $pill }
        $boxes[$key] = $cb
        [void]$ui.Cards.Children.Add($cb)
    }

    # sidebar
    $navs = @()
    foreach ($cat in $categories) {
        $row = New-Object Windows.Controls.DockPanel
        $icon = New-Text ([string][char]$cat.I) '#6EE7A0' 16
        $icon.FontFamily = New-Object Windows.Media.FontFamily('Segoe MDL2 Assets')
        $icon.Width = 30; $icon.VerticalAlignment = 'Center'
        $count = New-Text '' '#8B93A3' 13
        $count.VerticalAlignment = 'Center'
        [Windows.Controls.DockPanel]::SetDock($count, 'Right')
        $name = New-Text $cat.T '#ECEEF2' 15
        [void]$row.Children.Add($count)
        [void]$row.Children.Add($icon)
        [void]$row.Children.Add($name)
        $rb = New-Object Windows.Controls.RadioButton
        $rb.Style = $win.FindResource('Nav')
        $rb.Content = $row; $rb.Tag = $cat
        [Windows.Automation.AutomationProperties]::SetName($rb, $cat.T)
        $navs += @{ Button = $rb; Count = $count; Cat = $cat }
        if ($cat.G) {
            $h = New-Text $cat.G '#6C7484' 11.5
            $h.Margin = '12,12,0,6'; $h.FontWeight = 'Bold'
            [void]$ui.Nav.Children.Add($h)
        }
        [void]$ui.Nav.Children.Add($rb)
    }

    # UAC level picker, shown on the security page
    $uacBox = New-Object Windows.Controls.StackPanel
    $head = New-Text 'Сповіщення про зміни на комп''ютері (UAC)' '#FFFFFF' 16; $head.FontWeight = 'SemiBold'; $head.Margin = '0,0,0,10'
    [void]$uacBox.Children.Add($head)
    $now = Get-UacLevel
    $radios = @()
    for ($n = 0; $n -lt $UacLevels.Count; $n++) {
        $txt = New-Object Windows.Controls.StackPanel
        [void]$txt.Children.Add((New-Text $UacLevels[$n].T '#ECEEF2' 15))
        [void]$txt.Children.Add((New-Text $UacLevels[$n].D $(if ($n -eq 3) { '#FF8B94' } else { '#8B93A3' }) 13))
        $r = New-Object Windows.Controls.RadioButton
        $r.GroupName = 'Uac'; $r.Content = $txt; $r.Tag = $n; $r.Margin = '0,0,0,8'
        $r.Foreground = $brush.ConvertFromString('#ECEEF2')
        $r.IsChecked = ($n -eq $now)
        $radios += $r
        [void]$uacBox.Children.Add($r)
    }
    $uacBtn = New-Object Windows.Controls.Button
    $uacBtn.Content = 'Змінити рівень UAC'; $uacBtn.HorizontalAlignment = 'Left'; $uacBtn.Margin = '0,4,0,0'
    $uacBtn.Add_Click({
        $pick = $radios | Where-Object { $_.IsChecked } | Select-Object -First 1
        if (-not $pick) { return }
        $lvl = [int]$pick.Tag
        if ($lvl -eq 3 -and [Windows.MessageBox]::Show('Без UAC шкідлива програма зможе змінювати систему непомітно. Справді вимкнути сповіщення?', 'WinGeHi', 'YesNo', 'Warning') -ne 'Yes') { return }
        try {
            Set-UacLevel $lvl
            [Windows.MessageBox]::Show("Встановлено: $($UacLevels[$lvl].T).", 'WinGeHi', 'OK', 'Information') | Out-Null
        } catch { [Windows.MessageBox]::Show($_.Exception.Message, 'WinGeHi', 'OK', 'Error') | Out-Null }
    })
    [void]$uacBox.Children.Add($uacBtn)
    $uacCard = New-Object Windows.Controls.Border
    $uacCard.Background = $brush.ConvertFromString('#171A21'); $uacCard.BorderBrush = $brush.ConvertFromString('#252A34')
    $uacCard.BorderThickness = '1'; $uacCard.CornerRadius = '14'; $uacCard.Padding = '18,16'
    $uacCard.Child = $uacBox
    [void]$ui.UacPanel.Children.Add($uacCard)

    # first start page
    $runSetup = {
        param($keys, $what)
        if ([Windows.MessageBox]::Show("Запустити: $what?`nХід роботи буде видно в консолі.", 'WinGeHi', 'YesNo', 'Question') -eq 'Yes') {
            $script:SetupKeys = @($keys); $script:GuiAction = 'setup'; $win.Close()
        }
    }
    $intro = New-Text "Для щойно встановленої Windows. Виконуйте згори донизу, після драйверів перезавантажте ПК.`nПапка з файлами: $SetupDir" '#A7AFBD' 14
    $intro.Margin = '0,0,0,14'
    [void]$ui.SetupPanel.Children.Add($intro)
    $pc = Get-Hardware
    $found = New-Text "Ваш ПК: процесор $(if ($pc.Cpu) { $pc.Cpu } else { '?' }), відеокарта $(if ($pc.Gpu) { $pc.Gpu -join ' + ' } else { '?' }), плата $($pc.Board)" '#6EE7A0' 14
    $found.Margin = '0,0,0,14'
    [void]$ui.SetupPanel.Children.Add($found)
    foreach ($step in $SetupSteps) {
        $n = @(Get-SetupFiles $step).Count
        $row = New-Object Windows.Controls.DockPanel
        $btn = New-Object Windows.Controls.Button
        $btn.Content = 'Запустити'; $btn.Tag = $step; $btn.VerticalAlignment = 'Center'
        [Windows.Controls.DockPanel]::SetDock($btn, 'Right')
        $btn.Add_Click({ & $runSetup $this.Tag.K $this.Tag.T })
        $txt = New-Object Windows.Controls.StackPanel
        $t = New-Text $step.T '#FFFFFF' 16; $t.FontWeight = 'SemiBold'
        $d = New-Text $step.D '#A7AFBD' 14; $d.Margin = '0,4,0,4'
        $state = if ($n) { New-Text "Файлів у папці: $n" '#6EE7A0' 13 } else { New-Text "Папка $($step.Dir) порожня" '#F0C674' 13 }
        foreach ($el in $t, $d, $state) { [void]$txt.Children.Add($el) }
        [void]$row.Children.Add($btn); [void]$row.Children.Add($txt)
        $card = New-Object Windows.Controls.Border
        $card.Background = $brush.ConvertFromString('#171A21'); $card.BorderBrush = $brush.ConvertFromString('#252A34')
        $card.BorderThickness = '1'; $card.CornerRadius = '14'; $card.Padding = '18,14'; $card.Margin = '0,0,0,10'
        $card.Child = $row
        [void]$ui.SetupPanel.Children.Add($card)
    }
    $all = New-Object Windows.Controls.Button
    $all.Content = 'Виконати все по черзі'; $all.Background = $brush.ConvertFromString('#238B4A'); $all.HorizontalAlignment = 'Left'; $all.Margin = '0,4,0,0'
    $all.Add_Click({ & $runSetup @($SetupSteps | ForEach-Object { $_.K }) 'усі кроки першого старту' })
    [void]$ui.SetupPanel.Children.Add($all)

    $script:GuiCat = $categories[1]
    $filter = {
        $q = $ui.Search.Text.Trim()
        $shown = 0
        foreach ($key in $boxes.Keys) {
            $c = $boxes[$key]
            $ok = if ($q) { $c.Tag.IndexOf($q, [StringComparison]::CurrentCultureIgnoreCase) -ge 0 } else { $script:GuiCat.K -contains $key }
            if ($script:HideDone -and $applied[$key] -and $c.IsChecked) { $ok = $false }
            $c.Visibility = if ($ok) { 'Visible' } else { 'Collapsed' }
            if ($ok) { $shown++ }
        }
        $ui.Hint.Visibility = if ($ui.Search.Text) { 'Collapsed' } else { 'Visible' }
        $ui.Empty.Visibility = if ($shown) { 'Collapsed' } else { 'Visible' }
        $ui.PageTitle.Text = if ($q) { "Результати пошуку: $shown" } else { $script:GuiCat.T }
        $ui.UacPanel.Visibility = if (-not $q -and $script:GuiCat.T -eq 'Безпека та мережа') { 'Visible' } else { 'Collapsed' }
        $onSetup = (-not $q) -and [bool]$script:GuiCat.Setup
        $ui.SetupPanel.Visibility = if ($onSetup) { 'Visible' } else { 'Collapsed' }
        if ($onSetup) { $ui.Empty.Visibility = 'Collapsed' }
        foreach ($name in 'BtnHide', 'BtnCat', 'BtnAuto', 'BtnNone', 'BtnSaveProfile', 'BtnLoadProfile', 'BtnApply', 'Warn') {
            $ui[$name].Visibility = if ($onSetup) { 'Collapsed' } else { 'Visible' }
        }
        $ui.Scroll.ScrollToTop()
    }
    $refresh = {
        foreach ($n in $navs) {
            $on = @($n.Cat.K | Where-Object { $boxes[$_].IsChecked -and -not $applied[$_] }).Count
            $n.Count.Text = if ($n.Cat.Setup) { '' } else { "$on/$($n.Cat.K.Count)" }
        }
        $total = @($boxes.Keys | Where-Object { $boxes[$_].IsChecked -and -not $applied[$_] }).Count
        $back = @($applied.Keys | Where-Object { -not $boxes[$_].IsChecked }).Count
        $ui.BtnApply.Content = if ($back) { "Застосувати ($total) · відкотити ($back)" } else { "Застосувати ($total)" }
        $ui.BtnHide.Content = if ($script:HideDone) { "Показати застосовані ($($applied.Count))" } else { "Сховати застосовані ($($applied.Count))" }
        foreach ($key in @($applied.Keys)) {
            if ($key -notin $revertable) { continue }
            $pills[$key].Child.Text = if ($boxes[$key].IsChecked) { '✓ Застосовано' } else { '↶ Буде відкочено' }
        }
        $risky = @(@('APPS', 'ONEDRIVE', 'CLEAN', 'CLEANPLUS') | Where-Object { $boxes.ContainsKey($_) -and $boxes[$_].IsChecked -and -not $applied[$_] }).Count
        $ui.Warn.Text = if ($risky) { "Потенційно незворотні дії вибрано: $risky" } else { '' }
    }

    foreach ($n in $navs) { $n.Button.Add_Checked({ $script:GuiCat = $this.Tag; $ui.Search.Text = ''; & $filter }) }
    foreach ($c in $boxes.Values) {
        $c.Add_Checked($refresh)
        $c.Add_Unchecked({
            if ($applied[$this.Uid] -and $this.Uid -notin $revertable) {
                $this.IsChecked = $true
                [Windows.MessageBox]::Show("Для цього пункту немає запису, щоб відкотити його окремо: дія незворотна, застосована не цим скриптом або старою версією.`n`nЯкщо його застосував WinGeHi раніше, спробуйте «Відкат змін».", 'WinGeHi', 'OK', 'Information') | Out-Null
            }
            & $refresh
        })
    }
    $ui.BtnHide.Add_Click({ $script:HideDone = -not $script:HideDone; & $refresh; & $filter })
    $ui.Search.Add_TextChanged($filter)
    $ui.BtnAuto.Add_Click({ foreach ($i in $Items) { if (-not $applied[$i.K]) { $boxes[$i.K].IsChecked = ($i.D -eq 1) } } })
    $ui.BtnCat.Add_Click({ foreach ($key in $script:GuiCat.K) { if (-not $applied[$key]) { $boxes[$key].IsChecked = $true } } })
    $win.Add_KeyDown({ if ($_.Key -eq 'F' -and [Windows.Input.Keyboard]::Modifiers -eq 'Control') { $ui.Search.Focus() | Out-Null } })
    $ui.BtnSaveProfile.Add_Click({
        try {
            $dlg = New-Object Microsoft.Win32.SaveFileDialog
            $dlg.Filter = 'Профіль WinGeHi (*.json)|*.json'
            $dlg.FileName = 'WinGeHi_Profile.json'
            if ($dlg.ShowDialog()) {
                $profile = [ordered]@{ App='WinGeHi'; Version='0.6'; Created=(Get-Date).ToString('o'); Selected=@($boxes.Keys | Where-Object { $boxes[$_].IsChecked }) }
                $profile | ConvertTo-Json -Depth 4 | Set-Content -LiteralPath $dlg.FileName -Encoding UTF8
                [Windows.MessageBox]::Show('Профіль збережено.','WinGeHi','OK','Information') | Out-Null
            }
        } catch { [Windows.MessageBox]::Show($_.Exception.Message,'Помилка збереження','OK','Error') | Out-Null }
    })
    $ui.BtnLoadProfile.Add_Click({
        try {
            $dlg = New-Object Microsoft.Win32.OpenFileDialog
            $dlg.Filter = 'Профіль WinGeHi (*.json)|*.json'
            if ($dlg.ShowDialog()) {
                $profile = Get-Content -LiteralPath $dlg.FileName -Raw -ErrorAction Stop | ConvertFrom-Json -ErrorAction Stop
                if ($profile.App -ne 'WinGeHi' -or $null -eq $profile.Selected) { throw 'Файл не є коректним профілем WinGeHi.' }
                foreach ($k in $boxes.Keys) { if (-not $applied[$k]) { $boxes[$k].IsChecked = $false } }
                foreach ($key in @($profile.Selected)) { if ($boxes.ContainsKey([string]$key)) { $boxes[[string]$key].IsChecked = $true } }
                & $refresh
                [Windows.MessageBox]::Show('Профіль завантажено. Перевірте вибрані пункти перед застосуванням.','WinGeHi','OK','Information') | Out-Null
            }
        } catch { [Windows.MessageBox]::Show($_.Exception.Message,'Помилка профілю','OK','Error') | Out-Null }
    })
    $ui.BtnNone.Add_Click({ foreach ($k in $boxes.Keys) { if (-not $applied[$k]) { $boxes[$k].IsChecked = $false } } })
    $script:GuiAction = 'exit'
    $ui.BtnUndo.Add_Click({ $script:GuiAction = 'restore'; $win.Close() })
    $ui.BtnApply.Add_Click({
        $sel = @($boxes.Keys | Where-Object { $boxes[$_].IsChecked -and -not $applied[$_] })
        $back = @($applied.Keys | Where-Object { -not $boxes[$_].IsChecked })
        $msg = "Застосувати вибрані пункти: $($sel.Count). Відкотити: $($back.Count)."
        if ($sel.Count -or -not $back.Count) { $msg += "`n`nТакож завжди застосовуються:`n$((Tr 'baseList').Trim())" }
        if ($ui.Warn.Text) { $msg += "`n`n$($ui.Warn.Text) (видалення програм/OneDrive або очищення файлів і кешу)." }
        if ([Windows.MessageBox]::Show($msg, 'WinGeHi', 'YesNo', 'Question') -eq 'Yes') {
            $script:GuiSel = $sel; $script:GuiRevert = $back; $script:GuiAction = 'apply'; $win.Close()
        }
    })
    $startPage = if ($script:OnSetup) { 0 } else { 1 }
    $navs[$startPage].Button.IsChecked = $true
    & $filter
    & $refresh

    # keep the window inside smaller screens
    $area = [Windows.SystemParameters]::WorkArea
    $win.MinWidth = [Math]::Min($win.MinWidth, $area.Width); $win.MinHeight = [Math]::Min($win.MinHeight, $area.Height)
    $win.Width = [Math]::Min($win.Width, $area.Width); $win.Height = [Math]::Min($win.Height, $area.Height)

    # dark title bar (cosmetic, ignored if unsupported)
    $win.Add_SourceInitialized({
        try {
            if (-not ('WinGeHi.Dwm' -as [type])) {
                Add-Type -Namespace WinGeHi -Name Dwm -MemberDefinition '[System.Runtime.InteropServices.DllImport("dwmapi.dll")] public static extern int DwmSetWindowAttribute(System.IntPtr h, int a, ref int v, int s);'
            }
            $on = 1
            $h = (New-Object Windows.Interop.WindowInteropHelper($win)).Handle
            [void][WinGeHi.Dwm]::DwmSetWindowAttribute($h, 20, [ref]$on, 4)
        } catch { }
    })
    [void]$win.ShowDialog()
    return $script:GuiAction
}

# ---------------------------------------------------------------------
#  Головний цикл
# ---------------------------------------------------------------------
while ($true) {
    $script:RunDone = $false
    $script:GuiSel = $null
    $action = Show-Gui
    if ($action -eq 'exit') { break }
    $script:OnSetup = ($action -eq 'setup')
    if ($action -eq 'setup') { Invoke-Setup $script:SetupKeys; continue }
    if ($action -eq 'apply') {
        if ($script:GuiRevert) { Invoke-Revert $script:GuiRevert }
        # only reverting: do not run the base tweaks again
        if ($script:GuiSel -or -not $script:GuiRevert) { Invoke-Optimize }
    } else { Invoke-Restore }
    if ($script:RunDone -and -not (Ask-Finish)) { break }
}
