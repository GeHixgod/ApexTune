# Комплексні твіки, розділені на окремі пункти
$script:Parts = [ordered]@{}
function P($Parent, $Key, $Match, $Title, $Desc, $Rec, [scriptblock]$Do, $Type) {
    $script:Parts[$Key] = @{ Parent = $Parent; Match = $Match; Q = $Title; Desc = $Desc; Rec = "Рекомендація: $Rec"; Do = $Do; Type = $Type }
}
function Get-WindowedGamesValue([string]$Current) {
    $list = @($Current -split ';' | Where-Object { $_ -and $_ -notmatch '^SwapEffectUpgradeEnable=' }) + 'SwapEffectUpgradeEnable=1'
    return ($list -join ';') + ';'
}
$adv = 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Explorer\Advanced'

P ESPORTS ES_RESP 'SystemResponsiveness' 'Пріоритет для ігор (SystemResponsiveness)' 'Встановлює SystemResponsiveness = 10: для фонових завдань лишається 10% процесора замість звичайних 20%. Менше поставити не можна: значення, нижчі за 10, Windows замінює на 20.' 'За бажанням. Приріст не гарантований; можливі перебої звуку під навантаженням.' { Set-Reg 'HKLM:\SOFTWARE\Microsoft\Windows NT\CurrentVersion\Multimedia\SystemProfile' 'SystemResponsiveness' 10 }
P ESPORTS ES_MPO 'OverlayTestMode' 'Вимкнути MPO (діагностика)' 'Вимикає Multi-Plane Overlay. Обхідний шлях для мерехтіння, чорних екранів або ривків у деяких драйверах GPU; на Windows 11 24H2+ без потреби краще не вимикати.' 'Лише якщо є проблеми з відображенням.' { Set-Reg 'HKLM:\SOFTWARE\Microsoft\Windows\Dwm' 'OverlayTestMode' 5 }
P ESPORTS ES_MEMCOMP 'mmagent' 'Вимкнути стиснення пам''яті' 'Вимикає стиснення RAM. Діє лише при 16+ ГБ RAM.' 'За бажанням. При важкому фоні пам''ять заповниться швидше.' {
    $cs = Get-ComputerSystemCached
    if (-not $cs) { Set-Unsure "Windows не повідомила, скільки на ПК пам'яті."; return }
    if ($cs.TotalPhysicalMemory -lt 15.5GB) { Set-NoUse "Для цього пункту потрібно від 16 ГБ пам'яті, а на ПК менше."; return }
    $agent = if ($script:Scan -and $script:SlowState.Agent) { $script:SlowState.Agent } else { Get-MMAgent -ErrorAction SilentlyContinue }
    if (-not $agent) { Set-Unsure "Windows не повідомила стан стиснення пам'яті."; return }
    Act ([bool]$agent.MemoryCompression) { Add-Undo 'action' 'mmagent_on' '' '' 'True' 'False'; Disable-MMAgent -MemoryCompression -ErrorAction Stop }
}

P GAMES GM_MODE 'AutoGameModeEnabled' 'Увімкнути Game Mode' 'Віддає грі пріоритет над фоновими задачами.' 'Так.' {
    $v = Get-RegValue 'HKCU:\Software\Microsoft\GameBar' 'AutoGameModeEnabled'
    Act ($null -ne $v -and $v -ne 1) { Set-Reg 'HKCU:\Software\Microsoft\GameBar' 'AutoGameModeEnabled' 1 }
}
P GAMES GM_HAGS 'HwSchMode' 'Увімкнути HAGS' 'Апаратне планування GPU. Потрібне перезавантаження.' 'Так для нових відеокарт; вимкніть, якщо з''явилися ривки.' {
    $k = 'HKLM:\SYSTEM\CurrentControlSet\Control\GraphicsDrivers'
    $v = Get-RegValue $k 'HwSchMode'
    Act (-not ($v -eq 2 -or ($null -eq $v -and (Test-HagsOn)))) { Set-Reg $k 'HwSchMode' 2 }
}
P GAMES GM_WINDOW 'DirectXUser' 'Оптимізація віконних ігор' 'Сучасна модель показу кадрів для віконного режиму DirectX 10/11.' 'Так.' {
    $dx = 'HKCU:\Software\Microsoft\DirectX\UserGpuPreferences'
    $cur = [string](Get-RegValue $dx 'DirectXUserGlobalSettings')
    $hasOn = ($cur -match '(?:^|;)SwapEffectUpgradeEnable=1(?:;|$)')
    $hasOff = ($cur -match '(?:^|;)SwapEffectUpgradeEnable=0(?:;|$)')
    $defaultOn = ($script:WinBuild -ge 26100 -and -not $hasOff)
    if (-not ($hasOn -or $defaultOn)) {
        Set-Reg $dx 'DirectXUserGlobalSettings' (Get-WindowedGamesValue $cur) -Kind String
    } else { $script:Skipped++ }
}

