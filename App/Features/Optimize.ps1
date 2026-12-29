function Test-Applied([string]$Key) {
    # Windows Security may turn Memory Integrity off manually and remove the
    # Enabled value. In that case, verify the actual Device Guard HVCI state.
    if ($Key -eq 'COREISO') {
        $hvciPath = 'HKLM:\SYSTEM\CurrentControlSet\Control\DeviceGuard\Scenarios\HypervisorEnforcedCodeIntegrity'
        $hvciEnabled = Get-RegValue $hvciPath 'Enabled'
        if ($null -ne $hvciEnabled) { return ([int]$hvciEnabled -eq 0) }
        try {
            $dg = Get-CimInstance -Namespace 'root\Microsoft\Windows\DeviceGuard' -ClassName Win32_DeviceGuard -ErrorAction Stop
            $configured = @($dg.SecurityServicesConfigured) -contains 2
            $running = @($dg.SecurityServicesRunning) -contains 2
            return (-not $configured -and -not $running)
        } catch {
            try {
                $dg = Get-WmiObject -Namespace 'root\Microsoft\Windows\DeviceGuard' -Class Win32_DeviceGuard -ErrorAction Stop
                $configured = @($dg.SecurityServicesConfigured) -contains 2
                $running = @($dg.SecurityServicesRunning) -contains 2
                return (-not $configured -and -not $running)
            } catch {
                # If Windows cannot report Device Guard state, use the normal
                # registry-based scan rather than guessing that it is disabled.
            }
        }
    }
    $script:Scan = $true; $script:Pending = 0
    try { $null = & $Blocks[$Key] } catch { $script:Pending++ }
    $script:Scan = $false
    return ($script:Pending -eq 0)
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
    $script:LastState = Complete-Step $Key (Tr "q_$Key")
    $script:Num++
    [Console]::Out.WriteLine("##P|$($script:Num)|$($script:Total)|DONE|$(Tr "q_$Key")"); [Console]::Out.Flush()
}

# ---------------------------------------------------------------------
#  ОПТИМІЗАЦІЯ
# ---------------------------------------------------------------------
function Invoke-Optimize {
    $script:RunDone = $false
    if (-not $script:GuiSel -or @($script:GuiSel).Count -eq 0) {
        return
    }
    $TS = Get-Date -Format "yyyyMMdd_HHmmss"
    $script:LogPath   = Join-Path $LogDir "ApexTune_log_$TS.txt"
    $BackupDir        = Join-Path $BackupRoot "Backup_$TS"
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
    foreach ($i in $Items) { $script:T[$i.K] = [int]($i.K -in $script:GuiSel -and -not $Applied[$i.K]) }
    foreach ($i in $Items) { if ($i.K -in $script:GuiSel -and $Applied[$i.K]) { Add-Result $i.K $i.Q 'skip' } }
    $hasChanges = @($script:T.Values | Where-Object { $_ -eq 1 }).Count -gt 0
    if (-not $hasChanges) { Log 'Усе вибране вже застосовано.'; return }
    # Точка відновлення створюється автоматично перед будь-якими змінами
    # (повтор невдалих кроків іде одразу після запуску, де точка вже є)
    if ($script:T['RP'] -ne 1 -and -not $script:IsRetry) { $script:T['RP'] = 1 }
    $script:Total = @($script:T.Values | Where-Object { $_ -eq 1 }).Count
    $script:Num = 0

    Clear-Host
    Log (Tr 'startLog' 'GUI (UA)') 'Yellow'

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
            PendingSelection = @($script:GuiSel | Sort-Object)
        }
        $autoBackup | ConvertTo-Json -Depth 4 | Set-Content -LiteralPath $autoBackupPath -Encoding UTF8
        Log "Автобекап налаштувань збережено: $autoBackupPath" 'DarkGray'
    } catch {
        Log ("Не вдалося зберегти автобекап налаштувань: {0}" -f $_.Exception.Message) 'DarkYellow'
    }

    $script:LastState = ''
    Do-Step 'RP'
    if ($script:T['RP'] -eq 1 -and $script:LastState -eq 'fail') {
        if (-not (Ask-YN "Точку відновлення створити не вдалося, тому повернути всю систему до поточного стану не вийде.`n`nПродовжити без неї? Журнал відкату для окремих пунктів усе одно буде.")) {
            Log 'Зупинено: точку відновлення не створено, зміни не застосовано.' 'DarkYellow'
            $script:Cancelled = $true
        }
    }

    Log "> $(Tr 'sBackup')" 'Cyan'
    reg export "HKCU\Control Panel\Mouse"    "$BackupDir\Mouse.reg"      /y >$null 2>&1
    reg export "HKCU\Control Panel\Keyboard" "$BackupDir\Keyboard.reg"   /y >$null 2>&1
    reg export "HKCU\Control Panel\Desktop"  "$BackupDir\Desktop.reg"    /y >$null 2>&1
    reg export "HKCU\Software\Microsoft\Windows\CurrentVersion\Start" "$BackupDir\Start.reg" /y >$null 2>&1
    reg export "HKLM\SYSTEM\CurrentControlSet\Control\DeviceGuard" "$BackupDir\DeviceGuard.reg" /y >$null 2>&1
    bcdedit /export "$BackupDir\bcd.bak" >$null 2>&1

    # Виконуються лише обрані користувачем кроки
    foreach ($i in $Items) { if ($i.K -notin 'RP', 'CLEAN') { Do-Step $i.K } }
    Do-Step 'CLEAN'

    if ($script:Cancelled) {
        $did = @($script:Results | ForEach-Object { $_.Id })
        foreach ($i in $Items) { if ($script:T[$i.K] -eq 1 -and $i.K -notin $did) { Add-Result $i.K $i.Q 'cancel' } }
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
