# ---------------------------------------------------------------------
#  Графічне вікно (WPF). Повертає 'apply', 'restore' або 'exit'
# ---------------------------------------------------------------------
function Show-Gui {
    $timer = [Diagnostics.Stopwatch]::StartNew()
    Add-Type -AssemblyName PresentationFramework
    Write-Host (Tr 'scanning') -ForegroundColor DarkGray
    
    [xml]$xaml = @'
<Window xmlns="http://schemas.microsoft.com/winfx/2006/xaml/presentation"
        xmlns:x="http://schemas.microsoft.com/winfx/2006/xaml"
        Title="ApexTune 2026.12.3" Width="1180" Height="800" MinWidth="940" MinHeight="620"
        WindowStartupLocation="CenterScreen" Background="#000000" Foreground="#ECEEF1"
        FontFamily="Segoe UI" FontSize="15" UseLayoutRounding="True" TextOptions.TextFormattingMode="Display">
  <Window.Resources>
    <Style TargetType="Button">
      <Setter Property="Padding" Value="16,10"/><Setter Property="Background" Value="#181818"/>
      <Setter Property="Foreground" Value="#ECEEF1"/><Setter Property="FontSize" Value="14"/>
      <Setter Property="Cursor" Value="Hand"/><Setter Property="Margin" Value="0,0,8,8"/>
      <Setter Property="Template"><Setter.Value>
        <ControlTemplate TargetType="Button">
          <Border x:Name="b" Background="{TemplateBinding Background}" CornerRadius="8" Padding="{TemplateBinding Padding}">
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
      <Setter Property="Cursor" Value="Hand"/><Setter Property="Margin" Value="0,0,0,2"/>
      <Setter Property="Template"><Setter.Value>
        <ControlTemplate TargetType="RadioButton">
          <Border x:Name="b" Background="Transparent" CornerRadius="6" Padding="0,9,10,9">
            <Grid>
              <Grid.ColumnDefinitions><ColumnDefinition Width="12"/><ColumnDefinition Width="*"/></Grid.ColumnDefinitions>
              <Border x:Name="mark" Width="3" Height="18" CornerRadius="2" Background="#4CC28A" HorizontalAlignment="Left" Visibility="Hidden"/>
              <ContentPresenter Grid.Column="1"/>
            </Grid>
          </Border>
          <ControlTemplate.Triggers>
            <Trigger Property="IsMouseOver" Value="True"><Setter TargetName="b" Property="Background" Value="#101010"/></Trigger>
            <Trigger Property="IsKeyboardFocused" Value="True"><Setter TargetName="b" Property="Background" Value="#181818"/></Trigger>
            <Trigger Property="IsChecked" Value="True">
              <Setter TargetName="b" Property="Background" Value="#181818"/>
              <Setter TargetName="mark" Property="Visibility" Value="Visible"/>
            </Trigger>
          </ControlTemplate.Triggers>
        </ControlTemplate>
      </Setter.Value></Setter>
    </Style>
    <Style TargetType="CheckBox">
      <Setter Property="Cursor" Value="Hand"/><Setter Property="Margin" Value="0,0,0,4"/>
      <Setter Property="Template"><Setter.Value>
        <ControlTemplate TargetType="CheckBox">
          <Border x:Name="card" Background="#101010" BorderBrush="#292929" BorderThickness="1" CornerRadius="8" Padding="14,10">
            <Grid>
              <Grid.ColumnDefinitions><ColumnDefinition Width="Auto"/><ColumnDefinition Width="*"/></Grid.ColumnDefinitions>
              <Border x:Name="box" Width="20" Height="20" CornerRadius="5" BorderBrush="#59626F" BorderThickness="2" Margin="0,1,14,0" VerticalAlignment="Top" Background="Transparent">
                <Path x:Name="tick" Data="M 3,8 L 6.5,11.5 L 13,4.5" Stroke="#FFFFFF" StrokeThickness="2.2" Visibility="Hidden"/>
              </Border>
              <ContentPresenter Grid.Column="1" VerticalAlignment="Center"/>
            </Grid>
          </Border>
          <ControlTemplate.Triggers>
            <Trigger Property="IsMouseOver" Value="True"><Setter TargetName="card" Property="Background" Value="#181818"/></Trigger>
            <Trigger Property="IsChecked" Value="True">
              <Setter TargetName="box" Property="Background" Value="#4CC28A"/>
              <Setter TargetName="box" Property="BorderBrush" Value="#4CC28A"/>
              <Setter TargetName="tick" Property="Visibility" Value="Visible"/>
              <Setter TargetName="card" Property="BorderBrush" Value="#303030"/>
            </Trigger>
            <Trigger Property="IsKeyboardFocused" Value="True"><Setter TargetName="card" Property="BorderBrush" Value="#8BE8BD"/></Trigger>
            <Trigger Property="IsEnabled" Value="False"><Setter TargetName="card" Property="Opacity" Value="0.55"/></Trigger>
          </ControlTemplate.Triggers>
        </ControlTemplate>
      </Setter.Value></Setter>
    </Style>
    <Style TargetType="ScrollBar">
      <Setter Property="Width" Value="6"/><Setter Property="MinWidth" Value="6"/>
      <Setter Property="Template"><Setter.Value>
        <ControlTemplate TargetType="ScrollBar">
          <Track x:Name="PART_Track" IsDirectionReversed="True">
            <Track.Thumb>
              <Thumb><Thumb.Template><ControlTemplate TargetType="Thumb">
                <Border Background="#59626F" CornerRadius="3"/>
              </ControlTemplate></Thumb.Template></Thumb>
            </Track.Thumb>
          </Track>
        </ControlTemplate>
      </Setter.Value></Setter>
    </Style>
    <Style TargetType="Expander">
      <Setter Property="Foreground" Value="#ECEEF1"/><Setter Property="Margin" Value="0,0,0,6"/>
      <Setter Property="Template"><Setter.Value>
        <ControlTemplate TargetType="Expander">
          <Border Background="#101010" BorderBrush="#292929" BorderThickness="1" CornerRadius="10">
            <StackPanel>
              <ToggleButton x:Name="head" Cursor="Hand" IsChecked="{Binding IsExpanded, Mode=TwoWay, RelativeSource={RelativeSource TemplatedParent}}" Content="{TemplateBinding Header}">
                <ToggleButton.Template>
                  <ControlTemplate TargetType="ToggleButton">
                    <Border x:Name="bar" Background="Transparent" CornerRadius="8" Padding="17,13">
                      <StackPanel Orientation="Horizontal">
                        <TextBlock x:Name="arrow" Text="&#9656;" Width="22" Foreground="#4CC28A" FontSize="14"/>
                        <TextBlock Text="{Binding Content, RelativeSource={RelativeSource TemplatedParent}}" Foreground="#ECEEF1" FontSize="15" FontWeight="SemiBold"/>
                      </StackPanel>
                    </Border>
                    <ControlTemplate.Triggers>
                      <Trigger Property="IsChecked" Value="True"><Setter TargetName="arrow" Property="Text" Value="&#9662;"/></Trigger>
                      <Trigger Property="IsMouseOver" Value="True"><Setter TargetName="bar" Property="Background" Value="#181818"/></Trigger>
                      <Trigger Property="IsKeyboardFocused" Value="True"><Setter TargetName="bar" Property="Background" Value="#181818"/></Trigger>
                    </ControlTemplate.Triggers>
                  </ControlTemplate>
                </ToggleButton.Template>
              </ToggleButton>
              <Border x:Name="body" Padding="16,6,16,14" Visibility="Collapsed"><ContentPresenter/></Border>
            </StackPanel>
          </Border>
          <ControlTemplate.Triggers>
            <Trigger Property="IsExpanded" Value="True"><Setter TargetName="body" Property="Visibility" Value="Visible"/></Trigger>
          </ControlTemplate.Triggers>
        </ControlTemplate>
      </Setter.Value></Setter>
    </Style>
  </Window.Resources>

  <Grid>
    <Grid.ColumnDefinitions><ColumnDefinition Width="230"/><ColumnDefinition Width="*"/></Grid.ColumnDefinitions>
    <Grid.RowDefinitions><RowDefinition Height="*"/><RowDefinition Height="Auto"/><RowDefinition Height="Auto"/></Grid.RowDefinitions>

    <Border x:Name="Side" Grid.RowSpan="3" Background="#080808" BorderBrush="#292929" BorderThickness="0,0,1,0" Padding="10,16,10,12">
      <DockPanel>
        <StackPanel DockPanel.Dock="Top" Orientation="Horizontal" Margin="8,0,0,18">
          <Canvas Width="30" Height="30">
            <Path Data="M 4,25 L 15,5 L 26,25" Stroke="#4CC28A" StrokeThickness="4" StrokeStartLineCap="Round" StrokeEndLineCap="Round" StrokeLineJoin="Round"/>
            <Path Data="M 11,19 L 19,19" Stroke="#FFFFFF" StrokeThickness="3" StrokeStartLineCap="Round" StrokeEndLineCap="Round"/>
          </Canvas>
          <TextBlock Text="ApexTune" FontSize="19" FontWeight="SemiBold" Margin="8,0,0,0" VerticalAlignment="Center"/>
        </StackPanel>
        <TextBlock x:Name="WinInfo" DockPanel.Dock="Bottom" Margin="10,10,4,0" Foreground="#9BA3AE" FontSize="11.5" TextWrapping="Wrap"/>
        <ScrollViewer VerticalScrollBarVisibility="Auto"><StackPanel x:Name="Nav"/></ScrollViewer>
      </DockPanel>
    </Border>

    <DockPanel Grid.Column="1" Margin="24,16,12,0">
      <Grid DockPanel.Dock="Top" Margin="0,0,6,12">
        <Grid.ColumnDefinitions><ColumnDefinition Width="*"/><ColumnDefinition Width="260"/></Grid.ColumnDefinitions>
        <StackPanel Margin="0,0,16,0">
          <TextBlock x:Name="PageTitle" FontSize="24" FontWeight="SemiBold"/>
          <TextBlock x:Name="PageHint" FontSize="13" Foreground="#9BA3AE" TextWrapping="Wrap"/>
        </StackPanel>
        <Border x:Name="SearchFrame" Grid.Column="1" VerticalAlignment="Top" Background="#101010" BorderBrush="#292929" BorderThickness="1" CornerRadius="8">
          <Grid>
            <TextBlock x:Name="Hint" Text="Пошук (Ctrl+F)" Foreground="#9BA3AE" FontSize="13.5" Margin="14,0" VerticalAlignment="Center" IsHitTestVisible="False"/>
            <TextBox x:Name="Search" Background="Transparent" BorderThickness="0" Foreground="#ECEEF1" CaretBrush="#ECEEF1" Padding="11,8" FontSize="13.5"/>
          </Grid>
        </Border>
      </Grid>
      <WrapPanel x:Name="Toolbar" DockPanel.Dock="Top" Margin="0,0,0,6">
        <Button x:Name="BtnAuto" Content="Рекомендовані"/>
        <Button x:Name="BtnCat" Content="Вибрати весь розділ"/>
        <Button x:Name="BtnNone" Content="Зняти вибір"/>
        <Button x:Name="BtnHide"/>
        <Button x:Name="BtnMore" Content="Профіль ▾" Background="Transparent"/>
        <Popup x:Name="MorePopup" PlacementTarget="{Binding ElementName=BtnMore}" Placement="Bottom" StaysOpen="False" AllowsTransparency="True">
          <Border Background="#181818" BorderBrush="#292929" BorderThickness="1" CornerRadius="8" Padding="6,6,6,2">
            <StackPanel>
              <Button x:Name="BtnSaveProfile" Content="Зберегти профіль" Margin="0,0,0,4"/>
              <Button x:Name="BtnLoadProfile" Content="Завантажити профіль" Margin="0,0,0,4"/>
            </StackPanel>
          </Border>
        </Popup>
      </WrapPanel>
      <StackPanel x:Name="SubTabs" DockPanel.Dock="Top" Orientation="Horizontal" Margin="0,0,0,4"/>
      <ScrollViewer x:Name="Scroll" VerticalScrollBarVisibility="Auto">
        <StackPanel Margin="0,0,10,12">
          <StackPanel x:Name="UacPanel" Visibility="Collapsed" Margin="0,0,0,12"/>
          <StackPanel x:Name="SetupPanel" Visibility="Collapsed"/>
          <StackPanel x:Name="AppsPanel" Visibility="Collapsed"/>
          <StackPanel x:Name="RemovePanel" Visibility="Collapsed"/>
          <StackPanel x:Name="Hub" Visibility="Collapsed">
            <Expander Header="Загальні" IsExpanded="True">
              <StackPanel x:Name="SettingsPanel" Visibility="Collapsed">
            <TextBlock Text="Відкат змін" FontSize="17" FontWeight="SemiBold" Margin="0,0,0,8"/>
            <TextBlock Text="Поверніть окремі параметри до попереднього стану або відкотіть цілу резервну копію." Foreground="#9BA3AE" FontSize="14" TextWrapping="Wrap" Margin="0,0,0,10"/>
            <Button x:Name="BtnUndo" Content="↶ Відкрити режим відкату" HorizontalAlignment="Left" Margin="0,0,0,24"/>
          </StackPanel>
            </Expander>
            <Expander Header="Бекап">
              <StackPanel x:Name="BackupPanel" Visibility="Collapsed"/>
            </Expander>
            <Expander Header="Системна інформація">
              <StackPanel x:Name="SystemPanel" Visibility="Collapsed"/>
            </Expander>
            <Expander Header="Історія">
              <Grid x:Name="HistoryPanel" Visibility="Collapsed" Height="460">
            <Grid.ColumnDefinitions><ColumnDefinition Width="280"/><ColumnDefinition Width="*"/></Grid.ColumnDefinitions>
            <Border Background="#101010" CornerRadius="8" Padding="10" Margin="0,0,10,0">
              <DockPanel>
                <Button x:Name="HistoryRefresh" DockPanel.Dock="Top" Content="Оновити історію" Margin="0,0,0,8"/>
                <ListBox x:Name="HistoryList" Background="Transparent" BorderThickness="0" Foreground="#ECEEF1"/>
              </DockPanel>
            </Border>
            <Border Grid.Column="1" Background="#0B0B0B" CornerRadius="8" Padding="10">
              <TextBox x:Name="HistoryText" IsReadOnly="True" TextWrapping="Wrap" AcceptsReturn="True" VerticalScrollBarVisibility="Auto" Background="Transparent" BorderThickness="0" Foreground="#ECEEF1" FontFamily="Consolas" FontSize="12"/>
            </Border>
          </Grid>
            </Expander>
          </StackPanel>
          <StackPanel x:Name="Sections"/>
          <TextBlock x:Name="Empty" Text="Нічого не знайдено" Foreground="#9BA3AE" Visibility="Collapsed"/>
        </StackPanel>
      </ScrollViewer>
    </DockPanel>

    <Border x:Name="RunPanel" Grid.Row="1" Grid.Column="1" Margin="24,4,18,6" Padding="10" Background="#101010" BorderBrush="#292929" BorderThickness="1" CornerRadius="12" Visibility="Collapsed">
      <Grid><Grid.ColumnDefinitions><ColumnDefinition Width="*"/><ColumnDefinition Width="Auto"/></Grid.ColumnDefinitions><Grid.RowDefinitions><RowDefinition Height="Auto"/><RowDefinition Height="12"/><RowDefinition Height="Auto"/><RowDefinition Height="Auto"/><RowDefinition Height="Auto"/></Grid.RowDefinitions>
        <DockPanel Grid.Row="0"><TextBlock x:Name="RunPercent" DockPanel.Dock="Right" Text="0%" Foreground="#8BE8BD" FontSize="16" FontWeight="Bold" Margin="12,0,0,0"/><TextBlock x:Name="RunStep" Text="Підготовка..." Foreground="#ECEEF1" FontSize="13" VerticalAlignment="Center"/></DockPanel>
        <ProgressBar x:Name="RunBar" Grid.Row="1" Height="10" VerticalAlignment="Center" Minimum="0" Maximum="100" Value="0" Foreground="#4CC28A" Background="#292929"/>
        <DockPanel Grid.Row="2" Margin="0,5,0,0">
          <TextBlock x:Name="RunBarLabel" Text="0 з 0 кроків" HorizontalAlignment="Left" VerticalAlignment="Center" FontSize="12" FontWeight="SemiBold" Foreground="#B9C0CA"/>
        </DockPanel>
        <Grid Grid.Row="3" Margin="0,8,0,0"><Grid.ColumnDefinitions><ColumnDefinition Width="*"/><ColumnDefinition Width="Auto"/><ColumnDefinition Width="Auto"/><ColumnDefinition Width="Auto"/><ColumnDefinition Width="Auto"/></Grid.ColumnDefinitions>
          <TextBlock x:Name="RunStatus" Text="Очікування" Foreground="#9BA3AE" FontSize="11" VerticalAlignment="Center"/>
          <TextBlock x:Name="RunStats" Grid.Column="1" Text="✓ 0  ·  ! 0  ·  × 0" Foreground="#9BA3AE" FontSize="10" VerticalAlignment="Center" Margin="8,0"/>
          <Button x:Name="RunLog" Grid.Column="4" Content="Журнал" Padding="12,5" Margin="6,0,0,0"/>
          <Button x:Name="RunPause" Grid.Column="2" Content="Пауза" Padding="12,5" Margin="6,0,0,0"/>
          <Button x:Name="RunCancel" Grid.Column="3" Content="Скасувати" Padding="12,5" Margin="6,0,0,0" Background="#7A3338"/>
        </Grid>
        <RichTextBox x:Name="RunConsole" Grid.Row="4" Margin="0,8,0,0" Height="110" Visibility="Collapsed" IsReadOnly="True" Background="#0B0B0B" BorderBrush="#292929" Foreground="#9BA3AE" FontFamily="Consolas" FontSize="11" Padding="8" VerticalScrollBarVisibility="Auto">
          <FlowDocument PagePadding="0"><Paragraph Foreground="#9BA3AE">Очікування повідомлень...</Paragraph></FlowDocument>
        </RichTextBox>
      </Grid>
    </Border>

    <Border x:Name="ActionBar" Grid.Row="2" Grid.Column="1" BorderBrush="#292929" BorderThickness="0,1,0,0" Padding="24,10,18,10">
      <DockPanel MinHeight="38">
        <Button x:Name="BtnApply" DockPanel.Dock="Right" Background="#4CC28A" Foreground="#FFFFFF" FontWeight="SemiBold" FontSize="15" Padding="30,10" Margin="0"/>
        <Button x:Name="BtnInstall" DockPanel.Dock="Right" Visibility="Collapsed" Background="#4CC28A" Foreground="#FFFFFF" FontWeight="SemiBold" Padding="30,10" Margin="0"/>
        <Button x:Name="BtnAppsClear" DockPanel.Dock="Right" Visibility="Collapsed" Content="Зняти вибір" Margin="0,0,10,0"/>
        <Button x:Name="BtnUpdateAll" DockPanel.Dock="Left" Visibility="Collapsed" Content="Оновити всі програми" Margin="0,0,10,0"/>
        <TextBlock x:Name="Warn" Foreground="#E5B567" FontSize="13" VerticalAlignment="Center" TextWrapping="Wrap" Margin="0,0,14,0"/>
      </DockPanel>
    </Border>

  </Grid>
</Window>
'@
    $win = [Windows.Markup.XamlReader]::Load((New-Object System.Xml.XmlNodeReader $xaml))
    $win.Title = "ApexTune $AppVersion"
    $global:ApexTuneMainWindow = $win
    $brush = New-Object Windows.Media.BrushConverter
    $ui = @{}
    foreach ($n in 'BtnInstall', 'BtnAppsClear', 'BtnUpdateAll', 'ActionBar', 'PageHint', 'Side', 'SubTabs', 'BtnMore', 'MorePopup', 'WinInfo', 'Nav', 'Hint', 'Search', 'BtnAuto', 'BtnHide', 'BtnCat', 'Toolbar', 'Hub', 'UacPanel', 'SetupPanel', 'AppsPanel', 'RemovePanel', 'SystemPanel', 'SettingsPanel', 'BackupPanel', 'BtnSaveProfile', 'BtnLoadProfile', 'BtnNone', 'PageTitle', 'Scroll', 'Sections', 'Empty', 'BtnUndo', 'BtnApply', 'Warn', 'RunPanel', 'RunPercent', 'RunStep', 'RunBar', 'RunBarLabel', 'RunStatus', 'RunConsole', 'RunPause', 'RunCancel', 'RunStats', 'RunLog', 'HistoryPanel', 'HistoryList', 'HistoryText', 'HistoryRefresh') {
        $ui[$n] = $win.FindName($n)
    }
    
    $categories = @(
        @{ T = 'Після інсталяції'; H = 'Драйвери та компоненти для щойно встановленої Windows';          I = 0xE7C1; K = @(); Setup = $true },
        @{ T = 'Ігри'; H = 'Ігровий режим, графіка та миша'; I = 0xE7FC; K = 'GM_MODE', 'GM_HAGS', 'GM_WINDOW', 'GAMEDVR', 'GAMEBAR', 'MOUSEACCEL', 'ES_RESP', 'ES_MEMCOMP' },
        @{ T = 'Швидкодія'; H = 'Живлення, запуск і фонові процеси'; I = 0xEC4A; K = 'FASTBOOT', 'HIBER', 'POWERPLAN', 'BG', 'EDGE', 'SERV', 'SERV_GEO', 'INDEX', 'FAST', 'STARTUP' },
        @{ T = 'Система'; H = 'Вигляд, Провідник, оновлення та захист'; I = 0xE771; K = 'VISUAL', 'STARTCLEAN', 'UI_ADS', 'UI_WIDGETS', 'UI_COPILOT', 'CTX', 'QL_ENDTASK', 'QL_NUMLOCK', 'XT_DELAY', 'XT_STICKY', 'XT_DRAG', 'XT_HOVER', 'EX_HIDDEN', 'EX_EXT', 'EX_THISPC', 'FOLDERS', 'RECENT', 'NOUPDATE', 'DRV', 'MAINT', 'DV_BITLOCKER', 'DV_WPBT', 'DV_META', 'DV_LONGPATH', 'COREISO', 'APPS', 'ONEDRIVE' },
        @{ T = 'Приватність'; H = 'Телеметрія, реклама, ШІ та мережа'; I = 0xE72E; K = 'PR_ADID', 'PR_HISTORY', 'PR_TELEMETRY', 'PR_RECALL', 'AI_CLICK', 'AI_NOTEPAD', 'AI_PAINT', 'AI_EDGE', 'BINGSEARCH', 'PHONE', 'HD_RDP', 'HD_ASSIST', 'HD_SMB1', 'HD_FIREWALL', 'DELIVERY', 'DNSFLUSH', 'NETTEST' },
        @{ T = 'Обслуговування'; H = 'Очищення, диски, відновлення та звіти'; I = 0xE90F; K = 'CLEAN', 'CLEANPLUS', 'TRIM', 'RSTORAGE', 'FS', 'ES_MPO', 'SYSREPAIR', 'PCREPORT', 'RP' },
        @{ T = 'Програми'; H = 'Встановлення та видалення програм'; I = 0xE896; K = @(); Page = 'apps' },
        @{ T = 'Налаштування'; H = 'Відкат змін, бекапи, відомості про ПК та історія'; I = 0xE713; K = @(); Page = 'settings' }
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
        @{ T = 'Ігрові функції Windows'; K = 'GM_MODE', 'GM_HAGS', 'GM_WINDOW', 'GAMEDVR', 'GAMEBAR', 'MOUSEACCEL' },
        @{ T = 'Тонке налаштування затримок'; K = 'ES_RESP', 'ES_MEMCOMP' },
        @{ T = 'Живлення та запуск'; K = 'FASTBOOT', 'HIBER', 'POWERPLAN', 'STARTUP' },
        @{ T = 'Фонові процеси та служби'; K = 'BG', 'EDGE', 'SERV', 'SERV_GEO', 'INDEX' },
        @{ T = 'Відгук системи'; K = 'FAST' },
        @{ T = 'Зовнішній вигляд і Пуск'; K = 'VISUAL', 'STARTCLEAN', 'UI_ADS', 'UI_WIDGETS', 'UI_COPILOT', 'CTX' },
        @{ T = 'Провідник'; K = 'EX_HIDDEN', 'EX_EXT', 'EX_THISPC', 'FOLDERS', 'RECENT' },
        @{ T = 'Щоденні зручності'; K = 'QL_ENDTASK', 'QL_NUMLOCK', 'XT_DELAY', 'XT_STICKY', 'XT_DRAG', 'XT_HOVER' },
        @{ T = 'Оновлення та драйвери'; K = 'NOUPDATE', 'DRV', 'MAINT' },
        @{ T = 'Пристрій і захист ядра'; K = 'DV_BITLOCKER', 'DV_WPBT', 'DV_META', 'DV_LONGPATH', 'COREISO' },
        @{ T = 'Приватність'; H = 'Телеметрія, реклама, ШІ та мережа'; K = 'PR_ADID', 'PR_HISTORY', 'PR_TELEMETRY', 'PR_RECALL', 'BINGSEARCH', 'PHONE' },
        @{ T = 'Функції ШІ'; K = 'AI_CLICK', 'AI_NOTEPAD', 'AI_PAINT', 'AI_EDGE' },
        @{ T = 'Захист підключень'; K = 'HD_RDP', 'HD_ASSIST', 'HD_SMB1', 'HD_FIREWALL' },
        @{ T = 'Мережа'; K = 'DELIVERY', 'DNSFLUSH', 'NETTEST' },
        @{ T = 'Очищення'; K = 'CLEAN', 'CLEANPLUS' },
        @{ T = 'Диски та сховище'; K = 'TRIM', 'RSTORAGE', 'FS' },
        @{ T = 'Діагностика / Виправлення проблем'; K = 'ES_MPO' },
        @{ T = 'Відновлення та звіти'; K = 'RP', 'SYSREPAIR', 'PCREPORT' },
        @{ T = 'Вбудовані програми та OneDrive'; K = 'APPS', 'ONEDRIVE' }
    )
    if (-not $script:Folded) { $script:Folded = @{} }
    $grids = @{}
    foreach ($sec in $sections) {
        $sec.Head = New-Object Windows.Controls.Button
        $sec.Head.HorizontalAlignment = 'Left'; $sec.Head.Margin = '0,10,0,6'; $sec.Head.Padding = '2,2'; $sec.Head.FontWeight = 'SemiBold'; $sec.Head.Background = $brush.ConvertFromString('Transparent'); $sec.Head.Tag = $sec.T
        $sec.Head.Add_Click({ $script:Folded[$this.Tag] = -not $script:Folded[$this.Tag]; & $showSections })
        $sec.Grid = New-Object Windows.Controls.Primitives.UniformGrid
        $sec.Grid.Columns = 1
        foreach ($k in $sec.K) { $grids[$k] = $sec.Grid }
        [void]$ui.Sections.Children.Add($sec.Head)
        [void]$ui.Sections.Children.Add($sec.Grid)
    }

    # cards
    $boxes = @{}
    $applied = @{}; $pills = @{}; $pendingPills = @{}
    # пункти, які на ноутбуці краще не застосовувати
    $laptopNotes = @{
        HIBER      = 'Не вимикайте гібернацію: без неї ноутбук не збереже роботу, коли сяде батарея.'
        POWERPLAN  = 'Не рекомендовано: більше нагрівання, шуму та витрати батареї.'
        QL_NUMLOCK = 'Без цифрового блока увімкнений NumLock може заважати набирати текст.'
    }
    $noteBlocks = @{}
    $script:IsLaptop = $false
    $script:Revertable = @(Get-RevertableKeys)
    foreach ($key in $allKeys) {
        $item = $Items | Where-Object { $_.K -eq $key }
        $done = $false
        $panel = New-Object Windows.Controls.StackPanel

        $line = New-Object Windows.Controls.WrapPanel
        $pendingPill = New-Object Windows.Controls.Border
        $pendingPill.Background = $brush.ConvertFromString('#422F0B')
        $pendingPill.BorderBrush = $brush.ConvertFromString('#FACC15')
        $pendingPill.BorderThickness = '1'
        $pendingPill.CornerRadius = '4'; $pendingPill.Padding = '6,1'; $pendingPill.Margin = '0,0,8,0'; $pendingPill.VerticalAlignment = 'Center'
        $pendingPill.Visibility = 'Collapsed'
        $pendingText = New-Text '● Буде застосовано' '#FDE047' 11.5
        $pendingText.FontWeight = 'Bold'
        $pendingPill.Child = $pendingText
        [void]$line.Children.Add($pendingPill)
        $title = New-Text $item.Q '#ECEEF1' 15
        $title.Margin = '0,0,10,0'
        [void]$line.Children.Add($title)
        [void]$panel.Children.Add($line)

        $label, $fg, $bg = switch ($item.RecType) {
            'yes'   { 'Радимо',       '#6EE7A0', '#181818' }
            'maybe' { 'За бажанням',  '#F0C674', '#35290F' }
            default { 'Обережно',     '#FF8B94', '#351B27' }
        }
        if ($done) {
            $label = if ($key -in $script:Revertable) { '✓ Застосовано' } else { '✓ Застосовано · без окремого відкату' }
            $fg, $bg = '#8BE8BD', '#171717'
        }
        $pill = New-Object Windows.Controls.Border
        $pill.Background = $brush.ConvertFromString($bg)
        $pill.CornerRadius = '4'; $pill.Padding = '6,0'; $pill.VerticalAlignment = 'Center'
        $pill.Child = New-Text $label $fg 11.5
        [void]$line.Children.Add($pill)
        $desc = New-Text ($item.Desc -replace '^Що робить:\s*', '') '#9BA3AE' 12.5
        $desc.Margin = '0,3,0,0'
        [void]$panel.Children.Add($desc)
        if ($laptopNotes.ContainsKey($key)) {
            # прихований, доки не з'ясуємо, що це ноутбук
            $note = New-Text "⚠ Це ноутбук. $($laptopNotes[$key])" '#F0C674' 12.5
            $note.Margin = '0,5,0,0'; $note.Visibility = 'Collapsed'
            [void]$panel.Children.Add($note)
            $noteBlocks[$key] = $note
        }

        $cb = New-Object Windows.Controls.CheckBox
        $cb.Content = $panel
        $cb.ToolTip = $item.Rec
        [Windows.Automation.AutomationProperties]::SetName($cb, $item.Q)
        $cb.Tag = "$($item.Q) $($item.Desc) $key"
        $cb.IsChecked = $done
        $cb.Uid = $key
        $pills[$key] = $pill; $pendingPills[$key] = $pendingPill; $cb.IsEnabled = $true
        $pill.Tag = @{ Text = $label; Fg = $fg; Bg = $bg }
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
        $b.Background = $brush.ConvertFromString('Transparent'); $b.Foreground = $brush.ConvertFromString('#9BA3AE')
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
        $icon = New-Text ([string][char]$cat.I) '#8BE8BD' 16
        $icon.FontFamily = New-Object Windows.Media.FontFamily('Segoe MDL2 Assets')
        $icon.Width = 24; $icon.VerticalAlignment = 'Center'
        $count = New-Text '' '#9BA3AE' 13
        $count.VerticalAlignment = 'Center'; $count.Margin = '7,0,0,0'
        [Windows.Controls.DockPanel]::SetDock($count, 'Right')
        $name = New-Text $cat.T '#ECEEF1' 15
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
        } else { $box = $ui.Nav }
        [void]$box.Children.Add($rb)
        if ($cat.Line) {
            $line = New-Object Windows.Controls.Border
            $line.Height = 1; $line.Margin = '12,8,12,0'; $line.Background = $brush.ConvertFromString('#303030')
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
        [void]$txt.Children.Add((New-Text $UacLevels[$n].T '#ECEEF1' 15))
        [void]$txt.Children.Add((New-Text $UacLevels[$n].D $(if ($n -eq 3) { '#FF8B94' } else { '#9BA3AE' }) 13))
        $r = New-Object Windows.Controls.RadioButton
        $r.GroupName = 'Uac'; $r.Content = $txt; $r.Tag = $n; $r.Margin = '0,0,0,8'
        $r.Foreground = $brush.ConvertFromString('#ECEEF1')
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
        if ($lvl -eq 3 -and (Show-Msg ('Без UAC шкідлива програма зможе змінювати систему непомітно. Справді вимкнути сповіщення?') ('ApexTune') ('YesNo') ('Warning')) -ne 'Yes') { return }
        try {
            Set-UacLevel $lvl
            (Show-Msg ("Встановлено: $($UacLevels[$lvl].T).") ('ApexTune') ('OK') ('Information')) | Out-Null
        } catch { (Show-Msg ($_.Exception.Message) ('ApexTune') ('OK') ('Error')) | Out-Null }
    })
    [void]$uacBox.Children.Add($uacBtn)
    $uacCard = New-Object Windows.Controls.Border
    $uacCard.Background = $brush.ConvertFromString('#080808'); $uacCard.BorderBrush = $brush.ConvertFromString('#292929')
    $uacCard.BorderThickness = '1'; $uacCard.CornerRadius = '14'; $uacCard.Padding = '18,16'
    $uacCard.Child = $uacBox
    [void]$ui.UacPanel.Children.Add($uacCard)

    # first start page
    $runSetup = {
        param($keys, $what)
        if ((Show-Msg ("Запустити: $what?`nХід роботи відображатиметься внизу цього вікна.") ('ApexTune') ('YesNo') ('Question')) -eq 'Yes') {
            if ($script:StartGuiJob) { & $script:StartGuiJob @{ Action = 'setup'; Setup = @($keys) } }
        }
    }
    $intro = New-Text "Для щойно встановленої Windows. Виконуйте згори донизу, після драйверів перезавантажте ПК.`nПапка з файлами: $SetupDir" '#9BA3AE' 14
    $intro.Margin = '0,0,0,14'
    [void]$ui.SetupPanel.Children.Add($intro)
    # з'являється лише після натискання «Почати перевірку»
    $hwText = New-Text '' '#8BE8BD' 14
    $hwText.Margin = '0,0,0,14'; $hwText.Visibility = 'Collapsed'
    [void]$ui.SetupPanel.Children.Add($hwText)
    $auditBtn = New-Object Windows.Controls.Button
    $auditBtn.Content = 'Почати перевірку'
    $auditBtn.Background = $brush.ConvertFromString('#4CC28A')
    $auditBtn.HorizontalAlignment = 'Left'; $auditBtn.Margin = '0,0,0,12'
    $statusPanel = New-Object Windows.Controls.StackPanel
    $statusPanel.Margin = '0,0,0,14'
    [void]$ui.SetupPanel.Children.Add($auditBtn)
    [void]$ui.SetupPanel.Children.Add($statusPanel)
    $installPanel = New-Object Windows.Controls.StackPanel
    $installPanel.Visibility = 'Collapsed'
    $installHeader = New-Text 'Меню встановлення' '#FFFFFF' 18
    $installHeader.FontWeight = 'SemiBold'; $installHeader.Margin = '0,4,0,10'
    [void]$installPanel.Children.Add($installHeader)
    [void]$ui.SetupPanel.Children.Add($installPanel)
    $script:SetupAuditCompleted = $false
    $statusRows = @()
    foreach ($label in @('Microsoft Visual C++','DirectX June 2010','Відеокарта','Чипсет','Драйвер мережі')) {
        $line = New-Object Windows.Controls.DockPanel; $line.LastChildFill = $true; $line.Margin = '0,3,0,3'
        $mark = New-Object Windows.Controls.TextBlock; $mark.Text = '○'; $mark.FontSize = 17; $mark.FontWeight = 'Bold'; $mark.Foreground = $brush.ConvertFromString('#9BA3AE'); $mark.Width = 26; $mark.VerticalAlignment = 'Center'
        [Windows.Controls.DockPanel]::SetDock($mark,'Left'); [void]$line.Children.Add($mark)
        $info = New-Object Windows.Controls.StackPanel
        $name = New-Text $label '#ECEEF1' 14; $name.FontWeight = 'SemiBold'
        $detail = New-Text 'Ще не перевірено' '#9BA3AE' 12
        [void]$info.Children.Add($name); [void]$info.Children.Add($detail)
        $link = New-Object Windows.Controls.Button
        $link.Content = 'Перевірити оновлення ↗'; $link.Visibility = 'Collapsed'
        $link.FontSize = 11.5; $link.Padding = '8,4'; $link.Margin = '8,0,0,0'; $link.VerticalAlignment = 'Center'
        $link.Add_Click({ Start-Process explorer.exe $this.Tag })
        [Windows.Controls.DockPanel]::SetDock($link,'Right'); [void]$line.Children.Add($link)
        [void]$line.Children.Add($info)
        $card = New-Object Windows.Controls.Border; $card.Background = $brush.ConvertFromString('#000000'); $card.BorderBrush = $brush.ConvertFromString('#292929'); $card.BorderThickness = '1'; $card.CornerRadius = '9'; $card.Padding = '10,7'; $card.Margin = '0,0,0,5'; $card.Child = $line
        [void]$statusPanel.Children.Add($card)
        $statusRows += @{ Mark=$mark; Detail=$detail; Label=$label; Link=$link }
    }
    $stepMarks = @{}
    $setStepState = {
        param($key, $state)
        $sign, $text, $color = switch ($state) {
            'ok'      { '✓', 'Встановлено', '#8BE8BD' }
            'partial' { '●', 'Встановлено частково або потребує уваги', '#F0A33A' }
            'bad'     { '✕', 'Не встановлено або є помилка', '#F06B72' }
            default   { '?', 'Не вдалося визначити', '#8BE8BD' }
        }
        $m = $stepMarks[$key]
        $m.Mark.Text = $sign; $m.Status.Text = $text
        $m.Mark.Foreground = $brush.ConvertFromString($color); $m.Status.Foreground = $brush.ConvertFromString($color)
    }
    $auditBtn.Add_Click({
        $auditBtn.IsEnabled = $false; $auditBtn.Content = 'Перевіряю компоненти та драйвери…'
        # даємо вікну перемалювати кнопку до того, як почнеться опитування системи
        $win.Dispatcher.Invoke([Action]{}, [Windows.Threading.DispatcherPriority]::Render)
        $cpuName = try { (Get-CimInstance Win32_Processor -ErrorAction Stop | Select-Object -First 1).Name.Trim() } catch { 'не визначено' }
        $hwText.Text = "Процесор: $cpuName  ·  $(if ($script:IsLaptop) { 'ноутбук' } else { 'стаціонарний ПК' })"
        $hwText.Visibility = 'Visible'
        $win.Dispatcher.Invoke([Action]{}, [Windows.Threading.DispatcherPriority]::Render)
        try {
            $details = @(Get-SetupAudit)
            for($i=0;$i -lt $statusRows.Count;$i++){
                $d=$details[$i]; $row=$statusRows[$i]
                switch($d.State){
                    'ok' {$row.Mark.Text='✓';$color='#8BE8BD'}
                    'partial' {$row.Mark.Text='●';$color='#F0A33A'}
                    'bad' {$row.Mark.Text='✕';$color='#F06B72'}
                    default {$row.Mark.Text='?';$color='#8BE8BD'}
                }
                $row.Mark.Foreground=$brush.ConvertFromString($color); $row.Detail.Text=$d.Text; $row.Detail.Foreground=$brush.ConvertFromString('#9BA3AE')
                $row.Link.Tag = $d.Url
                $row.Link.Visibility = if ($d.Url) { 'Visible' } else { 'Collapsed' }
            }
            # ті самі результати позначаємо в меню встановлення
            $order = 'VCREDIST', 'DIRECTX', 'GPU', 'CHIPSET', 'LAN'
            for ($i = 0; $i -lt $order.Count; $i++) { & $setStepState $order[$i] $details[$i].State }
            $installPanel.Visibility = 'Visible'
            $script:SetupAuditCompleted = $true
        } catch {
            $failure = $_.Exception.Message
            foreach ($k in 'VCREDIST', 'DIRECTX', 'GPU', 'CHIPSET', 'LAN') { & $setStepState $k 'unknown' }
            for($i=0;$i -lt $statusRows.Count;$i++){
                $statusRows[$i].Mark.Text='?'
                $statusRows[$i].Mark.Foreground=$brush.ConvertFromString('#8BE8BD')
                $statusRows[$i].Detail.Text="Не вдалося завершити перевірку: $failure"
            }
            $installPanel.Visibility = 'Visible'
            $script:SetupAuditCompleted = $true
        } finally { $auditBtn.IsEnabled=$true; $auditBtn.Content='Повторити перевірку' }
    })
    foreach ($step in $SetupSteps) {
        $n = @(Get-SetupFiles $step).Count
        $row = New-Object Windows.Controls.DockPanel
        $btn = New-Object Windows.Controls.Button
        $btn.Content = 'Запустити'; $btn.Tag = $step; $btn.VerticalAlignment = 'Center'
        [Windows.Controls.DockPanel]::SetDock($btn, 'Right')
        $btn.Add_Click({ & $runSetup $this.Tag.K $this.Tag.T })
        $txt = New-Object Windows.Controls.StackPanel
        $t = New-Text $step.T '#FFFFFF' 16; $t.FontWeight = 'SemiBold'
        $d = New-Text $step.D '#9BA3AE' 14; $d.Margin = '0,4,0,4'
        $state = if ($n) { New-Text "Файлів у папці: $n" '#8BE8BD' 13 } else { New-Text "Папка $($step.Dir) порожня" '#F0C674' 13 }
        $status = New-Text $(if ($step.K -eq 'REG') { 'Автоматично не перевіряється' } else { 'Ще не перевірено' }) '#9BA3AE' 13
        $status.FontWeight = 'SemiBold'
        foreach ($el in $t, $d, $status, $state) { [void]$txt.Children.Add($el) }
        $mark = New-Text $(if ($step.K -eq 'REG') { '—' } else { '○' }) '#9BA3AE' 20
        $mark.Width = 32; $mark.FontWeight = 'Bold'; $mark.VerticalAlignment = 'Center'
        [Windows.Controls.DockPanel]::SetDock($mark, 'Left')
        $stepMarks[$step.K] = @{ Mark = $mark; Status = $status }
        [void]$row.Children.Add($btn); [void]$row.Children.Add($mark); [void]$row.Children.Add($txt)
        $card = New-Object Windows.Controls.Border
        $card.Background = $brush.ConvertFromString('#080808'); $card.BorderBrush = $brush.ConvertFromString('#292929')
        $card.BorderThickness = '1'; $card.CornerRadius = '14'; $card.Padding = '18,14'; $card.Margin = '0,0,0,10'
        $card.Child = $row
        [void]$installPanel.Children.Add($card)
    }
    $all = New-Object Windows.Controls.Button
    $all.Content = 'Виконати все по черзі'; $all.Background = $brush.ConvertFromString('#4CC28A'); $all.HorizontalAlignment = 'Left'; $all.Margin = '0,4,0,0'
    $all.Add_Click({ & $runSetup @($SetupSteps | ForEach-Object { $_.K }) 'усі кроки першого старту' })
    [void]$installPanel.Children.Add($all)
    $script:PagesReady = $false
    $script:GuiCat = $categories[0]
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
        $ui.PageHint.Text = if ($q) { 'Пошук по всіх розділах. Esc — очистити.' } else { $script:GuiCat.H }
        $ui.UacPanel.Visibility = if (-not $q -and $script:GuiCat.T -eq 'Система') { 'Visible' } else { 'Collapsed' }
        $onSetup = (-not $q) -and [bool]$script:GuiCat.Setup
        $ui.SetupPanel.Visibility = if ($onSetup) { 'Visible' } else { 'Collapsed' }
        $ui.BtnMore.Visibility = if ($script:GuiCat.Setup) { 'Collapsed' } else { 'Visible' }
        if ($script:GuiCat.Setup) { $ui.MorePopup.IsOpen = $false }
        if ($onSetup) { $ui.Empty.Visibility = 'Collapsed' }
        foreach ($name in 'BtnHide', 'BtnCat', 'BtnAuto', 'BtnNone', 'BtnSaveProfile', 'BtnLoadProfile', 'BtnApply', 'Warn') {
            $ui[$name].Visibility = if ($onSetup) { 'Collapsed' } else { 'Visible' }
        }
        $page = [string]$script:GuiCat.Page
        # вкладки всередині розділу
        $ui.SubTabs.Children.Clear()
        if ($script:GuiCat.Tabs -and -not $q) {
            if (-not $script:SubPage) { $script:SubPage = @{} }
            if ($script:SubPage[$script:GuiCat.T]) { $page = $script:SubPage[$script:GuiCat.T] }
            foreach ($tab in $script:GuiCat.Tabs) {
                $tb = New-Object Windows.Controls.Button
                $tb.Content = $tab[0]; $tb.Tag = $tab[1]; $tb.Margin = '0,0,8,0'
                if ($tab[1] -eq $page) { $tb.Background = $brush.ConvertFromString('#181818') }
                $tb.Add_Click({ $script:SubPage[$script:GuiCat.T] = [string]$this.Tag; & $filter })
                [void]$ui.SubTabs.Children.Add($tb)
            }
        }
        if (($page -eq 'apps' -or $page -eq 'remove') -and -not $script:PagesReady) {
            $script:PagesReady = $true
            Initialize-AppPages $win $ui.AppsPanel $ui.RemovePanel
        }
        if ($q) { $page = '' }
        $ui.AppsPanel.Visibility = if ($page -eq 'apps') { 'Visible' } else { 'Collapsed' }
        $ui.RemovePanel.Visibility = if ($page -eq 'remove') { 'Visible' } else { 'Collapsed' }
        $ui.Hub.Visibility = if ($page -eq 'settings') { 'Visible' } else { 'Collapsed' }
        $ui.SystemPanel.Visibility = if ($page -eq 'settings') { 'Visible' } else { 'Collapsed' }
        $ui.BackupPanel.Visibility = if ($page -eq 'settings') { 'Visible' } else { 'Collapsed' }
        $ui.SettingsPanel.Visibility = if ($page -eq 'settings') { 'Visible' } else { 'Collapsed' }
        $ui.HistoryPanel.Visibility = if ($page -eq 'settings') { 'Visible' } else { 'Collapsed' }
        if ($page -in 'system','profiles','settings' -and -not $script:UtilityPagesReady) {
            $script:UtilityPagesReady = $true
            $addInfo = { param($panel,$heading,$body)
                $h = New-Text $heading '#FFFFFF' 17; $h.FontWeight = 'SemiBold'; $h.Margin = '0,0,0,8'; [void]$panel.Children.Add($h)
                $t = New-Text $body '#9BA3AE' 14; $t.Margin = '0,0,0,14'; [void]$panel.Children.Add($t)
            }
            & $addInfo $ui.SystemPanel 'Відомості про компʼютер' 'Дані з локальної системи. Якщо окремий параметр недоступний, буде показано прочерк.'
            try {
                # Отримуємо дані окремими запитами: так помилка одного WMI/CIM-поля
                # не ламає розбір усього блоку, а фільтр диска не залежить від лапок WQL.
                $os = Get-CimInstance -ClassName Win32_OperatingSystem -ErrorAction Stop
                $cs = Get-CimInstance -ClassName Win32_ComputerSystem -ErrorAction Stop
                $cpu = Get-CimInstance -ClassName Win32_Processor -ErrorAction Stop | Select-Object -First 1
                $gpu = @(Get-CimInstance -ClassName Win32_VideoController -ErrorAction SilentlyContinue | ForEach-Object { $_.Name }) -join '; '
                $disk = Get-CimInstance -ClassName Win32_LogicalDisk -ErrorAction SilentlyContinue | Where-Object { $_.DeviceID -eq 'C:' } | Select-Object -First 1
                $cv = Get-ItemProperty -LiteralPath 'HKLM:\SOFTWARE\Microsoft\Windows NT\CurrentVersion' -ErrorAction SilentlyContinue
                $ubr = if ($null -ne $cv -and $null -ne $cv.UBR) { [string]$cv.UBR } else { '—' }
                $memoryGb = [math]::Round(($cs.TotalPhysicalMemory / 1GB), 1)
                $freeGb = if ($disk) { [math]::Round(($disk.FreeSpace / 1GB), 1) } else { '—' }
                $diskGb = if ($disk) { [math]::Round(($disk.Size / 1GB), 1) } else { '—' }
                $cpuName = if ($cpu) { $cpu.Name } else { '—' }
                $systemText = "Windows: {0} ({1})`nЗбірка: {2}.{3}`nВиробник / модель: {4} {5}`nПроцесор: {6}`nОперативна памʼять: {7:N1} ГБ`nВідеоадаптери: {8}`nСистемний диск C: вільно {9} ГБ з {10} ГБ`nАрхітектура: {11}" -f $os.Caption,$os.Version,$os.BuildNumber,$ubr,$cs.Manufacturer,$cs.Model,$cpuName,$memoryGb,$gpu,$freeGb,$diskGb,$os.OSArchitecture
            } catch { $systemText = "Не вдалося отримати повну інформацію: $($_.Exception.Message)" }
            & $addInfo $ui.SystemPanel 'Конфігурація' $systemText
            & $addInfo $ui.BackupPanel 'Резервні копії налаштувань (Бекап)' 'Перед кожним застосуванням твіків ApexTune автоматично створює точку відновлення Windows, папку Backup_* з undo.csv та JSON-файл стану налаштувань у Data\Backups. Тут можна вручну зберегти поточний стан, експортувати або імпортувати бекап.'
            $script:BackupList = New-Object Windows.Controls.ListBox; $script:BackupList.Height = 220; $script:BackupList.Background = $brush.ConvertFromString('#080808'); $script:BackupList.Foreground = $brush.ConvertFromString('#ECEEF1')
            $refreshBackups = {
                $script:BackupList.Items.Clear()
                $jsonFiles = @(Get-ChildItem -LiteralPath $BackupRoot -Filter 'Settings_*.json' -File -ErrorAction SilentlyContinue | Sort-Object LastWriteTime -Descending)
                foreach ($f in $jsonFiles) {
                    $it = New-Object Windows.Controls.ListBoxItem
                    $kind = if ($f.Name -like 'Settings_auto_*') { 'Авто' } else { 'Вручну' }
                    $countTxt = ''
                    try { $b = Get-Content -LiteralPath $f.FullName -Raw -ErrorAction Stop | ConvertFrom-Json; $countTxt = " · застосовано: $(@($b.Applied).Count)" } catch { }
                    $it.Content = "$($f.LastWriteTime.ToString('yyyy-MM-dd HH:mm:ss')) · [$kind] $($f.Name)$countTxt"
                    $it.Tag = @{ Kind = 'json'; Path = $f.FullName }
                    [void]$script:BackupList.Items.Add($it)
                }
                $undoDirs = @(Get-ChildItem -Path $SearchDirs -Directory -Filter 'Backup_*' -ErrorAction SilentlyContinue | Where-Object { Test-Path (Join-Path $_.FullName 'undo.csv') } | Sort-Object Name -Descending)
                foreach ($d in $undoDirs) {
                    $it = New-Object Windows.Controls.ListBoxItem
                    $it.Content = "$($d.LastWriteTime.ToString('yyyy-MM-dd HH:mm:ss')) · [Відкат] $($d.Name)\undo.csv"
                    $it.Tag = @{ Kind = 'undo'; Path = (Join-Path $d.FullName 'undo.csv') }
                    [void]$script:BackupList.Items.Add($it)
                }
            }
            $saveBackupBtn = New-Object Windows.Controls.Button; $saveBackupBtn.Content = 'Зберегти поточний стан'; $saveBackupBtn.Margin = '0,8,8,0'
            $saveBackupBtn.Add_Click({
                try {
                    $null = New-Item -ItemType Directory -Path $BackupRoot -Force
                    $ts = Get-Date -Format 'yyyyMMdd_HHmmss'
                    $outPath = Join-Path $BackupRoot "Settings_$ts.json"
                    $snap = [ordered]@{
                        App = 'ApexTune'
                        Type = 'SettingsBackup'
                        Trigger = 'Manual'
                        Version = $AppVersion
                        Created = (Get-Date).ToString('o')
                        Applied = @($applied.Keys | Where-Object { $applied[$_] } | Sort-Object)
                        Selected = @($boxes.Keys | Where-Object { $boxes[$_].IsChecked } | Sort-Object)
                    }
                    $snap | ConvertTo-Json -Depth 4 | Set-Content -LiteralPath $outPath -Encoding UTF8
                    & $refreshBackups
                    (Show-Msg "Бекап поточних налаштувань збережено:`n$outPath" 'ApexTune' 'OK' 'Information') | Out-Null
                } catch {
                    (Show-Msg $_.Exception.Message 'Помилка бекапу' 'OK' 'Error') | Out-Null
                }
            })
            $exportBackupBtn = New-Object Windows.Controls.Button; $exportBackupBtn.Content = 'Експортувати...'; $exportBackupBtn.Margin = '0,8,8,0'
            $exportBackupBtn.Add_Click({
                $selItem = $script:BackupList.SelectedItem
                if (-not $selItem -or -not $selItem.Tag) { (Show-Msg 'Виберіть файл бекапу зі списку.' 'ApexTune' 'OK' 'Information') | Out-Null; return }
                try {
                    $src = $selItem.Tag.Path
                    $ext = [IO.Path]::GetExtension($src).TrimStart('.')
                    $dlg = New-Object Microsoft.Win32.SaveFileDialog
                    $dlg.Filter = if ($ext -eq 'csv') { 'Undo CSV (*.csv)|*.csv' } else { 'ApexTune Backup (*.json)|*.json' }
                    $dlg.FileName = [IO.Path]::GetFileName($src)
                    if ($dlg.ShowDialog()) {
                        Copy-Item -LiteralPath $src -Destination $dlg.FileName -Force -ErrorAction Stop
                        (Show-Msg "Бекап експортовано:`n$($dlg.FileName)" 'ApexTune' 'OK' 'Information') | Out-Null
                    }
                } catch {
                    (Show-Msg $_.Exception.Message 'Помилка експорту' 'OK' 'Error') | Out-Null
                }
            })
            $importBackupBtn = New-Object Windows.Controls.Button; $importBackupBtn.Content = 'Імпортувати...'; $importBackupBtn.Margin = '0,8,8,0'
            $importBackupBtn.Add_Click({
                try {
                    $dlg = New-Object Microsoft.Win32.OpenFileDialog
                    $dlg.Filter = 'ApexTune Backup (*.json)|*.json'
                    if (-not $dlg.ShowDialog()) { return }
                    $data = Get-Content -LiteralPath $dlg.FileName -Raw -ErrorAction Stop | ConvertFrom-Json
                    if ($data.App -ne 'ApexTune' -or ($null -eq $data.Applied -and $null -eq $data.Selected -and $null -eq $data.PendingSelection)) {
                        throw 'Некоректний файл бекапу ApexTune.'
                    }
                    $null = New-Item -ItemType Directory -Path $BackupRoot -Force
                    $destName = if ([IO.Path]::GetFileName($dlg.FileName) -like 'Settings_*.json') { [IO.Path]::GetFileName($dlg.FileName) } else { "Settings_import_$(Get-Date -Format 'yyyyMMdd_HHmmss').json" }
                    $destPath = Join-Path $BackupRoot $destName
                    Copy-Item -LiteralPath $dlg.FileName -Destination $destPath -Force -ErrorAction Stop
                    $keysToLoad = @()
                    if ($data.Applied) { $keysToLoad += @($data.Applied) }
                    elseif ($data.Selected) { $keysToLoad += @($data.Selected) }
                    elseif ($data.PendingSelection) { $keysToLoad += @($data.PendingSelection) }
                    $keysToLoad = @($keysToLoad | ForEach-Object { if ($script:Children.ContainsKey([string]$_)) { $script:Children[[string]$_] } else { $_ } } | Select-Object -Unique)
                    foreach ($k in $boxes.Keys) { if (-not $applied[$k]) { $boxes[$k].IsChecked = $false } }
                    $loaded = 0
                    foreach ($k in $keysToLoad) {
                        if ($boxes.ContainsKey([string]$k) -and -not $applied[[string]$k]) { $boxes[[string]$k].IsChecked = $true; $loaded++ }
                    }
                    & $refreshBackups
                    & $refresh
                    (Show-Msg "Бекап імпортовано та збережено в Data\Backups.`nПозначено твіків до застосування: $loaded.`nПеревірте вибір перед натисканням «Застосувати»." 'ApexTune' 'OK' 'Information') | Out-Null
                } catch {
                    (Show-Msg $_.Exception.Message 'Помилка імпорту' 'OK' 'Error') | Out-Null
                }
            })
            $refreshBackupBtn = New-Object Windows.Controls.Button; $refreshBackupBtn.Content = 'Оновити'; $refreshBackupBtn.Margin = '0,8,8,0'; $refreshBackupBtn.Add_Click($refreshBackups)
            $openBackupBtn = New-Object Windows.Controls.Button; $openBackupBtn.Content = 'Відкрити папку бекапів'; $openBackupBtn.Margin = '0,8,0,0'; $openBackupBtn.Add_Click({ if (Test-Path $BackupRoot) { Start-Process explorer.exe -ArgumentList @($BackupRoot) } })
            $backupBtns = New-Object Windows.Controls.WrapPanel
            foreach ($b in $saveBackupBtn, $exportBackupBtn, $importBackupBtn, $refreshBackupBtn, $openBackupBtn) { [void]$backupBtns.Children.Add($b) }
            [void]$ui.BackupPanel.Children.Add($script:BackupList)
            [void]$ui.BackupPanel.Children.Add($backupBtns)
            & $refreshBackups
            $verHead = New-Text "ApexTune $AppVersion · by GeHi" '#FFFFFF' 17; $verHead.FontWeight = 'SemiBold'; $verHead.Margin = '0,0,0,10'; [void]$ui.SettingsPanel.Children.Add($verHead)
            $openLogs = New-Object Windows.Controls.Button; $openLogs.Content = 'Відкрити папку журналів'; $openLogs.HorizontalAlignment = 'Left'; $openLogs.Add_Click({ if (Test-Path $LogDir) { Start-Process explorer.exe -ArgumentList @($LogDir) } }); [void]$ui.SettingsPanel.Children.Add($openLogs)
        }
        if ($page -eq 'settings' -and -not $script:HistoryReady) {
            $script:HistoryReady = $true
            $historyLoad = {
                $ui.HistoryList.Items.Clear()
                $files = @(Get-ChildItem -Path $LogDir,$Root -Filter '*.txt' -File -ErrorAction SilentlyContinue | Where-Object { $_.Name -match '^(ApexTune|ApexTune)_' } | Sort-Object LastWriteTime -Descending -Unique)
                foreach ($f in $files) {
                    $item = New-Object Windows.Controls.ListBoxItem
                    $item.Content = "$($f.LastWriteTime.ToString('yyyy-MM-dd HH:mm')) · $($f.Name)"
                    $item.Tag = $f.FullName
                    [void]$ui.HistoryList.Items.Add($item)
                }
                $runs = @(Get-ChildItem -Path $LogDir -Filter '*_run_*.json' -File -ErrorAction SilentlyContinue | Sort-Object LastWriteTime -Descending)
                foreach ($f in $runs) {
                    $item = New-Object Windows.Controls.ListBoxItem
                    try { $meta = Get-Content -LiteralPath $f.FullName -Raw | ConvertFrom-Json; $item.Content = "$($meta.Finished) · $($meta.Action) · $($meta.Result)" } catch { $item.Content = $f.Name }
                    $item.Tag = $f.FullName; [void]$ui.HistoryList.Items.Add($item)
                }
                if (-not $files.Count -and -not $runs.Count) { $ui.HistoryText.Text = 'Історія ще порожня. Журнали зʼявляться після виконання операцій.' }
            }
            $ui.HistoryRefresh.Add_Click($historyLoad)
            $ui.HistoryList.Add_SelectionChanged({
                if ($ui.HistoryList.SelectedItem) {
                    try { $path = $ui.HistoryList.SelectedItem.Tag; $raw = Get-Content -LiteralPath $path -Raw -ErrorAction Stop; if ([IO.Path]::GetExtension($path) -eq '.json') { $ui.HistoryText.Text = ($raw | ConvertFrom-Json | ConvertTo-Json -Depth 8) } else { $ui.HistoryText.Text = $raw } }
                    catch { $ui.HistoryText.Text = "Не вдалося прочитати журнал: $($_.Exception.Message)" }
                }
            })
            & $historyLoad
        }
        $ui.Toolbar.Visibility = if ($page) { 'Collapsed' } else { 'Visible' }
        if ($page) { $ui.Empty.Visibility = 'Collapsed' }
        foreach ($name in 'BtnApply', 'Warn') { if ($page -and -not $script:GuiCat.K.Count) { $ui[$name].Visibility = 'Collapsed' } }
        # кнопки встановлення програм закріплені в нижній панелі
        foreach ($name in 'BtnInstall', 'BtnAppsClear', 'BtnUpdateAll') { $win.FindName($name).Visibility = if ($page -eq 'apps') { 'Visible' } else { 'Collapsed' } }
        $ui.ActionBar.Visibility = if ($page -eq 'apps' -or $ui.BtnApply.Visibility -eq 'Visible') { 'Visible' } else { 'Collapsed' }
        & $showSections
        $ui.Scroll.ScrollToTop()
    }
    $refresh = {
        foreach ($n in $navs) {
            $done = @($n.Cat.K | Where-Object { $applied[$_] }).Count
            $new = @($n.Cat.K | Where-Object { $boxes[$_].IsChecked -and -not $applied[$_] }).Count
            $n.Count.Text = if ($n.Cat.Setup -or -not $n.Cat.K.Count) { '' } elseif ($new) { "$done/$($n.Cat.K.Count)  +$new" } else { "$done/$($n.Cat.K.Count)" }
        }
        $total = @($boxes.Keys | Where-Object { $boxes[$_].IsChecked -and -not $applied[$_] }).Count
        $back = @($applied.Keys | Where-Object { $applied[$_] -and -not $boxes[$_].IsChecked }).Count
        $ui.BtnApply.Content = if ($back) { "Застосувати ($total) · відкотити ($back)" } else { "Застосувати ($total)" }
        $doneAll = @($applied.Keys | Where-Object { $applied[$_] }).Count
        $ui.BtnHide.Content = if ($script:HideDone) { "Показати застосовані ($doneAll)" } else { "Сховати застосовані ($doneAll)" }
        foreach ($key in @($boxes.Keys)) {
            if ($applied[$key]) {
                $pendingPills[$key].Visibility = 'Collapsed'
                if ($key -notin $script:Revertable) { continue }
                $pills[$key].Child.Text = if ($boxes[$key].IsChecked) { '✓ Застосовано' } else { '↶ Буде відкочено' }
            } elseif ($boxes[$key].IsChecked) {
                $orig = $pills[$key].Tag
                $pills[$key].Background = $brush.ConvertFromString($orig.Bg)
                $pills[$key].Child.Foreground = $brush.ConvertFromString($orig.Fg)
                $pills[$key].Child.Text = $orig.Text
                $pendingPills[$key].Visibility = 'Visible'
            } else {
                $orig = $pills[$key].Tag
                $pills[$key].Background = $brush.ConvertFromString($orig.Bg)
                $pills[$key].Child.Foreground = $brush.ConvertFromString($orig.Fg)
                $pills[$key].Child.Text = $orig.Text
                $pendingPills[$key].Visibility = 'Collapsed'
            }
        }
        $risky = @(@('APPS', 'ONEDRIVE', 'CLEAN', 'CLEANPLUS') | Where-Object { $boxes.ContainsKey($_) -and $boxes[$_].IsChecked -and -not $applied[$_] }).Count
        $ui.Warn.Text = if ($risky) { "Потенційно незворотні дії вибрано: $risky" } else { '' }
    }

    foreach ($n in $navs) { $n.Button.Add_Checked({ $script:GuiCat = $this.Tag; $ui.Search.Text = ''; & $filter }) }
    foreach ($c in $boxes.Values) {
        $c.Add_Checked($refresh)
        $c.Add_Unchecked({
            if ($applied[$this.Uid] -and $this.Uid -notin $script:Revertable) {
                $this.IsChecked = $true
                (Show-Msg ("Для цього пункту немає запису, щоб відкотити його окремо: дія незворотна, застосована не цим скриптом або старою версією.`n`nЯкщо його застосував ApexTune раніше, спробуйте повний відкат: Налаштування → Відкат змін.") ('ApexTune') ('OK') ('Information')) | Out-Null
            }
            & $refresh
        })
    }
    $ui.BtnHide.Add_Click({ $script:HideDone = -not $script:HideDone; & $refresh; & $filter })
    # пошук чекає паузу в наборі, щоб не перемальовувати список на кожній літері
    $searchTimer = New-Object Windows.Threading.DispatcherTimer
    $searchTimer.Interval = [TimeSpan]::FromMilliseconds(150)
    $searchTimer.Add_Tick({ $searchTimer.Stop(); & $filter })
    $ui.Search.Add_TextChanged({
        $ui.Hint.Visibility = if ($ui.Search.Text) { 'Collapsed' } else { 'Visible' }
        $searchTimer.Stop(); $searchTimer.Start()
    })
    $ui.BtnAuto.Add_Click({ foreach ($i in $Items) { if (-not $applied[$i.K]) { $boxes[$i.K].IsChecked = ($i.D -eq 1) -and -not ($script:IsLaptop -and $laptopNotes.ContainsKey($i.K)) } } })
    $ui.BtnCat.Add_Click({ foreach ($key in $script:GuiCat.K) { if (-not $applied[$key] -and ($key -notlike 'ES_*' -or $script:GuiCat.T -ne 'Ігри') -and -not ($script:IsLaptop -and $laptopNotes.ContainsKey($key))) { $boxes[$key].IsChecked = $true } } })
    $win.Add_KeyDown({
        $ctrl = [Windows.Input.Keyboard]::Modifiers -eq 'Control'
        if ($_.Key -eq 'F' -and $ctrl) { $ui.Search.Focus() | Out-Null; $ui.Search.SelectAll() }
        elseif ($_.Key -eq 'Escape' -and $ui.Search.Text) { $ui.Search.Text = '' }
        elseif ($ctrl -and [string]$_.Key -match '^D([1-8])$') { $navs[[int]$Matches[1] - 1].Button.IsChecked = $true }
    })
    $ui.BtnMore.Add_Click({ $ui.MorePopup.IsOpen = -not $ui.MorePopup.IsOpen })
    $ui.BtnSaveProfile.Add_Click({ $ui.MorePopup.IsOpen = $false })
    $ui.BtnLoadProfile.Add_Click({ $ui.MorePopup.IsOpen = $false })
    $ui.BtnSaveProfile.Add_Click({
        try {
            $dlg = New-Object Microsoft.Win32.SaveFileDialog
            $dlg.Filter = 'Профіль ApexTune (*.json)|*.json'
            $profileDir = Join-Path $Root 'Data\Profiles'; $null = New-Item -ItemType Directory -Path $profileDir -Force
            $dlg.InitialDirectory = $profileDir
            $dlg.FileName = 'ApexTune_Profile.json'
            if ($dlg.ShowDialog()) {
                $profile = [ordered]@{ App='ApexTune'; Version=$AppVersion; Created=(Get-Date).ToString('o'); Selected=@($boxes.Keys | Where-Object { $boxes[$_].IsChecked }) }
                $profile | ConvertTo-Json -Depth 4 | Set-Content -LiteralPath $dlg.FileName -Encoding UTF8
                (Show-Msg ('Профіль збережено.') ('ApexTune') ('OK') ('Information')) | Out-Null
                if ($script:ProfileList) { $script:ProfileList.Items.Clear(); foreach ($f in @(Get-ChildItem -LiteralPath $profileDir -Filter '*.json' -File -ErrorAction SilentlyContinue | Sort-Object LastWriteTime -Descending)) { $it = New-Object Windows.Controls.ListBoxItem; $it.Content = $f.BaseName; $it.Tag = $f.FullName; [void]$script:ProfileList.Items.Add($it) } }
            }
        } catch { (Show-Msg ($_.Exception.Message) ('Помилка збереження') ('OK') ('Error')) | Out-Null }
    })
    $ui.BtnLoadProfile.Add_Click({
        try {
            $dlg = New-Object Microsoft.Win32.OpenFileDialog
            $dlg.Filter = 'Профіль ApexTune (*.json)|*.json'
            if ($dlg.ShowDialog()) {
                $profile = Get-Content -LiteralPath $dlg.FileName -Raw -ErrorAction Stop | ConvertFrom-Json -ErrorAction Stop
                if ($profile.App -notin 'ApexTune', 'ApexTune' -or $null -eq $profile.Selected) { throw 'Файл не є коректним профілем ApexTune.' }
                foreach ($k in $boxes.Keys) { if (-not $applied[$k]) { $boxes[$k].IsChecked = $false } }
                foreach ($key in @($profile.Selected | ForEach-Object { if ($script:Children.ContainsKey([string]$_)) { $script:Children[[string]$_] } else { $_ } })) { if ($boxes.ContainsKey([string]$key)) { $boxes[[string]$key].IsChecked = $true } }
                & $refresh
                (Show-Msg ('Профіль завантажено. Перевірте вибрані пункти перед застосуванням.') ('ApexTune') ('OK') ('Information')) | Out-Null
            }
        } catch { (Show-Msg ($_.Exception.Message) ('Помилка профілю') ('OK') ('Error')) | Out-Null }
    })
    $ui.BtnNone.Add_Click({ foreach ($k in $boxes.Keys) { if (-not $applied[$k]) { $boxes[$k].IsChecked = $false } } })
    $script:GuiAction = 'exit'
    $runState = @{ Process = $null; File = $null; Output = $null; Position = 0; Rest = ''; Done = $true; Paused = $false; Action = '' }
    $runTimer = New-Object Windows.Threading.DispatcherTimer
    $runTimer.Interval = [TimeSpan]::FromMilliseconds(300)
    $startEmbedded = {
        param($job)
        if (-not $runState.Done) { return }
        $file = Join-Path $env:TEMP ("ApexTune_live_{0}.xml" -f [guid]::NewGuid().ToString('N'))
        $out = "$file.log"
        $job.GuiPid = $PID
        $job | Export-Clixml -LiteralPath $file
        $runState.File = $file; $runState.Output = $out; $runState.Position = 0; $runState.Rest = ''
        $runState.Done = $false; $runState.Paused = $false; $runState.Action = [string]$job.Action
        $runState.Job = $job; $runState.Summary = $null; $runState.StepWarn = 0; $runState.StepBad = 0; $runState.StepErrorsStart = 0; $runState.StepWarningsStart = 0
        $runState.Success = 0; $runState.Warning = 0; $runState.Errors = 0; $runState.Started = (Get-Date).ToString('yyyy-MM-dd HH:mm:ss'); $runState.LogFile = $null
        $ui.RunStats.Text = '✓ 0  ·  ! 0  ·  × 0'
        $ui.RunPanel.Visibility = 'Visible'
        # під час першого старту в журналі є списки для вибору, тому там він відкритий
        $ui.RunConsole.Visibility = if ($job.Action -eq 'setup') { 'Visible' } else { 'Collapsed' }
        $ui.RunBar.Value = 0; $ui.RunPercent.Text = '0%'; $ui.RunBarLabel.Text = '0 з 0 · Підготовка'
        $ui.RunStep.Text = 'Запуск завдання...'; $ui.RunStatus.Text = 'Працює у фоновому процесі'; $ui.RunConsole.Document.Blocks.Clear(); & $appendConsole '> Запуск фонового процесу...' 'info'
        $ui.RunPause.Content = 'Пауза'; $ui.RunPause.IsEnabled = $true
        $ui.RunCancel.IsEnabled = $true; $ui.RunCancel.Content = 'Скасувати'
        foreach ($name in 'BtnAuto','BtnCat','BtnNone','BtnSaveProfile','BtnLoadProfile','BtnApply','BtnUndo','BtnHide','Search','BtnInstall','BtnAppsClear','BtnUpdateAll','AppsPanel') { $ui[$name].IsEnabled = $false }
        $args = "-NoProfile -ExecutionPolicy Bypass -File `"$(Join-Path $Root 'ApexTune.ps1')`" -JobFile `"$file`""
        try {
            $runState.Process = Start-Process powershell.exe -PassThru -WindowStyle Hidden -RedirectStandardOutput $out -RedirectStandardError "$file.err" -ArgumentList $args -ErrorAction Stop
            $null = $runState.Process.Handle   # без цього PowerShell 5.1 не віддає код завершення
            $runTimer.Start()
        } catch {
            $runState.Done = $true
            $ui.RunStatus.Text = 'Не вдалося запустити фонове завдання'
            & $appendConsole $_.Exception.Message 'error'
            foreach ($name in 'BtnAuto','BtnCat','BtnNone','BtnSaveProfile','BtnLoadProfile','BtnApply','BtnUndo','BtnHide','Search','BtnInstall','BtnAppsClear','BtnUpdateAll','AppsPanel') { $ui[$name].IsEnabled = $true }
            $ui.RunCancel.IsEnabled = $true; $ui.RunCancel.Content = 'Приховати'
        }
    }
    $appendConsole = {
        param([string]$Message, [string]$Kind = 'info')
        if ([string]::IsNullOrWhiteSpace($Message)) { return }
        $blocks = $ui.RunConsole.Document.Blocks
        if ($blocks.Count -ge 400) { $blocks.RemoveAt($blocks.Count - 1) }
        $color = switch ($Kind) { 'success' { '#8BE8BD' } 'warning' { '#E5B567' } 'error' { '#F07878' } 'step' { '#75DDAA' } default { '#A9B8C8' } }
        $paragraph = New-Object Windows.Documents.Paragraph
        $paragraph.Margin = [Windows.Thickness]::new(0)
        $run = New-Object Windows.Documents.Run($Message)
        $run.Foreground = $brush.ConvertFromString($color)
        $paragraph.Inlines.Add($run)
        $ui.RunConsole.Document.Blocks.Add($paragraph)
        $ui.RunConsole.ScrollToEnd()
    }
    $script:StartGuiJob = $startEmbedded.GetNewClosure()
    $runTimer.Add_Tick({
        try {
        if ($runState.Output -and (Test-Path -LiteralPath $runState.Output)) {
            $fs = [IO.File]::Open($runState.Output,'Open','Read','ReadWrite')
            try { [void]$fs.Seek($runState.Position,'Begin'); $reader = New-Object IO.StreamReader($fs,[Text.Encoding]::UTF8); $chunk = $runState.Rest + $reader.ReadToEnd().Replace([string][char]0,''); $runState.Position = $fs.Position } finally { $fs.Close() }
            $lines = $chunk -split "`n"; $runState.Rest = $lines[-1]
            foreach ($line in @($lines | Select-Object -First ($lines.Count - 1))) {
                $line = $line.TrimEnd()
                if ($line -match '^##Q\|ASK\|([0-9a-f]{32})\|([A-Za-z0-9+/=]+)$') {
                    # запитання фонового процесу показуємо у вікні, яке належить головному
                    $responsePath = "$($runState.File).$($Matches[1]).response"
                    $askData = $Matches[2]; $answer = ''
                    $statusBefore = $ui.RunStatus.Text
                    try {
                        $ask = [Text.Encoding]::UTF8.GetString([Convert]::FromBase64String($askData)) | ConvertFrom-Json
                        $ui.RunStatus.Text = 'Очікую вашої відповіді'
                        if ($win.WindowState -eq 'Minimized') { $win.WindowState = 'Normal' }
                        [void]$win.Activate()
                        $answer = [string](Show-Msg ([string]$ask.Text) ([string]$ask.Title) ([string]$ask.Buttons) ([string]$ask.Icon))
                    } catch { & $appendConsole "Не вдалося показати запитання: $($_.Exception.Message)" 'error' }
                    $ui.RunStatus.Text = $statusBefore
                    # спершу тимчасовий файл, щоб процес не прочитав порожню відповідь
                    Set-Content -LiteralPath "$responsePath.tmp" -Value $answer -Encoding ASCII
                    Move-Item -LiteralPath "$responsePath.tmp" -Destination $responsePath -Force
                } elseif ($line -match '^##Q\|GPU\|([A-Za-z0-9_-]+)$') {
                    $requestId = $Matches[1]
                    $choice = $null
                    [xml]$choiceXaml = @'
<Window xmlns="http://schemas.microsoft.com/winfx/2006/xaml/presentation" xmlns:x="http://schemas.microsoft.com/winfx/2006/xaml" Title="ApexTune — вибір відеокарти" Width="440" SizeToContent="Height" ResizeMode="NoResize" WindowStartupLocation="CenterOwner" ShowInTaskbar="False" Background="#101010" Foreground="#ECEEF1" FontFamily="Segoe UI">
  <Border Padding="22" BorderBrush="#292929" BorderThickness="1" CornerRadius="10">
    <StackPanel>
      <TextBlock Text="Не вдалося визначити виробника відеокарти." FontSize="16" FontWeight="SemiBold" TextWrapping="Wrap" Margin="0,0,0,8"/>
      <TextBlock Text="Оберіть виробника вашої відеокарти:" Foreground="#ECEEF1" Margin="0,0,0,18"/>
      <UniformGrid Columns="3">
        <Button x:Name="NVIDIA" Content="NVIDIA" Tag="NVIDIA" Margin="0,0,8,0" Padding="12,9" Background="#181818" Foreground="#ECEEF1"/>
        <Button x:Name="AMD" Content="AMD" Tag="AMD" Margin="0,0,8,0" Padding="12,9" Background="#181818" Foreground="#ECEEF1"/>
        <Button x:Name="Intel" Content="Intel" Tag="Intel" Padding="12,9" Background="#181818" Foreground="#ECEEF1"/>
      </UniformGrid>
      <Button x:Name="CancelChoice" Content="Скасувати" HorizontalAlignment="Right" Margin="0,16,0,0" Padding="14,7" Background="#292929" Foreground="#D6D6DC"/>
    </StackPanel>
  </Border>
</Window>
'@
                    $choiceWindow = [Windows.Markup.XamlReader]::Load((New-Object System.Xml.XmlNodeReader $choiceXaml))
                    $choiceWindow.Owner = $win
                    foreach ($vendorName in 'NVIDIA','AMD','Intel') {
                        $vendorButton = $choiceWindow.FindName($vendorName)
                        $vendorButton.Add_Click({ $choiceWindow.Tag = [string]$this.Tag; $choiceWindow.Close() }.GetNewClosure())
                    }
                    $choiceWindow.Tag = ''
                    $choiceWindow.FindName('CancelChoice').Add_Click({ $choiceWindow.Close() }.GetNewClosure())
                    [void]$choiceWindow.ShowDialog()
                    $choice = [string]$choiceWindow.Tag
                    $responsePath = "$($runState.File).gpu.response"
                    Set-Content -LiteralPath $responsePath -Value $choice -Encoding ASCII
                } elseif ($line -match '^##P\|(\d+)\|(\d+)\|(RUN|DONE)\|(.*)$') {
                    $done = [int]$Matches[1]; $total = [int]$Matches[2]; $phase = $Matches[3]; $name = ($Matches[4] -replace '\s+', ' ').Trim()
                    if ($name.Length -gt 38) { $name = $name.Substring(0,35).TrimEnd() + '…' }
                    $pct = if ($total -gt 0) { [Math]::Min(100,[int][Math]::Floor(100*$done/$total)) } else { 0 }
                    $ui.RunBar.Value = $pct; $ui.RunPercent.Text = "$pct%"
                    $phaseText = if ($phase -eq 'RUN') { 'Виконується' } else { 'Готово' }
                    $ui.RunBarLabel.Text = "$done з $total кроків"
                    $ui.RunStep.Text = "$phaseText`: $name"
                    if ($phase -eq 'RUN') {
                        $runState.StepErrorsStart = $runState.Errors
                        $runState.StepWarningsStart = $runState.Warning
                        & $appendConsole "▶ $name" 'step'
                    } elseif ($runState.Errors -gt $runState.StepErrorsStart) {
                        $runState.StepBad++
                        & $appendConsole "⚠ $name — завершено з помилками" 'error'
                    } elseif ($runState.Warning -gt $runState.StepWarningsStart) {
                        $runState.StepWarn++
                        & $appendConsole "! $name — завершено з попередженнями" 'warning'
                    } else {
                        $runState.Success++
                        & $appendConsole "✓ $name" 'success'
                    }
                    # лічильник рахує завершені кроки, а не рядки журналу
                    $ui.RunStats.Text = "✓ $($runState.Success)  ·  ! $($runState.StepWarn)  ·  × $($runState.StepBad)"
                } elseif ($line -match '^##R\|([A-Za-z0-9+/=]+)$') {
                    # окремий крок: у PowerShell 5.1 ConvertFrom-Json віддає масив одним об'єктом
                    $parsed = [Text.Encoding]::UTF8.GetString([Convert]::FromBase64String($Matches[1])) | ConvertFrom-Json
                    $runState.Summary = @($parsed)
                } elseif ($line -match '^##L\|(success|warning|error|step|info)\|(.*)$') {
                    $kind = $Matches[1]; $message = $Matches[2]
                    & $appendConsole $message $kind
                    if ($kind -eq 'warning') { $runState.Warning++ }
                    elseif ($kind -eq 'error') { $runState.Errors++ }
                    if ($kind -eq 'error') { $ui.RunStatus.Text = 'Виявлено помилку' }
                    elseif ($kind -eq 'warning') { $ui.RunStatus.Text = 'Є попередження' }
                } elseif ($line) {
                    $ui.RunStatus.Text = $line
                    $kind = if ($line -match '(?i)^\s*(увага|warning|попередження)\s*:') { 'warning' } elseif ($line -match '(?i)помил|error|failed|exception') { 'error' } elseif ($line -match '(?i)уваг|warning|пропущ') { 'warning' } elseif ($line -match '(?i)заверш|успіш|готово|success') { 'success' } else { 'info' }
                    & $appendConsole $line $kind
                }
            }
        }
        if (-not $runState.Process -or -not $runState.Process.HasExited) { return }
        $runTimer.Stop(); $err = Get-Content "$($runState.File).err" -Raw -ErrorAction SilentlyContinue; $runState.Done = $true
        # PowerShell пише в stderr і службові записи (прогрес, попередження) у форматі CLIXML: це не помилки
        if ($err -match '^\s*#< CLIXML') {
            $err = (@([regex]::Matches($err, '<S S="Error">(.*?)</S>') | ForEach-Object { $_.Groups[1].Value -replace '_x000D__x000A_', ' ' }) -join ' ').Trim()
        }
        try {
            $historyDir = $LogDir
            $null = New-Item -ItemType Directory -Path $historyDir -Force
            $latestLog = Get-ChildItem -Path $LogDir, $Root -Filter 'ApexTune_*.txt' -File -ErrorAction SilentlyContinue | Sort-Object LastWriteTime -Descending | Select-Object -First 1
            if ($latestLog) { $runState.LogFile = $latestLog.FullName }
            $meta = [ordered]@{ Started = $runState.Started; Finished = (Get-Date).ToString('yyyy-MM-dd HH:mm:ss'); Action = $runState.Action; ExitCode = $runState.Process.ExitCode; Success = $runState.Success; Warnings = $runState.Warning; Errors = $runState.Errors; Result = if ($runState.Errors -gt 0) { 'Потребує перевірки' } else { 'Завершено' }; LogFile = $runState.LogFile }
            $meta | ConvertTo-Json -Depth 5 | Set-Content -LiteralPath (Join-Path $historyDir ("ApexTune_run_{0}.json" -f (Get-Date -Format 'yyyyMMdd_HHmmss_fff'))) -Encoding UTF8
        } catch { & $appendConsole "Не вдалося зберегти метадані історії: $($_.Exception.Message)" 'warning' }
        $realErr = $runState.Errors
        $cancelled = Test-Path -LiteralPath "$($runState.File).cancel"
        if (@($runState.Summary | Where-Object { $_.State -eq 'cancel' }).Count) { $cancelled = $true }
        if ($realErr -gt 0) { $ui.RunStatus.Text = "Завершено з помилками: $realErr"; & $appendConsole "ПОМИЛКИ: $realErr" 'error' }
        elseif ($err) { $ui.RunStatus.Text = 'Завершено. За потреби перезавантажте Windows.'; & $appendConsole ("Примітка з фонового процесу: " + $err.Trim()) 'warning' }
        else { $ui.RunStatus.Text = 'Завершено. За потреби перезавантажте Windows.'; & $appendConsole '> Завершено.' 'success' }
        if ($null -ne $runState.Process.ExitCode -and $runState.Process.ExitCode -ne 0 -and $realErr -eq 0 -and -not $err) { $ui.RunStatus.Text = "Процес завершився з кодом $($runState.Process.ExitCode)" }
        $ui.RunBar.Value = 100; $ui.RunPercent.Text = '100%'
        $ui.RunStep.Text = if ($realErr -gt 0) { 'Операцію завершено з помилками' } else { 'Операцію завершено' }
        $ui.RunBarLabel.Text = if ($realErr -gt 0) { 'Завершено · потрібна перевірка' } else { 'Усі кроки завершено' }
        if ($cancelled) {
            $ui.RunStep.Text = 'Операцію скасовано'; $ui.RunBarLabel.Text = 'Виконано не всі кроки'
            $ui.RunStatus.Text = 'Скасовано. Виконані кроки збережено в журналі відкату.'
        }
        $ui.RunPause.IsEnabled = $false; $ui.RunCancel.IsEnabled = $true; $ui.RunCancel.Content = 'Приховати'
        if ($realErr -gt 0 -or $err) { $ui.RunConsole.Visibility = 'Visible' }
        foreach ($name in 'BtnAuto','BtnCat','BtnNone','BtnSaveProfile','BtnLoadProfile','BtnApply','BtnUndo','BtnHide','Search','BtnInstall','BtnAppsClear','BtnUpdateAll','AppsPanel') { $ui[$name].IsEnabled = $true }
        if ($runState.Action -eq 'apply') {
            foreach ($k in $boxes.Keys) {
                if ($boxes[$k].IsChecked -and -not $applied[$k] -and (Test-Applied $k)) { $applied[$k] = $true }
                if ($applied[$k]) { $pills[$k].Background = $brush.ConvertFromString('#171717'); $pills[$k].Child.Foreground = $brush.ConvertFromString('#8BE8BD'); $pills[$k].Child.Text = if ($k -in $script:Revertable) { '✓ Застосовано' } else { '✓ Застосовано · без окремого відкату' } }
            }
            $script:Revertable = @(Get-RevertableKeys)
            foreach ($k in $boxes.Keys) { if ($applied[$k]) { $pills[$k].Child.Text = if ($k -in $script:Revertable) { '✓ Застосовано' } else { '✓ Застосовано · без окремого відкату' } } }
            & $refresh
        } elseif ($runState.Action -in 'restore', 'revert') {
            $script:Revertable = @(Get-RevertableKeys)
            foreach ($k in $boxes.Keys) {
                $applied[$k] = if ($k -in 'RP','CLEAN') { $false } else { Test-Applied $k }
                $boxes[$k].IsChecked = [bool]$applied[$k]
                if ($applied[$k]) {
                    $pills[$k].Background = $brush.ConvertFromString('#171717')
                    $pills[$k].Child.Foreground = $brush.ConvertFromString('#8BE8BD')
                    $pills[$k].Child.Text = if ($k -in $script:Revertable) { '✓ Застосовано' } else { '✓ Застосовано · без окремого відкату' }
                } else {
                    $orig = $pills[$k].Tag
                    $pills[$k].Background = $brush.ConvertFromString($orig.Bg)
                    $pills[$k].Child.Foreground = $brush.ConvertFromString($orig.Fg)
                    $pills[$k].Child.Text = $orig.Text
                }
            }
            & $refresh
        }
        if ($runState.Action -in 'install', 'update', 'updateall') { Start-AppStatus }
        if ($runState.Summary) {
            $job = $runState.Job
            # твіки повторюємо і після зауважень, програми лише після помилок і скасування
            $states = if ($job.Action -eq 'apply') { 'fail', 'warn', 'cancel' } else { 'fail', 'cancel' }
            $again = @($runState.Summary | Where-Object { $_.State -in $states } | ForEach-Object { $_.Id })
            if (Show-Summary $runState.Summary $again.Count $cancelled) {
                if ($job.Action -eq 'apply') { & $startEmbedded @{ Action = 'apply'; Sel = $again; Revert = @(); Apps = $job.Apps; Retry = $true } }
                elseif ($job.Action -eq 'updateall') { & $startEmbedded @{ Action = 'updateall' } }
                else { & $startEmbedded @{ Action = $job.Action; Install = $again } }
            }
        }
        } catch { & $appendConsole "Внутрішня помилка вікна: $($_.Exception.Message)" 'error' }
    })
    $ui.RunLog.Add_Click({ $ui.RunConsole.Visibility = if ($ui.RunConsole.Visibility -eq 'Visible') { 'Collapsed' } else { 'Visible' } })
    $ui.RunPause.Add_Click({
        if ($runState.Done -or -not $runState.File) { return }
        if ($runState.Paused) { Remove-Item "$($runState.File).pause" -Force -ErrorAction SilentlyContinue; $runState.Paused = $false; $this.Content = 'Пауза'; $ui.RunStatus.Text = 'Виконання відновлено' }
        else { $null = New-Item "$($runState.File).pause" -ItemType File -Force; $runState.Paused = $true; $this.Content = 'Продовжити'; $ui.RunStatus.Text = 'Виконання призупинено' }
    })
    $ui.RunCancel.Add_Click({
        if ($runState.Done) { $ui.RunPanel.Visibility = 'Collapsed'; return }
        $null = New-Item "$($runState.File).cancel" -ItemType File -Force; $this.IsEnabled = $false; $this.Content = 'Зупиняю після поточного кроку...'
    })
    $ui.BtnUndo.Add_Click({
        $folders = @(Get-ChildItem -Path $SearchDirs -Directory -Filter 'Backup_*' -ErrorAction SilentlyContinue |
            Where-Object { Test-Path (Join-Path $_.FullName 'undo.csv') } | Sort-Object Name -Descending)
        if (-not $folders.Count) { (Show-Msg ('Резервних копій для відкату не знайдено.') ('ApexTune')) | Out-Null; return }
        $choice = Show-UndoDialog $win @(Get-RevertableKeys)
        if (-not $choice) { return }
        if ($choice.Mode -eq 'selected') { & $startEmbedded @{ Action = 'revert'; Revert = $choice.Keys }; return }
        $dlg = New-Object Windows.Window -Property @{ Title = 'ApexTune: відкат змін'; Width = 440; Height = 360; WindowStartupLocation = 'CenterOwner'; Owner = $win }
        $panel = New-Object Windows.Controls.DockPanel
        $panel.Margin = '12'
        $label = New-Object Windows.Controls.TextBlock
        $label.Text = 'Виберіть копію (новіші зверху):'; $label.Margin = '0,0,0,8'
        [Windows.Controls.DockPanel]::SetDock($label, 'Top')
        $ok = New-Object Windows.Controls.Button
        $ok.Content = 'Відкотити'; $ok.Padding = '18,8'; $ok.Margin = '0,10,0,0'; $ok.HorizontalAlignment = 'Right'; $ok.IsDefault = $true; $ok.Tag = $dlg
        $ok.Add_Click({ $this.Tag.DialogResult = $true })
        [Windows.Controls.DockPanel]::SetDock($ok, 'Bottom')
        $list = New-Object Windows.Controls.ListBox
        foreach ($f in $folders) {
            $text = $f.Name -replace '^Backup_(\d{4})(\d\d)(\d\d)_(\d\d)(\d\d)(\d\d).*$', '$3.$2.$1  $4:$5:$6'
            [void]$list.Items.Add($text)
        }
        $list.SelectedIndex = 0
        foreach ($el in $label, $ok, $list) { [void]$panel.Children.Add($el) }
        $dlg.Content = $panel
        if ($dlg.ShowDialog()) { & $startEmbedded @{ Action = 'restore'; Backup = $folders[$list.SelectedIndex].FullName } }
    })
    $ui.BtnApply.Add_Click({
        $sel = @($boxes.Keys | Where-Object { $boxes[$_].IsChecked -and -not $applied[$_] }); $back = @($applied.Keys | Where-Object { -not $boxes[$_].IsChecked })
        if (-not $sel.Count -and -not $back.Count) { (Show-Msg ('Нічого не вибрано для застосування або відкату.') ('ApexTune') ('OK') ('Information')) | Out-Null; return }
        $apps = @()
        if ('APPS' -in $sel) {
            $apps = Show-AppPicker @(Get-BundledApps)
            if ($null -eq $apps) { return }
            if (-not $apps.Count) {
                $boxes['APPS'].IsChecked = $false
                $sel = @($sel | Where-Object { $_ -ne 'APPS' })
                if (-not $sel.Count -and -not $back.Count) { return }
            }
        }
        $msg = "Застосувати вибрані пункти: $($sel.Count). Відкотити: $($back.Count). Нижче старі та нові значення."
        if ($ui.Warn.Text) { $msg += "`n`n$($ui.Warn.Text) (видалення програм/OneDrive або очищення файлів і кешу)." }
        $risky = @($sel | Where-Object { $script:IsLaptop -and $laptopNotes.ContainsKey($_) })
        if ($risky.Count) { $msg += "`n`n⚠ Це ноутбук. Серед вибраного є пункти, не бажані для нього:`n" + (@($risky | ForEach-Object { $k = $_; "• " + ($Items | Where-Object { $_.K -eq $k }).Q }) -join "`n") }
        $win.Cursor = 'Wait'
        try { $plan = @(Get-ChangePlan $sel $apps) + @(Get-RevertPlan $back) } finally { $win.Cursor = $null }
        if (Show-ChangePlan $msg $plan) { $script:GuiSel = $sel; $script:GuiRevert = $back; & $startEmbedded @{ Action = 'apply'; Sel = $sel; Revert = $back; Apps = $apps } }
    })
    if (-not $script:LastCat) { $script:LastCat = 'Ігри' }
    $startPage = [Math]::Max(0, [array]::IndexOf(@($categories | ForEach-Object { $_.T }), $script:LastCat))
    $navs[$startPage].Button.IsChecked = $true
    & $filter
    & $refresh

    # Вікно показується одразу, а стан пунктів перевіряється по одному вже після цього
    $lockNames = 'BtnAuto', 'BtnCat', 'BtnNone', 'BtnHide', 'BtnMore', 'BtnApply', 'BtnUndo', 'Hub', 'BtnInstall', 'BtnUpdateAll', 'AppsPanel', 'SetupPanel'
    foreach ($name in $lockNames) { $ui[$name].IsEnabled = $false }
    foreach ($c in $boxes.Values) { $c.IsEnabled = $false }
    $ui.WinInfo.Text = 'Перевіряю стан системи…'
    $load = @{ Index = -1 }
    $loadTimer = New-Object Windows.Threading.DispatcherTimer([Windows.Threading.DispatcherPriority]::Background)
    $loadTimer.Interval = [TimeSpan]::FromMilliseconds(1)
    $loadTimer.Add_Tick({
        if ($load.Index -lt 0) {
            try {
                Preload-FeatureStates @('Recall', 'SMB1Protocol')
                $script:RecallOn = ((Get-RecallState) -in 'Enabled', 'EnablePending')
                $script:IsLaptop = Test-Laptop
                if ($script:IsLaptop) { foreach ($n in $noteBlocks.Values) { $n.Visibility = 'Visible' } }
            } catch { }
            $load.Index = 0
            return
        }
        if ($load.Index -lt $allKeys.Count) {
            $key = $allKeys[$load.Index]
            $load.Index++
            try {
                if ($key -notin 'RP', 'CLEAN' -and (Test-Applied $key)) {
                    $applied[$key] = $true
                    $pills[$key].Background = $brush.ConvertFromString('#171717')
                    $pills[$key].Child.Foreground = $brush.ConvertFromString('#8BE8BD')
                    $pills[$key].Child.Text = if ($key -in $script:Revertable) { '✓ Застосовано' } else { '✓ Застосовано · без окремого відкату' }
                    $boxes[$key].IsChecked = $true
                }
            } catch { }
            $boxes[$key].IsEnabled = $true
            $ui.WinInfo.Text = "Перевіряю стан системи: $($load.Index) з $($allKeys.Count)"
            return
        }
        $loadTimer.Stop()
        foreach ($name in $lockNames) { $ui[$name].IsEnabled = $true }
        try { $ui.WinInfo.Text = Get-HeaderInfo } catch { $ui.WinInfo.Text = '' }
        & $refresh
        & $filter
        Add-Content -LiteralPath (Join-Path $LogDir 'startup.txt') -Value ('{0:yyyy-MM-dd HH:mm:ss}  стан системи перевірено за {1:N1} с' -f (Get-Date), $timer.Elapsed.TotalSeconds) -Encoding UTF8 -ErrorAction SilentlyContinue
        if ($script:AutoResumeSetup) {
            $pending = @(Get-SetupResume)
            if ($pending.Count -gt 0 -and $script:StartGuiJob) {
                & $script:StartGuiJob @{ Action = 'setup'; Setup = $pending }
            } else {
                [void](Show-Msg 'Не знайдено збережених кроків для автоматичного продовження. Можна продовжити встановлення вручну з меню.' 'ApexTune' 'OK' 'Information')
            }
        }
    })
    & $refresh
    $win.Add_Closing({ if (-not $runState.Done) { $_.Cancel = $true; (Show-Msg ('Дочекайтеся завершення поточної операції або скасуйте її кнопкою внизу.') ('ApexTune') ('OK') ('Information')) | Out-Null } })
    $win.Add_Closed({ $loadTimer.Stop(); $searchTimer.Stop(); $runTimer.Stop(); $script:LastCat = $script:GuiCat.T })

    # keep the window inside smaller screens
    $area = [Windows.SystemParameters]::WorkArea
    $win.MinWidth = [Math]::Min($win.MinWidth, $area.Width); $win.MinHeight = [Math]::Min($win.MinHeight, $area.Height)
    $win.Width = [Math]::Min($win.Width, $area.Width); $win.Height = [Math]::Min($win.Height, $area.Height)

    # dark title bar (cosmetic, ignored if unsupported)
    $win.Add_SourceInitialized({
        try {
            $on = 1
            $h = (New-Object Windows.Interop.WindowInteropHelper($win)).Handle
            [void][ApexTune.Shell]::DwmSetWindowAttribute($h, 20, [ref]$on, 4)
        } catch { }
    })
    # власний значок замість значка PowerShell: вікно, панель завдань і консоль
    try {
        $iconFile = Join-Path $Root 'App\Assets\ApexTune.ico'
        if (-not ('ApexTune.Shell' -as [type])) {
            $shellMethods = @(
                '[System.Runtime.InteropServices.DllImport("shell32.dll")]'
                'public static extern int SetCurrentProcessExplicitAppUserModelID([System.Runtime.InteropServices.MarshalAs(System.Runtime.InteropServices.UnmanagedType.LPWStr)] string id);'
                '[System.Runtime.InteropServices.DllImport("kernel32.dll")]'
                'public static extern System.IntPtr GetConsoleWindow();'
                '[System.Runtime.InteropServices.DllImport("user32.dll")]'
                'public static extern System.IntPtr SendMessage(System.IntPtr h, int m, System.IntPtr w, System.IntPtr l);'
                '[System.Runtime.InteropServices.DllImport("dwmapi.dll")]'
                'public static extern int DwmSetWindowAttribute(System.IntPtr h, int a, ref int v, int s);'
            ) -join [Environment]::NewLine
            Add-Type -Namespace ApexTune -Name Shell -MemberDefinition $shellMethods
        }
        [void][ApexTune.Shell]::SetCurrentProcessExplicitAppUserModelID('GeHixgod.ApexTune')
        $win.Icon = [Windows.Media.Imaging.BitmapFrame]::Create([uri]$iconFile)
        Add-Type -AssemblyName System.Drawing
        if (-not $script:ConsoleIcons) { $script:ConsoleIcons = @((New-Object Drawing.Icon($iconFile, 16, 16)), (New-Object Drawing.Icon($iconFile, 32, 32))) }
        foreach ($n in 0, 1) { [void][ApexTune.Shell]::SendMessage([ApexTune.Shell]::GetConsoleWindow(), 0x80, [IntPtr]$n, $script:ConsoleIcons[$n].Handle) }
    } catch { }
    Write-Host ('Вікно готове за {0:N1} с' -f $timer.Elapsed.TotalSeconds) -ForegroundColor DarkGray
    Add-Content -LiteralPath (Join-Path $LogDir 'startup.txt') -Value ('{0:yyyy-MM-dd HH:mm:ss}  вікно готове за {1:N1} с' -f (Get-Date), $timer.Elapsed.TotalSeconds) -Encoding UTF8 -ErrorAction SilentlyContinue
    $win.Add_ContentRendered({ $loadTimer.Start() })
    [void]$win.ShowDialog()
    if ($runState.File) {
        $runFilePattern = '{0}*' -f [string]$runState.File
        Remove-Item -Path $runFilePattern -Force -ErrorAction SilentlyContinue
    }
    return $script:GuiAction
}


