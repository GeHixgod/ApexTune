# Вбудовані програми, які можна видалити: пакет -> назва для вікна вибору
$BundledApps = [ordered]@{
    'Clipchamp.Clipchamp' = 'Clipchamp'; 'Microsoft.BingNews' = 'Новини'; 'Microsoft.BingWeather' = 'Погода'; 'Microsoft.BingSearch' = 'Пошук Bing'
    'Microsoft.MicrosoftSolitaireCollection' = 'Solitaire Collection'; 'Microsoft.WindowsFeedbackHub' = 'Центр відгуків'; 'Microsoft.GetHelp' = 'Технічна підтримка'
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

    'RP' = {
        Act $true {
            Set-Reg 'HKLM:\SOFTWARE\Microsoft\Windows NT\CurrentVersion\SystemRestore' 'SystemRestorePointCreationFrequency' 0 -NoUndo
            Enable-ComputerRestore -Drive "$env:SystemDrive" -ErrorAction SilentlyContinue
            Checkpoint-Computer -Description "Before ApexTune optimization" -RestorePointType MODIFY_SETTINGS -ErrorAction Stop -WarningAction SilentlyContinue -WarningVariable rpWarning
            # Windows не вважає помилкою пропуск точки, а лише попереджає
            if ($rpWarning) { throw "$rpWarning" }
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
        }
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

    'MAINT' = {
        Set-Reg 'HKLM:\SOFTWARE\Microsoft\Windows NT\CurrentVersion\Schedule\Maintenance' 'MaintenanceDisabled' 1
    }

    'NOUPDATE' = {
        $wu = 'HKLM:\SOFTWARE\Policies\Microsoft\Windows\WindowsUpdate'
        Set-Reg $wu 'DeferFeatureUpdates' 1
        Set-Reg $wu 'DeferFeatureUpdatesPeriodInDays' 365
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
        try { $st = Get-WindowsReservedStorageState -ErrorAction Stop } catch { }
        $state = if ($st -and $st.PSObject.Properties['ReservedStorageState']) {
            [string]$st.ReservedStorageState
        } else { '' }

        if ($state -notin 'Enabled', 'Disabled') {
            if (-not $script:Scan) {
                throw 'Не вдалося визначити фактичний стан Reserved Storage через Windows.'
            }
            # Unknown state must not be marked as applied during the GUI scan.
            $script:Pending++
            return
        }

        Act ($state -eq 'Enabled') {
            try { Set-WindowsReservedStorageState -State Disabled -ErrorAction Stop -WarningAction SilentlyContinue | Out-Null }
            catch {
                # 0x800f0975: сховище саме використовується, зазвичай оновленням Windows
                if ("$($_.Exception.Message) $($_.Exception.HResult.ToString('x8'))" -notmatch '800f0975') { throw }
                Log '  Reserved Storage зараз зайняте (найчастіше оновленням Windows). Завершіть оновлення, перезавантажте ПК і повторіть.' 'DarkYellow'
                return
            }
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
            foreach ($a in $found) {
                Log "  Видаляю: $($a.Name)..."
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
        $guids = @([regex]::Matches((powercfg.exe /list 2>$null | Out-String), '[0-9a-fA-F]{8}(-[0-9a-fA-F]{4}){3}-[0-9a-fA-F]{12}') | ForEach-Object { $_.Value })
        $planNames = @{}
        foreach ($g in $guids) { $planNames[$g] = [string](Get-RegValue "HKLM:\SYSTEM\CurrentControlSet\Control\Power\User\PowerSchemes\$g" 'FriendlyName') }
        $targetGuid = Find-PerformancePlan $guids $planNames
        if (-not $targetGuid) { if ($script:Scan) { $script:Pending++; return }; Log 'План високої продуктивності не знайдено; нічого не змінено.' 'DarkYellow' }
        elseif ($activeGuid -and $activeGuid -ieq $targetGuid) { if (-not $script:Scan) { Log 'Вже активний план високої продуктивності.' 'DarkGray' } }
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
            if (Get-Command Delete-DeliveryOptimizationCache -ErrorAction SilentlyContinue) {
                try {
                    Log 'Очищення кешу Delivery Optimization...' 'Cyan'
                    Delete-DeliveryOptimizationCache -Force -ErrorAction Stop | Out-Null
                    Log 'Кеш Delivery Optimization очищено.' 'Green'
                } catch {
                    Log ("Не вдалося очистити кеш Delivery Optimization: {0}" -f $_.Exception.Message) 'DarkYellow'
                }
            }
            Log 'Кеш шейдерів буде створено повторно під час наступного запуску ігор; перший запуск може бути довшим.' 'Gray'
            Log 'Файли, які використовуються системою або програмами, пропущено.' 'Green'
        }
    }

}

