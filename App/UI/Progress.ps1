# Фоновий процес, який виконує дії. Хід роботи показує головне вікно (Gui.ps1)
function Invoke-Job([string]$File) {
    $job = Import-Clixml -LiteralPath $File
    $script:Ctl = $File
    # смуги прогресу командлетів засмічують stderr прихованого процесу
    $global:ProgressPreference = 'SilentlyContinue'
    # Процес прихований, тому власних вікон не показує: їх не видно, і завдання
    # зависало б на невидимому запиті. Усі запитання показує головне вікно ApexTune,
    # а відповідь повертається файлом поруч із файлом завдання.
    # завдання, яке нічого не змінює, іншим не заважає
    if ($job.Action -ne 'appstatus' -and -not (Enter-Job $File ([string]$job.Action))) {
        Log 'Інша робота ApexTune ще триває, тому цю не розпочато. Дочекайтеся її завершення й спробуйте знову.' 'Red'
        return
    }
    # головне вікно могло закритися аварійно. Відкрите замість нього лишає свій номер поруч із файлом завдання
    function Test-GuiAlive {
        $gui = $job.GuiPid
        try { if ([IO.File]::Exists("$File.gui")) { $gui = [int][IO.File]::ReadAllText("$File.gui") } } catch { }
        return -not $gui -or [bool](Get-Process -Id $gui -ErrorAction SilentlyContinue)
    }
    function Show-Msg {
        param([string]$Text, [string]$Title = 'ApexTune', [string]$Buttons = 'OK', [string]$Icon = 'Information')
        $refuse = if ($Buttons -eq 'OK') { 'OK' } else { 'No' }
        if (Test-Path -LiteralPath "$File.cancel") { return $refuse }
        $id = [guid]::NewGuid().ToString('N')
        $response = "$File.$id.response"
        $json = @{ Text = $Text; Title = $Title; Buttons = $Buttons; Icon = $Icon } | ConvertTo-Json -Compress
        $data = [Convert]::ToBase64String([Text.Encoding]::UTF8.GetBytes($json))
        [Console]::Out.WriteLine("##Q|ASK|$id|$data"); [Console]::Out.Flush()
        while (-not (Test-Path -LiteralPath $response)) {
            if (Test-Path -LiteralPath "$File.cancel") { return $refuse }
            # відповіді вже не буде
            if (-not (Test-GuiAlive)) { return $refuse }
            Start-Sleep -Milliseconds 200
        }
        $answer = ([string](Get-Content -LiteralPath $response -Raw -ErrorAction SilentlyContinue)).Trim()
        Remove-Item -LiteralPath $response -Force -ErrorAction SilentlyContinue
        if ($answer) { return $answer }
        return $refuse
    }
    # навмисно замінює Ask-YN із Common.ps1: консолі тут немає, тому питаємо через вікно
    function Ask-YN([string]$Text) { (Show-Msg $Text 'ApexTune' 'YesNo' 'Question') -eq 'Yes' }
    # консолі немає, тому текстовий запит тут завис би назавжди
    function Read-Host([string]$Prompt) { throw "Фонове завдання не може поставити текстовий запит: $Prompt" }
    function Clear-Host { }
    try { switch ($job.Action) {
        'setup'     { Invoke-Setup ([string[]]$job.Setup) }
        'install'   { Install-Apps ([string[]]$job.Install) }
        'update'    { Install-Apps ([string[]]$job.Install) -Update }
        'updateall' { Update-AllApps }
        'appstatus' {
            Get-AppStatus | ConvertTo-Json -Depth 4 | Set-Content -LiteralPath "$File.json" -Encoding UTF8
        }
        'uninstall' { Uninstall-Apps @($job.Uninstall) }
        'cleanup'   { Remove-AllLeftovers @($job.Batch) }
        'driversave' { Save-Drivers $job.Folder }
        'driverload' { Restore-Drivers $job.Folder }
        'edgeback'  { Install-Edge }
        'fixupdate' { Repair-WindowsUpdate }
        'clean'     { Invoke-Clean ([string[]]$job.Clean) }
        'winsxs'    { Invoke-ComponentCleanup }
        'undo'      { Invoke-Undo @($job.Undo) }
        'revert'    { Invoke-Revert ([string[]]$job.Revert) }
        'apply' {
            $script:GuiSel = @($job.Sel | Where-Object { $_ })
            $script:AppsPick = @($job.Apps | Where-Object { $_ })
            $script:EdgeData = [bool]$job.EdgeData
            $script:Picks = Read-Picks $job.Picks
            # чого немає в таблиці, те перевіримо самі. Відкочене в цьому ж завданні вже має інший стан
            $script:Known = @{}
            if ($job.Known) { foreach ($k in $job.Known.Keys) { if ($k -notin $script:GuiSel -and $k -notin $job.Revert) { $script:Known[$k] = [string]$job.Known[$k] } } }
            if ($job.Point -and -not (Invoke-RestorePoint (@($script:GuiSel).Count + @($job.Revert | Where-Object { $_ }).Count))) {
                foreach ($i in $Items) {
                    if ($i.K -in $script:GuiSel) { Add-Result $i.K $i.Q 'cancel' }
                    elseif ($i.K -in $job.Revert) { Add-Result $i.K $i.Q 'backcancel' }
                }
                break
            }
            if ($job.Revert) { Invoke-Revert ([string[]]$job.Revert) }
            if ($script:GuiSel) { Invoke-Optimize }
        }
    } } finally { Exit-Job }
    if ($script:Results) {
        $json = ConvertTo-Json -InputObject @($script:Results) -Compress
        [Console]::Out.WriteLine("##R|$([Convert]::ToBase64String([Text.Encoding]::UTF8.GetBytes($json)))"); [Console]::Out.Flush()
    }
}
