# Те, про що ApexTune попереджає сам: скинуті налаштування, нова версія, стан дисків.

# Виконує повільну перевірку поза вікном. $Work працює в окремому середовищі й не бачить
# функцій програми; $Done отримує результат уже в головному вікні.
function Start-Background([scriptblock]$Work, [object[]]$Arguments, [scriptblock]$Done) {
    $ps = [PowerShell]::Create()
    [void]$ps.AddScript($Work.ToString())
    foreach ($a in $Arguments) { [void]$ps.AddArgument($a) }
    $timer = New-Object Windows.Threading.DispatcherTimer
    $timer.Interval = [TimeSpan]::FromMilliseconds(250)
    $timer.Tag = @{ Shell = $ps; Wait = $ps.BeginInvoke(); Done = $Done }
    $timer.Add_Tick({
        $task = $this.Tag
        if (-not $task.Wait.IsCompleted) { return }
        $this.Stop()
        try { $result = @($task.Shell.EndInvoke($task.Wait)) } catch { $result = @() }
        $task.Shell.Dispose()
        try { & $task.Done $result } catch { }
    })
    $timer.Start()
}

# --- налаштування, які злетіли ---
# Data\State.json пам'ятає, що було застосовано минулого разу і на якій збірці Windows.
function Get-TweakState {
    try { return Get-Content -LiteralPath (Join-Path $Root 'Data\State.json') -Raw -Encoding UTF8 -ErrorAction Stop | ConvertFrom-Json } catch { return $null }
}

function Save-TweakState([string[]]$Keys) {
    try {
        [ordered]@{ App = 'ApexTune'; Windows = $script:WinLabel; Applied = @($Keys | Where-Object { $_ } | Sort-Object -Unique) } |
            ConvertTo-Json | Set-Content -LiteralPath (Join-Path $Root 'Data\State.json') -Encoding UTF8 -ErrorAction Stop
    } catch { }
}

# Повертає @{ Keys; Updated }: чого вже немає та чи змінилася з того часу Windows
function Get-LostTweaks([string[]]$Now, [string[]]$Known) {
    $state = Get-TweakState
    $lost = @(if ($state) { $state.Applied | Where-Object { $_ -in $Known -and $_ -notin $Now } })
    return @{ Keys = $lost; Updated = [bool]($state -and $state.Windows -ne $script:WinLabel) }
}

# --- нова версія ApexTune ---
$ReleaseCheck = {
    param($Current)
    [Net.ServicePointManager]::SecurityProtocol = [Net.ServicePointManager]::SecurityProtocol -bor [Net.SecurityProtocolType]::Tls12
    $r = Invoke-RestMethod 'https://api.github.com/repos/GeHixgod/ApexTune/releases/latest' -UseBasicParsing -TimeoutSec 10 -UserAgent 'ApexTune' -ErrorAction Stop
    $new = [string]$r.tag_name -replace '^v', ''
    if ([version]$new -gt [version]$Current) { 
        $file = $r.assets | Where-Object { $_.name -eq 'ApexTune.zip' } | Select-Object -First 1
        # суму рахує сам GitHub; без неї програма лише відкриє сторінку релізу
        $sum = if ([string]$file.digest -match '^sha256:([0-9a-fA-F]{64})$') { $Matches[1] } else { '' }
        [pscustomobject]@{ Version = $new; Url = [string]$r.html_url; File = [string]$file.browser_download_url; Sha256 = $sum }
    }
}

# --- диски ---
$DiskCheck = {
    foreach ($d in @(Get-PhysicalDisk -ErrorAction SilentlyContinue)) {
        $c = $d | Get-StorageReliabilityCounter -ErrorAction SilentlyContinue
        [pscustomobject]@{ Kind = 'disk'; Name = [string]$d.FriendlyName; Type = [string]$d.MediaType; Health = [string]$d.HealthStatus; Size = [long]$d.Size
            Temperature = [int]$c.Temperature; Wear = [int]$c.Wear; Hours = [int]$c.PowerOnHours }
    }
    foreach ($v in @(Get-CimInstance Win32_LogicalDisk -Filter 'DriveType=3' -ErrorAction SilentlyContinue | Where-Object { $_.Size -gt 0 })) {
        [pscustomobject]@{ Kind = 'volume'; Name = [string]$v.DeviceID; Label = [string]$v.VolumeName; Size = [long]$v.Size; Free = [long]$v.FreeSpace }
    }
}

# Короткі попередження для бічної панелі
function Get-DiskWarnings($Data) {
    foreach ($d in $Data | Where-Object { $_.Kind -eq 'disk' -and $_.Health -in 'Warning', 'Unhealthy' }) { "Диск $($d.Name) може вийти з ладу. Скопіюйте важливі файли." }
    foreach ($v in $Data | Where-Object { $_.Kind -eq 'volume' -and $_.Name -eq $env:SystemDrive -and $_.Free / $_.Size -lt 0.1 }) { "На диску $($v.Name) лишилося $(Format-Size $v.Free)." }
}

