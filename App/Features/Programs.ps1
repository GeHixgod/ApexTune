# ApexTune 2026.12.3: вкладки «Програми» та «Видалення»
$script:AppList = @(Import-Csv -LiteralPath (Join-Path $Root 'App\Catalog\apps.csv') -Encoding UTF8)

# Значок 28x28; поки картинки немає, видно першу літеру
function New-IconTile([string]$Name, $Source) {
    $grid = New-Object Windows.Controls.Grid
    $grid.Width = 28; $grid.Height = 28; $grid.Margin = '0,0,10,0'
    $letter = New-Object Windows.Controls.TextBlock
    $letter.Text = $Name.Substring(0, 1).ToUpper(); $letter.FontWeight = 'Bold'; $letter.FontSize = 18
    $letter.HorizontalAlignment = 'Center'; $letter.VerticalAlignment = 'Center'
    [void]$grid.Children.Add($letter)
    if ($Source) {
        $img = New-Object Windows.Controls.Image
        $img.Source = $Source
        [void]$grid.Children.Add($img)
        if ($Source.IsDownloading) { $Source.add_DownloadCompleted({ $letter.Visibility = 'Hidden' }.GetNewClosure()) }
        elseif ($Source.Width -gt 1) { $letter.Visibility = 'Hidden' }
    }
    return $grid
}

# Значки лежать поруч із програмою: каталог не звертається до сторонніх сайтів
function Get-CatalogIcon($App) {
    $path = Join-Path $Root "App\Assets\Apps\$($App.Id -replace '[^\w.+-]', '_').png"
    if (-not (Test-Path -LiteralPath $path)) { return $null }
    try {
        $bi = New-Object Windows.Media.Imaging.BitmapImage
        $bi.BeginInit()
        $bi.CacheOption = 'OnLoad'
        $bi.UriSource = [uri]$path
        $bi.EndInit()
        return $bi
    } catch { return $null }
}

# Можливі файли зі значком, від найточнішого до загального
function Get-IconPaths($App) {
    ([string]$App.DisplayIcon -replace ',\s*-?\d+\s*$', '').Trim(' "')
    if ($App.WindowsInstaller -eq 1) {
        try {
            $wi = New-Object -ComObject WindowsInstaller.Installer
            $wi.GetType().InvokeMember('ProductInfo', 'GetProperty', $null, $wi, @($App.PSChildName, 'ProductIcon'))
        } catch { }
    }
    # ярлик у меню Пуск з такою самою назвою
    foreach ($link in $script:Links | Where-Object { $App.DisplayName -eq $_.BaseName -or $App.DisplayName -like "$($_.BaseName) *" }) {
        try {
            $s = $script:Shell.CreateShortcut($link.FullName)
            ($s.IconLocation -replace ',\s*-?\d+\s*$', '')
            $s.TargetPath
        } catch { }
    }
    if ($App.InstallLocation) {
        Get-ChildItem -LiteralPath ([string]$App.InstallLocation).Trim(' "') -Filter *.exe -File -Recurse -Depth 1 -ErrorAction SilentlyContinue |
            Where-Object { $_.Name -notmatch 'unins|setup|update|crash|helper' } | Select-Object -First 1 -ExpandProperty FullName
    }
    if ([string]$App.UninstallString -match '^"?([^"]+?\.exe)' -and $Matches[1] -notmatch 'msiexec|rundll32|unins|update') { $Matches[1] }
    # у програми немає власного значка (наприклад, Visual C++): значок інсталятора Windows
    "$env:SystemRoot\System32\msiexec.exe"
}

function Get-LocalIcon($App) {
    foreach ($raw in Get-IconPaths $App) {
        try {
            $path = [Environment]::ExpandEnvironmentVariables([string]$raw).Trim(' "')
            # мережеві шляхи пропускаємо; .dll дає порожній значок файлу
            if (-not $path -or $path.StartsWith('\\') -or $path -match '\.dll$' -or -not (Test-Path -LiteralPath $path -PathType Leaf)) { continue }
            $icon = if ($path -match '\.exe$') { [Drawing.Icon]::ExtractAssociatedIcon($path) } else { New-Object Drawing.Icon($path, 32, 32) }
            $image = [Windows.Interop.Imaging]::CreateBitmapSourceFromHIcon($icon.Handle, [Windows.Int32Rect]::Empty, [Windows.Media.Imaging.BitmapSizeOptions]::FromEmptyOptions())
            $icon.Dispose()
            return $image
        } catch { }
    }
    return $null
}