P HARD HD_RDP 'fDenyTS' 'Вимкнути віддалений робочий стіл' 'Забороняє вхідні RDP-підключення.' 'Так, якщо не підключаєтеся до цього ПК віддалено.' { Set-Reg 'HKLM:\SYSTEM\CurrentControlSet\Control\Terminal Server' 'fDenyTSConnections' 1 }
P HARD HD_ASSIST 'fAllowToGetHelp' 'Вимкнути віддалену допомогу' 'Забороняє запрошення Remote Assistance.' 'Так, якщо вам так не допомагають.' { Set-Reg 'HKLM:\SYSTEM\CurrentControlSet\Control\Remote Assistance' 'fAllowToGetHelp' 0 }
P HARD HD_SMB1 'smb1' 'Вимкнути SMBv1' 'Вимикає застарілий небезпечний протокол обміну файлами.' 'Так, крім дуже старих NAS чи принтерів.' {
    $smb1 = Get-FeatureState 'SMB1Protocol'
    if ($smb1 -eq 'Unknown') { Set-Unsure 'Windows не повідомила, чи ввімкнено SMBv1.'; return }
    Act ($smb1 -in 'Enabled', 'EnablePending') { Add-Undo 'action' 'smb1_on' '' '' 'Enabled' 'Disabled'; Disable-WindowsOptionalFeature -Online -FeatureName SMB1Protocol -NoRestart -ErrorAction Stop | Out-Null; Update-FeatureState 'SMB1Protocol' }
    $server = if ($script:Scan -and $script:SlowState.Smb) { $script:SlowState.Smb } else { Get-SmbServerConfiguration -ErrorAction SilentlyContinue }
    Act ([bool]$server.EnableSMB1Protocol) { Add-Undo 'action' 'smb1srv_on' '' '' 'True' 'False'; Set-SmbServerConfiguration -EnableSMB1Protocol $false -Force -ErrorAction Stop }
}
P HARD HD_FIREWALL 'firewall' 'Увімкнути брандмауер' 'Вмикає всі профілі та блокує непрошені вхідні підключення.' 'Так.' {
    $all = @(if ($script:Scan -and $script:SlowState.Firewall) { $script:SlowState.Firewall } else { Get-NetFirewallProfile -ErrorAction SilentlyContinue | Where-Object { $_ } })
    if (-not $all.Count) { Set-Unsure 'Windows не повернула стан брандмауера. Можливо, його служба не працює.'; return }
    foreach ($p in $all) {
        Act (([string]$p.Enabled -ne 'True') -or ([string]$p.DefaultInboundAction -ne 'Block')) {
            $old = "$($p.Enabled),$($p.DefaultInboundAction)"
            Add-Undo 'action' 'firewall' $p.Name '' $old 'True,Block'
            Set-NetFirewallProfile -Name $p.Name -Enabled True -DefaultInboundAction Block -ErrorAction Stop
        }
    }
}

P UI UI_ADS 'ContentDelivery|Iris|SyncProvider' 'Прибрати рекламу й поради' 'Вимикає пропозиції в Пуску, на екрані блокування та в Провіднику.' 'Так.' { Set-AdsOff; Set-Reg $adv 'Start_IrisRecommendations' 0; Set-Reg $adv 'ShowSyncProviderNotifications' 0 }
P UI UI_WIDGETS 'Dsh' 'Вимкнути віджети' 'Прибирає панель новин і погоди.' 'За бажанням.' { Set-Reg 'HKLM:\SOFTWARE\Policies\Microsoft\Dsh' 'AllowNewsAndInterests' 0 } maybe
P UI UI_COPILOT 'Copilot' 'Вимкнути Windows Copilot' 'Вимикає Copilot політикою (діє не на всі версії).' 'Так, якщо не користуєтеся.' { Set-Reg 'HKCU:\Software\Policies\Microsoft\Windows\WindowsCopilot' 'TurnOffWindowsCopilot' 1 }

