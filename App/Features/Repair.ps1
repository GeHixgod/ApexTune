# «Щось не працює?»: який твік міг це спричинити, і ремонт Windows Update.

# Keys: твіки, що впливають на це. Tip: що ще перевірити. Open: сторінка «Параметрів» Windows
$ProblemList = @(
    @{ K = 'update';  T = 'Windows Update не працює';                      Keys = 'UPDATEOFF', 'NOUPDATE', 'DRV', 'DELIVERY', 'RSTORAGE'; Tip = 'Якщо оновлення зависають або показують помилку, запустіть ремонт Windows Update вгорі цієї сторінки.'; Open = 'ms-settings:windowsupdate' }
    @{ K = 'search';  T = 'Пошук повільний або нічого не знаходить';       Keys = 'INDEX', 'TB_SEARCH', 'BINGSEARCH'; Tip = 'Після ввімкнення індексації Windows може кілька годин заново складати список файлів.'; Open = 'ms-settings:cortana-windowssearch' }
    @{ K = 'notify';  T = 'Не приходять сповіщення';                       Keys = 'BG', 'EDGE', 'UI_ADS'; Tip = 'Перевірте, чи не ввімкнено режим «Не турбувати».'; Open = 'ms-settings:notifications' }
    @{ K = 'game';    T = 'Гра гальмує, мерехтить або не запускається';    Keys = 'GM_HAGS', 'GM_WINDOW', 'GM_MODE', 'ES_MPO', 'ES_RESP', 'ES_MEMCOMP', 'GAMEBAR', 'COREISO'; Tip = 'Повертайте по одному пункту й перевіряйте гру після кожного. Часто винен драйвер відеокарти: спробуйте оновити його або поставити попередній.'; Open = 'ms-settings:display-advancedgraphics' }
    @{ K = 'record';  T = 'Не записується екран або не відкривається Game Bar'; Keys = 'GAMEDVR', 'GAMEBAR'; Tip = 'Програма Xbox Game Bar має бути встановлена.'; Open = 'ms-settings:gaming-gamebar' }
    @{ K = 'sound';   T = 'Звук тріщить або переривається';                Keys = 'ES_RESP', 'POWERPLAN', 'SND_DUCK'; Tip = 'Перевстановіть звуковий драйвер із сайту виробника плати або ноутбука.'; Open = 'ms-settings:sound' }
    @{ K = 'input';   T = 'Миша або клавіатура поводяться інакше';         Keys = 'MOUSEACCEL', 'XT_HOVER', 'XT_STICKY', 'QL_NUMLOCK'; Tip = 'Швидкість вказівника можна змінити в параметрах миші.'; Open = 'ms-settings:mousetouchpad' }
    @{ K = 'voice';   T = 'Не працює голосове введення (Win+H)';           Keys = 'PR_SPEECH', 'PR_INK'; Tip = 'Програмам має бути дозволено користуватися мікрофоном.'; Open = 'ms-settings:privacy-speech' }
    @{ K = 'look';    T = 'Зник звичний вигляд: «Пуск», панель завдань, Провідник'; Keys = 'STARTCLEAN', 'VISUAL', 'VS_GLASS', 'VS_DARK', 'TB_LEFT', 'TB_SEARCH', 'TB_VIEW', 'TB_TRAY', 'CTX', 'RECENT', 'FOLDERS', 'EX_HIDDEN', 'EX_EXT', 'EX_THISPC', 'UI_WIDGETS', 'UI_FINISH', 'XT_DRAG', 'EX_GALLERY', 'DV_BSOD', 'UI_LOCK', 'TB_BATTERY', 'AP_PHOTO'; Tip = 'Деякі зміни вигляду видно лише після повторного входу у Windows.'; Open = 'ms-settings:personalization' }
    @{ K = 'ai';      T = 'Зникли Copilot або функції ШІ';                 Keys = 'UI_COPILOT', 'AI_CLICK', 'AI_NOTEPAD', 'AI_PAINT', 'AI_EDGE', 'AI_CORE', 'AI_PAGE', 'PR_RECALL'; Tip = 'Програма Copilot могла бути видалена разом з іншими вбудованими програмами. Її можна встановити знову з Microsoft Store.'; Open = '' }
    @{ K = 'apps';    T = 'Зникла вбудована програма або OneDrive';        Keys = 'APPS', 'ONEDRIVE', 'AP_ARCHIVE', 'UPDATEOFF'; Tip = 'Видалену програму відкат не поверне. Знайдіть її в Microsoft Store, а OneDrive завантажте із сайту Microsoft.'; Open = 'ms-windows-store://home' }
    @{ K = 'edge';    T = 'Зник Edge або не відкриваються посилання Windows'; Keys = 'EDGEOFF', 'BINGSEARCH'; Tip = 'Повернути Edge можна кнопкою на його картці в розділі «Система». Типовий браузер вибирається в «Параметрах» Windows.'; Open = 'ms-settings:defaultapps' }
    @{ K = 'guard';   T = '«Безпека Windows» показує попередження';        Keys = 'DF_CLOUD', 'DF_SAMPLES', 'COREISO', 'HD_FIREWALL'; Tip = 'Попередження про хмарний захист або зразки файлів з''являється, поки їх вимкнено.'; Open = 'windowsdefender://threatsettings' }
    @{ K = 'share';   T = 'Не відкриваються мережеві папки або принтер';   Keys = 'HD_SMB1', 'HD_FIREWALL'; Tip = 'Мережа має бути позначена як приватна, а в параметрах спільного доступу має бути ввімкнено виявлення мережі.'; Open = 'ms-settings:network-status' }
    @{ K = 'remote';  T = 'Не вдається підключитися до ПК віддалено';      Keys = 'HD_RDP', 'HD_ASSIST', 'HD_FIREWALL', 'SERV'; Tip = 'У Windows Home віддалений робочий стіл приймати підключення не може.'; Open = 'ms-settings:remotedesktop' }
    @{ K = 'phone';   T = 'Телефон не з''єднується з ПК';                  Keys = 'PHONE', 'BG', 'HD_FIREWALL'; Tip = 'Перевірте Bluetooth і програму «Зв''язок із телефоном» на обох пристроях.'; Open = 'ms-settings:mobile-devices' }
    @{ K = 'place';   T = 'Не визначається місце, часовий пояс або погода'; Keys = 'SERV_GEO', 'UI_WIDGETS'; Tip = 'Доступ до розташування має бути ввімкнено у Windows.'; Open = 'ms-settings:privacy-location' }
    @{ K = 'device';  T = 'Не встановлюється драйвер або програма пристрою'; Keys = 'DRV', 'DV_META', 'DV_VENDOR', 'DV_WPBT', 'UPDATEOFF'; Tip = 'Завантажте драйвер із сайту виробника пристрою. Перевірити драйвери можна в розділі «Після інсталяції».'; Open = 'ms-settings:connecteddevices' }
    @{ K = 'power';   T = 'Немає гібернації, ПК гріється або довше вмикається'; Keys = 'HIBER', 'FASTBOOT', 'POWERPLAN', 'ES_MPO'; Tip = 'Програми, що запускаються разом із Windows, можна вимкнути в «Програмах» на вкладці «Автозавантаження».'; Open = 'ms-settings:powersleep' }
    @{ K = 'wake';    T = 'ПК не прокидається за розкладом або сам виходить зі сну'; Keys = @('PW_WAKE'); Tip = 'Що розбудило ПК востаннє, покаже команда powercfg /lastwake у PowerShell від імені адміністратора. Дозвіл для миші та мережі є в «Диспетчері пристроїв».'; Open = 'ms-settings:powersleep' }
    @{ K = 'files';   T = 'З Кошика самі зникають файли';                   Keys = @('CL_SENSE'); Tip = '«Контроль сховища» можна налаштувати у «Параметрах» Windows: «Система» → «Пам''ять».'; Open = 'ms-settings:storagepolicies' }
    @{ K = 'closing'; T = 'Програми не встигають зберегти дані під час вимкнення'; Keys = @('FAST'); Tip = 'Закривайте програми самі перед вимкненням ПК.'; Open = '' }
    @{ K = 'sync';    T = 'Налаштування не переносяться між ПК';           Keys = 'PR_SYNC', 'PR_HISTORY'; Tip = 'Потрібен вхід у Windows з обліковим записом Microsoft.'; Open = 'ms-settings:sync' }
    @{ K = 'managed'; T = 'Програма пише, що нею керує організація, або не дає змінити телеметрію'; Keys = 'TM_FIREFOX', 'TM_BRAVE', 'BR_CLEAN', 'TM_VSCODE', 'TM_OFFICE', 'TM_NVIDIA', 'TM_AMD', 'UI_LOCK'; Tip = 'Такий напис з''являється, коли діє хоча б одне правило. Правила міг додати й не ApexTune, а інша програма чи робота.'; Open = '' }
    @{ K = 'service'; T = 'Не працює факс, батьківський контроль або інша рідкісна функція'; Keys = 'SERV', 'MAINT', 'PR_CEIP'; Tip = 'Після повернення служб перезавантажте ПК.'; Open = '' }
)

