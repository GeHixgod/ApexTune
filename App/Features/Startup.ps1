# Розділ «Автозавантаження»: ті самі програми та перемикачі, що й у Диспетчері завдань.
# Windows не видаляє вимкнені записи, а позначає їх у StartupApproved: парний перший байт
# означає «увімкнено», непарний «вимкнено». Запису немає: програму ніколи не вимикали.

function Get-StartupTarget([string]$Command) {
    $text = [Environment]::ExpandEnvironmentVariables($Command).Trim()
    $path = if ($text -match '^"([^"]+)"') { $Matches[1] }
        elseif ($text -match '^(.+?\.(?:exe|com|bat|cmd|vbs|js|ps1|lnk))(?:\s|$)') { $Matches[1] }
        else { ($text -split '\s+')[0] }
    if ($path -and $path -notmatch '[\\/]') {
        $found = Get-Command $path -CommandType Application -ErrorAction SilentlyContinue | Select-Object -First 1
        if ($found) { $path = $found.Source }
    }
    return $path
}

function New-StartupEntry([string]$Name, [string]$Command, [string]$Path, [string]$Approved, [string]$ValueName) {
    $bytes = $null
    if (Test-Path -LiteralPath $Approved) { $bytes = (Get-Item -LiteralPath $Approved).GetValue($ValueName) }
    $exists = $false; $company = ''; $about = ''
    if ($Path) {
        try {
            $exists = Test-Path -LiteralPath $Path -PathType Leaf
            if ($exists) { $v = [Diagnostics.FileVersionInfo]::GetVersionInfo($Path); $company = ([string]$v.CompanyName).Trim(); $about = ([string]$v.FileDescription).Trim() }
        } catch { }
    }
    # службові назви на зразок MicrosoftEdgeAutoLaunch_5A3F… замінюємо описом із самої програми
    if ($about -and $Name -match '[0-9A-Fa-f]{12,}|^\{') { $Name = $about }
    return @{
        Kind = 'run'; Name = $Name; Command = $Command; Path = $Path; Exists = $exists; Company = $company
        Enabled = -not ($bytes -is [byte[]] -and $bytes.Length -and ($bytes[0] -band 1)); Locked = $false
        Key = $Approved; Value = $ValueName; Source = ''
    }
}

