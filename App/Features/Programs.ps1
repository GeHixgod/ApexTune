# Розділ «Програми»: каталог, встановлення та оновлення
$script:AppList = @(Import-Csv -LiteralPath (Join-Path $Root 'App\Catalog\apps.csv') -Encoding UTF8)
foreach ($app in $script:AppList) { $app.Group = Get-Phrase $app.Group; $app.Description = Get-Phrase $app.Description }

# Чи зіллється значок із темною карткою: понад 70 % видимих точок майже чорні. Вистачає кількох сотень точок
function Test-DarkIcon($Source) {
    try {
        $img = New-Object Windows.Media.Imaging.FormatConvertedBitmap($Source, [Windows.Media.PixelFormats]::Bgra32, $null, 0)
        $w = $img.PixelWidth; $all = $w * $img.PixelHeight
        $raw = New-Object byte[] ($all * 4); $img.CopyPixels($raw, $w * 4, 0)
        $step = [Math]::Max(1, [int][Math]::Floor($all / 200)); if ($step % 2 -eq 0) { $step++ }
        $seen = 0; $dark = 0
        for ($i = 0; $i -lt $all; $i += $step) {
            $n = $i * 4
            if ($raw[$n + 3] -lt 60) { continue }
            $seen++
            if (0.11 * $raw[$n] + 0.59 * $raw[$n + 1] + 0.3 * $raw[$n + 2] -lt 60) { $dark++ }
        }
        return $seen -gt 0 -and $dark -ge 0.7 * $seen
    } catch { return $false }
}

