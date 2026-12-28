# ---------------------------------------------------------------------
#  Графічне вікно (WPF). Повертає 'apply', 'restore' або 'exit'
# ---------------------------------------------------------------------
function Show-Gui {
    $timer = [Diagnostics.Stopwatch]::StartNew()
    Add-Type -AssemblyName PresentationFramework
    Write-Host (Tr 'scanning') -ForegroundColor DarkGray
    $script:RecallOn = ((Get-RecallState) -in 'Enabled', 'EnablePending')

    [xml]$xaml = @'
<Window xmlns="http://schemas.microsoft.com/winfx/2006/xaml/presentation"
        xmlns:x="http://schemas.microsoft.com/winfx/2006/xaml"
        Title="WinGeHi 0.7 (UA)" Width="1320" Height="860" MinWidth="980" MinHeight="620"
        WindowStartupLocation="CenterScreen" Background="#0E1014" Foreground="#ECEEF2"
        FontFamily="Segoe UI" FontSize="15" UseLayoutRounding="True" TextOptions.TextFormattingMode="Display">
  <Window.Resources>
    <Style TargetType="Button">
      <Setter Property="Padding" Value="18,10"/><Setter Property="Background" Value="#232832"/>
      <Setter Property="Foreground" Value="#ECEEF2"/><Setter Property="FontWeight" Value="SemiBold"/>
      <Setter Property="Cursor" Value="Hand"/><Setter Property="Margin" Value="8,0,0,0"/>
      <Setter Property="Template"><Setter.Value>
        <ControlTemplate TargetType="Button">
          <Border x:Name="b" Background="{TemplateBinding Background}" CornerRadius="10" Padding="{TemplateBinding Padding}">
            <ContentPresenter HorizontalAlignment="Center" VerticalAlignment="Center"/>
          </Border>
          <ControlTemplate.Triggers>
            <Trigger Property="IsMouseOver" Value="True"><Setter TargetName="b" Property="Opacity" Value="0.82"/></Trigger>
            <Trigger Property="IsKeyboardFocused" Value="True"><Setter TargetName="b" Property="Opacity" Value="0.7"/></Trigger>
            <Trigger Property="IsEnabled" Value="False"><Setter TargetName="b" Property="Opacity" Value="0.4"/></Trigger>
          </ControlTemplate.Triggers>
        </ControlTemplate>
      </Setter.Value></Setter>
    </Style>
    <Style x:Key="Nav" TargetType="RadioButton">
      <Setter Property="Cursor" Value="Hand"/><Setter Property="Margin" Value="0,0,0,4"/>
      <Setter Property="Template"><Setter.Value>
        <ControlTemplate TargetType="RadioButton">
          <Border x:Name="b" Background="Transparent" CornerRadius="10" Padding="12,11">
            <ContentPresenter/>
          </Border>
          <ControlTemplate.Triggers>
            <Trigger Property="IsMouseOver" Value="True"><Setter TargetName="b" Property="Background" Value="#1B1F27"/></Trigger>
            <Trigger Property="IsKeyboardFocused" Value="True"><Setter TargetName="b" Property="Background" Value="#1B1F27"/></Trigger>
            <Trigger Property="IsChecked" Value="True"><Setter TargetName="b" Property="Background" Value="#1E3A29"/></Trigger>
          </ControlTemplate.Triggers>
        </ControlTemplate>
      </Setter.Value></Setter>
    </Style>
    <Style TargetType="CheckBox">
      <Setter Property="Cursor" Value="Hand"/><Setter Property="Margin" Value="0,0,12,12"/>
      <Setter Property="Template"><Setter.Value>
        <ControlTemplate TargetType="CheckBox">
          <Border x:Name="card" Background="#171A21" BorderBrush="#252A34" BorderThickness="1" CornerRadius="14" Padding="18,16">
            <Grid>
              <Grid.ColumnDefinitions><ColumnDefinition Width="*"/><ColumnDefinition Width="Auto"/></Grid.ColumnDefinitions>
              <ContentPresenter Margin="0,0,16,0"/>
              <Border x:Name="track" Grid.Column="1" Width="46" Height="26" CornerRadius="13" Background="#3A414E" VerticalAlignment="Top">
                <Ellipse x:Name="dot" Width="20" Height="20" Fill="White" HorizontalAlignment="Left" Margin="3,0"/>
              </Border>
            </Grid>
          </Border>
          <ControlTemplate.Triggers>
            <Trigger Property="IsMouseOver" Value="True"><Setter TargetName="card" Property="Background" Value="#1D212A"/></Trigger>
            <Trigger Property="IsChecked" Value="True">
              <Setter TargetName="track" Property="Background" Value="#2FA85A"/>
              <Setter TargetName="dot" Property="HorizontalAlignment" Value="Right"/>
              <Setter TargetName="card" Property="BorderBrush" Value="#2F7A4A"/>
            </Trigger>
            <Trigger Property="IsKeyboardFocused" Value="True"><Setter TargetName="card" Property="BorderBrush" Value="#8AB4F8"/></Trigger>
            <Trigger Property="IsEnabled" Value="False"><Setter TargetName="card" Property="Opacity" Value="0.5"/></Trigger>
          </ControlTemplate.Triggers>
        </ControlTemplate>
      </Setter.Value></Setter>
    </Style>
    <Style TargetType="ScrollBar">
      <Setter Property="Width" Value="8"/><Setter Property="MinWidth" Value="8"/>
      <Setter Property="Template"><Setter.Value>
        <ControlTemplate TargetType="ScrollBar">
          <Track x:Name="PART_Track" IsDirectionReversed="True">
            <Track.Thumb>
              <Thumb><Thumb.Template><ControlTemplate TargetType="Thumb">
                <Border Background="#3A414E" CornerRadius="4"/>
              </ControlTemplate></Thumb.Template></Thumb>
            </Track.Thumb>
          </Track>
        </ControlTemplate>
      </Setter.Value></Setter>
    </Style>
  </Window.Resources>

  <Grid>
    <Grid.ColumnDefinitions><ColumnDefinition Width="270"/><ColumnDefinition Width="*"/></Grid.ColumnDefinitions>
    <Grid.RowDefinitions><RowDefinition Height="*"/><RowDefinition Height="Auto"/></Grid.RowDefinitions>

    <Border Grid.RowSpan="2" Background="#12151B" Padding="14,20">
      <DockPanel>
        <StackPanel DockPanel.Dock="Top" Margin="12,0,0,20">
          <TextBlock Text="WinGeHi" FontSize="28" FontWeight="Bold"/>
          <TextBlock x:Name="WinInfo" Foreground="#8B93A3" FontSize="13"/>
        </StackPanel>
        <ScrollViewer VerticalScrollBarVisibility="Auto"><StackPanel x:Name="Nav"/></ScrollViewer>
      </DockPanel>
    </Border>

    <DockPanel Grid.Column="1" Margin="24,20,12,0">
      <Grid x:Name="Toolbar" DockPanel.Dock="Top" Margin="0,0,12,16">
        <Grid.ColumnDefinitions><ColumnDefinition Width="*"/><ColumnDefinition Width="Auto"/></Grid.ColumnDefinitions>
        <Border Background="#171A21" BorderBrush="#252A34" BorderThickness="1" CornerRadius="10">
          <Grid>
            <TextBlock x:Name="Hint" Text="Пошук твіка: Edge, BitLocker, OneDrive…" Foreground="#6C7484" Margin="16,0" VerticalAlignment="Center" IsHitTestVisible="False"/>
            <TextBox x:Name="Search" Background="Transparent" BorderThickness="0" Foreground="#ECEEF2" CaretBrush="#ECEEF2" Padding="13,10" VerticalContentAlignment="Center"/>
          </Grid>
        </Border>
        <StackPanel Grid.Column="1" Orientation="Horizontal">
          <Button x:Name="BtnHide"/>
          <Button x:Name="BtnCat" Content="Вибрати категорію"/>
          <Button x:Name="BtnAuto" Content="Рекомендовані"/>
          <Button x:Name="BtnSaveProfile" Content="Зберегти профіль"/>
          <Button x:Name="BtnLoadProfile" Content="Завантажити профіль"/>
          <Button x:Name="BtnNone" Content="Зняти все"/>
        </StackPanel>
      </Grid>
      <TextBlock DockPanel.Dock="Top" x:Name="PageTitle" FontSize="22" FontWeight="SemiBold" Margin="2,0,0,14"/>
      <ScrollViewer x:Name="Scroll" VerticalScrollBarVisibility="Auto">
        <StackPanel>
          <StackPanel x:Name="UacPanel" Visibility="Collapsed" Margin="0,0,12,12"/>
          <StackPanel x:Name="SetupPanel" Visibility="Collapsed" Margin="0,0,12,12"/>
          <StackPanel x:Name="AppsPanel" Visibility="Collapsed" Margin="0,0,12,12"/>
          <StackPanel x:Name="RemovePanel" Visibility="Collapsed" Margin="0,0,12,12"/>
          <StackPanel x:Name="Sections"/>
          <TextBlock x:Name="Empty" Text="Нічого не знайдено" Foreground="#8B93A3" Visibility="Collapsed"/>
        </StackPanel>
      </ScrollViewer>
    </DockPanel>

    <Border Grid.Row="1" Grid.Column="1" BorderBrush="#252A34" BorderThickness="0,1,0,0" Padding="24,14">
      <DockPanel LastChildFill="False">
        <Button x:Name="BtnUndo" DockPanel.Dock="Left" Content="Відкат змін" Margin="0"/>
        <Button x:Name="BtnApply" DockPanel.Dock="Right" Background="#238B4A" Padding="40,12" FontSize="17"/>
        <TextBlock x:Name="Warn" DockPanel.Dock="Right" Foreground="#E5B567" VerticalAlignment="Center" Margin="0,0,16,0"/>
      </DockPanel>
    </Border>
  </Grid>
</Window>
'@
    $win = [Windows.Markup.XamlReader]::Load((New-Object System.Xml.XmlNodeReader $xaml))
    $brush = New-Object Windows.Media.BrushConverter
    $ui = @{}
    foreach ($n in 'WinInfo', 'Nav', 'Hint', 'Search', 'BtnAuto', 'BtnHide', 'BtnCat', 'Toolbar', 'UacPanel', 'SetupPanel', 'AppsPanel', 'RemovePanel', 'BtnSaveProfile', 'BtnLoadProfile', 'BtnNone', 'PageTitle', 'Scroll', 'Sections', 'Empty', 'BtnUndo', 'BtnApply', 'Warn') {
        $ui[$n] = $win.FindName($n)
    }
    $ui.WinInfo.Text = (Get-SystemSummary)

    $categories = @(
        @{ T = 'Перший старт';          I = 0xE7C1; K = @(); Setup = $true; G = 'ПОЧАТОК' },
        @{ T = 'Ігри'; I = 0xE7FC; K = 'GM_MODE', 'GM_HAGS', 'GM_WINDOW', 'GAMEBAR', 'ES_RESP', 'ES_MPO', 'ES_PAGING', 'ES_MEMCOMP'; G = 'ОПТИМІЗАЦІЯ' },
        @{ T = 'Продуктивність'; I = 0xEC4A; K = 'FASTBOOT', 'HIBER', 'POWERPLAN', 'BG', 'EDGE', 'SERV', 'INDEX', 'FAST', 'STARTUP' },
        @{ T = 'Система Windows'; I = 0xE771; K = 'VISUAL', 'STARTCLEAN', 'UI_ADS', 'UI_WIDGETS', 'UI_COPILOT', 'CTX', 'QL_ENDTASK', 'QL_NUMLOCK', 'XT_DELAY', 'XT_STICKY', 'XT_DRAG', 'XT_HOVER', 'EX_HIDDEN', 'EX_EXT', 'EX_THISPC', 'FOLDERS', 'RECENT', 'NOUPDATE', 'DRV', 'MAINT', 'DV_BITLOCKER', 'DV_WPBT', 'DV_META', 'DV_LONGPATH', 'COREISO', 'APPS', 'ONEDRIVE' },
        @{ T = 'Приватність і мережа'; I = 0xE72E; K = 'PR_ADID', 'PR_HISTORY', 'PR_RECALL', 'AI_CLICK', 'AI_NOTEPAD', 'AI_PAINT', 'AI_EDGE', 'STORESEARCH', 'PHONE', 'HD_RDP', 'HD_ASSIST', 'HD_SMB1', 'HD_FIREWALL', 'DELIVERY', 'DNSFLUSH', 'NETTEST' },
        @{ T = 'Диски та обслуговування'; I = 0xE90F; K = 'CLEAN', 'CLEANPLUS', 'TRIM', 'RSTORAGE', 'FS', 'SYSREPAIR', 'PCREPORT', 'RP' },
        @{ T = 'Встановлення'; I = 0xE896; K = @(); G = 'ПРОГРАМИ'; Page = 'apps' },
        @{ T = 'Видалення'; I = 0xE74D; K = @(); Page = 'remove' }
    )
    $allKeys = @($categories | ForEach-Object { $_.K })

    function New-Text([string]$Text, [string]$Color, [double]$Size = 15) {
        $t = New-Object Windows.Controls.TextBlock
        $t.Text = $Text; $t.FontSize = $Size; $t.TextWrapping = 'Wrap'
        $t.Foreground = $brush.ConvertFromString($Color)
        return $t
    }

    # секції всередині категорій; кожна згортається
    $sections = @(
        @{ T = 'Ігрові функції Windows'; K = 'GM_MODE', 'GM_HAGS', 'GM_WINDOW', 'GAMEBAR' },
        @{ T = 'Тонке налаштування затримок'; K = 'ES_RESP', 'ES_MPO', 'ES_PAGING', 'ES_MEMCOMP' },
        @{ T = 'Живлення та запуск'; K = 'FASTBOOT', 'HIBER', 'POWERPLAN', 'STARTUP' },
        @{ T = 'Фонові процеси та служби'; K = 'BG', 'EDGE', 'SERV', 'INDEX' },
        @{ T = 'Відгук системи'; K = 'FAST' },
        @{ T = 'Зовнішній вигляд і Пуск'; K = 'VISUAL', 'STARTCLEAN', 'UI_ADS', 'UI_WIDGETS', 'UI_COPILOT', 'CTX' },
        @{ T = 'Провідник'; K = 'EX_HIDDEN', 'EX_EXT', 'EX_THISPC', 'FOLDERS', 'RECENT' },
        @{ T = 'Щоденні зручності'; K = 'QL_ENDTASK', 'QL_NUMLOCK', 'XT_DELAY', 'XT_STICKY', 'XT_DRAG', 'XT_HOVER' },
        @{ T = 'Оновлення та драйвери'; K = 'NOUPDATE', 'DRV', 'MAINT' },
        @{ T = 'Пристрій і захист ядра'; K = 'DV_BITLOCKER', 'DV_WPBT', 'DV_META', 'DV_LONGPATH', 'COREISO' },
        @{ T = 'Приватність'; K = 'PR_ADID', 'PR_HISTORY', 'PR_RECALL', 'STORESEARCH', 'PHONE' },
        @{ T = 'Функції ШІ'; K = 'AI_CLICK', 'AI_NOTEPAD', 'AI_PAINT', 'AI_EDGE' },
        @{ T = 'Захист підключень'; K = 'HD_RDP', 'HD_ASSIST', 'HD_SMB1', 'HD_FIREWALL' },
        @{ T = 'Мережа'; K = 'DELIVERY', 'DNSFLUSH', 'NETTEST' },
        @{ T = 'Очищення'; K = 'CLEAN', 'CLEANPLUS' },
        @{ T = 'Диски та сховище'; K = 'TRIM', 'RSTORAGE', 'FS' },
        @{ T = 'Відновлення та звіти'; K = 'RP', 'SYSREPAIR', 'PCREPORT' },
        @{ T = 'Вбудовані програми та OneDrive'; K = 'APPS', 'ONEDRIVE' }
    )
    if (-not $script:Folded) { $script:Folded = @{} }
    $grids = @{}
    foreach ($sec in $sections) {
        $sec.Head = New-Object Windows.Controls.Button
        $sec.Head.HorizontalAlignment = 'Left'; $sec.Head.Margin = '0,4,0,10'; $sec.Head.Tag = $sec.T
        $sec.Head.Add_Click({ $script:Folded[$this.Tag] = -not $script:Folded[$this.Tag]; & $showSections })
        $sec.Grid = New-Object Windows.Controls.Primitives.UniformGrid
        $sec.Grid.Columns = 2
        foreach ($k in $sec.K) { $grids[$k] = $sec.Grid }
        [void]$ui.Sections.Children.Add($sec.Head)
        [void]$ui.Sections.Children.Add($sec.Grid)
    }

    # cards
    $boxes = @{}
    $applied = @{}; $pills = @{}
    $revertable = @(Get-RevertableKeys)
    foreach ($key in $allKeys) {
        $item = $Items | Where-Object { $_.K -eq $key }
        $done = ($key -notin 'RP', 'CLEAN') -and (Test-Applied $key)
        $panel = New-Object Windows.Controls.StackPanel

        $title = New-Text $item.Q '#FFFFFF' 16
        $title.FontWeight = 'SemiBold'
        [void]$panel.Children.Add($title)

        $desc = New-Text ($item.Desc -replace '^Що робить:\s*', '') '#A7AFBD' 14
        $desc.Margin = '0,6,0,10'
        [void]$panel.Children.Add($desc)

        $label, $fg, $bg = switch ($item.RecType) {
            'yes'   { 'Радимо',       '#6EE7A0', '#173324' }
            'maybe' { 'За бажанням',  '#F0C674', '#35290F' }
            default { 'Обережно',     '#FF8B94', '#3A1A1F' }
        }
        if ($done) {
            $label = if ($key -in $revertable) { '✓ Застосовано' } else { '✓ Застосовано · без окремого відкату' }
            $fg, $bg = '#8AB4F8', '#1B2A44'
        }
        $pill = New-Object Windows.Controls.Border
        $pill.Background = $brush.ConvertFromString($bg)
        $pill.CornerRadius = '6'; $pill.Padding = '8,2'; $pill.HorizontalAlignment = 'Left'
        $pill.Child = New-Text $label $fg 12.5
        [void]$panel.Children.Add($pill)

        $cb = New-Object Windows.Controls.CheckBox
        $cb.Content = $panel
        $cb.ToolTip = $item.Rec
        [Windows.Automation.AutomationProperties]::SetName($cb, $item.Q)
        $cb.Tag = "$($item.Q) $($item.Desc) $key"
        $cb.IsChecked = $done
        $cb.Uid = $key
        if ($done) { $applied[$key] = $true; $pills[$key] = $pill }
        $boxes[$key] = $cb
        [void]$grids[$key].Children.Add($cb)
    }

    # sidebar
    $navs = @()
    $box = $ui.Nav
    if (-not $script:NavOpen) { $script:NavOpen = @{} }
    # кнопка, що згортає та розгортає панель; стан зберігається між відкриттями вікна
    function New-Fold([string]$Id, [string]$Title, $Panel) {
        $b = New-Object Windows.Controls.Button
        $b.Background = $brush.ConvertFromString('Transparent'); $b.Foreground = $brush.ConvertFromString('#8B93A3')
        $b.Padding = '10,6'; $b.Margin = '0'; $b.FontSize = 12.5; $b.HorizontalAlignment = 'Left'
        $open = $script:NavOpen[$Id] -ne $false
        $Panel.Visibility = if ($open) { 'Visible' } else { 'Collapsed' }
        $b.Content = "$(if ($open) { '▾' } else { '▸' }) $Title".Trim()
        $b.Tag = @{ Id = $Id; Title = $Title; Panel = $Panel }
        [Windows.Automation.AutomationProperties]::SetName($b, "Згорнути або розгорнути: $Id")
        $b.Add_Click({
            $t = $this.Tag
            $open = $t.Panel.Visibility -ne 'Visible'
            $t.Panel.Visibility = if ($open) { 'Visible' } else { 'Collapsed' }
            $this.Content = "$(if ($open) { '▾' } else { '▸' }) $($t.Title)".Trim()
            $script:NavOpen[$t.Id] = $open
        })
        return $b
    }
    foreach ($cat in $categories) {
        $row = New-Object Windows.Controls.DockPanel
        $icon = New-Text ([string][char]$cat.I) '#6EE7A0' 16
        $icon.FontFamily = New-Object Windows.Media.FontFamily('Segoe MDL2 Assets')
        $icon.Width = 30; $icon.VerticalAlignment = 'Center'
        $count = New-Text '' '#8B93A3' 13
        $count.VerticalAlignment = 'Center'
        [Windows.Controls.DockPanel]::SetDock($count, 'Right')
        $name = New-Text $cat.T '#ECEEF2' 15
        [void]$row.Children.Add($count)
        [void]$row.Children.Add($icon)
        [void]$row.Children.Add($name)
        $rb = New-Object Windows.Controls.RadioButton
        $rb.Style = $win.FindResource('Nav')
        $rb.Content = $row; $rb.Tag = $cat
        [Windows.Automation.AutomationProperties]::SetName($rb, $cat.T)
        $navs += @{ Button = $rb; Count = $count; Cat = $cat }
        # окремі панелі розривають групу перемикачів, тому задаємо її явно
        $rb.GroupName = 'Nav'
        if ($cat.G) {
            $box = New-Object Windows.Controls.StackPanel
            $h = New-Fold $cat.G $cat.G $box
            $h.Margin = '0,8,0,2'; $h.FontWeight = 'Bold'
            [void]$ui.Nav.Children.Add($h)
            [void]$ui.Nav.Children.Add($box)
        }
        [void]$box.Children.Add($rb)
        if ($cat.Line) {
            $line = New-Object Windows.Controls.Border
            $line.Height = 1; $line.Margin = '12,8,12,0'; $line.Background = $brush.ConvertFromString('#2F7A4A')
            [void]$box.Children.Add($line)
        }
    }

    # UAC level picker, shown on the security page
    $uacBox = New-Object Windows.Controls.StackPanel
    $head = New-Text 'Сповіщення про зміни на комп''ютері (UAC)' '#FFFFFF' 16; $head.FontWeight = 'SemiBold'; $head.Margin = '0,0,0,10'
    [void]$uacBox.Children.Add($head)
    $now = Get-UacLevel
    $radios = @()
    for ($n = 0; $n -lt $UacLevels.Count; $n++) {
        $txt = New-Object Windows.Controls.StackPanel
        [void]$txt.Children.Add((New-Text $UacLevels[$n].T '#ECEEF2' 15))
        [void]$txt.Children.Add((New-Text $UacLevels[$n].D $(if ($n -eq 3) { '#FF8B94' } else { '#8B93A3' }) 13))
        $r = New-Object Windows.Controls.RadioButton
        $r.GroupName = 'Uac'; $r.Content = $txt; $r.Tag = $n; $r.Margin = '0,0,0,8'
        $r.Foreground = $brush.ConvertFromString('#ECEEF2')
        $r.IsChecked = ($n -eq $now)
        $radios += $r
        [void]$uacBox.Children.Add($r)
    }
    $uacBtn = New-Object Windows.Controls.Button
    $uacBtn.Content = 'Змінити рівень UAC'; $uacBtn.HorizontalAlignment = 'Left'; $uacBtn.Margin = '0,4,0,0'
    $uacBtn.Add_Click({
        $pick = $radios | Where-Object { $_.IsChecked } | Select-Object -First 1
        if (-not $pick) { return }
        $lvl = [int]$pick.Tag
        if ($lvl -eq 3 -and [Windows.MessageBox]::Show('Без UAC шкідлива програма зможе змінювати систему непомітно. Справді вимкнути сповіщення?', 'WinGeHi', 'YesNo', 'Warning') -ne 'Yes') { return }
        try {
            Set-UacLevel $lvl
            [Windows.MessageBox]::Show("Встановлено: $($UacLevels[$lvl].T).", 'WinGeHi', 'OK', 'Information') | Out-Null
        } catch { [Windows.MessageBox]::Show($_.Exception.Message, 'WinGeHi', 'OK', 'Error') | Out-Null }
    })
    [void]$uacBox.Children.Add($uacBtn)
    $uacCard = New-Object Windows.Controls.Border
    $uacCard.Background = $brush.ConvertFromString('#171A21'); $uacCard.BorderBrush = $brush.ConvertFromString('#252A34')
    $uacCard.BorderThickness = '1'; $uacCard.CornerRadius = '14'; $uacCard.Padding = '18,16'
    $uacCard.Child = $uacBox
    [void]$ui.UacPanel.Children.Add($uacCard)

    # first start page
    $runSetup = {
        param($keys, $what)
        if ([Windows.MessageBox]::Show("Запустити: $what?`nХід роботи буде видно в консолі.", 'WinGeHi', 'YesNo', 'Question') -eq 'Yes') {
            $script:SetupKeys = @($keys); $script:GuiAction = 'setup'; $win.Close()
        }
    }
    $intro = New-Text "Для щойно встановленої Windows. Виконуйте згори донизу, після драйверів перезавантажте ПК.`nПапка з файлами: $SetupDir" '#A7AFBD' 14
    $intro.Margin = '0,0,0,14'
    [void]$ui.SetupPanel.Children.Add($intro)
    $pc = Get-Hardware
    $found = New-Text "Ваш ПК: процесор $(if ($pc.Cpu) { $pc.Cpu } else { '?' }), відеокарта $(if ($pc.Gpu) { $pc.Gpu -join ' + ' } else { '?' }), плата $($pc.Board)" '#6EE7A0' 14
    $found.Margin = '0,0,0,14'
    [void]$ui.SetupPanel.Children.Add($found)
    foreach ($step in $SetupSteps) {
        $n = @(Get-SetupFiles $step).Count
        $row = New-Object Windows.Controls.DockPanel
        $btn = New-Object Windows.Controls.Button
        $btn.Content = 'Запустити'; $btn.Tag = $step; $btn.VerticalAlignment = 'Center'
        [Windows.Controls.DockPanel]::SetDock($btn, 'Right')
        $btn.Add_Click({ & $runSetup $this.Tag.K $this.Tag.T })
        $txt = New-Object Windows.Controls.StackPanel
        $t = New-Text $step.T '#FFFFFF' 16; $t.FontWeight = 'SemiBold'
        $d = New-Text $step.D '#A7AFBD' 14; $d.Margin = '0,4,0,4'
        $state = if ($n) { New-Text "Файлів у папці: $n" '#6EE7A0' 13 } else { New-Text "Папка $($step.Dir) порожня" '#F0C674' 13 }
        foreach ($el in $t, $d, $state) { [void]$txt.Children.Add($el) }
        [void]$row.Children.Add($btn); [void]$row.Children.Add($txt)
        $card = New-Object Windows.Controls.Border
        $card.Background = $brush.ConvertFromString('#171A21'); $card.BorderBrush = $brush.ConvertFromString('#252A34')
        $card.BorderThickness = '1'; $card.CornerRadius = '14'; $card.Padding = '18,14'; $card.Margin = '0,0,0,10'
        $card.Child = $row
        [void]$ui.SetupPanel.Children.Add($card)
    }
    $all = New-Object Windows.Controls.Button
    $all.Content = 'Виконати все по черзі'; $all.Background = $brush.ConvertFromString('#238B4A'); $all.HorizontalAlignment = 'Left'; $all.Margin = '0,4,0,0'
    $all.Add_Click({ & $runSetup @($SetupSteps | ForEach-Object { $_.K }) 'усі кроки першого старту' })
    [void]$ui.SetupPanel.Children.Add($all)

    $script:PagesReady = $false
    $script:GuiCat = $categories[1]
    # порожні секції ховаються; під час пошуку всі розкриті
    $showSections = {
        $q = $ui.Search.Text.Trim()
        foreach ($sec in $sections) {
            $any = @($sec.K | Where-Object { $boxes[$_].Visibility -eq 'Visible' }).Count
            $open = $q -or -not $script:Folded[$sec.T]
            $sec.Head.Content = "$(if ($open) { '▾' } else { '▸' }) $($sec.T)"
            $sec.Head.Visibility = if ($any) { 'Visible' } else { 'Collapsed' }
            $sec.Grid.Visibility = if ($any -and $open) { 'Visible' } else { 'Collapsed' }
        }
    }
    $filter = {
        $q = $ui.Search.Text.Trim()
        $shown = 0
        foreach ($key in $boxes.Keys) {
            $c = $boxes[$key]
            $ok = if ($q) { $c.Tag.IndexOf($q, [StringComparison]::CurrentCultureIgnoreCase) -ge 0 } else { $script:GuiCat.K -contains $key }
            if ($script:HideDone -and $applied[$key] -and $c.IsChecked) { $ok = $false }
            $c.Visibility = if ($ok) { 'Visible' } else { 'Collapsed' }
            if ($ok) { $shown++ }
        }
        $ui.Hint.Visibility = if ($ui.Search.Text) { 'Collapsed' } else { 'Visible' }
        $ui.Empty.Visibility = if ($shown) { 'Collapsed' } else { 'Visible' }
        $ui.PageTitle.Text = if ($q) { "Результати пошуку: $shown" } else { $script:GuiCat.T }
        $ui.UacPanel.Visibility = if (-not $q -and $script:GuiCat.T -eq 'Система Windows') { 'Visible' } else { 'Collapsed' }
        $onSetup = (-not $q) -and [bool]$script:GuiCat.Setup
        $ui.SetupPanel.Visibility = if ($onSetup) { 'Visible' } else { 'Collapsed' }
        if ($onSetup) { $ui.Empty.Visibility = 'Collapsed' }
        foreach ($name in 'BtnHide', 'BtnCat', 'BtnAuto', 'BtnNone', 'BtnSaveProfile', 'BtnLoadProfile', 'BtnApply', 'Warn') {
            $ui[$name].Visibility = if ($onSetup) { 'Collapsed' } else { 'Visible' }
        }
        $page = [string]$script:GuiCat.Page
        if ($page -and -not $script:PagesReady) {
            $script:PagesReady = $true
            Initialize-AppPages $win $ui.AppsPanel $ui.RemovePanel
        }
        $ui.AppsPanel.Visibility = if ($page -eq 'apps') { 'Visible' } else { 'Collapsed' }
        $ui.RemovePanel.Visibility = if ($page -eq 'remove') { 'Visible' } else { 'Collapsed' }
        $ui.Toolbar.Visibility = if ($page) { 'Collapsed' } else { 'Visible' }
        if ($page) { $ui.Empty.Visibility = 'Collapsed' }
        foreach ($name in 'BtnApply', 'Warn') { if ($page -and -not $script:GuiCat.K.Count) { $ui[$name].Visibility = 'Collapsed' } }
        & $showSections
        $ui.Scroll.ScrollToTop()
    }
    $refresh = {
        foreach ($n in $navs) {
            $on = @($n.Cat.K | Where-Object { $boxes[$_].IsChecked -and -not $applied[$_] }).Count
            $n.Count.Text = if ($n.Cat.Setup -or -not $n.Cat.K.Count) { '' } else { "$on/$($n.Cat.K.Count)" }
        }
        $total = @($boxes.Keys | Where-Object { $boxes[$_].IsChecked -and -not $applied[$_] }).Count
        $back = @($applied.Keys | Where-Object { -not $boxes[$_].IsChecked }).Count
        $ui.BtnApply.Content = if ($back) { "Застосувати ($total) · відкотити ($back)" } else { "Застосувати ($total)" }
        $ui.BtnHide.Content = if ($script:HideDone) { "Показати застосовані ($($applied.Count))" } else { "Сховати застосовані ($($applied.Count))" }
        foreach ($key in @($applied.Keys)) {
            if ($key -notin $revertable) { continue }
            $pills[$key].Child.Text = if ($boxes[$key].IsChecked) { '✓ Застосовано' } else { '↶ Буде відкочено' }
        }
        $risky = @(@('APPS', 'ONEDRIVE', 'CLEAN', 'CLEANPLUS') | Where-Object { $boxes.ContainsKey($_) -and $boxes[$_].IsChecked -and -not $applied[$_] }).Count
        $ui.Warn.Text = if ($risky) { "Потенційно незворотні дії вибрано: $risky" } else { '' }
    }

    foreach ($n in $navs) { $n.Button.Add_Checked({ $script:GuiCat = $this.Tag; $ui.Search.Text = ''; & $filter }) }
    foreach ($c in $boxes.Values) {
        $c.Add_Checked($refresh)
        $c.Add_Unchecked({
            if ($applied[$this.Uid] -and $this.Uid -notin $revertable) {
                $this.IsChecked = $true
                [Windows.MessageBox]::Show("Для цього пункту немає запису, щоб відкотити його окремо: дія незворотна, застосована не цим скриптом або старою версією.`n`nЯкщо його застосував WinGeHi раніше, спробуйте «Відкат змін».", 'WinGeHi', 'OK', 'Information') | Out-Null
            }
            & $refresh
        })
    }
    $ui.BtnHide.Add_Click({ $script:HideDone = -not $script:HideDone; & $refresh; & $filter })
    $ui.Search.Add_TextChanged($filter)
    $ui.BtnAuto.Add_Click({ foreach ($i in $Items) { if (-not $applied[$i.K]) { $boxes[$i.K].IsChecked = ($i.D -eq 1) } } })
    $ui.BtnCat.Add_Click({ foreach ($key in $script:GuiCat.K) { if (-not $applied[$key] -and ($key -notlike 'ES_*' -or $script:GuiCat.T -ne 'Ігри')) { $boxes[$key].IsChecked = $true } } })
    $win.Add_KeyDown({ if ($_.Key -eq 'F' -and [Windows.Input.Keyboard]::Modifiers -eq 'Control') { $ui.Search.Focus() | Out-Null } })
    $ui.BtnSaveProfile.Add_Click({
        try {
            $dlg = New-Object Microsoft.Win32.SaveFileDialog
            $dlg.Filter = 'Профіль WinGeHi (*.json)|*.json'
            $dlg.FileName = 'WinGeHi_Profile.json'
            if ($dlg.ShowDialog()) {
                $profile = [ordered]@{ App='WinGeHi'; Version='0.7'; Created=(Get-Date).ToString('o'); Selected=@($boxes.Keys | Where-Object { $boxes[$_].IsChecked }) }
                $profile | ConvertTo-Json -Depth 4 | Set-Content -LiteralPath $dlg.FileName -Encoding UTF8
                [Windows.MessageBox]::Show('Профіль збережено.','WinGeHi','OK','Information') | Out-Null
            }
        } catch { [Windows.MessageBox]::Show($_.Exception.Message,'Помилка збереження','OK','Error') | Out-Null }
    })
    $ui.BtnLoadProfile.Add_Click({
        try {
            $dlg = New-Object Microsoft.Win32.OpenFileDialog
            $dlg.Filter = 'Профіль WinGeHi (*.json)|*.json'
            if ($dlg.ShowDialog()) {
                $profile = Get-Content -LiteralPath $dlg.FileName -Raw -ErrorAction Stop | ConvertFrom-Json -ErrorAction Stop
                if ($profile.App -ne 'WinGeHi' -or $null -eq $profile.Selected) { throw 'Файл не є коректним профілем WinGeHi.' }
                foreach ($k in $boxes.Keys) { if (-not $applied[$k]) { $boxes[$k].IsChecked = $false } }
                foreach ($key in @($profile.Selected | ForEach-Object { if ($script:Children.ContainsKey([string]$_)) { $script:Children[[string]$_] } else { $_ } })) { if ($boxes.ContainsKey([string]$key)) { $boxes[[string]$key].IsChecked = $true } }
                & $refresh
                [Windows.MessageBox]::Show('Профіль завантажено. Перевірте вибрані пункти перед застосуванням.','WinGeHi','OK','Information') | Out-Null
            }
        } catch { [Windows.MessageBox]::Show($_.Exception.Message,'Помилка профілю','OK','Error') | Out-Null }
    })
    $ui.BtnNone.Add_Click({ foreach ($k in $boxes.Keys) { if (-not $applied[$k]) { $boxes[$k].IsChecked = $false } } })
    $script:GuiAction = 'exit'
    $ui.BtnUndo.Add_Click({ $script:GuiAction = 'restore'; $win.Close() })
    $ui.BtnApply.Add_Click({
        $sel = @($boxes.Keys | Where-Object { $boxes[$_].IsChecked -and -not $applied[$_] })
        $back = @($applied.Keys | Where-Object { -not $boxes[$_].IsChecked })
		if (-not $sel.Count -and -not $back.Count) {
        [Windows.MessageBox]::Show('Нічого не вибрано для застосування або відкату.', 'WinGeHi', 'OK', 'Information') | Out-Null
        return
		 }
        $msg = "Застосувати вибрані пункти: $($sel.Count). Відкотити: $($back.Count)."
        if ($ui.Warn.Text) { $msg += "`n`n$($ui.Warn.Text) (видалення програм/OneDrive або очищення файлів і кешу)." }
        if ([Windows.MessageBox]::Show($msg, 'WinGeHi', 'YesNo', 'Question') -eq 'Yes') {
            $script:GuiSel = $sel; $script:GuiRevert = $back; $script:GuiAction = 'apply'; $win.Close()
        }
    })
    $startPage = if ($script:OnSetup) { 0 } else { 1 }
    if ($script:ReturnPage) { $startPage = [array]::IndexOf(@($categories | ForEach-Object { [string]$_.Page }), $script:ReturnPage); $script:ReturnPage = $null }
    $navs[$startPage].Button.IsChecked = $true
    & $filter
    & $refresh

    # keep the window inside smaller screens
    $area = [Windows.SystemParameters]::WorkArea
    $win.MinWidth = [Math]::Min($win.MinWidth, $area.Width); $win.MinHeight = [Math]::Min($win.MinHeight, $area.Height)
    $win.Width = [Math]::Min($win.Width, $area.Width); $win.Height = [Math]::Min($win.Height, $area.Height)

    # dark title bar (cosmetic, ignored if unsupported)
    $win.Add_SourceInitialized({
        try {
            if (-not ('WinGeHi.Dwm' -as [type])) {
                Add-Type -Namespace WinGeHi -Name Dwm -MemberDefinition '[System.Runtime.InteropServices.DllImport("dwmapi.dll")] public static extern int DwmSetWindowAttribute(System.IntPtr h, int a, ref int v, int s);'
            }
            $on = 1
            $h = (New-Object Windows.Interop.WindowInteropHelper($win)).Handle
            [void][WinGeHi.Dwm]::DwmSetWindowAttribute($h, 20, [ref]$on, 4)
        } catch { }
    })
    # власний значок замість значка PowerShell: вікно, панель завдань і консоль
    try {
        $iconFile = Join-Path $Root 'App\Assets\WinGeHi.ico'
        if (-not ('WinGeHi.Shell' -as [type])) {
            Add-Type -Namespace WinGeHi -Name Shell -MemberDefinition @'
[System.Runtime.InteropServices.DllImport("shell32.dll")] public static extern int SetCurrentProcessExplicitAppUserModelID([System.Runtime.InteropServices.MarshalAs(System.Runtime.InteropServices.UnmanagedType.LPWStr)] string id);
[System.Runtime.InteropServices.DllImport("kernel32.dll")] public static extern System.IntPtr GetConsoleWindow();
[System.Runtime.InteropServices.DllImport("user32.dll")] public static extern System.IntPtr SendMessage(System.IntPtr h, int m, System.IntPtr w, System.IntPtr l);
'@
        }
        [void][WinGeHi.Shell]::SetCurrentProcessExplicitAppUserModelID('GeHixgod.WinGeHi')
        $win.Icon = [Windows.Media.Imaging.BitmapFrame]::Create([uri]$iconFile)
        Add-Type -AssemblyName System.Drawing
        if (-not $script:ConsoleIcons) { $script:ConsoleIcons = @((New-Object Drawing.Icon($iconFile, 16, 16)), (New-Object Drawing.Icon($iconFile, 32, 32))) }
        foreach ($n in 0, 1) { [void][WinGeHi.Shell]::SendMessage([WinGeHi.Shell]::GetConsoleWindow(), 0x80, [IntPtr]$n, $script:ConsoleIcons[$n].Handle) }
    } catch { }
    Write-Host ('Вікно готове за {0:N1} с' -f $timer.Elapsed.TotalSeconds) -ForegroundColor DarkGray
    [void]$win.ShowDialog()
    return $script:GuiAction
}