function Get-StartupEntries {
    $explorer = 'Microsoft\Windows\CurrentVersion\Explorer\StartupApproved'
    foreach ($src in @(
        @{ Run = 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Run';             Ok = "HKCU:\Software\$explorer\Run" },
        @{ Run = 'HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Run';             Ok = "HKLM:\SOFTWARE\$explorer\Run" },
        @{ Run = 'HKLM:\SOFTWARE\WOW6432Node\Microsoft\Windows\CurrentVersion\Run'; Ok = "HKLM:\SOFTWARE\$explorer\Run32" }
    )) {
        if (-not (Test-Path -LiteralPath $src.Run)) { continue }
        $key = Get-Item -LiteralPath $src.Run
        foreach ($name in $key.GetValueNames()) {
            $command = [string]$key.GetValue($name)
            if (-not $name -or -not $command.Trim()) { continue }
            $entry = New-StartupEntry $name $command (Get-StartupTarget $command) $src.Ok $name
            $entry.Source = $src.Run; $entry
        }
    }
    $shell = $null
    foreach ($src in @(
        @{ Dir = [Environment]::GetFolderPath('Startup');       Ok = "HKCU:\Software\$explorer\StartupFolder" },
        @{ Dir = [Environment]::GetFolderPath('CommonStartup'); Ok = "HKLM:\SOFTWARE\$explorer\StartupFolder" }
    )) {
        if (-not $src.Dir -or -not (Test-Path -LiteralPath $src.Dir)) { continue }
        foreach ($file in @(Get-ChildItem -LiteralPath $src.Dir -File -ErrorAction SilentlyContinue | Where-Object { $_.Name -ne 'desktop.ini' })) {
            $path = $file.FullName
            if ($file.Extension -eq '.lnk') {
                try {
                    if (-not $shell) { $shell = New-Object -ComObject WScript.Shell }
                    $target = [string]$shell.CreateShortcut($file.FullName).TargetPath
                    if ($target) { $path = $target }
                } catch { }
            }
            $entry = New-StartupEntry $file.BaseName $file.FullName $path $src.Ok $file.Name
            $entry.Source = $file.FullName; $entry
        }
    }
    Get-StoreStartup
}

# Назва, видавець і значок програми з Microsoft Store. Блок потрібен і фоновому пошуку в «Програмах»
$PackageInfo = {
    param($Package)
    $name = ''; $company = ''; $logo = ''
    try {
        [xml]$manifest = Get-Content -LiteralPath (Join-Path $Package.InstallLocation 'AppxManifest.xml') -Raw -Encoding UTF8 -ErrorAction Stop
        $p = $manifest.Package.Properties
        if ([string]$p.DisplayName -notlike 'ms-resource:*') { $name = [string]$p.DisplayName }
        if ([string]$p.PublisherDisplayName -notlike 'ms-resource:*') { $company = [string]$p.PublisherDisplayName }
        $base = Join-Path $Package.InstallLocation ([string]$p.Logo)
        $logo = Get-ChildItem -Path (Join-Path (Split-Path $base) "$([IO.Path]::GetFileNameWithoutExtension($base))*.png") -ErrorAction SilentlyContinue | Select-Object -First 1 -ExpandProperty FullName
    } catch { }
    [pscustomobject]@{ Name = $name; Company = $company; Logo = [string]$logo }
}

# Завдання Планувальника, які запускають програми під час входу. Власні завдання Windows не показуємо
$TaskScan = {
    foreach ($t in @(Get-ScheduledTask -ErrorAction SilentlyContinue | Where-Object { $_.TaskPath -notlike '\Microsoft\*' -and $_.TaskName -notlike 'ApexTune*' })) {
        if (-not @($t.Triggers | Where-Object { $_.CimClass.CimClassName -eq 'MSFT_TaskLogonTrigger' }).Count) { continue }
        $a = $t.Actions | Where-Object { $_.Execute } | Select-Object -First 1
        if (-not $a) { continue }
        [pscustomobject]@{ Name = [string]$t.TaskName; Folder = [string]$t.TaskPath; Execute = [string]$a.Execute; Arguments = [string]$a.Arguments; Enabled = [string]$t.State -ne 'Disabled' }
    }
}

function New-TaskEntry($Task) {
    $path = Get-StartupTarget $(if ($Task.Execute -match '^"') { $Task.Execute } else { "`"$($Task.Execute)`"" })
    $entry = New-StartupEntry $Task.Name "$($Task.Execute) $($Task.Arguments)".Trim() $path 'HKCU:\Software\ApexTune-none' ''
    $entry.Name = $Task.Name -replace '[-_ ]?(\{[0-9A-Fa-f-]{36}\}|S-1-5-21[-\d]+)', ''
    $entry.Kind = 'task'; $entry.Enabled = [bool]$Task.Enabled; $entry.Source = $Task.Folder; $entry.Value = $Task.Name
    return $entry
}

# Прибрати можна лише запис, файла якого точно немає: диск на місці, а файл зник.
# Папку Windows пропускаємо: 32-розрядні програми бачать там інші файли
function Test-DeadEntry($Entry) {
    return $Entry.Kind -ne 'store' -and -not $Entry.Exists -and $Entry.Source -and $Entry.Path -match '^([A-Za-z]:\\)' -and (Test-Path -LiteralPath $Matches[1]) -and
        $Entry.Path -notlike "$env:SystemRoot\*"
}

function Remove-StartupEntry($Entry) {
    if ($Entry.Kind -eq 'run' -and $Entry.Source -notlike 'HK*') { Move-ToRecycleBin $Entry.Source; return }
    $dir = Join-Path $BackupRoot ("Startup_{0}" -f (Get-Date -Format 'yyyyMMdd_HHmmss_fff'))
    $null = New-Item -ItemType Directory -Path $dir -Force -ErrorAction Stop
    if ($Entry.Kind -eq 'task') {
        Export-ScheduledTask -TaskName $Entry.Value -TaskPath $Entry.Source -ErrorAction Stop | Set-Content -LiteralPath (Join-Path $dir 'task.xml') -Encoding Unicode -ErrorAction Stop
        Unregister-ScheduledTask -TaskName $Entry.Value -TaskPath $Entry.Source -Confirm:$false -ErrorAction Stop
        return
    }
    Export-RegKey $Entry.Source (Join-Path $dir 'run.reg')
    Remove-RegValue $Entry.Source $Entry.Value
    if (Test-Path -LiteralPath $Entry.Key) { try { Remove-RegValue $Entry.Key $Entry.Value } catch { } }
}

# Програми з Microsoft Store. State: 0 і 1 вимкнено, 2 увімкнено, 3 і 4 вирішує політика
function Get-StoreStartup {
    $root = 'HKCU:\Software\Classes\Local Settings\Software\Microsoft\Windows\CurrentVersion\AppModel\SystemAppData'
    $tasks = @(foreach ($family in @(Get-ChildItem -LiteralPath $root -ErrorAction SilentlyContinue)) {
        foreach ($task in @(Get-ChildItem -LiteralPath $family.PSPath -ErrorAction SilentlyContinue)) {
            $state = $task.GetValue('State')
            if ($state -is [int] -and $state -in 0..4) { @{ Family = $family.PSChildName; Task = $task; State = $state } }
        }
    })
    if (-not $tasks.Count) { return }
    $packages = @{}
    foreach ($p in @(Get-AppxPackage -ErrorAction SilentlyContinue)) { $packages[$p.PackageFamilyName] = $p }
    foreach ($t in $tasks) {
        $package = $packages[$t.Family]
        # запис лишився від видаленої програми
        if (-not $package) { continue }
        $about = & $PackageInfo $package
        $name = $about.Name; $company = $about.Company; $logo = $about.Logo
        if (-not $name) { $name = ([string]$package.Name -split '\.')[-1] }
        @{
            Kind = 'store'; Name = $name; Command = 'Microsoft Store'; Path = [string]$logo; Exists = $true; Company = $company
            Enabled = $t.State -in 2, 4; Locked = $t.State -in 3, 4; Key = $t.Task.PSPath; Value = 'State'
        }
    }
}

function Set-StartupEntry($Entry, [bool]$On) {
    if ($Entry.Kind -eq 'task') {
        if ($On) { $null = Enable-ScheduledTask -TaskName $Entry.Value -TaskPath $Entry.Source -ErrorAction Stop }
        else { $null = Disable-ScheduledTask -TaskName $Entry.Value -TaskPath $Entry.Source -ErrorAction Stop }
    } elseif ($Entry.Kind -eq 'store') {
        $null = New-ItemProperty -LiteralPath $Entry.Key -Name 'State' -PropertyType DWord -Value $(if ($On) { 2 } else { 1 }) -Force -ErrorAction Stop
    } else {
        if (-not (Test-Path -LiteralPath $Entry.Key)) { $null = New-Item -Path $Entry.Key -Force -ErrorAction Stop }
        # так само записує Диспетчер завдань: ознака та час вимкнення
        $bytes = New-Object byte[] 12
        if ($On) { $bytes[0] = 2 } else { $bytes[0] = 3; [BitConverter]::GetBytes([DateTime]::UtcNow.ToFileTimeUtc()).CopyTo($bytes, 4) }
        $null = New-ItemProperty -LiteralPath $Entry.Key -Name $Entry.Value -PropertyType Binary -Value $bytes -Force -ErrorAction Stop
    }
    $Entry.Enabled = $On
}

# --- сторінка головного вікна ---
function Get-StartupIcon($Entry) {
    if (-not $Entry.Exists -or -not $Entry.Path) { return $null }
    try {
        if ($Entry.Kind -eq 'store') {
            $image = New-Object Windows.Media.Imaging.BitmapImage
            $image.BeginInit(); $image.CacheOption = 'OnLoad'; $image.UriSource = [uri]$Entry.Path; $image.EndInit()
            return $image
        }
        return Get-FileIcon $Entry.Path
    } catch { return $null }
}

function Update-StartupSummary {
    if (-not $script:StartupView.Ready) { return }
    $on = @($script:StartupList | Where-Object { $_.Enabled }).Count
    $script:StartupText.Text = if ($script:StartupList.Count) { "Увімкнено $on з $($script:StartupList.Count). Зміни зберігаються одразу й діють з наступного входу в Windows." } else { 'Програм в автозавантаженні немає.' }
}

# Пошук серед записів автозавантаження; повертає, скільки видно
function Select-StartupCards([string]$Query) {
    $script:StartupQuery = $Query; $shown = 0
    foreach ($c in $script:StartupCards) {
        $ok = -not $Query -or $c.Tag.IndexOf($Query, [StringComparison]::CurrentCultureIgnoreCase) -ge 0
        $c.Visibility = if ($ok) { 'Visible' } else { 'Collapsed' }
        if ($ok) { $shown++ }
    }
    if ($script:StartupHead) { $script:StartupHead.Visibility = if ($Query) { 'Collapsed' } else { 'Visible' } }
    return $shown
}

function New-StartupCard($Window, $Entry) {
    $row = New-Object Windows.Controls.DockPanel
    $icon = New-IconTile $Entry.Name (Get-StartupIcon $Entry)
    $icon.VerticalAlignment = 'Center'
    [void]$row.Children.Add($icon)
    $toggle = New-Object Windows.Controls.CheckBox
    $toggle.Style = $Window.FindResource('Switch')
    $toggle.IsChecked = $Entry.Enabled; $toggle.IsEnabled = -not $Entry.Locked; $toggle.Tag = $Entry
    $toggle.Content = if ($Entry.Enabled) { 'Увімкнено' } else { 'Вимкнено' }
    [Windows.Automation.AutomationProperties]::SetName($toggle, $Entry.Name)
    [Windows.Controls.DockPanel]::SetDock($toggle, 'Right')
    $toggle.Add_Click({
        $on = [bool]$this.IsChecked
        try { Set-StartupEntry $this.Tag $on }
        catch {
            $this.IsChecked = -not $on
            (Show-Msg "Не вдалося змінити «$($this.Tag.Name)»: $($_.Exception.Message)" 'ApexTune' 'OK' 'Error') | Out-Null
            return
        }
        $this.Content = if ($on) { 'Увімкнено' } else { 'Вимкнено' }
        Update-StartupSummary
    })
    [void]$row.Children.Add($toggle)
    if (Test-DeadEntry $Entry) {
        $drop = New-Object Windows.Controls.Button
        $drop.Content = 'Прибрати'; $drop.FontSize = 13; $drop.Padding = '12,6'; $drop.Margin = '12,0,16,0'; $drop.VerticalAlignment = 'Center'; $drop.Tag = $Entry
        [Windows.Automation.AutomationProperties]::SetName($drop, "Прибрати запис $($Entry.Name)")
        [Windows.Controls.DockPanel]::SetDock($drop, 'Right')
        $drop.Add_Click({
            $e = $this.Tag
            if ((Show-Msg "Прибрати «$($e.Name)» з автозавантаження? Файла, який запускає цей запис, уже немає:`n$($e.Path)`n`nКопія запису збережеться." 'ApexTune' 'YesNo' 'Question') -ne 'Yes') { return }
            try { Remove-StartupEntry $e }
            catch { (Show-Msg "Не вдалося прибрати запис: $($_.Exception.Message)" 'ApexTune' 'OK' 'Error') | Out-Null; return }
            Show-StartupPage $script:StartupView.Window $script:StartupView.Panel
        })
        [void]$row.Children.Add($drop)
    }
    $info = New-Object Windows.Controls.StackPanel
    $info.VerticalAlignment = 'Center'
    $name = New-Object Windows.Controls.TextBlock
    $name.Text = $Entry.Name; $name.FontSize = 14; $name.TextTrimming = 'CharacterEllipsis'
    $detail = New-Object Windows.Controls.TextBlock
    $where = if ($Entry.Path -and $Entry.Kind -eq 'run') { $Entry.Path } else { $Entry.Command }
    $parts = @($Entry.Company, $where | Where-Object { $_ })
    if ($Entry.Locked) { $parts = @('Керується політикою') + $parts }
    if (-not $Entry.Exists) { $parts = @('Файл не знайдено') + $parts }
    $detail.Text = $parts -join '  ·  '
    $detail.FontSize = 12; $detail.TextTrimming = 'CharacterEllipsis'; $detail.Margin = '0,2,12,0'
    $detail.Foreground = if ($Entry.Exists) { $Theme.Muted } else { $Theme.Warn }
    $detail.ToolTip = $Entry.Command
    [void]$info.Children.Add($name); [void]$info.Children.Add($detail)
    [void]$row.Children.Add($info)
    $card = New-Object Windows.Controls.Border
    $card.Background = $Theme.Card; $card.BorderBrush = $Theme.Line; $card.BorderThickness = '1'; $card.CornerRadius = '12'; $card.Padding = '14,10'; $card.Margin = '0,0,0,4'
    $card.Child = $row; $card.Tag = "$($Entry.Name) $($Entry.Company) $($Entry.Command)"
    $script:StartupCards += $card
    return $card
}

