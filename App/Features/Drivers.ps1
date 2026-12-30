# Копія драйверів перед перевстановленням Windows.
# Разом із драйверами зберігаємо сам ApexTune і папку Setup: на чистій Windows інтернету може не бути,
# тож програма має запускатися просто з флешки. Готова копія: <диск>\ApexTune\Setup\Drivers.
$DriverDir = Join-Path $SetupDir 'Drivers'

function Get-BoardName {
    try { $b = Get-CimInstance Win32_BaseBoard -ErrorAction Stop; return "$($b.Manufacturer) $($b.Product)".Trim() } catch { return '' }
}

# Відомості про копію або $null. Приймає і папку Drivers, і будь-яку папку над нею з ApexTune
function Get-DriverCopy([string]$Path) {
    foreach ($dir in $Path, (Join-Path $Path 'Drivers'), (Join-Path $Path 'Setup\Drivers'), (Join-Path $Path 'ApexTune\Setup\Drivers')) {
        $file = Join-Path $dir 'drivers.json'
        if (-not (Test-Path -LiteralPath $file)) { continue }
        try { $info = Get-Content -LiteralPath $file -Raw -Encoding UTF8 -ErrorAction Stop | ConvertFrom-Json } catch { continue }
        return @{ Dir = $dir; Board = [string]$info.Board; Created = [string]$info.Created; Count = [int]$info.Count }
    }
    return $null
}

