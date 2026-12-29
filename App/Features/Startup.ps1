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
        Key = $Approved; Value = $ValueName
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
            New-StartupEntry $name $command (Get-StartupTarget $command) $src.Ok $name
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
            New-StartupEntry $file.BaseName $file.FullName $path $src.Ok $file.Name
        }
    }
    Get-StoreStartup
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
        $name = ''; $company = ''; $logo = ''
        try {
            [xml]$manifest = Get-Content -LiteralPath (Join-Path $package.InstallLocation 'AppxManifest.xml') -Raw -Encoding UTF8 -ErrorAction Stop
            $p = $manifest.Package.Properties
            if ([string]$p.DisplayName -notlike 'ms-resource:*') { $name = [string]$p.DisplayName }
            if ([string]$p.PublisherDisplayName -notlike 'ms-resource:*') { $company = [string]$p.PublisherDisplayName }
            $base = Join-Path $package.InstallLocation ([string]$p.Logo)
            $logo = Get-ChildItem -Path (Join-Path (Split-Path $base) "$([IO.Path]::GetFileNameWithoutExtension($base))*.png") -ErrorAction SilentlyContinue | Select-Object -First 1 -ExpandProperty FullName
        } catch { }
        if (-not $name) { $name = ([string]$package.Name -split '\.')[-1] }
        @{
            Kind = 'store'; Name = $name; Command = 'Microsoft Store'; Path = [string]$logo; Exists = $true; Company = $company
            Enabled = $t.State -in 2, 4; Locked = $t.State -in 3, 4; Key = $t.Task.PSPath; Value = 'State'
        }
    }
}

function Set-StartupEntry($Entry, [bool]$On) {
    if ($Entry.Kind -eq 'store') {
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
    $on = @($script:StartupList | Where-Object { $_.Enabled }).Count
    $script:StartupText.Text = if ($script:StartupList.Count) { "Увімкнено $on з $($script:StartupList.Count). Зміни зберігаються одразу й діють з наступного входу в Windows." } else { 'Програм в автозавантаженні немає.' }
}

function Show-StartupPage($Window, $Panel) {
    Add-Type -AssemblyName System.Drawing
    $Panel.Children.Clear()
    $script:StartupText = New-Object Windows.Controls.TextBlock
    $script:StartupText.TextWrapping = 'Wrap'; $script:StartupText.FontSize = 13; $script:StartupText.Foreground = '#9BA3AE'; $script:StartupText.Margin = '0,0,0,10'
    [void]$Panel.Children.Add($script:StartupText)
    try { $script:StartupList = @(Get-StartupEntries | Sort-Object @{ Expression = { -not $_.Enabled } }, @{ Expression = { $_.Name } }) }
    catch { $script:StartupList = @(); $script:StartupText.Text = "Не вдалося прочитати автозавантаження: $($_.Exception.Message)"; return }
    foreach ($entry in $script:StartupList) {
        $row = New-Object Windows.Controls.DockPanel
        $icon = New-IconTile $entry.Name (Get-StartupIcon $entry)
        $icon.VerticalAlignment = 'Center'
        [void]$row.Children.Add($icon)
        $toggle = New-Object Windows.Controls.CheckBox
        $toggle.Style = $Window.FindResource('Switch')
        $toggle.IsChecked = $entry.Enabled; $toggle.IsEnabled = -not $entry.Locked; $toggle.Tag = $entry
        $toggle.Content = if ($entry.Enabled) { 'Увімкнено' } else { 'Вимкнено' }
        [Windows.Automation.AutomationProperties]::SetName($toggle, $entry.Name)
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
        $info = New-Object Windows.Controls.StackPanel
        $info.VerticalAlignment = 'Center'
        $name = New-Object Windows.Controls.TextBlock
        $name.Text = $entry.Name; $name.FontSize = 14.5; $name.TextTrimming = 'CharacterEllipsis'
        $detail = New-Object Windows.Controls.TextBlock
        $where = if ($entry.Path -and $entry.Kind -eq 'run') { $entry.Path } else { $entry.Command }
        $parts = @($entry.Company, $where | Where-Object { $_ })
        if ($entry.Locked) { $parts = @('Керується політикою') + $parts }
        if (-not $entry.Exists) { $parts = @('Файл не знайдено') + $parts }
        $detail.Text = $parts -join '  ·  '
        $detail.FontSize = 12; $detail.TextTrimming = 'CharacterEllipsis'; $detail.Margin = '0,2,12,0'
        $detail.Foreground = if ($entry.Exists) { '#9BA3AE' } else { '#F0C674' }
        $detail.ToolTip = $entry.Command
        [void]$info.Children.Add($name); [void]$info.Children.Add($detail)
        [void]$row.Children.Add($info)
        $card = New-Object Windows.Controls.Border
        $card.Background = '#17191C'; $card.BorderBrush = '#24272C'; $card.BorderThickness = '1'; $card.CornerRadius = '10'; $card.Padding = '14,10'; $card.Margin = '0,0,0,4'
        $card.Child = $row
        [void]$Panel.Children.Add($card)
    }
    $open = New-Object Windows.Controls.Button
    $open.Content = 'Відкрити в налаштуваннях Windows ↗'; $open.Background = 'Transparent'; $open.HorizontalAlignment = 'Left'; $open.Margin = '0,8,0,0'
    $open.Add_Click({ Start-Process 'ms-settings:startupapps' })
    [void]$Panel.Children.Add($open)
    Update-StartupSummary
}
