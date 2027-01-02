# Видалення програм: спершу штатний деінсталятор, потім пошук залишків.
# Нічого зайвого не видаляємо самі: знайдене показує головне вікно, а людина вибирає.
# Папки йдуть у Кошик, ключі реєстру перед видаленням зберігаються у .reg.

$script:UninstallKeys = 'HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Uninstall\*',
                        'HKLM:\SOFTWARE\WOW6432Node\Microsoft\Windows\CurrentVersion\Uninstall\*',
                        'HKCU:\Software\Microsoft\Windows\CurrentVersion\Uninstall\*'

# Спільні та системні папки й розділи реєстру: їх не пропонуємо ніколи
$script:SharedNames = 'microsoft', 'microsoftnet', 'dotnet', 'windows', 'windowsapps', 'modifiablewindowsapps', 'windowsnt', 'windowsdefender',
    'windowspowershell', 'packages', 'packagecache', 'commonfiles', 'common', 'programs', 'temp', 'referenceassemblies', 'msbuild', 'internetexplorer',
    'uninstallinformation', 'installshieldinstallationinformation', 'virtualstore', 'publishers', 'connecteddevicesplatform', 'crashdumps', 'd3dscache',
    'nvidia', 'nvidiacorporation', 'amd', 'ati', 'intel', 'realtek', 'google', 'mozilla', 'adobe', 'apple', 'applecomputer', 'oracle', 'java', 'javasoft',
    'classes', 'clients', 'policies', 'registeredapplications', 'wow6432node', 'odbc', 'openssh', 'python', 'nodejs', 'npm', 'git', 'data', 'cache',
    'setup', 'install', 'update', 'updater', 'users', 'public', 'default', 'desktop', 'documents', 'downloads', 'games', 'apps', 'system', 'system32',
    'drivers', 'fonts', 'startmenu', 'templates', 'apextune'

function ConvertTo-PlainName([string]$Text) { ($Text -replace '[^\p{L}\p{Nd}+#]', '').ToLowerInvariant() }

# «7-Zip 24.08 (x64)» → «7-Zip»
function Get-AppBaseName([string]$Name) {
    $n = $Name -replace '\([^)]*\)', ' ' -replace '(?i)\s+(version|версія)\b.*$', '' -replace '(?i)\s+v?\d+(\.\d+)+.*$', '' -replace '(?i)\s+(x64|x86|64-bit|32-bit)\b.*$', ''
    return $n.Trim(' -')
}

function Get-PublisherName([string]$Name) {
    return ($Name -replace '(?i)[,.]?\s+(inc|llc|ltd|limited|gmbh|corp|corporation|co|company|s\.?r\.?o|ab|ag|bv|b\.v|fz-llc|software foundation)\b.*$', '').Trim(' ,.')
}

# Шлях до файлу з UninstallString або DisplayIcon
function Get-CommandPath([string]$Command) {
    $text = [Environment]::ExpandEnvironmentVariables($Command).Trim()
    if ($text -match '^"([^"]+)"') { return $Matches[1] }
    if ($text -match '^(.+?\.(?:exe|ico|dll|msi|cmd|bat))(?:[\s,]|$)') { return $Matches[1] }
    return ''
}