# ---------------------------------------------------------------------
#  Ремонт Windows Update: ті самі дії, що радить Microsoft, але без скидання мережі
#  https://learn.microsoft.com/windows/deployment/update/windows-update-resources
# ---------------------------------------------------------------------
$UpdateServices = [ordered]@{ wuauserv = 'Manual'; BITS = 'Manual'; UsoSvc = 'AutomaticDelayed'; CryptSvc = 'Automatic'; DoSvc = 'AutomaticDelayed'; TrustedInstaller = 'Manual' }
$UpdatePolicyKey = 'HKLM:\SOFTWARE\Policies\Microsoft\Windows\WindowsUpdate'
$UpdatePolicies = @(
    @{ Path = $UpdatePolicyKey;      Name = 'DisableWindowsUpdateAccess' }
    @{ Path = $UpdatePolicyKey;      Name = 'SetDisableUXWUAccess' }
    @{ Path = $UpdatePolicyKey;      Name = 'DoNotConnectToWindowsUpdateInternetLocations' }
    @{ Path = "$UpdatePolicyKey\AU"; Name = 'UseWUServer' }
)

# Чому оновлення можуть не працювати. Лише читає. Notes: рядки для вікна, State: ok, warn, bad
function Get-UpdateHealth {
    $off = @(foreach ($n in $UpdateServices.Keys) { $s = Get-Service -Name $n -ErrorAction SilentlyContinue; if ($s -and [string]$s.StartType -eq 'Disabled') { $n } })
    $blocks = @($UpdatePolicies | Where-Object { (Get-RegValue $_.Path $_.Name) -eq 1 })
    $domain = [bool](Get-ComputerSystemCached).PartOfDomain
    $restart = Test-RestartPending
    $free = try { (New-Object IO.DriveInfo $env:SystemDrive).AvailableFreeSpace } catch { $null }
    $notes = @()
    if ($restart) { $notes += @{ State = 'bad'; Text = 'Windows уже чекає на перезавантаження. Спершу перезавантажте ПК: можливо, ремонт і не знадобиться.' } }
    $notes += if ($off.Count) { @{ State = 'bad'; Text = "Вимкнено служби оновлення: $($off -join ', '). Ремонт увімкне їх." } } else { @{ State = 'ok'; Text = 'Служби оновлення ввімкнено.' } }
    $notes += if (-not $blocks.Count) { @{ State = 'ok'; Text = 'Заборон на оновлення в налаштуваннях Windows немає.' } }
        elseif ($domain) { @{ State = 'warn'; Text = 'Оновленнями керує ваша організація. Ремонт цих правил не змінить.' } }
        else { @{ State = 'bad'; Text = "Оновлення заборонено політикою: $(@($blocks | ForEach-Object { $_.Name }) -join ', '). Ремонт прибере заборону, її можна буде повернути в «Історії змін»." } }
    if ($null -ne $free) { $notes += if ($free -lt 10GB) { @{ State = 'warn'; Text = "На диску $($env:SystemDrive) вільно лише $(Format-Size $free). Великому оновленню може не вистачити місця." } } else { @{ State = 'ok'; Text = "Вільного місця достатньо: $(Format-Size $free)." } } }
    $until = try { [datetime](Get-RegValue 'HKLM:\SOFTWARE\Microsoft\WindowsUpdate\UX\Settings' 'PauseUpdatesExpiryTime') } catch { $null }
    if ($until -and $until -gt (Get-Date)) { $notes += @{ State = 'warn'; Text = "Оновлення призупинено до $($until.ToString('dd.MM.yyyy')). Відновити їх можна у «Параметрах» Windows." } }
    if ((Get-RegValue "$UpdatePolicyKey\AU" 'NoAutoUpdate') -eq 1) { $notes += @{ State = 'warn'; Text = 'Автоматичне завантаження вимкнено. Оновлення треба запускати вручну.' } }
    if ((Get-RegValue $UpdatePolicyKey 'TargetReleaseVersion') -eq 1) { $notes += @{ State = 'warn'; Text = "Windows закріплено на версії $(Get-RegValue $UpdatePolicyKey 'TargetReleaseVersionInfo'). Новіші версії не приходитимуть." } }
    return @{ Off = $off; Blocks = $(if ($domain) { @() } else { $blocks }); Restart = $restart; Notes = $notes }
}