P QOL QL_ENDTASK 'TaskbarEndTask' 'End Task на панелі завдань' 'Додає «Завершити завдання» в меню значка.' 'Так.' { Set-Reg "$adv\TaskbarDeveloperSettings" 'TaskbarEndTask' 1 }
P QOL QL_NUMLOCK 'InitialKeyboard' 'NumLock при старті' 'Вмикає NumLock на екрані входу та після нього.' 'Так для повної клавіатури; на ноутбуках без цифрового блока ні.' { foreach ($k in 'HKCU:', 'Registry::HKEY_USERS\.DEFAULT') { Set-Reg "$k\Control Panel\Keyboard" 'InitialKeyboardIndicators' '2' -Kind String } }

P EXPL EX_HIDDEN ' Hidden$' 'Показувати приховані файли' 'Приховані файли та папки стають видимими.' 'За бажанням.' { Set-Reg $adv 'Hidden' 1 } maybe
P EXPL EX_EXT 'HideFileExt' 'Показувати розширення файлів' 'Видно .exe, .txt та інші розширення.' 'Так: легше помітити підроблений файл.' { Set-Reg $adv 'HideFileExt' 0 }
P EXPL EX_THISPC 'LaunchTo' 'Що відкриває Провідник' 'Визначає, з чого починається нове вікно Провідника: диски, «Завантаження» або «Головна».' 'За бажанням.' { Set-Reg $Choices.EX_THISPC.Path $Choices.EX_THISPC.Name (Get-Pick 'EX_THISPC') } maybe