function Show-DiskInfo($Panel, $Data) {
    $Panel.Children.Clear()
    $add = {
        param($Text, $Color, $Size, $Margin)
        $t = New-Object Windows.Controls.TextBlock
        $t.Text = $Text; $t.Foreground = $Color; $t.FontSize = $Size; $t.Margin = $Margin; $t.TextWrapping = 'Wrap'
        [void]$Panel.Children.Add($t)
    }
    if (-not @($Data).Count) { & $add 'Windows не повернула відомостей про диски.' '#9BA3AE' 13 '0'; return }
    foreach ($d in $Data | Where-Object { $_.Kind -eq 'disk' }) {
        $state, $color = switch ($d.Health) {
            'Healthy'   { 'справний', '#6FD6A5' }
            'Warning'   { 'є ознаки несправності: скопіюйте важливі файли', '#F0C674' }
            'Unhealthy' { 'несправний: скопіюйте важливі файли якнайшвидше', '#FF9AA2' }
            default     { 'стан невідомий', '#9BA3AE' }
        }
        & $add $d.Name '#ECEEF1' 14 '0,6,0,0'
        & $add "Стан: $state" $color 13 '0,2,0,0'
        $parts = @($(if ($d.Type -in 'SSD', 'HDD') { $d.Type }), (Format-Size $d.Size), $(if ($d.Temperature -gt 0) { "$($d.Temperature) °C" }), $(if ($d.Wear -gt 0) { "знос $($d.Wear)%" }), $(if ($d.Hours -gt 0) { "відпрацював $($d.Hours) год" }))
        & $add (@($parts | Where-Object { $_ }) -join '  ·  ') '#9BA3AE' 12.5 '0,2,0,8'
    }
    foreach ($v in $Data | Where-Object { $_.Kind -eq 'volume' }) {
        $low = $v.Free / $v.Size -lt 0.1
        & $add "$($v.Name) $($v.Label)  ·  вільно $(Format-Size $v.Free) з $(Format-Size $v.Size)" $(if ($low) { '#F0C674' } else { '#ECEEF1' }) 13 '0,8,0,5'
        $bar = New-Object Windows.Controls.ProgressBar
        $bar.Height = 6; $bar.Maximum = 100; $bar.Value = 100 * ($v.Size - $v.Free) / $v.Size
        [void]$Panel.Children.Add($bar)
    }
}

# --- чужий обліковий запис ---
# Якщо права адміністратора дала інша людина, HKCU і папки профілю належать їй, а не тому, хто за ПК.
$AccountCheck = {
    $me = [Security.Principal.WindowsIdentity]::GetCurrent()
    $session = [Diagnostics.Process]::GetCurrentProcess().SessionId
    $desk = @(Get-CimInstance Win32_Process -Filter "Name='explorer.exe'" -ErrorAction SilentlyContinue | Where-Object { $_.SessionId -eq $session })
    $owners = @(foreach ($p in $desk) {
        $sid = Invoke-CimMethod -InputObject $p -MethodName GetOwnerSid -ErrorAction SilentlyContinue
        if (-not $sid.Sid) { continue }
        $name = Invoke-CimMethod -InputObject $p -MethodName GetOwner -ErrorAction SilentlyContinue
        [pscustomobject]@{ Sid = [string]$sid.Sid; Name = [string]$name.User }
    })
    if ($owners.Count -and $me.User.Value -notin @($owners | ForEach-Object { $_.Sid })) {
        [pscustomobject]@{ Desk = $owners[0].Name; Admin = ($me.Name -split '\\')[-1] }
    }
}

# --- старі копії та журнали ---
# Журнали відкату (undo.csv) не чіпаємо ніколи: без них зміни вже не повернути.
function Get-OldFiles([int]$Days = 30) {
    $since = (Get-Date).AddDays(-$Days)
    $pick = { param($List, [int]$Keep) @($List | Sort-Object LastWriteTime -Descending | Select-Object -Skip $Keep | Where-Object { $_.LastWriteTime -lt $since }) }
    & $pick @(Get-ChildItem -LiteralPath $LogDir -File -ErrorAction SilentlyContinue | Where-Object { $_.Name -match '^ApexTune_.*\.(txt|json)$' }) 20
    & $pick @(Get-ChildItem -LiteralPath $ReportDir -File -ErrorAction SilentlyContinue | Where-Object { $_.Name -like 'ApexTune_*.txt' }) 3
    & $pick @(Get-ChildItem -LiteralPath $BackupRoot -File -ErrorAction SilentlyContinue | Where-Object { $_.Name -like 'Settings_auto_*.json' }) 5
    & $pick @(Get-ChildItem -LiteralPath $BackupRoot -Directory -ErrorAction SilentlyContinue | Where-Object {
        $_.Name -match '^(Uninstall|Startup)_' -or ($_.Name -like 'Backup_*' -and -not (Test-Path -LiteralPath (Join-Path $_.FullName 'undo.csv'))) }) 0
}
