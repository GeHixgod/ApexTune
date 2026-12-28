# ApexTune 2026.12.1: вкладки «Програми» та «Видалення»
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

function Get-WebIcon($App) {
    if ($App.Icon -eq 'none') { return $null }
    $url = if ($App.Icon) { $App.Icon } else { "https://www.google.com/s2/favicons?sz=64&domain=$(([uri]$App.Url).Host)" }
    try {
        # віддалена картинка завантажується у фоні й не блокує вікно
        $bi = New-Object Windows.Media.Imaging.BitmapImage
        $bi.BeginInit()
        $bi.UriSource = [uri]$url
        $bi.DecodePixelWidth = 56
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

function Install-Apps([string[]]$Ids) {
    $script:LogPath = Join-Path $Root "ApexTune_apps_$(Get-Date -Format 'yyyyMMdd_HHmmss').txt"
    $selected = @($script:AppList | Where-Object { $_.Id -in $Ids })
    $winget = Get-WingetPath
    if (-not $winget -and @($selected | Where-Object { $_.Name -ne 'Spotify' })) { $winget = Install-Winget }
    $total = $selected.Count; $done = 0
    foreach ($app in $selected) {
        if (-not (Wait-JobControl)) { break }
        [Console]::Out.WriteLine("##P|$done|$total|RUN|$($app.Name)"); [Console]::Out.Flush()
        Log "> $($app.Name)" 'Cyan'
        try {
            # Spotify не встановлюється з правами адміністратора
            if (-not $winget -or $app.Name -eq 'Spotify') {
                Open-AppSite $app
            } else {
                & $winget install --id $app.Id -e --source winget --accept-source-agreements --accept-package-agreements
                if ($LASTEXITCODE -eq 0) { Log '    Готово.' 'Green' }
                elseif ($LASTEXITCODE -in -1978335189, -1978335135) { Log '    Вже встановлено.' 'DarkGray' }
                else { Log "    winget: код $LASTEXITCODE." 'DarkYellow'; Open-AppSite $app }
            }
        } catch { Log "    Помилка: $($_.Exception.Message)" 'Red' }
        $done++
        [Console]::Out.WriteLine("##P|$done|$total|DONE|$($app.Name)"); [Console]::Out.Flush()
    }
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
    $script:LogPath = Join-Path $Root "ApexTune_uninstall_$(Get-Date -Format 'yyyyMMdd_HHmmss').txt"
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
    foreach ($group in $script:AppList | Group-Object Group) {
        $h = New-Object Windows.Controls.TextBlock
        $h.Text = $group.Name; $h.FontWeight = 'Bold'; $h.Margin = '0,8,0,8'
        [void]$AppsPanel.Children.Add($h)
        $wrap = New-Object Windows.Controls.WrapPanel
        foreach ($app in $group.Group) {
            $c = New-Object Windows.Controls.CheckBox
            $row = New-Object Windows.Controls.StackPanel
            $row.Orientation = 'Horizontal'
            [void]$row.Children.Add((New-IconTile $app.Name (Get-WebIcon $app)))
            $name = New-Object Windows.Controls.TextBlock
            $name.Text = $app.Name; $name.VerticalAlignment = 'Center'
            $open = $app.Repo -ne ''
            $info = New-Object Windows.Controls.StackPanel
            $info.Width = 118; $info.VerticalAlignment = 'Center'
            $name.TextWrapping = 'Wrap'
            [void]$info.Children.Add($name)
            if ($open) {
                $badge = New-Object Windows.Controls.Border
                $badge.Background = '#173324'; $badge.CornerRadius = '4'; $badge.Padding = '5,0'; $badge.HorizontalAlignment = 'Left'; $badge.Margin = '0,3,0,0'
                $mark = New-Object Windows.Controls.TextBlock
                $mark.Text = '</> Open Source'; $mark.FontSize = 10.5; $mark.Foreground = '#6EE7A0'
                $badge.Child = $mark
                [void]$info.Children.Add($badge)
            }
            [void]$row.Children.Add($info)
            $link = New-Object Windows.Controls.Button
            $link.Content = if ($open) { 'GitHub ↗' } else { 'Сайт ↗' }
            $link.Tag = if ($open) { $app.Repo } else { $app.Url }
            $link.ToolTip = $link.Tag
            $link.FontSize = 11.5; $link.Padding = '8,4'; $link.Margin = '0'; $link.VerticalAlignment = 'Center'
            # explorer.exe відкриває браузер без прав адміністратора
            $link.Add_Click({ Start-Process explorer.exe $this.Tag })
            [void]$row.Children.Add($link)
            $c.Content = $row; $c.Width = 320; $c.Margin = '0,0,8,8'; $c.Foreground = $Window.Foreground; $c.Uid = $app.Id
            $script:AppBoxes += $c
            [void]$wrap.Children.Add($c)
        }
        [void]$AppsPanel.Children.Add($wrap)
    }
    $btn = New-Object Windows.Controls.Button
    $btn.Content = 'Встановити вибрані'; $btn.HorizontalAlignment = 'Left'; $btn.Margin = '0,8,0,0'
    $btn.Add_Click({
        $ids = @($script:AppBoxes | Where-Object { $_.IsChecked } | ForEach-Object { $_.Uid })
        if (-not $ids) { (Show-Msg ('Позначте хоча б одну програму.') ('ApexTune')) | Out-Null; return }
        if ((Show-Msg ("Встановити вибрані програми: $($ids.Count)?") ('ApexTune') ('YesNo') ('Question')) -ne 'Yes') { return }
        if ($script:StartGuiJob) { & $script:StartGuiJob @{ Action = 'install'; Install = $ids } }
    })
    [void]$AppsPanel.Children.Add($btn)

    $label = New-Object Windows.Controls.TextBlock
    $label.Text = 'Пошук за назвою або видавцем:'; $label.Margin = '0,0,0,6'
    $script:FindBox = New-Object Windows.Controls.TextBox
    $script:FindBox.Padding = '10,8'; $script:FindBox.Margin = '0,0,0,8'
    $script:List = New-Object Windows.Controls.ListBox
    $script:List.Height = 520; $script:List.Background = 'Transparent'; $script:List.HorizontalContentAlignment = 'Stretch'
    $script:Installed = @(Get-InstalledApps)
    $script:FillList = {
        $q = $script:FindBox.Text.Trim()
        $script:List.Items.Clear()
        foreach ($a in $script:Installed) {
            if ($q -and "$($a.DisplayName) $($a.Publisher)".IndexOf($q, [StringComparison]::CurrentCultureIgnoreCase) -lt 0) { continue }
            $size = if ($a.EstimatedSize) { '{0:N1} МБ' -f ($a.EstimatedSize / 1024) } else { '—' }
            $t = New-Object Windows.Controls.TextBlock
            $t.Text = "$($a.DisplayName)`nВерсія: $($a.DisplayVersion)  ·  Видавець: $($a.Publisher)  ·  Розмір: $size"
            $t.TextTrimming = 'CharacterEllipsis'
            $item = New-Object Windows.Controls.ListBoxItem
            $id = [string]$a.PSPath
            if (-not $script:IconCache.ContainsKey($id)) { $script:IconCache[$id] = Get-LocalIcon $a }
            $row = New-Object Windows.Controls.StackPanel
            $row.Orientation = 'Horizontal'
            [void]$row.Children.Add((New-IconTile $a.DisplayName $script:IconCache[$id]))
            [void]$row.Children.Add($t)
            $item.Content = $row; $item.Tag = $a; $item.Padding = '8,6'; $item.Foreground = 'White'
            [void]$script:List.Items.Add($item)
        }
    }
    $script:FindBox.Add_TextChanged($script:FillList)
    $del = New-Object Windows.Controls.Button
    $del.Content = 'Запустити деінсталятор'; $del.HorizontalAlignment = 'Left'; $del.Margin = '0,10,0,0'
    $del.Add_Click({
        if (-not $script:List.SelectedItem) { return }
        $a = $script:List.SelectedItem.Tag
        if ((Show-Msg ("Видалити «$($a.DisplayName)»?`nЦю дію неможливо відкотити.`n`nБуде запущено з правами адміністратора:`n$($a.UninstallString)") ('ApexTune') ('YesNo') ('Warning')) -eq 'Yes') {
            if ($script:StartGuiJob) { & $script:StartGuiJob @{ Action = 'uninstall'; Uninstall = $a } }
        }
    })
    foreach ($el in $label, $script:FindBox, $script:List, $del) { [void]$RemovePanel.Children.Add($el) }
    & $script:FillList
}
