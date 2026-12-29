# Фоновий процес, який виконує дії. Хід роботи показує головне вікно (Gui.ps1)
function Invoke-Job([string]$File) {
    $job = Import-Clixml -LiteralPath $File
    $script:Ctl = $File
    # смуги прогресу командлетів засмічують stderr прихованого процесу
    $global:ProgressPreference = 'SilentlyContinue'
    # Процес прихований, тому власних вікон не показує: їх не видно, і завдання
    # зависало б на невидимому запиті. Усі запитання показує головне вікно ApexTune,
    # а відповідь повертається файлом поруч із файлом завдання.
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
            # головне вікно закрилося аварійно: відповіді вже не буде
            if ($job.GuiPid -and -not (Get-Process -Id $job.GuiPid -ErrorAction SilentlyContinue)) { return $refuse }
            Start-Sleep -Milliseconds 200
        }
        $answer = ([string](Get-Content -LiteralPath $response -Raw -ErrorAction SilentlyContinue)).Trim()
        Remove-Item -LiteralPath $response -Force -ErrorAction SilentlyContinue
        if ($answer) { return $answer }
        return $refuse
    }
    function Ask-YN([string]$Text) { (Show-Msg $Text 'ApexTune' 'YesNo' 'Question') -eq 'Yes' }
    # консолі немає, тому текстовий запит тут завис би назавжди
    function Read-Host([string]$Prompt) { throw "Фонове завдання не може поставити текстовий запит: $Prompt" }
    function Clear-Host { }
    switch ($job.Action) {
        'setup'     { Invoke-Setup ([string[]]$job.Setup) }
        'install'   { Install-Apps ([string[]]$job.Install) }
        'update'    { Install-Apps ([string[]]$job.Install) -Update }
        'updateall' { Update-AllApps }
        'appstatus' {
            Get-AppStatus | ConvertTo-Json -Depth 4 | Set-Content -LiteralPath "$File.json" -Encoding UTF8
        }
        'uninstall' {
            if (-not (Wait-JobControl)) { return }
            $label = "Видалення: $($job.Uninstall.DisplayName)"
            [Console]::Out.WriteLine("##P|0|1|RUN|$label"); [Console]::Out.Flush()
            Uninstall-App $job.Uninstall
            [Console]::Out.WriteLine("##P|1|1|DONE|$label"); [Console]::Out.Flush()
        }
        'cleanup'   { Remove-Leftovers $job.App @($job.Leftovers) }
        'restore'   { Invoke-Restore $job.Backup }
        'revert'    { Invoke-Revert ([string[]]$job.Revert) }
        'apply' {
            $script:GuiSel = @($job.Sel | Where-Object { $_ })
            $script:AppsPick = @($job.Apps | Where-Object { $_ })
            $script:IsRetry = [bool]$job.Retry
            if ($job.Revert) { Invoke-Revert ([string[]]$job.Revert) }
            if ($script:GuiSel) { Invoke-Optimize }
        }
    }
    if ($script:Results) {
        $json = ConvertTo-Json -InputObject @($script:Results) -Compress
        [Console]::Out.WriteLine("##R|$([Convert]::ToBase64String([Text.Encoding]::UTF8.GetBytes($json)))"); [Console]::Out.Flush()
    }
}