function Show-StartupPage($Window, $Panel) {
    Add-Type -AssemblyName System.Drawing
    $Panel.Children.Clear(); $script:StartupCards = @(); $script:StartupHead = $null
    $script:StartupText = New-Object Windows.Controls.TextBlock
    $script:StartupText.TextWrapping = 'Wrap'; $script:StartupText.FontSize = 13; $script:StartupText.Foreground = $Theme.Muted; $script:StartupText.Margin = '0,0,0,10'
    [void]$Panel.Children.Add($script:StartupText)
    $script:StartupText.Text = 'Перевіряю автозавантаження…'; $script:StartupList = @()
    $rows = New-Object Windows.Controls.StackPanel; $tasks = New-Object Windows.Controls.StackPanel
    [void]$Panel.Children.Add($rows); [void]$Panel.Children.Add($tasks)
    $script:StartupView = @{ Window = $Window; Panel = $Panel; Rows = $rows; Tasks = $tasks; Ready = $false }
    $open = New-Object Windows.Controls.Button
    $open.Content = 'Відкрити в налаштуваннях Windows ↗'; $open.Background = 'Transparent'; $open.HorizontalAlignment = 'Left'; $open.Margin = '0,8,0,0'
    $open.Add_Click({ Start-Process 'ms-settings:startupapps' })
    [void]$Panel.Children.Add($open)
    # відомості про файли та програми Store збираються довго, тому вікно на них не чекає
    Start-Background { Get-StartupEntries } @() {
        param($Result, $Failure)
        $view = $script:StartupView
        # сторінку вже побудовано заново: результат стосується старої
        if ($view.Ready -or -not $view.Panel.Children.Contains($view.Rows)) { return }
        $view.Ready = $true
        if ($Failure) { $script:StartupText.Text = "Не вдалося прочитати автозавантаження: $Failure"; return }
        foreach ($entry in @($Result | Sort-Object @{ Expression = { -not $_.Enabled } }, @{ Expression = { $_.Name } })) {
            $script:StartupList += $entry
            [void]$view.Rows.Children.Add((New-StartupCard $view.Window $entry))
        }
        Update-StartupSummary
        if ($script:StartupQuery) { $null = Select-StartupCards $script:StartupQuery }
    } @('Get-StartupEntries', 'Get-StartupTarget', 'New-StartupEntry', 'Get-StoreStartup') @{ PackageInfo = $PackageInfo } 60
    # Планувальник відповідає повільно, тому його завдання з'являються трохи згодом
    Start-Background $TaskScan @() {
        param($Result)
        $view = $script:StartupView
        if (-not $Result.Count -or $view.Done -or -not $view.Panel.Children.Contains($view.Tasks)) { return }
        $view.Done = $true
        $head = New-Object Windows.Controls.TextBlock
        $head.Text = 'Завдання Планувальника'; $head.FontWeight = 'SemiBold'; $head.FontSize = 14; $head.Foreground = $Theme.Soft; $head.Margin = '4,14,0,8'
        [void]$view.Tasks.Children.Add($head); $script:StartupHead = $head
        foreach ($entry in @($Result | ForEach-Object { New-TaskEntry $_ } | Sort-Object @{ Expression = { -not $_.Enabled } }, @{ Expression = { $_.Name } })) {
            $script:StartupList += $entry
            [void]$view.Tasks.Children.Add((New-StartupCard $view.Window $entry))
        }
        Update-StartupSummary
        if ($script:StartupQuery) { $null = Select-StartupCards $script:StartupQuery }
    }
}