# Відсуває папки кешу вбік: Windows створить нові. Повертає ті, які відсунути не вдалося
function Move-UpdateCache([string[]]$Folders, [scriptblock]$BeforeTry, [int]$Tries = 4) {
    foreach ($f in $Folders) {
        if (-not (Test-Path -LiteralPath $f)) { continue }
        $bak = "$f.ApexTune.bak"; $ok = $false
        for ($n = 0; $n -lt $Tries -and -not $ok; $n++) {
            if ($BeforeTry) { & $BeforeTry }
            try {
                # копія минулого ремонту вже не потрібна
                if (Test-Path -LiteralPath $bak) { Remove-Item -LiteralPath $bak -Recurse -Force -ErrorAction Stop }
                [IO.Directory]::Move($f, $bak); $ok = $true
            } catch { $why = $_.Exception.Message; if ($n + 1 -lt $Tries) { Start-Sleep -Seconds 2 } }
        }
        if ($ok) { Log "    Відсунуто: $f" } else { Log "    Не вдалося відсунути ${f}: $why"; $f }
    }
}

function Stop-UpdateServices {
    $names = 'UsoSvc', 'wuauserv', 'BITS', 'DoSvc', 'CryptSvc'
    foreach ($n in $names) { Stop-Service -Name $n -Force -NoWait -ErrorAction SilentlyContinue -WarningAction SilentlyContinue }
    $end = (Get-Date).AddSeconds(30)
    while ((Get-Date) -lt $end -and @(Get-Service -Name 'wuauserv', 'BITS', 'CryptSvc' -ErrorAction SilentlyContinue | Where-Object { [string]$_.Status -ne 'Stopped' }).Count) { Start-Sleep -Milliseconds 500 }
}

