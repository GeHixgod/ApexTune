# Видалення й повернення Microsoft Edge. WebView2 не чіпаємо ніколи: без нього не відкриваються інші програми.

function Get-EdgeRoots { @(${env:ProgramFiles(x86)}, $env:ProgramFiles | Where-Object { $_ } | Select-Object -Unique) }
function Get-EdgeDataDir { Join-Path $env:LOCALAPPDATA 'Microsoft\Edge\User Data' }
function Get-OldEdgeDir { Join-Path $env:SystemRoot 'SystemApps\Microsoft.MicrosoftEdge_8wekyb3d8bbwe' }

function Test-EdgeInstalled {
    foreach ($r in Get-EdgeRoots) { if (Test-Path -LiteralPath "$r\Microsoft\Edge\Application\msedge.exe") { return $true } }
    return $false
}

function Test-WebView2 {
    foreach ($r in Get-EdgeRoots) { if (Test-Path -Path "$r\Microsoft\EdgeWebView\Application\*\msedgewebview2.exe") { return $true } }
    return $false
}

# Інші браузери, які зареєстровано у Windows
function Get-OtherBrowsers {
    $keys = 'HKLM:\SOFTWARE\Clients\StartMenuInternet', 'HKLM:\SOFTWARE\WOW6432Node\Clients\StartMenuInternet', 'HKCU:\Software\Clients\StartMenuInternet'
    @(Get-ChildItem -LiteralPath $keys -ErrorAction SilentlyContinue | ForEach-Object { $_.PSChildName } | Where-Object { $_ -notmatch '^(Microsoft Edge|IEXPLORE)' } | Select-Object -Unique)
}

# Деінсталятор найновішої встановленої версії
function Get-EdgeSetup {
    $found = foreach ($r in Get-EdgeRoots) {
        foreach ($d in @(Get-ChildItem -LiteralPath "$r\Microsoft\Edge\Application" -Directory -ErrorAction SilentlyContinue)) {
            $file = Join-Path $d.FullName 'Installer\setup.exe'; $version = $d.Name -as [version]
            if ($version -and (Test-Path -LiteralPath $file)) { [pscustomobject]@{ File = $file; Version = $version } }
        }
    }
    return [string]($found | Sort-Object Version -Descending | Select-Object -First 1).File
}

# $false: деінсталятор не завершився вчасно
function Start-EdgeSetup([string]$File) {
    $p = Start-Process -FilePath $File -PassThru -WindowStyle Hidden -ArgumentList '--uninstall --system-level --force-uninstall' -ErrorAction Stop
    $null = $p.Handle
    # без -Wait: воно чекало б і на браузер, який деінсталятор може відкрити наприкінці
    return $p.WaitForExit(300000)
}