# explorer.exe відкриває сайт без прав адміністратора
function Open-AppSite($App) { Log "    Відкриваю сайт: $($App.Url)" 'Yellow'; Start-Process explorer.exe $App.Url }

# Повертає шлях до робочого winget або $null
function Get-WingetPath {
    $paths = @((Get-Command winget.exe -ErrorAction SilentlyContinue).Source,
               (Join-Path $env:LOCALAPPDATA 'Microsoft\WindowsApps\winget.exe'))
    $pkg = Get-AppxPackage Microsoft.DesktopAppInstaller -ErrorAction SilentlyContinue | Select-Object -Last 1
    if ($pkg) { $paths += Join-Path $pkg.InstallLocation 'winget.exe' }
    foreach ($p in $paths) {
        if (-not $p -or -not (Test-Path -LiteralPath $p)) { continue }
        try { $null = & $p --version 2>$null; if ($LASTEXITCODE -eq 0) { return $p } } catch { }
    }
    return $null
}

# Три способи від найлегшого до найважчого; усі пакети лише від Microsoft
function Install-Winget {
    [Net.ServicePointManager]::SecurityProtocol = [Net.ServicePointManager]::SecurityProtocol -bor [Net.SecurityProtocolType]::Tls12
    $ways = [ordered]@{
        'реєстрація вбудованого App Installer' = {
            Add-AppxPackage -RegisterByFamilyName -MainPackage Microsoft.DesktopAppInstaller_8wekyb3d8bbwe -ErrorAction Stop
        }
        'модуль Microsoft.WinGet.Client' = {
            Install-PackageProvider -Name NuGet -Force -ErrorAction Stop | Out-Null
            Install-Module -Name Microsoft.WinGet.Client -Repository PSGallery -Force -ErrorAction Stop | Out-Null
            Import-Module Microsoft.WinGet.Client -ErrorAction Stop
            Repair-WinGetPackageManager -Force -Latest -ErrorAction Stop | Out-Null
        }
        'завантаження з GitHub Microsoft' = {
            $tmp = Join-Path $env:TEMP ('ApexTune_winget_' + [guid]::NewGuid().ToString('N'))
            New-Item -ItemType Directory -Path $tmp -Force | Out-Null
            try {
                $base = 'https://github.com/microsoft/winget-cli/releases/latest/download'
                $bundle = Join-Path $tmp 'winget.msixbundle'
                $zip = Join-Path $tmp 'deps.zip'
                Invoke-WebRequest "$base/Microsoft.DesktopAppInstaller_8wekyb3d8bbwe.msixbundle" -OutFile $bundle -UseBasicParsing -ErrorAction Stop
                Invoke-WebRequest "$base/DesktopAppInstaller_Dependencies.zip" -OutFile $zip -UseBasicParsing -ErrorAction Stop
                Expand-Archive -LiteralPath $zip -DestinationPath $tmp -Force
                $arch = if ($env:PROCESSOR_ARCHITECTURE -eq 'ARM64') { 'arm64' } else { 'x64' }
                $deps = @(Get-ChildItem -LiteralPath (Join-Path $tmp $arch) -Filter *.appx | ForEach-Object { $_.FullName })
                Add-AppxPackage -Path $bundle -DependencyPath $deps -ErrorAction Stop
            } finally { Remove-Item -LiteralPath $tmp -Recurse -Force -ErrorAction SilentlyContinue }
        }
    }
    foreach ($name in $ways.Keys) {
        if (-not (Wait-JobControl)) { return $null }
        Log "  winget: $name..."
        try { & $ways[$name] } catch { Log "    Не вдалося: $($_.Exception.Message)" 'DarkYellow' }
        # реєстрація пакета буває не миттєвою
        foreach ($try in 1..5) {
            $path = Get-WingetPath
            if ($path) { Log '  winget встановлено.' 'Green'; return $path }
            Start-Sleep -Seconds 2
        }
    }
    Log '  winget встановити не вдалося: відкрию офіційні сайти.' 'DarkYellow'
    return $null
}