function Copy-ProgramTo([string]$Target) {
    if ([IO.Path]::GetFullPath($Target).TrimEnd('\') -eq [IO.Path]::GetFullPath($Root).TrimEnd('\')) { return }
    $null = New-Item -ItemType Directory -Path (Join-Path $Target 'Setup') -Force -ErrorAction Stop
    foreach ($p in 'ApexTune.ps1', 'Start.bat', 'App') {
        $old = Join-Path $Target $p
        if (Test-Path -LiteralPath $old) { Remove-Item -LiteralPath $old -Recurse -Force -ErrorAction Stop }
        Copy-Item -LiteralPath (Join-Path $Root $p) -Destination $Target -Recurse -Force -ErrorAction Stop
    }
    foreach ($item in @(Get-ChildItem -LiteralPath $SetupDir -Force -ErrorAction SilentlyContinue | Where-Object { $_.Name -notlike 'Drivers*' })) {
        Copy-Item -LiteralPath $item.FullName -Destination (Join-Path $Target 'Setup') -Recurse -Force -ErrorAction Stop
    }
}

# --- фонові завдання ---
function Save-Drivers([string]$Dest) {
    $script:LogPath = Join-Path $LogDir "ApexTune_drivers_$(Get-Date -Format 'yyyyMMdd_HHmmss').txt"
    Log '> Копія драйверів' 'Cyan'
    [Console]::Out.WriteLine('##P|0|1|RUN|Шукаю встановлені драйвери'); [Console]::Out.Flush()
    Start-Step
    $target = Join-Path $Dest 'ApexTune'
    $final = Join-Path $target 'Setup\Drivers'; $temp = "$final.new"
    $saved = 0
    try {
        # без -All повертає лише драйвери, яких немає в самій Windows
        $list = @(Get-WindowsDriver -Online -ErrorAction Stop | Where-Object { $_.Driver -like 'oem*.inf' })
        if (-not $list.Count) { throw 'Windows не знайшла встановлених драйверів виробників.' }
        $need = Get-FolderSize @($list | ForEach-Object { Split-Path $_.OriginalFileName } | Where-Object { $_ -and (Test-Path -LiteralPath $_) })
        $free = (New-Object IO.DriveInfo ([IO.Path]::GetPathRoot($Dest))).AvailableFreeSpace
        if ($free -lt $need + 200MB) { throw "Для копії потрібно $(Format-Size $need), а вільно лише $(Format-Size $free)." }
        Log "    Драйверів: $($list.Count), разом $(Format-Size $need)."
        Copy-ProgramTo $target
        if (Test-Path -LiteralPath $temp) { Remove-Item -LiteralPath $temp -Recurse -Force -ErrorAction Stop }
        $null = New-Item -ItemType Directory -Path $temp -Force -ErrorAction Stop
        $n = 0
        foreach ($d in $list) {
            if (-not (Wait-JobControl)) { throw 'Скасовано. Попередню копію, якщо вона була, не змінено.' }
            $inf = Split-Path $d.OriginalFileName -Leaf
            $name = "$($d.ProviderName): $inf"
            [Console]::Out.WriteLine("##P|$n|$($list.Count)|RUN|$name"); [Console]::Out.Flush()
            $dir = Join-Path $temp ("{0}_{1}" -f [IO.Path]::GetFileNameWithoutExtension($d.Driver), [IO.Path]::GetFileNameWithoutExtension($inf))
            $null = New-Item -ItemType Directory -Path $dir -Force -ErrorAction Stop
            $null = & pnputil.exe /export-driver $d.Driver $dir 2>&1
            if ($LASTEXITCODE -eq 0 -and @(Get-ChildItem -LiteralPath $dir -Filter *.inf).Count) { $saved++ }
            else { Log "    Не збережено: $name (код $LASTEXITCODE)." 'DarkYellow' }
            $n++
            [Console]::Out.WriteLine("##P|$n|$($list.Count)|DONE|$name"); [Console]::Out.Flush()
        }
        if (-not $saved) { throw 'Жодного драйвера не вдалося зберегти.' }
        [ordered]@{ App = 'ApexTune'; Created = (Get-Date -Format 'dd.MM.yyyy HH:mm'); Board = (Get-BoardName); Windows = [Environment]::OSVersion.Version.ToString(); Count = $saved } |
            ConvertTo-Json | Set-Content -LiteralPath (Join-Path $temp 'drivers.json') -Encoding UTF8 -ErrorAction Stop
        if (Test-Path -LiteralPath $final) { Remove-Item -LiteralPath $final -Recurse -Force -ErrorAction Stop }
        Move-Item -LiteralPath $temp -Destination $final -ErrorAction Stop
        $script:StepInfo = "Збережено драйверів: $saved. Папка: $target"
        Log "    $($script:StepInfo)" 'Green'
    } catch {
        Log "    $($_.Exception.Message)" 'Red'
        Remove-Item -LiteralPath $temp -Recurse -Force -ErrorAction SilentlyContinue
    }
    $null = Complete-Step 'DRIVERS' 'Копія драйверів'
}

function Restore-Drivers([string]$Dir) {
    $script:LogPath = Join-Path $LogDir "ApexTune_drivers_$(Get-Date -Format 'yyyyMMdd_HHmmss').txt"
    Log '> Повернення драйверів' 'Cyan'
    $list = @(Get-ChildItem -LiteralPath $Dir -Filter *.inf -File -Recurse -ErrorAction SilentlyContinue | Sort-Object FullName)
    $n = 0; $done = 0; $idle = 0; $reboot = $false
    Start-Step
    if (-not $list.Count) { Log '    У цій папці немає драйверів (.inf).' 'Red' }
    foreach ($inf in $list) {
        if (-not (Wait-JobControl)) { break }
        [Console]::Out.WriteLine("##P|$n|$($list.Count)|RUN|$($inf.Name)"); [Console]::Out.Flush()
        $text = @(& pnputil.exe /add-driver $inf.FullName /install 2>&1); $code = $LASTEXITCODE
        switch ($code) {
            0       { $done++; Log "    Готово: $($inf.Name)" 'Green' }
            { $_ -in 3010, 1641 } { $done++; $reboot = $true; Log "    Готово, потрібне перезавантаження: $($inf.Name)" 'Green' }
            # підхожого пристрою немає або для нього вже стоїть не гірший драйвер
            259     { $idle++; Log "    Не потрібен або вже стоїть: $($inf.Name)" }
            default { Log "    Не вдалося: $($inf.Name) (код $code). $(@($text | Where-Object { "$_".Trim() } | Select-Object -Last 1))" 'DarkYellow' }
        }
        $n++
        [Console]::Out.WriteLine("##P|$n|$($list.Count)|DONE|$($inf.Name)"); [Console]::Out.Flush()
    }
    if ($list.Count) { $script:StepInfo = "Встановлено: $done, не потрібні: $idle.$(if ($reboot -or $done) { ' Перезавантажте ПК.' })" }
    $null = Complete-Step 'DRIVERS' 'Повернення драйверів'
}

# --- частина головного вікна ---
# Куди зберегти копію. Повертає папку або порожній рядок
function Show-DriverTarget {
    $w = New-AppDialog 'Куди зберегти копію драйверів' "Найкраще флешка або інший диск: під час перевстановлення системний диск зазвичай очищають, і копія на ньому зникне.`n`nНа вибраному диску з'явиться папка ApexTune: драйвери, сама програма та ваші файли з Setup. На новій Windows запустіть звідти Start.bat, інтернет для цього не потрібен." 560
    $list = New-Object Windows.Controls.ListBox
    $drives = @([IO.DriveInfo]::GetDrives() | Where-Object { $_.IsReady -and [string]$_.DriveType -in 'Fixed', 'Removable' } |
        Sort-Object @{ Expression = { $_.Name.TrimEnd('\') -eq $env:SystemDrive } }, @{ Expression = { [string]$_.DriveType -ne 'Removable' } }, Name)
    foreach ($d in $drives) {
        $item = New-Object Windows.Controls.ListBoxItem
        $system = $d.Name.TrimEnd('\') -eq $env:SystemDrive
        $kind = if ($system) { 'системний диск, копію треба буде перенести' } elseif ([string]$d.DriveType -eq 'Removable') { 'флешка' } else { 'інший диск' }
        $item.Content = "$($d.Name.TrimEnd('\'))  $($d.VolumeLabel)  ·  $kind  ·  вільно $(Format-Size $d.AvailableFreeSpace)"
        $item.Tag = $d.Name
        if ($system) { $item.Foreground = $Theme.Warn }
        [void]$list.Items.Add($item)
    }
    $list.SelectedIndex = 0
    [void]$w.FindName('Body').Children.Add($list)
    Add-DialogButton $w 'Скасувати' '' -Cancel
    Add-DialogButton $w 'Зберегти' 'ok' -Primary
    [void]$w.ShowDialog()
    if ($w.Tag -ne 'ok' -or -not $list.SelectedItem) { return '' }
    return [string]$list.SelectedItem.Tag
}

# Звідки повернути драйвери, якщо поруч із програмою копії немає
function Select-DriverFolder {
    Add-Type -AssemblyName System.Windows.Forms
    $dlg = New-Object Windows.Forms.FolderBrowserDialog
    $dlg.Description = 'Виберіть папку ApexTune на флешці або іншому диску'
    $dlg.ShowNewFolderButton = $false
    if ([string]$dlg.ShowDialog() -ne 'OK') { return $null }
    $copy = Get-DriverCopy $dlg.SelectedPath
    if ($copy) { return $copy }
    if (@(Get-ChildItem -LiteralPath $dlg.SelectedPath -Filter *.inf -File -Recurse -ErrorAction SilentlyContinue | Select-Object -First 1).Count) {
        return @{ Dir = $dlg.SelectedPath; Board = ''; Created = ''; Count = 0 }
    }
    (Show-Msg 'У цій папці немає копії драйверів.' 'ApexTune' 'OK' 'Information') | Out-Null
    return $null
}

$script:StartDriverRestore = {
    $copy = Get-DriverCopy $DriverDir
    if (-not $copy) { $copy = Select-DriverFolder }
    if (-not $copy) { return }
    $text = if ($copy.Count) { "Повернути драйвери з копії від $($copy.Created)?`n`nДрайверів: $($copy.Count)." } else { 'Встановити драйвери з цієї папки?' }
    $text += " Windows візьме лише ті, що підходять пристроям цього ПК. Екран може кілька разів блимнути.`n`n$($copy.Dir)"
    $icon = 'Question'; $board = Get-BoardName
    if ($copy.Board -and $board -and $copy.Board -ne $board) { $text += "`n`nКопію зроблено на іншому ПК: $($copy.Board)."; $icon = 'Warning' }
    if ((Show-Msg $text 'Повернення драйверів' 'YesNo' $icon) -eq 'Yes') { & $script:StartGuiJob @{ Action = 'driverload'; Folder = $copy.Dir } }
}

$script:StartDriverSave = {
    $dest = Show-DriverTarget
    if ($dest) { & $script:StartGuiJob @{ Action = 'driversave'; Folder = $dest } }
}
