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
    $script:LogPath   = Join-Path $LogDir "WinGeHi_log_$TS.txt"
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