function Install-Apps([string[]]$Ids, [switch]$Update) {
    $script:LogPath = Join-Path $LogDir "ApexTune_apps_$(Get-Date -Format 'yyyyMMdd_HHmmss').txt"
    $selected = @($script:AppList | Where-Object { $_.Id -in $Ids })
    $winget = Get-WingetPath
    if (-not $winget -and @($selected | Where-Object { $_.Name -ne 'Spotify' -and $_.Id -notlike 'web:*' })) { $winget = Install-Winget }
    $total = $selected.Count; $done = 0
    foreach ($app in $selected) {
        if (-not (Wait-JobControl)) { break }
        [Console]::Out.WriteLine("##P|$done|$total|RUN|$($app.Name)"); [Console]::Out.Flush()
        Start-Step
        Log "> $($app.Name)" 'Cyan'
        try {
            # Id виду web:Назва: програми немає у winget, відкриваємо офіційну сторінку завантаження
            if ($app.Id -like 'web:*') {
                Log '    Немає у winget: завантажте інсталятор з офіційної сторінки, яка відкрилася.' 'DarkYellow'
                Open-AppSite $app
            } elseif (-not $winget -or $app.Name -eq 'Spotify') {
                # Spotify не встановлюється з правами адміністратора
                Log '    Завантажте інсталятор з офіційного сайту, який відкрився.' 'DarkYellow'
                Open-AppSite $app
            } else {
                $verb = if ($Update) { 'upgrade' } else { 'install' }
                & $winget $verb --id $app.Id -e --source winget --accept-source-agreements --accept-package-agreements
                if ($LASTEXITCODE -eq 0) { Log '    Готово.' 'Green' }
                elseif ($LASTEXITCODE -in -1978335189, -1978335135) { Log $(if ($Update) { '    Новішої версії немає.' } else { '    Вже встановлено.' }) 'DarkGray' }
                elseif ($Update) { Log "    Не вдалося оновити: winget повернув код $LASTEXITCODE. Закрийте програму й повторіть." 'Red' }
                else { Log "    Не вдалося встановити: winget повернув код $LASTEXITCODE. Відкриваю офіційний сайт." 'Red'; Open-AppSite $app }
            }
        } catch { Log "    Помилка: $($_.Exception.Message)" 'Red' }
        $null = Complete-Step $app.Id $app.Name
        $done++
        [Console]::Out.WriteLine("##P|$done|$total|DONE|$($app.Name)"); [Console]::Out.Flush()
    }
    foreach ($app in $selected | Select-Object -Skip $done) { Add-Result $app.Id $app.Name 'cancel' }
}

# Усі програми на ПК, для яких winget знає новішу версію, а не лише з каталогу
function Update-AllApps {
    $script:LogPath = Join-Path $LogDir "ApexTune_apps_$(Get-Date -Format 'yyyyMMdd_HHmmss').txt"
    $title = 'Оновлення всіх програм'
    if (-not (Wait-JobControl)) { Add-Result 'all' $title 'cancel'; return }
    [Console]::Out.WriteLine("##P|0|1|RUN|$title"); [Console]::Out.Flush()
    Start-Step
    Log "> $title" 'Cyan'
    $winget = Get-WingetPath
    if (-not $winget) { $winget = Install-Winget }
    if (-not $winget) { Log '    winget недоступний, оновити програми не можна.' 'Red' }
    else {
        & $winget upgrade --all --accept-source-agreements --accept-package-agreements
        if ($LASTEXITCODE -eq 0) { Log '    Готово.' 'Green' }
        elseif ($LASTEXITCODE -eq -1978335189) { Log '    Усі програми вже оновлені.' 'Green' }
        else { Log "    Частину програм оновити не вдалося (код $LASTEXITCODE). Подробиці в журналі вище." 'Red' }
    }
    $null = Complete-Step 'all' $title
    [Console]::Out.WriteLine("##P|1|1|DONE|$title"); [Console]::Out.Flush()
}

function Get-InstalledApps {
    $paths = 'HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Uninstall\*',
             'HKLM:\SOFTWARE\WOW6432Node\Microsoft\Windows\CurrentVersion\Uninstall\*',
             'HKCU:\Software\Microsoft\Windows\CurrentVersion\Uninstall\*'
    Get-ItemProperty $paths -ErrorAction SilentlyContinue |
        Where-Object { $_.DisplayName -and $_.UninstallString -and $_.SystemComponent -ne 1 -and -not $_.ParentKeyName -and $_.ReleaseType -notmatch 'Update|Hotfix' } |
        Sort-Object DisplayName
}

