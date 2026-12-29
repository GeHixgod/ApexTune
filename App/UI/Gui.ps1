# ---------------------------------------------------------------------
#  Графічне вікно (WPF). Повертає 'apply', 'restore' або 'exit'
# ---------------------------------------------------------------------
function Show-Gui {
    $timer = [Diagnostics.Stopwatch]::StartNew()
    Add-Type -AssemblyName PresentationFramework
    Write-Host (Tr 'scanning') -ForegroundColor DarkGray
    
    $xaml = @'
<Window xmlns="http://schemas.microsoft.com/winfx/2006/xaml/presentation"
        xmlns:x="http://schemas.microsoft.com/winfx/2006/xaml"
        Title="ApexTune" Width="1180" Height="800" MinWidth="940" MinHeight="620"
        WindowStartupLocation="CenterScreen" Background="#0E0F11" Foreground="#ECEEF1"
        FontFamily="Segoe UI" FontSize="15" UseLayoutRounding="True" TextOptions.TextFormattingMode="Display">
  <Window.Resources>
<!--THEME-->
    <Style x:Key="Nav" TargetType="RadioButton">
      <Setter Property="Cursor" Value="Hand"/><Setter Property="Margin" Value="0,0,0,2"/>
      <Setter Property="Template"><Setter.Value>
        <ControlTemplate TargetType="RadioButton">
          <Border x:Name="b" Background="Transparent" CornerRadius="6" Padding="0,7,10,7">
            <Grid>
              <Grid.ColumnDefinitions><ColumnDefinition Width="12"/><ColumnDefinition Width="*"/></Grid.ColumnDefinitions>
              <Border x:Name="mark" Width="3" Height="18" CornerRadius="2" Background="#4CC28A" HorizontalAlignment="Left" Visibility="Hidden"/>
              <ContentPresenter Grid.Column="1"/>
            </Grid>
          </Border>
          <ControlTemplate.Triggers>
            <Trigger Property="IsMouseOver" Value="True"><Setter TargetName="b" Property="Background" Value="#17191C"/></Trigger>
            <Trigger Property="IsKeyboardFocused" Value="True"><Setter TargetName="b" Property="Background" Value="#222529"/></Trigger>
            <Trigger Property="IsChecked" Value="True">
              <Setter TargetName="b" Property="Background" Value="#222529"/>
              <Setter TargetName="mark" Property="Visibility" Value="Visible"/>
            </Trigger>
          </ControlTemplate.Triggers>
        </ControlTemplate>
      </Setter.Value></Setter>
    </Style>
    <Style x:Key="Tile" TargetType="Button">
      <Setter Property="Cursor" Value="Hand"/><Setter Property="Foreground" Value="#ECEEF1"/><Setter Property="Margin" Value="0,0,8,8"/><Setter Property="Padding" Value="16,13"/>
      <Setter Property="Template"><Setter.Value>
        <ControlTemplate TargetType="Button">
          <Border x:Name="b" Background="#17191C" BorderBrush="#24272C" BorderThickness="1" CornerRadius="10" Padding="{TemplateBinding Padding}"><ContentPresenter/></Border>
          <ControlTemplate.Triggers>
            <Trigger Property="IsMouseOver" Value="True"><Setter TargetName="b" Property="Background" Value="#1F2226"/><Setter TargetName="b" Property="BorderBrush" Value="#357A5B"/></Trigger>
            <Trigger Property="IsKeyboardFocused" Value="True"><Setter TargetName="b" Property="BorderBrush" Value="#8BE8BD"/></Trigger>
            <Trigger Property="IsEnabled" Value="False"><Setter TargetName="b" Property="Opacity" Value="0.5"/></Trigger>
          </ControlTemplate.Triggers>
        </ControlTemplate>
      </Setter.Value></Setter>
    </Style>
    <Style TargetType="CheckBox">
      <Setter Property="VerticalContentAlignment" Value="Center"/>
      <Setter Property="Cursor" Value="Hand"/><Setter Property="Margin" Value="0,0,0,4"/>
      <Setter Property="Template"><Setter.Value>
        <ControlTemplate TargetType="CheckBox">
          <Border x:Name="card" Background="#17191C" BorderBrush="#24272C" BorderThickness="1" CornerRadius="10" Padding="14,10">
            <Grid>
              <Grid.ColumnDefinitions><ColumnDefinition Width="Auto"/><ColumnDefinition Width="*"/></Grid.ColumnDefinitions>
              <Border x:Name="box" Width="20" Height="20" CornerRadius="5" BorderBrush="#59626F" BorderThickness="2" Margin="0,1,14,0" VerticalAlignment="Top" Background="Transparent">
                <Path x:Name="tick" Data="M 3,8 L 6.5,11.5 L 13,4.5" Stroke="#06251A" StrokeThickness="2.2" Visibility="Hidden"/>
              </Border>
              <ContentPresenter Grid.Column="1" VerticalAlignment="{TemplateBinding VerticalContentAlignment}"/>
            </Grid>
          </Border>
          <ControlTemplate.Triggers>
            <Trigger Property="IsMouseOver" Value="True"><Setter TargetName="card" Property="Background" Value="#1D2024"/><Setter TargetName="box" Property="BorderBrush" Value="#8BE8BD"/></Trigger>
            <Trigger Property="IsChecked" Value="True">
              <Setter TargetName="box" Property="Background" Value="#4CC28A"/>
              <Setter TargetName="box" Property="BorderBrush" Value="#4CC28A"/>
              <Setter TargetName="tick" Property="Visibility" Value="Visible"/>
              <Setter TargetName="card" Property="BorderBrush" Value="#357A5B"/>
              <Setter TargetName="card" Property="Background" Value="#14221C"/>
            </Trigger>
            <Trigger Property="AutomationProperties.ItemStatus" Value="Застосовано">
              <Setter TargetName="box" Property="Background" Value="Transparent"/>
              <Setter TargetName="box" Property="BorderBrush" Value="#357A5B"/>
              <Setter TargetName="tick" Property="Stroke" Value="#6FD6A5"/>
              <Setter TargetName="card" Property="BorderBrush" Value="#24272C"/>
              <Setter TargetName="card" Property="Background" Value="#17191C"/>
            </Trigger>
            <Trigger Property="AutomationProperties.ItemStatus" Value="Буде відкочено"><Setter TargetName="card" Property="BorderBrush" Value="#8A6A2C"/></Trigger>
            <Trigger Property="IsKeyboardFocused" Value="True"><Setter TargetName="card" Property="BorderBrush" Value="#8BE8BD"/></Trigger>
            <Trigger Property="IsEnabled" Value="False"><Setter TargetName="card" Property="Opacity" Value="0.55"/></Trigger>
          </ControlTemplate.Triggers>
        </ControlTemplate>
      </Setter.Value></Setter>
    </Style>
    <Style TargetType="Expander">
      <Setter Property="Foreground" Value="#ECEEF1"/><Setter Property="Margin" Value="0,0,0,6"/>
      <Setter Property="Template"><Setter.Value>
        <ControlTemplate TargetType="Expander">
          <Border Background="#17191C" BorderBrush="#2A2D32" BorderThickness="1" CornerRadius="10">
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
                      <Trigger Property="IsMouseOver" Value="True"><Setter TargetName="bar" Property="Background" Value="#222529"/></Trigger>
                      <Trigger Property="IsKeyboardFocused" Value="True"><Setter TargetName="bar" Property="Background" Value="#222529"/></Trigger>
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

    <Border x:Name="Side" Grid.RowSpan="3" Background="#121315" BorderBrush="#2A2D32" BorderThickness="0,0,1,0" Padding="10,14,10,10">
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
        <Border x:Name="SearchFrame" Grid.Column="1" VerticalAlignment="Top" Background="#17191C" BorderBrush="#2A2D32" BorderThickness="1" CornerRadius="8">
          <Grid>
            <TextBlock x:Name="Hint" Text="Пошук (Ctrl+F)" Foreground="#9BA3AE" FontSize="13.5" Margin="14,0" VerticalAlignment="Center" IsHitTestVisible="False"/>
            <TextBox x:Name="Search" Background="Transparent" BorderThickness="0" Foreground="#ECEEF1" CaretBrush="#ECEEF1" Padding="11,8" FontSize="13.5"/>
          </Grid>
        </Border>
      </Grid>
      <WrapPanel x:Name="Toolbar" DockPanel.Dock="Top" Margin="0,0,0,6">
        <Button x:Name="BtnAuto" Content="Вибрати радимі" Padding="13,7" ToolTip="Позначити в цьому розділі всі пункти з міткою «Радимо»"/>
        <Button x:Name="BtnCat" Content="Вибрати все" Padding="13,7" ToolTip="Позначити всі пункти цього розділу"/>
        <Button x:Name="BtnNone" Content="Зняти вибір" Padding="13,7" ToolTip="Зняти позначки з усіх незастосованих пунктів"/>
        <Button x:Name="BtnHide" Padding="13,7" Background="Transparent"/>
        <Button x:Name="BtnMore" Content="Профіль ▾" Padding="13,7" Background="Transparent" ToolTip="Зберегти або завантажити набір позначених пунктів"/>
        <Popup x:Name="MorePopup" PlacementTarget="{Binding ElementName=BtnMore}" Placement="Bottom" StaysOpen="False" AllowsTransparency="True">
          <Border Background="#222529" BorderBrush="#2A2D32" BorderThickness="1" CornerRadius="8" Padding="6,6,6,2">
            <StackPanel>
              <Button x:Name="BtnSaveProfile" Content="Зберегти профіль" Margin="0,0,0,4"/>
              <Button x:Name="BtnLoadProfile" Content="Завантажити профіль" Margin="0,0,0,4"/>
            </StackPanel>
          </Border>
        </Popup>
      </WrapPanel>
      <WrapPanel x:Name="AppTabs" DockPanel.Dock="Top" Margin="0,0,0,4" Visibility="Collapsed">
        <Button x:Name="BtnCatalog" Content="Каталог" Padding="13,7"/>
        <Button x:Name="BtnInstalled" Content="Встановлені" Padding="13,7" ToolTip="Усі програми на ПК та їх видалення"/>
      </WrapPanel>
      <ScrollViewer x:Name="Scroll" VerticalScrollBarVisibility="Auto">
        <StackPanel Margin="0,0,10,12">
          <StackPanel x:Name="OverviewPanel" Visibility="Collapsed">
            <Border Background="#17191C" BorderBrush="#24272C" BorderThickness="1" CornerRadius="12" Padding="20,16,20,18" Margin="0,0,0,8">
              <DockPanel>
                <Button x:Name="BtnBase" DockPanel.Dock="Right" Background="#4CC28A" Foreground="#06251A" FontWeight="SemiBold" Padding="20,10" Margin="20,0,0,0" VerticalAlignment="Center"/>
                <StackPanel>
                  <TextBlock x:Name="BaseTitle" FontSize="16.5" FontWeight="SemiBold" TextWrapping="Wrap"/>
                  <TextBlock x:Name="BaseText" FontSize="13" Foreground="#9BA3AE" TextWrapping="Wrap" Margin="0,3,0,10"/>
                  <ProgressBar x:Name="BaseBar" Height="6" Minimum="0"/>
                </StackPanel>
              </DockPanel>
            </Border>
          <Border x:Name="LostBox" Visibility="Collapsed" Background="#17191C" BorderBrush="#8A6A2C" BorderThickness="1" CornerRadius="10" Padding="14,12,14,6" Margin="0,0,0,6">
            <StackPanel>
              <TextBlock x:Name="LostTitle" FontSize="14.5" FontWeight="SemiBold" TextWrapping="Wrap"/>
              <TextBlock x:Name="LostList" FontSize="12.5" Foreground="#B9C0CA" TextWrapping="Wrap" LineHeight="19" Margin="0,5,0,10"/>
              <WrapPanel>
                <Button x:Name="BtnLost" Content="Повернути" Background="#4CC28A" Foreground="#06251A"/>
                <Button x:Name="BtnLostKeep" Content="Залишити як є" ToolTip="Більше не нагадувати про ці пункти"/>
              </WrapPanel>
            </StackPanel>
          </Border>
            <StackPanel x:Name="Notices"/>
            <TextBlock Text="Що зробити" FontSize="14" FontWeight="SemiBold" Foreground="#C9CED6" Margin="4,16,0,8"/>
            <UniformGrid x:Name="Tiles" Columns="3" Margin="0,0,-8,0"/>
          </StackPanel>
          <StackPanel x:Name="SetupPanel" Visibility="Collapsed"/>
          <StackPanel x:Name="AppsPanel" Visibility="Collapsed"/>
          <StackPanel x:Name="InstalledPanel" Visibility="Collapsed"/>
          <StackPanel x:Name="StartupPanel" Visibility="Collapsed"/>
          <StackPanel x:Name="DiskPage" Visibility="Collapsed">
            <Border Background="#17191C" BorderBrush="#24272C" BorderThickness="1" CornerRadius="10" Padding="16,10,16,14" Margin="0,0,0,18"><StackPanel x:Name="DiskPanel"/></Border>
            <StackPanel x:Name="SpacePanel"/>
          </StackPanel>
          <StackPanel x:Name="Hub" Visibility="Collapsed">
            <Expander Header="Відкат змін" IsExpanded="True">
              <StackPanel>
                <TextBlock Text="Поверніть окремі параметри до попереднього стану або відкотіть цілу резервну копію." Foreground="#9BA3AE" FontSize="13" TextWrapping="Wrap" Margin="0,0,0,12"/>
                <Button x:Name="BtnUndo" Content="Вибрати, що відкотити" HorizontalAlignment="Left" Margin="0"/>
              </StackPanel>
            </Expander>
            <Expander x:Name="BackupBox" Header="Резервні копії"><StackPanel x:Name="BackupPanel"/></Expander>
            <Expander x:Name="HistoryBox" Header="Історія">
              <Grid Height="420">
                <Grid.ColumnDefinitions><ColumnDefinition Width="280"/><ColumnDefinition Width="*"/></Grid.ColumnDefinitions>
                <DockPanel Margin="0,0,12,0">
                  <Button x:Name="BtnLogs" DockPanel.Dock="Bottom" Content="Відкрити папку журналів" Margin="0,8,0,0"/>
                  <ListBox x:Name="HistoryList"/>
                </DockPanel>
                <Border Grid.Column="1" Background="#0B0C0E" CornerRadius="8" Padding="10">
                  <TextBox x:Name="HistoryText" IsReadOnly="True" TextWrapping="Wrap" AcceptsReturn="True" VerticalScrollBarVisibility="Auto" Background="Transparent" BorderThickness="0" Foreground="#C9CED6" FontFamily="Consolas" FontSize="12"/>
                </Border>
              </Grid>
            </Expander>
            <Expander x:Name="SystemBox" Header="Про компʼютер"><TextBlock x:Name="SystemText" Text="Збираю відомості…" TextWrapping="Wrap" LineHeight="22" FontSize="13.5" Foreground="#C9CED6"/></Expander>
            <Button x:Name="BtnReport" Content="Повідомити про помилку…" HorizontalAlignment="Left" Margin="0,8,0,0" ToolTip="Зібрати журнали й версії в один файл без особистих даних"/>
            <TextBlock x:Name="AboutText" Foreground="#9BA3AE" FontSize="12.5" Margin="4,8,0,0"/>
          </StackPanel>
          <StackPanel x:Name="Sections"/>
          <StackPanel x:Name="UacPanel" Visibility="Collapsed" Margin="0,18,0,0"/>
          <TextBlock x:Name="Empty" Text="Нічого не знайдено" Foreground="#9BA3AE" Visibility="Collapsed"/>
        </StackPanel>
      </ScrollViewer>
    </DockPanel>

    <Border x:Name="RunPanel" Grid.Row="1" Grid.Column="1" Margin="24,4,18,8" Padding="16,12" Background="#17191C" BorderBrush="#2A2D32" BorderThickness="1" CornerRadius="12" Visibility="Collapsed">
      <StackPanel>
        <DockPanel>
          <TextBlock x:Name="RunPercent" DockPanel.Dock="Right" Text="0%" Foreground="#8BE8BD" FontSize="16" FontWeight="SemiBold" Margin="12,0,0,0"/>
          <TextBlock x:Name="RunStep" FontSize="14" FontWeight="SemiBold" TextTrimming="CharacterEllipsis" VerticalAlignment="Center"/>
        </DockPanel>
        <ProgressBar x:Name="RunBar" Height="6" Margin="0,8,0,10" Minimum="0" Maximum="100" Value="0"/>
        <DockPanel>
          <Button x:Name="RunCancel" DockPanel.Dock="Right" Content="Скасувати" Padding="12,5" Margin="8,0,0,0" Background="#7A3338"/>
          <Button x:Name="RunPause" DockPanel.Dock="Right" Content="Пауза" Padding="12,5" Margin="8,0,0,0"/>
          <Button x:Name="RunReport" DockPanel.Dock="Right" Content="Повідомити про помилку" Padding="12,5" Margin="8,0,0,0" Background="Transparent" Visibility="Collapsed"/>
          <Button x:Name="RunLog" DockPanel.Dock="Right" Content="Журнал" Padding="12,5" Margin="8,0,0,0" Background="Transparent"/>
          <TextBlock x:Name="RunBarLabel" FontSize="12.5" Foreground="#C9CED6" VerticalAlignment="Center" Margin="0,0,12,0"/>
          <TextBlock x:Name="RunStats" FontSize="12.5" Foreground="#E5B567" VerticalAlignment="Center" Margin="0,0,12,0"/>
          <TextBlock x:Name="RunStatus" FontSize="12.5" Foreground="#9BA3AE" TextTrimming="CharacterEllipsis" VerticalAlignment="Center"/>
        </DockPanel>
        <RichTextBox x:Name="RunConsole" Margin="0,10,0,0" Height="150" Visibility="Collapsed" IsReadOnly="True" Background="#0B0C0E" BorderThickness="0" Foreground="#9BA3AE" FontFamily="Consolas" FontSize="12" Padding="8" VerticalScrollBarVisibility="Auto" HorizontalScrollBarVisibility="Disabled">
          <FlowDocument PagePadding="0"/>
        </RichTextBox>
      </StackPanel>
    </Border>

    <Border x:Name="ActionBar" Grid.Row="2" Grid.Column="1" BorderBrush="#2A2D32" BorderThickness="0,1,0,0" Padding="24,10,18,10">
      <DockPanel MinHeight="38">
        <Button x:Name="BtnApply" DockPanel.Dock="Right" Background="#4CC28A" Foreground="#06251A" FontWeight="SemiBold" FontSize="15" Padding="30,10" Margin="0"/>
        <Button x:Name="BtnInstall" DockPanel.Dock="Right" Visibility="Collapsed" Background="#4CC28A" Foreground="#06251A" FontWeight="SemiBold" Padding="30,10" Margin="0"/>
        <Button x:Name="BtnAppsClear" DockPanel.Dock="Right" Visibility="Collapsed" Content="Зняти вибір" Margin="0,0,10,0"/>
        <Button x:Name="BtnUninstall" DockPanel.Dock="Right" Visibility="Collapsed" Background="#7A3338" FontWeight="SemiBold" Padding="30,10" Margin="0"/>
        <Button x:Name="BtnUninstallNone" DockPanel.Dock="Right" Visibility="Collapsed" Content="Зняти вибір" Margin="0,0,10,0"/>
        <Button x:Name="BtnUpdateAll" DockPanel.Dock="Left" Visibility="Collapsed" Content="Оновити всі програми" Margin="0,0,10,0"/>
        <Button x:Name="BtnPicked" DockPanel.Dock="Left" Margin="0,0,14,0" ToolTip="Показати в одному списку все, що ви позначили в різних розділах"/>
        <TextBlock x:Name="Warn" Foreground="#E5B567" FontSize="13" VerticalAlignment="Center" TextWrapping="Wrap" Margin="0,0,14,0"/>
      </DockPanel>
    </Border>

  </Grid>
</Window>
'@
    $win = New-ThemedWindow $xaml
    $win.Title = "ApexTune $AppVersion"
    $global:ApexTuneMainWindow = $win
    $brush = New-Object Windows.Media.BrushConverter
    $ui = @{}
    foreach ($n in 'OverviewPanel', 'BtnBase', 'BaseTitle', 'BaseText', 'BaseBar', 'Tiles', 'BtnPicked', 'BtnUninstall', 'BtnUninstallNone', 'Notices', 'AppTabs', 'BtnCatalog', 'BtnInstalled', 'InstalledPanel', 'LostBox', 'LostTitle', 'LostList', 'BtnLost', 'BtnLostKeep', 'DiskPage', 'DiskPanel', 'SpacePanel', 'BtnReport', 'RunReport', 'BtnInstall', 'BtnAppsClear', 'BtnUpdateAll', 'ActionBar', 'PageHint', 'Side', 'BtnMore', 'MorePopup', 'WinInfo', 'Nav', 'Hint', 'Search', 'BtnAuto', 'BtnHide', 'BtnCat', 'Toolbar', 'Hub', 'UacPanel', 'SetupPanel', 'AppsPanel', 'StartupPanel', 'BackupBox', 'HistoryBox', 'SystemBox', 'SystemText', 'AboutText', 'BtnLogs', 'BackupPanel', 'BtnSaveProfile', 'BtnLoadProfile', 'BtnNone', 'PageTitle', 'Scroll', 'Sections', 'Empty', 'BtnUndo', 'BtnApply', 'Warn', 'RunPanel', 'RunPercent', 'RunStep', 'RunBar', 'RunBarLabel', 'RunStatus', 'RunConsole', 'RunPause', 'RunCancel', 'RunStats', 'RunLog', 'HistoryList', 'HistoryText') {
        $ui[$n] = $win.FindName($n)
    }
    
    $categories = @(
        @{ T = 'Після інсталяції'; H = 'Драйвери та компоненти для щойно встановленої Windows';          I = 0xE7C1; K = @(); Setup = $true },
        @{ T = 'Ігри'; H = 'Ігровий режим, графіка та миша'; I = 0xE7FC; K = 'GM_MODE', 'GM_HAGS', 'GM_WINDOW', 'GAMEDVR', 'GAMEBAR', 'MOUSEACCEL', 'ES_RESP', 'ES_MEMCOMP' },
        @{ T = 'Швидкодія'; H = 'Живлення, запуск і фонові процеси'; I = 0xEC4A; K = 'FASTBOOT', 'HIBER', 'POWERPLAN', 'BG', 'EDGE', 'SERV', 'SERV_GEO', 'INDEX', 'FAST' },
        @{ T = 'Система'; H = 'Вигляд, Провідник, оновлення та захист'; I = 0xE771; K = 'VISUAL', 'STARTCLEAN', 'UI_ADS', 'UI_WIDGETS', 'UI_COPILOT', 'CTX', 'QL_ENDTASK', 'QL_NUMLOCK', 'XT_DELAY', 'XT_STICKY', 'XT_DRAG', 'XT_HOVER', 'EX_HIDDEN', 'EX_EXT', 'EX_THISPC', 'FOLDERS', 'RECENT', 'NOUPDATE', 'DRV', 'MAINT', 'DV_BITLOCKER', 'DV_WPBT', 'DV_META', 'DV_LONGPATH', 'COREISO', 'APPS', 'ONEDRIVE' },
        @{ T = 'Приватність'; H = 'Телеметрія, реклама, ШІ та мережа'; I = 0xE72E; K = 'PR_ADID', 'PR_HISTORY', 'PR_TELEMETRY', 'PR_RECALL', 'AI_CLICK', 'AI_NOTEPAD', 'AI_PAINT', 'AI_EDGE', 'BINGSEARCH', 'PHONE', 'HD_RDP', 'HD_ASSIST', 'HD_SMB1', 'HD_FIREWALL', 'DELIVERY', 'DNSFLUSH', 'NETTEST' },
        @{ T = 'Обслуговування'; H = 'Очищення, диски, відновлення та звіти'; I = 0xE90F; K = 'CLEAN', 'CLEANPLUS', 'TRIM', 'RSTORAGE', 'FS', 'ES_MPO', 'SYSREPAIR', 'PCREPORT', 'RP' },
        @{ T = 'Автозавантаження'; H = 'Що запускається разом із Windows'; I = 0xE7E8; K = @(); Page = 'startup' },
        @{ T = 'Програми'; H = 'Встановлення, оновлення та видалення програм'; I = 0xE896; K = @(); Page = 'apps' },
        @{ T = 'Диски'; H = 'Стан дисків і що займає на них місце'; I = 0xEDA2; K = @(); Page = 'disks' },
        @{ T = 'Налаштування'; H = 'Відкат змін, резервні копії, історія та відомості про ПК'; I = 0xE713; K = @(); Page = 'settings' }
    )
    # порядок у бічній панелі та заголовки груп
    $groups = [ordered]@{ '' = @('Огляд'); 'Налаштування Windows' = 'Ігри', 'Швидкодія', 'Система', 'Приватність'; 'Інструменти' = 'Після інсталяції', 'Обслуговування', 'Програми', 'Автозавантаження', 'Диски'; ' ' = @('Налаштування') }
    $categories += @{ T = 'Огляд'; H = 'Стан ПК і найпотрібніші дії'; I = 0xE80F; K = @(); Page = 'overview' }
    $categories = @(foreach ($g in $groups.Keys) { $first = $true; foreach ($t in $groups[$g]) { foreach ($c in $categories) { if ($c.T -eq $t) { if ($first) { $c.Group = $g; $first = $false }; $c } } } })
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
        @{ T = 'Живлення та запуск'; K = 'FASTBOOT', 'HIBER', 'POWERPLAN' },
        @{ T = 'Фонові процеси та служби'; K = 'BG', 'EDGE', 'SERV', 'SERV_GEO', 'INDEX' },
        @{ T = 'Відгук системи'; K = 'FAST' },
        @{ T = 'Зовнішній вигляд і Пуск'; K = 'VISUAL', 'STARTCLEAN', 'UI_ADS', 'UI_WIDGETS', 'UI_COPILOT', 'CTX' },
        @{ T = 'Провідник'; K = 'EX_HIDDEN', 'EX_EXT', 'EX_THISPC', 'FOLDERS', 'RECENT' },
        @{ T = 'Щоденні зручності'; K = 'QL_ENDTASK', 'QL_NUMLOCK', 'XT_DELAY', 'XT_STICKY', 'XT_DRAG', 'XT_HOVER' },
        @{ T = 'Оновлення та драйвери'; K = 'NOUPDATE', 'DRV', 'MAINT' },
        @{ T = 'Пристрій і захист ядра'; K = 'DV_BITLOCKER', 'DV_WPBT', 'DV_META', 'DV_LONGPATH', 'COREISO' },
        @{ T = 'Телеметрія та реклама'; K = 'PR_ADID', 'PR_HISTORY', 'PR_TELEMETRY', 'PR_RECALL', 'BINGSEARCH', 'PHONE' },
        @{ T = 'Функції ШІ'; K = 'AI_CLICK', 'AI_NOTEPAD', 'AI_PAINT', 'AI_EDGE' },
        @{ T = 'Захист підключень'; K = 'HD_RDP', 'HD_ASSIST', 'HD_SMB1', 'HD_FIREWALL' },
        @{ T = 'Мережа'; K = 'DELIVERY', 'DNSFLUSH', 'NETTEST' },
        @{ T = 'Очищення'; K = 'CLEAN', 'CLEANPLUS' },
        @{ T = 'Диски та сховище'; K = 'TRIM', 'RSTORAGE', 'FS' },
        @{ T = 'Виправлення проблем'; K = 'ES_MPO' },
        @{ T = 'Відновлення та звіти'; K = 'RP', 'SYSREPAIR', 'PCREPORT' },
        @{ T = 'Вбудовані програми та OneDrive'; K = 'APPS', 'ONEDRIVE' }
    )
    if (-not $script:Folded) { $script:Folded = @{} }
    $grids = @{}
    foreach ($sec in $sections) {
        $sec.Head = New-Object Windows.Controls.Button
        $sec.Head.HorizontalAlignment = 'Left'; $sec.Head.Margin = '0,14,0,6'; $sec.Head.Padding = '4,2'; $sec.Head.Foreground = $brush.ConvertFromString('#C9CED6'); $sec.Head.FontWeight = 'SemiBold'; $sec.Head.Background = $brush.ConvertFromString('Transparent'); $sec.Head.Tag = $sec.T
        $sec.Head.Add_Click({ $script:Folded[$this.Tag] = -not $script:Folded[$this.Tag]; & $showSections })
        $sec.Grid = New-Object Windows.Controls.StackPanel
        foreach ($k in $sec.K) { $grids[$k] = $sec.Grid }
        [void]$ui.Sections.Children.Add($sec.Head)
        [void]$ui.Sections.Children.Add($sec.Grid)
    }

    # cards
    $boxes = @{}
    $applied = @{}; $pills = @{}
    $itemByKey = @{}; foreach ($i in $Items) { $itemByKey[$i.K] = $i }
    $script:Loading = $true
    # поки $bulk.On, зміна позначок не перераховує весь екран після кожної
    $bulk = @{ On = $false }
    # пункти, які на ноутбуці краще не застосовувати
    $laptopNotes = @{
        HIBER      = 'Не вимикайте гібернацію: без неї ноутбук не збереже роботу, коли сяде батарея.'
        POWERPLAN  = 'Не рекомендовано: більше нагрівання, шуму та витрати батареї.'
        QL_NUMLOCK = 'Без цифрового блока увімкнений NumLock може заважати набирати текст.'
    }
    $noteBlocks = @{}; $sizeText = @{}
    $script:IsLaptop = $false
    $script:Revertable = @(Get-RevertableKeys)
    foreach ($key in $allKeys) {
        $item = $itemByKey[$key]
        $panel = New-Object Windows.Controls.StackPanel

        $line = New-Object Windows.Controls.WrapPanel
        # позначку в дужках («не відкочується», «знижує захист») показуємо окремим бейджем
        $badge = if ($item.Q -match '\[([^\]]+)\]\s*$') { $Matches[1].Substring(0, 1).ToUpper() + $Matches[1].Substring(1) } else { '' }
        $title = New-Text ($item.Q -replace '\s*\[[^\]]+\]\s*$', '') '#ECEEF1' 14.5
        $title.Margin = '0,0,10,0'
        [void]$line.Children.Add($title)
        [void]$panel.Children.Add($line)

        $label, $fg, $bg = switch ($item.RecType) {
            'yes'   { 'Радимо',   '#6FD6A5', '#1A2A23' }
            'no'    { 'Обережно', '#FF9AA2', '#351B22' }
            default { 'За бажанням', '#B9C0CA', '#222529' }
        }
        $pill = New-Object Windows.Controls.Border
        $pill.Background = $brush.ConvertFromString($bg)
        $pill.CornerRadius = '5'; $pill.Padding = '7,1'; $pill.Margin = '0,0,6,0'; $pill.VerticalAlignment = 'Center'
        $pill.Child = New-Text $label $fg 11.5
        [void]$line.Children.Add($pill)
        if ($badge) {
            $mark = New-Object Windows.Controls.Border
            $mark.Background = $brush.ConvertFromString('#35290F'); $mark.CornerRadius = '5'; $mark.Padding = '7,1'; $mark.VerticalAlignment = 'Center'
            $mark.Child = New-Text $badge '#F0C674' 11.5
            [void]$line.Children.Add($mark)
        }
        $about = $item.Desc -replace '^Що робить:\s*', ''
        $desc = New-Text ($about.Substring(0, 1).ToUpper() + $about.Substring(1)) '#9BA3AE' 12.5
        $desc.Margin = '0,3,0,0'
        [void]$panel.Children.Add($desc)
        if ($key -in 'CLEAN', 'CLEANPLUS') {
            $sizeText[$key] = New-Text '' '#8BE8BD' 12.5
            $sizeText[$key].Margin = '0,3,0,0'; $sizeText[$key].Visibility = 'Collapsed'
            [void]$panel.Children.Add($sizeText[$key])
        }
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
        $cb.Uid = $key
        $pills[$key] = $pill
        $pill.Tag = @{ Text = $label; Fg = $fg; Bg = $bg }
        $boxes[$key] = $cb
        [void]$grids[$key].Children.Add($cb)
    }

    # sidebar
    $navs = @()
    $box = $ui.Nav
    foreach ($cat in $categories) {
        if ($cat.Group) {
            $title = New-Text $cat.Group.Trim() '#7F8792' 11.5
            $title.Margin = if ($cat.Group.Trim()) { '13,12,0,4' } else { '0,4,0,0' }
            [void]$box.Children.Add($title)
        }
        $row = New-Object Windows.Controls.DockPanel
        $icon = New-Text ([string][char]$cat.I) '#8BE8BD' 16
        $icon.FontFamily = New-Object Windows.Media.FontFamily('Segoe MDL2 Assets')
        $icon.Width = 24; $icon.VerticalAlignment = 'Center'
        # лише кількість позначених: скільки вже застосовано, видно на самій сторінці
        $count = New-Text '' '#8BE8BD' 12.5
        $count.FontWeight = 'SemiBold'; $count.VerticalAlignment = 'Center'; $count.Margin = '7,0,0,0'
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
        $rb.GroupName = 'Nav'
        [void]$box.Children.Add($rb)
    }

    # UAC level picker, shown on the security page
    $uacBox = New-Object Windows.Controls.StackPanel
    $head = New-Text 'Контроль облікових записів (UAC)' '#ECEEF1' 15; $head.FontWeight = 'SemiBold'; $head.Margin = '0,0,0,10'
    [void]$uacBox.Children.Add($head)
    $now = Get-UacLevel
    $radios = @()
    for ($n = 0; $n -lt $UacLevels.Count; $n++) {
        $txt = New-Object Windows.Controls.StackPanel
        [void]$txt.Children.Add((New-Text $UacLevels[$n].T '#ECEEF1' 14))
        [void]$txt.Children.Add((New-Text $UacLevels[$n].D $(if ($n -eq 3) { '#FF8B94' } else { '#9BA3AE' }) 12.5))
        $r = New-Object Windows.Controls.RadioButton
        $r.GroupName = 'Uac'; $r.Content = $txt; $r.Tag = $n; 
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
    $uacCard.Background = $brush.ConvertFromString('#121315'); $uacCard.BorderBrush = $brush.ConvertFromString('#2A2D32')
    $uacCard.BorderThickness = '1'; $uacCard.CornerRadius = '14'; $uacCard.Padding = '18,16'
    $uacCard.Child = $uacBox
    [void]$ui.UacPanel.Children.Add($uacCard)

    # first start page
    $runSetup = {
        param($keys, $what)
        if ((Show-Msg ("Запустити: $($what)?`nХід роботи відображатиметься внизу цього вікна.") ('ApexTune') ('YesNo') ('Question')) -eq 'Yes') {
            if ($script:StartGuiJob) { & $script:StartGuiJob @{ Action = 'setup'; Setup = @($keys) } }
        }
    }
    $intro = New-Text 'Спершу запустіть перевірку, потім виконуйте кроки згори донизу. Після драйверів перезавантажте ПК.' '#9BA3AE' 13.5
    $intro.Margin = '0,0,0,12'
    [void]$ui.SetupPanel.Children.Add($intro)
    $auditBtn = New-Object Windows.Controls.Button
    $auditBtn.Content = 'Почати перевірку'
    $auditBtn.Background = $brush.ConvertFromString('#4CC28A'); $auditBtn.Foreground = $brush.ConvertFromString('#06251A')
    $all = New-Object Windows.Controls.Button
    $all.Content = 'Виконати все по черзі'; $all.Visibility = 'Collapsed'
    $all.Add_Click({ & $runSetup @($SetupSteps | ForEach-Object { $_.K }) 'усі кроки першого старту' })
    $folderBtn = New-Object Windows.Controls.Button
    $folderBtn.ToolTip = $SetupDir
    $folderBtn.Add_Click({ & $prepareSetup; if (Test-Path -LiteralPath $SetupDir) { Start-Process explorer.exe -ArgumentList "`"$SetupDir`"" } })
    $setupBar = New-Object Windows.Controls.WrapPanel
    foreach ($b in $auditBtn, $all, $folderBtn) { [void]$setupBar.Children.Add($b) }
    [void]$ui.SetupPanel.Children.Add($setupBar)
    # де лежать папки для файлів: до створення і після нього
    $folderText = New-Text '' '#9BA3AE' 13
    $folderText.Margin = '0,0,0,10'
    [void]$ui.SetupPanel.Children.Add($folderText)
    $showFolders = {
        $ready = Test-Path -LiteralPath $SetupDir
        $folderBtn.Content = if ($ready) { 'Відкрити папку Setup' } else { 'Створити папки для драйверів' }
        $folderText.Text = if ($ready) { "Свої файли кладіть у $SetupDir. Кнопка «Папка» біля кожного кроку відкриває саме його папку." } else { "Папок для ваших файлів ще немає. Вони з'являться в $SetupDir, коли ви натиснете будь-яку з цих кнопок. Покласти туди драйвери можна й заздалегідь." }
        foreach ($s in $SetupSteps) { $stepRows[$s.K].Folder.Visibility = if (Test-Path -LiteralPath (Join-Path $SetupDir $s.Dir)) { 'Visible' } else { 'Collapsed' } }
    }
    # копія драйверів
    $driverCard = New-Object Windows.Controls.Border
    $driverCard.Background = $brush.ConvertFromString('#17191C'); $driverCard.BorderBrush = $brush.ConvertFromString('#24272C')
    $driverCard.BorderThickness = '1'; $driverCard.CornerRadius = '10'; $driverCard.Padding = '14,11'; $driverCard.Margin = '0,0,0,14'
    $driverRow = New-Object Windows.Controls.DockPanel
    $saveDrivers = New-Object Windows.Controls.Button; $saveDrivers.Content = 'Зберегти драйвери…'
    $loadDrivers = New-Object Windows.Controls.Button; $loadDrivers.Content = 'Повернути драйвери'
    foreach ($b in $saveDrivers, $loadDrivers) { $b.Margin = '8,0,0,0'; $b.VerticalAlignment = 'Center'; [Windows.Controls.DockPanel]::SetDock($b, 'Right'); [void]$driverRow.Children.Add($b) }
    $saveDrivers.Add_Click({ & $script:StartDriverSave }); $loadDrivers.Add_Click({ & $script:StartDriverRestore })
    $script:DriverBtns = @($saveDrivers, $loadDrivers)
    $driverInfo = New-Object Windows.Controls.StackPanel
    $driverTitle = New-Text 'Копія драйверів' '#ECEEF1' 14.5; $driverTitle.FontWeight = 'SemiBold'
    $driverText = New-Text '' '#9BA3AE' 12.5; $driverText.Margin = '0,3,0,0'
    [void]$driverInfo.Children.Add($driverTitle); [void]$driverInfo.Children.Add($driverText)
    [void]$driverRow.Children.Add($driverInfo); $driverCard.Child = $driverRow
    [void]$ui.SetupPanel.Children.Add($driverCard)
    $showDriverCopy = {
        $copy = Get-DriverCopy $DriverDir
        $driverText.Text = if ($copy) { "Тут є копія від $($copy.Created), драйверів: $($copy.Count). Її можна повернути без інтернету." } else { 'Перед перевстановленням Windows збережіть усі драйвери на флешку або інший диск, щоб потім повернути їх без інтернету.' }
        $driverText.Foreground = $brush.ConvertFromString($(if ($copy) { '#8BE8BD' } else { '#9BA3AE' }))
        $loadDrivers.Content = if ($copy) { 'Повернути драйвери' } else { 'Повернути з копії…' }
    }
    & $showDriverCopy
    # процесор і тип ПК: з'являється після перевірки
    $hwText = New-Text '' '#9BA3AE' 13
    $hwText.Margin = '0,2,0,10'; $hwText.Visibility = 'Collapsed'
    [void]$ui.SetupPanel.Children.Add($hwText)
    $stepRows = @{}
    foreach ($step in $SetupSteps) {
        $n = @(Get-SetupFiles $step).Count
        $row = New-Object Windows.Controls.DockPanel
        $mark = New-Text $(if ($step.K -eq 'REG') { '–' } else { '○' }) '#9BA3AE' 17
        $mark.Width = 28; $mark.FontWeight = 'Bold'; $mark.VerticalAlignment = 'Top'
        [Windows.Controls.DockPanel]::SetDock($mark, 'Left')
        # кроки можна запускати лише після перевірки
        $btn = New-Object Windows.Controls.Button
        $btn.Content = 'Запустити'; $btn.Tag = $step; $btn.VerticalAlignment = 'Center'; $btn.Margin = '8,0,0,0'; $btn.Visibility = 'Collapsed'
        [Windows.Controls.DockPanel]::SetDock($btn, 'Right')
        $btn.Add_Click({ & $runSetup $this.Tag.K $this.Tag.T })
        $link = New-Object Windows.Controls.Button
        $link.Content = 'Перевірити оновлення ↗'; $link.Visibility = 'Collapsed'; $link.Background = $brush.ConvertFromString('Transparent')
        $link.VerticalAlignment = 'Center'; $link.Margin = '8,0,0,0'
        $link.Add_Click({ Start-Process explorer.exe $this.Tag })
        [Windows.Controls.DockPanel]::SetDock($link, 'Right')
        $dirBtn = New-Object Windows.Controls.Button
        $dirBtn.Content = 'Папка'; $dirBtn.Tag = Join-Path $SetupDir $step.Dir; $dirBtn.ToolTip = $dirBtn.Tag; $dirBtn.VerticalAlignment = 'Center'; $dirBtn.Margin = '8,0,0,0'; $dirBtn.Background = $brush.ConvertFromString('Transparent')
        [Windows.Automation.AutomationProperties]::SetName($dirBtn, "Відкрити папку $($step.Dir)")
        $dirBtn.Add_Click({ & $prepareSetup; Start-Process explorer.exe -ArgumentList "`"$($this.Tag)`"" })
        [Windows.Controls.DockPanel]::SetDock($dirBtn, 'Right')
        $txt = New-Object Windows.Controls.StackPanel
        $t = New-Text $step.T '#ECEEF1' 14.5; $t.FontWeight = 'SemiBold'
        $d = New-Text $step.D '#9BA3AE' 12.5; $d.Margin = '0,3,0,4'
        $files = if ($n) { "Файлів у папці: $n" } elseif (Test-Path -LiteralPath (Join-Path $SetupDir $step.Dir)) { "Папка $($step.Dir) порожня" } else { "Папки $($step.Dir) ще немає" }
        $status = New-Text $(if ($step.K -eq 'REG') { $files } else { "Ще не перевірено  ·  $files" }) '#9BA3AE' 12.5
        foreach ($el in $t, $d, $status) { [void]$txt.Children.Add($el) }
        foreach ($el in $mark, $btn, $dirBtn, $link, $txt) { [void]$row.Children.Add($el) }
        $stepRows[$step.K] = @{ Mark = $mark; Status = $status; Link = $link; Button = $btn; Folder = $dirBtn; Files = $files }
        $card = New-Object Windows.Controls.Border
        $card.Background = $brush.ConvertFromString('#17191C'); $card.BorderBrush = $brush.ConvertFromString('#24272C')
        $card.BorderThickness = '1'; $card.CornerRadius = '10'; $card.Padding = '14,11'; $card.Margin = '0,0,0,6'
        $card.Child = $row
        [void]$ui.SetupPanel.Children.Add($card)
    }
    $filesText = { param($Step) $n = @(Get-SetupFiles $Step).Count; if ($n) { "Файлів у папці: $n" } else { "Папка $($Step.Dir) порожня" } }
    & $showFolders
    # папка Setup і готовий .reg з'являються тут, а не лежать в архіві
    $prepareSetup = {
        try { Initialize-SetupFolder } catch { (Show-Msg "Не вдалося створити папку Setup: $($_.Exception.Message)" 'ApexTune' 'OK' 'Error') | Out-Null }
        foreach ($s in $SetupSteps) {
            $before = $stepRows[$s.K].Files; $stepRows[$s.K].Files = & $filesText $s
            $stepRows[$s.K].Status.Text = $stepRows[$s.K].Status.Text.Replace($before, $stepRows[$s.K].Files)
        }
        & $showFolders
    }
    $auditBtn.Add_Click({
        & $prepareSetup
        $auditBtn.IsEnabled = $false; $auditBtn.Content = 'Перевіряю компоненти та драйвери…'
        # даємо вікну перемалювати кнопку до того, як почнеться опитування системи
        $win.Dispatcher.Invoke([Action]{}, [Windows.Threading.DispatcherPriority]::Render)
        $cpuName = try { (Get-CimInstance Win32_Processor -ErrorAction Stop | Select-Object -First 1).Name.Trim() } catch { 'не визначено' }
        $hwText.Text = "Процесор: $cpuName  ·  $(if ($script:IsLaptop) { 'ноутбук' } else { 'стаціонарний ПК' })"
        $hwText.Visibility = 'Visible'
        $win.Dispatcher.Invoke([Action]{}, [Windows.Threading.DispatcherPriority]::Render)
        # порядок відповідає результатам Get-SetupAudit
        $order = 'VCREDIST', 'DIRECTX', 'GPU', 'CHIPSET', 'LAN'
        try { $details = @(Get-SetupAudit) }
        catch {
            $failure = $_.Exception.Message
            $details = @($order | ForEach-Object { @{ State = 'unknown'; Text = "Не вдалося перевірити: $failure"; Url = $null } })
        }
        for ($i = 0; $i -lt $order.Count; $i++) {
            $result = $details[$i]; $view = $stepRows[$order[$i]]
            $sign, $color = switch ($result.State) {
                'ok'      { '✓', '#6FD6A5' }
                'partial' { '!', '#F0C674' }
                'bad'     { '✕', '#FF9AA2' }
                default   { '?', '#9BA3AE' }
            }
            $view.Mark.Text = $sign; $view.Status.Text = "$($result.Text)  ·  $($view.Files)"
            $view.Mark.Foreground = $brush.ConvertFromString($color); $view.Status.Foreground = $brush.ConvertFromString($color)
            $view.Link.Tag = $result.Url
            $view.Link.Visibility = if ($result.Url) { 'Visible' } else { 'Collapsed' }
        }
        foreach ($view in $stepRows.Values) { $view.Button.Visibility = 'Visible' }
        $all.Visibility = 'Visible'
        $auditBtn.Background = $brush.ConvertFromString('#222529'); $auditBtn.Foreground = $brush.ConvertFromString('#ECEEF1')
        $auditBtn.IsEnabled = $true; $auditBtn.Content = 'Повторити перевірку'
    })
    $script:PagesReady = $false
    $script:GuiCat = $categories[0]; $script:OnlyPicked = $false
    # порожні секції ховаються; під час пошуку всі розкриті
    $showSections = {
        $q = $ui.Search.Text.Trim()
        foreach ($sec in $sections) {
            $any = @($sec.K | Where-Object { $boxes[$_].Visibility -eq 'Visible' }).Count
            $open = $q -or $script:OnlyPicked -or -not $script:Folded[$sec.T]
            $sec.Head.Content = "$(if ($open) { '▾' } else { '▸' }) $($sec.T)"
            $sec.Head.Visibility = if ($any) { 'Visible' } else { 'Collapsed' }
            $sec.Grid.Visibility = if ($any -and $open) { 'Visible' } else { 'Collapsed' }
        }
    }
    # підзаголовок сторінки: опис розділу та скільки пунктів уже застосовано
    $showHint = {
        $keys = @($script:GuiCat.K)
        $ui.PageHint.Text = if ($script:OnlyPicked) { 'Усе, що буде застосовано або відкочено, з усіх розділів' } elseif ($ui.Search.Text.Trim()) {
            if ($script:GuiCat.Page -eq 'apps') { if ($script:AppView -eq 'installed') { 'Пошук серед установлених програм. Esc — очистити.' } else { 'Пошук у каталозі програм. Esc — очистити.' } } else { 'Пошук по всіх розділах. Esc — очистити.' }
        } elseif ($keys.Count -and -not $script:Loading) {
            "$($script:GuiCat.H)  ·  застосовано $(@($keys | Where-Object { $applied[$_] }).Count) з $($keys.Count)"
        } else { $script:GuiCat.H }
    }
    $filter = {
        $q = $ui.Search.Text.Trim()
        $page = [string]$script:GuiCat.Page
        $onApps = $page -eq 'apps'
        # у «Програмах» шукаємо програми, на решті сторінок твіки з усіх розділів
        if ($q -and -not $onApps) { $page = '' }
        $onSetup = -not $q -and [bool]$script:GuiCat.Setup
        $onTweaks = $script:OnlyPicked -or (-not $page -and -not $onSetup)
        if ($script:OnlyPicked) { $page = ''; $onSetup = $false; $onApps = $false }
        $shown = 0
        foreach ($key in $boxes.Keys) {
            $c = $boxes[$key]
            $ok = if (-not $onTweaks) { $false } elseif ($script:OnlyPicked) { [bool]$c.IsChecked -ne [bool]$applied[$key] } elseif ($q) { $c.Tag.IndexOf($q, [StringComparison]::CurrentCultureIgnoreCase) -ge 0 } else { $script:GuiCat.K -contains $key }
            if ($script:HideDone -and $applied[$key] -and $c.IsChecked) { $ok = $false }
            $c.Visibility = if ($ok) { 'Visible' } else { 'Collapsed' }
            if ($ok) { $shown++ }
        }
        $onInstalled = $onApps -and $script:AppView -eq 'installed'
        $onCatalog = $onApps -and -not $onInstalled
        if ($onApps) {
            if (-not $script:PagesReady) { $script:PagesReady = $true; Initialize-AppPages $win $ui.AppsPanel }
            if ($onInstalled -and -not $script:InstalledReady) { $script:InstalledReady = $true; Show-InstalledPage $ui.InstalledPanel }
            $shown = if ($onInstalled) { Select-InstalledCards $q } else { Select-AppCards $q }
            $ui.BtnCatalog.Background = $brush.ConvertFromString($(if ($onCatalog) { '#2F343B' } else { 'Transparent' }))
            $ui.BtnInstalled.Background = $brush.ConvertFromString($(if ($onInstalled) { '#2F343B' } else { 'Transparent' }))
        }
        $ui.Hint.Text = if ($onApps) { 'Пошук програми (Ctrl+F)' } else { 'Пошук (Ctrl+F)' }
        $ui.Hint.Visibility = if ($ui.Search.Text) { 'Collapsed' } else { 'Visible' }
        $ui.Empty.Text = if (-not $q -and $script:HideDone) { 'Усе в цьому розділі вже застосовано.' } else { 'Нічого не знайдено' }
        $ui.Empty.Visibility = if ($shown -or -not ($onTweaks -or $onApps)) { 'Collapsed' } else { 'Visible' }
        $ui.PageTitle.Text = if ($script:OnlyPicked) { "Вибрано: $shown" } elseif ($q) { "Результати пошуку: $shown" } else { $script:GuiCat.T }
        & $showHint
        $views = @{
            UacPanel = -not $q -and -not $script:OnlyPicked -and $script:GuiCat.T -eq 'Система'; SetupPanel = $onSetup; AppsPanel = $onCatalog; InstalledPanel = $onInstalled; AppTabs = $onApps; OverviewPanel = $page -eq 'overview'; LostBox = [bool]@($script:Lost).Count; StartupPanel = $page -eq 'startup'; Hub = $page -eq 'settings'; DiskPage = $page -eq 'disks'
            Toolbar = $onTweaks -and -not $script:OnlyPicked; BtnAuto = -not $q; BtnCat = -not $q; BtnApply = $onTweaks; Warn = $onTweaks
            BtnInstall = $onCatalog; BtnAppsClear = $onCatalog; BtnUpdateAll = $onCatalog; BtnUninstall = $onInstalled; BtnUninstallNone = $onInstalled; ActionBar = $onApps -or ($onTweaks -and ($script:OnlyPicked -or $script:Changes))
            BtnPicked = $onTweaks
        }
        foreach ($name in $views.Keys) { $ui[$name].Visibility = if ($views[$name]) { 'Visible' } else { 'Collapsed' } }
        $ui.MorePopup.IsOpen = $false
        if ($page -eq 'settings') { & $openSettings }
        if ($page -eq 'disks') { & $checkDisks }
        if ($page -eq 'startup') { Show-StartupPage $win $ui.StartupPanel }
        if ($onTweaks -and $script:GuiCat.T -eq 'Обслуговування' -and -not $script:SizesReady) { & $measure }
        & $showSections
        $script:OnTweaks = $onTweaks
        $ui.BtnPicked.Content = if ($script:OnlyPicked) { '← До розділу' } else { 'Показати вибране' }
        if ($page -eq 'overview') { & $showOverview }
        $ui.Scroll.ScrollToTop()
    }
    # скільки зараз займає те, що можна очистити
    $measure = {
        $script:SizesReady = $true
        Start-Background {
            param($SizeCode, $ListCode, $Temp, $Cache, $Hours)
            $size = [scriptblock]::Create($SizeCode); $list = [scriptblock]::Create($ListCode)
            [pscustomobject]@{ CLEAN = & $size @(& $list $Temp $Hours); CLEANPLUS = & $size @(& $list $Cache 0) }
        } @($FolderSize.ToString(), $CleanTargets.ToString(), [string[]]@(Get-CleanFolders 'CLEAN'), [string[]]@(Get-CleanFolders 'CLEANPLUS'), $CleanHours['CLEAN']) {
            param($Result)
            foreach ($k in 'CLEAN', 'CLEANPLUS') {
                if (-not $Result.Count) { return }
                $sizeText[$k].Text = if ($Result[0].$k) { "Можна звільнити $(Format-Size $Result[0].$k)" } else { 'Очищати нічого' }
                $sizeText[$k].Visibility = 'Visible'
            }
            $free = [long]$Result[0].CLEAN + [long]$Result[0].CLEANPLUS
            $tileText['clean'].Text = if ($free) { "Тимчасові файли та кеш: $(Format-Size $free)" } else { 'Очищати зараз нічого' }
        }
    }
    $script:UninstallBtn = $ui.BtnUninstall; $script:UninstallNone = $ui.BtnUninstallNone
    $script:InstalledChecks = @(); $script:StoreHead = $null
    $ui.BtnUninstall.Add_Click({ & $script:AskUninstall @($script:InstalledChecks | Where-Object { $_.IsChecked } | ForEach-Object { $_.Tag }) })
    $ui.BtnUninstallNone.Add_Click({ foreach ($c in $script:InstalledChecks) { $c.IsChecked = $false } })
    $script:FilterInstalled = { if ($script:AppView -eq 'installed' -and $script:GuiCat.Page -eq 'apps' -and $ui.Search.Text.Trim()) { & $filter } }
    $script:AppView = 'catalog'; $script:InstalledReady = $false; $script:SizesReady = $false; $script:Lost = @()
    $ui.BtnCatalog.Add_Click({ $script:AppView = 'catalog'; & $filter })
    $ui.BtnInstalled.Add_Click({ $script:AppView = 'installed'; & $filter })
    # повідомлення на «Огляді»: одне на кожну назву
    $showNotice = {
        param([string]$Id, [string]$Text, [string]$Color, $Tag, [scriptblock]$Action)
        foreach ($old in @($ui.Notices.Children | Where-Object { $_.Uid -eq $Id })) { $ui.Notices.Children.Remove($old) }
        $b = New-Object Windows.Controls.Button
        $b.Style = $win.FindResource('Tile')
        $b.Uid = $Id; $b.Tag = $Tag; $b.Margin = '0,0,0,6'; $b.Padding = '16,11'
        $line = New-Object Windows.Controls.DockPanel
        $go = New-Text '›' '#9BA3AE' 17; $go.Margin = '12,0,0,0'; $go.VerticalAlignment = 'Center'
        [Windows.Controls.DockPanel]::SetDock($go, 'Right')
        [void]$line.Children.Add($go); [void]$line.Children.Add((New-Text $Text $Color 13.5))
        $b.Content = $line
        [Windows.Automation.AutomationProperties]::SetName($b, $Text)
        $b.Add_Click($Action)
        [void]$ui.Notices.Children.Add($b)
        & $showOverview
    }
    # --- Огляд
    $tileText = @{}
    foreach ($t in @(
        @{ K = 'clean';   T = 'Звільнити місце';        I = 0xE74D; D = 'Тимчасові файли та кеш шейдерів'; P = 'Обслуговування' },
        @{ K = 'disk';    T = 'Диски';                  I = 0xEDA2; D = 'Стан дисків і найбільші папки'; P = 'Диски' },
        @{ K = 'apps';    T = 'Програми';               I = 0xE896; D = 'Встановити, оновити або видалити'; P = 'Програми' },
        @{ K = 'startup'; T = 'Автозавантаження';       I = 0xE7E8; D = 'Вимкнути зайве під час входу'; P = 'Автозавантаження' },
        @{ K = 'setup';   T = 'Нова Windows';           I = 0xE7C1; D = 'Драйвери, їх копія, DirectX і Visual C++'; P = 'Після інсталяції' },
        @{ K = 'undo';    T = 'Відкотити зміни';        I = 0xE7A7; D = 'Повернути окремі пункти або все'; P = '' }
    )) {
        $b = New-Object Windows.Controls.Button
        $b.Style = $win.FindResource('Tile'); $b.Tag = $t.P; $b.Uid = $t.K
        [Windows.Automation.AutomationProperties]::SetName($b, "$($t.T). $($t.D)")
        $in = New-Object Windows.Controls.StackPanel
        $top = New-Object Windows.Controls.DockPanel
        $icon = New-Text ([string][char]$t.I) '#8BE8BD' 17; $icon.FontFamily = New-Object Windows.Media.FontFamily('Segoe MDL2 Assets'); $icon.Width = 28; $icon.VerticalAlignment = 'Center'
        $name = New-Text $t.T '#ECEEF1' 14.5; $name.FontWeight = 'SemiBold'
        [void]$top.Children.Add($icon); [void]$top.Children.Add($name)
        $tileText[$t.K] = New-Text $t.D '#9BA3AE' 12.5; $tileText[$t.K].Margin = '0,5,0,0'
        [void]$in.Children.Add($top); [void]$in.Children.Add($tileText[$t.K]); $b.Content = $in
        $b.Add_Click({
            if ($this.Tag) { & $goPage $this.Tag }
            else { $ui.BtnUndo.RaiseEvent((New-Object Windows.RoutedEventArgs ([Windows.Controls.Primitives.ButtonBase]::ClickEvent))) }
        })
        [void]$ui.Tiles.Children.Add($b)
    }
    $script:Changes = 0; $script:OnTweaks = $false
    # базовий набір: пункти, які радимо майже кожному. Точку відновлення не рахуємо, вона створюється щоразу
    $baseKeys = { @($Items | Where-Object { $_.D -eq 1 -and $_.K -ne 'RP' -and $boxes.ContainsKey($_.K) -and -not ($script:IsLaptop -and $laptopNotes.ContainsKey($_.K)) } | ForEach-Object { $_.K }) }
    $showOverview = {
        $lost = @($script:Lost).Count
        foreach ($n in $navs) { if ($n.Cat.Page -eq 'overview') { $sum = $ui.Notices.Children.Count + [int]($lost -gt 0); $n.Count.Text = if ($sum) { "$sum" } else { '' } } }
        $keys = @(& $baseKeys); $ok = @($keys | Where-Object { $applied[$_] }).Count; $todo = $keys.Count - $ok
        $ui.BaseBar.Maximum = [Math]::Max(1, $keys.Count); $ui.BaseBar.Value = $ok
        if ($script:Loading) { $ui.BaseTitle.Text = 'Перевіряю налаштування Windows…'; $ui.BaseText.Text = 'Це займе кілька секунд.'; $ui.BtnBase.Visibility = 'Collapsed'; return }
        $ui.BtnBase.Visibility = if ($todo) { 'Visible' } else { 'Collapsed' }
        $ui.BtnBase.IsEnabled = $runState.Done
        $ui.BtnBase.Content = "Переглянути ($todo)"
        $ui.BaseTitle.Text = if ($todo) { "Базовий набір: застосовано $ok з $($keys.Count)" } else { 'Базовий набір застосовано повністю' }
        $ui.BaseText.Text = if ($todo) { 'Те, що радимо майже кожному. Спершу побачите список змін, без вашої згоди нічого не зміниться.' } else { 'Решту пунктів вибирайте за бажанням у розділах ліворуч.' }
    }
    $ui.BtnBase.Add_Click({
        $bulk.On = $true
        $new = @(@(& $baseKeys) + 'RP' | Where-Object { -not $applied[$_] -and -not $boxes[$_].IsChecked })
        foreach ($k in $new) { $boxes[$k].IsChecked = $true }
        $bulk.On = $false; & $refresh
        $ui.BtnApply.RaiseEvent((New-Object Windows.RoutedEventArgs ([Windows.Controls.Primitives.ButtonBase]::ClickEvent)))
        # передумали: повертаємо вибір, який був до цієї кнопки
        if ($runState.Done) { $bulk.On = $true; foreach ($k in $new) { $boxes[$k].IsChecked = $false }; $bulk.On = $false; & $refresh }
    })
    $goPage = { param([string]$Title) foreach ($n in $navs) { if ($n.Cat.T -eq $Title) { $n.Button.IsChecked = $true } } }
    $checkDisks = {
        Start-Background $DiskCheck @() {
            param($Result)
            $script:DiskData = $Result
            $main = $Result | Where-Object { $_.Kind -eq 'volume' -and $_.Name -eq $env:SystemDrive } | Select-Object -First 1
            if ($main) { $tileText['disk'].Text = "$($main.Name) вільно $(Format-Size $main.Free) з $(Format-Size $main.Size)" }
            Show-DiskInfo $ui.DiskPanel $Result
            if (-not $script:SpaceView) {
                $names = @($Result | Where-Object { $_.Kind -eq 'volume' } | ForEach-Object { $_.Name })
                Show-SpacePage $ui.SpacePanel $(if ($names.Count) { $names } else { @($env:SystemDrive) })
            }
            foreach ($old in @($ui.Notices.Children | Where-Object { $_.Uid -like 'disk*' })) { $ui.Notices.Children.Remove($old) }
            $n = 0
            foreach ($text in @(Get-DiskWarnings $Result)) {
                & $showNotice "disk$n" "⚠ $text" '#F0C674' $null { & $goPage 'Диски' }
                $n++
            }
        }
    }
    [void]$ui.DiskPanel.Children.Add((New-Text 'Перевіряю диски…' '#9BA3AE' 13))
    # налаштування, які діяли минулого разу, а тепер ні
    $showLost = {
        $script:Lost = @($script:Lost | Where-Object { -not $applied[$_] })
        $names = @($script:Lost | ForEach-Object { "•  $($itemByKey[$_].Q -replace '\s*\[[^\]]+\]\s*$', '')" })
        $more = $names.Count - 6
        if ($more -gt 1) { $names = @($names | Select-Object -First 6) + "та ще $more" }
        $ui.LostList.Text = $names -join "`n"
        $ui.LostTitle.Text = if ($script:LostUpdated) { "Після оновлення Windows перестали діяти налаштування: $($script:Lost.Count)" } else { "Перестали діяти налаштування: $($script:Lost.Count). Їх могла змінити Windows, інша програма або ви самі." }
        $ui.LostBox.Visibility = if ($script:Lost.Count) { 'Visible' } else { 'Collapsed' }
        & $showOverview
    }
    $rememberState = { Save-TweakState (@($applied.Keys | Where-Object { $applied[$_] }) + @($script:Lost)) }
    $ui.BtnLostKeep.Add_Click({ $script:Lost = @(); & $showLost; & $rememberState })
    $ui.BtnLost.Add_Click({
        $bulk.On = $true
        foreach ($k in $script:Lost) { $boxes[$k].IsChecked = $true }
        $bulk.On = $false; & $refresh
        $ui.BtnApply.RaiseEvent((New-Object Windows.RoutedEventArgs ([Windows.Controls.Primitives.ButtonBase]::ClickEvent)))
    })
    # завантаження йде у фоні, а файли замінює окремий процес після закриття вікна
    $script:OtherUser = ''; $script:Updating = $false; $script:SpaceView = $null
    $startUpdate = {
        $r = $this.Tag
        if ($script:Updating) { return }
        if (-not $r.Sha256 -or -not $r.File) { Start-Process explorer.exe $r.Url; return }
        $answer = Show-Msg "Оновити ApexTune до версії $($r.Version)?`n`nПрограма завантажить архів із GitHub, перевірить його контрольну суму, закриється й відкриється знову. Копії, журнали та папка Setup залишаться." 'Оновлення ApexTune' 'Choice:Оновити|Що нового!Пізніше' 'Question'
        if ($answer -eq 'Що нового') { Start-Process explorer.exe $r.Url; return }
        if ($answer -ne 'Оновити') { return }
        $script:Updating = $true; $script:UpdateInfo = $r
        & $showNotice 'update' "Завантажую $($r.Version)…" '#8BE8BD' $r $startUpdate
        Start-Background $UpdateDownload @($r.File, $r.Sha256, $r.Version, (Join-Path $Root 'Data\Update')) {
            param($Result)
            $script:Updating = $false
            $r = $script:UpdateInfo
            & $showNotice 'update' "Оновити до $($r.Version)" '#8BE8BD' $r $startUpdate
            if (-not $Result.Count -or -not $Result[0].Ok) { (Show-Msg "Оновлення не вдалося. $($Result[0].Text)" 'ApexTune' 'OK' 'Warning') | Out-Null; return }
            if (-not $runState.Done) { (Show-Msg 'Архів завантажено. Натисніть «Оновити» ще раз, коли завершиться поточне завдання.' 'ApexTune' 'OK' 'Information') | Out-Null; return }
            try { Start-UpdateInstall; $win.Close() } catch { (Show-Msg "Оновлення не вдалося: $($_.Exception.Message)" 'ApexTune' 'OK' 'Error') | Out-Null }
        }
    }
    $report = {
        $win.Cursor = 'Wait'
        try { Show-ProblemReport @($applied.Keys | Where-Object { $applied[$_] }) $(if ($runState.File) { "$($actionNames[$runState.Action]): $($ui.RunStep.Text)" }) } finally { $win.Cursor = $null }
    }
    $ui.BtnReport.Add_Click({ & $report }); $ui.RunReport.Add_Click({ & $report })
    # --- Налаштування: дані читаємо лише тоді, коли відповідний блок відкрито
    $ui.AboutText.Text = "ApexTune $AppVersion · by GeHi"
    $backupHint = New-Text 'ApexTune сам зберігає копію перед кожним застосуванням. Тут можна зберегти поточний стан вручну або перенести його на інший ПК.' '#9BA3AE' 13
    $backupHint.Margin = '0,0,0,8'
    $backupList = New-Object Windows.Controls.ListBox
    $backupList.MaxHeight = 220
    $refreshBackups = {
        $backupList.Items.Clear()
        foreach ($f in @(Get-ChildItem -LiteralPath $BackupRoot -Filter 'Settings_*.json' -File -ErrorAction SilentlyContinue | Sort-Object LastWriteTime -Descending)) {
            $it = New-Object Windows.Controls.ListBoxItem
            $kind = if ($f.Name -like 'Settings_auto_*') { 'автоматична' } elseif ($f.Name -like 'Settings_import_*') { 'імпортована' } else { 'вручну' }
            $countTxt = ''
            try { $b = Get-Content -LiteralPath $f.FullName -Raw -ErrorAction Stop | ConvertFrom-Json; $countTxt = "  ·  застосовано пунктів: $(@($b.Applied).Count)" } catch { }
            $it.Content = "$($f.LastWriteTime.ToString('dd.MM.yyyy HH:mm'))  ·  $kind$countTxt"
            $it.ToolTip = $f.Name
            $it.Tag = @{ Kind = 'json'; Path = $f.FullName }
            [void]$backupList.Items.Add($it)
        }
        foreach ($d in @(Get-ChildItem -Path $SearchDirs -Directory -Filter 'Backup_*' -ErrorAction SilentlyContinue | Where-Object { Test-Path (Join-Path $_.FullName 'undo.csv') } | Sort-Object Name -Descending)) {
            $it = New-Object Windows.Controls.ListBoxItem
            $it.Content = "$($d.LastWriteTime.ToString('dd.MM.yyyy HH:mm'))  ·  журнал відкату"
            $it.ToolTip = $d.Name
            $it.Tag = @{ Kind = 'undo'; Path = (Join-Path $d.FullName 'undo.csv') }
            [void]$backupList.Items.Add($it)
        }
    }
    $saveBackupBtn = New-Object Windows.Controls.Button; $saveBackupBtn.Content = 'Зберегти поточний стан'; $saveBackupBtn.Margin = '0,10,8,0'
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
    $exportBackupBtn = New-Object Windows.Controls.Button; $exportBackupBtn.Content = 'Експортувати…'; $exportBackupBtn.Margin = '0,10,8,0'
    $exportBackupBtn.Add_Click({
        $selItem = $backupList.SelectedItem
        if (-not $selItem -or -not $selItem.Tag) { (Show-Msg 'Спершу виберіть копію у списку.' 'ApexTune' 'OK' 'Information') | Out-Null; return }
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
    $importBackupBtn = New-Object Windows.Controls.Button; $importBackupBtn.Content = 'Імпортувати…'; $importBackupBtn.Margin = '0,10,8,0'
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
            $bulk.On = $true
            foreach ($k in $boxes.Keys) { if (-not $applied[$k]) { $boxes[$k].IsChecked = $false } }
            $loaded = 0
            foreach ($k in $keysToLoad) {
                if ($boxes.ContainsKey([string]$k) -and -not $applied[[string]$k]) { $boxes[[string]$k].IsChecked = $true; $loaded++ }
            }
            $bulk.On = $false
            & $refreshBackups
            & $refresh
            (Show-Msg "Бекап імпортовано та збережено в Data\Backups.`nПозначено твіків до застосування: $loaded.`nПеревірте вибір перед натисканням «Застосувати»." 'ApexTune' 'OK' 'Information') | Out-Null
        } catch {
            (Show-Msg $_.Exception.Message 'Помилка імпорту' 'OK' 'Error') | Out-Null
        } finally { $bulk.On = $false }
    })
    $openBackupBtn = New-Object Windows.Controls.Button; $openBackupBtn.Content = 'Відкрити папку'; $openBackupBtn.Margin = '0,10,0,0'; $openBackupBtn.Background = $brush.ConvertFromString('Transparent')
    $openBackupBtn.Add_Click({ if (Test-Path $BackupRoot) { Start-Process explorer.exe -ArgumentList @($BackupRoot) } })
    $oldFilesBtn = New-Object Windows.Controls.Button; $oldFilesBtn.Content = 'Прибрати старі…'; $oldFilesBtn.Margin = '0,10,8,0'
    $oldFilesBtn.ToolTip = 'Журнали, звіти й автоматичні копії, старші за 30 днів. Записи для відкату змін лишаються.'
    $oldFilesBtn.Add_Click({
        $old = @(Get-OldFiles)
        if (-not $old.Count) { (Show-Msg 'Старих копій і журналів немає: прибираються лише ті, яким понад 30 днів.' 'ApexTune' 'OK' 'Information') | Out-Null; return }
        $size = Format-Size (Get-FolderSize @($old | ForEach-Object { $_.FullName }))
        if ((Show-Msg "Перенести в Кошик старі журнали, звіти й автоматичні копії: $($old.Count), разом $($size)?`n`nЗаписи, потрібні для відкату змін, і копії, збережені вручну, лишаються." 'ApexTune' 'YesNo' 'Question') -ne 'Yes') { return }
        $win.Cursor = 'Wait'; $failed = 0
        try { foreach ($o in $old) { try { Move-ToRecycleBin $o.FullName } catch { $failed++ } } } finally { $win.Cursor = $null }
        & $refreshBackups
        if ($ui.HistoryBox.IsExpanded) { & $loadHistory }
        if ($failed) { (Show-Msg "Не вдалося прибрати: $failed. Можливо, ці файли зараз відкриті." 'ApexTune' 'OK' 'Warning') | Out-Null }
    })
    $backupBtns = New-Object Windows.Controls.WrapPanel
    foreach ($b in $saveBackupBtn, $exportBackupBtn, $importBackupBtn, $oldFilesBtn, $openBackupBtn) { [void]$backupBtns.Children.Add($b) }
    foreach ($el in $backupHint, $backupList, $backupBtns) { [void]$ui.BackupPanel.Children.Add($el) }

    $actionNames = @{ apply = 'Застосування'; revert = 'Відкат вибраного'; restore = 'Повний відкат'; setup = 'Після інсталяції'; install = 'Встановлення програм'; update = 'Оновлення програм'; updateall = 'Оновлення всіх програм'; uninstall = 'Видалення програми'; cleanup = 'Прибирання залишків'; driversave = 'Копія драйверів'; driverload = 'Повернення драйверів' }
    $loadHistory = {
        $ui.HistoryList.Items.Clear()
        $ui.HistoryText.Text = 'Виберіть запис ліворуч, щоб побачити журнал.'
        $rows = @(); $linked = @()
        foreach ($f in @(Get-ChildItem -Path $LogDir -Filter '*_run_*.json' -File -ErrorAction SilentlyContinue)) {
            try { $meta = Get-Content -LiteralPath $f.FullName -Raw -Encoding UTF8 -ErrorAction Stop | ConvertFrom-Json } catch { continue }
            $name = if ($actionNames[[string]$meta.Action]) { $actionNames[[string]$meta.Action] } else { [string]$meta.Action }
            if ($meta.LogFile) { $linked += [string]$meta.LogFile }
            $rows += @{ Time = $f.LastWriteTime; Text = $name; Bad = ($meta.Errors -gt 0); Meta = $meta; Log = [string]$meta.LogFile }
        }
        # старі журнали, для яких немає запису про запуск
        foreach ($f in @(Get-ChildItem -Path $LogDir, $Root -Filter 'ApexTune_*.txt' -File -ErrorAction SilentlyContinue | Where-Object { $_.FullName -notin $linked })) {
            $rows += @{ Time = $f.LastWriteTime; Text = $f.BaseName; Bad = $false; Meta = $null; Log = $f.FullName }
        }
        foreach ($r in @($rows | Sort-Object { $_.Time } -Descending)) {
            $it = New-Object Windows.Controls.ListBoxItem
            $it.Content = New-Text "$($r.Time.ToString('dd.MM HH:mm'))  ·  $($r.Text)$(if ($r.Bad) { '  ·  є помилки' })" $(if ($r.Bad) { '#F0C674' } else { '#ECEEF1' }) 13
            $it.Tag = $r
            [void]$ui.HistoryList.Items.Add($it)
        }
        if (-not $rows.Count) { $ui.HistoryText.Text = 'Історія ще порожня. Записи зʼявляться після виконання операцій.' }
    }
    $ui.HistoryList.Add_SelectionChanged({
        if (-not $ui.HistoryList.SelectedItem) { return }
        $r = $ui.HistoryList.SelectedItem.Tag
        $text = ''
        if ($r.Meta) { $text = "$($r.Meta.Started) – $($r.Meta.Finished)`nУспішно: $($r.Meta.Success)  ·  попереджень: $($r.Meta.Warnings)  ·  помилок: $($r.Meta.Errors)`n`n" }
        if ($r.Log) {
            try { $text += Get-Content -LiteralPath $r.Log -Raw -Encoding UTF8 -ErrorAction Stop } catch { $text += "Не вдалося прочитати журнал: $($_.Exception.Message)" }
        }
        $ui.HistoryText.Text = $text; $ui.HistoryText.ScrollToHome()
    })
    $ui.BtnLogs.Add_Click({ if (Test-Path $LogDir) { Start-Process explorer.exe -ArgumentList @($LogDir) } })

    $loadSystem = {
        if ($script:SystemReady) { return }
        $script:SystemReady = $true
        $win.Dispatcher.Invoke([Action]{}, [Windows.Threading.DispatcherPriority]::Render)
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
            $systemText = "Windows: {0} ({1})`nЗбірка: {2}.{3}`nВиробник / модель: {4} {5}`nПроцесор: {6}`nОперативна памʼять: {7:N1} ГБ`nВідеоадаптери: {8}`nДиск C: вільно {9} ГБ з {10} ГБ`nАрхітектура: {11}" -f $os.Caption,$os.Version,$os.BuildNumber,$ubr,$cs.Manufacturer,$cs.Model,$cpuName,$memoryGb,$gpu,$freeGb,$diskGb,$os.OSArchitecture
        } catch { $systemText = "Не вдалося отримати повну інформацію: $($_.Exception.Message)" }
        $ui.SystemText.Text = $systemText
    }
    # відкриті блоки оновлюються щоразу, коли людина заходить на сторінку
    $openSettings = {
        if ($ui.BackupBox.IsExpanded) { & $refreshBackups }
        if ($ui.HistoryBox.IsExpanded) { & $loadHistory }
        if ($ui.SystemBox.IsExpanded) { & $loadSystem }
    }
    $ui.BackupBox.Add_Expanded({ & $refreshBackups })
    $ui.HistoryBox.Add_Expanded({ & $loadHistory })
    $ui.SystemBox.Add_Expanded({ & $loadSystem })
    # вигляд однієї картки: бейдж праворуч від назви та стан для рамки
    $showState = {
        param($key)
        $pill = $pills[$key]; $on = [bool]$boxes[$key].IsChecked
        $text, $fg, $bg, $tip = $pill.Tag.Text, $pill.Tag.Fg, $pill.Tag.Bg, $null
        $state = if ($on) { 'Вибрано' } else { '' }
        if ($applied[$key] -and $on) {
            $state = 'Застосовано'; $text, $fg, $bg = '✓ Застосовано', '#6FD6A5', '#222529'
            $tip = if ($key -in $script:Revertable) { 'Зніміть позначку, щоб відкотити цей пункт.' } else { 'Окремого запису для відкату немає. Повний відкат: Налаштування → Відкат змін.' }
        } elseif ($applied[$key]) { $state = 'Буде відкочено'; $text, $fg, $bg = '↶ Буде відкочено', '#F0C674', '#35290F' }
        $pill.Child.Text = $text; $pill.Child.Foreground = $brush.ConvertFromString($fg); $pill.Background = $brush.ConvertFromString($bg)
        $pill.ToolTip = $tip
        $pill.Visibility = if ($text) { 'Visible' } else { 'Collapsed' }
        [Windows.Automation.AutomationProperties]::SetItemStatus($boxes[$key], $state)
    }
    $oneWay = [ordered]@{ APPS = 'видалення вбудованих програм'; ONEDRIVE = 'видалення OneDrive'; CLEAN = 'очищення Temp'; CLEANPLUS = 'очищення кешу шейдерів' }
    $refresh = {
        if ($bulk.On) { return }
        foreach ($n in $navs) {
            $new = @($n.Cat.K | Where-Object { $boxes[$_].IsChecked -and -not $applied[$_] }).Count
            $n.Count.Text = if ($new) { "+$new" } else { '' }
        }
        $total = @($boxes.Keys | Where-Object { $boxes[$_].IsChecked -and -not $applied[$_] }).Count
        $back = @($applied.Keys | Where-Object { $applied[$_] -and -not $boxes[$_].IsChecked }).Count
        $ui.BtnApply.Content = if ($total -and $back) { "Застосувати ($total) · відкотити ($back)" } elseif ($back) { "Відкотити ($back)" } elseif ($total) { "Застосувати ($total)" } else { 'Застосувати' }
        $script:Changes = $total + $back
        if ($script:OnTweaks) { $ui.ActionBar.Visibility = if ($script:Changes -or $script:OnlyPicked) { 'Visible' } else { 'Collapsed' } }
        & $showOverview
        $idle = $runState.Done -and -not $script:Loading
        $ui.BtnApply.IsEnabled = $idle -and ($total + $back) -gt 0
        $ui.BtnNone.IsEnabled = $idle -and $total -gt 0
        $doneAll = @($applied.Keys | Where-Object { $applied[$_] }).Count
        $ui.BtnHide.Content = if ($script:HideDone) { 'Показати застосовані' } else { 'Сховати застосовані' }
        $ui.BtnHide.Visibility = if ($doneAll -or $script:HideDone) { 'Visible' } else { 'Collapsed' }
        foreach ($key in @($boxes.Keys)) { & $showState $key }
        & $showHint
        # називаємо саме те, що вибрано, а не всі можливі незворотні дії
        $risky = @($oneWay.Keys | Where-Object { $boxes[$_].IsChecked -and -not $applied[$_] } | ForEach-Object { $oneWay[$_] })
        $ui.Warn.Text = if ($risky.Count) { "Не можна буде відкотити: $($risky -join ', ')." } else { '' }
    }

    foreach ($n in $navs) { $n.Button.Add_Checked({ $script:GuiCat = $this.Tag; $script:OnlyPicked = $false; $ui.Search.Text = ''; & $filter }) }
    foreach ($c in $boxes.Values) {
        $c.Add_Checked($refresh)
        $c.Add_Unchecked({
            if ($bulk.On) { return }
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
    $searchTimer.Add_Tick({ $searchTimer.Stop(); if ($ui.Search.Text.Trim()) { $script:OnlyPicked = $false }; & $filter })
    $ui.Search.Add_TextChanged({
        $ui.Hint.Visibility = if ($ui.Search.Text) { 'Collapsed' } else { 'Visible' }
        $searchTimer.Stop(); $searchTimer.Start()
    })
    $ui.BtnAuto.Add_Click({
        $bulk.On = $true
        foreach ($key in $script:GuiCat.K) { if (-not $applied[$key] -and $itemByKey[$key].RecType -eq 'yes' -and -not ($script:IsLaptop -and $laptopNotes.ContainsKey($key))) { $boxes[$key].IsChecked = $true } }
        $bulk.On = $false; & $refresh
    })
    $ui.BtnCat.Add_Click({
        $bulk.On = $true
        foreach ($key in $script:GuiCat.K) { if (-not $applied[$key] -and ($key -notlike 'ES_*' -or $script:GuiCat.T -ne 'Ігри') -and -not ($script:IsLaptop -and $laptopNotes.ContainsKey($key))) { $boxes[$key].IsChecked = $true } }
        $bulk.On = $false; & $refresh
    })
    $win.Add_KeyDown({
        $ctrl = [Windows.Input.Keyboard]::Modifiers -eq 'Control'
        if ($_.Key -eq 'F' -and $ctrl) { $ui.Search.Focus() | Out-Null; $ui.Search.SelectAll() }
        elseif ($_.Key -eq 'Escape' -and $ui.Search.Text) { $ui.Search.Text = '' }
        elseif ($ctrl -and [string]$_.Key -match '^D([1-9])$') { $navs[[int]$Matches[1] - 1].Button.IsChecked = $true }
    })
    $ui.BtnPicked.Add_Click({ $script:OnlyPicked = -not $script:OnlyPicked; $ui.Search.Text = ''; & $filter })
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
            }
        } catch { (Show-Msg ($_.Exception.Message) ('Помилка збереження') ('OK') ('Error')) | Out-Null }
    })
    $ui.BtnLoadProfile.Add_Click({
        try {
            $dlg = New-Object Microsoft.Win32.OpenFileDialog
            $dlg.Filter = 'Профіль ApexTune (*.json)|*.json'
            if ($dlg.ShowDialog()) {
                $profile = Get-Content -LiteralPath $dlg.FileName -Raw -ErrorAction Stop | ConvertFrom-Json -ErrorAction Stop
                if ($profile.App -ne 'ApexTune' -or $null -eq $profile.Selected) { throw 'Файл не є коректним профілем ApexTune.' }
                $bulk.On = $true
                foreach ($k in $boxes.Keys) { if (-not $applied[$k]) { $boxes[$k].IsChecked = $false } }
                foreach ($key in @($profile.Selected | ForEach-Object { if ($script:Children.ContainsKey([string]$_)) { $script:Children[[string]$_] } else { $_ } })) { if ($boxes.ContainsKey([string]$key)) { $boxes[[string]$key].IsChecked = $true } }
                $bulk.On = $false
                & $refresh
                (Show-Msg ('Профіль завантажено. Перевірте вибрані пункти перед застосуванням.') ('ApexTune') ('OK') ('Information')) | Out-Null
            }
        } catch { (Show-Msg ($_.Exception.Message) ('Помилка профілю') ('OK') ('Error')) | Out-Null } finally { $bulk.On = $false }
    })
    $ui.BtnNone.Add_Click({
        $bulk.On = $true
        foreach ($k in $boxes.Keys) { if (-not $applied[$k]) { $boxes[$k].IsChecked = $false } }
        $bulk.On = $false; & $refresh
    })
    $script:GuiAction = 'exit'
    $runState = @{ Process = $null; File = $null; Output = $null; Position = 0; Rest = ''; Done = $true; Paused = $false; Action = '' }
    $runTimer = New-Object Windows.Threading.DispatcherTimer
    $runTimer.Interval = [TimeSpan]::FromMilliseconds(300)
    # під час завдання кнопки, що змінюють вибір або запускають щось іще, вимкнено
    $lockUi = {
        param([bool]$On)
        foreach ($name in 'BtnAuto', 'BtnCat', 'BtnNone', 'BtnSaveProfile', 'BtnLoadProfile', 'BtnApply', 'BtnUndo', 'BtnHide', 'Search', 'BtnInstall', 'BtnAppsClear', 'BtnUpdateAll', 'AppsPanel', 'InstalledPanel', 'LostBox', 'BtnUninstall', 'BtnUninstallNone', 'StartupPanel', 'Notices', 'BtnBase') { $ui[$name].IsEnabled = -not $On }
        foreach ($b in $script:DriverBtns) { $b.IsEnabled = -not $On }
        if (-not $On) { & $refresh; & $script:UpdateUninstall; if ($script:UpdateInstall) { & $script:UpdateInstall } }
    }
    # лічильник показує лише те, на що варто звернути увагу
    $showStats = {
        $parts = @()
        if ($runState.StepWarn) { $parts += "із зауваженнями: $($runState.StepWarn)" }
        if ($runState.StepBad) { $parts += "з помилками: $($runState.StepBad)" }
        $ui.RunStats.Text = $parts -join '  ·  '
        $ui.RunStats.Visibility = if ($parts.Count) { 'Visible' } else { 'Collapsed' }
    }
    $startEmbedded = {
        param($job)
        if (-not $runState.Done) { return }
        $file = Join-Path $env:TEMP ("ApexTune_live_{0}.xml" -f [guid]::NewGuid().ToString('N'))
        $out = "$file.log"
        $job.GuiPid = $PID
        $job | Export-Clixml -LiteralPath $file
        $runState.File = $file; $runState.Output = $out; $runState.Position = 0; $runState.Rest = ''
        $runState.Done = $false; $runState.Paused = $false; $runState.Action = [string]$job.Action
        $runState.Job = $job; $runState.Summary = $null; $runState.Uninstall = @(); $runState.StepWarn = 0; $runState.StepBad = 0; $runState.StepErrorsStart = 0; $runState.StepWarningsStart = 0
        $runState.Success = 0; $runState.Warning = 0; $runState.Errors = 0; $runState.Started = (Get-Date).ToString('yyyy-MM-dd HH:mm:ss'); $runState.LogFile = $null
        & $showStats
        $ui.RunPanel.Visibility = 'Visible'; $ui.RunReport.Visibility = 'Collapsed'
        # під час першого старту в журналі є списки для вибору, тому там він відкритий
        $ui.RunConsole.Visibility = if ($job.Action -eq 'setup') { 'Visible' } else { 'Collapsed' }
        $ui.RunBar.Value = 0; $ui.RunPercent.Text = '0%'; $ui.RunBarLabel.Text = ''
        $ui.RunStep.Text = 'Підготовка…'; $ui.RunStatus.Text = ''; $runState.StepName = ''; $ui.RunConsole.Document.Blocks.Clear(); & $appendConsole '> Запуск фонового процесу...' 'info'
        $ui.RunPause.Content = 'Пауза'; $ui.RunPause.IsEnabled = $true
        $ui.RunCancel.IsEnabled = $true; $ui.RunCancel.Content = 'Скасувати'; $ui.RunCancel.Background = $brush.ConvertFromString('#7A3338')
        & $lockUi $true
        $args = "-NoProfile -ExecutionPolicy Bypass -File `"$(Join-Path $Root 'ApexTune.ps1')`" -JobFile `"$file`""
        try {
            $runState.Process = Start-Process powershell.exe -PassThru -WindowStyle Hidden -RedirectStandardOutput $out -RedirectStandardError "$file.err" -ArgumentList $args -ErrorAction Stop
            $null = $runState.Process.Handle   # без цього PowerShell 5.1 не віддає код завершення
            $runTimer.Start()
        } catch {
            $runState.Done = $true
            $ui.RunStatus.Text = 'Не вдалося запустити фонове завдання'
            & $appendConsole $_.Exception.Message 'error'
            & $lockUi $false
            $ui.RunCancel.IsEnabled = $true; $ui.RunCancel.Content = 'Приховати'; $ui.RunCancel.Background = $brush.ConvertFromString('#222529')
        }
    }
    $appendConsole = {
        param([string]$Message, [string]$Kind = 'info')
        if ([string]::IsNullOrWhiteSpace($Message)) { return }
        $blocks = $ui.RunConsole.Document.Blocks
        if ($blocks.Count -ge 400) { $blocks.Remove($blocks.FirstBlock) | Out-Null }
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
                    $choice = Show-Msg 'Не вдалося визначити виробника відеокарти. Оберіть його:' 'Відеокарта' 'Choice:NVIDIA|AMD|Intel'
                    if ($choice -notin 'NVIDIA', 'AMD', 'Intel') { $choice = '' }
                    $responsePath = "$($runState.File).gpu.response"
                    Set-Content -LiteralPath $responsePath -Value $choice -Encoding ASCII
                } elseif ($line -match '^##P\|(\d+)\|(\d+)\|(RUN|DONE)\|(.*)$') {
                    $done = [int]$Matches[1]; $total = [int]$Matches[2]; $phase = $Matches[3]; $name = ($Matches[4] -replace '\s+', ' ').Trim()
                    $pct = if ($total -gt 0) { [Math]::Min(100,[int][Math]::Floor(100*$done/$total)) } else { 0 }
                    $ui.RunBar.Value = $pct; $ui.RunPercent.Text = "$pct%"
                    $ui.RunBarLabel.Text = "$done з $total"
                    $ui.RunStep.Text = $name; $runState.StepName = $name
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
                    & $showStats
                } elseif ($line -match '^##R\|([A-Za-z0-9+/=]+)$') {
                    # окремий крок: у PowerShell 5.1 ConvertFrom-Json віддає масив одним об'єктом
                    $parsed = [Text.Encoding]::UTF8.GetString([Convert]::FromBase64String($Matches[1])) | ConvertFrom-Json
                    $runState.Summary = @($parsed)
                } elseif ($line -match '^##U\|([A-Za-z0-9+/=]+)$') {
                    $runState.Uninstall += [Text.Encoding]::UTF8.GetString([Convert]::FromBase64String($Matches[1])) | ConvertFrom-Json
                } elseif ($line -match '^##L\|(success|warning|error|step|info)\|(.*)$') {
                    $kind = $Matches[1]; $message = $Matches[2]
                    # назву кроку щойно показав рядок «▶»
                    if ($kind -ne 'step' -or ($message -replace '^>\s*' -replace '\s+', ' ').Trim() -ne $runState.StepName) { & $appendConsole $message $kind }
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
        if ($realErr -gt 0) { $ui.RunStatus.Text = 'Подробиці в журналі нижче.'; & $appendConsole "ПОМИЛКИ: $realErr" 'error' }
        elseif ($err) { $ui.RunStatus.Text = 'Деякі зміни діють лише після перезавантаження.'; & $appendConsole ("Примітка з фонового процесу: " + $err.Trim()) 'warning' }
        else { $ui.RunStatus.Text = 'Деякі зміни діють лише після перезавантаження.'; & $appendConsole '> Завершено.' 'success' }
        if ($null -ne $runState.Process.ExitCode -and $runState.Process.ExitCode -ne 0 -and $realErr -eq 0 -and -not $err) { $ui.RunStatus.Text = "Процес завершився з кодом $($runState.Process.ExitCode)" }
        $ui.RunBar.Value = 100; $ui.RunPercent.Text = '100%'
        $ui.RunStep.Text = if ($realErr -gt 0) { 'Завершено з помилками' } else { 'Готово' }
        $ui.RunBarLabel.Text = ''
        if ($cancelled) {
            $ui.RunStep.Text = 'Скасовано'
            $ui.RunStatus.Text = 'Виконані кроки збережено в журналі відкату.'
        }
        $gone = @($runState.Uninstall)
        $left = @($gone | Where-Object { $_.Removed -and @($_.Items).Count })
        if ($gone.Count -eq 1) {
            $ui.RunStep.Text = if ($gone[0].Removed) { "Видалено: $($gone[0].Name)" } else { "Не видалено: $($gone[0].Name)" }
            $ui.RunStatus.Text = if (-not $gone[0].Removed) { [string]$gone[0].Note } elseif ($left.Count) { "Знайдено залишків: $(@($gone[0].Items).Count)" } else { 'Залишків не знайдено.' }
        } elseif ($gone.Count) {
            $ui.RunStep.Text = "Видалено програм: $(@($gone | Where-Object { $_.Removed }).Count) з $($gone.Count)"
            $ui.RunStatus.Text = "Не видалено: $(@($gone | Where-Object { -not $_.Removed } | ForEach-Object { $_.Name }) -join ', ')"
            if (-not @($gone | Where-Object { -not $_.Removed }).Count) { $ui.RunStatus.Text = '' }
        } elseif ($runState.Action -eq 'cleanup' -and -not $realErr) { $ui.RunStatus.Text = "Папки та ярлики лежать у Кошику.$(if ($script:NotRemoved) { " Не видалено: $script:NotRemoved." })" }
        $ui.RunPause.IsEnabled = $false; $ui.RunCancel.IsEnabled = $true; $ui.RunCancel.Content = 'Приховати'; $ui.RunCancel.Background = $brush.ConvertFromString('#222529')
        if ($realErr -gt 0 -or $err) { $ui.RunConsole.Visibility = 'Visible' }
        if ($realErr -gt 0) { $ui.RunReport.Visibility = 'Visible' }
        & $lockUi $false
        if ($runState.Action -eq 'apply') {
            foreach ($k in $boxes.Keys) {
                if ($boxes[$k].IsChecked -and -not $applied[$k] -and (Test-Applied $k)) { $applied[$k] = $true }
            }
            $script:Revertable = @(Get-RevertableKeys)
            & $refresh
        } elseif ($runState.Action -in 'restore', 'revert') {
            $script:Revertable = @(Get-RevertableKeys)
            $bulk.On = $true
            foreach ($k in $boxes.Keys) {
                $applied[$k] = if ($k -in 'RP','CLEAN') { $false } else { Test-Applied $k }
                $boxes[$k].IsChecked = [bool]$applied[$k]
            }
            $bulk.On = $false
            & $refresh
        }
        if ($script:GuiCat.Page -eq 'settings' -and $ui.HistoryBox.IsExpanded) { & $loadHistory }
        if ($runState.Action -in 'apply', 'restore', 'revert') {
            & $showLost; & $rememberState
            if ($script:OnlyPicked) { $script:OnlyPicked = $false; & $filter }
            $script:SizesReady = $false
            & $measure
        }
        if ($runState.Action -in 'install', 'update', 'updateall', 'uninstall', 'cleanup') {
            Start-AppStatus
            $script:InstalledReady = $false
            if ($script:GuiCat.Page -eq 'apps') { & $filter }
        }
        if ($left.Count) {
            $batch = @(foreach ($g in $left) {
                $chosen = @(Show-Leftovers $g.Name @($g.Items))
                if ($chosen.Count) { @{ App = $g.App; Items = $chosen } }
            })
            $script:NotRemoved = @($gone | Where-Object { -not $_.Removed } | ForEach-Object { $_.Name }) -join ', '
            if ($batch.Count) { & $startEmbedded @{ Action = 'cleanup'; Batch = $batch }; return }
        }
        if ($runState.Action -in 'driversave', 'driverload' -and $runState.Summary) {
            $note = [string]$runState.Summary[0].Note
            $ui.RunStatus.Text = $note
            & $showDriverCopy
            if ($runState.Action -eq 'driversave' -and $runState.Summary[0].State -ne 'fail') {
                $saved = Join-Path $runState.Job.Folder 'ApexTune'
                $text = "Копію драйверів збережено:`n$saved`n`n"
                $text += if ($runState.Job.Folder -like "$env:SystemDrive*") { 'Вона лежить на системному диску. Перенесіть цю папку на флешку або інший диск, інакше після перевстановлення Windows її не буде.' } else { 'На новій Windows запустіть із цієї папки Start.bat, відкрийте «Після інсталяції» і натисніть «Повернути драйвери».' }
                if ((Show-Msg $text 'Копія драйверів' 'Choice:Показати папку!Закрити' 'Information') -eq 'Показати папку') { Start-Process explorer.exe "/select,`"$saved`"" }
            }
        } elseif ($runState.Summary) {
            $job = $runState.Job
            # твіки повторюємо і після зауважень, програми лише після помилок і скасування
            $states = if ($job.Action -eq 'cleanup') { @() } elseif ($job.Action -eq 'apply') { 'fail', 'warn', 'cancel' } else { 'fail', 'cancel' }
            $again = @($runState.Summary | Where-Object { $_.State -in $states } | ForEach-Object { $_.Id })
            if (Show-Summary $runState.Summary $again.Count $cancelled) {
                if ($job.Action -eq 'apply') { & $startEmbedded @{ Action = 'apply'; Sel = $again; Revert = @(); Apps = $job.Apps; Retry = $true } }
                elseif ($job.Action -eq 'updateall') { & $startEmbedded @{ Action = 'updateall' } }
                else { & $startEmbedded @{ Action = $job.Action; Install = $again } }
            }
        }
        } catch { & $appendConsole "Внутрішня помилка вікна: $($_.Exception.Message)" 'error' }
    })
    $ui.RunLog.Add_Click({
        $ui.RunConsole.Visibility = if ($ui.RunConsole.Visibility -eq 'Visible') { 'Collapsed' } else { 'Visible' }
        $ui.RunConsole.UpdateLayout(); $ui.RunConsole.ScrollToEnd()
    })
    $ui.RunPause.Add_Click({
        if ($runState.Done -or -not $runState.File) { return }
        if ($runState.Paused) { Remove-Item "$($runState.File).pause" -Force -ErrorAction SilentlyContinue; $runState.Paused = $false; $this.Content = 'Пауза'; $ui.RunStatus.Text = 'Виконання відновлено' }
        else { $null = New-Item "$($runState.File).pause" -ItemType File -Force; $runState.Paused = $true; $this.Content = 'Продовжити'; $ui.RunStatus.Text = 'Виконання призупинено' }
    })
    $ui.RunCancel.Add_Click({
        if ($runState.Done) { $ui.RunPanel.Visibility = 'Collapsed'; return }
        $null = New-Item "$($runState.File).cancel" -ItemType File -Force; $this.IsEnabled = $false; $this.Content = 'Зупиняю після кроку…'
    })
    $ui.BtnUndo.Add_Click({
        $folders = @(Get-ChildItem -Path $SearchDirs -Directory -Filter 'Backup_*' -ErrorAction SilentlyContinue |
            Where-Object { Test-Path (Join-Path $_.FullName 'undo.csv') } | Sort-Object Name -Descending)
        if (-not $folders.Count) { (Show-Msg ('Резервних копій для відкату не знайдено.') ('ApexTune')) | Out-Null; return }
        $choice = Show-UndoDialog $win @(Get-RevertableKeys)
        if (-not $choice) { return }
        if ($choice.Mode -eq 'selected') { & $startEmbedded @{ Action = 'revert'; Revert = $choice.Keys }; return }
        $dlg = New-AppDialog 'Повний відкат' 'Виберіть копію, до якої повернутися. Новіші зверху.' 460
        $list = New-Object Windows.Controls.ListBox
        foreach ($f in $folders) { [void]$list.Items.Add(($f.Name -replace '^Backup_(\d{4})(\d\d)(\d\d)_(\d\d)(\d\d)(\d\d).*$', '$3.$2.$1  $4:$5:$6')) }
        $list.SelectedIndex = 0
        [void]$dlg.FindName('Body').Children.Add($list)
        Add-DialogButton $dlg 'Скасувати' '' -Cancel
        Add-DialogButton $dlg 'Відкотити' 'ok' -Primary
        [void]$dlg.ShowDialog()
        if ($dlg.Tag -eq 'ok' -and $list.SelectedIndex -ge 0) { & $startEmbedded @{ Action = 'restore'; Backup = $folders[$list.SelectedIndex].FullName } }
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
        $todo = @()
        if ($sel.Count) { $todo += "застосовано: $($sel.Count)" }
        if ($back.Count) { $todo += "відкочено: $($back.Count)" }
        $msg = "Буде $($todo -join ', '). Нижче видно, що саме."
        if ($script:OtherUser) { $msg += "`n`n⚠ $script:OtherUser" }
        if ($ui.Warn.Text) { $msg += "`n`n$($ui.Warn.Text)" }
        $risky = @($sel | Where-Object { $script:IsLaptop -and $laptopNotes.ContainsKey($_) })
        if ($risky.Count) { $msg += "`n`n⚠ Це ноутбук. Серед вибраного є пункти, не бажані для нього:`n" + (@($risky | ForEach-Object { $k = $_; "• " + $itemByKey[$k].Q }) -join "`n") }
        $win.Cursor = 'Wait'
        try { $plan = @(Get-ChangePlan $sel $apps) + @(Get-RevertPlan $back) } finally { $win.Cursor = $null }
        if (Show-ChangePlan $msg $plan) { $script:GuiSel = $sel; $script:GuiRevert = $back; & $startEmbedded @{ Action = 'apply'; Sel = $sel; Revert = $back; Apps = $apps } }
    })
    if (-not $script:LastCat) { $script:LastCat = 'Огляд' }
    $startPage = [Math]::Max(0, [array]::IndexOf(@($categories | ForEach-Object { $_.T }), $script:LastCat))
    $navs[$startPage].Button.IsChecked = $true
    & $filter
    & $refresh

    # Вікно показується одразу, а стан пунктів перевіряється по одному вже після цього
    $lockNames = 'BtnAuto', 'BtnCat', 'BtnNone', 'BtnHide', 'BtnMore', 'BtnApply', 'BtnUndo', 'Hub', 'BtnInstall', 'BtnUpdateAll', 'AppsPanel', 'InstalledPanel', 'SetupPanel'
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
                    $bulk.On = $true; $boxes[$key].IsChecked = $true; $bulk.On = $false
                    & $showState $key
                }
            } catch { $bulk.On = $false }
            $boxes[$key].IsEnabled = $true
            $ui.WinInfo.Text = "Перевіряю стан системи: $($load.Index) з $($allKeys.Count)"
            return
        }
        $loadTimer.Stop(); $script:Loading = $false
        foreach ($name in $lockNames) { $ui[$name].IsEnabled = $true }
        try { $ui.WinInfo.Text = Get-HeaderInfo } catch { $ui.WinInfo.Text = '' }
        $check = Get-LostTweaks @($applied.Keys | Where-Object { $applied[$_] }) $allKeys
        $script:Lost = $check.Keys; $script:LostUpdated = $check.Updated
        & $showLost
        # поки є що показати, пам'ятаємо попередній стан: нагадування переживе перезапуск
        if (-not $script:Lost.Count) { & $rememberState }
        & $refresh
        & $filter
        & $checkDisks; & $measure
        Start-Background $ReleaseCheck @($AppVersion) {
            param($Result)
            if ($Result.Count) { & $showNotice 'update' "Оновити до $($Result[0].Version)" '#8BE8BD' $Result[0] $startUpdate }
        }
        Start-Background $AccountCheck @() {
            param($Result)
            if (-not $Result.Count) { return }
            $script:OtherUser = "ApexTune працює від імені «$($Result[0].Admin)», а у Windows увійшов «$($Result[0].Desk)». Вигляд, Провідник, приватність, автозавантаження й програми зміняться у профілі «$($Result[0].Admin)». Щоб налаштувати профіль «$($Result[0].Desk)», тимчасово зробіть його адміністратором і запустіть ApexTune знову."
            & $showNotice 'account' "⚠ Інший обліковий запис: $($Result[0].Admin)" '#F0C674' $null { (Show-Msg $script:OtherUser 'Інший обліковий запис' 'OK' 'Warning') | Out-Null }
        }
        $updated = Get-UpdateResult
        if ($updated -eq 'ok') { & $showNotice 'updated' "✓ Оновлено до $AppVersion" '#8BE8BD' $null { $ui.Notices.Children.Remove($this); & $showOverview } }
        elseif ($updated) { (Show-Msg "Оновлення не вдалося: $updated" 'ApexTune' 'OK' 'Warning') | Out-Null }
        if ($script:UpdateInstall) { & $script:UpdateInstall }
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
    $win.Add_Closed({ $loadTimer.Stop(); $searchTimer.Stop(); $runTimer.Stop(); if ($script:SpaceView -and $script:SpaceView.Scan) { $script:SpaceView.Scan.Cancel = $true }; $script:LastCat = $script:GuiCat.T })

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


