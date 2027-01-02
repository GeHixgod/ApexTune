# Подробиці твіку: які саме значення він змінює, що є зараз і що було до ApexTune.
# Нічого не застосовує: Set-Reg, Disable-Svc і Disable-Task у режимі Trace лише записують свої параметри.

function Add-Trace([string]$Type, [string]$Target, [string]$Name = '', [string]$Kind = '', [string]$New = '') {
    $script:Trace += @([pscustomobject]@{ Type = $Type; Target = $Target; Name = $Name; Kind = $Kind; New = $New })
}

# Ці пункти змінюють щось, лише коли це потрібно на конкретному ПК, тому описуємо їх окремо
$TraceSpecial = @{
    CTX        = { Add-Trace 'regkey' 'HKCU:\Software\Classes\CLSID\{86ca1aa0-34aa-4e8b-a509-50c905bae2a2}' '' '' '<present>' }
    GM_MODE    = { Add-Trace 'reg' 'HKCU:\Software\Microsoft\GameBar' 'AutoGameModeEnabled' 'DWord' '1' }
    GM_HAGS    = { Add-Trace 'reg' 'HKLM:\SYSTEM\CurrentControlSet\Control\GraphicsDrivers' 'HwSchMode' 'DWord' '2' }
    GM_WINDOW  = { $dx = 'HKCU:\Software\Microsoft\DirectX\UserGpuPreferences'; Add-Trace 'reg' $dx 'DirectXUserGlobalSettings' 'String' (Get-WindowedGamesValue ([string](Get-RegValue $dx 'DirectXUserGlobalSettings'))) }
    ES_MEMCOMP = { Add-Trace 'action' 'mmagent_on' '' '' 'False' }
    HIBER      = { Add-Trace 'action' 'hibernate_on' '' '' '0' }
    POWERPLAN  = { $plan = Get-PowerPlans; Add-Trace 'action' 'powerplan' '' '' $(if ($plan.Target) { $plan.Target } else { '<unknown>' }) }
    PW_WAKE    = { foreach ($p in @(Get-PlanIds)) { Add-Trace 'action' 'waketimer' $p '' '0,0' } }
    RSTORAGE   = { Add-Trace 'action' 'rstorage_on' '' '' 'Disabled' }
    HD_SMB1    = { Add-Trace 'action' 'smb1_on' '' '' 'Disabled'; Add-Trace 'action' 'smb1srv_on' '' '' 'False' }
    HD_FIREWALL = { foreach ($p in 'Domain', 'Private', 'Public') { Add-Trace 'action' 'firewall' $p '' 'True,Block' } }
    DF_SAMPLES = { Add-Trace 'action' 'mp_samples' '' '' '2' }
    DF_CLOUD   = { Add-Trace 'action' 'mp_cloud' '' '' '0' }
    PR_RECALL  = {
        Add-Trace 'action' 'recall_on' '' '' 'Disabled'
        $k = 'HKLM:\SOFTWARE\Policies\Microsoft\Windows\WindowsAI'
        Add-Trace 'reg' $k 'DisableAIDataAnalysis' 'DWord' '1'; Add-Trace 'reg' $k 'AllowRecallEnablement' 'DWord' '0'
    }
}
# разові дії: таблиці значень для них немає
$TraceNone = 'TRIM', 'DNSFLUSH', 'SYSREPAIR', 'PCREPORT', 'NETTEST', 'APPS', 'ONEDRIVE', 'EDGEOFF', 'AI_CORE'

# Рядки: Data (що змінюється), Now, New ('' коли твік цього вже не ставить), Old ('' коли попереднє значення невідоме)
function Get-TweakDetails([string]$Key, $Runs) {
    $script:Trace = @(); $rows = [ordered]@{}
    if ($Key -notin $TraceNone) {
        $script:Tracing = $true; $script:Scan = $true
        try { $null = & $(if ($TraceSpecial.ContainsKey($Key)) { $TraceSpecial[$Key] } else { $Blocks[$Key] }) } catch { }
        finally { $script:Tracing = $false; $script:Scan = $false }
    }
    foreach ($t in $script:Trace) { $rows["$($t.Type)|$($t.Target)|$($t.Name)".ToLowerInvariant()] = @{ Data = $t; New = $t.New; Old = '' } }
    # запуски йдуть від новіших до старіших: останнім лишається найдавніше значення
    foreach ($run in @($Runs)) {
        if (-not $run) { continue }
        for ($n = $run.Rows.Count - 1; $n -ge 0; $n--) {
            $r = $run.Rows[$n]
            if ($r.Key -ne $Key -or -not (Test-UndoRow $run $r)) { continue }
            if (-not $rows.Contains($r.Id)) { $rows[$r.Id] = @{ Data = $r.Data; New = ''; Old = '' } }
            $rows[$r.Id].Old = Get-UndoOld $r.Data
        }
    }
    foreach ($row in $rows.Values) { $row.Now = Get-UndoNow $row.Data; [pscustomobject]$row }
}

# Де саме лежить значення, у звичному для редактора реєстру вигляді
function Get-DetailPlace($Data) {
    switch ($Data.Type) {
        { $_ -in 'reg', 'regkey' } { return ($Data.Target -replace '^Registry::', '' -replace '^(HK\w+):', '$1') }
        'task' { return "$($Data.Target)$($Data.Name)" }
    }
    return ''
}