function Remove-Edge([bool]$WithData) {
    $setup = Get-EdgeSetup
    if (-not $setup) { throw 'Не знайдено деінсталятор Edge. Оновіть Edge і спробуйте ще раз.' }
    $view = Test-WebView2
    Stop-Process -Name msedge -Force -ErrorAction SilentlyContinue
    # Деінсталятор погоджується працювати, лише коли бачить файл старого Edge. Порожній файл створюємо на час видалення.
    # Спосіб узято з WinUtil (MIT): https://github.com/ChrisTitusTech/winutil
    $old = Get-OldEdgeDir; $file = Join-Path $old 'MicrosoftEdge.exe'
    $madeDir = -not (Test-Path -LiteralPath $old); $madeFile = -not (Test-Path -LiteralPath $file)
    $ended = $false
    try {
        if ($madeDir) { $null = New-Item -ItemType Directory -Path $old -Force -ErrorAction Stop }
        if ($madeFile) { [IO.File]::WriteAllText($file, '') }
        Log '  Видаляю Edge. Це може тривати кілька хвилин...'
        $ended = Start-EdgeSetup $setup
        for ($n = 0; $ended -and $n -lt 20 -and (Test-EdgeInstalled); $n++) { Start-Sleep -Seconds 1 }
    } finally {
        if ($madeFile) { Remove-Item -LiteralPath $file -Force -ErrorAction SilentlyContinue }
        if ($madeDir) { try { [IO.Directory]::Delete($old, $false) } catch { } }
    }
    if ($view -and -not (Test-WebView2)) { Log 'WebView2 зник разом з Edge. Без нього можуть не відкриватися інші програми: встановіть «WebView2 Runtime» із сайту Microsoft.' 'Red' }
    # дані чіпаємо лише тоді, коли самого Edge справді вже немає
    if (Test-EdgeInstalled) {
        Log $(if ($ended) { 'Windows не дала видалити Edge. Його дані не змінено.' } else { 'Деінсталятор Edge не завершився за 5 хвилин. Дані Edge не змінено.' }) 'Red'
        return
    }
    $data = Get-EdgeDataDir; $note = 'Edge видалено.'
    if (Test-Path -LiteralPath $data) {
        if (-not $WithData) { $note += " Його дані лишилися в папці $data." }
        elseif ((Get-Item -LiteralPath $data -Force).Attributes -band [IO.FileAttributes]::ReparsePoint) { Log "Папка даних Edge веде в інше місце, тому її не видалено: $data" 'DarkYellow' }
        else {
            # rd не заходить у папки, на які ведуть посилання
            & cmd.exe /d /c "rd /s /q `"$data`"" 2>&1 | Out-Null
            if (Test-Path -LiteralPath $data) { Log "Edge видалено, але частина його даних лишилася: $data" 'DarkYellow' } else { $note = 'Edge видалено разом із даними.' }
        }
    }
    if ($view -and (Test-WebView2)) { $note += ' WebView2 на місці.' }
    $script:StepInfo = $note
    Log "  $note" 'Green'
}

# Повертає Edge: через winget, а без нього інсталятором із сервера Microsoft
function Install-Edge {
    $script:LogPath = Join-Path $LogDir "ApexTune_apps_$(Get-Date -Format 'yyyyMMdd_HHmmss').txt"
    $title = 'Повернення Microsoft Edge'
    [Console]::Out.WriteLine("##P|0|1|RUN|$title"); [Console]::Out.Flush()
    Start-Step
    Log "> $title" 'Cyan'
    try {
        if (-not (Test-EdgeInstalled)) {
            $winget = Get-WingetPath
            if ($winget) {
                & $winget install --id Microsoft.Edge -e --source winget --silent --accept-source-agreements --accept-package-agreements | Out-Host
                if (-not (Test-EdgeInstalled)) { Log "  winget не встановив Edge (код $LASTEXITCODE). Завантажую інсталятор із сервера Microsoft." }
            }
        }
        if (-not (Test-EdgeInstalled)) {
            $file = Get-OfficialSetupFile 'MicrosoftEdgeSetup.exe' 'https://go.microsoft.com/fwlink/?linkid=2108834&Channel=Stable&language=en'
            if ($file) {
                $p = Start-Process -FilePath $file -PassThru -ArgumentList '/silent /install' -ErrorAction Stop
                $null = $p.Handle; $null = $p.WaitForExit(600000)
                for ($n = 0; $n -lt 60 -and -not (Test-EdgeInstalled); $n++) { Start-Sleep -Seconds 2 }
            }
        }
        if (Test-EdgeInstalled) { $script:StepInfo = 'Edge знову встановлено.'; Log "  $script:StepInfo" 'Green' }
        else { Log 'Встановити Edge не вдалося. Перевірте інтернет і повторіть або знайдіть «Microsoft Edge» у Microsoft Store.' 'Red' }
    } catch { Log "Встановити Edge не вдалося: $($_.Exception.Message)" 'Red' }
    $null = Complete-Step 'EDGEBACK' $title
    [Console]::Out.WriteLine("##P|1|1|DONE|$title"); [Console]::Out.Flush()
}

# Вікно перед видаленням. Повертає @{ Data = $true/$false } або $null, якщо передумали
function Show-EdgeDialog {
    $w = New-AppDialog 'Видалити Microsoft Edge?' 'Зникне лише сам браузер. WebView2 лишиться: він потрібен іншим програмам. Велике оновлення Windows може встановити Edge знову, тоді ApexTune про це скаже.' 600
    if (-not @(Get-OtherBrowsers).Count) { Add-DialogText $w '⚠ Іншого браузера на цьому ПК не знайдено. Спершу встановіть його у «Програмах», інакше сайти не відкриватимуться.' $Theme.Warn 14 '0,0,0,12' }
    $c = New-Object Windows.Controls.CheckBox
    $c.Style = $w.FindResource('PlainCheck'); $c.IsChecked = $false; $c.Uid = 'EdgeData'
    $in = New-Object Windows.Controls.StackPanel
    [void]$in.Children.Add((New-DialogText 'Видалити й дані Edge' $Theme.Text 14))
    [void]$in.Children.Add((New-DialogText 'Закладки, паролі, історія, розширення та кеш у вашому обліковому записі Windows.' $Theme.Soft 13 '0,2,0,0'))
    [void]$in.Children.Add((New-DialogText '✕ Повернути їх не можна. Лишиться тільки те, що синхронізовано з обліковим записом Microsoft.' $Theme.Bad 13 '0,4,0,0'))
    $c.Content = $in
    [Windows.Automation.AutomationProperties]::SetName($c, 'Видалити й дані Edge. Повернути їх не можна.')
    [void]$w.FindName('Body').Children.Add($c)
    Add-DialogText $w 'Без цієї галочки дані лишаться на диску й знову з''являться, якщо повернути Edge.' $Theme.Muted 13 '0,10,0,0'
    Add-DialogButton $w 'Скасувати' '' -Cancel
    Add-DialogButton $w 'Далі' 'ok' -Primary
    [void]$w.ShowDialog()
    if ($w.Tag -ne 'ok') { return $null }
    return @{ Data = [bool]$c.IsChecked }
}
