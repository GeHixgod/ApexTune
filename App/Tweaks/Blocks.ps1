# Вбудовані програми, які можна видалити: пакет -> назва для вікна вибору
$BundledApps = [ordered]@{
    'Clipchamp.Clipchamp' = 'Clipchamp'; 'Microsoft.BingNews' = 'Новини'; 'Microsoft.BingWeather' = 'Погода'; 'Microsoft.BingSearch' = 'Пошук Bing'
    'Microsoft.MicrosoftSolitaireCollection' = 'Solitaire Collection'; 'Microsoft.WindowsFeedbackHub' = 'Центр відгуків'; 'Microsoft.GetHelp' = 'Технічна підтримка (потрібна засобам усунення неполадок)'
    'Microsoft.Getstarted' = 'Поради'; 'Microsoft.Windows.DevHome' = 'Dev Home'; 'Microsoft.549981C3F5F10' = 'Cortana'; 'Microsoft.Copilot' = 'Copilot'
    'Microsoft.MicrosoftOfficeHub' = 'Microsoft 365 (Office)'; 'Microsoft.Todos' = 'Microsoft To Do'; 'Microsoft.PowerAutomateDesktop' = 'Power Automate'
    'MicrosoftTeams' = 'Teams (старий)'; 'MSTeams' = 'Microsoft Teams'; 'Microsoft.OutlookForWindows' = 'Outlook (новий)'
    'MicrosoftCorporationII.QuickAssist' = 'Швидка допомога'; 'MicrosoftCorporationII.MicrosoftFamily' = 'Family'; 'Microsoft.People' = 'Люди'
    'Microsoft.ZuneVideo' = 'Кіно й ТБ'; 'Microsoft.WindowsMaps' = 'Карти'; 'Microsoft.MixedReality.Portal' = 'Mixed Reality Portal'
}

# читаємо реєстр замість повільного Get-AppxPackage / DISM
function Get-BundledApps {
    $found = @(Get-ChildItem 'HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Appx\AppxAllUserStore\Applications',
        'HKCU:\Software\Classes\Local Settings\Software\Microsoft\Windows\CurrentVersion\AppModel\Repository\Packages' -ErrorAction SilentlyContinue |
        ForEach-Object { ($_.PSChildName -split '_')[0] })
    $BundledApps.Keys | Where-Object { $_ -in $found }
}

