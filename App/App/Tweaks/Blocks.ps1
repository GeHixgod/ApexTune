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
        $smb1 = Get-FeatureState 'SMB1Protocol'
        Act ($smb1 -eq 'Enabled') {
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
        if ($script:Scan) {
            $v = Get-RegValue 'HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\ReserveManager' 'ShippedWithReserves'
            if ($null -ne $v) { Act ($v -eq 1) {}; return }
        }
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
        # під час перевірки читаємо реєстр замість повільного DISM
        if ($script:Scan) {
            $staged = @(Get-ChildItem 'HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Appx\AppxAllUserStore\Applications' -ErrorAction SilentlyContinue |
                Where-Object { $names -contains ($_.PSChildName -split '_')[0] })
            Act (($found.Count + $staged.Count) -gt 0) {}
            return
        }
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
            $reportPath = Join-Path $ReportDir ("WinGeHi_PC_Report_{0}.txt" -f (Get-Date -Format 'yyyyMMdd_HHmmss'))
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