function Uninstall-App($App) {
    $script:LogPath = Join-Path $LogDir "ApexTune_uninstall_$(Get-Date -Format 'yyyyMMdd_HHmmss').txt"
    Log "> Видалення: $($App.DisplayName)" 'Cyan'
    try {
        $cmd = [Environment]::ExpandEnvironmentVariables($App.UninstallString).Trim()
        if ($App.WindowsInstaller -eq 1 -and $App.PSChildName -match '^\{[0-9A-Fa-f-]{36}\}$') { $exe = 'msiexec.exe'; $arg = "/x $($App.PSChildName)" }
        elseif ($cmd -match '^"([^"]+)"\s*(.*)$' -or $cmd -match '^(.+?\.exe)(?:\s+(.*))?$') { $exe = $Matches[1]; $arg = $Matches[2] }
        else { $exe = $env:ComSpec; $arg = "/c $cmd" }
        $p = @{ FilePath = $exe }
        if ($arg) { $p.ArgumentList = $arg }
        $p.Wait = $true
        $process = Start-Process @p -PassThru -ErrorAction Stop
        if (Test-Path -LiteralPath $App.PSPath) { Log '    Запис програми ще є: видалення скасовано або не завершене.' 'DarkYellow' }
        else { Log '    Програму видалено.' 'Green' }
    } catch {
        Log "    Помилка: $($_.Exception.Message)" 'Red'
    }
}