# ---------------------------------------------------------------------
#  Блоки твіків
# ---------------------------------------------------------------------
$Blocks = @{

    'CTX' = {
        $clsid = 'HKCU:\Software\Classes\CLSID\{86ca1aa0-34aa-4e8b-a509-50c905bae2a2}'
        # діє лише порожнє значення за замовчуванням: самого розділу замало
        Act ($null -eq (Get-RegValue "$clsid\InprocServer32" '(default)')) {
            Add-Undo 'regkey' $clsid '' '' '<absent>' '<present>'
            New-Item -Path "$clsid\InprocServer32" -Force -ErrorAction Stop | Out-Null
            Set-ItemProperty -LiteralPath "$clsid\InprocServer32" -Name '(default)' -Value '' -ErrorAction Stop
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

    'DRV' = {
        Set-Reg 'HKLM:\SOFTWARE\Policies\Microsoft\Windows\WindowsUpdate' 'ExcludeWUDriversInQualityUpdate' 1
    }

    'FS' = {
        Set-Reg 'HKLM:\SYSTEM\CurrentControlSet\Control\FileSystem' 'NtfsDisableLastAccessUpdate' 1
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
        foreach ($s in 'MapsBroker', 'Fax', 'RetailDemo', 'RemoteRegistry', 'WMPNetworkSvc', 'wisvc', 'WpcMonSvc', 'TrkWks', 'WalletService', 'SEMgrSvc', 'SmsRouter') { Disable-Svc $s }
    }

    'SERV_GEO' = { Disable-Svc 'lfsvc' }

    'INDEX' = { Disable-Svc 'WSearch' }

    'PR_CEIP' = {
        foreach ($t in 'Microsoft Compatibility Appraiser', 'Microsoft Compatibility Appraiser Exp', 'ProgramDataUpdater') { Disable-Task '\Microsoft\Windows\Application Experience\' $t }
        foreach ($t in 'Consolidator', 'UsbCeip') { Disable-Task '\Microsoft\Windows\Customer Experience Improvement Program\' $t }
    }

    'PR_INK' = {
        $ink = 'HKCU:\Software\Microsoft\InputPersonalization'
        Set-Reg $ink 'RestrictImplicitInkCollection' 1
        Set-Reg $ink 'RestrictImplicitTextCollection' 1
        Set-Reg "$ink\TrainedDataStore" 'HarvestContacts' 0
        Set-Reg 'HKCU:\Software\Microsoft\Personalization\Settings' 'AcceptedPrivacyPolicy' 0
        Set-Reg 'HKCU:\Software\Microsoft\Input\TIPC' 'Enabled' 0
        Set-Reg 'HKCU:\Software\Microsoft\Windows\CurrentVersion\CPSS\Store\InkingAndTypingPersonalization' 'Value' 0
    }

    'PR_SPEECH' = { Set-Reg 'HKCU:\Software\Microsoft\Speech_OneCore\Settings\OnlineSpeechPrivacy' 'HasAccepted' 0 }

    'PR_SYNC' = {
        Set-Reg 'HKLM:\SOFTWARE\Policies\Microsoft\Windows\SettingSync' 'DisableSettingSync' 2
        Set-Reg 'HKLM:\SOFTWARE\Policies\Microsoft\Windows\SettingSync' 'DisableSettingSyncUserOverride' 1
    }

    'TB_LEFT'   = { Set-Reg 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Explorer\Advanced' 'TaskbarAl' 0 }
    'TB_SEARCH' = { Set-Reg $Choices.TB_SEARCH.Path $Choices.TB_SEARCH.Name (Get-Pick 'TB_SEARCH') }
    'TB_VIEW'   = { Set-Reg 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Explorer\Advanced' 'ShowTaskViewButton' 0 }
    # Windows 11 пам'ятає вибір для кожного значка окремо, спільного перемикача немає
    'TB_TRAY'   = {
        $box = 'HKCU:\Control Panel\NotifyIconSettings'
        $icons = @(Get-ChildItem -LiteralPath $box -ErrorAction SilentlyContinue)
        if (-not $icons.Count) { Set-NoUse 'Windows ще не має жодного значка програми в треї.'; return }
        foreach ($i in $icons) { Set-Reg "$box\$($i.PSChildName)" 'IsPromoted' 1 }
    }
    'VS_GLASS'  = { Set-Reg 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Themes\Personalize' 'EnableTransparency' 0 }
    'VS_DARK'   = {
        $look = 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Themes\Personalize'
        Set-Reg $look 'AppsUseLightTheme' 0
        Set-Reg $look 'SystemUsesLightTheme' 0
        if (-not $script:Scan -and -not $script:Tracing) { Send-ThemeChange }
    }

    'MAINT' = {
        Set-Reg 'HKLM:\SOFTWARE\Microsoft\Windows NT\CurrentVersion\Schedule\Maintenance' 'MaintenanceDisabled' 1
    }

    # BITS не чіпаємо: ним завантажують файли й інші програми
    'UPDATEOFF' = {
        Set-Reg 'HKLM:\SOFTWARE\Policies\Microsoft\Windows\WindowsUpdate\AU' 'NoAutoUpdate' 1
        Disable-Svc 'UsoSvc'
        Disable-Svc 'wuauserv'
    }

    'NOUPDATE' = {
        $wu = 'HKLM:\SOFTWARE\Policies\Microsoft\Windows\WindowsUpdate'
        Set-Reg $wu 'DeferFeatureUpdates' 1
        Set-Reg $wu 'DeferFeatureUpdatesPeriodInDays' (Get-Pick 'NOUPDATE')
    }

    'PR_TELEMETRY' = {
        Set-Reg 'HKLM:\SOFTWARE\Policies\Microsoft\Windows\DataCollection' 'AllowTelemetry' 1
        Set-Reg 'HKCU:\Software\Policies\Microsoft\Windows\CloudContent' 'DisableTailoredExperiencesWithDiagnosticData' 1
        Set-Reg 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Privacy' 'TailoredExperiencesWithDiagnosticDataEnabled' 0
        Set-Reg 'HKCU:\Software\Microsoft\Siuf\Rules' 'NumberOfSIUFInPeriod' 0
        Set-Reg 'HKCU:\Software\Microsoft\Windows\CurrentVersion\SearchSettings' 'IsDynamicSearchBoxEnabled' 0
    }

    'GAMEDVR' = {
        Set-Reg 'HKCU:\System\GameConfigStore' 'GameDVR_Enabled' 0
        Set-Reg 'HKCU:\Software\Microsoft\Windows\CurrentVersion\GameDVR' 'AppCaptureEnabled' 0
        Set-Reg 'HKLM:\SOFTWARE\Policies\Microsoft\Windows\GameDVR' 'AllowGameDVR' 0
    }

    'GAMEBAR' = {
        $gb = 'HKCU:\Software\Microsoft\GameBar'
        Set-Reg $gb 'UseNexusForGameBarEnabled' 0
        Set-Reg $gb 'ShowStartupPanel' 0
        Set-Reg $gb 'GamePanelStartupTipIndex' 3
    }

    'MOUSEACCEL' = {
        $m = 'HKCU:\Control Panel\Mouse'
        Set-Reg $m 'MouseSpeed' '0' -Kind String
        Set-Reg $m 'MouseThreshold1' '0' -Kind String
        Set-Reg $m 'MouseThreshold2' '0' -Kind String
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

    'DELIVERY' = {
        Set-Reg 'HKLM:\SOFTWARE\Policies\Microsoft\Windows\DeliveryOptimization' 'DODownloadMode' 0
    }

    'FOLDERS' = {
        Set-Reg 'HKCU:\Software\Classes\Local Settings\Software\Microsoft\Windows\Shell\Bags\AllFolders\Shell' 'FolderType' 'NotSpecified' -Kind String
    }

    'BINGSEARCH' = {
        Set-Reg 'HKCU:\Software\Policies\Microsoft\Windows\Explorer' 'DisableSearchBoxSuggestions' 1
    }

    'RSTORAGE' = {
        # ShippedWithReserves indicates whether the device originally shipped
        # with Reserved Storage; it does NOT report its current enabled state.
        # Always query the servicing API so the GUI scan reflects the real state.
        $st = $null
        try { $st = if ($script:Scan -and $script:SlowState.Reserved) { $script:SlowState.Reserved } else { Get-WindowsReservedStorageState -ErrorAction Stop } } catch { }
        $state = if ($st -and $st.PSObject.Properties['ReservedStorageState']) {
            [string]$st.ReservedStorageState
        } else { '' }

        if ($state -notin 'Enabled', 'Disabled') {
            if (-not $script:Scan) {
                throw 'Не вдалося визначити фактичний стан Reserved Storage через Windows.'
            }
            Set-Unsure 'Windows не повідомила стан зарезервованого сховища.'
            return
        }

        Act ($state -eq 'Enabled') {
            Add-Undo 'action' 'rstorage_on' '' '' 'Enabled' 'Disabled'
            try { Set-WindowsReservedStorageState -State Disabled -ErrorAction Stop -WarningAction SilentlyContinue | Out-Null }
            catch {
                # 0x800f0975: сховище саме використовується, зазвичай оновленням Windows
                if ("$($_.Exception.Message) $($_.Exception.HResult.ToString('x8'))" -notmatch '800f0975') { throw }
                Log '  Reserved Storage зараз зайняте (найчастіше оновленням Windows). Завершіть оновлення, перезавантажте ПК і повторіть.' 'DarkYellow'
                return
            }
        }
    }

    'ONEDRIVE' = {
        $setup = Get-OneDriveSetup
        Act (Test-OneDriveInstalled) {
            if (-not $setup) { throw 'Не знайдено програму видалення OneDrive. Видаліть його в розділі «Програми» на вкладці «Встановлені».' }
            if ($env:OneDrive) {
                $used = @([Environment]::GetFolderPath('Desktop'), [Environment]::GetFolderPath('MyDocuments')) |
                        Where-Object { $_ -and $_.StartsWith($env:OneDrive, [StringComparison]::OrdinalIgnoreCase) }
                if ($used -and -not (Ask-YN (Tr 'odRedirect'))) { Log '  OneDrive лишився: ви вирішили його не видаляти.' 'DarkYellow'; return }
            }
            Stop-Process -Name OneDrive -Force -ErrorAction SilentlyContinue
            $args_ = @('/uninstall')
            if (Test-Path -LiteralPath "$env:ProgramFiles\Microsoft OneDrive\OneDrive.exe") { $args_ += '/allusers' }
            Start-Process -FilePath $setup -ArgumentList $args_ -Wait
            Start-Sleep -Seconds 5
            if (Test-OneDriveInstalled) { Log (Tr 'odFail') 'DarkYellow' }
        }
    }

    'EDGEOFF' = { Act (Test-EdgeInstalled) { Remove-Edge ([bool]$script:EdgeData) } }

    'AI_CORE' = { Act (Test-CoreAI) { Remove-CoreAI } }

    'AI_PAGE' = {
        $rule = 'HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Policies\Explorer'
        Set-Reg $rule 'SettingsPageVisibility' (Get-AIPageRule ([string](Get-RegValue $rule 'SettingsPageVisibility'))) -Kind String
    }

    'DF_SAMPLES' = { Act (-not (Test-DefenderOff 'mp_samples')) { Set-DefenderOff 'mp_samples' } }
    'DF_CLOUD'   = { Act (-not (Test-DefenderOff 'mp_cloud')) { Set-DefenderOff 'mp_cloud' } }

    'SND_DUCK'   = { Set-Reg 'HKCU:\Software\Microsoft\Multimedia\Audio' 'UserDuckingPreference' 3 }
    'UI_FINISH'  = { Set-Reg 'HKCU:\Software\Microsoft\Windows\CurrentVersion\UserProfileEngagement' 'ScoobeSystemSettingEnabled' 0 }
    'AP_ARCHIVE' = { Set-Reg 'HKLM:\SOFTWARE\Policies\Microsoft\Windows\Appx' 'AllowAutomaticAppArchiving' 0 }
    'EX_GALLERY' = { Set-Reg 'HKCU:\Software\Classes\CLSID\{e88865ea-0e1c-4e20-9aa6-edcd0212c87c}' 'System.IsPinnedToNameSpaceTree' 0 }
    'CB_HISTORY' = {
        if ((Get-RegValue 'HKLM:\SOFTWARE\Policies\Microsoft\Windows\System' 'AllowClipboardHistory') -eq 0) { Set-NoUse 'Історію буфера обміну на цьому ПК заборонено правилом Windows або організації.'; return }
        Set-Reg 'HKCU:\Software\Microsoft\Clipboard' 'EnableClipboardHistory' 1
    }
    'SND_BOOT'   = {
        # перше значення читає екран запуску, друге записує галочка у вікні «Звук»
        Set-Reg 'HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Authentication\LogonUI\BootAnimation' 'DisableStartupSound' 1
        Set-Reg 'HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\EditionOverrides' 'UserSetting_DisableStartupSound' 1
    }
    # «Контроль сховища»: 01 увімкнено, 2048 як часто (днів), 04 тимчасові файли, 08 і 256 Кошик, 32 і 512 «Завантаження»
    'CL_SENSE'   = {
        if ((Get-RegValue 'HKLM:\SOFTWARE\Policies\Microsoft\Windows\StorageSense' 'AllowStorageSenseGlobal') -eq 0) { Set-NoUse '«Контроль сховища» на цьому ПК вимкнено правилом Windows або організації.'; return }
        $sense = 'HKCU:\Software\Microsoft\Windows\CurrentVersion\StorageSense\Parameters\StoragePolicy'
        foreach ($v in @('32', 0), @('512', 0), @('04', 1), @('08', 1), @('256', 30), @('2048', 30)) { Set-Reg $sense $v[0] $v[1] }
        # хмарні файли: у кожного облікового запису свій розділ. Вимикаємо лише там, де очищення вже ввімкнено
        foreach ($c in @(Get-ChildItem -LiteralPath $sense -ErrorAction SilentlyContinue | Where-Object { $_.PSChildName -like 'OneDrive!*' })) {
            if ((Get-RegValue "$sense\$($c.PSChildName)" '02') -eq 1) { Set-Reg "$sense\$($c.PSChildName)" '02' 0 }
        }
        # останнім: доки решту не задано, очищення не починається
        Set-Reg $sense '01' 1
    }
    'PW_WAKE'    = {
        $active = Get-ActivePlan
        $now = if ($active) { Get-WakeTimers $active } else { '<unknown>' }
        if ($now -notmatch '^\d+,\d+$') { Set-Unsure 'Windows не повідомила, чи дозволено таймерам виводити ПК зі сну.'; return }
        Act ($now -ne '0,0') {
            # усі плани: інакше зі зміною плану живлення таймери запрацювали б знову
            foreach ($plan in @($active) + @(Get-PlanIds | Where-Object { $_ -ne $active })) {
                $was = Get-WakeTimers $plan
                if ($was -notmatch '^\d+,\d+$' -or $was -eq '0,0') { continue }
                if ($plan -eq $active) { Add-Undo 'action' 'waketimer' $plan '' $was '0,0'; Set-WakeTimers $plan '0,0'; continue }
                # у реєстрі бувають плани, які Windows змінювати не дає. Важливий той, що діє: решту лише згадуємо в журналі
                try { Set-WakeTimers $plan '0,0' } catch { Log "  План живлення «$(Get-PlanName $plan)» пропущено: Windows не дає його змінити." }
                if ((Get-WakeTimers $plan) -ne $was) { Add-Undo 'action' 'waketimer' $plan '' $was '0,0' }
            }
        }
    }
    'TM_FIREFOX' = { Set-AppData 'TM_FIREFOX' }
    'TM_BRAVE'   = { Set-AppData 'TM_BRAVE' }
    'TM_VSCODE'  = { Set-AppData 'TM_VSCODE' }
    'BR_CLEAN'   = {
        if (-not (Test-TweakHere 'BR_CLEAN') -and -not $script:Tracing) { Set-NoUse 'Цієї програми на ПК немає: Brave.'; return }
        $brave = 'HKLM:\SOFTWARE\Policies\BraveSoftware\Brave'
        foreach ($n in 'BraveRewardsDisabled', 'BraveWalletDisabled', 'BraveVPNDisabled') { Set-Reg $brave $n 1 }
        Set-Reg $brave 'BraveAIChatEnabled' 0
    }
    'TB_BATTERY' = {
        if (-not (Test-TweakHere 'TB_BATTERY') -and -not $script:Tracing) { Set-NoUse 'У цього ПК немає батареї.'; return }
        Set-Reg 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Explorer\Advanced' 'IsBatteryPercentageEnabled' 1
    }
    'UI_LOCK'    = { Set-Reg 'HKLM:\SOFTWARE\Policies\Microsoft\Windows\Personalization' 'NoLockScreen' 1 }
    'AP_PHOTO'   = { Set-PhotoViewer }
    'DV_VENDOR'  = { Set-VendorBlock }
    'TM_OFFICE'  = { Set-AppData 'TM_OFFICE' }
    'TM_NVIDIA'  = { Set-AppData 'TM_NVIDIA' }
    'TM_AMD'     = { Set-AppData 'TM_AMD' }
    'DV_BSOD'    = { Set-Reg 'HKLM:\SYSTEM\CurrentControlSet\Control\CrashControl' 'DisplayParameters' 1 }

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
        # $AppsPick: вибір користувача у вікні перед застосуванням
        $names = @($BundledApps.Keys | Where-Object { -not $script:AppsPick -or $_ -in $script:AppsPick })
        if ($script:Scan) {
            Act (@(Get-BundledApps | Where-Object { $_ -in $names }).Count -gt 0) {}
            return
        }
        Log '  Шукаю вбудовані програми...'
        $found = @(Get-AppxPackage -AllUsers -ErrorAction SilentlyContinue | Where-Object { $names -contains $_.Name })
        $prov  = @(Get-AppxProvisionedPackage -Online -ErrorAction SilentlyContinue | Where-Object { $names -contains $_.DisplayName })
        Act (($found.Count + $prov.Count) -gt 0) {
            $list = @($found.Name) + @($prov.DisplayName) | Where-Object { $_ } | Sort-Object -Unique
            Log ("Буде видалено:`n  " + ($list -join "`n  ")) 'Yellow'
            if (-not $script:AppsPick -and -not (Ask-YN ("Видалити ці програми разом з їхніми даними?`n`n" + ($list -join "`n")))) { Log '  Видалення вбудованих програм скасовано.' 'DarkYellow'; return }
            foreach ($p in $prov) {
                Log "  Прибираю з образу Windows: $($p.DisplayName)..."
                try { Remove-AppxProvisionedPackage -Online -AllUsers -PackageName $p.PackageName -ErrorAction Stop | Out-Null }
                catch { Log (Tr 'warnStep' "$($p.DisplayName): $($_.Exception.Message)") 'DarkYellow' }
            }
            $bad = @()
            foreach ($a in $found) {
                Log "  Видаляю: $($a.Name)..."
                try {
                    Remove-AppxPackage -Package $a.PackageFullName -AllUsers -ErrorAction Stop
                    # leftovers: the app's own data folder of the current user
                    $data = Join-Path $env:LOCALAPPDATA "Packages\$($a.PackageFamilyName)"
                    if ($a.PackageFamilyName -and (Test-Path -LiteralPath $data)) { Remove-Item -LiteralPath $data -Recurse -Force -ErrorAction SilentlyContinue }
                    Log "  - $($a.Name)"
                } catch { $bad += $a.Name; Log (Tr 'warnStep' "$($a.Name): $($_.Exception.Message)") 'DarkYellow' }
            }
            # перечитуємо список: видалення без помилки ще не означає, що програми немає
            $left = @(Get-AppxPackage -ErrorAction SilentlyContinue | Where-Object { $found.Name -contains $_.Name -and $_.Name -notin $bad } | ForEach-Object { $_.Name } | Select-Object -Unique)
            if ($left.Count) { Log "Windows не видалила: $($left -join ', ')." 'DarkYellow' }
        }
    }

    'HIBER' = {
        $hib = Get-RegValue 'HKLM:\SYSTEM\CurrentControlSet\Control\Power' 'HibernateEnabled'
        Act ($hib -ne 0) {
            if ($hib -eq 1) { Add-Undo 'action' 'hibernate_on' '' '' '1' '0' }
            powercfg.exe /hibernate off
            if ($LASTEXITCODE -ne 0) { throw "Windows не вимкнула гібернацію (powercfg, код $LASTEXITCODE)." }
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
            # MediaType є лише у Get-PhysicalDisk; Get-Disk його не повертає
            $disk = Get-PhysicalDisk -ErrorAction Stop | Where-Object { $_.DeviceId -eq [string]$part.DiskNumber } | Select-Object -First 1
            $media = if ([string]$disk.MediaType -in 'SSD', 'HDD') { [string]$disk.MediaType } elseif ([string]$disk.BusType -eq 'NVMe') { 'SSD' } else { '' }
            if ($media -eq 'SSD') {
                Log "Оптимізація SSD $($env:SystemDrive): ReTrim..." 'Cyan'
                Optimize-Volume -DriveLetter $letter -ReTrim -ErrorAction Stop
            } elseif ($media -eq 'HDD') {
                Log "Оптимізація HDD $($env:SystemDrive): дефрагментація..." 'Cyan'
                Optimize-Volume -DriveLetter $letter -Defrag -ErrorAction Stop
            } else {
                Log "Тип носія не визначено: Windows сама вибере безпечну оптимізацію для $($env:SystemDrive)..." 'Cyan'
                Optimize-Volume -DriveLetter $letter -ErrorAction Stop
            }
            Log '  Оптимізацію диска завершено.'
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
            $reportPath = Join-Path $ReportDir ("ApexTune_PC_Report_{0}.txt" -f (Get-Date -Format 'yyyyMMdd_HHmmss'))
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
                'ApexTune — звіт конфігурації ПК', ('Дата: {0}' -f (Get-Date)), ('Windows: {0}' -f $script:WinLabel),
                ('CPU: {0}' -f $cpu.Name), ('RAM: {0} GB (використання на момент звіту: {1}%)' -f $ram, $ramUsed), ('CPU load на момент звіту: {0}%' -f $cpuLoad), ('GPU: {0}' -f ($gpu -join '; ')),
                ('Системний диск: вільно {0} GB' -f $(if ($sysDrive) {[math]::Round($sysDrive.Free/1GB,1)} else {'н/д'})),
                ('Материнська плата: {0} {1}' -f (Get-CimInstance Win32_BaseBoard -ErrorAction SilentlyContinue | Select-Object -First 1 -ExpandProperty Manufacturer), (Get-CimInstance Win32_BaseBoard -ErrorAction SilentlyContinue | Select-Object -First 1 -ExpandProperty Product)),
                '', 'Фізичні диски:'
            )
            $lines += @($disks | Format-Table -AutoSize | Out-String)
            $lines += @('', 'Мережеві адаптери:', (Get-NetAdapter -ErrorAction SilentlyContinue | Format-Table -AutoSize | Out-String))
            $lines | Out-File -LiteralPath $reportPath -Encoding UTF8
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
        $plan = Get-PowerPlans; $activeGuid = $plan.Active; $targetGuid = $plan.Target
        if (-not $plan.Known -or -not $activeGuid) { Set-Unsure 'Windows не повідомила, який план живлення діє.' }
        elseif (-not $targetGuid) { Set-NoUse 'На цьому ПК немає плану високої продуктивності.' }
        elseif ($activeGuid -ieq $targetGuid) { if (-not $script:Scan) { Log 'Вже активний план високої продуктивності.' 'DarkGray' } }
        else {
            Act $true {
                Add-Undo 'action' 'powerplan' '' '' $activeGuid $targetGuid
                powercfg.exe /setactive $targetGuid
                if ($LASTEXITCODE -ne 0) { throw "Не вдалося активувати план живлення (код $LASTEXITCODE)." }
                Log 'Активовано план високої продуктивності. Повернення попереднього плану доступне в «Історії змін».' 'Green'
            }
        }
    }
}
