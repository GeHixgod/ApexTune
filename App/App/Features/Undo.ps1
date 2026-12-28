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
    foreach ($journal in @(Get-UndoJournals)) {
        $rows = @(Import-Csv -LiteralPath $journal -Encoding UTF8)
        $done = @()
        for ($n = $rows.Count - 1; $n -ge 0; $n--) {
            $r = $rows[$n]
            if (-not $r.Item -or (Get-ItemKey $r) -notin $Keys) { continue }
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

