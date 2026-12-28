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
    if (-not $script:GuiSel -or @($script:GuiSel).Count -eq 0) {
        return
    }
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

    Do-Step 'RP'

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