# Де лежать інші встановлені програми: ці папки та все, що містить їх, чіпати не можна
function Get-OtherApps([string]$ExceptKey) {
    $names = @(); $folders = @($Root); $files = @(); $roots = @(Get-LeftoverRoots | ForEach-Object { $_.TrimEnd('\') })
    foreach ($a in @(Get-ItemProperty $script:UninstallKeys -ErrorAction SilentlyContinue)) {
        if ($a.PSPath -eq $ExceptKey) { continue }
        if ($a.DisplayName) { $names += ConvertTo-PlainName (Get-AppBaseName $a.DisplayName) }
        $place = [Environment]::ExpandEnvironmentVariables([string]$a.InstallLocation).Trim(' "').TrimEnd('\')
        # хибний запис на зразок «C:\Program Files» не має блокувати все підряд
        if ($place.Length -gt 3 -and -not @($roots | Where-Object { $_ -eq $place -or (Test-Inside $_ $place) }).Count) { $folders += $place }
        foreach ($c in $a.UninstallString, $a.DisplayIcon) { $f = Get-CommandPath ([string]$c); if ($f) { $files += $f } }
    }
    foreach ($s in @(Get-CimInstance Win32_Service -ErrorAction SilentlyContinue)) { $f = Get-CommandPath ([string]$s.PathName); if ($f -and (Test-Path -LiteralPath $f)) { $files += $f } }
    return @{ Names = $names; Folders = $folders; Files = $files }
}

function Get-LeftoverRoots {
    @($env:ProgramFiles, ${env:ProgramFiles(x86)}, $env:ProgramData, $env:APPDATA, (Join-Path $env:LOCALAPPDATA 'Programs'),
      $env:LOCALAPPDATA, (Join-Path (Split-Path $env:LOCALAPPDATA) 'LocalLow')) | Where-Object { $_ -and (Test-Path -LiteralPath $_) } | Select-Object -Unique
}

function Test-Inside([string]$Path, [string]$Folder) { $Path.StartsWith($Folder.TrimEnd('\') + '\', [StringComparison]::OrdinalIgnoreCase) }

# Чи можна взагалі пропонувати цю папку
# -Missing: папки вже немає, перевіряємо лише її місце
function Test-LeftoverFolder([string]$Path, [string[]]$Names, $Others, [switch]$Missing) {
    try { $Path = [IO.Path]::GetFullPath($Path).TrimEnd('\') } catch { return $false }
    if ($Path.StartsWith('\\') -or $Path.Length -lt 4 -or (-not $Missing -and -not (Test-Path -LiteralPath $Path -PathType Container))) { return $false }
    # посилання на інше місце (junction, symlink) не чіпаємо
    $dir = New-Object IO.DirectoryInfo($Path)
    while ($dir -and -not $Missing) {
        if ($dir.Parent -and ($dir.Attributes -band [IO.FileAttributes]::ReparsePoint)) { return $false }
        $dir = $dir.Parent
    }
    $leaf = ConvertTo-PlainName (Split-Path $Path -Leaf)
    if (-not $leaf -or $leaf -in $script:SharedNames) { return $false }
    $roots = @(Get-LeftoverRoots)
    foreach ($r in $roots) { if ($Path -eq $r.TrimEnd('\') -or (Test-Inside $r $Path)) { return $false } }
    # найдовший корінь першим: %LOCALAPPDATA%\Programs лежить усередині %LOCALAPPDATA%
    $base = $roots | Where-Object { Test-Inside $Path $_ } | Sort-Object Length -Descending | Select-Object -First 1
    if ($base) {
        $parts = @($Path.Substring($base.TrimEnd('\').Length + 1) -split '\\')
        $first = ConvertTo-PlainName $parts[0]
        # у папках великих видавців чіпаємо лише вкладену папку самої програми
        if ($first -in 'microsoft', 'windows', 'windowsapps', 'modifiablewindowsapps', 'packages', 'packagecache', 'commonfiles', 'temp', 'windowsdefender', 'windowsnt') { return $false }
    } else {
        if ((Test-Inside $Path $env:SystemRoot) -or $Path -eq $env:SystemRoot) { return $false }
        if (Test-Inside $Path (Split-Path $env:USERPROFILE)) { return $false }
        # поза звичними місцями назва папки має збігатися з назвою програми
        if ($leaf -notin $Names) { return $false }
    }
    foreach ($f in $Others.Folders) { if ($f -eq $Path -or (Test-Inside $f $Path) -or (Test-Inside $Path $f)) { return $false } }
    foreach ($f in $Others.Files) { if (Test-Inside $f $Path) { return $false } }
    return $true
}

function Get-AppNames($App, $Others) {
    $base = Get-AppBaseName $App.DisplayName; $publisher = Get-PublisherName $App.Publisher
    $full = ConvertTo-PlainName $base
    # на ПК є інша версія цієї програми: її дані спільні, шукати за назвою не можна
    $shared = $full -in $Others.Names
    $own = @(); $nested = @()
    if (-not $shared -and $full.Length -ge 3 -and $full -notin $script:SharedNames) { $own += $full }
    if (-not $shared -and $publisher) {
        $nested += $own
        # «Mozilla Firefox» зберігає дані в Mozilla\Firefox
        if ($base.StartsWith("$publisher ", [StringComparison]::OrdinalIgnoreCase)) {
            $short = ConvertTo-PlainName $base.Substring($publisher.Length)
            if ($short.Length -ge 3 -and $short -notin $script:SharedNames) { $nested += $short }
        }
    }
    return @{ Own = @($own); Nested = @($nested); Publisher = ConvertTo-PlainName $publisher }
}

function New-Leftover([string]$Kind, [string]$Path, [string]$Label, [bool]$Sure, [string]$Value = '', [long]$Size = 0) {
    @{ Kind = $Kind; Path = $Path; Label = $Label; Sure = $Sure; Value = $Value; Size = $Size }
}

function Find-Leftovers($App) {
    $others = Get-OtherApps $App.Key
    $names = Get-AppNames $App $others
    $all = @($names.Own) + @($names.Nested) | Select-Object -Unique
    $found = New-Object Collections.ArrayList; $seen = @{}

    # папка самої програми
    $places = @([Environment]::ExpandEnvironmentVariables([string]$App.InstallLocation).Trim(' "'))
    # значок і команда видалення гри лежать у папці лаунчера: вона потрібна іншим іграм
    foreach ($c in $(if (-not (Test-LauncherApp $App)) { $App.DisplayIcon, $App.UninstallString })) {
        $f = Get-CommandPath ([string]$c)
        if ($f -and $f -match '^[A-Za-z]:\\' ) { $places += Split-Path $f }
    }
    # з «Foo\bin» піднімаємося до «Foo»; вкладені папки окремо не показуємо
    $places = @(foreach ($p in $places) {
        if (-not $p) { continue }
        $p = $p.TrimEnd('\'); $up = $p
        while ($up.Length -gt 3) { if ((ConvertTo-PlainName (Split-Path $up -Leaf)) -in $all) { $p = $up; break }; $up = Split-Path $up }
        $p
    }) | Select-Object -Unique | Sort-Object Length
    foreach ($p in $places) {
        if (@($seen.Keys | Where-Object { Test-Inside $p $_ }).Count) { continue }
        if (-not $p -or -not (Test-LeftoverFolder $p $all $others)) { continue }
        $p = [IO.Path]::GetFullPath($p).TrimEnd('\')
        if ($seen[$p]) { continue }
        $seen[$p] = $true
        [void]$found.Add((New-Leftover 'folder' $p 'Папка програми' ((ConvertTo-PlainName (Split-Path $p -Leaf)) -in $all) '' (Get-FolderSize $p)))
    }

    # папки з такою самою назвою: у них зазвичай налаштування, профілі та збереження
    foreach ($r in Get-LeftoverRoots) {
        $match = @()
        foreach ($d in @(Get-ChildItem -LiteralPath $r -Directory -Force -ErrorAction SilentlyContinue)) {
            $plain = ConvertTo-PlainName $d.Name
            if ($plain -in $names.Own) { $match += $d.FullName }
            if ($names.Publisher -and $plain -eq $names.Publisher -and $plain -ne 'microsoft') {
                $match += @(Get-ChildItem -LiteralPath $d.FullName -Directory -Force -ErrorAction SilentlyContinue | Where-Object { (ConvertTo-PlainName $_.Name) -in $names.Nested } | ForEach-Object { $_.FullName })
            }
        }
        foreach ($p in $match) {
            if ($seen[$p] -or @($seen.Keys | Where-Object { (Test-Inside $p $_) -or (Test-Inside $_ $p) }).Count -or -not (Test-LeftoverFolder $p $all $others)) { continue }
            $seen[$p] = $true
            $program = $r -in $env:ProgramFiles, ${env:ProgramFiles(x86)}, (Join-Path $env:LOCALAPPDATA 'Programs')
            [void]$found.Add((New-Leftover 'folder' $p $(if ($program) { 'Папка програми' } else { 'Налаштування та дані' }) $program '' (Get-FolderSize $p)))
        }
    }

    # ярлики та автозавантаження, які вели до видалених файлів
    $homes = @($places | Where-Object { $_ -and (Test-LeftoverFolder $_ $all $others -Missing) })
    $isDead = { param($Target) $Target -match '^[A-Za-z]:\\' -and -not (Test-Path -LiteralPath $Target) -and @($homes | Where-Object { Test-Inside $Target $_ }).Count }
    try {
        $shell = New-Object -ComObject WScript.Shell
        $menus = @([Environment]::GetFolderPath('StartMenu'), [Environment]::GetFolderPath('CommonStartMenu'), [Environment]::GetFolderPath('Desktop'), [Environment]::GetFolderPath('CommonDesktopDirectory')) | Where-Object { $_ }
        foreach ($l in @(Get-ChildItem -LiteralPath $menus -Filter *.lnk -File -Recurse -ErrorAction SilentlyContinue)) {
            $target = try { [string]$shell.CreateShortcut($l.FullName).TargetPath } catch { '' }
            if (& $isDead $target) { [void]$found.Add((New-Leftover 'file' $l.FullName 'Ярлик, який уже нікуди не веде' $true)) }
        }
    } catch { }
    foreach ($run in 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Run', 'HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Run', 'HKLM:\SOFTWARE\WOW6432Node\Microsoft\Windows\CurrentVersion\Run') {
        if (-not (Test-Path -LiteralPath $run)) { continue }
        $key = Get-Item -LiteralPath $run
        foreach ($v in $key.GetValueNames()) {
            if ($v -and (& $isDead (Get-StartupTarget ([string]$key.GetValue($v))))) { [void]$found.Add((New-Leftover 'regvalue' $run "Автозавантаження: $v" $true $v)) }
        }
    }

    # налаштування в реєстрі
    foreach ($r in 'HKCU:\Software', 'HKLM:\SOFTWARE', 'HKLM:\SOFTWARE\WOW6432Node') {
        foreach ($k in @(Get-ChildItem -LiteralPath $r -ErrorAction SilentlyContinue)) {
            $plain = ConvertTo-PlainName $k.PSChildName
            if ($plain -in $names.Own) { [void]$found.Add((New-Leftover 'regkey' "$r\$($k.PSChildName)" 'Налаштування в реєстрі' $false)) }
            elseif ($names.Publisher -and $plain -eq $names.Publisher -and $plain -ne 'microsoft') {
                foreach ($s in @(Get-ChildItem -LiteralPath "$r\$($k.PSChildName)" -ErrorAction SilentlyContinue)) {
                    if ((ConvertTo-PlainName $s.PSChildName) -in $names.Nested) { [void]$found.Add((New-Leftover 'regkey' "$r\$($k.PSChildName)\$($s.PSChildName)" 'Налаштування в реєстрі' $false)) }
                }
            }
        }
    }
    # деінсталятора немає: лишився тільки рядок у списку програм
    if (Test-Path -LiteralPath $App.Key) { [void]$found.Add((New-Leftover 'regkey' $App.Key 'Запис у списку встановлених програм' $true)) }
    return $found.ToArray()
}

# Чекає на деінсталятор разом із його дочірніми процесами: багато з них копіюють себе
# в Temp і одразу завершують перший процес. Повертає removed, kept або cancel.
function Wait-Uninstaller($Process, [string]$Key) {
    $known = @{ [int]$Process.Id = $true }; $start = (Get-Date).AddSeconds(-5); $gone = $null; $idle = 0
    while ($true) {
        if ($script:Ctl -and (Test-Path -LiteralPath "$($script:Ctl).cancel")) { return 'cancel' }
        $alive = -not $Process.HasExited
        try {
            $list = @(Get-CimInstance Win32_Process -Property ProcessId, ParentProcessId, CreationDate -ErrorAction Stop | Where-Object { $_.CreationDate -ge $start })
            do {
                $new = @($list | Where-Object { $known[[int]$_.ParentProcessId] -and -not $known[[int]$_.ProcessId] })
                foreach ($p in $new) { $known[[int]$p.ProcessId] = $true }
            } while ($new.Count)
            if (@($list | Where-Object { $known[[int]$_.ProcessId] }).Count) { $alive = $true }
        } catch { }
        if (-not (Test-Path -LiteralPath $Key)) {
            if (-not $gone) { $gone = Get-Date }
            # деякі деінсталятори наприкінці відкривають браузер і чекають на нього
            if (-not $alive -or ((Get-Date) - $gone).TotalSeconds -gt 15) { return 'removed' }
        } elseif ($alive) { $idle = 0 } else { $idle++; if ($idle -ge 4) { return 'kept' } }
        Start-Sleep -Seconds 1
    }
}

# Ігри Steam, Epic Games, Ubisoft і Riot видаляє лаунчер: команда лише відкриває його вікно
function Test-LauncherApp($App) {
    $cmd = [string]$App.UninstallString
    return $cmd -match '(?i)(?:^|[\s"])(?!https?:)[a-z][a-z.+-]+://' -or $cmd -match '(?i)\\RiotClientServices\.exe"?\s+\S'
}

# Чекає, доки лаунчер прибере гру зі списку встановлених: сам він після цього лишається відкритим.
# Повертає removed, late (за $Minutes хвилин нічого не змінилося) або cancel
function Wait-Launcher($App, [int]$Minutes = 10) {
    $stop = { $script:Ctl -and (Test-Path -LiteralPath "$($script:Ctl).cancel") }
    $end = (Get-Date).AddMinutes($Minutes); $said = [datetime]::MinValue
    while (Test-Path -LiteralPath $App.Key) {
        if (& $stop) { return 'cancel' }
        if ((Get-Date) -gt $end) { return 'late' }
        if (((Get-Date) - $said).TotalSeconds -ge 5) { $said = Get-Date; [Console]::Out.WriteLine('##W|0|Підтвердьте видалення у вікні лаунчера. Чекаю, доки гра зникне. Якщо передумали, натисніть «Зупинити».'); [Console]::Out.Flush() }
        Start-Sleep -Seconds 1
    }
    # запис уже зник, але файли лаунчер може ще видаляти: чекаємо, доки папка зникне або перестане меншати
    $folder = [Environment]::ExpandEnvironmentVariables([string]$App.InstallLocation).Trim(' "')
    $end = (Get-Date).AddMinutes(5); $size = [long]-1; $same = 0
    while ($folder -and $same -lt 3 -and (Get-Date) -lt $end -and (Test-Path -LiteralPath $folder) -and -not (& $stop)) {
        [Console]::Out.WriteLine('##W|0|Чекаю, доки лаунчер видалить файли гри…'); [Console]::Out.Flush()
        $now = [long](Get-FolderSize $folder); if ($now -eq $size) { $same++ } else { $same = 0; $size = $now }
        Start-Sleep -Seconds 2
    }
    return 'removed'
}

function Send-UninstallResult($App, [bool]$Removed, $Items, [string]$Note = '') {
    $json = ConvertTo-Json -InputObject @{ Name = $App.DisplayName; Removed = $Removed; Note = $Note; Items = @($Items); App = $App } -Depth 5 -Compress
    [Console]::Out.WriteLine("##U|$([Convert]::ToBase64String([Text.Encoding]::UTF8.GetBytes($json)))"); [Console]::Out.Flush()
}

# Видаляє вибрані програми одну за одною
function Uninstall-Apps($Apps) {
    $script:LogPath = Join-Path $LogDir "ApexTune_uninstall_$(Get-Date -Format 'yyyyMMdd_HHmmss').txt"
    $n = 0; $total = @($Apps).Count
    foreach ($app in $Apps) {
        if (-not (Wait-JobControl)) { break }
        $label = "Видалення: $($app.DisplayName)"
        [Console]::Out.WriteLine("##P|$n|$total|RUN|$label"); [Console]::Out.Flush()
        Uninstall-App $app
        $n++
        [Console]::Out.WriteLine("##P|$n|$total|DONE|$label"); [Console]::Out.Flush()
    }
    foreach ($app in @($Apps) | Select-Object -Skip $n) { Send-UninstallResult $app $false @() 'Скасовано.' }
}

function Uninstall-App($App) {
    Log "> Видалення: $($App.DisplayName)" 'Cyan'
    try {
        if ($App.Kind -eq 'store') {
            # дані програми Windows прибирає разом із пакетом
            Remove-AppxPackage -Package $App.Key -ErrorAction Stop
            Log '    Програму видалено.' 'Green'
            Send-UninstallResult $App $true @()
            return
        }
        $cmd = [Environment]::ExpandEnvironmentVariables($App.UninstallString).Trim()
        if ($App.WindowsInstaller -eq 1 -and $App.Key -match '\{[0-9A-Fa-f-]{36}\}$') { $exe = 'msiexec.exe'; $arg = "/x $($Matches[0])" }
        elseif ($cmd -match '^"([^"]+)"\s*(.*)$' -or $cmd -match '^(.+?\.exe)(?:\s+(.*))?$') { $exe = $Matches[1]; $arg = $Matches[2] }
        else { $exe = $env:ComSpec; $arg = "/c $cmd" }
        if ($exe -match '^[A-Za-z]:\\' -and -not (Test-Path -LiteralPath $exe)) {
            Log "    Деінсталятора вже немає: $exe. Шукаю, що лишилося." 'Yellow'
            $state = 'removed'
        } else {
            $p = @{ FilePath = $exe }
            if ($arg) { $p.ArgumentList = $arg }
            $process = Start-Process @p -PassThru -ErrorAction Stop
            if (Test-LauncherApp $App) {
                Log '    Завершіть видалення у вікні лаунчера.' 'Yellow'
                $state = Wait-Launcher $App
            } else {
                Log '    Завершіть видалення у вікні деінсталятора.'
                $state = Wait-Uninstaller $process $App.Key
            }
        }
        if ($state -eq 'late') { Log '    Гра досі у списку встановлених: видалення в лаунчері не підтверджено або ще триває. Залишки не шукаю.' 'DarkYellow'; Send-UninstallResult $App $false @() 'Гра досі у списку встановлених. Завершіть видалення в лаунчері.'; return }
        if ($state -eq 'cancel') { Log '    Очікування зупинено. Вікно деінсталятора можна закрити самостійно.' 'DarkYellow'; Send-UninstallResult $App $false @() 'Очікування зупинено.'; return }
        if ($state -eq 'kept') { Log '    Програма ще у списку встановлених: видалення скасовано або не завершено. Залишки не шукаю.' 'DarkYellow'; Send-UninstallResult $App $false @() 'Видалення скасовано або не завершено.'; return }
        Log '    Шукаю залишки…'
        $items = @(Find-Leftovers $App)
        Log $(if ($items.Count) { "    Знайдено залишків: $($items.Count)." } else { '    Залишків не знайдено.' }) 'Green'
        foreach ($i in $items) { Log "      $($i.Path) $($i.Value)" }
        Send-UninstallResult $App $true $items
    } catch {
        Log "    Помилка: $($_.Exception.Message)" 'Red'
        Send-UninstallResult $App $false @() $_.Exception.Message
    }
}

function Export-RegKey([string]$Path, [string]$File) {
    $null = & reg.exe export (Get-Item -LiteralPath $Path -ErrorAction Stop).Name $File /y 2>&1
    if (-not (Test-Path -LiteralPath $File)) { throw 'не вдалося зберегти копію, тому нічого не видалено.' }
}

# Remove-ItemProperty сприймає дужки в назві як шаблон, тому напряму
function Remove-RegValue([string]$Path, [string]$Name) {
    $native = (Get-Item -LiteralPath $Path -ErrorAction Stop).Name
    $hive = if ($native -like 'HKEY_CURRENT_USER\*') { [Microsoft.Win32.Registry]::CurrentUser } else { [Microsoft.Win32.Registry]::LocalMachine }
    $key = $hive.OpenSubKey($native.Substring($native.IndexOf('\') + 1), $true)
    try { $key.DeleteValue($Name, $true) } finally { $key.Close() }
}

# Переносить файл або папку в Кошик без власних вікон Windows
function Move-ToRecycleBin([string]$Path) {
    $api = Get-BinApi; $m = [Runtime.InteropServices.Marshal]; $wide = [IntPtr]::Size -eq 8
    # SHFILEOPSTRUCTW: дія, шлях із двома нулями наприкінці, прапорці. У 32-розрядному процесі поля стоять щільно
    $op = $m::AllocHGlobal(56); $from = $m::StringToHGlobalUni("$Path`0`0")
    try {
        for ($i = 0; $i -lt 56; $i += 4) { $m::WriteInt32($op, $i, 0) }
        # видалити; у Кошик, без запитань, без вікна прогресу, без вікон помилок
        $m::WriteInt32($op, $(if ($wide) { 8 } else { 4 }), 3)
        $m::WriteIntPtr($op, $(if ($wide) { 16 } else { 8 }), $from)
        $m::WriteInt16($op, $(if ($wide) { 32 } else { 16 }), [int16](0x40 -bor 0x10 -bor 0x4 -bor 0x400))
        $code = $api::SHFileOperationW($op)
    } finally { $m::FreeHGlobal($op); $m::FreeHGlobal($from) }
    if (Test-Path -LiteralPath $Path) { throw "файл зайнятий іншою програмою або немає доступу (код $code)." }
}

# $Batch: по одному @{ App; Items } на кожну видалену програму
function Remove-AllLeftovers($Batch) {
    $script:LogPath = Join-Path $LogDir "ApexTune_uninstall_$(Get-Date -Format 'yyyyMMdd_HHmmss').txt"
    $total = 0; foreach ($b in $Batch) { $total += @($b.Items).Count }
    $n = 0
    foreach ($b in $Batch) { Remove-Leftovers $b.App @($b.Items) $n $total; $n += @($b.Items).Count }
}

function Remove-Leftovers($App, $Chosen, [int]$Done, [int]$Total) {
    Log "> Залишки: $($App.DisplayName)" 'Cyan'
    # перевіряємо все ще раз: за цей час на ПК могла з'явитися інша програма
    $allowed = @(Find-Leftovers $App | ForEach-Object { "$($_.Kind)|$($_.Path)|$($_.Value)" })
    $backup = Join-Path $BackupRoot ("Uninstall_{0}_{1}" -f (Get-Date -Format 'yyyyMMdd_HHmmss'), ($App.DisplayName -replace '[^\p{L}\p{Nd}._-]+', '_'))
    $n = $Done
    foreach ($i in $Chosen) {
        if (-not (Wait-JobControl)) { break }
        $name = if ($i.Value) { "$($i.Path): $($i.Value)" } else { $i.Path }
        [Console]::Out.WriteLine("##P|$n|$total|RUN|$name"); [Console]::Out.Flush()
        Start-Step
        try {
            if ("$($i.Kind)|$($i.Path)|$($i.Value)" -notin $allowed) { throw 'пропущено, бо цього вже немає або це потрібно іншій програмі.' }
            if ($i.Kind -in 'folder', 'file') {
                Move-ToRecycleBin $i.Path
                # порожня папка видавця більше не потрібна
                $parent = Split-Path $i.Path
                if ($i.Kind -eq 'folder' -and (ConvertTo-PlainName (Split-Path $parent -Leaf)) -eq (ConvertTo-PlainName (Get-PublisherName $App.Publisher)) -and -not @(Get-ChildItem -LiteralPath $parent -Force).Count) {
                    try { [IO.Directory]::Delete($parent, $false) } catch { }
                }
                Log "    У Кошику: $name" 'Green'
            } else {
                $null = New-Item -ItemType Directory -Path $backup -Force
                $file = Join-Path $backup ("{0:00}.reg" -f ($n + 1))
                Export-RegKey $i.Path $file
                if ($i.Kind -eq 'regvalue') { Remove-RegValue $i.Path $i.Value }
                else { Remove-Item -LiteralPath $i.Path -Recurse -Force -ErrorAction Stop }
                Log "    Видалено з реєстру: $name. Копія: $file" 'Green'
            }
        } catch { Log "    Не вдалося: $($_.Exception.Message)" 'DarkYellow' }
        $null = Complete-Step $name $name
        $n++
        [Console]::Out.WriteLine("##P|$n|$total|DONE|$name"); [Console]::Out.Flush()
    }
}

# --- частина головного вікна ---

# Що зробити із залишками. Повертає вибрані; порожньо означає «нічого не чіпати»
function Show-Leftovers([string]$Name, $Found) {
    $w = New-AppDialog "Залишки після «$Name»" 'Програму видалено, але дещо лишилося. Папки з налаштуваннями та даними не позначено: у них можуть бути збереження й профілі. Папки та ярлики потраплять у Кошик, а для реєстру збережеться копія.' 760
    $checks = @()
    foreach ($i in $Found) {
        $c = New-Object Windows.Controls.CheckBox
        $c.Style = $w.FindResource('PlainCheck'); $c.IsChecked = [bool]$i.Sure; $c.Tag = $i
        $box = New-Object Windows.Controls.StackPanel
        $title = New-Object Windows.Controls.TextBlock
        $title.Text = if ($i.Size) { "$($i.Label)  ·  $(Format-Size $i.Size)" } else { [string]$i.Label }
        $title.FontSize = 14
        $path = New-Object Windows.Controls.TextBlock
        $path.Text = [string]$i.Path -replace '^.*Registry::', ''; $path.FontSize = 12; $path.Foreground = $Theme.Muted; $path.TextWrapping = 'Wrap'
        [void]$box.Children.Add($title); [void]$box.Children.Add($path)
        $c.Content = $box
        [Windows.Automation.AutomationProperties]::SetName($c, "$($i.Label) $($i.Path)")
        [void]$w.FindName('Body').Children.Add($c)
        $checks += $c
    }
    Add-DialogButton $w 'Залишити все' '' -Cancel
    Add-DialogButton $w 'Прибрати позначене' 'ok' -Primary
    [void]$w.ShowDialog()
    if ($w.Tag -ne 'ok') { return @() }
    return @($checks | Where-Object { $_.IsChecked } | ForEach-Object { $_.Tag })
}

# Програми з Microsoft Store, які мають ярлик у «Пуску». Складники Windows і бібліотеки сюди не потрапляють
$StoreScan = {
    param($InfoCode)
    $info = [scriptblock]::Create($InfoCode)
    $titles = @{}
    foreach ($s in @(Get-StartApps -ErrorAction SilentlyContinue)) { if ([string]$s.AppID -match '^([^!\\]+)!') { if (-not $titles[$Matches[1]]) { $titles[$Matches[1]] = [string]$s.Name } } }
    foreach ($p in @(Get-AppxPackage -ErrorAction SilentlyContinue)) {
        if ($p.IsFramework -or $p.NonRemovable -or $p.IsResourcePackage -or [string]$p.SignatureKind -eq 'System' -or -not $titles[$p.PackageFamilyName]) { continue }
        # без них не працюють сам магазин, winget і захист Windows
        if ($p.Name -in 'Microsoft.WindowsStore', 'Microsoft.StorePurchaseApp', 'Microsoft.DesktopAppInstaller', 'Microsoft.SecHealthUI') { continue }
        $about = & $info $p
        [pscustomobject]@{ Kind = 'store'; DisplayName = $titles[$p.PackageFamilyName]; Publisher = $about.Company; DisplayVersion = [string]$p.Version; Logo = $about.Logo; Key = [string]$p.PackageFullName }
    }
}

# Що запам'ятати про програму для фонового завдання
function ConvertTo-UninstallJob($App) {
    if ($App.Kind -eq 'store') { return @{ Kind = 'store'; DisplayName = [string]$App.DisplayName; Publisher = [string]$App.Publisher; Key = [string]$App.Key } }
    return @{
        Kind = 'win'; DisplayName = [string]$App.DisplayName; Publisher = [string]$App.Publisher; Key = [string]$App.PSPath; UninstallString = [string]$App.UninstallString
        DisplayIcon = [string]$App.DisplayIcon; InstallLocation = [string]$App.InstallLocation; WindowsInstaller = [int]$App.WindowsInstaller
    }
}

$script:AskUninstall = {
    param($Apps)
    if (-not $script:StartGuiJob -or -not @($Apps).Count) { return }
    $names = @($Apps | ForEach-Object { $_.DisplayName })
    $text = if ($names.Count -eq 1) { "Видалити «$($names[0])»?" } else { "Видалити програми: $($names.Count)?`n`n•  $($names -join "`n•  ")" }
    $classic = @($Apps | Where-Object { $_.Kind -ne 'store' }).Count
    if ($classic) { $text += "`n`nСпершу $(if ($names.Count -eq 1) { 'відкриється деінсталятор самої програми' } else { 'по черзі відкриються деінсталятори самих програм' }). Потім ApexTune знайде залишки й спитає, що з них прибрати." }
    if ($classic -lt $names.Count) { $text += "`n`nПрограми з Microsoft Store видаляються одразу, разом із їхніми даними." }
    $icon = 'Question'
    if (@($names | Where-Object { $_ -match '(?i)Visual C\+\+|\.NET|WebView2|DirectX|Runtime|Driver|драйвер' }).Count) { $text += "`n`nСеред вибраного є компонент, потрібний іншим програмам. Без нього вони можуть не запускатися."; $icon = 'Warning' }
    if ((Show-Msg $text 'ApexTune' 'YesNo' $icon) -ne 'Yes') { return }
    & $script:StartGuiJob @{ Action = 'uninstall'; Uninstall = @($Apps | ForEach-Object { ConvertTo-UninstallJob $_ }) }
}

$script:LoadImage = {
    param([string]$Path)
    $image = New-Object Windows.Media.Imaging.BitmapImage
    $image.BeginInit(); $image.CacheOption = 'OnLoad'; $image.DecodePixelWidth = 56; $image.UriSource = [uri]$Path; $image.EndInit()
    return $image
}

$script:UpdateUninstall = {
    $n = @($script:InstalledChecks | Where-Object { $_.IsChecked }).Count
    $script:UninstallBtn.Content = if ($n) { "Видалити вибрані ($n)" } else { 'Видалити вибрані' }
    $script:UninstallBtn.IsEnabled = $n -gt 0
    $script:UninstallNone.IsEnabled = $n -gt 0
}

function New-InstalledCard($Panel, $app) {
    $row = New-Object Windows.Controls.DockPanel
    $check = New-Object Windows.Controls.CheckBox
    $check.Style = $Panel.FindResource('PlainCheck'); $check.VerticalAlignment = 'Center'; $check.Margin = '0,0,6,0'; $check.Tag = $app
    [Windows.Automation.AutomationProperties]::SetName($check, "Вибрати $($app.DisplayName)")
    $check.Add_Checked($script:UpdateUninstall); $check.Add_Unchecked($script:UpdateUninstall)
    [void]$row.Children.Add($check)
    $icon = New-IconTile $app.DisplayName $null
    $icon.VerticalAlignment = 'Center'
    [void]$row.Children.Add($icon)
    $script:IconQueue.Enqueue(@{ Row = $row; App = $app })
    $btn = New-Object Windows.Controls.Button
    $btn.Content = 'Видалити'; $btn.FontSize = 13; $btn.Padding = '12,6'; $btn.Margin = '12,0,0,0'; $btn.VerticalAlignment = 'Center'; $btn.Tag = $app
    [Windows.Automation.AutomationProperties]::SetName($btn, "Видалити $($app.DisplayName)")
    [Windows.Controls.DockPanel]::SetDock($btn, 'Right')
    $btn.Add_Click({ & $script:AskUninstall @($this.Tag) })
    [void]$row.Children.Add($btn)
    $info = New-Object Windows.Controls.StackPanel
    $info.VerticalAlignment = 'Center'
    $name = New-Object Windows.Controls.TextBlock
    $name.Text = $app.DisplayName; $name.FontSize = 14; $name.TextTrimming = 'CharacterEllipsis'
    $detail = New-Object Windows.Controls.TextBlock
    $size = if ($app.EstimatedSize -as [long]) { Format-Size ([long]$app.EstimatedSize * 1KB) } else { '' }
    $detail.Text = @($app.Publisher, $app.DisplayVersion, $size | Where-Object { $_ }) -join '  ·  '
    $detail.FontSize = 12; $detail.Foreground = $Theme.Muted; $detail.TextTrimming = 'CharacterEllipsis'; $detail.Margin = '0,2,0,0'
    [void]$info.Children.Add($name); [void]$info.Children.Add($detail)
    [void]$row.Children.Add($info)
    $card = New-Object Windows.Controls.Border
    $card.Background = $Theme.Card; $card.BorderBrush = $Theme.Line; $card.BorderThickness = '1'; $card.CornerRadius = '12'; $card.Padding = '14,9'; $card.Margin = '0,0,0,4'
    $card.Child = $row; $card.Tag = "$($app.DisplayName) $($app.Publisher)"
    $script:InstalledCards += $card; $script:InstalledChecks += $check
    return $card
}

# Додає картки з черги. $Ms: скільки часу на це є, 0 означає «всі одразу»
function Add-InstalledCards([int]$Ms = 0) {
    $view = $script:InstalledView; $pace = [Diagnostics.Stopwatch]::StartNew()
    while ($view.Queue.Count -and (-not $Ms -or $pace.ElapsedMilliseconds -lt $Ms)) { [void]$view.Rows.Children.Add((New-InstalledCard $view.Panel $view.Queue.Dequeue())) }
}

function Show-InstalledNote {
    $view = $script:InstalledView
    $view.Note.Text = if ($null -eq $view.Extra) { "Програм: $($view.Count). Шукаю програми з Microsoft Store…" } else { "Програм: $($view.Count), з Microsoft Store: $($view.Extra)." }
}

function Show-InstalledPage($Panel) {
    $script:Links = $null   # ярлики могли змінитися
    if ($script:IconTimer) { $script:IconTimer.Stop() }
    $Panel.Children.Clear()
    $script:InstalledCards = @(); $script:InstalledChecks = @(); $script:StoreHead = $null; $script:IconQueue = New-Object Collections.Queue
    $note = New-Object Windows.Controls.TextBlock
    $note.Text = 'Читаю список програм…'
    $note.TextWrapping = 'Wrap'; $note.FontSize = 13; $note.Foreground = $Theme.Muted; $note.Margin = '0,0,0,10'
    [void]$Panel.Children.Add($note)
    $rows = New-Object Windows.Controls.StackPanel
    [void]$Panel.Children.Add($rows)
    $store = New-Object Windows.Controls.StackPanel
    [void]$Panel.Children.Add($store)
    $script:InstalledView = @{ Panel = $Panel; Note = $note; Rows = $rows; Store = $store; Count = 0; Extra = $null; Listed = $false; Queue = New-Object Collections.Queue }
    & $script:UpdateUninstall
    # значки читаються з файлів програм, тому з'являються вже після списку
    $script:IconTimer = New-Object Windows.Threading.DispatcherTimer([Windows.Threading.DispatcherPriority]::Background)
    $script:IconTimer.Interval = [TimeSpan]::FromMilliseconds(15)
    $script:IconTimer.Add_Tick({
        # спершу картки, по кілька за раз: вікно весь час відповідає
        if ($script:InstalledView.Queue.Count) { Add-InstalledCards 15; return }
        if (-not $script:IconQueue.Count) { $this.Stop(); return }
        $q = $script:IconQueue.Dequeue()
        try {
            $source = if ($q.App.Kind -eq 'store') { if ($q.App.Logo) { & $script:LoadImage $q.App.Logo } } else { Get-LocalIcon $q.App }
            if ($source) { $new = New-IconTile $q.App.DisplayName $source; $new.VerticalAlignment = 'Center'; $q.Row.Children.RemoveAt(1); $q.Row.Children.Insert(1, $new) }
        } catch { }
    })
    Start-Background { Get-InstalledApps } @() {
        param($Result, $Failure)
        $view = $script:InstalledView
        if ($view.Listed -or -not $view.Panel.Children.Contains($view.Rows)) { return }
        $view.Listed = $true; $view.Count = $Result.Count
        foreach ($app in $Result) { $view.Queue.Enqueue($app) }
        # перший екран видно одразу
        Add-InstalledCards 40
        Show-InstalledNote
        if ($Failure) { $view.Note.Text = "Не вдалося прочитати список програм: $Failure" }
        if ($script:ShowInstalled) { & $script:ShowInstalled }
        $script:IconTimer.Start()
    } @('Get-InstalledApps') @{ UninstallKeys = $script:UninstallKeys } 60
    Start-Background $StoreScan @($PackageInfo.ToString()) {
        param($Result)
        $view = $script:InstalledView
        # сторінку вже побудовано заново: результат стосується старої
        if ($view.Done -or -not $view.Panel.Children.Contains($view.Store)) { return }
        $view.Done = $true
        $view.Extra = $Result.Count; if ($view.Listed) { Show-InstalledNote }
        if (-not $Result.Count) { return }
        $script:StoreHead = New-Object Windows.Controls.TextBlock
        $script:StoreHead.Text = 'Microsoft Store'; $script:StoreHead.FontWeight = 'SemiBold'; $script:StoreHead.FontSize = 14; $script:StoreHead.Foreground = $Theme.Soft; $script:StoreHead.Margin = '4,14,0,8'
        [void]$view.Store.Children.Add($script:StoreHead)
        foreach ($app in $Result | Sort-Object DisplayName) { [void]$view.Store.Children.Add((New-InstalledCard $view.Panel $app)) }
        if ($script:FilterInstalled) { & $script:FilterInstalled }
        $script:IconTimer.Start()
    }
}

function Select-InstalledCards([string]$Query) {
    if ($script:StoreHead) { $script:StoreHead.Visibility = if ($Query) { 'Collapsed' } else { 'Visible' } }
    # шукати треба серед усіх програм, тож решту карток додаємо зараз
    if ($Query -and $script:InstalledView) { Add-InstalledCards }
    # список ще читається: «Нічого не знайдено» було б неправдою
    if (-not $Query -and $script:InstalledView -and -not $script:InstalledView.Listed) { return 1 }
    $shown = 0
    foreach ($c in $script:InstalledCards) {
        $ok = -not $Query -or $c.Tag.IndexOf($Query, [StringComparison]::CurrentCultureIgnoreCase) -ge 0
        $c.Visibility = if ($ok) { 'Visible' } else { 'Collapsed' }
        if ($ok) { $shown++ }
    }
    return $shown
}