P EXTRA XT_DELAY 'Serialize' 'Без затримки автозавантаження' 'Програми з автозапуску стартують без паузи.' 'За бажанням; на HDD старт може гальмувати.' { $k = 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Explorer\Serialize'; Set-Reg $k 'StartupDelayInMSec' 0; Set-Reg $k 'WaitForIdleState' 0 }
P EXTRA XT_STICKY 'StickyKeys' 'Без запиту залипання клавіш' 'П''ять натискань Shift не викликають вікно.' 'Так для ігор.' { Set-Reg 'HKCU:\Control Panel\Accessibility\StickyKeys' 'Flags' '506' -Kind String }
P EXTRA XT_DRAG 'DragTray' 'Вимкнути Drag Tray' 'Прибирає панель поширення під час перетягування.' 'За бажанням.' { Set-Reg 'HKCU:\Software\Microsoft\Windows\CurrentVersion\CDP' 'DragTrayEnabled' 0 }
P EXTRA XT_HOVER 'MouseHover' 'Швидке наведення (100 мс)' 'Скорочує затримку підказок і меню при наведенні.' 'За бажанням.' { Set-Reg 'HKCU:\Control Panel\Mouse' 'MouseHoverTime' '100' -Kind String }

P DEVICE DV_BITLOCKER 'PreventDeviceEncryption' 'Без авто-шифрування BitLocker' 'Забороняє автоматичне шифрування пристрою; вже зашифроване не розшифровує.' 'Обережно: на ноутбуці шифрування захищає дані при крадіжці.' { Set-Reg 'HKLM:\SYSTEM\CurrentControlSet\Control\BitLocker' 'PreventDeviceEncryption' 1 } no
P DEVICE DV_WPBT 'Wpbt' 'Вимкнути WPBT' 'Не дає прошивці запускати програми виробника під час старту Windows.' 'Так, якщо не потрібні вбудовані засоби виробника (зокрема антикрадій).' { Set-Reg 'HKLM:\SYSTEM\CurrentControlSet\Control\Session Manager' 'DisableWpbtExecution' 1 }
P DEVICE DV_META 'DeviceMetadata|Device Metadata' 'Без програм пристроїв з мережі' 'Не завантажує метадані та супутні програми пристроїв.' 'Так.' { Set-Reg 'HKLM:\SOFTWARE\Policies\Microsoft\Windows\Device Metadata' 'PreventDeviceMetadataFromNetwork' 1 }
P DEVICE DV_LONGPATH 'LongPaths' 'Довгі шляхи' 'Дозволяє шляхи понад 260 символів програмам, які це підтримують.' 'Так.' { Set-Reg 'HKLM:\SYSTEM\CurrentControlSet\Control\FileSystem' 'LongPathsEnabled' 1 }

P AI AI_CLICK 'ClickToDo|WSAIFabric' 'Вимкнути Click to Do та службу ШІ' 'Вимикає Click to Do і WSAIFabricSvc.' 'Так, якщо не користуєтеся.' { foreach ($h in 'HKLM:\SOFTWARE', 'HKCU:\Software') { Set-Reg "$h\Policies\Microsoft\Windows\WindowsAI" 'DisableClickToDo' 1 }; Disable-Svc 'WSAIFabricSvc' }
P AI AI_NOTEPAD 'Notepad' 'Вимкнути ШІ в Блокноті' 'Прибирає функції ШІ в Notepad.' 'За бажанням.' { Set-Reg 'HKLM:\SOFTWARE\Policies\WindowsNotepad' 'DisableAIFeatures' 1 } maybe
P AI AI_PAINT 'Paint' 'Вимкнути ШІ в Paint' 'Вимикає генерацію та ШІ-редагування, зокрема видалення фону.' 'За бажанням.' { foreach ($n in 'DisableCocreator', 'DisableGenerativeFill', 'DisableImageCreator', 'DisableGenerativeErase', 'DisableRemoveBackground') { Set-Reg 'HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Policies\Paint' $n 1 } } maybe
P AI AI_EDGE 'Edge' 'Вимкнути ШІ в Edge' 'Вимикає Copilot, бічну панель і локальну модель Edge.' 'Так, якщо не користуєтеся.' { $e = 'HKLM:\SOFTWARE\Policies\Microsoft\Edge'; foreach ($n in 'CopilotCDPPageContext', 'CopilotPageContext', 'HubsSidebarEnabled', 'ComposeInlineEnabled', 'EdgeHistoryAISearchEnabled', 'NewTabPageBingChatEnabled') { Set-Reg $e $n 0 }; Set-Reg $e 'GenAILocalFoundationalModelSettings' 1 }

P PRIVACY PR_ADID 'AdvertisingInfo' 'Вимкнути рекламний ID' 'Програми не використовують ваш рекламний ідентифікатор.' 'Так.' { Set-Reg 'HKCU:\Software\Microsoft\Windows\CurrentVersion\AdvertisingInfo' 'Enabled' 0; Set-Reg 'HKLM:\SOFTWARE\Policies\Microsoft\Windows\AdvertisingInfo' 'DisabledByGroupPolicy' 1 }
P PRIVACY PR_HISTORY 'Activit' 'Вимкнути історію активності' 'Не збирає й не синхронізує історію дій.' 'Так.' { foreach ($n in 'EnableActivityFeed', 'PublishUserActivities', 'UploadUserActivities') { Set-Reg 'HKLM:\SOFTWARE\Policies\Microsoft\Windows\System' $n 0 } }
P PRIVACY PR_RECALL 'recall|DisableAIData' 'Вимкнути Recall' 'Вимикає знімки екрана Recall, якщо він є на ПК.' 'Так.' {
    $recall = Get-RecallState
    if ($recall -eq 'Unknown') { Set-Unsure 'Windows не повідомила, чи ввімкнено Recall.'; return }
    Act ($recall -in 'Enabled', 'EnablePending') {
        $k = 'HKLM:\SOFTWARE\Policies\Microsoft\Windows\WindowsAI'
        Set-Reg $k 'DisableAIDataAnalysis' 1; Set-Reg $k 'AllowRecallEnablement' 0
        Add-Undo 'action' 'recall_on' '' '' 'Enabled' 'Disabled'
        Disable-WindowsOptionalFeature -Online -FeatureName Recall -NoRestart -ErrorAction Stop | Out-Null
        Update-FeatureState 'Recall'
    }
}

$script:Children = @{}; $byParent = @{}
foreach ($k in $script:Parts.Keys) { $byParent[$script:Parts[$k].Parent] = @($byParent[$script:Parts[$k].Parent] | Where-Object { $_ }) + $k }
$new = foreach ($i in $Items) {
    $kids = $byParent[$i.K]
    if (-not $kids) { $i; continue }
    $script:Children[$i.K] = $kids
    foreach ($k in $kids) {
        $x = $script:Parts[$k]
        $Blocks[$k] = $x.Do
        $Strings["q_$k"] = $x.Q
        @{ K = $k; D = $i.D; Ask = $false; RecType = $(if ($x.Type) { $x.Type } else { $i.RecType }); Q = $x.Q; Desc = $x.Desc; Rec = $x.Rec }
    }
}
$Items = @($new)

# Записи відкату старих комплексних пунктів -> новий окремий пункт
function Get-ItemKey($Row) {
    foreach ($k in $script:Children[[string]$Row.Item]) {
        if ("$($Row.Target) $($Row.Name)" -match $script:Parts[$k].Match) { return $k }
    }
    return $Row.Item
}
