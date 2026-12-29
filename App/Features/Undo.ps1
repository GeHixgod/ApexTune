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
        ForEach-Object { Get-ItemKey $_ } | Where-Object { $_ } | Select-Object -Unique
}

# Undo only the chosen tweaks: newest changes first, so the oldest value wins
function Invoke-Revert([string[]]$Keys) {
    $script:LogPath = Join-Path $LogDir "ApexTune_revert_$(Get-Date -Format 'yyyyMMdd_HHmmss').txt"
    $journals = @(Get-UndoJournals)
    $total = @($journals | ForEach-Object { Import-Csv -LiteralPath $_ -Encoding UTF8 } | Where-Object { $_.Item -and (Get-ItemKey $_) -in $Keys }).Count
    $step = 0; $failed = 0
    foreach ($journal in $journals) {
        $rows = @(Import-Csv -LiteralPath $journal -Encoding UTF8)
        $done = @()
        for ($n = $rows.Count - 1; $n -ge 0; $n--) {
            if (-not (Wait-JobControl)) { break }
            $r = $rows[$n]
            if (-not $r.Item -or (Get-ItemKey $r) -notin $Keys) { continue }
            $label = Tr "q_$(Get-ItemKey $r)"
            [Console]::Out.WriteLine("##P|$step|$total|RUN|$label"); [Console]::Out.Flush()
            try { Invoke-UndoRow $r; $done += $n }
            catch { $failed++; Log (Tr 'uWarn' $r.Type $r.Target $r.Name ($_.Exception.Message)) 'DarkYellow' }
            $step++
            [Console]::Out.WriteLine("##P|$step|$total|DONE|$label"); [Console]::Out.Flush()
        }
        if ($done.Count -eq 0) { continue }
        # reverted entries leave the journal
        $left = @(for ($n = 0; $n -lt $rows.Count; $n++) { if ($n -notin $done) { $rows[$n] } })
        if ($left) { $left | Export-Csv -LiteralPath $journal -NoTypeInformation -Encoding UTF8 }
        else { Remove-Item -LiteralPath $journal -Force }
    }
    if ($script:Ctl -and (Test-Path -LiteralPath "$($script:Ctl).cancel")) { Log "Відкат скасовано: повернуто $($step - $failed) з $total записів." 'DarkYellow'; return }
    if ($failed) { Log "Відкат завершено, не вдалося повернути записів: $failed. Вони лишилися в журналі." 'DarkYellow' }
    else { Log 'Вибрані твіки відкочено. Перезавантажте ПК.' 'Green' }
    $script:RunDone = $true
}

# ---------------------------------------------------------------------
#  ВІДНОВЛЕННЯ (ВІДКАТ)
# ---------------------------------------------------------------------
function Invoke-Restore([string]$Folder) {
    $script:RunDone = $false
    $script:LogPath = Join-Path $LogDir "ApexTune_restore_$(Get-Date -Format 'yyyyMMdd_HHmmss').txt"
    $folders = @(Get-ChildItem -Path $SearchDirs -Directory -Filter 'Backup_*' -ErrorAction SilentlyContinue |
                 Where-Object { Test-Path (Join-Path $_.FullName 'undo.csv') } |
                 Sort-Object Name -Descending)
    if ($folders.Count -eq 0) {
        Log (Tr 'noBackups' ($SearchDirs -join ', ')) 'Red'
        return
    }

    # з вікна програми копію вже вибрано: у фоновому процесі нічого не питаємо
    if ($Folder) { $Dir = $Folder }
    else {
    Log (Tr 'avail') 'Yellow'
    for ($k = 0; $k -lt $folders.Count; $k++) { Log ("  [{0}] {1}" -f ($k + 1), $folders[$k].FullName) }
    $sel = Read-Host (Tr 'whichUndo')
    $idx = 0
    if ($sel -match '^\d+$' -and [int]$sel -ge 1 -and [int]$sel -le $folders.Count) { $idx = [int]$sel - 1 }
    $Dir = $folders[$idx].FullName
    }

    $rows = @(Import-Csv -Path (Join-Path $Dir 'undo.csv') -Encoding UTF8)
    [array]::Reverse($rows)
    Log (Tr 'undoing' $rows.Count $Dir) 'Cyan'
    $total = $rows.Count; $done = 0
    foreach ($r in $rows) {
        if (-not (Wait-JobControl)) { break }
        $label = if ($r.Item) { Tr "q_$($r.Item)" } else { "$($r.Type): $($r.Target)" }
        [Console]::Out.WriteLine("##P|$done|$total|RUN|$label"); [Console]::Out.Flush()
        try { Invoke-UndoRow $r }
        catch { Log (Tr 'uWarn' $r.Type $r.Target $r.Name ($_.Exception.Message)) 'DarkYellow' }
        $done++
        [Console]::Out.WriteLine("##P|$done|$total|DONE|$label"); [Console]::Out.Flush()
    }

    if ($script:Ctl -and (Test-Path -LiteralPath "$($script:Ctl).cancel")) { Log "Відкат скасовано: оброблено $done з $total записів." 'DarkYellow'; return }
    Log (Tr 'undoDone') 'Green'
    Log (Tr 'undoNot') 'Gray'
    Log (Tr 'undoFiles' $Dir) 'Gray'
    $script:RunDone = $true
}