# Значок 28x28; поки картинки немає, видно першу літеру. Темний значок лежить на світлій підкладці
function New-IconTile([string]$Name, $Source) {
    $grid = New-Object Windows.Controls.Grid
    $grid.Width = 28; $grid.Height = 28; $grid.Margin = '0,0,10,0'
    $letter = New-Object Windows.Controls.TextBlock
    $letter.Text = $Name.Substring(0, 1).ToUpper(); $letter.FontWeight = 'Bold'; $letter.FontSize = 16
    $letter.HorizontalAlignment = 'Center'; $letter.VerticalAlignment = 'Center'
    [void]$grid.Children.Add($letter)
    if ($Source) {
        $img = New-Object Windows.Controls.Image
        $img.Source = $Source
        if ($Source.IsDownloading) { $Source.add_DownloadCompleted({ $letter.Visibility = 'Hidden' }.GetNewClosure()) }
        elseif ($Source.Width -gt 1) {
            $letter.Visibility = 'Hidden'
            if (Test-DarkIcon $Source) {
                $plate = New-Object Windows.Controls.Border
                $plate.CornerRadius = 6; $plate.Background = (New-Object Windows.Media.BrushConverter).ConvertFromString($Theme.Text)
                $img.Margin = 3
                [void]$grid.Children.Add($plate)
            }
        }
        [void]$grid.Children.Add($img)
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
function Get-IconPaths($App, [switch]$Own) {
    # здебільшого програма сама каже, де її значок: тоді решти не шукаємо
    if ($Own) { return ([string]$App.DisplayIcon -replace ',\s*-?\d+\s*$', '').Trim(' "') }
    if ($App.WindowsInstaller -eq 1) {
        try {
            $wi = New-Object -ComObject WindowsInstaller.Installer
            $wi.GetType().InvokeMember('ProductInfo', 'GetProperty', $null, $wi, @($App.PSChildName, 'ProductIcon'))
        } catch { }
    }
    # ярлик у меню Пуск з такою самою назвою
    if ($null -eq $script:Links) {
        $script:Links = @(Get-ChildItem -Path "$env:ProgramData\Microsoft\Windows\Start Menu", "$env:APPDATA\Microsoft\Windows\Start Menu" -Filter *.lnk -File -Recurse -ErrorAction SilentlyContinue)
        $script:Shell = New-Object -ComObject WScript.Shell
    }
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

function Get-FileIcon([string]$Path) {
    # потрібно лише тут, тому завантажується з першим значком, а не під час запуску
    if (-not $script:DrawingReady) { Add-Type -AssemblyName System.Drawing; $script:DrawingReady = $true }
    $icon = if ($Path -match '\.ico$') { New-Object Drawing.Icon($Path, 32, 32) } else { [Drawing.Icon]::ExtractAssociatedIcon($Path) }
    $image = [Windows.Interop.Imaging]::CreateBitmapSourceFromHIcon($icon.Handle, [Windows.Int32Rect]::Empty, [Windows.Media.Imaging.BitmapSizeOptions]::FromEmptyOptions())
    $icon.Dispose()
    return $image
}

function Get-LocalIcon($App) {
    foreach ($own in $true, $false) {
        foreach ($raw in Get-IconPaths $App -Own:$own) {
            try {
                $path = [Environment]::ExpandEnvironmentVariables([string]$raw).Trim(' "')
                # мережеві шляхи пропускаємо; .dll дає порожній значок файлу
                if (-not $path -or $path.StartsWith('\\') -or $path -match '\.dll$' -or -not (Test-Path -LiteralPath $path -PathType Leaf)) { continue }
                return Get-FileIcon $path
            } catch { }
        }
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

# Витягує з архіву на сервері лише потрібні файли, а не весь архів: сервер віддає файл частинами.
# $Pick вирішує за назвою, чи потрібен файл. $Say отримує назву файлу, скільки байтів є і скільки всього
function Receive-ZipEntries([string]$Url, [scriptblock]$Pick, [string]$Dir, [scriptblock]$Say) {
    $part = Join-Path $Dir 'part.tmp'; $bits = [BitConverter]
    $end = Receive-WebFile $Url $part $null 0 0
    # перелік файлів архіву лежить наприкінці
    $first = [Math]::Max([long]0, $end.Size - 70000)
    $null = Receive-WebFile $end.Url $part $null $first ($end.Size - 1)
    $b = [IO.File]::ReadAllBytes($part)
    $at = $b.Length - 22
    while ($at -ge 0 -and $bits::ToUInt32($b, $at) -ne 0x06054b50) { $at-- }
    if ($at -lt 0) { throw 'Не вдалося прочитати архів.' }
    $count = [long]$bits::ToUInt16($b, $at + 10); $size = [long]$bits::ToUInt32($b, $at + 12); $list = [long]$bits::ToUInt32($b, $at + 16)
    # великі архіви мають другий, 64-бітний запис перед першим
    if ($at -ge 20 -and $bits::ToUInt32($b, $at - 20) -eq 0x07064b50) {
        $x = $bits::ToInt64($b, $at - 12) - $first
        if ($x -lt 0 -or $bits::ToUInt32($b, $x) -ne 0x06064b50) { throw 'Не вдалося прочитати архів.' }
        $count = $bits::ToInt64($b, $x + 32); $size = $bits::ToInt64($b, $x + 40); $list = $bits::ToInt64($b, $x + 48)
    }
    if ($list -lt $first) { $null = Receive-WebFile $end.Url $part $null $list ($list + $size - 1); $b = [IO.File]::ReadAllBytes($part); $first = $list }
    $p = [int]($list - $first); $found = @()
    for ($i = 0; $i -lt $count; $i++) {
        if ($bits::ToUInt32($b, $p) -ne 0x02014b50) { throw 'Не вдалося прочитати архів.' }
        $nameSize = $bits::ToUInt16($b, $p + 28); $more = $bits::ToUInt16($b, $p + 30)
        $name = [Text.Encoding]::UTF8.GetString($b, $p + 46, $nameSize)
        $e = @{ Name = $name; Kind = $bits::ToUInt16($b, $p + 10); Packed = [long]$bits::ToUInt32($b, $p + 20); Size = [long]$bits::ToUInt32($b, $p + 24); At = [long]$bits::ToUInt32($b, $p + 42) }
        # числа, які не вмістилися в 32 біти, стоять у додатковому полі 1 саме в цьому порядку
        $m = $p + 46 + $nameSize; $stop = $m + $more
        while ($m + 4 -le $stop) {
            if ($bits::ToUInt16($b, $m) -eq 1) {
                $v = $m + 4
                foreach ($k in 'Size', 'Packed', 'At') { if ($e[$k] -eq [long][uint32]::MaxValue) { $e[$k] = $bits::ToInt64($b, $v); $v += 8 } }
            }
            $m += 4 + $bits::ToUInt16($b, $m + 2)
        }
        if (& $Pick $name) { $found += $e }
        $p = $stop + $bits::ToUInt16($b, $p + 32)
    }
    foreach ($e in $found) {
        if ($e.Kind -notin 0, 8) { throw 'Не вдалося прочитати архів.' }
        $path = Join-Path $Dir (Split-Path $e.Name -Leaf); $from = $null; $to = $null; $data = $null
        # перед вмістом стоїть заголовок: 30 байтів, назва й додаткове поле
        $null = Receive-WebFile $end.Url $part $null $e.At ($e.At + 29)
        $h = [IO.File]::ReadAllBytes($part)
        if ($bits::ToUInt32($h, 0) -ne 0x04034b50) { throw 'Не вдалося прочитати архів.' }
        $start = $e.At + 30 + $bits::ToUInt16($h, 26) + $bits::ToUInt16($h, 28)
        $leaf = Split-Path $path -Leaf
        $null = Receive-WebFile $end.Url $part { param($Got, $All) & $Say $leaf $Got $All } $start ($start + $e.Packed - 1)
        try {
            $from = [IO.File]::OpenRead($part)
            $data = if ($e.Kind -eq 8) { New-Object IO.Compression.DeflateStream($from, [IO.Compression.CompressionMode]::Decompress) } else { $from }
            $to = [IO.File]::Create($path); $data.CopyTo($to)
            if ($to.Length -ne $e.Size) { throw 'Завантажений файл порожній або неповний.' }
        } finally { foreach ($s in $to, $data, $from) { if ($s) { $s.Dispose() } } }
        $path
    }
    Remove-Item -LiteralPath $part -Force -ErrorAction SilentlyContinue
}

# Чи є вже на ПК потрібний winget пакет. Назва файлу: Назва_версія_архітектура.appx
function Test-PackageReady([string]$File) {
    $name, $version, $arch = [IO.Path]::GetFileNameWithoutExtension($File) -split '_'
    foreach ($p in @(Get-AppxPackage -Name $name -ErrorAction SilentlyContinue)) {
        if ("$($p.Architecture)" -eq $arch -and [version]"$($p.Version)" -ge [version]$version) { return $true }
    }
    return $false
}

# Способи від найшвидшого до найдовшого; усі пакети лише від Microsoft
function Install-Winget {
    [Net.ServicePointManager]::SecurityProtocol = [Net.ServicePointManager]::SecurityProtocol -bor [Net.SecurityProtocolType]::Tls12
    $family = 'Microsoft.DesktopAppInstaller_8wekyb3d8bbwe'
    $base = 'https://github.com/microsoft/winget-cli/releases/latest/download'
    $arch = if ($env:PROCESSOR_ARCHITECTURE -eq 'ARM64') { 'arm64' } else { 'x64' }
    $say = {
        param($Name, $Got, $All)
        if ($script:Ctl -and (Test-Path -LiteralPath "$($script:Ctl).cancel")) { throw 'Скасовано.' }
        Send-SetupProgress "Готую winget: $(Format-Size $Got) з $(Format-Size $All) ($Name)" ($Got / [Math]::Max([long]1, [long]$All))
    }
    $ways = [ordered]@{
        'реєстрація вбудованого App Installer' = {
            Add-AppxPackage -RegisterByFamilyName -MainPackage $family -ErrorAction Stop
        }
        'швидке завантаження з GitHub Microsoft' = {
            # у повному наборі понад 300 МБ для всіх видів процесорів: беремо лише файли для цього ПК
            $deps = @(Receive-ZipEntries "$base/DesktopAppInstaller_Dependencies.zip" { param($n) $n -like "$arch/*.appx" -and -not (Test-PackageReady (Split-Path $n -Leaf)) } $tmp $say)
            $main = @(Receive-ZipEntries "$base/$family.msixbundle" { param($n) $n -eq "AppInstaller_$arch.msix" } $tmp $say)
            if ($main.Count -ne 1) { throw 'У пакеті winget немає файлу для цього процесора.' }
            Send-SetupProgress 'Встановлюю winget' 0.99
            $more = @{}; if ($deps.Count) { $more.DependencyPath = $deps }
            Add-AppxPackage -Path $main[0] @more -ErrorAction Stop
        }
        'повне завантаження з GitHub Microsoft' = {
            $bundle = Join-Path $tmp 'winget.msixbundle'; $zip = Join-Path $tmp 'deps.zip'
            $null = Receive-WebFile "$base/$family.msixbundle" $bundle { param($Got, $All) & $say 'winget' $Got $All }
            $null = Receive-WebFile "$base/DesktopAppInstaller_Dependencies.zip" $zip { param($Got, $All) & $say 'winget' $Got $All }
            Expand-Archive -LiteralPath $zip -DestinationPath $tmp -Force
            Send-SetupProgress 'Встановлюю winget' 0.99
            $deps = @(Get-ChildItem -LiteralPath (Join-Path $tmp $arch) -Filter *.appx | ForEach-Object { $_.FullName })
            Add-AppxPackage -Path $bundle -DependencyPath $deps -ErrorAction Stop
        }
        'модуль Microsoft.WinGet.Client' = {
            Install-PackageProvider -Name NuGet -Force -ErrorAction Stop | Out-Null
            Install-Module -Name Microsoft.WinGet.Client -Repository PSGallery -Force -ErrorAction Stop | Out-Null
            Import-Module Microsoft.WinGet.Client -ErrorAction Stop
            Repair-WinGetPackageManager -Force -Latest -ErrorAction Stop | Out-Null
        }
    }
    # вбудованого App Installer може не бути зовсім (LTSC): тоді реєструвати нічого
    if (-not @(Get-AppxPackage -AllUsers -Name Microsoft.DesktopAppInstaller -ErrorAction SilentlyContinue).Count) { $ways.RemoveAt(0) }
    Log '  winget на цьому ПК немає. Встановлюю його один раз, далі програми ставитимуться одразу.'
    foreach ($name in @($ways.Keys)) {
        if (-not (Wait-JobControl)) { return $null }
        Log "  winget: $name..."
        Send-SetupProgress 'Готую winget'
        $tmp = Join-Path $env:TEMP ('ApexTune_winget_' + [guid]::NewGuid().ToString('N'))
        try {
            $null = New-Item -ItemType Directory -Path $tmp -Force
            $null = & $ways[$name]
        } catch {
            if ($script:Ctl -and (Test-Path -LiteralPath "$($script:Ctl).cancel")) { return $null }
            Log "    Не вийшло, пробую інший спосіб. Причина: $($_.Exception.GetBaseException().Message)"
            continue
        } finally { Remove-Item -LiteralPath $tmp -Recurse -Force -ErrorAction SilentlyContinue }
        # реєстрація пакета буває не миттєвою
        foreach ($try in 1..5) {
            $path = Get-WingetPath
            if ($path) { Log '  winget встановлено.' 'Green'; return $path }
            Start-Sleep -Seconds 2
        }
    }
    if (-not (Wait-JobControl)) { return $null }
    Log '  winget встановити не вдалося: відкрию офіційні сайти.' 'DarkYellow'
    return $null
}

# Програми поза winget, які ApexTune ставить сам: файл останнього випуску з офіційного GitHub (поле Repo каталогу).
# Поруч із файлом автор кладе його контрольну суму: <файл>.sha256
$DirectSetup = @{
    'web:Arke' = @{ x64 = 'arke-setup.exe'; arm64 = 'arke-arm64-setup.exe'; Flags = '/VERYSILENT', '/SUPPRESSMSGBOXES', '/NORESTART' }
}

function Install-Direct($App) {
    [Net.ServicePointManager]::SecurityProtocol = [Net.ServicePointManager]::SecurityProtocol -bor [Net.SecurityProtocolType]::Tls12
    $plan = $DirectSetup[$App.Id]
    $name = $plan[$(if ($env:PROCESSOR_ARCHITECTURE -eq 'ARM64') { 'arm64' } else { 'x64' })]
    $url = "$($App.Repo)/releases/latest/download/$name"
    $tmp = Join-Path $env:TEMP ('ApexTune_app_' + [guid]::NewGuid().ToString('N'))
    try {
        $null = New-Item -ItemType Directory -Path $tmp -Force
        $file = Join-Path $tmp $name
        Log "    Завантажую $name з офіційного GitHub..."
        $null = Receive-WebFile "$url.sha256" "$file.sha256"
        $null = Receive-WebFile $url $file {
            param($Got, $All)
            if ($script:Ctl -and (Test-Path -LiteralPath "$($script:Ctl).cancel")) { throw 'Скасовано.' }
            Send-SetupProgress "Завантажую ${name}: $(Format-Size $Got) з $(Format-Size $All)" (0.6 * $Got / [Math]::Max([long]1, [long]$All))
        }
        $want = [regex]::Match([IO.File]::ReadAllText("$file.sha256"), '[0-9a-fA-F]{64}').Value
        if (-not $want -or (Get-FileHash -LiteralPath $file -Algorithm SHA256).Hash -ne $want) { throw 'Контрольна сума файлу не збігається з офіційною. Файл не запущено.' }
        Log '    Контрольна сума збігається з офіційною.'
        if (Start-Installer $file $plan.Flags) { return }
    } catch {
        # людина натиснула «Зупинити»: сайт не потрібен
        if ($script:Ctl -and (Test-Path -LiteralPath "$($script:Ctl).cancel")) { Log '    Встановлення зупинено.' 'DarkYellow'; return }
        Log "    Не вдалося встановити: $($_.Exception.GetBaseException().Message)" 'Red'
    } finally { Remove-Item -LiteralPath $tmp -Recurse -Force -ErrorAction SilentlyContinue }
    Open-AppSite $App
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
            # Id виду web:Назва: програми немає у winget. Або ставимо самі, або відкриваємо офіційну сторінку завантаження
            if ($DirectSetup[$app.Id]) { Install-Direct $app }
            elseif ($app.Id -like 'web:*') {
                Log '    Немає у winget: завантажте інсталятор з офіційної сторінки, яка відкрилася.' 'DarkYellow'
                Open-AppSite $app
            } elseif (-not $winget -or $app.Name -eq 'Spotify') {
                # Spotify не встановлюється з правами адміністратора
                Log '    Завантажте інсталятор з офіційного сайту, який відкрився.' 'DarkYellow'
                Open-AppSite $app
            } else {
                $verb = if ($Update) { 'upgrade' } else { 'install' }
                $said = '--id', $app.Id, '-e', '--source', 'winget', '--accept-source-agreements', '--accept-package-agreements'
                & $winget $verb @said
                # 0x8A15000F: щойно встановлений winget ще не має списку програм
                if ($LASTEXITCODE -eq -1978335217) { & $winget source reset --force; & $winget $verb @said }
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
    Get-ItemProperty $script:UninstallKeys -ErrorAction SilentlyContinue |
        Where-Object { $_.DisplayName -and $_.UninstallString -and $_.SystemComponent -ne 1 -and $_.NoRemove -ne 1 -and -not $_.ParentKeyName -and $_.ReleaseType -notmatch 'Update|Hotfix' } |
        Sort-Object DisplayName
}

# Обробники подій працюють після виходу з функції, тому стан лежить у $script:
# Показує картки, що відповідають запиту, і повертає їхню кількість
function Select-AppCards([string]$Query) {
    $total = 0
    foreach ($g in $script:AppGroups) {
        $shown = 0
        foreach ($c in $g.Cards) {
            $ok = -not $Query -or $c.Tag.IndexOf($Query, [StringComparison]::CurrentCultureIgnoreCase) -ge 0
            $c.Visibility = if ($ok) { 'Visible' } else { 'Collapsed' }
            if ($ok) { $shown++ }
        }
        $g.Head.Visibility = $g.Wrap.Visibility = if ($shown) { 'Visible' } else { 'Collapsed' }
        $total += $shown
    }
    return $total
}

# Додає картки каталогу. $Ms: скільки часу на це є, 0 означає «всі одразу». $true: ще не всі
function Add-AppCards([int]$Ms = 0) {
    $pace = [Diagnostics.Stopwatch]::StartNew()
    while ($script:AppQueue.Count) {
        if ($Ms -and $pace.ElapsedMilliseconds -gt $Ms) { return $true }
        $next = $script:AppQueue.Dequeue()
        if ($next.Title) {
            $h = New-Object Windows.Controls.TextBlock
            $h.Text = $next.Title; $h.FontWeight = 'SemiBold'; $h.FontSize = 14; $h.Foreground = $Theme.Soft; $h.Margin = '4,14,0,8'
            $wrap = New-Object Windows.Controls.WrapPanel
            [void]$script:AppsPanel.Children.Add($h); [void]$script:AppsPanel.Children.Add($wrap)
            $script:AppGroups += @{ Head = $h; Wrap = $wrap; Cards = @() }
            continue
        }
        $app = $next.App; $group = $script:AppGroups[-1]
        $c = New-Object Windows.Controls.CheckBox
        $row = New-Object Windows.Controls.DockPanel
        $icon = New-IconTile $app.Name (Get-CatalogIcon $app)
        $icon.VerticalAlignment = 'Top'
        [void]$row.Children.Add($icon)
        $name = New-Object Windows.Controls.TextBlock
        $name.Text = $app.Name; $name.FontSize = 14
        $open = $app.Repo -ne ''
        $info = New-Object Windows.Controls.StackPanel
        $name.TextWrapping = 'Wrap'
        [void]$info.Children.Add($name)
        # заповнюється після фонової перевірки (AppStatus.ps1)
        $pill = New-Object Windows.Controls.TextBlock
        $pill.FontSize = 12; $pill.FontWeight = 'SemiBold'; $pill.Foreground = $Theme.AccentText; $pill.Margin = '0,2,0,0'; $pill.TextWrapping = 'Wrap'; $pill.Visibility = 'Collapsed'
        [void]$info.Children.Add($pill)
        $about = New-Object Windows.Controls.TextBlock
        $about.Text = $app.Description; $about.TextWrapping = 'Wrap'; $about.FontSize = 12; $about.Foreground = $Theme.Muted; $about.Margin = '0,3,0,6'
        [void]$info.Children.Add($about)
        [void]$row.Children.Add($info)
        $link = New-Object Windows.Controls.Button
        $link.Content = if ($open) { 'GitHub ↗' } else { 'Сайт ↗' }
        $link.Tag = if ($open) { $app.Repo } else { $app.Url }
        $link.ToolTip = $link.Tag
        $link.FontSize = 12; $link.Padding = '8,4'; $link.Margin = '-8,0,0,0'; $link.Background = 'Transparent'; $link.Foreground = $Theme.AccentText; $link.VerticalAlignment = 'Center'
        # explorer.exe відкриває браузер без прав адміністратора
        $link.Add_Click({ Start-Process explorer.exe $this.Tag })
        $update = New-Object Windows.Controls.Button
        $update.Tag = $app; $update.Visibility = 'Collapsed'
        $update.FontSize = 12; $update.Padding = '10,4'; $update.Margin = '0,0,16,0'; $update.Background = $Theme.Accent; $update.Foreground = $Theme.OnAccent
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
        $c.Content = $row; $c.VerticalContentAlignment = 'Top'; $c.Margin = '0,0,8,8'; $c.Foreground = $script:Win.Foreground; $c.Uid = $app.Id
        $c.Tag = "$($app.Name) $($app.Description) $($app.Group) $($app.Id)"
        [Windows.Automation.AutomationProperties]::SetName($c, $app.Name)
        $c.Add_Checked($script:UpdateInstall); $c.Add_Unchecked($script:UpdateInstall)
        $script:AppBoxes += $c; $group.Cards += $c
        [void]$group.Wrap.Children.Add($c)
    }
    if ($Ms) { return $false }
}

# Готує розділ «Програми» без карток. Картки додає Add-AppCards
function Initialize-AppPages($Window, $AppsPanel) {
    if ($null -ne $script:AppQueue) { return }
    $script:Win = $Window
    $script:AppBoxes = @(); $script:AppGroups = @()
    if (-not $script:IconCache) { $script:IconCache = @{} }
    $note = New-Object Windows.Controls.TextBlock
    $note.Text = if (Get-Command winget.exe -ErrorAction SilentlyContinue) { 'Встановлення через winget. Позначаючи програми, ви приймаєте їхні ліцензії та умови джерела winget.' } else { 'winget не знайдено: перед встановленням програм він завантажиться з Microsoft (потрібен інтернет).' }
    $note.TextWrapping = 'Wrap'; $note.FontSize = 13; $note.Foreground = $Theme.Muted; $note.Margin = '0,0,0,6'
    [void]$AppsPanel.Children.Add($note)
    $script:AppStatusText = New-Object Windows.Controls.TextBlock
    $script:AppStatusText.Foreground = $Theme.AccentText; $script:AppStatusText.FontSize = 13; $script:AppStatusText.TextWrapping = 'Wrap'; $script:AppStatusText.Margin = '0,0,0,4'
    [void]$AppsPanel.Children.Add($script:AppStatusText)
    $script:AppCards = @{}
    $script:AppsPanel = $AppsPanel; $script:AppQueue = New-Object Collections.Queue
    foreach ($group in $script:AppList | Group-Object Group) { $script:AppQueue.Enqueue(@{ Title = $group.Name }); foreach ($app in $group.Group) { $script:AppQueue.Enqueue(@{ App = $app }) } }
    # картки займають усю ширину: стільки колонок, скільки вміщується
    $AppsPanel.Add_SizeChanged({
        $columns = [Math]::Max(1, [Math]::Floor($this.ActualWidth / 340))
        foreach ($g in $script:AppGroups) { $g.Wrap.ItemWidth = [Math]::Floor($this.ActualWidth / $columns) }
    })
    $script:InstallBtn = $Window.FindName('BtnInstall')
    $script:UpdateInstall = {
        $n = @($script:AppBoxes | Where-Object { $_.IsChecked }).Count
        $script:InstallBtn.Content = if ($n) { "Встановити ($n)" } else { 'Встановити' }
        $script:InstallBtn.IsEnabled = $n -gt 0
        $script:Win.FindName('BtnAppsClear').IsEnabled = $n -gt 0
    }
    $Window.FindName('BtnAppsClear').Add_Click({ foreach ($c in $script:AppBoxes) { $c.IsChecked = $false } })
    & $script:UpdateInstall
    $Window.FindName('BtnUpdateAll').Add_Click({
        if (-not $script:StartGuiJob) { return }
        if ((Show-Msg 'Оновити всі програми на ПК, для яких winget має новішу версію? Збережіть роботу: деякі програми можуть закритися або перезапуститися.' 'ApexTune' 'YesNo' 'Question') -ne 'Yes') { return }
        & $script:StartGuiJob @{ Action = 'updateall' }
    })
    $script:InstallBtn.Add_Click({
        $ids = @($script:AppBoxes | Where-Object { $_.IsChecked } | ForEach-Object { $_.Uid })
        if (-not $ids) { (Show-Msg ('Позначте хоча б одну програму.') ('ApexTune')) | Out-Null; return }
        if ((Show-Msg ("Встановити вибрані програми: $($ids.Count)?") ('ApexTune') ('YesNo') ('Question')) -ne 'Yes') { return }
        if ($script:StartGuiJob) { & $script:StartGuiJob @{ Action = 'install'; Install = $ids } }
    })

}