function Repair-WindowsUpdate {
    $script:RunDone = $false
    $ts = Get-Date -Format 'yyyyMMdd_HHmmss'
    $script:LogPath = Join-Path $LogDir "ApexTune_update_$ts.txt"
    $dir = Join-Path $BackupRoot "Backup_$ts"; $null = New-Item -ItemType Directory -Path $dir -Force
    $script:UndoPath = Join-Path $dir 'undo.csv'; $script:CurrentItem = 'WUFIX'; $script:RunFirst = 0
    Save-UndoRun $dir $false
    $health = Get-UpdateHealth
    $steps = @(
        @{ T = 'Служби оновлення'; Do = {
            foreach ($n in $health.Off) {
                $kind = $UpdateServices[$n]
                Add-Undo 'service' $n '' '' 'Disabled' $kind
                try {
                    if ($kind -eq 'AutomaticDelayed') { $null = sc.exe config $n start= delayed-auto; if ($LASTEXITCODE -ne 0) { throw "sc.exe: $LASTEXITCODE" } } else { Set-Service -Name $n -StartupType $kind -ErrorAction Stop }
                    Log "    Увімкнено: $n"
                } catch { Log "    Не вдалося ввімкнути $($n): $($_.Exception.Message)" 'Red' }
            }
            $script:StepInfo = if ($health.Off.Count) { "Увімкнено: $($health.Off -join ', ')." } else { 'Усі служби вже було ввімкнено.' }
        } }
        @{ T = 'Заборони на оновлення'; Do = {
            foreach ($b in $health.Blocks) {
                $was = Read-RegText $b.Path $b.Name
                Add-Undo 'reg' $b.Path $b.Name $was.Kind $was.Text '<absent>' $was.Kind
                try { Remove-ItemProperty -LiteralPath $b.Path -Name $b.Name -ErrorAction Stop; Log "    Прибрано: $($b.Name)" } catch { Log "    Не вдалося прибрати $($b.Name): $($_.Exception.Message)" 'Red' }
            }
            $script:StepInfo = if ($health.Blocks.Count) { "Прибрано: $($health.Blocks.Count). Повернути можна в «Історії змін»." } else { 'Прибирати нічого.' }
        } }
        @{ T = 'Кеш Windows Update'; Do = {
            $store = Join-Path $env:SystemRoot 'SoftwareDistribution'
            $catalog = Join-Path $env:SystemRoot 'System32\catroot2'
            $stuck = @()
            try { $stuck = @(Move-UpdateCache @("$store\DataStore", "$store\Download", $catalog) { Stop-UpdateServices }) }
            finally { foreach ($n in 'CryptSvc', 'BITS', 'wuauserv', 'DoSvc', 'UsoSvc') { Start-Service -Name $n -ErrorAction SilentlyContinue -WarningAction SilentlyContinue } }
            # завантажене Windows отримає знову, а решту копій лишаємо до наступного ремонту
            if (Test-Path -LiteralPath "$store\Download.ApexTune.bak") { Remove-Item -LiteralPath "$store\Download.ApexTune.bak" -Recurse -Force -ErrorAction SilentlyContinue }
            if ("$store\DataStore" -in $stuck -or "$store\Download" -in $stuck) { Log '    Файли оновлень зайняті. Перезавантажте ПК і запустіть ремонт ще раз.' 'Red' }
            elseif ($stuck.Count) { Log '    Кеш очищено, але каталог підписів зайнятий. Якщо помилка лишиться, перезавантажте ПК і повторіть ремонт.' 'DarkYellow' }
            else { $script:StepInfo = 'Очищено. Windows завантажить потрібне знову, а список уже встановлених оновлень у «Параметрах» стане порожнім.' }
        } }
        @{ T = 'Перевірка служб після ремонту'; Do = {
            $bad = @(foreach ($n in 'wuauserv', 'BITS', 'CryptSvc') {
                Start-Service -Name $n -ErrorAction SilentlyContinue -WarningAction SilentlyContinue
                $s = Get-Service -Name $n -ErrorAction SilentlyContinue
                if ($s) { try { $s.WaitForStatus('Running', [TimeSpan]::FromSeconds(15)) } catch { $n } } else { $n }
            })
            if ($bad.Count) { Log "    Не запускаються: $($bad -join ', '). Перевірте системні файли на сторінці «Щось не працює?»." 'Red' } else { $script:StepInfo = 'Служби працюють.' }
        } }
    )
    $n = 0
    foreach ($s in $steps) {
        if (-not (Wait-JobControl)) { foreach ($rest in $steps[$n..($steps.Count - 1)]) { Add-Result 'WUFIX' $rest.T 'cancel' }; break }
        [Console]::Out.WriteLine("##P|$n|$($steps.Count)|RUN|$($s.T)"); [Console]::Out.Flush()
        Start-Step; Log "> $($s.T)" 'Cyan'
        try { $null = & $s.Do } catch { Log (Tr 'warnStep' ($_.Exception.Message)) 'Red' }
        $null = Complete-Step 'WUFIX' $s.T
        $n++
        [Console]::Out.WriteLine("##P|$n|$($steps.Count)|DONE|$($s.T)"); [Console]::Out.Flush()
    }
    $script:CurrentItem = ''
    Save-UndoRun $dir $true
    $script:RunDone = $true
}