# Обробники подій працюють після виходу з функції, тому стан лежить у $script:
function Initialize-AppPages($Window, $AppsPanel, $RemovePanel) {
    $script:Win = $Window
    $script:AppBoxes = @()
    if (-not $script:IconCache) { $script:IconCache = @{} }
    Add-Type -AssemblyName System.Drawing
    $script:Shell = New-Object -ComObject WScript.Shell
    $script:Links = @(Get-ChildItem -Path "$env:ProgramData\Microsoft\Windows\Start Menu", "$env:APPDATA\Microsoft\Windows\Start Menu" -Filter *.lnk -File -Recurse -ErrorAction SilentlyContinue)
    $note = New-Object Windows.Controls.TextBlock
    $note.Text = if (Get-Command winget.exe -ErrorAction SilentlyContinue) { 'Встановлення через winget. Позначаючи програми, ви приймаєте їхні ліцензії та умови джерела winget.' } else { 'winget не знайдено: перед встановленням програм він завантажиться з Microsoft (потрібен інтернет).' }
    $note.TextWrapping = 'Wrap'; $note.Margin = '0,0,0,10'
    [void]$AppsPanel.Children.Add($note)
    $script:AppStatusText = New-Object Windows.Controls.TextBlock
    $script:AppStatusText.Foreground = '#8BE8BD'; $script:AppStatusText.TextWrapping = 'Wrap'; $script:AppStatusText.Margin = '0,0,0,6'
    [void]$AppsPanel.Children.Add($script:AppStatusText)
    $script:AppCards = @{}
    foreach ($group in $script:AppList | Group-Object Group) {
        $h = New-Object Windows.Controls.TextBlock
        $h.Text = $group.Name; $h.FontWeight = 'Bold'; $h.Margin = '0,8,0,8'
        [void]$AppsPanel.Children.Add($h)
        $wrap = New-Object Windows.Controls.WrapPanel
        foreach ($app in $group.Group) {
            $c = New-Object Windows.Controls.CheckBox
            $row = New-Object Windows.Controls.StackPanel
            $row.Orientation = 'Horizontal'
            [void]$row.Children.Add((New-IconTile $app.Name (Get-CatalogIcon $app)))
            $name = New-Object Windows.Controls.TextBlock
            $name.Text = $app.Name; $name.VerticalAlignment = 'Center'
            $open = $app.Repo -ne ''
            $info = New-Object Windows.Controls.StackPanel
            $info.Width = 260; $info.VerticalAlignment = 'Center'
            $name.TextWrapping = 'Wrap'
            [void]$info.Children.Add($name)
            # заповнюється після фонової перевірки (AppStatus.ps1)
            $pill = New-Object Windows.Controls.TextBlock
            $pill.FontSize = 11.5; $pill.FontWeight = 'SemiBold'; $pill.Foreground = '#8BE8BD'; $pill.Margin = '0,2,0,0'; $pill.TextWrapping = 'Wrap'; $pill.Visibility = 'Collapsed'
            [void]$info.Children.Add($pill)
            if ($open) {
                $badge = New-Object Windows.Controls.Border
                $badge.Background = '#181818'; $badge.CornerRadius = '4'; $badge.Padding = '5,0'; $badge.HorizontalAlignment = 'Left'; $badge.Margin = '0,3,0,0'
                $mark = New-Object Windows.Controls.TextBlock
                $mark.Text = '</> Open Source'; $mark.FontSize = 10.5; $mark.Foreground = '#6EE7A0'
                $badge.Child = $mark
                [void]$info.Children.Add($badge)
            }
            $about = New-Object Windows.Controls.TextBlock
            $about.Text = $app.Description; $about.TextWrapping = 'Wrap'; $about.FontSize = 12; $about.Foreground = '#9D9DA6'; $about.Margin = '0,4,0,6'
            [void]$info.Children.Add($about)
            [void]$row.Children.Add($info)
            $link = New-Object Windows.Controls.Button
            $link.Content = if ($open) { 'GitHub ↗' } else { 'Сайт ↗' }
            $link.Tag = if ($open) { $app.Repo } else { $app.Url }
            $link.ToolTip = $link.Tag
            $link.FontSize = 11.5; $link.Padding = '8,4'; $link.Margin = '0'; $link.VerticalAlignment = 'Center'
            # explorer.exe відкриває браузер без прав адміністратора
            $link.Add_Click({ Start-Process explorer.exe $this.Tag })
            $update = New-Object Windows.Controls.Button
            $update.Tag = $app; $update.Visibility = 'Collapsed'
            $update.FontSize = 11.5; $update.Padding = '8,4'; $update.Margin = '0,0,8,0'; $update.Background = '#4CC28A'; $update.Foreground = '#FFFFFF'
            $update.Add_Click({
                if (-not $script:StartGuiJob) { return }
                if ((Show-Msg "Оновити $($this.Tag.Name)? Якщо програма відкрита, збережіть роботу й закрийте її." 'ApexTune' 'YesNo' 'Question') -ne 'Yes') { return }
                & $script:StartGuiJob @{ Action = 'update'; Install = @($this.Tag.Id) }
            })
            $buttons = New-Object Windows.Controls.WrapPanel
            [void]$buttons.Children.Add($update)
            [void]$buttons.Children.Add($link)
            [void]$info.Children.Add($buttons)
            $script:AppCards[$app.Id] = @{ Pill = $pill; Update = $update }
            $c.Content = $row; $c.Width = 410; $c.Margin = '0,0,8,8'; $c.Foreground = $Window.Foreground; $c.Uid = $app.Id
            $script:AppBoxes += $c
            [void]$wrap.Children.Add($c)
        }
        [void]$AppsPanel.Children.Add($wrap)
    }
    $script:InstallBtn = $Window.FindName('BtnInstall')
    $script:UpdateInstall = {
        $n = @($script:AppBoxes | Where-Object { $_.IsChecked }).Count
        $script:InstallBtn.Content = "Встановити вибрані ($n)"
        $script:InstallBtn.Opacity = if ($n) { 1 } else { 0.55 }
    }
    foreach ($c in $script:AppBoxes) { $c.Add_Checked($script:UpdateInstall); $c.Add_Unchecked($script:UpdateInstall) }
    $Window.FindName('BtnAppsClear').Add_Click({ foreach ($c in $script:AppBoxes) { $c.IsChecked = $false } })
    & $script:UpdateInstall
    $Window.FindName('BtnUpdateAll').Add_Click({
        if (-not $script:StartGuiJob) { return }
        if ((Show-Msg 'Оновити всі програми на ПК, для яких winget має новішу версію? Збережіть роботу: деякі програми можуть закритися або перезапуститися.' 'ApexTune' 'YesNo' 'Question') -ne 'Yes') { return }
        & $script:StartGuiJob @{ Action = 'updateall' }
    })
    Start-AppStatus
    $script:InstallBtn.Add_Click({
        $ids = @($script:AppBoxes | Where-Object { $_.IsChecked } | ForEach-Object { $_.Uid })
        if (-not $ids) { (Show-Msg ('Позначте хоча б одну програму.') ('ApexTune')) | Out-Null; return }
        if ((Show-Msg ("Встановити вибрані програми: $($ids.Count)?") ('ApexTune') ('YesNo') ('Question')) -ne 'Yes') { return }
        if ($script:StartGuiJob) { & $script:StartGuiJob @{ Action = 'install'; Install = $ids } }
    })

}
