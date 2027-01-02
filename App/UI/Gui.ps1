# ---------------------------------------------------------------------
#  Графічне вікно (WPF). Повертає 'apply', 'restore' або 'exit'
# ---------------------------------------------------------------------
function Show-Gui {
    $timer = [Diagnostics.Stopwatch]::StartNew()
    # усі три одразу: PowerShell 5.1 сам не завантажує WindowsBase, а таймер потрібен ще до побудови вікна
    Add-Type -AssemblyName PresentationFramework, PresentationCore, WindowsBase
    Write-Host (Tr 'scanning') -ForegroundColor DarkGray
    # повільні відповіді Windows збираємо, поки будується вікно
    $script:SlowState = $null; $slow = @{ Done = $false; Since = $null }
    $askSlow = { $slow.Done = $false; $slow.Since = $null; Start-Background $SlowCheck @() { param($Result) if (-not $slow.Done) { $slow.Done = $true; if ($Result.Count) { $script:SlowState = $Result[0] } } } }
    # після зміни мови майже все вже перевірено
    if (-not $script:Carry -or @($script:Carry.Again | Where-Object { $_ -in $SlowKeys }).Count) { & $askSlow }
    
    $xaml = @'
<Window xmlns="http://schemas.microsoft.com/winfx/2006/xaml/presentation"
        xmlns:x="http://schemas.microsoft.com/winfx/2006/xaml"
        Title="ApexTune" Width="1180" Height="800" MinWidth="940" MinHeight="620"
        WindowStartupLocation="CenterScreen" Background="%Back%" Foreground="%Text%"
        FontFamily="Segoe UI" FontSize="14" UseLayoutRounding="True" TextOptions.TextFormattingMode="Display">
  <Window.Resources>
<!--THEME-->
    <Style x:Key="Dock" TargetType="RadioButton">
      <Setter Property="FocusVisualStyle" Value="{StaticResource FocusCard}"/>
      <Setter Property="Cursor" Value="Hand"/><Setter Property="Margin" Value="0,0,4,0"/><Setter Property="Width" Value="108"/><Setter Property="Height" Value="52"/>
      <Setter Property="Foreground" Value="%Soft%"/><Setter Property="FontSize" Value="12"/>
      <Setter Property="Template"><Setter.Value>
        <ControlTemplate TargetType="RadioButton">
          <Border x:Name="b" Margin="1" Background="Transparent" CornerRadius="12" BorderThickness="1" BorderBrush="Transparent"><ContentPresenter VerticalAlignment="Center"/></Border>
          <ControlTemplate.Triggers>
            <Trigger Property="IsMouseOver" Value="True"><Setter TargetName="b" Property="Background" Value="%Raised%"/></Trigger>
            <Trigger Property="IsChecked" Value="True"><Setter TargetName="b" Property="Background" Value="%AccentPick%"/><Setter Property="Foreground" Value="%AccentText%"/></Trigger>
          </ControlTemplate.Triggers>
        </ControlTemplate>
      </Setter.Value></Setter>
    </Style>
    <Style x:Key="Tile" TargetType="Button">
      <Setter Property="FocusVisualStyle" Value="{StaticResource FocusCard}"/>
      <Setter Property="Cursor" Value="Hand"/><Setter Property="Foreground" Value="%Text%"/><Setter Property="Margin" Value="0,0,8,8"/><Setter Property="Padding" Value="16,13"/>
      <Setter Property="Template"><Setter.Value>
        <ControlTemplate TargetType="Button">
          <Border x:Name="b" Background="%Card%" BorderBrush="%Line%" BorderThickness="1" CornerRadius="12" Padding="{TemplateBinding Padding}"><ContentPresenter/></Border>
          <ControlTemplate.Triggers>
            <Trigger Property="IsMouseOver" Value="True"><Setter TargetName="b" Property="Background" Value="%CardHover%"/><Setter TargetName="b" Property="BorderBrush" Value="%AccentLine%"/></Trigger>
            <Trigger Property="IsEnabled" Value="False"><Setter TargetName="b" Property="Opacity" Value="0.5"/></Trigger>
          </ControlTemplate.Triggers>
        </ControlTemplate>
      </Setter.Value></Setter>
    </Style>
    <Style TargetType="CheckBox">
      <Setter Property="FocusVisualStyle" Value="{StaticResource FocusCard}"/>
      <Setter Property="Cursor" Value="Hand"/><Setter Property="Margin" Value="0,0,8,8"/><Setter Property="BorderBrush" Value="%Line%"/>
      <Setter Property="Template"><Setter.Value>
        <ControlTemplate TargetType="CheckBox">
          <Border x:Name="card" Background="%Card%" BorderBrush="{TemplateBinding BorderBrush}" BorderThickness="1" CornerRadius="12" Padding="12,10,12,7">
            <Grid>
              <Grid.ColumnDefinitions><ColumnDefinition Width="Auto"/><ColumnDefinition Width="*"/></Grid.ColumnDefinitions>
              <Border x:Name="box" Width="20" Height="20" CornerRadius="6" BorderBrush="%Edge%" BorderThickness="2" Margin="0,1,11,0" VerticalAlignment="Top" Background="Transparent">
                <Path x:Name="tick" Data="M 3,8 L 6.5,11.5 L 13,4.5" Stroke="%OnAccent%" StrokeThickness="2.2" Visibility="Hidden"/>
              </Border>
              <ContentPresenter Grid.Column="1" VerticalAlignment="Top"/>
            </Grid>
          </Border>
          <ControlTemplate.Triggers>
            <Trigger Property="IsMouseOver" Value="True"><Setter TargetName="card" Property="Background" Value="%CardHover%"/><Setter TargetName="card" Property="BorderBrush" Value="%AccentLine%"/><Setter TargetName="box" Property="BorderBrush" Value="%AccentText%"/></Trigger>
            <Trigger Property="IsChecked" Value="True">
              <Setter TargetName="box" Property="Background" Value="%Accent%"/>
              <Setter TargetName="box" Property="BorderBrush" Value="%Accent%"/>
              <Setter TargetName="tick" Property="Visibility" Value="Visible"/>
              <Setter TargetName="card" Property="BorderBrush" Value="%Accent%"/>
              <Setter TargetName="card" Property="Background" Value="%AccentBack%"/>
            </Trigger>
            <Trigger Property="AutomationProperties.ItemStatus" Value="Застосовано">
              <Setter TargetName="box" Property="Background" Value="Transparent"/>
              <Setter TargetName="box" Property="BorderBrush" Value="%Accent%"/>
              <Setter TargetName="tick" Property="Stroke" Value="%Accent%"/>
              <Setter TargetName="card" Property="BorderBrush" Value="{Binding BorderBrush, RelativeSource={RelativeSource TemplatedParent}}"/>
              <Setter TargetName="card" Property="Background" Value="%Card%"/>
            </Trigger>
            <Trigger Property="AutomationProperties.ItemStatus" Value="Буде відкочено">
              <Setter TargetName="card" Property="BorderBrush" Value="%Warn%"/><Setter TargetName="box" Property="BorderBrush" Value="%Warn%"/>
              <Setter TargetName="tick" Property="Data" Value="M 13,12 L 13,9 C 13,6 11,5.5 9,5.5 L 3.5,5.5 M 6,2.5 L 3,5.5 L 6,8.5"/><Setter TargetName="tick" Property="Stroke" Value="%Warn%"/><Setter TargetName="tick" Property="Visibility" Value="Visible"/>
            </Trigger>
            <Trigger Property="IsEnabled" Value="False"><Setter TargetName="card" Property="Opacity" Value="0.55"/></Trigger>
          </ControlTemplate.Triggers>
        </ControlTemplate>
      </Setter.Value></Setter>
    </Style>
    <Style TargetType="Expander">
      <Setter Property="Foreground" Value="%Text%"/><Setter Property="Margin" Value="0,0,0,6"/>
      <Setter Property="Template"><Setter.Value>
        <ControlTemplate TargetType="Expander">
          <Border Background="%Card%" BorderBrush="%Line%" BorderThickness="1" CornerRadius="12">
            <StackPanel>
              <ToggleButton x:Name="head" Cursor="Hand" FocusVisualStyle="{StaticResource FocusCard}" IsChecked="{Binding IsExpanded, Mode=TwoWay, RelativeSource={RelativeSource TemplatedParent}}" Content="{TemplateBinding Header}">
                <ToggleButton.Template>
                  <ControlTemplate TargetType="ToggleButton">
                    <Border x:Name="bar" Background="Transparent" CornerRadius="8" Padding="17,13">
                      <StackPanel Orientation="Horizontal">
                        <TextBlock x:Name="arrow" Text="&#9656;" Width="22" Foreground="%Accent%" FontSize="14"/>
                        <TextBlock Text="{Binding Content, RelativeSource={RelativeSource TemplatedParent}}" Foreground="%Text%" FontSize="14" FontWeight="SemiBold"/>
                        <TextBlock Text="{Binding Tag, RelativeSource={RelativeSource AncestorType=Expander}}" Foreground="%Muted%" FontSize="13" Margin="14,0,0,0" VerticalAlignment="Center"/>
                      </StackPanel>
                    </Border>
                    <ControlTemplate.Triggers>
                      <Trigger Property="IsChecked" Value="True"><Setter TargetName="arrow" Property="Text" Value="&#9662;"/></Trigger>
                      <Trigger Property="IsMouseOver" Value="True"><Setter TargetName="bar" Property="Background" Value="%Raised%"/></Trigger>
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

  <Grid x:Name="Root">
    <Grid.Background>
      <RadialGradientBrush Center="0.5,0.46" GradientOrigin="0.5,0.46" RadiusX="0.66" RadiusY="0.7"><GradientStop Color="%Glow%" Offset="0"/><GradientStop Color="%Back%" Offset="1"/></RadialGradientBrush>
    </Grid.Background>
    <Grid.RowDefinitions><RowDefinition Height="Auto"/><RowDefinition Height="*"/><RowDefinition Height="Auto"/></Grid.RowDefinitions>

    <DockPanel Margin="26,14,26,0" MinHeight="38" LastChildFill="False">
      <StackPanel DockPanel.Dock="Right" Orientation="Horizontal">
        <Button x:Name="BtnReset" Visibility="Collapsed" Background="%WarnBack%" Foreground="%Warn%" FontWeight="SemiBold" Margin="0,0,10,0" ToolTip="Ці налаштування діяли, а тепер ні. Їх можна повернути однією кнопкою"/>
        <Button x:Name="BtnChosen" Visibility="Collapsed" Background="%AccentPick%" Foreground="%AccentText%" FontWeight="SemiBold" Margin="0,0,10,0" ToolTip="Показати в одному списку все, що ви позначили в різних розділах"/>
        <Border x:Name="SearchFrame" Width="250" Background="%Card%" BorderBrush="%Line%" BorderThickness="1" CornerRadius="10">
          <Grid>
            <TextBlock Text="&#xE721;" FontFamily="Segoe MDL2 Assets" FontSize="14" Foreground="%Muted%" Margin="12,0,0,0" VerticalAlignment="Center" IsHitTestVisible="False"/>
            <TextBlock x:Name="Hint" Text="Пошук (Ctrl+F)" Foreground="%Muted%" FontSize="14" Margin="37,0,8,0" VerticalAlignment="Center" IsHitTestVisible="False"/>
            <TextBox x:Name="Search" Background="Transparent" BorderThickness="0" Foreground="%Text%" CaretBrush="%Text%" Padding="34,8,36,8" FontSize="14"/>
            <Button x:Name="BtnWipe" Visibility="Collapsed" Focusable="False" HorizontalAlignment="Right" VerticalAlignment="Center" Background="Transparent" Padding="9" Margin="0,0,3,0" ToolTip="Стерти текст (Esc)">
              <Path Data="M 1,1 L 10,10 M 10,1 L 1,10" Width="11" Height="11" Stroke="%Soft%" StrokeThickness="1.5" StrokeStartLineCap="Round" StrokeEndLineCap="Round"/>
            </Button>
          </Grid>
        </Border>
        <Button x:Name="RunMini" Visibility="Collapsed" Background="%AccentPick%" Foreground="%AccentText%" FontWeight="SemiBold" Margin="10,0,0,0" ToolTip="Відкрити вікно виконання: пункти, час і консоль">
          <StackPanel Orientation="Horizontal"><Ellipse x:Name="RunMiniDot" Width="9" Height="9" Fill="%Accent%" Margin="0,1,8,0" VerticalAlignment="Center"/><TextBlock x:Name="RunMiniText"/></StackPanel>
        </Button>
        <ContentControl x:Name="GearHost" Margin="8,0,0,0" Focusable="False" VerticalAlignment="Center"/>
        <Button x:Name="BtnLang" Background="Transparent" Padding="8,8" Margin="0" VerticalAlignment="Center" ToolTip="Мова · Language">
          <StackPanel Orientation="Horizontal">
            <Path Data="M 8,1 A 7,7 0 1 1 7.99,1 Z M 1,8 L 15,8 M 8,1 C 4,4 4,12 8,15 M 8,1 C 12,4 12,12 8,15" Width="16" Height="16" Stroke="%Accent%" StrokeThickness="1.3" VerticalAlignment="Center"/>
            <TextBlock x:Name="LangCode" FontWeight="SemiBold" Margin="8,0,0,0" VerticalAlignment="Center"/>
          </StackPanel>
        </Button>
        <Popup x:Name="LangPopup" PlacementTarget="{Binding ElementName=BtnLang}" Placement="Bottom" StaysOpen="False" AllowsTransparency="True">
          <Border Background="%Raised%" BorderBrush="%Frame%" BorderThickness="1" CornerRadius="8" Padding="6,6,6,2" Margin="0,4,0,0"><StackPanel x:Name="LangList"/></Border>
        </Popup>
      </StackPanel>
      <Button x:Name="BtnHome" Background="Transparent" Padding="8,4" Margin="-8,0,0,0" VerticalAlignment="Center" ToolTip="Відкрити «Головну»">
        <StackPanel Orientation="Horizontal">
          <Canvas Width="30" Height="30" VerticalAlignment="Center">
            <Path Data="M 4,25 L 15,5 L 26,25" Stroke="%Accent%" StrokeThickness="4" StrokeStartLineCap="Round" StrokeEndLineCap="Round" StrokeLineJoin="Round"/>
            <Path Data="M 11,19 L 19,19" Stroke="%White%" StrokeThickness="3" StrokeStartLineCap="Round" StrokeEndLineCap="Round"/>
          </Canvas>
          <TextBlock Text="ApexTune" FontSize="20" FontWeight="SemiBold" Margin="10,0,0,0" VerticalAlignment="Center"/>
        </StackPanel>
      </Button>
    </DockPanel>

    <Grid Grid.Row="1" Margin="26,12,26,10">
      <Grid.ColumnDefinitions><ColumnDefinition Width="*"/><ColumnDefinition Width="Auto"/></Grid.ColumnDefinitions>
      <DockPanel>
        <DockPanel x:Name="HeadRow" DockPanel.Dock="Top" Margin="0,0,8,10">
          <TextBlock x:Name="PageTitle" DockPanel.Dock="Left" FontSize="24" FontWeight="SemiBold"/>
          <TextBlock x:Name="PageHint" FontSize="13" Foreground="%Muted%" TextTrimming="CharacterEllipsis" VerticalAlignment="Bottom" Margin="14,0,0,4"/>
        </DockPanel>
        <WrapPanel x:Name="MaintTabs" DockPanel.Dock="Top" Margin="0,0,0,4" Visibility="Collapsed">
          <Button x:Name="BtnClean" Content="Очищення" Padding="13,7" ToolTip="Тимчасові файли, кеш і Кошик"/>
          <Button x:Name="BtnDisks" Content="Диски" Padding="13,7" ToolTip="Стан дисків і що займає на них місце"/>
          <Button x:Name="BtnTools" Content="Ремонт і твіки" Padding="13,7" ToolTip="Твіки для дисків, перевірка системних файлів і звіт"/>
          <Button x:Name="BtnSetup" Content="Після інсталяції" Padding="13,7" ToolTip="Драйвери та компоненти для щойно встановленої Windows"/>
        </WrapPanel>
        <WrapPanel x:Name="Toolbar" DockPanel.Dock="Top" Margin="0,0,0,2">
          <Button x:Name="BtnSets" Content="Набори" Padding="12,7" Margin="0,0,6,8" ToolTip="Готові набори твіків: ігровий ПК, ноутбук, слабкий ПК, приватність"/>
          <Button x:Name="BtnAuto" Content="Вибрати радимі" Padding="12,7" Margin="0,0,6,8" ToolTip="Позначити в цьому розділі всі пункти з міткою «Радимо»"/>
          <Button x:Name="BtnCat" Content="Вибрати все" Padding="12,7" Margin="0,0,6,8" ToolTip="Позначити пункти цього розділу, крім ризикованих («Обережно») і тих, що не відкочуються"/>
          <Button x:Name="BtnNone" Content="Зняти вибір" Padding="12,7" Margin="0,0,6,8" ToolTip="Зняти позначки з усіх незастосованих пунктів"/>
          <Button x:Name="BtnFilter" Padding="12,7" Margin="0,0,6,8" Background="Transparent" ToolTip="Показати лише частину пунктів: за ризиком, за перезавантаженням або лише нові"/>
          <Button x:Name="BtnMore" Content="Профіль ▾" Padding="12,7" Margin="0,0,6,8" Background="Transparent" ToolTip="Зберегти або завантажити набір позначених пунктів"/>
          <Button x:Name="BtnUndoPage" Padding="12,7" Margin="0,0,6,8" Background="Transparent" ToolTip="Позначити для відкату все, що ApexTune змінив у цьому розділі"/>
          <Popup x:Name="FilterPopup" PlacementTarget="{Binding ElementName=BtnFilter}" Placement="Bottom" StaysOpen="False" AllowsTransparency="True">
            <Border Background="%Raised%" BorderBrush="%Frame%" BorderThickness="1" CornerRadius="8" Padding="16,12,16,12" MinWidth="250"><StackPanel x:Name="FilterList"/></Border>
          </Popup>
          <Popup x:Name="MorePopup" PlacementTarget="{Binding ElementName=BtnMore}" Placement="Bottom" StaysOpen="False" AllowsTransparency="True">
            <Border Background="%Raised%" BorderBrush="%Frame%" BorderThickness="1" CornerRadius="8" Padding="6">
              <StackPanel MinWidth="180">
                <Button x:Name="BtnSaveProfile" Content="Зберегти профіль" HorizontalContentAlignment="Left" Padding="12,8" Margin="0,0,0,2"/>
                <Button x:Name="BtnLoadProfile" Content="Завантажити профіль" HorizontalContentAlignment="Left" Padding="12,8" Margin="0"/>
              </StackPanel>
            </Border>
          </Popup>
        </WrapPanel>
        <WrapPanel x:Name="Jump" DockPanel.Dock="Top" Margin="0,0,0,0" Visibility="Collapsed"/>
        <WrapPanel x:Name="AppTabs" DockPanel.Dock="Top" Margin="0,0,0,4" Visibility="Collapsed">
          <Button x:Name="BtnCatalog" Content="Каталог" Padding="13,7"/>
          <Button x:Name="BtnInstalled" Content="Встановлені" Padding="13,7" ToolTip="Усі програми на ПК та їх видалення"/>
          <Button x:Name="BtnStartup" Content="Автозавантаження" Padding="13,7" ToolTip="Що запускається разом із Windows"/>
        </WrapPanel>
        <Border x:Name="ActionBar" DockPanel.Dock="Bottom" Padding="0,10,8,0">
          <DockPanel MinHeight="38" LastChildFill="False">
            <Button x:Name="BtnInstall" DockPanel.Dock="Right" Visibility="Collapsed" Background="%Accent%" Foreground="%OnAccent%" FontWeight="SemiBold" Padding="30,10" Margin="0"/>
            <Button x:Name="BtnAppsClear" DockPanel.Dock="Right" Visibility="Collapsed" Content="Зняти вибір" Margin="0,0,10,0"/>
            <Button x:Name="BtnUninstall" DockPanel.Dock="Right" Visibility="Collapsed" Background="%BadButton%" FontWeight="SemiBold" Padding="30,10" Margin="0"/>
            <Button x:Name="BtnUninstallNone" DockPanel.Dock="Right" Visibility="Collapsed" Content="Зняти вибір" Margin="0,0,10,0"/>
            <Button x:Name="BtnUpdateAll" DockPanel.Dock="Left" Visibility="Collapsed" Content="Оновити всі програми" Margin="0"/>
          </DockPanel>
        </Border>
        <ScrollViewer x:Name="Scroll" VerticalScrollBarVisibility="Visible" Focusable="False">
          <StackPanel x:Name="Pages" Margin="0,0,10,8">
            <StackPanel x:Name="OverviewPanel" Visibility="Collapsed">
              <Grid x:Name="Home" MaxWidth="1240">
                <Grid.ColumnDefinitions><ColumnDefinition Width="Auto"/><ColumnDefinition Width="*"/><ColumnDefinition Width="Auto"/></Grid.ColumnDefinitions>
                <StackPanel Width="284" VerticalAlignment="Center">
                  <StackPanel x:Name="HomeCats"/>
                  <StackPanel x:Name="Pulse"/>
                </StackPanel>
                <StackPanel Grid.Column="1" HorizontalAlignment="Center" VerticalAlignment="Center" Width="280">
                  <!--DIAL:Base-->
                  <Button x:Name="BtnBase" Background="%Accent%" Foreground="%OnAccent%" FontWeight="SemiBold" FontSize="14" Padding="26,12" Margin="0,2,0,0" HorizontalAlignment="Center"/>
                  <TextBlock x:Name="BaseText" FontSize="13" Foreground="%Muted%" TextWrapping="Wrap" TextAlignment="Center" Margin="0,10,0,0" MinHeight="54"/>
                  <Button x:Name="BtnSetsHome" Content="Готові набори" Padding="18,8" Margin="0,4,0,0" HorizontalAlignment="Center" ToolTip="Ігровий ПК, ноутбук, слабкий ПК, приватність: позначити відповідні твіки одним натисканням"/>
                  <TextBlock x:Name="CheckText" FontSize="13" Foreground="%Soft%" TextWrapping="Wrap" TextAlignment="Center" Margin="0,6,0,0" Visibility="Hidden"/>
                  <Button x:Name="BtnCheck" Content="Перевірити ще раз" Background="Transparent" Foreground="%AccentText%" FontSize="13" Padding="12,6" Margin="0,2,0,0" HorizontalAlignment="Center" Visibility="Hidden" ToolTip="Прочитати стан усіх пунктів у Windows заново"/>
                </StackPanel>
                <StackPanel x:Name="Tiles" Grid.Column="2" Width="284" VerticalAlignment="Center"/>
              </Grid>
              <TextBlock x:Name="NoteHead" Text="Зверніть увагу" FontSize="14" FontWeight="SemiBold" Foreground="%Soft%" Margin="4,12,0,8" Visibility="Collapsed"/>
              <Border x:Name="LostBox" Visibility="Collapsed" Background="%Card%" BorderBrush="%WarnLine%" BorderThickness="1" CornerRadius="12" Padding="14,12,14,6" Margin="0,0,0,6">
                <StackPanel>
                  <TextBlock x:Name="LostTitle" FontSize="14" FontWeight="SemiBold" TextWrapping="Wrap"/>
                  <TextBlock x:Name="LostList" FontSize="13" Foreground="%Soft%" TextWrapping="Wrap" LineHeight="19" Margin="0,5,0,10"/>
                  <WrapPanel>
                    <Button x:Name="BtnLost" Content="Повернути" Background="%Accent%" Foreground="%OnAccent%"/>
                    <Button x:Name="BtnLostPick" Content="Вибрати…" ToolTip="Переглянути список і зняти позначки з того, що повертати не треба"/>
                    <Button x:Name="BtnLostKeep" Content="Залишити як є" ToolTip="Більше не нагадувати про ці пункти"/>
                  </WrapPanel>
                </StackPanel>
              </Border>
              <StackPanel x:Name="Notices"/>
            </StackPanel>
            <StackPanel x:Name="SetupPanel" Visibility="Collapsed"/>
            <StackPanel x:Name="AppsPanel" Visibility="Collapsed"/>
            <StackPanel x:Name="InstalledPanel" Visibility="Collapsed"/>
            <StackPanel x:Name="StartupPanel" Visibility="Collapsed"/>
            <StackPanel x:Name="HelpPanel" Visibility="Collapsed"/>
            <StackPanel x:Name="DiskPage" Visibility="Collapsed">
              <Border Background="%Card%" BorderBrush="%Line%" BorderThickness="1" CornerRadius="12" Padding="16,10,16,14" Margin="0,0,0,18"><StackPanel x:Name="DiskPanel"/></Border>
              <StackPanel x:Name="SpacePanel"/>
            </StackPanel>
            <StackPanel x:Name="Hub" Visibility="Collapsed">
              <Expander Header="Історія змін" IsExpanded="True">
                <StackPanel>
                  <TextBlock Text="Кожне застосування записано окремо. Перегляньте, що було і що є зараз, та поверніть окремі пункти, один запуск або все до вибраної дати." Foreground="%Muted%" FontSize="13" TextWrapping="Wrap" Margin="0,0,0,12"/>
                  <Button x:Name="BtnUndo" Content="Відкрити історію змін" HorizontalAlignment="Left" Margin="0"/>
                </StackPanel>
              </Expander>
              <Expander x:Name="BackupBox" Header="Резервні копії"><StackPanel x:Name="BackupPanel"/></Expander>
              <Expander x:Name="HistoryBox" Header="Журнали роботи">
                <Grid Height="420">
                  <Grid.ColumnDefinitions><ColumnDefinition Width="280"/><ColumnDefinition Width="*"/></Grid.ColumnDefinitions>
                  <DockPanel Margin="0,0,12,0">
                    <Button x:Name="BtnLogs" DockPanel.Dock="Bottom" Content="Відкрити папку журналів" Margin="0,8,0,0"/>
                    <ListBox x:Name="HistoryList"/>
                  </DockPanel>
                  <Border Grid.Column="1" Background="%Deep%" CornerRadius="8" Padding="10">
                    <TextBox x:Name="HistoryText" IsReadOnly="True" TextWrapping="Wrap" AcceptsReturn="True" VerticalScrollBarVisibility="Auto" Background="Transparent" BorderThickness="0" Foreground="%Soft%" FontFamily="Consolas" FontSize="12"/>
                  </Border>
                </Grid>
              </Expander>
              <Expander x:Name="SystemBox" Header="Про компʼютер"><TextBlock x:Name="SystemText" Text="Збираю відомості…" TextWrapping="Wrap" LineHeight="22" FontSize="14" Foreground="%Soft%"/></Expander>
              <Button x:Name="BtnReport" Content="Повідомити про помилку…" HorizontalAlignment="Left" Margin="0,8,0,0" ToolTip="Зібрати журнали й версії в один файл без особистих даних"/>
              <TextBlock x:Name="AboutText" Foreground="%Muted%" FontSize="13" Margin="4,8,0,0"/>
            </StackPanel>
            <StackPanel x:Name="CleanPanel" Visibility="Collapsed"/>
            <StackPanel x:Name="FoundPanel" Visibility="Collapsed"/>
            <StackPanel x:Name="Sections"/>
            <StackPanel x:Name="UacPanel" Visibility="Collapsed" Margin="0,18,0,0"/>
            <TextBlock x:Name="Empty" Text="Нічого не знайдено" Foreground="%Muted%" Visibility="Collapsed"/>
          </StackPanel>
        </ScrollViewer>
      </DockPanel>

      <Border x:Name="InfoPanel" Grid.Column="1" Width="318" Margin="14,0,0,0" Background="%Card%" BorderBrush="%Line%" BorderThickness="1" CornerRadius="16" Padding="16,16,10,16">
        <DockPanel>
          <Border DockPanel.Dock="Bottom" BorderBrush="%Line%" BorderThickness="0,1,0,0" Margin="0,10,6,0" Padding="0,11,0,0">
            <StackPanel>
              <DockPanel Margin="0,0,0,8">
                <Button x:Name="BtnPicked" DockPanel.Dock="Right" Background="Transparent" Padding="9,6" Margin="8,0,-6,0" VerticalAlignment="Center" ToolTip="Показати в одному списку все, що ви позначили в різних розділах"/>
                <StackPanel>
                  <TextBlock x:Name="PickTitle" FontSize="14" FontWeight="SemiBold"/>
                  <TextBlock x:Name="PickText" FontSize="12" Foreground="%Muted%" TextWrapping="Wrap" MinHeight="16"/>
                </StackPanel>
              </DockPanel>
              <TextBlock x:Name="Warn" Foreground="%Warn%" FontSize="12" TextWrapping="Wrap" TextTrimming="CharacterEllipsis" MaxHeight="48" Margin="0,0,0,8"/>
              <Button x:Name="BtnApply" Background="%Accent%" Foreground="%OnAccent%" FontWeight="SemiBold" FontSize="14" Padding="10,11" Margin="0"/>
            </StackPanel>
          </Border>
          <ScrollViewer x:Name="InfoScroll" VerticalScrollBarVisibility="Auto" Focusable="False">
            <StackPanel x:Name="InfoBox" Margin="0,0,8,0">
              <TextBlock x:Name="InfoTitle" FontSize="16" FontWeight="SemiBold" TextWrapping="Wrap" Margin="0,0,0,7"/>
              <WrapPanel x:Name="InfoMarks" Margin="0,0,0,4"/>
              <StackPanel x:Name="InfoPick" Margin="0,4,0,4"><TextBlock Text="Варіант" FontSize="13" Foreground="%Muted%" Margin="0,0,0,5"/><WrapPanel x:Name="InfoPicks"/></StackPanel>
              <StackPanel x:Name="InfoRows"/>
              <Button x:Name="InfoMore" Content="Що саме змінює у Windows" HorizontalAlignment="Left" Margin="0,4,0,0" ToolTip="Подробиці: що саме змінює цей твік"/>
            </StackPanel>
          </ScrollViewer>
        </DockPanel>
      </Border>
    </Grid>

    <Border Grid.Row="2" HorizontalAlignment="Center" Margin="0,0,0,12" Padding="4,4,0,4" Background="%Card%" BorderBrush="%Line%" BorderThickness="1" CornerRadius="16"><StackPanel x:Name="Nav" Orientation="Horizontal"/></Border>

    <Border x:Name="RunPanel" Grid.RowSpan="3" Background="#CC030605" Visibility="Collapsed">
      <Border MaxWidth="860" Margin="26,16" Padding="22,18,22,18" VerticalAlignment="Center" Background="%Card%" BorderBrush="%Frame%" BorderThickness="1" CornerRadius="16">
        <DockPanel>
          <DockPanel DockPanel.Dock="Bottom" LastChildFill="False">
            <Button x:Name="RunLog" Content="Показати консоль" Margin="0,0,8,0"/>
            <Button x:Name="RunCopy" Content="Копіювати" Background="Transparent" Margin="0,0,8,0" Visibility="Collapsed" ToolTip="Скопіювати весь текст консолі"/>
            <Button x:Name="RunCancel" DockPanel.Dock="Right" Content="Зупинити" Margin="8,0,0,0" Background="%BadButton%"/>
            <Button x:Name="RunPause" DockPanel.Dock="Right" Content="Пауза" Margin="8,0,0,0"/>
            <Button x:Name="RunReport" DockPanel.Dock="Right" Content="Повідомити про помилку" Margin="8,0,0,0" Background="Transparent" Visibility="Collapsed"/>
          </DockPanel>
          <Border DockPanel.Dock="Bottom" x:Name="RunConsoleBox" Background="%Deep%" BorderBrush="%Line%" BorderThickness="1" CornerRadius="12" Padding="8,6" Margin="0,0,0,12" Visibility="Collapsed">
            <RichTextBox x:Name="RunConsole" Height="150" IsReadOnly="True" Background="Transparent" BorderThickness="0" Foreground="%Muted%" FontFamily="Consolas" FontSize="12" Padding="0" VerticalScrollBarVisibility="Auto" HorizontalScrollBarVisibility="Disabled"><FlowDocument PagePadding="4"/></RichTextBox>
          </Border>
          <TextBlock x:Name="RunWait" DockPanel.Dock="Bottom" FontSize="13" Foreground="%Warn%" TextWrapping="Wrap" MinHeight="18" Margin="0,0,0,10" Visibility="Hidden"/>
          <Grid Margin="0,0,0,10">
            <Grid.ColumnDefinitions><ColumnDefinition Width="Auto"/><ColumnDefinition Width="*"/></Grid.ColumnDefinitions>
            <StackPanel Margin="0,0,26,0" VerticalAlignment="Top">
              <!--DIAL:Run-->
              <TextBlock x:Name="RunLeft" Width="250" MinHeight="36" FontSize="13" Foreground="%Soft%" TextWrapping="Wrap" TextAlignment="Center"/>
            </StackPanel>
            <DockPanel Grid.Column="1">
              <DockPanel DockPanel.Dock="Top" MinHeight="50">
                <Button x:Name="RunHide" DockPanel.Dock="Right" Content="—  Згорнути" Background="Transparent" Margin="10,0,-8,0" VerticalAlignment="Top" ToolTip="Сховати це вікно. Робота триватиме, а повернути його можна зеленою кнопкою вгорі"/>
                <StackPanel>
                  <TextBlock x:Name="RunHead" Text="Зараз виконується" FontSize="13" Foreground="%Muted%"/>
                  <TextBlock x:Name="RunStep" FontSize="16" FontWeight="SemiBold" TextWrapping="Wrap" TextTrimming="CharacterEllipsis" MaxHeight="44"/>
                </StackPanel>
              </DockPanel>
              <Border DockPanel.Dock="Top" BorderBrush="%Line%" BorderThickness="1" CornerRadius="12" Margin="0,8,0,10">
                <Grid>
                  <Grid.ColumnDefinitions><ColumnDefinition Width="*"/><ColumnDefinition Width="1.25*"/><ColumnDefinition Width="*"/></Grid.ColumnDefinitions>
                  <StackPanel Margin="15,8,8,9"><TextBlock Text="Цей пункт триває" FontSize="13" Foreground="%Muted%"/><TextBlock x:Name="RunTime" Text="0:00" FontSize="20" FontWeight="SemiBold"/></StackPanel>
                  <Border Grid.Column="1" BorderBrush="%Line%" BorderThickness="1,0,1,0" Padding="15,8,8,9">
                    <StackPanel>
                      <StackPanel Orientation="Horizontal"><Ellipse x:Name="RunDot" Width="9" Height="9" Fill="%Accent%" Margin="0,2,8,0" VerticalAlignment="Center"/><TextBlock Text="Остання активність" FontSize="13" Foreground="%Muted%"/></StackPanel>
                      <TextBlock x:Name="RunSeen" Text="щойно" FontSize="20" FontWeight="SemiBold"/>
                    </StackPanel>
                  </Border>
                  <StackPanel Grid.Column="2" Margin="15,8,8,9"><TextBlock Text="Усього" FontSize="13" Foreground="%Muted%"/><TextBlock x:Name="RunAll" Text="0:00" FontSize="20" FontWeight="SemiBold"/></StackPanel>
                </Grid>
              </Border>
              <TextBlock x:Name="RunStatus" DockPanel.Dock="Bottom" FontSize="13" Foreground="%Muted%" TextTrimming="CharacterEllipsis" Margin="12,6,0,0" MinHeight="18"/>
              <TextBlock x:Name="RunStats" DockPanel.Dock="Bottom" FontSize="13" Foreground="%Warn%" Margin="12,6,0,0" Visibility="Collapsed"/>
              <ScrollViewer x:Name="RunScroll" Height="136" VerticalScrollBarVisibility="Auto" Focusable="False"><StackPanel x:Name="RunList"/></ScrollViewer>
            </DockPanel>
          </Grid>
        </DockPanel>
      </Border>
    </Border>
  </Grid>
</Window>
'@
    foreach ($n in 'Base', 'Run') { $xaml = $xaml.Replace("<!--DIAL:$n-->", (Get-DialXaml $n)) }
    $win = New-ThemedWindow $xaml
    $win.Title = "ApexTune $(Get-ShownVersion $AppVersion)"
    $global:ApexTuneMainWindow = $win
    $brush = New-Object Windows.Media.BrushConverter
    $ui = @{}
    foreach ($n in 'BtnReset', 'BtnSets', 'BtnSetsHome', 'BtnLostPick', 'Jump', 'FoundPanel', 'BtnClean', 'Pages', 'Pulse', 'NoteHead', 'BtnWipe', 'BtnHome', 'BtnLang', 'LangPopup', 'LangList', 'BtnUndoPage', 'OverviewPanel', 'BtnBase', 'BaseText', 'Tiles', 'BtnPicked', 'BtnUninstall', 'BtnUninstallNone', 'Notices', 'AppTabs', 'BtnCatalog', 'BtnInstalled', 'InstalledPanel', 'LostBox', 'LostTitle', 'LostList', 'BtnLost', 'BtnLostKeep', 'DiskPage', 'DiskPanel', 'SpacePanel', 'BtnReport', 'RunReport', 'BtnInstall', 'BtnAppsClear', 'BtnUpdateAll', 'ActionBar', 'PageHint', 'BtnMore', 'MorePopup', 'GearHost', 'CleanPanel', 'BtnFilter', 'FilterPopup', 'FilterList', 'BtnStartup', 'MaintTabs', 'BtnTools', 'BtnDisks', 'Nav', 'Hint', 'Search', 'BtnAuto', 'BtnCat', 'Toolbar', 'Hub', 'UacPanel', 'SetupPanel', 'AppsPanel', 'StartupPanel', 'HelpPanel', 'BackupBox', 'HistoryBox', 'SystemBox', 'SystemText', 'AboutText', 'BtnLogs', 'BackupPanel', 'BtnSaveProfile', 'BtnLoadProfile', 'BtnNone', 'PageTitle', 'Scroll', 'Sections', 'Empty', 'BtnUndo', 'BtnApply', 'Warn', 'RunPanel', 'RunStep', 'RunStatus', 'RunWait', 'RunConsole', 'RunPause', 'RunCancel', 'RunStats', 'RunLog', 'HistoryList', 'HistoryText', 'HeadRow', 'Home', 'HomeCats', 'BaseArc', 'BaseNow', 'BaseTotal', 'BaseCap', 'RunArc', 'RunNow', 'RunTotal', 'RunCap', 'BtnChosen', 'SearchFrame', 'RunMini', 'RunMiniDot', 'RunMiniText', 'LangCode', 'BtnSetup', 'InfoPanel', 'InfoScroll', 'InfoBox', 'InfoTitle', 'InfoMarks', 'InfoPick', 'InfoPicks', 'InfoRows', 'InfoMore', 'PickTitle', 'PickText', 'RunConsoleBox', 'RunCopy', 'RunHide', 'RunHead', 'RunTime', 'RunDot', 'RunSeen', 'RunAll', 'RunScroll', 'RunList', 'RunLeft', 'CheckText', 'BtnCheck') {
        $ui[$n] = $win.FindName($n)
    }
    
    $categories = @(
        @{ T = 'Ігри та швидкодія'; S = 'Ігри'; Meter = $true; H = 'Ігри, живлення та фонові процеси'; I = 0xE7FC; K = 'GM_MODE', 'GM_HAGS', 'GM_WINDOW', 'GAMEDVR', 'GAMEBAR', 'MOUSEACCEL', 'ES_RESP', 'ES_MEMCOMP', 'FASTBOOT', 'HIBER', 'POWERPLAN', 'PW_WAKE', 'BG', 'EDGE', 'SERV', 'SERV_GEO', 'INDEX', 'FAST' },
        @{ T = 'Система'; Meter = $true; H = 'Вигляд, Провідник, оновлення та захист'; I = 0xE771; K = 'VISUAL', 'VS_DARK', 'VS_GLASS', 'STARTCLEAN', 'UI_ADS', 'UI_WIDGETS', 'UI_COPILOT', 'UI_FINISH', 'UI_LOCK', 'CTX', 'TB_LEFT', 'TB_SEARCH', 'TB_VIEW', 'TB_TRAY', 'TB_BATTERY', 'QL_ENDTASK', 'QL_NUMLOCK', 'CB_HISTORY', 'SND_DUCK', 'SND_BOOT', 'XT_DELAY', 'XT_STICKY', 'XT_DRAG', 'XT_HOVER', 'EX_HIDDEN', 'EX_EXT', 'EX_THISPC', 'EX_GALLERY', 'FOLDERS', 'RECENT', 'NOUPDATE', 'DRV', 'MAINT', 'UPDATEOFF', 'DV_BITLOCKER', 'DV_WPBT', 'DV_META', 'DV_VENDOR', 'DV_LONGPATH', 'COREISO', 'APPS', 'AP_ARCHIVE', 'AP_PHOTO', 'BR_CLEAN', 'EDGEOFF', 'ONEDRIVE' },
        @{ T = 'Приватність'; Meter = $true; H = 'Телеметрія, реклама, ШІ та мережа'; I = 0xE72E; K = 'PR_ADID', 'PR_HISTORY', 'PR_TELEMETRY', 'PR_CEIP', 'PR_RECALL', 'PR_INK', 'PR_SPEECH', 'PR_SYNC', 'TM_FIREFOX', 'TM_BRAVE', 'TM_VSCODE', 'TM_OFFICE', 'TM_NVIDIA', 'TM_AMD', 'AI_CLICK', 'AI_NOTEPAD', 'AI_PAINT', 'AI_EDGE', 'AI_PAGE', 'AI_CORE', 'DF_SAMPLES', 'DF_CLOUD', 'BINGSEARCH', 'PHONE', 'HD_RDP', 'HD_ASSIST', 'HD_SMB1', 'HD_FIREWALL', 'DELIVERY', 'DNSFLUSH', 'NETTEST' },
        @{ T = 'Інструменти'; Tabs = 'maint'; H = 'Очищення, диски, ремонт і нова Windows'; I = 0xE90F; K = 'CL_SENSE', 'TRIM', 'RSTORAGE', 'FS', 'ES_MPO', 'DV_BSOD', 'SYSREPAIR', 'PCREPORT' },
        @{ T = 'Програми'; H = 'Встановлення, видалення та автозавантаження програм'; I = 0xE896; K = @(); Page = 'apps' },
        @{ T = 'Щось не працює?'; S = 'Проблеми'; H = 'Знайти твік, який міг це спричинити, і полагодити Windows Update'; I = 0xE897; K = @(); Page = 'help' },
        @{ T = 'Налаштування'; H = 'Історія змін, резервні копії, журнали та відомості про ПК'; I = 0xE713; K = @(); Page = 'settings' }
    )
    $categories += @{ T = 'Головна'; H = 'Стан ПК і найпотрібніші дії'; I = 0xE80F; K = @(); Page = 'overview' }
    # порядок у нижньому меню; «Налаштування» окремо: шестерня вгорі. S: коротка назва для меню
    $categories = @(foreach ($t in 'Головна', 'Ігри та швидкодія', 'Система', 'Приватність', 'Інструменти', 'Програми', 'Щось не працює?', 'Налаштування') { $categories | Where-Object { $_.T -eq $t } })
    foreach ($c in $categories) { if (-not $c.S) { $c.S = $c.T } }
    # твіки для програм, яких на ПК немає, не показуємо. Якщо програму видалили вже після твіку, картка лишається, щоб його можна було повернути
    $script:RunCache = @{ '' = $null }   # записи історії, які вже прочитано
    $script:Revertable = @(Get-RevertableKeys)
    $absent = @(Get-AbsentApps | Where-Object { $_ -notin $script:Revertable })
    foreach ($c in $categories) { if ($absent.Count -and $c.K.Count) { $c.K = @($c.K | Where-Object { $_ -notin $absent }) } }
    $allKeys = @($categories | ForEach-Object { $_.K })

    # кожен колір створюємо один раз: карток багато, а кольорів мало
    $inks = @{}
    function Get-Ink([string]$Color) {
        if (-not $inks[$Color]) { $b = $brush.ConvertFromString($Color); if ($b.CanFreeze) { $b.Freeze() }; $inks[$Color] = $b }
        return $inks[$Color]
    }
    $glyphs = New-Object Windows.Media.FontFamily('Segoe MDL2 Assets')
    # порожній колір: той, що в кнопки навколо
    function New-Text([string]$Text, [string]$Color, [double]$Size = 14) {
        $t = New-Object Windows.Controls.TextBlock
        $t.Text = $Text; $t.FontSize = $Size; $t.TextWrapping = 'Wrap'
        if ($Color) { $t.Foreground = Get-Ink $Color }
        return $t
    }
    function New-Icon([int]$Code, [string]$Color, [double]$Size = 16) {
        $t = New-Text ([string][char]$Code) $Color $Size
        $t.FontFamily = $glyphs
        return $t
    }
    # мітка на картці та в підказці
    function New-Pill([string]$Text, [string]$Color, [string]$Back, [string]$Tip = '') {
        $p = New-Object Windows.Controls.Border
        $p.Background = Get-Ink $Back; $p.CornerRadius = '6'; $p.Padding = '7,1'; $p.Margin = '0,0,5,4'; $p.VerticalAlignment = 'Center'
        $p.Child = New-Text $Text $Color 12
        if ($Tip) { $p.ToolTip = $Tip }
        return $p
    }

    # секції всередині категорій; кожна згортається
    $sections = @(
        @{ T = 'Ігрові функції Windows'; J = 'Ігрові функції'; K = 'GM_MODE', 'GM_HAGS', 'GM_WINDOW', 'GAMEDVR', 'GAMEBAR', 'MOUSEACCEL' },
        @{ T = 'Тонке налаштування затримок'; J = 'Затримки'; K = 'ES_RESP', 'ES_MEMCOMP' },
        @{ T = 'Живлення та запуск'; J = 'Живлення'; K = 'FASTBOOT', 'HIBER', 'POWERPLAN', 'PW_WAKE' },
        @{ T = 'Фонові процеси та служби'; J = 'Фонові процеси'; K = 'BG', 'EDGE', 'SERV', 'SERV_GEO', 'INDEX' },
        @{ T = 'Відгук системи'; J = 'Відгук'; K = 'FAST' },
        @{ T = 'Зовнішній вигляд і Пуск'; J = 'Вигляд'; K = 'VISUAL', 'VS_DARK', 'VS_GLASS', 'STARTCLEAN', 'UI_ADS', 'UI_WIDGETS', 'UI_COPILOT', 'UI_FINISH', 'UI_LOCK', 'CTX' },
        @{ T = 'Панель завдань'; K = 'TB_LEFT', 'TB_SEARCH', 'TB_VIEW', 'TB_TRAY', 'TB_BATTERY' },
        @{ T = 'Провідник'; K = 'EX_HIDDEN', 'EX_EXT', 'EX_THISPC', 'EX_GALLERY', 'FOLDERS', 'RECENT' },
        @{ T = 'Щоденні зручності'; J = 'Зручності'; K = 'QL_ENDTASK', 'QL_NUMLOCK', 'CB_HISTORY', 'SND_DUCK', 'SND_BOOT', 'XT_DELAY', 'XT_STICKY', 'XT_DRAG', 'XT_HOVER' },
        @{ T = 'Оновлення та драйвери'; J = 'Оновлення'; K = 'NOUPDATE', 'DRV', 'MAINT', 'UPDATEOFF' },
        @{ T = 'Пристрій і захист ядра'; J = 'Захист'; K = 'DV_BITLOCKER', 'DV_WPBT', 'DV_META', 'DV_VENDOR', 'DV_LONGPATH', 'COREISO' },
        @{ T = 'Телеметрія та реклама'; J = 'Телеметрія'; K = 'PR_ADID', 'PR_HISTORY', 'PR_TELEMETRY', 'PR_CEIP', 'PR_RECALL', 'BINGSEARCH' },
        @{ T = 'Телеметрія встановлених програм'; J = 'Дані програм'; K = 'TM_FIREFOX', 'TM_BRAVE', 'TM_VSCODE', 'TM_OFFICE', 'TM_NVIDIA', 'TM_AMD' },
        @{ T = 'Введення, голос і синхронізація'; J = 'Введення'; K = 'PR_INK', 'PR_SPEECH', 'PR_SYNC', 'PHONE' },
        @{ T = 'Функції ШІ'; J = 'ШІ'; K = 'AI_CLICK', 'AI_NOTEPAD', 'AI_PAINT', 'AI_EDGE', 'AI_PAGE', 'AI_CORE' },
        @{ T = 'Дані Microsoft Defender'; J = 'Defender'; K = 'DF_SAMPLES', 'DF_CLOUD' },
        @{ T = 'Захист підключень'; J = 'Підключення'; K = 'HD_RDP', 'HD_ASSIST', 'HD_SMB1', 'HD_FIREWALL' },
        @{ T = 'Мережа'; K = 'DELIVERY', 'DNSFLUSH', 'NETTEST' },
        @{ T = 'Диски та сховище'; K = 'CL_SENSE', 'TRIM', 'RSTORAGE', 'FS' },
        @{ T = 'Виправлення проблем'; K = 'ES_MPO', 'DV_BSOD' },
        @{ T = 'Відновлення та звіти'; K = 'SYSREPAIR', 'PCREPORT' },
        @{ T = 'Вбудовані програми та браузери'; J = 'Програми'; K = 'APPS', 'AP_ARCHIVE', 'AP_PHOTO', 'BR_CLEAN', 'EDGEOFF', 'ONEDRIVE' }
    )
    $sections = @(foreach ($sec in $sections) { $sec.K = @($sec.K | Where-Object { $_ -notin $absent }); if ($sec.K.Count) { $sec } })
    if (-not $script:Folded) { $script:Folded = @{} }
    $grids = @{}
    foreach ($sec in $sections) {
        $sec.Row = New-Object Windows.Controls.DockPanel; $sec.Row.Margin = '0,8,8,4'; $sec.Row.LastChildFill = $false
        $sec.Head = New-Object Windows.Controls.Button
        $sec.Head.Margin = '0'; $sec.Head.Padding = '4,3'; $sec.Head.Foreground = Get-Ink $Theme.Soft; $sec.Head.FontWeight = 'SemiBold'; $sec.Head.Background = Get-Ink 'Transparent'; $sec.Head.Tag = $sec.T
        $sec.Head.Add_Click({ $script:Folded[$this.Tag] = -not $script:Folded[$this.Tag]; & $showSections })
        $sec.Pick = New-Object Windows.Controls.Button
        $sec.Pick.Margin = '0'; $sec.Pick.Padding = '8,3'; $sec.Pick.Foreground = Get-Ink $Theme.AccentText; $sec.Pick.Background = Get-Ink 'Transparent'; $sec.Pick.FontSize = 12; $sec.Pick.Tag = $sec
        $sec.Pick.ToolTip = 'Крім пунктів «Обережно» і тих, що не відкочуються: їх позначайте окремо'
        $sec.Pick.Add_Click({ & $pickGroup $this.Tag })
        [Windows.Controls.DockPanel]::SetDock($sec.Pick, 'Right')
        [void]$sec.Row.Children.Add($sec.Pick); [void]$sec.Row.Children.Add($sec.Head)
        $sec.Grid = New-Object Windows.Controls.WrapPanel; $sec.Grid.Margin = '0,0,-8,0'
        foreach ($k in $sec.K) { $grids[$k] = $sec.Grid }
        [void]$ui.Sections.Children.Add($sec.Row)
        [void]$ui.Sections.Children.Add($sec.Grid)
    }
    # картки у два стовпці, на вузькому вікні в один
    $win.Resources['CardW'] = [double]380
    $fit = {
        $w = $ui.Pages.ActualWidth
        if ($w -lt 100) { return }
        $w = if ($w -ge 520) { [Math]::Floor(($w + 8) / 2) - 8 } else { $w }
        if ($win.Resources['CardW'] -ne $w) { $win.Resources['CardW'] = [double]$w }
    }
    $ui.Pages.Add_SizeChanged({ & $fit })
    $win.Add_SizeChanged({ $ui.InfoPanel.Width = if ($win.ActualWidth -lt 1060) { 290 } else { 318 } })
    # головна сторінка посередині; повідомлення з'являються під нею, тому нічого не зсувається
    $center = { if ($ui.Home.ActualHeight) { $ui.Home.Margin = [Windows.Thickness]::new(0, [Math]::Max(0, [Math]::Floor(($ui.Scroll.ActualHeight - 8 - $ui.Home.ActualHeight) / 2)), 0, 0) } }
    $ui.Scroll.Add_SizeChanged({ & $center }); $ui.Home.Add_SizeChanged({ & $center })
    # швидкі переходи до груп: рядок над довгими розділами
    $jumpTo = {
        param($Element)
        $ui.Scroll.UpdateLayout()
        $ui.Scroll.ScrollToVerticalOffset($Element.TranslatePoint((New-Object Windows.Point(0, 0)), $ui.Pages).Y)
    }
    $newJump = {
        param([string]$Text, [string]$Full, $Tag, [scriptblock]$Go)
        $b = New-Object Windows.Controls.Button
        $b.Content = $Text; $b.FontSize = 12; $b.Padding = '10,4'; $b.Margin = '0,0,6,6'; $b.Background = $brush.ConvertFromString($Theme.Card); $b.Foreground = $brush.ConvertFromString($Theme.Soft); $b.Tag = $Tag
        [Windows.Automation.AutomationProperties]::SetName($b, "Перейти до групи: $Full")
        $b.Add_Click($Go); [void]$ui.Jump.Children.Add($b)
        $b
    }
    foreach ($sec in $sections) {
        $sec.Chip = & $newJump $(if ($sec.J) { $sec.J } else { $sec.T }) $sec.T $sec { if ($script:Folded[$this.Tag.T]) { $script:Folded[$this.Tag.T] = $false; & $showSections }; & $jumpTo $this.Tag.Head }
    }
    $uacChip = & $newJump 'UAC' 'Контроль облікових записів (UAC)' $null { & $jumpTo $ui.UacPanel }

    # cards
    $boxes = @{}
    $applied = @{}; $pills = @{}
    # пункти, які перевірено в цьому вікні. Решта показує стан із минулого разу
    $checked = @{}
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
    # що перестане працювати: показуємо, щойно пункт позначено
    $breakNotes = @{
        SERV_GEO   = 'Не працюватимуть: «Знайти мій пристрій», автоматичний часовий пояс, погода за місцем. Деякі програми не бачитимуть мереж Wi-Fi.'
        INDEX      = 'Пошук у «Пуску», Провіднику й Outlook стане повільним і неповним.'
        BG         = 'Програми з Microsoft Store не надсилатимуть сповіщень, поки закриті: пошта, будильник, месенджери.'
        SERV       = 'Не працюватимуть: факс, батьківський контроль, офлайн-карти, безконтактна оплата, SMS через модем.'
        HIBER      = 'Не працюватимуть гібернація та швидкий запуск Windows.'
        MAINT      = 'Windows більше не оптимізуватиме диски й не перевірятиме систему сама, поки ПК простоює.'
        UPDATEOFF  = 'Не приходитимуть оновлення безпеки й драйвери. Не встановлюватимуться програми з Microsoft Store і компоненти Windows. Бази Defender можуть оновлюватися рідше.'
        DRV        = 'Драйвери для нових пристроїв доведеться встановлювати самостійно.'
        GAMEDVR    = 'Не працюватиме запис екрана через Xbox Game Bar (Win+Alt+R) і збереження останніх секунд гри.'
        STARTCLEAN = 'Зникнуть нещодавні файли в «Пуску» та в меню значків на панелі завдань.'
        PHONE      = 'Не працюватимуть «Зв''язок із телефоном» і продовження роботи на іншому пристрої.'
        HD_RDP     = 'До цього ПК не можна буде підключитися через віддалений робочий стіл.'
        HD_SMB1    = 'Перестануть відкриватися папки на дуже старих мережевих сховищах і принтерах.'
        PR_INK     = 'Windows очистить особистий словник для рукописного введення й підказок. Відкат увімкне збір знову, але слів не поверне.'
        PR_SPEECH  = 'Не працюватиме голосове введення (Win+H).'
        EDGEOFF    = 'Посилання з «Пуску», віджетів і довідки Windows можуть не відкриватися. Файли PDF і сайти потребуватимуть іншої програми.'
        AI_CORE    = 'Не працюватимуть вбудовані функції ШІ, яким потрібен цей пакет.'
        DF_CLOUD   = 'Найновіші віруси, яких ще немає в базах, Defender може пропустити. «Безпека Windows» показуватиме попередження.'
        PR_SYNC    = 'Теми, паролі Wi-Fi та інші налаштування не переноситимуться між вашими ПК.'
    }
    # менш важливі наслідки: лише у вікні перед застосуванням, щоб не захаращувати картки
    $planNotes = @{
        TM_FIREFOX = 'У налаштуваннях Firefox буде напис, що браузером керує організація.'
        TM_BRAVE   = 'У налаштуваннях Brave буде напис, що браузером керує організація.'
        TM_VSCODE  = 'Змінити рівень телеметрії в самому VS Code не вийде, доки діє цей твік.'
        TM_OFFICE  = 'Змінити цей вибір у самих програмах Office не вийде, доки діє твік.'
        DV_VENDOR  = 'Razer Synapse не встановиться, доки ви не повернете цей твік.'
        BR_CLEAN   = 'Гаманець Brave не відкриватиметься. У налаштуваннях Brave буде напис, що браузером керує організація.'
        UI_LOCK    = 'Зникнуть погода, сповіщення та інше, що видно на екрані блокування.'
        PW_WAKE    = 'Програми не зможуть розбудити ПК за розкладом, наприклад для нічної резервної копії.'
        CL_SENSE   = 'Прибрані файли повернути не можна, навіть якщо вимкнути цей твік.'
        CB_HISTORY = 'В історії тимчасово лишаються й скопійовані паролі, якщо програма не позначила їх як таємні.'
        ES_RESP    = 'Під великим навантаженням може перериватися звук.'
        ES_MEMCOMP = 'Якщо відкрито багато програм, пам''ять заповниться швидше.'
        GAMEBAR    = 'Не відкриватиметься Xbox Game Bar кнопкою контролера.'
        POWERPLAN  = 'ПК сильніше грітиметься та споживатиме більше енергії.'
        EDGE       = 'Edge запускатиметься трохи повільніше, а закритий Edge не надсилатиме сповіщень від сайтів.'
        FAST       = 'Під час вимкнення ПК програми матимуть лише 2 секунди: збережіть роботу заздалегідь.'
        UI_WIDGETS = 'Не відкриватиметься панель віджетів із погодою та новинами.'
        UI_COPILOT = 'Copilot у Windows може не відкриватися.'
        BINGSEARCH = '«Пуск» більше не показуватиме результатів з інтернету.'
        AI_CLICK   = 'Не працюватимуть Click to Do та інші функції Windows, яким потрібна служба ШІ.'
        AI_NOTEPAD = 'У Блокноті зникнуть кнопки ШІ: переписування й підсумок тексту.'
        AI_PAINT   = 'У Paint не працюватимуть створення зображень, генеративне стирання й видалення фону.'
        AI_EDGE    = 'В Edge не працюватимуть бічна панель і Copilot.'
        AI_PAGE    = 'Щоб побачити сторінку «Компоненти ШІ», доведеться повернути цей пункт.'
        DF_SAMPLES = '«Безпека Windows» може показувати попередження. Зовсім нові віруси Defender розпізнаватиме трохи гірше.'
        AP_ARCHIVE = 'Програми, якими ви давно не користувалися, займатимуть місце на диску.'
        HD_ASSIST  = 'Ніхто не зможе допомогти вам через «Віддалену допомогу».'
        HD_FIREWALL = 'Програми, до яких підключаються з мережі, можуть потребувати дозволу в брандмауері.'
        DV_META    = 'Програми виробника для мишок, принтерів і гарнітур не встановлюватимуться самі.'
        DV_BITLOCKER = 'Диск нового ПК не зашифрується автоматично: у разі крадіжки дані буде легше прочитати.'
        DV_WPBT    = 'Не працюватимуть засоби виробника, які запускає сам BIOS, наприклад антикрадій.'
        COREISO    = 'Захист ядра Windows ослабне. Деякі ігри з античитом можуть вимагати його ввімкнення.'
        ES_MPO     = 'Відео та ігри у вікні можуть використовувати більше енергії.'
        ONEDRIVE   = 'Файли більше не синхронізуватимуться з OneDrive. Ті, що є лише в хмарі, доведеться відкривати на сайті.'
        FASTBOOT   = 'Увімкнення ПК може тривати трохи довше.'
        RECENT     = 'У Провіднику зникне список нещодавніх файлів.'
    }
    # коротке пояснення для вікна перед застосуванням там, де опис на картці технічний
    $plainText = @{
        ES_RESP      = 'Windows віддаватиме більше процесорного часу грі та менше фоновим завданням.'
        ES_MPO       = 'Вимикає один зі способів показу зображення, через який на деяких відеокартах мерехтить екран.'
        GM_HAGS      = 'Відеокарта сама керуватиме чергою своїх завдань. Потрібне перезавантаження.'
        GM_WINDOW    = 'Старіші ігри у вікні показуватимуть кадри з меншою затримкою.'
        MOUSEACCEL   = 'Вказівник рухатиметься рівно настільки, наскільки ви зрушили мишу.'
        COREISO      = 'Вимикає перевірку драйверів у захищеній пам''яті. Навантаження на процесор трохи зменшиться.'
        SERV         = 'Вимикає 11 служб, якими більшість людей не користується.'
        SERV_GEO     = 'Програми та Windows не визначатимуть, де ви перебуваєте.'
        INDEX        = 'Windows більше не готуватиме список файлів для швидкого пошуку.'
        BG           = 'Програми з Microsoft Store не працюватимуть, поки закриті.'
        FAST         = 'Меню відкриватимуться без затримки, а завислі програми закриватимуться швидше.'
        FS           = 'Windows не записуватиме час кожного відкриття файлу, тому диск працюватиме трохи менше.'
        MAINT        = 'Windows не запускатиме планове обслуговування, поки ПК простоює.'
        XT_DELAY     = 'Програми з автозавантаження запускатимуться одразу після входу.'
        DV_WPBT      = 'BIOS не зможе сам запускати програми виробника у Windows.'
        DV_META      = 'Windows не завантажуватиме з мережі додаткові програми для пристроїв.'
        PR_TELEMETRY = 'Windows надсилатиме Microsoft лише базові дані, без опитувань і персональних порад.'
        PR_CEIP      = 'Windows не запускатиме фонові завдання, які збирають дані про ваш ПК для Microsoft.'
        BINGSEARCH   = 'Пошук у «Пуску» показуватиме лише те, що є на вашому ПК.'
        AI_CLICK     = 'Вимикає підказки ШІ для тексту й зображень на екрані.'
        DELIVERY     = 'Ваш ПК не роздаватиме оновлення Windows іншим комп''ютерам.'
        UI_COPILOT   = 'Прибирає Copilot із Windows.'
        DNSFLUSH     = 'Windows забуде збережені адреси сайтів і визначить їх заново.'
        TRIM         = 'Запускає звичайну для вашого диска оптимізацію.'
        SYSREPAIR    = 'Перевіряє та відновлює системні файли Windows. Може тривати довго, не вимикайте ПК.'
        NETTEST      = 'Перевіряє зв''язок із роутером та інтернетом, нічого не змінює.'
        RSTORAGE     = 'Звільняє близько 7 ГБ, які Windows тримає для оновлень.'
        ONEDRIVE     = 'Видаляє програму OneDrive з ПК.'
        AI_CORE      = 'Видаляє системний пакет, на якому працюють вбудовані функції ШІ.'
        AI_PAGE      = 'Прибирає сторінку «Компоненти ШІ» з «Параметрів» Windows.'
        DF_SAMPLES   = 'Defender не надсилатиме файли з вашого ПК на перевірку в Microsoft.'
        DF_CLOUD     = 'Defender перевірятиме файли лише за базами на вашому ПК. Сам антивірус працюватиме далі.'
        SND_DUCK     = 'Гучність музики та ігор не зменшуватиметься під час дзвінків.'
        UI_FINISH    = 'Windows більше не пропонуватиме завершити налаштування пристрою.'
        AP_ARCHIVE   = 'Windows не прибиратиме файли програм, які давно не запускали.'
        TB_TRAY      = 'Усі значки програм будуть видні біля годинника, без натискання стрілки.'
        EX_GALLERY   = 'У Провіднику зникне пункт «Галерея». Самі фото лишаться на місці.'
        PW_WAKE      = 'Windows і програми не зможуть увімкнути ПК зі сну в заданий час. Мишка, клавіатура й мережа зможуть.'
        CL_SENSE     = 'Раз на місяць Windows сама прибиратиме тимчасові файли й те, що лежить у Кошику понад 30 днів. «Завантаження» та OneDrive лишаться.'
        CB_HISTORY   = 'Клавіші Win+V показуватимуть останнє скопійоване: тексти й зображення.'
        TM_FIREFOX   = 'Firefox не збиратиме й не надсилатиме телеметрію. Почне діяти після його перезапуску.'
        TM_BRAVE     = 'Brave не надсилатиме статистику використання. Почне діяти після його перезапуску.'
        TM_VSCODE    = 'VS Code і розширення Microsoft не надсилатимуть звітів про збої та використання.'
        TM_OFFICE    = 'Програми Office не надсилатимуть діагностичних даних. Онлайн-функції працюватимуть далі.'
        TM_NVIDIA    = 'Драйвер NVIDIA отримає вказівку не надсилати телеметрію. NVIDIA цих параметрів не описує, тому результат не гарантовано. Потрібне перезавантаження.'
        TM_AMD       = 'Програма AMD, яка збирає дані про використання ПК, більше не запускатиметься.'
        DV_VENDOR    = 'Windows не зможе сама поставити програми Razer і Logitech. Миша й клавіатура працюватимуть далі.'
        BR_CLEAN     = 'У Brave зникнуть Rewards, гаманець, VPN і помічник Leo. Почне діяти після його перезапуску.'
        TB_BATTERY   = 'Поруч зі значком батареї буде видно відсоток заряду.'
        UI_LOCK      = 'Windows одразу показуватиме вікно входу, без картинки з годинником. Пароль лишається.'
        AP_PHOTO     = 'У меню «Відкрити за допомогою» буде старий переглядач фото. Типова програма для фото не зміниться.'
        UPDATEOFF    = 'Windows не шукатиме й не встановлюватиме жодних оновлень, навіть важливих.'
        SND_BOOT     = 'Windows вмикатиметься без мелодії. Решта звуків лишиться.'
        DV_BSOD      = 'На екрані збою Windows буде більше технічних відомостей про помилку.'
    }
    $useless = Get-UselessTweaks; $neverUse = $useless.Clone()
    # попередження саме для цього ПК
    $pcNotes = Get-PcNotes
    # разові дії не бувають «застосованими», тому в лічильники не входять
    $oneOff = $OneShot; $unsure = @{}; $stateMarks = @{}
    $noteBlocks = @{}; $picker = @{}; $markOf = @{}
    $script:IsLaptop = $false
    foreach ($key in $allKeys) {
        $item = $itemByKey[$key]
        $panel = New-Object Windows.Controls.StackPanel

        # позначку в дужках («не відкочується», «знижує захист») показуємо окремим бейджем
        $badge = if ($item.Q -match '\[([^\]]+)\]\s*$') { $Matches[1].Substring(0, 1).ToUpper() + $Matches[1].Substring(1) } else { '' }
        [void]$panel.Children.Add((New-Text ($item.Q -replace '\s*\[[^\]]+\]\s*$', '') $Theme.Text 14))
        # один рядок «Кому»; решта в панелі підказок праворуч
        $desc = New-Text '' $Theme.Muted 13
        $desc.Margin = '0,1,0,5'
        $lead = New-Object Windows.Documents.Run('Кому: '); $lead.Foreground = Get-Ink $Theme.Soft
        $desc.Inlines.Add($lead); $desc.Inlines.Add((New-Object Windows.Documents.Run([string]$ForWhom[$key])))
        [void]$panel.Children.Add($desc)
        $line = New-Object Windows.Controls.WrapPanel

        $label, $fg, $bg = switch ($item.RecType) {
            'yes'   { 'Радимо',   $Theme.AccentText, $Theme.AccentPick }
            'no'    { 'Обережно', $Theme.Bad, $Theme.BadBack }
            default { 'За бажанням', $Theme.Soft, $Theme.Raised }
        }
        # індикатори: нове, порада або стан, перезавантаження, відкат
        $marks = @()
        if ($NewItems[$key]) { $marks += @{ T = 'Нове'; F = $Theme.OnAccent; B = $Theme.Accent; Tip = "З'явилося у версії $($NewItems[$key])." } }
        $marks += @{ T = $label; F = $fg; B = $bg; Tip = ''; Main = $true }
        if ($key -in $RebootItems) { $marks += @{ T = 'Перезавантаження'; F = $Theme.Soft; B = $Theme.Raised; Tip = 'Запрацює лише після перезавантаження ПК.' } }
        if ($badge) { $marks += @{ T = $badge; F = $Theme.Warn; B = $Theme.WarnBack; Tip = [string]$OneWayItems[$key] } }
        if ($PartWayItems[$key]) { $marks += @{ T = 'Відкочується частково'; F = $Theme.Warn; B = $Theme.WarnBack; Tip = $PartWayItems[$key] } }
        $markOf[$key] = $marks
        foreach ($m in $marks) {
            $mark = New-Pill $m.T $m.F $m.B $m.Tip
            if ($m.Main) { $pill = $mark }
            [void]$line.Children.Add($mark)
        }
        # «На цьому ПК не діє» або «Не вдалося перевірити»: з'ясовується вже після відкриття вікна
        $stateMark = New-Pill '' $Theme.Muted $Theme.Raised; $stateMark.Visibility = 'Collapsed'
        [void]$line.Children.Add($stateMark); $stateMarks[$key] = $stateMark
        if ($Choices.Contains($key)) {
            # вибраний варіант; змінюють його в панелі підказок
            $mark = New-Pill (Get-PickOption $key).T $Theme.Soft $Theme.Raised 'Варіант можна змінити в панелі праворуч.'
            $picker[$key] = $mark.Child; [void]$line.Children.Add($mark)
        }
        if ($laptopNotes.ContainsKey($key)) {
            # прихована, доки не з'ясуємо, що це ноутбук
            $mark = New-Pill 'Увага: ноутбук' $Theme.Warn $Theme.WarnBack $laptopNotes[$key]
            $mark.Visibility = 'Collapsed'; $noteBlocks[$key] = $mark; [void]$line.Children.Add($mark)
        }
        [void]$panel.Children.Add($line)
        if ($key -eq 'EDGEOFF') {
            # видно лише тоді, коли Edge на ПК немає
            $edgeBtn = New-Object Windows.Controls.Button
            $edgeBtn.Content = 'Повернути Edge'; $edgeBtn.HorizontalAlignment = 'Left'; $edgeBtn.Margin = '0,3,0,4'; $edgeBtn.Visibility = 'Collapsed'
            $edgeBtn.Add_Click({ $_.Handled = $true; & $askEdgeBack })
            [void]$panel.Children.Add($edgeBtn)
        }
        $cb = New-Object Windows.Controls.CheckBox
        $cb.Content = $panel; $cb.SetResourceReference([Windows.FrameworkElement]::WidthProperty, 'CardW')
        [Windows.Automation.AutomationProperties]::SetName($cb, $item.Q)
        $cb.Tag = "$($item.Q) $($item.Desc) $($ForWhom[$key]) $(@($Choices[$key].List | ForEach-Object { $_.T }) -join ' ') $key"
        $cb.Uid = $key
        $pills[$key] = $pill
        $pill.Tag = @{ Text = $label; Fg = $fg; Bg = $bg }
        $boxes[$key] = $cb
        [void]$grids[$key].Children.Add($cb)
    }

    # меню внизу
    $navs = @()
    foreach ($cat in $categories) {
        $rb = New-Object Windows.Controls.RadioButton
        $rb.Style = $win.FindResource('Dock'); $rb.Tag = $cat; $rb.GroupName = 'Nav'
        [Windows.Automation.AutomationProperties]::SetName($rb, $cat.T)
        $icon = New-Icon $cat.I '' 18; $icon.HorizontalAlignment = 'Center'
        # лише кількість позначених: скільки вже застосовано, видно на головній і на самій сторінці
        $count = New-Text '' $Theme.OnAccent 12; $count.FontWeight = 'SemiBold'; $count.HorizontalAlignment = 'Center'
        $badge = New-Object Windows.Controls.Border
        $badge.Background = Get-Ink $Theme.Accent; $badge.CornerRadius = '8'; $badge.MinWidth = 17; $badge.Padding = '4,0'; $badge.Child = $count
        $badge.HorizontalAlignment = 'Center'; $badge.VerticalAlignment = 'Top'; $badge.Margin = '40,-3,0,0'; $badge.Visibility = 'Hidden'
        $navs += @{ Button = $rb; Count = $count; Badge = $badge; Cat = $cat }
        $face = New-Object Windows.Controls.Grid; [void]$face.Children.Add($icon)
        $rb.Content = $face
        if ($cat.Page -eq 'settings') { $icon.Foreground = Get-Ink $Theme.Accent; $rb.Width = 40; $rb.Height = 40; $rb.Margin = '0'; $rb.ToolTip = $cat.T; $ui.GearHost.Content = $rb; continue }
        $name = New-Text $cat.S '' 12; $name.HorizontalAlignment = 'Center'; $name.Margin = '0,23,0,0'; $name.TextWrapping = 'NoWrap'
        [void]$face.Children.Add($name); [void]$face.Children.Add($badge)
        [void]$ui.Nav.Children.Add($rb)
    }
    $setBadge = { param($Nav, [int]$N) $Nav.Count.Text = "$N"; $Nav.Badge.Visibility = if ($N) { 'Visible' } else { 'Hidden' } }

    # UAC level picker, shown on the security page
    $uacBox = New-Object Windows.Controls.StackPanel
    $head = New-Text 'Контроль облікових записів (UAC)' $Theme.Text 14; $head.FontWeight = 'SemiBold'; $head.Margin = '0,0,0,10'
    [void]$uacBox.Children.Add($head)
    $now = Get-UacLevel
    $radios = @()
    for ($n = 0; $n -lt $UacLevels.Count; $n++) {
        $txt = New-Object Windows.Controls.StackPanel
        [void]$txt.Children.Add((New-Text $UacLevels[$n].T $Theme.Text 14))
        [void]$txt.Children.Add((New-Text $UacLevels[$n].D $(if ($n -eq 3) { $Theme.Bad } else { $Theme.Muted }) 13))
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
    $uacCard.Background = $brush.ConvertFromString($Theme.Card); $uacCard.BorderBrush = $brush.ConvertFromString($Theme.Line)
    $uacCard.BorderThickness = '1'; $uacCard.CornerRadius = '12'; $uacCard.Padding = '18,16'
    $uacCard.Child = $uacBox
    [void]$ui.UacPanel.Children.Add($uacCard)

    # first start page
    $runSetup = {
        param($keys, $what)
        if ((Show-Msg ("Запустити: $($what)?`nХід роботи покаже окреме вікно, його можна згорнути.") ('ApexTune') ('YesNo') ('Question')) -eq 'Yes') {
            if ($script:StartGuiJob) { & $script:StartGuiJob @{ Action = 'setup'; Setup = @($keys) } }
        }
    }
    $intro = New-Text 'Спершу запустіть перевірку, потім виконуйте кроки згори донизу. Після драйверів перезавантажте ПК.' $Theme.Muted 14
    $intro.Margin = '0,0,0,12'
    [void]$ui.SetupPanel.Children.Add($intro)
    $auditBtn = New-Object Windows.Controls.Button
    $auditBtn.Content = 'Почати перевірку'
    $auditBtn.Background = $brush.ConvertFromString($Theme.Accent); $auditBtn.Foreground = $brush.ConvertFromString($Theme.OnAccent)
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
    $folderText = New-Text '' $Theme.Muted 13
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
    $driverCard.Background = $brush.ConvertFromString($Theme.Card); $driverCard.BorderBrush = $brush.ConvertFromString($Theme.Line)
    $driverCard.BorderThickness = '1'; $driverCard.CornerRadius = '12'; $driverCard.Padding = '14,11'; $driverCard.Margin = '0,0,0,14'
    $driverRow = New-Object Windows.Controls.DockPanel
    $saveDrivers = New-Object Windows.Controls.Button; $saveDrivers.Content = 'Зберегти драйвери…'
    $loadDrivers = New-Object Windows.Controls.Button; $loadDrivers.Content = 'Повернути драйвери'
    foreach ($b in $saveDrivers, $loadDrivers) { $b.Margin = '8,0,0,0'; $b.VerticalAlignment = 'Center'; [Windows.Controls.DockPanel]::SetDock($b, 'Right'); [void]$driverRow.Children.Add($b) }
    $saveDrivers.Add_Click({ & $script:StartDriverSave }); $loadDrivers.Add_Click({ & $script:StartDriverRestore })
    $script:DriverBtns = @($saveDrivers, $loadDrivers)
    $driverInfo = New-Object Windows.Controls.StackPanel
    $driverTitle = New-Text 'Копія драйверів' $Theme.Text 14; $driverTitle.FontWeight = 'SemiBold'
    $driverText = New-Text '' $Theme.Muted 13; $driverText.Margin = '0,3,0,0'
    [void]$driverInfo.Children.Add($driverTitle); [void]$driverInfo.Children.Add($driverText)
    [void]$driverRow.Children.Add($driverInfo); $driverCard.Child = $driverRow
    [void]$ui.SetupPanel.Children.Add($driverCard)
    $showDriverCopy = {
        $copy = Get-DriverCopy $DriverDir
        $driverText.Text = if ($copy) { "Тут є копія від $($copy.Created), драйверів: $($copy.Count). Її можна повернути без інтернету." } else { 'Перед перевстановленням Windows збережіть усі драйвери на флешку або інший диск, щоб потім повернути їх без інтернету.' }
        $driverText.Foreground = $brush.ConvertFromString($(if ($copy) { $Theme.AccentText } else { $Theme.Muted }))
        $loadDrivers.Content = if ($copy) { 'Повернути драйвери' } else { 'Повернути з копії…' }
    }
    & $showDriverCopy
    # процесор і тип ПК: з'являється після перевірки
    $hwText = New-Text '' $Theme.Muted 13
    $hwText.Margin = '0,2,0,10'; $hwText.Visibility = 'Collapsed'
    [void]$ui.SetupPanel.Children.Add($hwText)
    $stepRows = @{}
    foreach ($step in $SetupSteps) {
        $n = @(Get-SetupFiles $step).Count
        $row = New-Object Windows.Controls.DockPanel
        $mark = New-Text $(if ($step.K -eq 'REG') { '–' } else { '○' }) $Theme.Muted 16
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
        $t = New-Text $step.T $Theme.Text 14; $t.FontWeight = 'SemiBold'
        $d = New-Text $step.D $Theme.Muted 13; $d.Margin = '0,3,0,4'
        $files = if ($n) { "Файлів у папці: $n" } elseif (Test-Path -LiteralPath (Join-Path $SetupDir $step.Dir)) { "Папка $($step.Dir) порожня" } else { "Папки $($step.Dir) ще немає" }
        $status = New-Text $(if ($step.K -eq 'REG') { $files } else { "Ще не перевірено  ·  $files" }) $Theme.Muted 13
        # місце під смугу є завжди, щоб картки не рухалися
        $bar = New-Object Windows.Controls.ProgressBar; $bar.Height = 4; $bar.Maximum = 100; $bar.Margin = '0,6,0,0'; $bar.Visibility = 'Hidden'
        foreach ($el in $t, $d, $status, $bar) { [void]$txt.Children.Add($el) }
        foreach ($el in $mark, $btn, $dirBtn, $link, $txt) { [void]$row.Children.Add($el) }
        $stepRows[$step.K] = @{ Mark = $mark; Status = $status; Link = $link; Button = $btn; Folder = $dirBtn; Files = $files; Bar = $bar; State = ''; Since = $null; Text = '' }
        $card = New-Object Windows.Controls.Border
        $card.Background = $brush.ConvertFromString($Theme.Card); $card.BorderBrush = $brush.ConvertFromString($Theme.Line)
        $card.BorderThickness = '1'; $card.CornerRadius = '12'; $card.Padding = '14,11'; $card.Margin = '0,0,0,6'
        $card.Child = $row
        $stepRows[$step.K].Card = $card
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
        $auditBtn.IsEnabled = $false; $auditBtn.Content = 'Перевіряю компоненти та драйвери…'; $script:AuditBusy = $true
        # опитування пристроїв триває кілька секунд, тому йде у фоні, а вікно лишається вільним
        Start-Background {
            try { (Get-CimInstance Win32_Processor -ErrorAction Stop | Select-Object -First 1).Name.Trim() } catch { '' }
            Get-SetupAudit
        } @() $showAudit @('Get-SetupAudit', 'Get-DriverStatus', 'Test-VCRuntimeInstalled') $null 120
    })
    $showAudit = {
        param($Result, $Failure)
        $script:AuditBusy = $false
        $cpuName = if ($Result.Count -and $Result[0]) { [string]$Result[0] } else { 'не визначено' }
        $hwText.Text = "Процесор: $cpuName  ·  $(if ($script:IsLaptop) { 'ноутбук' } else { 'стаціонарний ПК' })"
        $hwText.Visibility = 'Visible'
        # порядок відповідає результатам Get-SetupAudit
        $order = 'VCREDIST', 'DIRECTX', 'GPU', 'CHIPSET', 'LAN'
        $details = @($Result | Select-Object -Skip 1)
        if ($Failure -or $details.Count -ne $order.Count) { $details = @($order | ForEach-Object { @{ State = 'unknown'; Text = "Не вдалося перевірити: $(if ($Failure) { $Failure } else { 'Windows не відповіла.' })"; Url = $null } }) }
        for ($i = 0; $i -lt $order.Count; $i++) {
            $result = $details[$i]; $view = $stepRows[$order[$i]]
            # поки йшла перевірка, крок уже запустили: його хід важливіший
            if (-not $runState.Done -and $view.State -in 'wait', 'run') { continue }
            $sign, $color = switch ($result.State) {
                'ok'      { '✓', $Theme.AccentText }
                'partial' { '!', $Theme.Warn }
                'bad'     { '✕', $Theme.Bad }
                default   { '?', $Theme.Muted }
            }
            $view.Mark.Text = $sign; $view.Status.Text = "$($result.Text)  ·  $($view.Files)"
            $view.Mark.Foreground = $brush.ConvertFromString($color); $view.Status.Foreground = $brush.ConvertFromString($color)
            $view.Link.Tag = $result.Url
            $view.Link.Visibility = if ($result.Url) { 'Visible' } else { 'Collapsed' }
        }
        foreach ($view in $stepRows.Values) { $view.Button.Visibility = 'Visible' }
        $all.Visibility = 'Visible'
        $auditBtn.Background = $brush.ConvertFromString($Theme.Raised); $auditBtn.Foreground = $brush.ConvertFromString($Theme.Text)
        $auditBtn.IsEnabled = $runState.Done; $auditBtn.Content = 'Повторити перевірку'
    }
    # хід встановлення просто на картці кроку: що робиться, скільки часу і яка частка готова
    $setupLook = @{
        wait  = @{ S = '○'; C = $Theme.Muted;      T = 'Чекає своєї черги' }
        run   = @{ S = '▸'; C = $Theme.AccentText; T = 'Виконується' }
        done  = @{ S = '✓'; C = $Theme.AccentText; T = 'Готово' }
        warn  = @{ S = '!'; C = $Theme.Warn;       T = 'Потребує уваги' }
        fail  = @{ S = '✕'; C = $Theme.Bad;        T = 'Не вдалося' }
        skip  = @{ S = '–'; C = $Theme.Muted;      T = 'Пропущено' }
        later = @{ S = '○'; C = $Theme.Warn;       T = 'Продовжиться після перезавантаження' }
        stop  = @{ S = '–'; C = $Theme.Warn;       T = 'Не виконано' }
    }
    $showStep = {
        param([string]$Key)
        $v = $stepRows[$Key]; $look = $setupLook[$v.State]
        if (-not $look) { return }
        $spent = if ($v.Since) { $s = [int]((Get-Date) - $v.Since).TotalSeconds; '{0}:{1:00}' -f [Math]::Floor($s / 60), ($s % 60) } else { $v.Spent }
        $v.Mark.Text = $look.S; $v.Mark.Foreground = $brush.ConvertFromString($look.C); $v.Status.Foreground = $brush.ConvertFromString($look.C)
        $v.Status.Text = @($look.T, $spent, $v.Text | Where-Object { $_ }) -join '  ·  '
        $v.Bar.Visibility = if ($v.State -eq 'run') { 'Visible' } else { 'Hidden' }
        $v.Card.BorderBrush = $brush.ConvertFromString($(if ($v.State -eq 'run') { $Theme.AccentLine } else { $Theme.Line }))
    }
    $setStep = {
        param([string]$Key, [string]$State, [int]$Percent, [string]$Text)
        $v = $stepRows[$Key]
        if (-not $v) { return }
        if ($State -eq 'run' -and $v.State -ne 'run') { $v.Since = Get-Date; $v.Bar.Value = 0; $v.Card.BringIntoView() }
        if ($State -in 'wait', 'later') { $v.Spent = '' }
        if ($State -ne 'run' -and $v.Since) { $s = [int]((Get-Date) - $v.Since).TotalSeconds; $v.Spent = '{0}:{1:00}' -f [Math]::Floor($s / 60), ($s % 60); $v.Since = $null }
        $v.State = $State; $v.Text = $Text
        # смуга не йде назад, коли починається наступна частина кроку
        $v.Bar.Value = [Math]::Max($v.Bar.Value, $Percent)
        & $showStep $Key
    }
    $script:PagesReady = $false; $script:AppQueue = $null; $script:AppsShown = $false
    $script:GuiCat = $categories[0]; $script:OnlyPicked = $false
    # «Вибрати групу»: ті самі правила безпеки, що й у «Вибрати все»
    $inGroup = { param($Sec) @($Sec.K | Where-Object { $boxes[$_].Visibility -eq 'Visible' -and -not $applied[$_] -and (& $isSafe $_) }) }
    $isSafe = { param($Key) $itemByKey[$Key].RecType -ne 'no' -and -not $OneWayItems[$Key] -and -not (& $avoid $Key) }
    $showGroups = {
        param([string]$One)
        foreach ($sec in $sections) {
            if ($One -and $sec.K -notcontains $One) { continue }
            if ($sec.Row.Visibility -ne 'Visible') { continue }
            $list = @(& $inGroup $sec)
            $sec.Pick.Visibility = if ($list.Count -gt 1 -and $sec.Grid.Visibility -eq 'Visible' -and -not $script:OnlyPicked) { 'Visible' } else { 'Collapsed' }
            $sec.Pick.IsEnabled = $runState.Done -and -not $script:Loading
            $sec.Pick.Content = if (@($list | Where-Object { -not $boxes[$_].IsChecked }).Count) { 'Вибрати групу' } else { 'Зняти групу' }
        }
    }
    $pickGroup = {
        param($Sec)
        $list = @(& $inGroup $Sec); $on = [bool]@($list | Where-Object { -not $boxes[$_].IsChecked }).Count
        $bulk.On = $true
        foreach ($k in $list) { $boxes[$k].IsChecked = $on }
        $bulk.On = $false; & $refresh
    }
    # порожні секції ховаються; під час пошуку всі розкриті
    $showSections = {
        $q = $ui.Search.Text.Trim(); $cards = 0
        foreach ($sec in $sections) {
            $any = @($sec.K | Where-Object { $boxes[$_].Visibility -eq 'Visible' }).Count
            $open = $q -or $script:OnlyPicked -or -not $script:Folded[$sec.T]
            $sec.Head.Content = "$(if ($open) { '▾' } else { '▸' }) $($sec.T)"
            $sec.Row.Visibility = $sec.Head.Visibility = if ($any) { 'Visible' } else { 'Collapsed' }
            $sec.Grid.Visibility = if ($any -and $open) { 'Visible' } else { 'Collapsed' }
            $sec.Chip.Visibility = $sec.Head.Visibility; $cards += $any
        }
        $uacChip.Visibility = $ui.UacPanel.Visibility
        & $showGroups
        # на коротких сторінках рядок переходів зайвий
        $ui.Jump.Visibility = if ($cards -ge 12 -and -not $q -and -not $script:OnlyPicked) { 'Visible' } else { 'Collapsed' }
    }
    # фільтр: ризик, перезавантаження, лише нові. Діє в усіх розділах, доки його не скинуть
    if (-not $script:Filter) { $script:Filter = @{ Risk = ''; Boot = ''; New = $false; Unsure = $false } }
    $passes = {
        param($Key)
        $f = $script:Filter
        -not (($f.Risk -and $itemByKey[$Key].RecType -ne $f.Risk) -or ($f.Boot -eq 'yes' -and $Key -notin $RebootItems) -or ($f.Boot -eq 'no' -and $Key -in $RebootItems) -or ($f.New -and -not $NewItems[$Key]) -or ($f.Unsure -and -not $unsure.ContainsKey($Key)))
    }
    $filterCount = { @($script:Filter.Risk, $script:Filter.Boot, $script:Filter.New, $script:Filter.Unsure, $script:HideDone | Where-Object { $_ }).Count }
    $filterParts = @()
    foreach ($part in @(
        @{ N = 'Risk'; T = 'Ризик'; L = @(@('Усі', ''), @('Радимо', 'yes'), @('За бажанням', 'maybe'), @('Обережно', 'no')) },
        @{ N = 'Boot'; T = 'Перезавантаження'; L = @(@('Неважливо', ''), @('Не потрібне', 'no'), @('Потрібне', 'yes')) })) {
        $t = New-Text $part.T $Theme.Muted 12; $t.Margin = '0,0,0,8'; [void]$ui.FilterList.Children.Add($t)
        foreach ($o in $part.L) {
            $r = New-Object Windows.Controls.RadioButton
            $r.GroupName = "Filter$($part.N)"; $r.Content = New-Text $o[0] $Theme.Text 13; $r.Tag = @{ N = $part.N; V = $o[1] }; $r.Margin = '0,0,0,7'
            $r.IsChecked = $script:Filter[$part.N] -eq $o[1]
            $r.Add_Checked({ if ($bulk.Filter) { return }; $script:Filter[$this.Tag.N] = $this.Tag.V; & $refresh; & $filter })
            $filterParts += $r; [void]$ui.FilterList.Children.Add($r)
        }
        $gap = New-Object Windows.Controls.Border; $gap.Height = 8; [void]$ui.FilterList.Children.Add($gap)
    }
    $onlyNew = New-Object Windows.Controls.CheckBox; $onlyNew.Content = 'Лише нові'; $onlyNew.IsChecked = $script:Filter.New
    $onlyUnsure = New-Object Windows.Controls.CheckBox; $onlyUnsure.Content = 'Не вдалося перевірити'; $onlyUnsure.IsChecked = $script:Filter.Unsure
    $hideDone = New-Object Windows.Controls.CheckBox; $hideDone.Content = 'Сховати застосовані'; $hideDone.IsChecked = [bool]$script:HideDone
    foreach ($c in $onlyNew, $hideDone, $onlyUnsure) {
        $c.Style = $win.FindResource('PlainCheck'); $c.FontSize = 13; [void]$ui.FilterList.Children.Add($c)
        $c.Add_Click({ $script:Filter.New = [bool]$onlyNew.IsChecked; $script:HideDone = [bool]$hideDone.IsChecked; $script:Filter.Unsure = [bool]$onlyUnsure.IsChecked; & $refresh; & $filter })
    }
    $clearFilter = New-Object Windows.Controls.Button; $clearFilter.Content = 'Скинути фільтр'; $clearFilter.Margin = '0,10,0,0'
    $resetFilter = {
        $bulk.Filter = $true
        foreach ($r in $filterParts) { if (-not $r.Tag.V) { $r.IsChecked = $true } }
        $onlyNew.IsChecked = $false; $hideDone.IsChecked = $false; $onlyUnsure.IsChecked = $false
        $bulk.Filter = $false
        $script:Filter = @{ Risk = ''; Boot = ''; New = $false; Unsure = $false }; $script:HideDone = $false; $ui.FilterPopup.IsOpen = $false
        & $refresh; & $filter
    }
    $clearFilter.Add_Click($resetFilter)
    [void]$ui.FilterList.Children.Add($clearFilter)
    $ui.BtnFilter.Add_Click({ $ui.FilterPopup.IsOpen = -not $ui.FilterPopup.IsOpen })
    # твіки з кількома варіантами: пункт діє, коли у Windows стоїть вибраний варіант.
    # Не перший варіант вважаємо застосованим, лише якщо його поставив ApexTune: він може бути й типовим для Windows
    $isOn = {
        param($Key)
        $now = Read-Tweak $Key
        if ($now.State -eq 'unknown') { $unsure[$Key] = $now.Why } else { [void]$unsure.Remove($Key) }
        if ($now.State -eq 'none') { $useless[$Key] = $now.Why } elseif (-not $neverUse.ContainsKey($Key)) { [void]$useless.Remove($Key) }
        if ($now.State -ne 'on') { return $false }
        return -not $Choices.Contains($Key) -or (Get-Pick $Key) -eq $Choices[$Key].List[0].V -or $Key -in $script:Revertable
    }
    $setPick = {
        param([string]$Key, [int]$Value)
        $script:Picks[$Key] = $Value
        $picker[$Key].Text = (Get-PickOption $Key).T
    }
    # показати варіант, який уже діє. Повертає, чи є такий
    $syncPick = {
        param([string]$Key)
        $now = Get-ChoiceNow $Key
        if ($null -eq $now -or ($now -ne $Choices[$Key].List[0].V -and $Key -notin $script:Revertable)) { return $false }
        if ($now -ne (Get-Pick $Key)) { & $setPick $Key $now }
        return $true
    }
    # людина вибрала інший варіант: пункт чекає на застосування, якщо зараз у Windows не так
    $onPick = {
        param([string]$Key, [int]$Value)
        & $setPick $Key $Value
        $applied[$Key] = [bool](& $isOn $Key)
        $bulk.On = $true; $boxes[$Key].IsChecked = $applied[$Key] -or (Get-ChoiceNow $Key) -ne $Value; $bulk.On = $false
        & $refresh
    }
    # пункти розділу, які можуть бути застосовані на цьому ПК
    $lasting = { param($Cat) @($Cat.K | Where-Object { $_ -notin $oneOff -and ($applied[$_] -or -not ($useless.ContainsKey($_) -or $unsure.ContainsKey($_))) }) }
    # «Відкотити розділ»: знімає позначки, а сам відкат починається кнопкою «Застосувати»
    $pageBack = { @($script:GuiCat.K | Where-Object { $applied[$_] -and $_ -in $script:Revertable }) }
    $showUndoPage = {
        $back = @(& $pageBack)
        # кнопки не зникають, а сіріють: інакше ряд перебудовувався б під курсором
        $ui.BtnUndoPage.Visibility = if ($ui.Search.Text.Trim()) { 'Collapsed' } else { 'Visible' }
        $ui.BtnUndoPage.IsEnabled = $back.Count -and -not $script:Loading -and $runState.Done
        $ui.BtnUndoPage.Content = if (-not $back.Count) { 'Відкотити розділ' } elseif (@($back | Where-Object { $boxes[$_].IsChecked }).Count) { "Відкотити розділ ($($back.Count))" } else { 'Не відкочувати розділ' }
    }
    $ui.BtnUndoPage.Add_Click({
        $back = @(& $pageBack); $on = -not @($back | Where-Object { $boxes[$_].IsChecked }).Count
        $bulk.On = $true
        foreach ($k in $back) { $boxes[$k].IsChecked = $on }
        $bulk.On = $false; & $refresh
    })
    # підзаголовок сторінки: опис розділу та скільки пунктів уже застосовано
    $showHint = {
        $keys = @(if ($script:GuiCat.Tabs -ne 'maint' -or $script:MaintView -eq 'tools') { & $lasting $script:GuiCat })
        & $showUndoPage
        $ui.PageHint.Text = if ($script:OnlyPicked) { 'Усе, що буде застосовано або відкочено, з усіх розділів' } elseif ($ui.Search.Text.Trim()) {
            if ($script:GuiCat.Page -eq 'apps') { if ($script:AppView -eq 'installed') { 'Пошук серед установлених програм. Esc — очистити.' } elseif ($script:AppView -eq 'startup') { 'Пошук в автозавантаженні. Esc — очистити.' } else { 'Пошук у каталозі програм. Esc — очистити.' } } else { 'Пошук по всіх розділах. Esc — очистити.' }
        } elseif ($keys.Count -and -not $script:Loading) {
            $blind = @($script:GuiCat.K | Where-Object { $unsure.ContainsKey($_) }).Count
            "Застосовано $(@($keys | Where-Object { $applied[$_] }).Count) з $($keys.Count)$(if ($blind) { "  ·  не вдалося перевірити: $blind" })$(if ($load.On -and @($script:GuiCat.K | Where-Object { -not $checked[$_] }).Count) { '  ·  стан із минулого разу, перевіряю' })"
        } else { $script:GuiCat.H }
        $ui.PageHint.ToolTip = "$($script:GuiCat.H)`n$($ui.PageHint.Text)"
    }
    # кожна сторінка пам'ятає, де її залишили. Want: місце, до якого ще не дорослий список, що завантажується
    $spot = @{ View = ''; Seen = @{}; Want = 0.0 }
    $goSpot = {
        param([double]$To)
        $ui.Scroll.UpdateLayout()
        $spot.Want = if ($To -gt $ui.Scroll.ScrollableHeight) { $To } else { 0.0 }
        $ui.Scroll.ScrollToVerticalOffset($To)
    }
    $ui.Scroll.Add_ScrollChanged({
        if ($_.OriginalSource -ne $ui.Scroll -or -not $spot.Want -or -not $_.ExtentHeightChange) { return }
        $to = $spot.Want
        if ($to -le $ui.Scroll.ScrollableHeight) { $spot.Want = 0.0 }
        $ui.Scroll.ScrollToVerticalOffset($to)
    })
    foreach ($name in 'PreviewMouseWheel', 'PreviewMouseDown', 'PreviewKeyDown') { $ui.Scroll."Add_$name"({ $spot.Want = 0.0 }) }
    # перша видима картка лишається на місці, коли картки над нею стають вищими чи нижчими
    $topCard = {
        if (-not $script:OnTweaks -or $ui.Scroll.VerticalOffset -le 0) { return }
        $best = $null
        foreach ($c in $boxes.Values) {
            if (-not $c.IsVisible) { continue }
            $y = $c.TranslatePoint((New-Object Windows.Point(0, 0)), $ui.Scroll).Y
            if ($y + $c.ActualHeight -gt 0 -and (-not $best -or $y -lt $best.Y)) { $best = @{ Card = $c; Y = $y } }
        }
        $best
    }
    $keepCard = {
        param($Top)
        if (-not $Top -or -not $Top.Card.IsVisible) { return }
        $ui.Scroll.UpdateLayout()
        $by = $Top.Card.TranslatePoint((New-Object Windows.Point(0, 0)), $ui.Scroll).Y - $Top.Y
        if ([Math]::Abs($by) -ge 1) { $ui.Scroll.ScrollToVerticalOffset($ui.Scroll.VerticalOffset + $by) }
    }
    # назва для запам'ятованого місця на сторінці: вкладки пам'ятають його окремо
    $viewName = { if ($script:GuiCat.Page -eq 'apps') { "apps $script:AppView" } elseif ($script:GuiCat.Tabs -eq 'maint') { "maint $script:MaintView" } else { $script:GuiCat.T } }
    $showTabs = { param($Buttons) foreach ($b in $Buttons.Keys) { $ui[$b].Background = $brush.ConvertFromString($(if ($Buttons[$b]) { $Theme.AccentPick } else { $Theme.Card })); $ui[$b].Foreground = $brush.ConvertFromString($(if ($Buttons[$b]) { $Theme.AccentText } else { $Theme.Soft })) } }
    $filter = {
        $q = $ui.Search.Text.Trim()
        $onMaint = $script:GuiCat.Tabs -eq 'maint' -and -not $q -and -not $script:OnlyPicked
        $page = if ($script:GuiCat.Tabs -eq 'maint' -and $script:MaintView -ne 'tools') { $script:MaintView } else { [string]$script:GuiCat.Page }
        $view = if ($script:OnlyPicked) { '?picked' } elseif ($q) { "?$q" } else { & $viewName }
        $here = if ($spot.Want) { $spot.Want } else { $ui.Scroll.VerticalOffset }
        $moved = $view -ne $spot.View
        if ($spot.View -and $spot.View -notlike '`?*') { $spot.Seen[$spot.View] = $here }
        $spot.View = $view
        $onApps = $page -eq 'apps'
        # у «Програмах» шукаємо програми, на решті сторінок твіки з усіх розділів
        if ($q -and -not $onApps) { $page = '' }
        $onSetup = -not $q -and $page -eq 'setup'
        $onTweaks = $script:OnlyPicked -or (-not $page -and -not $onSetup)
        if ($script:OnlyPicked) { $page = ''; $onSetup = $false; $onApps = $false }
        $shown = 0
        foreach ($key in $boxes.Keys) {
            $c = $boxes[$key]
            $ok = if (-not $onTweaks) { $false } elseif ($script:OnlyPicked) { [bool]$c.IsChecked -ne [bool]$applied[$key] } elseif ($q) { $c.Tag.IndexOf($q, [StringComparison]::CurrentCultureIgnoreCase) -ge 0 } else { $script:GuiCat.K -contains $key }
            if ($ok -and -not $script:OnlyPicked -and (($script:HideDone -and $applied[$key] -and $c.IsChecked) -or -not (& $passes $key))) { $ok = $false }
            $c.Visibility = if ($ok) { 'Visible' } else { 'Collapsed' }
            if ($ok) { $shown++ }
        }
        $found = if ($q -and -not $onApps) { & $showFound $q } else { 0 }
        $shown += $found
        $onInstalled = $onApps -and $script:AppView -eq 'installed'
        $onStartup = $onApps -and $script:AppView -eq 'startup'
        $onCatalog = $onApps -and -not $onInstalled -and -not $onStartup
        # список автозавантаження дві хвилини лишається таким, як є: сканувати його на кожне перемикання вкладок довго
        if (-not $onStartup -and $script:StartupShown -and (-not $script:StartupAt -or ((Get-Date) - $script:StartupAt).TotalMinutes -ge 2)) { $script:StartupShown = $false }
        if ($onApps) {
            if ($onStartup -and -not $script:StartupShown) { $script:StartupShown = $true; $script:StartupAt = Get-Date; Show-StartupPage $win $ui.StartupPanel }
            if (-not $onStartup -and -not $script:PagesReady) { $script:PagesReady = $true; Initialize-AppPages $win $ui.AppsPanel; Add-AppCards; Start-AppStatus }
            if ($onInstalled -and -not $script:InstalledReady) { $script:InstalledReady = $true; Show-InstalledPage $ui.InstalledPanel }
            $shown = if ($onStartup) { Select-StartupCards $q } elseif ($onInstalled) { Select-InstalledCards $q } else { Select-AppCards $q }
            & $showTabs @{ BtnCatalog = $onCatalog; BtnInstalled = $onInstalled; BtnStartup = $onStartup }
        }
        # серед програм такого немає: можливо, це є в іншому розділі
        if ($onApps -and $q -and -not $shown) { $found = & $showFound $q; $shown = $found }
        if ($onMaint) { & $showTabs @{ BtnClean = $page -eq 'clean'; BtnDisks = $page -eq 'disks'; BtnTools = $page -eq ''; BtnSetup = $onSetup } }
        $ui.Hint.Text = if ($onApps) { 'Пошук програми (Ctrl+F)' } else { 'Пошук (Ctrl+F)' }
        $ui.Hint.Visibility = if ($ui.Search.Text) { 'Collapsed' } else { 'Visible' }
        $ui.Empty.Text = if ($onTweaks -and -not $script:OnlyPicked -and (& $filterCount)) { 'За цим фільтром тут нічого немає.' } else { 'Нічого не знайдено' }
        $ui.Empty.Visibility = if ($shown -or -not ($onTweaks -or ($onApps -and ($q -or -not $onStartup)))) { 'Collapsed' } else { 'Visible' }
        $ui.PageTitle.Text = if ($script:OnlyPicked) { "Вибрано: $shown" } elseif ($q) { "Результати пошуку: $shown" } else { $script:GuiCat.T }
        & $showHint
        $views = @{
            UacPanel = -not $q -and -not $script:OnlyPicked -and $script:GuiCat.T -eq 'Система' -and -not (& $filterCount); SetupPanel = $onSetup; AppsPanel = $onCatalog; InstalledPanel = $onInstalled; AppTabs = $onApps; OverviewPanel = $page -eq 'overview'; LostBox = [bool]@($script:Lost).Count; StartupPanel = $onStartup; MaintTabs = $onMaint; CleanPanel = $page -eq 'clean'; FoundPanel = $found -gt 0; HelpPanel = $page -eq 'help'; Hub = $page -eq 'settings'; DiskPage = $page -eq 'disks'
            Toolbar = $onTweaks -and -not $script:OnlyPicked; BtnAuto = -not $q; BtnCat = -not $q; BtnApply = $onTweaks
            BtnInstall = $onCatalog; BtnAppsClear = $onCatalog; BtnUpdateAll = $onCatalog; BtnUninstall = $onInstalled; BtnUninstallNone = $onInstalled; ActionBar = $onApps -and -not $onStartup
            InfoPanel = $onTweaks; HeadRow = $page -ne 'overview'
        }
        foreach ($name in $views.Keys) { $ui[$name].Visibility = if ($views[$name]) { 'Visible' } else { 'Collapsed' } }
        $ui.MorePopup.IsOpen = $false
        if ($page -eq 'settings') { & $openSettings }
        if ($page -eq 'disks' -and $moved) { & $checkDisks }
        if ($page -eq 'help') { & $showHelp }
        if ($page -eq 'clean' -and -not $script:SizesReady) { & $measure }
        & $showSections
        $script:OnTweaks = $onTweaks
        $ui.BtnPicked.Content = if ($script:OnlyPicked) { '← До розділу' } else { 'Показати' }
        & $showChosen
        if ($onTweaks) { & $firstInfo }
        if ($page -eq 'overview') { & $showOverview }
        if ($moved) { & $goSpot ([double]$spot.Seen[$view]); Start-Fade $ui.Pages } else { & $goSpot $here }
    }
    # диски й розмір сміття перевіряємо самі не частіше ніж раз на добу, інакше лише на вимогу. Дані з минулого разу лежать у Seen.json
    if (-not $script:Daily) { $script:Daily = @{} }
    $isOld = { param([string]$Key) $at = try { [datetime]$script:Daily[$Key] } catch { $null }; -not $at -or [Math]::Abs(((Get-Date) - $at).TotalHours) -ge 24 }
    $showClean = {
        if ($null -eq $script:Daily.Free) { return }
        $free = [long]$script:Daily.Free
        $tileText['clean'].Text = if (-not $free) { 'Очищати зараз нічого' } elseif ($script:SizesReady) { "Можна очистити: $(Format-Size $free)" } else { "Минулого разу було: $(Format-Size $free)" }
    }
    # скільки зараз займає те, що можна очистити
    $measure = {
        $script:SizesReady = $true; & $dropLater 'sizes'
        Start-Background $CleanMeasure @($CleanScan.ToString(), $FolderSize.ToString(), $BinSize.ToString(), (Get-BinApi), (Get-CleanDirs), [string[]]@($CleanList | ForEach-Object { $_.K })) {
            param($Result)
            if (-not $Result.Count) { return }
            Update-CleanSizes $Result
            $free = [long]($Result | Measure-Object -Property Size -Sum).Sum
            $script:Daily.Free = $free; $script:Daily.Clean = (Get-Date).ToString('s'); & $showClean; & $keepState
        }
    }
    Initialize-CleanPanel $win $ui.CleanPanel {
        param([string]$What, $Data)
        if ($What -eq 'measure') { & $measure; return }
        if ($What -eq 'windows') {
            $tool = Join-Path $env:SystemRoot 'System32\cleanmgr.exe'
            if (Test-Path -LiteralPath $tool) { Start-Process $tool -ArgumentList "/d $env:SystemDrive" } else { Start-Process explorer.exe 'ms-settings:storagesense' }
            return
        }
        if (-not $runState.Done) { return }
        if ($What -eq 'updates') {
            if ((Show-Msg "Прибрати старі файли оновлень Windows?`n`nЗникнуть лише ті версії системних файлів, які Windows уже замінила новішими. Повернути їх не можна. ApexTune не вмикає режим /ResetBase, після якого встановлені оновлення вже не видалити.`n`nЦе може тривати до пів години. Не вимикайте ПК." 'Старі файли оновлень' 'YesNo' 'Question') -eq 'Yes') { & $startEmbedded @{ Action = 'winsxs' } }
            return
        }
        $picked = @($CleanList | Where-Object { $_.K -in $Data -and $script:CleanRows[$_.K].Size })
        if (-not $picked.Count) { return }
        $text = "Буде видалено назавжди:`n`n$(@($picked | ForEach-Object { "•  $($_.T): $(Format-Size $script:CleanRows[$_.K].Size)" }) -join "`n")"
        if ('bin' -in $picked.K) { $text += "`n`n⚠ Перегляньте Кошик, перш ніж його очистити: там можуть бути потрібні файли." }
        if ((Show-Msg $text 'Очищення диска' 'Choice:Очистити!Скасувати' 'Warning') -eq 'Очистити') { & $startEmbedded @{ Action = 'clean'; Clean = [string[]]@($picked.K) } }
    }
    $script:UninstallBtn = $ui.BtnUninstall; $script:UninstallNone = $ui.BtnUninstallNone
    $script:InstalledChecks = @(); $script:StoreHead = $null
    $ui.BtnUninstall.Add_Click({ & $script:AskUninstall @($script:InstalledChecks | Where-Object { $_.IsChecked } | ForEach-Object { $_.Tag }) })
    $ui.BtnUninstallNone.Add_Click({ foreach ($c in $script:InstalledChecks) { $c.IsChecked = $false } })
    $script:ShowInstalled = { if ($script:AppView -eq 'installed' -and $script:GuiCat.Page -eq 'apps') { & $filter } }
    $script:FilterInstalled = { if ($script:AppView -eq 'installed' -and $script:GuiCat.Page -eq 'apps' -and $ui.Search.Text.Trim()) { & $filter } }
    $script:AppView = 'catalog'; $script:MaintView = 'clean'; $script:StartupShown = $false; $script:InstalledReady = $false; $script:SizesReady = $false; $script:Lost = @()
    $ui.BtnCatalog.Add_Click({ $script:AppView = 'catalog'; & $filter })
    $ui.BtnInstalled.Add_Click({ $script:AppView = 'installed'; & $filter })
    $ui.BtnStartup.Add_Click({ $script:AppView = 'startup'; & $filter })
    $ui.BtnClean.Add_Click({ $script:MaintView = 'clean'; & $filter })
    $ui.BtnTools.Add_Click({ $script:MaintView = 'tools'; & $filter })
    $ui.BtnSetup.Add_Click({ $script:MaintView = 'setup'; & $filter })
    $ui.BtnDisks.Add_Click({ $script:MaintView = 'disks'; & $filter })
    # повідомлення на «Головній»: одне на кожну назву
    $showNotice = {
        param([string]$Id, [string]$Text, [string]$Color, $Tag, [scriptblock]$Action)
        foreach ($old in @($ui.Notices.Children | Where-Object { $_.Uid -eq $Id })) { $ui.Notices.Children.Remove($old) }
        $b = New-Object Windows.Controls.Button
        $b.Style = $win.FindResource('Tile')
        $b.Uid = $Id; $b.Tag = $Tag; $b.Margin = '0,0,0,6'; $b.Padding = '16,11'
        $line = New-Object Windows.Controls.DockPanel
        $go = New-Text '›' $Theme.Muted 16; $go.Margin = '12,0,0,0'; $go.VerticalAlignment = 'Center'
        [Windows.Controls.DockPanel]::SetDock($go, 'Right')
        [void]$line.Children.Add($go); [void]$line.Children.Add((New-Text $Text $Color 14))
        $b.Content = $line
        [Windows.Automation.AutomationProperties]::SetName($b, $Text)
        $b.Add_Click($Action)
        [void]$ui.Notices.Children.Add($b)
        & $showOverview
    }
    # --- Головна
    # картка: значок, назва, рядок під нею і, за потреби, смуга
    $homeCard = {
        param([int]$Icon, [string]$Title, [string]$Text, [switch]$Bar)
        $b = New-Object Windows.Controls.Button
        $b.Style = $win.FindResource('Tile'); $b.Margin = '0,0,0,10'; $b.Padding = '15,11'
        $in = New-Object Windows.Controls.StackPanel; $row = New-Object Windows.Controls.DockPanel
        $sign = New-Icon $Icon $Theme.Accent 20; $sign.Width = 34; $sign.VerticalAlignment = 'Center'
        $go = New-Text '›' $Theme.Muted 16; $go.Margin = '8,0,0,0'; $go.VerticalAlignment = 'Center'
        [Windows.Controls.DockPanel]::SetDock($go, 'Right')
        $lines = New-Object Windows.Controls.StackPanel
        $name = New-Text $Title $Theme.Text 14; $name.FontWeight = 'SemiBold'; $note = New-Text $Text $Theme.Muted 13
        foreach ($x in $name, $note) { $x.TextWrapping = 'NoWrap'; $x.TextTrimming = 'CharacterEllipsis'; [void]$lines.Children.Add($x) }
        foreach ($x in $go, $sign, $lines) { [void]$row.Children.Add($x) }
        [void]$in.Children.Add($row)
        $line = $null
        if ($Bar) { $line = New-Object Windows.Controls.ProgressBar; $line.Height = 5; $line.Margin = '0,9,0,2'; [void]$in.Children.Add($line) }
        $b.Content = $in
        [Windows.Automation.AutomationProperties]::SetName($b, "$Title. $Text")
        @{ Button = $b; Title = $name; Text = $note; Go = $go; Bar = $line }
    }
    foreach ($n in $navs) {
        if (-not $n.Cat.Meter) { continue }
        $n.Card = & $homeCard $n.Cat.I $n.Cat.T 'Перевіряю…' -Bar
        $n.Card.Button.Tag = $n.Cat.T; $n.Card.Button.ToolTip = $n.Cat.H; $n.Card.Button.Add_Click({ & $goPage $this.Tag })
        [void]$ui.HomeCats.Children.Add($n.Card.Button)
    }
    $pc = & $homeCard 0xE950 'Перевіряю ПК…' ' '
    $pc.Button.Add_Click({ & $goPage 'Налаштування'; $ui.SystemBox.IsExpanded = $true; $ui.SystemBox.BringIntoView() })
    [void]$ui.Tiles.Children.Add($pc.Button)
    $tileText = @{}
    foreach ($t in @(
        @{ K = 'clean';   T = 'Звільнити місце';        I = 0xE74D; D = 'Тимчасові файли, кеш і Кошик'; P = 'Інструменти'; V = 'clean' },
        @{ K = 'disk';    T = 'Диски';                  I = 0xEDA2; D = 'Стан дисків і найбільші папки'; P = 'Інструменти'; V = 'disks' },
        @{ K = 'startup'; T = 'Автозавантаження';       I = 0xE7E8; D = 'Вимкнути зайве під час входу'; P = 'Програми'; V = 'startup' },
        @{ K = 'setup';   T = 'Нова Windows';           I = 0xE7C1; D = 'Драйвери, DirectX і Visual C++'; P = 'Інструменти'; V = 'setup' },
        @{ K = 'compare'; T = 'Було / стало';           I = 0xE9D9; D = 'Запуск, пам''ять і процеси' }
    )) {
        $c = & $homeCard $t.I $t.T $t.D
        $tileText[$t.K] = $c.Text; $c.Button.ToolTip = $t.D; $c.Button.Tag = @{ P = $t.P; V = $t.V }
        if ($t.P) { $c.Button.Add_Click({ & $goPage $this.Tag.P $this.Tag.V }) } else { $c.Button.Add_Click({ & $openCompare }) }
        [void]$ui.Tiles.Children.Add($c.Button)
    }
    # «Було / стало»: журнал запусків читаємо у фоні, решту міряємо, коли людина відкриває вікно
    $script:Boots = @()
    $showCompare = {
        $c = Get-Comparison @(Get-UndoRuns) $script:Boots @{ Ram = 0; Procs = 0; Up = -1 }
        $tileText['compare'].Text = if ($null -ne $c.BootWas -and $null -ne $c.BootNow) { "Запуск: $(Format-Seconds $c.BootWas) → $(Format-Seconds $c.BootNow)" } else { 'Запуск, пам''ять і процеси' }
    }
    $boot = @{ Asked = $false; Ready = $false; Open = $false }
    $readBoots = { if ($boot.Asked) { return }; $boot.Asked = $true; Start-Background $BootCheck @() { param($Result) $script:Boots = @($Result); $boot.Ready = $true; & $showCompare; if ($boot.Open) { $boot.Open = $false; & $openCompare } } @() $null 30 }
    $openCompare = {
        if ($script:Loading) { return }
        # журнал запусків читається пізніше за решту: якщо вікно потрібне вже зараз, спершу дочекаємося його
        if (-not $boot.Ready) { $boot.Open = $true; $tileText['compare'].Text = 'Читаю журнал запусків…'; & $dropLater 'boots'; & $readBoots; return }
        try { $c = Get-Comparison @(Get-UndoRuns) $script:Boots } catch { (Show-Msg "Не вдалося виміряти: $($_.Exception.GetBaseException().Message)" 'Було / стало' 'OK' 'Warning') | Out-Null; return }
        if ((Show-Comparison $c ([bool]@((Get-RestartNeed @(Get-UndoRuns)).Keys).Count)) -ne 'reset') { return }
        if ($c.Base -and (Show-Msg "Запам'ятати теперішній стан як «Було»?`n`nПопередні заміри зникнуть, а порівняння почнеться із цієї миті." 'Було / стало' 'YesNo' 'Question') -ne 'Yes') { return }
        Save-Baseline -Manual; & $showCompare
    }
    # остання зміна та перезавантаження: дві картки сталої висоти, тому після перевірки нічого не зсувається
    $pulse = @{}
    foreach ($t in @(@{ K = 'last'; T = 'Остання зміна'; I = 0xE81C }, @{ K = 'restart'; T = 'Перезавантаження'; I = 0xE777 })) {
        $p = & $homeCard $t.I $t.T 'Перевіряю…'
        $p.Button.IsHitTestVisible = $false; $p.Button.Focusable = $false; $p.Go.Visibility = 'Hidden'
        $pulse[$t.K] = $p
        [void]$ui.Pulse.Children.Add($p.Button)
    }
    $setPulse = {
        param([string]$Key, [string]$Text, [string]$Color, [bool]$Active, [string]$Tip)
        $p = $pulse[$Key]
        $p.Text.Text = $Text; $p.Text.Foreground = $brush.ConvertFromString($Color)
        $p.Button.IsHitTestVisible = $Active; $p.Button.Focusable = $Active; $p.Go.Visibility = if ($Active) { 'Visible' } else { 'Hidden' }
        $p.Button.ToolTip = if ($Tip) { $Tip } else { $null }
        [Windows.Automation.AutomationProperties]::SetName($p.Button, "$($p.Title.Text): $Text")
    }
    $showPulse = {
        $runs = @(Get-UndoRuns); $last = $runs | Select-Object -First 1
        if ($last) {
            $tail = if (-not $last.Finished) { '  ·  перервано' } elseif ($last.Rows.Count -and -not $last.Left) { '  ·  скасовано' } else { '' }
            & $setPulse 'last' "$($last.Time.ToString('dd.MM HH:mm'))  ·  пунктів: $($last.Count)$tail" $Theme.Muted $true 'Переглянути, що змінилося, або повернути'
        } else { & $setPulse 'last' 'Ще нічого не змінювали' $Theme.Muted $false '' }
        $need = Get-RestartNeed $runs
        $names = @($need.Keys | ForEach-Object { $itemByKey[$_].Q -replace '\s*\[[^\]]+\]\s*$', '' })
        if ($names.Count) { & $setPulse 'restart' "Потрібне для змін: $($names.Count)" $Theme.Warn $true "Чекають на перезавантаження:`n$($names -join "`n")" }
        elseif ($need.Windows) { & $setPulse 'restart' 'Його просить Windows' $Theme.Warn $true 'Windows завершує оновлення або встановлення компонентів' }
        elseif ($need.Known) { & $setPulse 'restart' 'Не потрібне' $Theme.Muted $false '' }
        else { & $setPulse 'restart' 'Не вдалося перевірити' $Theme.Muted $false '' }
    }
    $pulse.last.Button.Add_Click({ $ui.BtnUndo.RaiseEvent((New-Object Windows.RoutedEventArgs ([Windows.Controls.Primitives.ButtonBase]::ClickEvent))) })
    $restartPc = {
        param([string]$Why)
        if (-not $runState.Done) { return }
        $answer = Show-Msg "$Why`n`nЗбережіть відкриті документи. Перезавантажити ПК зараз?" 'Перезавантаження' 'Choice:Перезавантажити!Пізніше' 'Warning'
        # без примусу: Windows сама скаже, якщо якась програма має незбережені дані
        if ($answer -eq 'Перезавантажити') { Start-Process shutdown.exe -ArgumentList '/r /t 0' -WindowStyle Hidden }
    }
    $pulse.restart.Button.Add_Click({ & $restartPc $this.ToolTip })
    $script:Changes = 0; $script:OnTweaks = $false; 
    # Queue: що ще перевірити, Need: що потрібно першим, Go: кнопка, яка на це чекає, At: коли закінчилася остання повна перевірка
    $load = @{ On = $true; First = $true; Queue = New-Object Collections.ArrayList; Need = @(); Go = $null; Press = $null; Waited = $false; Slow = $false; Changed = $false; At = $null }
    # перевірки, які не терміново потрібні: по одній, коли програма вільна
    $later = New-Object Collections.ArrayList
    $laterTimer = New-Object Windows.Threading.DispatcherTimer
    $laterTimer.Interval = [TimeSpan]::FromMilliseconds(500)
    $laterTimer.Add_Tick({
        if (-not $later.Count) { $laterTimer.Stop(); return }
        if (-not $runState.Done -or $load.On -or $BackWork.N -or (Get-Date) -lt $later[0].At) { return }
        $next = $later[0]; $later.RemoveAt(0); & $next.Do
    })
    $dropLater = { param([string]$Key) foreach ($x in @($later | Where-Object { $_.K -eq $Key })) { $later.Remove($x) } }
    $addLater = { param([string]$Key, [int]$Seconds, [scriptblock]$Do) & $dropLater $Key; [void]$later.Add(@{ K = $Key; At = (Get-Date).AddSeconds($Seconds); Do = $Do }); $laterTimer.Start() }
    # базовий набір: пункти, які радимо майже кожному. Чого перевірити не вдалося, того самі не позначаємо
    $avoid = { param($k) $useless.ContainsKey($k) -or $unsure.ContainsKey($k) -or $pcNotes.ContainsKey($k) -or ($script:IsLaptop -and $laptopNotes.ContainsKey($k)) }
    $baseKeys = { @($Items | Where-Object { $_.D -eq 1 -and $boxes.ContainsKey($_.K) -and -not (& $avoid $_.K) } | ForEach-Object { $_.K }) }
    $showOverview = {
        $lost = @($script:Lost).Count
        $ui.NoteHead.Visibility = if ($lost -or $ui.Notices.Children.Count) { 'Visible' } else { 'Collapsed' }
        foreach ($n in $navs) { if ($n.Cat.Page -eq 'overview') { & $setBadge $n ($ui.Notices.Children.Count + [int]($lost -gt 0)) } }
        $keys = @(& $baseKeys); $ok = @($keys | Where-Object { $applied[$_] }).Count; $todo = $keys.Count - $ok
        if ($script:Loading) {
            if (-not $checked.Count) { $ui.BaseNow.Text = '0'; $ui.BaseTotal.Text = "/$($allKeys.Count)"; Set-Dial $ui.BaseArc 0 }
            $ui.BaseCap.Text = 'перевірено'; $ui.BaseText.Text = 'Перевіряю налаштування Windows. Це займе кілька секунд.'; $ui.BtnBase.Content = 'Переглянути зміни (00)'; $ui.BtnBase.Visibility = 'Hidden'; return
        }
        $ui.BaseNow.Text = "$ok"; $ui.BaseTotal.Text = "/$($keys.Count)"; $ui.BaseCap.Text = 'базовий набір'; Set-Dial $ui.BaseArc ($ok / [Math]::Max(1, $keys.Count))
        # місце під кнопку лишається: сторінка не стрибає
        $ui.BtnBase.Visibility = if ($todo) { 'Visible' } else { 'Hidden' }
        $ui.BtnBase.IsEnabled = $runState.Done -and -not $load.Go
        $ui.BtnBase.Content = if ($load.Go -eq $ui.BtnBase) { 'Перевіряю…' } else { "Переглянути зміни ($todo)" }
        & $showCheck
        $ui.BaseText.Text = if ($todo) { 'Радимо майже кожному. Спершу побачите список, без вашої згоди нічого не зміниться.' } else { 'Базовий набір застосовано повністю. Решту вибирайте за бажанням у розділах.' }
        if ($unsure.Count) { $ui.BaseText.Text += " Не вдалося перевірити: $($unsure.Count), їх покаже фільтр у розділах." }
    }
    # коли перевірено, скільки ще перевіряти, і кнопка «Перевірити ще раз»
    $showCheck = {
        $ui.CheckText.Visibility = $ui.BtnCheck.Visibility = if ($script:Loading) { 'Hidden' } else { 'Visible' }
        if ($script:Loading) { return }
        $ui.CheckText.Text = if (-not $load.At) { 'Показано стан, який був раніше' } elseif ($load.On) { "Показано стан, перевірений $(Format-CheckTime $load.At)" } else { "Перевірено $(Format-CheckTime $load.At)" }
        $ui.BtnCheck.Content = if ($load.On) { "Перевіряю: $($checked.Count) з $($allKeys.Count)" } else { 'Перевірити ще раз' }
        # під час перевірки це просто напис: сіра напівпрозора кнопка читалася б погано
        $ui.BtnCheck.IsHitTestVisible = $ui.BtnCheck.Focusable = -not $load.On; $ui.BtnCheck.IsEnabled = $runState.Done
        $ui.BtnCheck.Foreground = Get-Ink $(if ($load.On) { $Theme.Muted } else { $Theme.AccentText })
    }
    $ui.BtnCheck.Add_Click({
        if ($load.On -or -not $runState.Done) { return }
        $checked.Clear(); $useless.Clear(); $neverUse.Clear(); $now = Get-UselessTweaks
        foreach ($k in $now.Keys) { $useless[$k] = $neverUse[$k] = $now[$k] }
        $script:FeatureStateCache = $null; $script:ComputerSystemCache = $null
        & $startCheck; & $refresh
    })
    # Чи можна вже діяти з цими пунктами. Якщо котрийсь показує минулий стан, перевіряємо його першим, а кнопка спрацює сама
    $ensure = {
        param([string[]]$Keys, $Button)
        $need = @($Keys | Where-Object { $_ -and -not $checked[$_] })
        if (-not $need.Count) { return $true }
        $load.Need = $need; $load.Go = $Button
        foreach ($k in $need) { $load.Queue.Remove($k); $load.Queue.Insert(0, $k) }
        & $refresh | Out-Null
        return $false
    }
    $ui.BtnBase.Add_Click({
        $picked = @($boxes.Keys | Where-Object { [bool]$boxes[$_].IsChecked -ne [bool]$applied[$_] })
        if (-not (& $ensure (@($Items | Where-Object { $_.D -eq 1 -and $boxes.ContainsKey($_.K) } | ForEach-Object { $_.K }) + $picked) $ui.BtnBase)) { return }
        $bulk.On = $true
        $new = @(& $baseKeys | Where-Object { -not $applied[$_] -and -not $boxes[$_].IsChecked })
        foreach ($k in $new) { $boxes[$k].IsChecked = $true }
        $bulk.On = $false; & $refresh
        $ui.BtnApply.RaiseEvent((New-Object Windows.RoutedEventArgs ([Windows.Controls.Primitives.ButtonBase]::ClickEvent)))
        # передумали: повертаємо вибір, який був до цієї кнопки
        if ($runState.Done) { $bulk.On = $true; foreach ($k in $new) { $boxes[$k].IsChecked = $false }; $bulk.On = $false; & $refresh }
    })
    $goPage = {
        param([string]$Title, [string]$View = '')
        foreach ($n in $navs) {
            if ($n.Cat.T -ne $Title) { continue }
            if ($View) { if ($n.Cat.Page -eq 'apps') { $script:AppView = $View } else { $script:MaintView = $View } }
            if ($n.Button.IsChecked) { & $filter } else { $n.Button.IsChecked = $true }
        }
    }
    # назва програми вгорі ліворуч веде на «Головну», навіть зі списку знайденого чи вибраного
    [Windows.Automation.AutomationProperties]::SetName($ui.BtnHome, 'Відкрити «Головну»')
    $ui.BtnHome.Add_Click({ $script:OnlyPicked = $false; $ui.Search.Text = ''; & $goPage 'Головна' })
    # --- пошук по всій програмі: сторінки, інструменти й проблеми, а не лише твіки
    # T: назва, D: де це, W: інші слова, за якими шукають, P і V: сторінка та вкладка, Go: що зробити після переходу
    $places = @(
        foreach ($c in $CleanList) { @{ T = $c.T; D = 'Інструменти › Очищення'; W = 'очищення диска, звільнити місце, сміття'; P = 'Інструменти'; V = 'clean' } }
        @{ T = 'Вікно «Очищення диска» Windows'; D = 'Інструменти › Очищення'; W = 'cleanmgr, попередня версія Windows, Windows.old'; P = 'Інструменти'; V = 'clean'; Go = { $ui.Scroll.UpdateLayout(); $ui.Scroll.ScrollToEnd() } }
        @{ T = 'Старі файли оновлень'; D = 'Інструменти › Очищення'; W = 'WinSxS, DISM, сховище компонентів'; P = 'Інструменти'; V = 'clean'; Go = { $ui.Scroll.UpdateLayout(); $ui.Scroll.ScrollToEnd() } }
        @{ T = 'Стан дисків'; D = 'Інструменти › Диски'; W = "здоров'я, SSD, HDD, температура, знос, SMART"; P = 'Інструменти'; V = 'disks' }
        @{ T = 'Що займає місце на диску'; D = 'Інструменти › Диски'; W = 'найбільші папки, великі файли, розмір'; P = 'Інструменти'; V = 'disks' }
        @{ T = 'Контроль облікових записів (UAC)'; D = 'Система'; W = 'сповіщення, права адміністратора, запит'; P = 'Система'; Go = { if (& $filterCount) { & $resetFilter }; & $jumpTo $ui.UacPanel } }
        @{ T = 'Каталог програм'; D = 'Програми › Каталог'; W = 'встановити програму, winget, оновити програми, завантажити'; P = 'Програми'; V = 'catalog' }
        @{ T = 'Встановлені програми'; D = 'Програми › Встановлені'; W = 'видалити програму, деінсталятор, залишки'; P = 'Програми'; V = 'installed' }
        @{ T = 'Автозавантаження'; D = 'Програми › Автозавантаження'; W = 'автозапуск, запускається разом із Windows, вхід, планувальник'; P = 'Програми'; V = 'startup' }
        foreach ($s in $SetupSteps) { @{ T = $s.T -replace '^\d+\.\s*', ''; D = 'Інструменти › Після інсталяції'; W = 'драйвери, нова Windows, перевстановлення'; P = 'Інструменти'; V = 'setup' } }
        @{ T = 'Копія драйверів'; D = 'Інструменти › Після інсталяції'; W = 'зберегти драйвери, повернути драйвери, флешка'; P = 'Інструменти'; V = 'setup' }
        @{ T = 'Ремонт Windows Update'; D = 'Щось не працює?'; W = 'оновлення не встановлюються, кеш оновлень'; P = 'Щось не працює?' }
        @{ T = 'Перевірка системних файлів'; D = 'Щось не працює?'; W = 'SFC, DISM, пошкоджені файли'; P = 'Щось не працює?' }
        foreach ($p in $ProblemList) { @{ T = $p.T; D = 'Щось не працює?'; W = 'проблема, помилка'; P = 'Щось не працює?'; Id = $p.K; Go = { param($Place) foreach ($h in $script:HelpCards) { if ($h.Problem.K -eq $Place.Id) { $h.Card.IsExpanded = $true; & $jumpTo $h.Card } } } } }
        @{ T = 'Історія змін'; D = 'Налаштування'; W = 'відкат, повернути, скасувати зміни'; P = 'Налаштування' }
        @{ T = 'Готові набори твіків'; D = 'Кнопка «Готові набори» на «Головній»'; W = 'ігровий ПК, ноутбук, слабкий ПК, приватність, профіль, пресет'; Go = { & $openSets } }
        @{ T = 'Резервні копії'; D = 'Налаштування'; W = 'застосувати копію, переглянути твіки, експорт, імпорт, перенести налаштування'; P = 'Налаштування'; Go = { $ui.BackupBox.IsExpanded = $true; & $jumpTo $ui.BackupBox } }
        @{ T = 'Журнали роботи'; D = 'Налаштування'; W = 'лог, що робила програма'; P = 'Налаштування'; Go = { $ui.HistoryBox.IsExpanded = $true; & $jumpTo $ui.HistoryBox } }
        @{ T = "Про комп'ютер"; D = 'Налаштування'; W = "процесор, відеокарта, пам'ять, версія Windows, характеристики"; P = 'Налаштування'; Go = { $ui.SystemBox.IsExpanded = $true; & $jumpTo $ui.SystemBox } }
        @{ T = 'Повідомити про помилку'; D = 'Налаштування'; W = 'звіт, GitHub, зворотний зв''язок'; P = 'Налаштування' }
        @{ T = 'Було / стало'; D = 'Головна'; W = 'час запуску Windows, пам''ять, процеси, порівняння, результат, швидкість'; Go = { & $openCompare } }
        @{ T = 'Мова інтерфейсу'; D = 'Кнопка з глобусом угорі праворуч'; W = 'англійська, українська, language, English'; Go = { $ui.LangPopup.IsOpen = $true } }
    )
    $openPlace = {
        param($Place)
        $ui.Search.Text = ''; $searchTimer.Stop()
        if ($Place.P) { & $goPage $Place.P ([string]$Place.V) } else { & $filter }
        if ($Place.Query) { $ui.Search.Text = $Place.Query; $searchTimer.Stop(); & $filter }
        if ($Place.Go) { & $Place.Go $Place }
    }
    # апостроф у запиті буває різний
    $plain = { param([string]$Text) $Text -replace "[\u2019\u02BC``]", "'" }
    # показує знайдені місця над твіками; повертає, скільки їх
    $showFound = {
        param([string]$Query)
        $ui.FoundPanel.Children.Clear()
        $clean = & $plain $Query; $words = @($clean -split '\s+' | Where-Object { $_ })
        # одна літера є майже всюди
        if ($clean.Length -lt 2) { return 0 }
        $has = { param([string]$Text) $all = & $plain $Text; foreach ($w in $words) { if ($all.IndexOf($w, [StringComparison]::CurrentCultureIgnoreCase) -lt 0) { return $false } }; $true }
        $near = @($places | Where-Object { & $has $_.T }); $far = @($places | Where-Object { $_ -notin $near -and (& $has "$($_.T) $($_.D) $($_.W)") })
        $apps = @($script:AppList | Where-Object { & $has "$($_.Name) $(Get-Phrase $_.Description)" }).Count
        $list = @($near + $far | Select-Object -First 6)
        if ($apps) { $list += @{ T = "Програми в каталозі: $apps"; D = "Показати «$Query» у розділі «Програми»"; P = 'Програми'; V = 'catalog'; Query = $Query } }
        if (-not $list.Count) { return 0 }
        $head = New-Text 'Сторінки та інструменти' $Theme.Soft 14; $head.FontWeight = 'SemiBold'; $head.Margin = '4,8,0,8'
        [void]$ui.FoundPanel.Children.Add($head)
        foreach ($p in $list) {
            $b = New-Object Windows.Controls.Button
            $b.Style = $win.FindResource('Tile'); $b.Tag = $p; $b.Margin = '0,0,0,4'; $b.Padding = '16,9'
            $line = New-Object Windows.Controls.DockPanel
            $go = New-Text '›' $Theme.Muted 16; $go.Margin = '12,0,0,0'; $go.VerticalAlignment = 'Center'; [Windows.Controls.DockPanel]::SetDock($go, 'Right')
            $text = New-Object Windows.Controls.StackPanel
            [void]$text.Children.Add((New-Text $p.T $Theme.Text 14)); [void]$text.Children.Add((New-Text $p.D $Theme.Muted 13))
            [void]$line.Children.Add($go); [void]$line.Children.Add($text); $b.Content = $line
            [Windows.Automation.AutomationProperties]::SetName($b, "$($p.T). $($p.D)")
            $b.Add_Click({ & $openPlace $this.Tag })
            [void]$ui.FoundPanel.Children.Add($b)
        }
        return $list.Count
    }
    # картка ПК: рядки сталої висоти, значення з'являються після перевірки у фоні
    $showPc = {
        $info = $script:PcInfo
        if (-not $info) { return }
        $cpu = if ($info.Cpu) { "$($info.Cpu)$(if ($info.Cores) { "  ·  ядер: $($info.Cores)" })" } else { 'Процесор не визначено' }
        $gpu = if ($info.Gpu) { $info.Gpu } else { 'Відеокарту не визначено' }
        $ram = if ($info.Ram) { "$([Math]::Round($info.Ram / 1GB)) ГБ$(if ($info.RamKind) { " $($info.RamKind)" })" } else { '' }
        $pc.Title.Text = if ($info.Cpu) { ([string]$info.Cpu -replace '^(AMD|Intel\(R\)|Intel)\s+(?=\S+\s)' -replace '\((R|TM)\)' -replace '\s+(CPU|\d+-Core|Processor|with Radeon|@).*$' -replace '\s+', ' ').Trim() } else { $cpu }
        $pc.Text.Text = @(($gpu -replace '^(NVIDIA|AMD|Intel\(R\))\s+'), $ram | Where-Object { $_ }) -join '  ·  '
        $full = @("$(Get-WindowsName) $($script:WinLabel)", $cpu, $gpu, "$ram$(if ($info.RamSpeed) { "  ·  $($info.RamSpeed) МТ/с" })", $(if ($info.Size) { "$($info.Disk) вільно $(Format-Size $info.Free) з $(Format-Size $info.Size)" }) | Where-Object { $_ })
        $pc.Button.ToolTip = $full -join "`n"
        [Windows.Automation.AutomationProperties]::SetName($pc.Button, $full -join '. ')
    }
    $checkPc = { Start-Background $PcCheck @() { param($Result) if ($Result.Count) { $script:PcInfo = $Result[0] }; & $showPc; & $keepState } @() $null 60 }
    & $showPc
    # вільне місце на системному диску Windows каже миттєво
    $showFree = {
        try {
            $d = New-Object IO.DriveInfo $env:SystemDrive
            $tileText['disk'].Text = "$env:SystemDrive вільно $(Format-Size $d.AvailableFreeSpace) з $(Format-Size $d.TotalSize)"
            if ($script:PcInfo) { $script:PcInfo.Free = $d.AvailableFreeSpace }
        } catch { }
    }
    $checkDisks = {
        & $dropLater 'disks'
        Start-Background $DiskCheck @() {
            param($Result)
            $script:DiskData = $Result
            $main = $Result | Where-Object { $_.Kind -eq 'volume' -and $_.Name -eq $env:SystemDrive } | Select-Object -First 1
            if ($main) { $tileText['disk'].Text = "$($main.Name) вільно $(Format-Size $main.Free) з $(Format-Size $main.Size)" }
            # процесор, відеокарта й пам'ять не змінилися: оновлюємо лише вільне місце
            if ($main -and $script:PcInfo -and $script:PcInfo.Disk -eq $main.Name -and $script:PcInfo.Free -ne $main.Free) { $script:PcInfo.Free = $main.Free; & $showPc }
            Show-DiskInfo $ui.DiskPanel $Result
            if (-not $script:SpaceView) {
                $names = @($Result | Where-Object { $_.Kind -eq 'volume' } | ForEach-Object { $_.Name })
                Show-SpacePage $ui.SpacePanel $(if ($names.Count) { $names } else { @($env:SystemDrive) })
            }
            foreach ($old in @($ui.Notices.Children | Where-Object { $_.Uid -like 'disk*' })) { $ui.Notices.Children.Remove($old) }
            # поки є про що попередити, перевіряємо щоразу
            $script:Daily.Disks = if (@($Result).Count -and -not @(Get-DiskWarnings $Result).Count) { (Get-Date).ToString('s') } else { '' }
            & $keepState
            $n = 0
            foreach ($text in @(Get-DiskWarnings $Result)) {
                & $showNotice "disk$n" "⚠ $text" $Theme.Warn $null { & $goPage 'Інструменти' 'disks' }
                $n++
            }
        } @() $null 90
    }
    [void]$ui.DiskPanel.Children.Add((New-Text 'Перевіряю диски…' $Theme.Muted 13))
    # налаштування, які діяли минулого разу, а тепер ні
    $showLost = {
        $script:Lost = @($script:Lost | Where-Object { -not $applied[$_] })
        $names = @($script:Lost | ForEach-Object { "•  $($itemByKey[$_].Q -replace '\s*\[[^\]]+\]\s*$', '')" })
        $more = $names.Count - 6
        if ($more -gt 1) { $names = @($names | Select-Object -First 6) + "та ще $more" }
        $ui.LostList.Text = $names -join "`n"
        $ui.LostTitle.Text = if ($script:LostUpdated) { "Після оновлення Windows перестали діяти налаштування: $($script:Lost.Count)" } else { "Перестали діяти налаштування: $($script:Lost.Count). Їх могла змінити Windows, інша програма або ви самі." }
        $ui.LostBox.Visibility = $ui.BtnReset.Visibility = if ($script:Lost.Count) { 'Visible' } else { 'Collapsed' }
        $ui.BtnReset.Content = "⚠ Скинуто: $($script:Lost.Count)"; $ui.BtnLost.Content = "Повернути всі ($($script:Lost.Count))"
        & $showOverview
    }
    # для наступного запуску: він покаже цей стан одразу
    $keepState = {
        if ($script:Loading -or -not $load.At) { return }
        $odd = @{}; foreach ($k in $useless.Keys) { if (-not $neverUse.ContainsKey($k)) { $odd[$k] = $useless[$k] } }
        Save-LastState @{ At = $load.At; Applied = @($applied.Keys | Where-Object { $applied[$_] }); Unsure = $unsure; Useless = $odd; Picks = Get-PicksFor $allKeys; Laptop = $script:IsLaptop; Pc = $script:PcInfo; Daily = $script:Daily }
    }
    # чого цього разу не вдалося перевірити, те пам'ятаємо таким, як було
    $rememberState = { Save-TweakState (@($applied.Keys | Where-Object { $applied[$_] }) + @($script:Lost) + @($script:Held | Where-Object { $unsure.ContainsKey($_) })) }
    $ui.BtnLostKeep.Add_Click({ $script:Lost = @(); & $showLost; & $rememberState })
    # Повертає лише скинуті твіки з тими самими варіантами, що діяли. Решти позначок не чіпає.
    # Ці зміни людина вже схвалила раніше, тому без списку й точки відновлення; видалення програм завжди питає
    $returnLost = {
        param([bool]$Ask, $Button)
        if (-not $runState.Done -or -not (& $ensure $script:Lost $Button)) { return }
        & $showLost
        $keys = @($script:Lost)
        if (-not $keys.Count) { return }
        $was = @{}; foreach ($k in $keys) { $was[$k] = [bool]$boxes[$k].IsChecked }
        $old = @{}; foreach ($k in $Choices.Keys) { if ($k -in $keys) { $old[$k] = Get-Pick $k } }
        $wide = $Ask -or @($keys | Where-Object { $OneWayItems[$_] }).Count
        if ($wide) {
            $script:EdgeData = $false; $script:PlanPicks = @{} + $script:LostPicks
            try { $plan = @(& $planOf $keys @() @()) } finally { $script:PlanPicks = @{} }
            $choice = Show-ChangePlan 'Повернути скинуті налаштування' 'Вони діяли на цьому ПК, але перестали. Зніміть позначки з того, що повертати не треба.' $plan
            if (-not $choice) { return }
            $keys = @($choice.Keys)
        }
        $bulk.On = $true
        foreach ($k in $keys) { if ($script:LostPicks -and $script:LostPicks.ContainsKey($k)) { & $setPick $k $script:LostPicks[$k] }; $boxes[$k].IsChecked = $true }
        $bulk.On = $false
        & $applyKeys $keys @() (-not $wide)
        # передумали в одному з наступних вікон
        if ($runState.Done) { $bulk.On = $true; foreach ($k in $keys) { if ($old.ContainsKey($k)) { & $setPick $k $old[$k] }; $boxes[$k].IsChecked = $was[$k] }; $bulk.On = $false }
        & $refresh
    }
    $ui.BtnLost.Add_Click({ & $returnLost $false $ui.BtnLost })
    $ui.BtnLostPick.Add_Click({ & $returnLost $true $ui.BtnLostPick })
    $ui.BtnReset.Add_Click({
        if (-not $runState.Done -or -not @($script:Lost).Count) { return }
        $why = if ($script:LostUpdated) { 'Після оновлення Windows ці налаштування перестали діяти.' } else { 'Ці налаштування діяли, а тепер ні. Їх могла змінити Windows, інша програма або ви самі.' }
        $names = @($script:Lost | ForEach-Object { "•  $($itemByKey[$_].Q -replace '\s*\[[^\]]+\]\s*$', '')" })
        $note = @{ T = 'Буде повернено лише їх. Точку відновлення не створюю, але зміни запишу в «Історію змін».'; C = $Theme.Muted }
        switch (Show-QuickAsk "Скинуто налаштувань: $($script:Lost.Count)" $why ($names + $note) @(@{ T = 'Пізніше' }, @{ T = 'Вибрати…'; V = 'pick' }, @{ T = "Повернути всі ($($script:Lost.Count))"; V = 'all'; Main = $true })) {
            'all'  { & $returnLost $false $ui.BtnLost }
            'pick' { & $returnLost $true $ui.BtnLostPick }
        }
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
        & $showNotice 'update' "Завантажую $($r.Version)…" $Theme.AccentText $r $startUpdate
        Start-Background $UpdateDownload @($r.File, $r.Sha256, $r.Version, (Join-Path $Root 'Data\Update')) {
            param($Result)
            $script:Updating = $false
            $r = $script:UpdateInfo
            & $showNotice 'update' "Оновити до $($r.Version)" $Theme.AccentText $r $startUpdate
            if (-not $Result.Count -or -not $Result[0].Ok) { (Show-Msg "Оновлення не вдалося. $($Result[0].Text)" 'ApexTune' 'OK' 'Warning') | Out-Null; return }
            if (-not $runState.Done) { (Show-Msg 'Архів завантажено. Натисніть «Оновити» ще раз, коли завершиться поточне завдання.' 'ApexTune' 'OK' 'Information') | Out-Null; return }
            try { Start-UpdateInstall; $win.Close() } catch { (Show-Msg "Оновлення не вдалося: $($_.Exception.Message)" 'ApexTune' 'OK' 'Error') | Out-Null }
        }
    }
    $report = {
        $win.Cursor = 'Wait'
        try { Show-ProblemReport @($applied.Keys | Where-Object { $applied[$_] }) -Unknown @($unsure.Keys) -Note $(if ($runState.File) { "$($actionNames[$runState.Action]): $($ui.RunStep.Text)" }) } finally { $win.Cursor = $null }
    }
    $ui.BtnReport.Add_Click({ & $report }); $ui.RunReport.Add_Click({ & $report })
    # --- Налаштування: дані читаємо лише тоді, коли відповідний блок відкрито
    $ui.AboutText.Text = "ApexTune $(Get-ShownVersion $AppVersion) · by GeHi"
    $backupHint = New-Text 'ApexTune сам зберігає копію перед кожним застосуванням. Виберіть копію, щоб застосувати її одразу або спершу переглянути твіки.' $Theme.Muted 13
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
    $readBackup = {
        param([string]$Path)
        $data = Get-Content -LiteralPath $Path -Raw -Encoding UTF8 -ErrorAction Stop | ConvertFrom-Json
        if ($data.App -ne 'ApexTune' -or ($null -eq $data.Applied -and $null -eq $data.Selected -and $null -eq $data.PendingSelection)) { throw 'Некоректний файл бекапу ApexTune.' }
        # копія пам'ятає, що діяло; якщо цього немає, беремо позначене
        return @{ Data = $data; Keys = @($(if ($null -ne $data.Applied) { $data.Applied } elseif ($null -ne $data.Selected) { $data.Selected } else { $data.PendingSelection })) }
    }
    # вибрана копія: застосувати одразу або спершу переглянути її твіки за вкладками
    $useBackup = {
        param([bool]$Look)
        $tag = if ($backupList.SelectedItem) { $backupList.SelectedItem.Tag }
        if (-not $tag -or $tag.Kind -ne 'json' -or -not $runState.Done -or $load.On) { return }
        try {
            $copy = & $readBackup $tag.Path
            if (-not $Look) {
                $file = & $readImport $copy.Data $copy.Keys
                $lines = @("Увімкнеться: $($file.New.Count)", "Уже діє: $($file.Same.Count)")
                if ($file.Dead.Count) { $lines += "Не діє у вашій Windows: $($file.Dead.Count)" }
                $more = $file.Off.Count + $file.Stuck.Count
                if ($more) { $lines += @{ T = "Діє зараз, але немає в копії: $more. Ці твіки лишаться. Вимкнути їх можна в «Переглянути твіки»."; C = $Theme.Muted } }
                $named = { param($List) @($List | ForEach-Object { $itemByKey[$_].Q -replace '\s*\[[^\]]+\]\s*$', '' }) -join '; ' }
                $final = @($file.New | Where-Object { $OneWayItems[$_] }); $own = @($file.New | Where-Object { $_ -notin $final -and ((& $avoid $_) -or $itemByKey[$_].RecType -eq 'no') })
                if ($final.Count) { $lines += @{ T = "✕ Не можна повернути: $(& $named $final)."; C = $Theme.Bad } }
                if ($own.Count) { $lines += @{ T = "⚠ Варто переглянути перед застосуванням: $(& $named $own)."; C = $Theme.Warn } }
                if ($script:OtherUser) { $lines += @{ T = "⚠ $script:OtherUser"; C = $Theme.Warn } }
                foreach ($a in @(Get-ApplyAlerts)) { $lines += @{ T = $a; C = $Theme.Warn } }
                $ways = @(@{ T = 'Скасувати' }, @{ T = 'Переглянути твіки'; V = 'look'; Main = -not $file.New.Count })
                if ($file.New.Count) { $ways += @{ T = "Застосувати ($($file.New.Count))"; V = 'go'; Main = $true } } else { $lines = @('Усе, що може дати ця копія, уже діє. Застосовувати нічого.') + @($lines | Select-Object -Skip 1) }
                $answer = Show-QuickAsk 'Застосувати копію?' (& $fileAge $copy.Data) $lines $ways
                if (-not $answer) { return }
                if ($answer -eq 'go') { & $useImport @{ Action = 'apply'; Keys = $file.New; Back = @() }; return }
            }
            $choice = & $showImport 'Твіки з резервної копії' $copy.Data $copy.Keys
            if ($choice) { & $useImport $choice }
        } catch { (Show-Msg $_.Exception.Message 'Помилка бекапу' 'OK' 'Error') | Out-Null } finally { $bulk.On = $false }
    }
    $useBackupBtn = New-Object Windows.Controls.Button; $useBackupBtn.Content = 'Застосувати'; $useBackupBtn.Margin = '0,10,8,0'; $useBackupBtn.Background = Get-Ink $Theme.Accent; $useBackupBtn.Foreground = Get-Ink $Theme.OnAccent
    $useBackupBtn.ToolTip = 'Увімкнути твіки з вибраної копії. Спершу покажу, скільки їх'
    $lookBackupBtn = New-Object Windows.Controls.Button; $lookBackupBtn.Content = 'Переглянути твіки'; $lookBackupBtn.Margin = '0,10,8,0'
    $lookBackupBtn.ToolTip = 'Усі твіки вибраної копії за вкладками. Подвійне клацання по копії робить те саме'
    $useBackupBtn.Add_Click({ & $useBackup $false }); $lookBackupBtn.Add_Click({ & $useBackup $true })
    $backupList.Add_MouseDoubleClick({ & $useBackup $true })
    $showBackupBtns = { $useBackupBtn.IsEnabled = $lookBackupBtn.IsEnabled = [bool]($backupList.SelectedItem -and $backupList.SelectedItem.Tag.Kind -eq 'json') }
    $backupList.Add_SelectionChanged({ & $showBackupBtns }); & $showBackupBtns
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
                Unknown = @($unsure.Keys | Sort-Object)
                Selected = @($boxes.Keys | Where-Object { $boxes[$_].IsChecked } | Sort-Object)
                Choices = Get-PicksFor @($boxes.Keys | Where-Object { $boxes[$_].IsChecked })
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
            if (-not $runState.Done) { return }
            $dlg = New-Object Microsoft.Win32.OpenFileDialog
            $dlg.Filter = 'ApexTune Backup (*.json)|*.json'
            if (-not $dlg.ShowDialog()) { return }
            $copy = & $readBackup $dlg.FileName
            $choice = & $showImport 'Імпорт копії налаштувань' $copy.Data $copy.Keys
            if (-not $choice) { return }
            $null = New-Item -ItemType Directory -Path $BackupRoot -Force
            $destName = if ([IO.Path]::GetFileName($dlg.FileName) -like 'Settings_*.json') { [IO.Path]::GetFileName($dlg.FileName) } else { "Settings_import_$(Get-Date -Format 'yyyyMMdd_HHmmss').json" }
            $destPath = Join-Path $BackupRoot $destName
            if ([IO.Path]::GetFullPath($dlg.FileName) -ne [IO.Path]::GetFullPath($destPath)) { Copy-Item -LiteralPath $dlg.FileName -Destination $destPath -Force -ErrorAction Stop }
            & $refreshBackups
            & $useImport $choice
        } catch {
            (Show-Msg $_.Exception.Message 'Помилка імпорту' 'OK' 'Error') | Out-Null
        } finally { $bulk.On = $false }
    })
    $openBackupBtn = New-Object Windows.Controls.Button; $openBackupBtn.Content = 'Відкрити папку'; $openBackupBtn.Margin = '0,10,0,0'; $openBackupBtn.Background = $brush.ConvertFromString('Transparent')
    $openBackupBtn.Add_Click({ if (Test-Path -LiteralPath $BackupRoot) { Start-Process explorer.exe -ArgumentList @($BackupRoot) } })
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
    $backupUse = New-Object Windows.Controls.WrapPanel
    foreach ($b in $useBackupBtn, $lookBackupBtn) { [void]$backupUse.Children.Add($b) }
    foreach ($el in $backupHint, $backupList, $backupUse, $backupBtns) { [void]$ui.BackupPanel.Children.Add($el) }

    $actionNames = @{ apply = 'Застосування'; revert = 'Відкат вибраного'; undo = 'Відкат змін'; restore = 'Повний відкат'; setup = 'Після інсталяції'; install = 'Встановлення програм'; update = 'Оновлення програм'; updateall = 'Оновлення всіх програм'; clean = 'Очищення диска'; winsxs = 'Старі файли оновлень'; uninstall = 'Видалення програми'; cleanup = 'Прибирання залишків'; driversave = 'Копія драйверів'; driverload = 'Повернення драйверів'; fixupdate = 'Ремонт Windows Update'; edgeback = 'Повернення Edge' }
    $loadHistory = {
        $ui.HistoryList.Items.Clear()
        $ui.HistoryText.Text = 'Виберіть запис ліворуч, щоб побачити журнал.'
        $rows = @(); $linked = @()
        foreach ($f in @(Get-ChildItem -LiteralPath $LogDir -Filter '*_run_*.json' -File -ErrorAction SilentlyContinue)) {
            try { $meta = Get-Content -LiteralPath $f.FullName -Raw -Encoding UTF8 -ErrorAction Stop | ConvertFrom-Json } catch { continue }
            $name = if ($actionNames[[string]$meta.Action]) { $actionNames[[string]$meta.Action] } else { [string]$meta.Action }
            if ($meta.LogFile) { $linked += [string]$meta.LogFile }
            $rows += @{ Time = $f.LastWriteTime; Text = $name; Bad = ($meta.Errors -gt 0); Meta = $meta; Log = [string]$meta.LogFile }
        }
        # старі журнали, для яких немає запису про запуск
        foreach ($f in @(Get-ChildItem -LiteralPath $LogDir, $Root -Filter 'ApexTune_*.txt' -File -ErrorAction SilentlyContinue | Where-Object { $_.FullName -notin $linked })) {
            $rows += @{ Time = $f.LastWriteTime; Text = $f.BaseName; Bad = $false; Meta = $null; Log = $f.FullName }
        }
        foreach ($r in @($rows | Sort-Object { $_.Time } -Descending)) {
            $it = New-Object Windows.Controls.ListBoxItem
            $it.Content = New-Text "$($r.Time.ToString('dd.MM HH:mm'))  ·  $($r.Text)$(if ($r.Bad) { '  ·  є помилки' })" $(if ($r.Bad) { $Theme.Warn } else { $Theme.Text }) 13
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
    $ui.BtnLogs.Add_Click({ if (Test-Path -LiteralPath $LogDir) { Start-Process explorer.exe -ArgumentList @($LogDir) } })

    $SystemScan = {
        # окремі запити: помилка другорядного не ламає всього блоку
        $os = Get-CimInstance -ClassName Win32_OperatingSystem -ErrorAction Stop
        $cs = Get-CimInstance -ClassName Win32_ComputerSystem -ErrorAction Stop
        $cpu = Get-CimInstance -ClassName Win32_Processor -ErrorAction Stop | Select-Object -First 1
        $gpu = @(Get-CimInstance -ClassName Win32_VideoController -ErrorAction SilentlyContinue | ForEach-Object { $_.Name }) -join '; '
        $disk = Get-CimInstance -ClassName Win32_LogicalDisk -ErrorAction SilentlyContinue | Where-Object { $_.DeviceID -eq 'C:' } | Select-Object -First 1
        $cv = Get-ItemProperty -LiteralPath 'HKLM:\SOFTWARE\Microsoft\Windows NT\CurrentVersion' -ErrorAction SilentlyContinue
        [pscustomobject]@{
            Caption = $os.Caption; Version = $os.Version; Build = $os.BuildNumber; Arch = $os.OSArchitecture; Maker = $cs.Manufacturer; Model = $cs.Model; Gpu = $gpu
            Ubr = if ($null -ne $cv.UBR) { [string]$cv.UBR } else { '—' }; Cpu = if ($cpu) { $cpu.Name } else { '—' }; Ram = [math]::Round(($cs.TotalPhysicalMemory / 1GB), 1)
            Free = if ($disk) { [math]::Round(($disk.FreeSpace / 1GB), 1) } else { '—' }; Disk = if ($disk) { [math]::Round(($disk.Size / 1GB), 1) } else { '—' }
        }
    }
    $loadSystem = {
        if ($script:SystemReady) { return }
        $ui.SystemText.Text = 'Збираю відомості…'
        $script:SystemReady = $true
        Start-Background $SystemScan @() {
            param($Result, $Failure)
            $r = $Result | Select-Object -First 1
            if (-not $r) { $script:SystemReady = $false; $ui.SystemText.Text = "Не вдалося отримати повну інформацію: $(if ($Failure) { $Failure } else { 'Windows не відповіла.' }) Щоб спробувати ще раз, згорніть і знову відкрийте цей блок."; return }
            $ui.SystemText.Text = "Windows: {0} ({1})`nЗбірка: {2}.{3}`nВиробник / модель: {4} {5}`nПроцесор: {6}`nОперативна памʼять: {7:N1} ГБ`nВідеоадаптери: {8}`nДиск C: вільно {9} ГБ з {10} ГБ`nАрхітектура: {11}" -f $r.Caption, $r.Version, $r.Build, $r.Ubr, $r.Maker, $r.Model, $r.Cpu, $r.Ram, $r.Gpu, $r.Free, $r.Disk, $r.Arch
        } $null $null 60
    }
    # відкриті блоки оновлюються щоразу, коли людина заходить на сторінку
    $openSettings = {
        $copies = @(Get-ChildItem -LiteralPath $BackupRoot -Filter 'Settings_*.json' -File -ErrorAction SilentlyContinue) + @(Get-UndoRuns | Where-Object { $_.Rows.Count } | ForEach-Object { Get-Item -LiteralPath $_.File -ErrorAction SilentlyContinue })
        $last = $copies | Sort-Object LastWriteTime -Descending | Select-Object -First 1
        $ui.BackupBox.Tag = if ($last) { "$($copies.Count)  ·  остання $($last.LastWriteTime.ToString('dd.MM.yyyy HH:mm'))" } else { 'ще немає' }
        $runs = @(Get-ChildItem -LiteralPath $LogDir -Filter '*_run_*.json' -File -ErrorAction SilentlyContinue).Count
        $ui.HistoryBox.Tag = if ($runs) { "запусків: $runs" } else { 'ще немає' }
        $ui.SystemBox.Tag = if (-not $script:Loading) { Get-HeaderInfo }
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
            $state = 'Застосовано'; $text, $fg, $bg = '✓ Застосовано', $Theme.AccentText, $Theme.AccentPick
            $tip = if ($key -in $script:Revertable) { 'Зніміть позначку, щоб відкотити цей пункт.' } else { 'Повернути не можна: дія незворотна або її застосовано не через ApexTune.' }
        } elseif ($applied[$key]) { $state = 'Буде відкочено'; $text, $fg, $bg = '↶ Буде відкочено', $Theme.Warn, $Theme.WarnBack }
        if ($key -eq 'EDGEOFF') {
            $edgeBtn.Visibility = if ($applied[$key]) { 'Visible' } else { 'Collapsed' }
            if ($tip) { $tip = 'Щоб повернути Edge, зніміть позначку або натисніть кнопку на картці.' }
        }
        $pill.Child.Text = $text; $pill.Child.Foreground = Get-Ink $fg; $pill.Background = Get-Ink $bg
        $pill.ToolTip = $tip
        $pill.Visibility = if ($text) { 'Visible' } else { 'Collapsed' }
        [Windows.Automation.AutomationProperties]::SetItemStatus($boxes[$key], $state)
        $sm = $stateMarks[$key]
        $word, $color, $back, $about = & $doubt $key
        $sm.Visibility = if ($word) { 'Visible' } else { 'Collapsed' }
        if ($word -and $sm.Child.Text -ne $word) { $sm.Child.Text = $word; $sm.Child.Foreground = Get-Ink $color; $sm.Background = Get-Ink $back; $sm.ToolTip = $about }
    }
    # чому пункт не діє або чому його не перевірено
    $doubt = { param($Key) if ($useless.ContainsKey($Key)) { 'На цьому ПК не діє', $Theme.Muted, $Theme.Raised, $useless[$Key] } elseif ($unsure.ContainsKey($Key)) { 'Не вдалося перевірити', $Theme.Warn, $Theme.WarnBack, $unsure[$Key] } else { '', '', '', '' } }
    # --- панель підказок: що робить пункт, кому потрібен, що перестане працювати
    $infoRow = @{}
    foreach ($t in @(@('state', 0xE946, 'Стан на цьому ПК'), @('what', 0xE945, 'Що робить'), @('who', 0xE77B, 'Кому це потрібно'), @('break', 0xE7BA, 'Що перестане працювати'), @('undo', 0xE7A7, 'Чи можна повернути'), @('tip', 0xE8E1, 'Наша порада'))) {
        $row = New-Object Windows.Controls.DockPanel; $row.Margin = '0,4,0,8'
        $sign = New-Icon $t[1] $Theme.Accent 16; $sign.Width = 27; $sign.Margin = '0,1,0,0'; $sign.VerticalAlignment = 'Top'
        $in = New-Object Windows.Controls.StackPanel
        $name = New-Text $t[2] $Theme.Text 13; $name.FontWeight = 'SemiBold'; $body = New-Text '' $Theme.Soft 13
        [void]$in.Children.Add($name); [void]$in.Children.Add($body); [void]$row.Children.Add($sign); [void]$row.Children.Add($in)
        [void]$ui.InfoRows.Children.Add($row); $infoRow[$t[0]] = @{ Row = $row; Sign = $sign; Name = $name; Text = $body }
    }
    # стан, який Windows не повідомила, можна перепитати одразу, без повної перевірки
    $askAgain = New-Object Windows.Controls.Button; $askAgain.Content = 'Перевірити ще раз'; $askAgain.Padding = '10,5'; $askAgain.Margin = '0,6,0,0'; $askAgain.HorizontalAlignment = 'Left'
    [void]$infoRow.state.Text.Parent.Children.Add($askAgain); $asked = @{ Key = ''; At = '' }
    $askAgain.Add_Click({
        $key = $script:InfoKey
        if (-not $key -or -not $runState.Done -or $script:Loading) { return }
        $picked = [bool]$boxes[$key].IsChecked; $was = [bool]$applied[$key]
        [Windows.Input.Mouse]::OverrideCursor = [Windows.Input.Cursors]::Wait
        try {
            if ($script:FeatureStateCache) { foreach ($n in 'SMB1Protocol', 'Recall') { $script:FeatureStateCache.Remove($n) } }
            if ($Choices.Contains($key)) { [void](& $syncPick $key) }
            $applied[$key] = [bool](& $isOn $key)
        } finally { [Windows.Input.Mouse]::OverrideCursor = $null }
        $asked.Key = $key; $asked.At = Get-Date -Format 'HH:mm:ss'
        # вибір людини лишаємо, а галочку «вже діє» ставимо за відповіддю Windows
        $bulk.On = $true; $boxes[$key].IsChecked = $applied[$key] -or ($picked -and -not $was); $bulk.On = $false
        & $refresh; & $showInfo $key; & $keepState
    })
    $undoText = {
        param([string]$Key)
        if ($OneWayItems[$Key]) { "$($OneWayItems[$Key])" } elseif ($Key -in $oneOff) { 'Не потрібно: нічого постійного не змінюється.' }
        elseif ($applied[$Key] -and $Key -notin $script:Revertable) { 'Попередні значення невідомі: пункт застосовано не через ApexTune.' }
        elseif ($PartWayItems[$Key]) { "Частково. $($PartWayItems[$Key])" }
        elseif (-not $applied[$Key]) { 'Можна повернути в будь-який час: ApexTune запише попередні значення.' } else { 'Можна повернути: зніміть позначку або відкрийте «Історію змін».' }
    }
    $script:InfoKey = ''
    $showInfo = {
        param([string]$Key)
        if (-not $Key) { return }
        $moved = $Key -ne $script:InfoKey
        if ($moved) {
            if ($script:InfoKey) { $boxes[$script:InfoKey].ClearValue([Windows.Controls.Control]::BorderBrushProperty) }
            $script:InfoKey = $Key; $boxes[$Key].BorderBrush = Get-Ink $Theme.AccentLine; $ui.InfoScroll.ScrollToTop()
        }
        $item = $itemByKey[$Key]
        $ui.InfoTitle.Text = $item.Q -replace '\s*\[[^\]]+\]\s*$', ''
        $ui.InfoMarks.Children.Clear()
        foreach ($m in $markOf[$Key]) { [void]$ui.InfoMarks.Children.Add($(if ($m.Main) { $p = $pills[$Key]; New-Pill $p.Child.Text ([string]$p.Child.Foreground) ([string]$p.Background) } else { New-Pill $m.T $m.F $m.B $m.Tip })) }
        $ui.InfoPicks.Children.Clear()
        $ui.InfoPick.Visibility = if ($Choices.Contains($Key)) { 'Visible' } else { 'Collapsed' }
        if ($Choices.Contains($Key)) {
            $now = Get-Pick $Key
            foreach ($o in $Choices[$Key].List) {
                $b = New-Object Windows.Controls.Button
                $b.Content = $o.T; $b.Padding = '10,5'; $b.Margin = '0,0,6,6'; $b.Tag = $o.V; $b.ToolTip = $o.P; $b.IsEnabled = $runState.Done -and -not $script:Loading
                if ($o.V -eq $now) { $b.Background = Get-Ink $Theme.AccentPick; $b.Foreground = Get-Ink $Theme.AccentText; $b.FontWeight = 'SemiBold' }
                $b.Add_Click({ if ([int]$this.Tag -ne (Get-Pick $script:InfoKey)) { & $onPick $script:InfoKey ([int]$this.Tag) } })
                [void]$ui.InfoPicks.Children.Add($b)
            }
        }
        $word, $null, $null, $why = & $doubt $Key
        $infoRow.state.Row.Visibility = if ($word) { 'Visible' } else { 'Collapsed' }; $infoRow.state.Text.Text = "$word. $why"
        $askAgain.Visibility = if ($unsure.ContainsKey($Key)) { 'Visible' } else { 'Collapsed' }; $askAgain.IsEnabled = $runState.Done -and -not $script:Loading
        if ($word -and $asked.Key -eq $Key) { $infoRow.state.Text.Text += " Остання перевірка: $($asked.At)." }
        $what = if ($Choices.Contains($Key)) { (Get-PickOption $Key).P } elseif ($plainText.ContainsKey($Key)) { $plainText[$Key] } else { $item.Desc -replace '^Що робить:\s*', '' }
        $who = [string]$ForWhom[$Key]
        $infoRow.what.Text.Text = $what.Substring(0, 1).ToUpper() + $what.Substring(1)
        $infoRow.who.Text.Text = $who.Substring(0, 1).ToUpper() + $who.Substring(1)
        $bad = @($(if ($pcNotes[$Key]) { "Саме для вашого ПК: $($pcNotes[$Key])" }), $breakNotes[$Key], $planNotes[$Key], $(if ($script:IsLaptop -and $laptopNotes[$Key]) { "Це ноутбук. $($laptopNotes[$Key])" }) | Where-Object { $_ })
        $infoRow.break.Name.Text = if ($bad.Count) { 'Що перестане працювати' } else { 'Побічні наслідки' }
        $infoRow.break.Text.Text = if ($bad.Count) { $bad -join ' ' } else { 'Відомих побічних наслідків немає.' }
        $infoRow.break.Text.Foreground = Get-Ink $(if ($bad.Count) { $Theme.Risk } else { $Theme.Soft })
        $infoRow.break.Sign.Text = [string][char]$(if ($bad.Count) { 0xE7BA } else { 0xE930 }); $infoRow.break.Sign.Foreground = Get-Ink $(if ($bad.Count) { $Theme.Risk } else { $Theme.Accent })
        $infoRow.undo.Text.Text = & $undoText $Key
        $infoRow.tip.Text.Text = $item.Rec -replace '^Рекомендація:\s*', ''
    }
    # на новій сторінці панель показує перший пункт
    $firstInfo = {
        if ($script:InfoKey -and $boxes[$script:InfoKey].Visibility -eq 'Visible') { & $showInfo $script:InfoKey; $ui.InfoBox.Visibility = 'Visible'; return }
        $first = foreach ($sec in $sections) { foreach ($k in $sec.K) { if ($boxes[$k].Visibility -eq 'Visible') { $k } } }
        $ui.InfoBox.Visibility = if ($first) { 'Visible' } else { 'Hidden' }
        & $showInfo (@($first)[0])
    }
    $ui.InfoMore.Add_Click({ if ($script:InfoKey) { & $showDetails $script:InfoKey } })
    # підказка міняється, щойно миша сповільнилася або трохи побула на картці.
    # Коли миша швидко йде праворуч, до панелі, чекаємо довше: інакше картки по дорозі підміняли б підказку, яку людина йде читати
    $hover = @{ Key = ''; At = $null; Since = [Diagnostics.Stopwatch]::StartNew() }
    $hoverTimer = New-Object Windows.Threading.DispatcherTimer([Windows.Threading.DispatcherPriority]::Input)
    $hoverTimer.Interval = [TimeSpan]::FromMilliseconds(50)
    $hoverTimer.Add_Tick({
        $at = [Windows.Input.Mouse]::GetPosition($win); $way = $at - $hover.At; $hover.At = $at
        $wait = if ($way.Length -lt 4) { 0 } elseif ($way.Length -gt 12 -and $way.X -gt [Math]::Abs($way.Y)) { 600 } else { 120 }
        if ($hover.Since.ElapsedMilliseconds -lt $wait) { return }
        $hoverTimer.Stop(); if ($hover.Key -ne $script:InfoKey) { & $showInfo $hover.Key }
    })
    # Shift: усе між попереднім і цим пунктом
    $pickRange = {
        param([string]$From, [string]$To)
        $list = @(foreach ($sec in $sections) { foreach ($k in $sec.K) { if ($boxes[$k].IsVisible) { $k } } })
        $a = [array]::IndexOf($list, $From); $b = [array]::IndexOf($list, $To)
        if ($a -lt 0 -or $b -lt 0) { return }
        $on = [bool]$boxes[$To].IsChecked
        $bulk.On = $true
        foreach ($k in $list[([Math]::Min($a, $b))..([Math]::Max($a, $b))]) { if (-not $applied[$k] -and (& $isSafe $k)) { $boxes[$k].IsChecked = $on } }
        $bulk.On = $false; & $refresh
    }
    $oneWay = [ordered]@{ APPS = 'видалення вбудованих програм'; ONEDRIVE = 'видалення OneDrive'; AI_CORE = 'видалення пакета CoreAI' }
    $askEdgeBack = {
        if (-not $runState.Done -or $script:Loading) { return }
        if ((Show-Msg "Встановити Microsoft Edge знову?`n`nApexTune завантажить його із сервера Microsoft, потрібен інтернет. Видалені раніше дані не повернуться." 'Повернення Edge' 'Choice:Встановити!Скасувати' 'Question') -eq 'Встановити') { & $startEmbedded @{ Action = 'edgeback' } }
    }
    # на сторінках без панелі підказок вибране видно вгорі
    $showChosen = {
        $ui.BtnChosen.Visibility = if ($script:Changes -and -not $script:OnTweaks) { 'Visible' } else { 'Collapsed' }
        $ui.BtnChosen.Content = "Вибрано: $script:Changes"
    }
    # $One: людина клацнула одну картку. Тоді оновлюємо лише її та лічильники, а не всі картки
    $refresh = {
        param([string]$One)
        if ($bulk.On) { return }
        $quick = $One -and -not $script:Loading -and -not $load.Go -and -not $Choices.Contains($One)
        $top = & $topCard
        # передумали міняти варіант: знову показуємо той, що діє
        if (-not $script:Loading -and -not $quick) {
            foreach ($k in $Choices.Keys) {
                if ($boxes[$k].IsChecked -or $applied[$k] -or -not (& $syncPick $k) -or -not (& $isOn $k)) { continue }
                $applied[$k] = $true; $bulk.On = $true; $boxes[$k].IsChecked = $true; $bulk.On = $false
            }
        }
        $where = @()
        foreach ($n in $navs) {
            if (-not $n.Cat.K.Count) { continue }
            $new = 0
            foreach ($k in $n.Cat.K) { if ([bool]$boxes[$k].IsChecked -ne [bool]$applied[$k]) { $new++ } }
            if ($new) { $where += "$($n.Cat.S) $new" }
            & $setBadge $n $new
            if ($n.Card -and -not $script:Loading -and -not $quick) {
                $list = @(& $lasting $n.Cat); $have = @($list | Where-Object { $applied[$_] }).Count
                $n.Card.Text.Text = "Застосовано $have з $($list.Count)"; $n.Card.Bar.Maximum = [Math]::Max(1, $list.Count); $n.Card.Bar.Value = $have
                [Windows.Automation.AutomationProperties]::SetName($n.Card.Button, "$($n.Cat.T). $($n.Card.Text.Text)")
            }
        }
        $total = 0; $back = 0
        foreach ($k in $boxes.Keys) { if ($applied[$k]) { if (-not $boxes[$k].IsChecked) { $back++ } } elseif ($boxes[$k].IsChecked) { $total++ } }
        $ui.BtnApply.Content = if ($load.Go) { 'Перевіряю вибране…' } elseif ($total -and $back) { "Застосувати ($total) · відкотити ($back)" } elseif ($back) { "Відкотити ($back)" } elseif ($total) { "Застосувати ($total)" } else { 'Застосувати' }
        $script:Changes = $total + $back
        $ui.BtnPicked.IsEnabled = $script:Changes -or $script:OnlyPicked
        $ui.PickTitle.Text = if ($script:Changes) { "Вибрано: $script:Changes" } else { 'Ще нічого не вибрано' }
        $ui.PickText.Text = if (-not $runState.Done) { 'Поки йде робота, вибір змінити не можна' } elseif ($where.Count) { $where -join '  ·  ' } elseif ($script:Loading) { '' } else { 'Натисніть картку, щоб вибрати' }
        & $showChosen
        if (-not $quick) { & $showOverview }
        $idle = $runState.Done -and -not $script:Loading
        $ui.BtnApply.IsEnabled = $idle -and -not $load.Go -and ($total + $back) -gt 0
        $ui.BtnNone.IsEnabled = $idle -and $total -gt 0
        if ($quick) {
            & $showState $One
            & $showGroups $One
            if ($script:OnTweaks -and $script:InfoKey -eq $One) { & $showInfo $One }
            & $showUndoPage
        } else {
            $doneAll = @($applied.Keys | Where-Object { $applied[$_] }).Count
            $hideDone.IsEnabled = $doneAll -or $script:HideDone
            $onlyUnsure.IsEnabled = $unsure.Count -or $script:Filter.Unsure
            $n = & $filterCount
            $ui.BtnFilter.Content = if ($n) { "Фільтр: $n ▾" } else { 'Фільтр ▾' }
            $ui.BtnFilter.Background = $brush.ConvertFromString($(if ($n) { $Theme.AccentPick } else { 'Transparent' }))
            $ui.BtnFilter.IsEnabled = $idle
            foreach ($key in @($boxes.Keys)) { & $showState $key }
            & $showGroups
            if ($script:OnTweaks) { & $showInfo $script:InfoKey }
            & $showHint
        }
        # називаємо саме те, що вибрано, а не всі можливі незворотні дії
        $risky = @($oneWay.Keys | Where-Object { $boxes[$_].IsChecked -and -not $applied[$_] } | ForEach-Object { $oneWay[$_] })
        $ui.Warn.Text = if ($risky.Count) { "Не можна буде відкотити: $($risky -join ', ')." } else { '' }
        $ui.Warn.Visibility = if ($risky.Count -or $script:Loading) { 'Visible' } else { 'Collapsed' }
        $ui.Warn.Foreground = $brush.ConvertFromString($(if ($risky.Count) { $Theme.Warn } else { $Theme.Muted })); $ui.Warn.ToolTip = $ui.Warn.Text
        & $keepCard $top
    }

    # назад і вперед між розділами: бічні кнопки миші або Alt+← / Alt+→
    $trail = @{ List = New-Object Collections.ArrayList; At = -1; Moving = $false }
    $goTrail = {
        param([int]$Step)
        # назад зі списку вибраного або з пошуку повертає до самого розділу
        if ($Step -lt 0 -and ($script:OnlyPicked -or $ui.Search.Text)) { $script:OnlyPicked = $false; $ui.Search.Text = ''; & $filter; return }
        $to = $trail.At + $Step
        if ($to -lt 0 -or $to -ge $trail.List.Count) { return }
        $trail.At = $to; $trail.Moving = $true
        try { $trail.List[$to].IsChecked = $true } finally { $trail.Moving = $false }
    }
    $win.Add_PreviewMouseDown({
        $step = switch ([string]$_.ChangedButton) { 'XButton1' { -1 } 'XButton2' { 1 } default { 0 } }
        if ($step) { $_.Handled = $true; & $goTrail $step }
    })
    $win.Add_PreviewKeyDown({
        if ($_.Key -ne 'System' -or [Windows.Input.Keyboard]::Modifiers -ne 'Alt') { return }
        $step = switch ([string]$_.SystemKey) { 'Left' { -1 } 'Right' { 1 } default { 0 } }
        if ($step) { $_.Handled = $true; & $goTrail $step }
    })
    foreach ($n in $navs) { $n.Button.Add_Checked({
        if (-not $trail.Moving) {
            if ($trail.At + 1 -lt $trail.List.Count) { $trail.List.RemoveRange($trail.At + 1, $trail.List.Count - $trail.At - 1) }
            [void]$trail.List.Add($this); $trail.At = $trail.List.Count - 1
        }
        $script:GuiCat = $this.Tag; $script:OnlyPicked = $false; $ui.Search.Text = ''; & $filter }) }
    # поки йде робота, підказки читати можна, а вибір лишається таким, як був
    $frozen = { param($Card) if ($runState.Done) { return $false }; $bulk.On = $true; $Card.IsChecked = -not $Card.IsChecked; $bulk.On = $false; $true }
    $anchor = @{ Key = '' }
    foreach ($c in $boxes.Values) {
        $c.Add_MouseEnter({ $hover.Key = $this.Uid; $hover.At = [Windows.Input.Mouse]::GetPosition($win); $hover.Since.Restart(); $hoverTimer.Start() })
        $c.Add_MouseLeave({ $hoverTimer.Stop() })
        $c.Add_GotKeyboardFocus({ & $showInfo $this.Uid })
        $c.Add_Click({
            if ($script:InfoKey -ne $this.Uid) { & $showInfo $this.Uid }
            if ($runState.Done -and $anchor.Key -and $anchor.Key -ne $this.Uid -and [Windows.Input.Keyboard]::Modifiers -eq 'Shift') { & $pickRange $anchor.Key $this.Uid }
            $anchor.Key = $this.Uid
        })
        $c.Add_Checked({ if ($bulk.On -or (& $frozen $this)) { return }; & $refresh $this.Uid })
        $c.Add_Unchecked({
            if ($bulk.On -or (& $frozen $this)) { return }
            if ($applied[$this.Uid] -and $this.Uid -eq 'EDGEOFF') { $this.IsChecked = $true; & $askEdgeBack }
            elseif ($applied[$this.Uid] -and $this.Uid -notin $script:Revertable) {
                $this.IsChecked = $true
                (Show-Msg ("Повернути цей пункт не можна: дія незворотна або її застосовано не через ApexTune, тому попереднє значення невідоме.") ('ApexTune') ('OK') ('Information')) | Out-Null
            }
            & $refresh $this.Uid
        })
    }
    [Windows.Automation.AutomationProperties]::SetName($ui.BtnLang, 'Мова · Language')
    foreach ($code in $Languages.Keys) {
        $b = New-Object Windows.Controls.Button
        $b.Content = "$(if ($code -eq $script:Language) { '✓ ' })$($Languages[$code].Name)"; $b.Tag = $code; $b.Margin = '0,0,0,4'
        $b.Add_Click({
            $ui.LangPopup.IsOpen = $false
            if ($this.Tag -eq $script:Language -or -not $runState.Done) { return }
            # вікно відкриється знову вже іншою мовою: зберігаємо розділ, вибір і перевірений стан
            # перша перевірка ще триває: переносити нічого, нове вікно почне її спочатку
            $script:Carry = if ($script:Loading) { $null } else { @{
                Spot = $ui.Scroll.VerticalOffset; AppView = $script:AppView; MaintView = $script:MaintView
                Page = [array]::IndexOf(@($navs | ForEach-Object { $_.Button.IsChecked }), $true)
                Applied = @($applied.Keys | Where-Object { $applied[$_] }); At = $load.At; Full = -not $load.On; Again = @(@($unsure.Keys) + @($useless.Keys) + @($allKeys | Where-Object { -not $checked[$_] }) | Select-Object -Unique); Checked = @($boxes.Keys | Where-Object { $boxes[$_].IsChecked })
            } }
            $script:NextLanguage = $this.Tag
            $win.Close()
        })
        [void]$ui.LangList.Children.Add($b)
    }
    $ui.LangCode.Text = if ($script:Language -eq 'uk') { 'UA' } else { ([string]$script:Language).ToUpper() }
    $ui.BtnLang.Add_Click({ $ui.LangPopup.IsOpen = -not $ui.LangPopup.IsOpen })
    # пошук чекає паузу в наборі, щоб не перемальовувати список на кожній літері
    $searchTimer = New-Object Windows.Threading.DispatcherTimer
    $searchTimer.Interval = [TimeSpan]::FromMilliseconds(150)
    $searchTimer.Add_Tick({ $searchTimer.Stop(); if ($ui.Search.Text.Trim()) { $script:OnlyPicked = $false }; & $filter })
    # хрестик стирає текст одразу, а курсор лишається в пошуку
    [Windows.Automation.AutomationProperties]::SetName($ui.BtnWipe, 'Стерти текст (Esc)')
    $ui.BtnWipe.Add_Click({ $ui.Search.Text = ''; $searchTimer.Stop(); & $filter; [void]$ui.Search.Focus() })
    $ui.Search.Add_TextChanged({
        $ui.BtnWipe.Visibility = if ($ui.Search.Text) { 'Visible' } else { 'Collapsed' }
        $ui.Hint.Visibility = if ($ui.Search.Text) { 'Collapsed' } else { 'Visible' }
        $searchTimer.Stop(); $searchTimer.Start()
    })
    $ui.BtnAuto.Add_Click({
        $bulk.On = $true
        foreach ($key in $script:GuiCat.K) { if (-not $applied[$key] -and $itemByKey[$key].RecType -eq 'yes' -and -not (& $avoid $key) -and (& $passes $key)) { $boxes[$key].IsChecked = $true } }
        $bulk.On = $false; & $refresh
    })
    $ui.BtnCat.Add_Click({
        $bulk.On = $true
        foreach ($key in $script:GuiCat.K) { if (-not $applied[$key] -and ($key -notlike 'ES_*' -or $script:GuiCat.Tabs -eq 'maint') -and $itemByKey[$key].RecType -ne 'no' -and -not $OneWayItems[$key] -and -not (& $avoid $key) -and (& $passes $key)) { $boxes[$key].IsChecked = $true } }
        $bulk.On = $false; & $refresh
    })
    $win.Add_KeyDown({
        $ctrl = [Windows.Input.Keyboard]::Modifiers -eq 'Control'
        if ($_.Key -eq 'F' -and $ctrl) { $ui.Search.Focus() | Out-Null; $ui.Search.SelectAll() }
        elseif ($_.Key -eq 'Escape' -and $ui.RunPanel.Visibility -eq 'Visible') { & $hideRun }
        elseif ($_.Key -eq 'Escape' -and $ui.Search.Text) { $ui.Search.Text = '' }
        elseif ($ctrl -and [string]$_.Key -match '^D([1-9])$') { $navs[[int]$Matches[1] - 1].Button.IsChecked = $true }
    })
    $ui.BtnPicked.Add_Click({ $script:OnlyPicked = -not $script:OnlyPicked; $ui.Search.Text = ''; & $filter })
    $ui.BtnChosen.Add_Click({ $script:OnlyPicked = $true; $ui.Search.Text = ''; & $filter })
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
                $profile = [ordered]@{ App='ApexTune'; Version=$AppVersion; Created=(Get-Date).ToString('o'); Selected=@($boxes.Keys | Where-Object { $boxes[$_].IsChecked }); Choices=(Get-PicksFor @($boxes.Keys | Where-Object { $boxes[$_].IsChecked })) }
                $profile | ConvertTo-Json -Depth 4 | Set-Content -LiteralPath $dlg.FileName -Encoding UTF8
                (Show-Msg ('Профіль збережено.') ('ApexTune') ('OK') ('Information')) | Out-Null
            }
        } catch { (Show-Msg ($_.Exception.Message) ('Помилка збереження') ('OK') ('Error')) | Out-Null }
    })
    $ui.BtnLoadProfile.Add_Click({
        try {
            if (-not $runState.Done) { return }
            $dlg = New-Object Microsoft.Win32.OpenFileDialog
            $dlg.Filter = 'Профіль ApexTune (*.json)|*.json'
            if ($dlg.ShowDialog()) {
                $profile = Get-Content -LiteralPath $dlg.FileName -Raw -ErrorAction Stop | ConvertFrom-Json -ErrorAction Stop
                if ($profile.App -ne 'ApexTune' -or $null -eq $profile.Selected) { throw 'Файл не є коректним профілем ApexTune.' }
                $choice = & $showImport 'Завантаження профілю' $profile @($profile.Selected)
                if ($choice) { & $useImport $choice }
            }
        } catch { (Show-Msg ($_.Exception.Message) ('Помилка профілю') ('OK') ('Error')) | Out-Null } finally { $bulk.On = $false }
    })
    $ui.BtnNone.Add_Click({
        $bulk.On = $true
        foreach ($k in $boxes.Keys) { if (-not $applied[$k]) { $boxes[$k].IsChecked = $false } }
        $bulk.On = $false; & $refresh
    })
    $script:GuiAction = 'exit'
    $runState = @{ Rows = New-Object Collections.ArrayList; Log = New-Object Collections.ArrayList; Known = 0; Over = 0; Sum = 0; Process = $null; File = $null; Output = $null; Position = 0; Rest = ''; Done = $true; Paused = $false; Action = '' }
    $runTimer = New-Object Windows.Threading.DispatcherTimer
    $runTimer.Interval = [TimeSpan]::FromMilliseconds(300)
    # під час завдання кнопки, що змінюють вибір або запускають щось іще, вимкнено
    $lockUi = {
        param([bool]$On)
        foreach ($name in 'BtnAuto', 'BtnCat', 'BtnNone', 'BtnSaveProfile', 'BtnLoadProfile', 'BtnApply', 'BtnUndo', 'BtnFilter', 'BtnSets', 'BtnSetsHome', 'BtnReset', 'BackupPanel', 'CleanPanel', 'BtnInstall', 'BtnAppsClear', 'BtnUpdateAll', 'AppsPanel', 'InstalledPanel', 'LostBox', 'BtnUninstall', 'BtnUninstallNone', 'StartupPanel', 'Notices', 'BtnBase', 'BtnUndoPage', 'BtnLang', 'HelpPanel') { $ui[$name].IsEnabled = -not $On }
        foreach ($b in @($script:DriverBtns) + $auditBtn + $all + @($stepRows.Values | ForEach-Object { $_.Button })) { $b.IsEnabled = -not $On }
        if ($script:AuditBusy) { $auditBtn.IsEnabled = $false }
        # перевірка ще триває: набори й копії дочекаються її
        if ($load.On) { foreach ($name in 'BackupPanel', 'BtnSets', 'BtnSetsHome') { $ui[$name].IsEnabled = $false } }
        if ($On) { & $showGroups; $ui.PickText.Text = 'Поки йде робота, вибір змінити не можна'; if ($script:OnTweaks) { & $showInfo $script:InfoKey } }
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
    # готує вікно виконання до завдання: нового або того, яке вже триває
    $beginRun = {
        param($job, [string]$file)
        $out = "$file.log"
        $runState.File = $file; $runState.Output = $out; $runState.Position = 0; $runState.Rest = ''; $runState.Replay = $false
        $runState.Done = $false; $runState.Paused = $false; $runState.Action = [string]$job.Action
        $runState.Job = $job; $runState.Summary = $null; $runState.Uninstall = @(); $runState.StepWarn = 0; $runState.StepBad = 0; $runState.StepErrorsStart = 0; $runState.StepWarningsStart = 0
        $runState.Success = 0; $runState.Warning = 0; $runState.Errors = 0; $runState.Started = (Get-Date).ToString('yyyy-MM-dd HH:mm:ss'); $runState.LogFile = $null
        & $showStats
        $ui.RunReport.Visibility = 'Collapsed'
        & $showConsole $false
        # заміри минулих запусків: за ними рухається шкала й рахується «Залишилося»
        $runState.Times = Read-StepTimes; $runState.Took = New-Object Collections.ArrayList; $runState.Part = 0.0; $runState.Share = $runState.Raw = $runState.Base = $runState.From = 0.0; $runState.Began = $null; $runState.StepOn = $false
        Start-TaskbarFlash $win -Stop | Out-Null
        & $planRun $job
        if ($job.Action -eq 'setup') { foreach ($k in $job.Setup) { & $setStep $k 'wait' 0 '' } }
        $runState.Since = $runState.StepSince = $runState.LastWord = Get-Date; $runState.Stopping = $false; $ui.RunWait.Visibility = 'Hidden'; $runState.Log.Clear()
        $ui.RunHead.Text = 'Зараз виконується'; $ui.RunStep.Text = 'Підготовка…'; $ui.RunStatus.Text = ''; $runState.StepName = ''; $ui.RunConsole.Document.Blocks.Clear()
        $ui.RunPause.Content = 'Пауза'; $ui.RunPause.IsEnabled = $true
        $ui.RunCancel.IsEnabled = $true; $ui.RunCancel.Content = 'Зупинити'; $ui.RunCancel.Background = $brush.ConvertFromString($Theme.BadButton)
        $ui.RunPause.Visibility = $ui.RunHide.Visibility = $ui.RunMini.Visibility = 'Visible'
        Set-Dial $ui.RunArc 0; & $lockUi $true; & $showDial; & $showWait; & $beat $true; & $openRun
    }
    # вікно впало, а робота триває: показуємо її далі. $true: таке завдання знайдено
    $attachJob = {
        if (-not $runState.Done) { return $false }
        $live = Get-ActiveJob
        if (-not $live) { return $false }
        try { $job = Import-Clixml -LiteralPath $live.File } catch { return $false }
        # з цієї миті процес знову має кому ставити запитання
        try { [IO.File]::WriteAllText("$($live.File).gui", "$PID") } catch { }
        if ($job.Action -in 'apply', 'revert') {
            $bulk.On = $true
            foreach ($k in $job.Sel) { if ($boxes[$k]) { $boxes[$k].IsChecked = $true } }
            foreach ($k in $job.Revert) { if ($boxes[$k]) { $boxes[$k].IsChecked = $false } }
            $bulk.On = $false; & $refresh
        }
        & $beginRun $job $live.File
        $runState.Replay = $true; $runState.Since = $live.Started; $runState.Started = $live.Started.ToString('yyyy-MM-dd HH:mm:ss')
        & $appendConsole '> Вікно відкрито знову. Робота тривала без нього, ось її хід.' 'info'
        if (Test-Path -LiteralPath "$($live.File).pause") { $runState.Paused = $true; $runState.PausedAt = Get-Date; $ui.RunPause.Content = 'Продовжити' }
        if (Test-Path -LiteralPath "$($live.File).cancel") { $runState.Stopping = $true; $ui.RunCancel.IsEnabled = $false; $ui.RunCancel.Content = 'Зупиняю…' }
        $runState.Process = $live.Process; $null = try { $live.Process.Handle } catch { }
        $runTimer.Start()
        return $true
    }
    $startEmbedded = {
        param($job)
        if (-not $runState.Done) { return }
        # друге завдання поверх першого не починаємо
        if (& $attachJob) { (Show-Msg 'Попередня робота ще триває, тому нову не розпочато. Ось її хід: дочекайтеся завершення або зупиніть її.' 'ApexTune' 'OK' 'Warning') | Out-Null; return }
        $file = Join-Path $env:TEMP ("ApexTune_live_{0}.xml" -f [guid]::NewGuid().ToString('N'))
        $out = "$file.log"
        $job.GuiPid = $PID
        if ($job.Action -eq 'apply') {
            $job.Picks = @{} + $script:Picks
            # стан решти пунктів вікно вже знає: фоновий процес перечитає лише вибрані
            $job.Known = @{}
            foreach ($k in $checked.Keys) { $job.Known[$k] = if ($unsure.ContainsKey($k)) { 'unknown' } elseif ($applied[$k]) { 'on' } else { 'off' } }
        }
        # перше застосування: стан «Було» для порівняння
        if ($job.Action -eq 'apply' -and (& $needPoint $job.Sel)) { Save-Baseline }
        $job | Export-Clixml -LiteralPath $file
        & $beginRun $job $file
        & $appendConsole '> Запуск фонового процесу...' 'info'
        $args = "-NoProfile -ExecutionPolicy Bypass -File `"$(Join-Path $Root 'ApexTune.ps1')`" -JobFile `"$file`""
        try {
            $runState.Process = Start-Process powershell.exe -PassThru -WindowStyle Hidden -RedirectStandardOutput $out -RedirectStandardError "$file.err" -ArgumentList $args -ErrorAction Stop
            $null = $runState.Process.Handle   # без цього PowerShell 5.1 не віддає код завершення
            $runTimer.Start()
        } catch {
            Save-Fault 'Запуск фонового завдання' $_
            $runState.Done = $true
            $ui.RunStatus.Text = 'Не вдалося запустити фонове завдання'
            & $appendConsole $_.Exception.Message 'error'
            & $lockUi $false; & $endRun 'Не вдалося запустити фонове завдання' 'fail'; & $quietBar; & $openRun
        }
    }
    $appendConsole = {
        param([string]$Message, [string]$Kind = 'info')
        if ([string]::IsNullOrWhiteSpace($Message)) { return }
        $blocks = $ui.RunConsole.Document.Blocks
        if ($blocks.Count -ge 400) { $blocks.Remove($blocks.FirstBlock) | Out-Null }
        $color = switch ($Kind) { 'success' { $Theme.AccentText } 'warning' { $Theme.Warn } 'error' { $Theme.Bad } 'step' { $Theme.Text } default { $Theme.Muted } }
        $time = Get-Date -Format 'HH:mm:ss'
        [void]$runState.Log.Add("$time  $Message")
        $paragraph = New-Object Windows.Documents.Paragraph
        $paragraph.Margin = [Windows.Thickness]::new(0)
        $run = New-Object Windows.Documents.Run($Message)
        $run.Foreground = Get-Ink $color
        $stamp = New-Object Windows.Documents.Run("$time  "); $stamp.Foreground = Get-Ink $Theme.Faint
        if ($Kind -eq 'step') { $run.FontWeight = 'SemiBold' }
        $paragraph.Inlines.Add($stamp); $paragraph.Inlines.Add($run)
        $ui.RunConsole.Document.Blocks.Add($paragraph)
        if ($ui.RunConsoleBox.Visibility -eq 'Visible') { $ui.RunConsole.ScrollToEnd() }
    }
    # --- вікно виконання
    # 0:07, 12:40 або 1:05:20
    $clock = { param([double]$Sec) $s = [int][Math]::Floor([Math]::Max(0, $Sec)); if ($s -lt 3600) { '{0}:{1:00}' -f [Math]::Floor($s / 60), ($s % 60) } else { '{0}:{1:00}:{2:00}' -f [Math]::Floor($s / 3600), [Math]::Floor($s % 3600 / 60), ($s % 60) } }
    $openRun = {
        if ($ui.RunPanel.Visibility -eq 'Visible') { return }
        $ui.RunPanel.Visibility = 'Visible'; Start-Fade $ui.RunPanel 160
        $ui.RunConsole.UpdateLayout(); $ui.RunConsole.ScrollToEnd()
    }
    $hideRun = { $ui.RunPanel.Visibility = 'Collapsed' }
    $showConsole = {
        param([bool]$On)
        $ui.RunConsoleBox.Visibility = $ui.RunCopy.Visibility = if ($On) { 'Visible' } else { 'Collapsed' }
        $ui.RunLog.Content = if ($On) { 'Сховати консоль' } else { 'Показати консоль' }
        if ($On) { $ui.RunConsole.UpdateLayout(); $ui.RunConsole.ScrollToEnd() }
    }
    # зелена крапка: програма працює. Анімація рідка, щоб нічого не навантажувати
    $beat = {
        param([bool]$On, [string]$Color = $Theme.Accent)
        foreach ($dot in $ui.RunDot, $ui.RunMiniDot) {
            if ([string]$dot.Fill -ne [string](Get-Ink $Color)) { $dot.Fill = Get-Ink $Color }
            if ($On -eq [bool]$dot.Tag) { continue }
            $dot.Tag = $On
            if (-not $On -or -not [Windows.SystemParameters]::ClientAreaAnimation) { $dot.BeginAnimation([Windows.UIElement]::OpacityProperty, $null); continue }
            $move = New-Object Windows.Media.Animation.DoubleAnimation(1, 0.25, [Windows.Duration][TimeSpan]::FromMilliseconds(700))
            $move.AutoReverse = $true; $move.RepeatBehavior = [Windows.Media.Animation.RepeatBehavior]::Forever
            [Windows.Media.Animation.Timeline]::SetDesiredFrameRate($move, 12)
            $dot.BeginAnimation([Windows.UIElement]::OpacityProperty, $move)
        }
    }
    $rowLook = @{ wait = @{ S = '○'; C = $Theme.Faint; T = $Theme.Muted }; run = @{ S = '▸'; C = $Theme.Accent; T = $Theme.Text }; ok = @{ S = '✓'; C = $Theme.Accent; T = $Theme.Soft }; warn = @{ S = '!'; C = $Theme.Warn; T = $Theme.Soft }; fail = @{ S = '✕'; C = $Theme.Bad; T = $Theme.Soft }; skip = @{ S = '–'; C = $Theme.Faint; T = $Theme.Muted } }
    $setRow = {
        param($Row, [string]$State, [string]$Time = '')
        $look = $rowLook[$State]; $Row.State = $State; $Row.Over = $State -notin 'wait', 'run'; $Row.Now = $State -eq 'run'
        $Row.Sign.Text = $look.S; $Row.Sign.Foreground = Get-Ink $look.C; $Row.Label.Foreground = Get-Ink $look.T
        $Row.Time.Text = $Time; $Row.Box.Background = Get-Ink $(if ($State -eq 'run') { $Theme.AccentPick } else { 'Transparent' })
        if ($State -eq 'run') { $Row.Box.BringIntoView() }
    }
    $addRow = {
        param([string]$Name, [int]$At = -1, [string]$Key = '', [long]$Bytes = 0)
        # кроки, про які дізналися вже під час роботи, впізнаємо за назвою
        if (-not $Key) { $Key = "$($runState.Action)|$Name" }
        $box = New-Object Windows.Controls.Border; $box.CornerRadius = '8'; $box.Padding = '12,6'
        $line = New-Object Windows.Controls.DockPanel
        $sign = New-Text '' $Theme.Faint 14; $sign.Width = 24
        $time = New-Text '' $Theme.Muted 13; $time.Margin = '10,0,0,0'; [Windows.Controls.DockPanel]::SetDock($time, 'Right')
        $label = New-Text ($Name -replace '\s*\[[^\]]+\]\s*$', '') $Theme.Muted 13; $label.TextWrapping = 'NoWrap'; $label.TextTrimming = 'CharacterEllipsis'; $label.VerticalAlignment = 'Center'
        foreach ($x in $sign, $time, $label) { [void]$line.Children.Add($x) }
        $box.Child = $line
        $row = @{ Name = $Name; State = ''; Box = $box; Sign = $sign; Label = $label; Time = $time; Key = $Key; Bytes = $Bytes; Guess = 1.0; Known = $false; Took = 0.0; Over = $false; Now = $false }
        $guess = Get-StepGuess $runState.Times $Key $Bytes; $row.Guess = $guess.Sec; $row.Known = $guess.Known
        if ($At -lt 0 -or $At -ge $runState.Rows.Count) { [void]$runState.Rows.Add($row); [void]$ui.RunList.Children.Add($box) } else { $runState.Rows.Insert($At, $row); $ui.RunList.Children.Insert($At, $box) }
        & $setRow $row 'wait'
        $row
    }
    # що ще попереду, знаємо не для кожного завдання: решта рядків з'являється під час роботи
    $planRun = {
        param($Job)
        $runState.Rows.Clear(); $ui.RunList.Children.Clear(); $runState.StepDone = 0; $runState.StepTotal = 0
        $plan = switch ($Job.Action) {
            'apply'   { if ($Job.Point) { @{ N = 'Точка відновлення Windows'; K = 'tweak|POINT' } }; foreach ($k in $Job.Revert) { if ($itemByKey[$k]) { @{ N = $itemByKey[$k].Q; K = "back|$k" } } }; foreach ($i in $Items) { if ($i.K -in $Job.Sel) { @{ N = $i.Q; K = "tweak|$($i.K)" } } } }
            'revert'  { foreach ($k in $Job.Revert) { if ($itemByKey[$k]) { @{ N = $itemByKey[$k].Q; K = "back|$k" } } } }
            'clean'   { foreach ($c in $CleanList) { if ($c.K -in $Job.Clean) { @{ N = $c.T; K = "clean|$($c.K)"; B = [long]$script:CleanRows[$c.K].Size } } } }
            'setup'   { foreach ($s in $SetupSteps) { if ($s.K -in $Job.Setup) { @{ N = $s.T; K = "setup|$($s.K)" } } } }
            { $_ -in 'install', 'update' } { foreach ($a in $script:AppList) { if ($a.Id -in $Job.Install) { @{ N = $a.Name; K = "$($Job.Action)|$($a.Id)" } } } }
        }
        foreach ($p in $plan) { $null = & $addRow (([string]$p.N -replace '\s+', ' ').Trim()) -1 $p.K ([long]$p.B) }
        $runState.Known = $runState.Rows.Count
    }
    $sameName = { param([string]$A, [string]$B) ($A -replace '\s*\[[^\]]+\]\s*$', '') -eq ($B -replace '\s*\[[^\]]+\]\s*$', '') }
    $rowOf = {
        param([string]$Name)
        $free = -1
        for ($n = 0; $n -lt $runState.Rows.Count; $n++) {
            $row = $runState.Rows[$n]
            if ($row.State -notin 'wait', 'run') { continue }
            if (& $sameName $row.Name $Name) { return $row }
            if ($free -lt 0) { $free = $n }
        }
        & $addRow $Name $free
    }
    # лічильник показує завершені пункти, а шкала рухається й посередині пункту: Get-RunShare знає, скільки він зазвичай триває
    $showDial = {
        $over = @($runState.Rows | Where-Object { $_.Over }).Count
        # точка відновлення, відкат і застосування рахують кроки окремо, а список спільний
        $done, $all = if ($runState.Known) { $over, $runState.Rows.Count } else { $runState.StepDone, [Math]::Max($runState.StepTotal, $runState.Rows.Count) }
        $runState.Over = $done; $runState.Sum = $all
        $ui.RunNow.Text = "$done"; $ui.RunTotal.Text = if ($all) { "/$all" } else { '' }; $ui.RunCap.Text = 'виконано'
        & $moveDial
    }
    $moveDial = {
        if ($runState.Done) { return }
        $now = if ($runState.Paused) { $runState.PausedAt } else { Get-Date }
        $spent = [Math]::Max(0.0, ($now - $runState.StepSince).TotalSeconds); $more = [Math]::Max(0, $runState.Sum - $runState.Rows.Count); $wait = Get-StepGuess $runState.Times "start|$($runState.Action)"
        $share = if (-not $runState.Began) {
            # фоновий процес ще запускається: шкала вже рушає
            $rest = 0.0; foreach ($x in $runState.Rows) { $rest += $x.Guess }
            0.5 * $wait.Sec * (Get-StepPart $spent $wait.Sec) / ($wait.Sec + $rest)
        } else { Get-RunShare $runState.Rows $(if ($runState.StepOn) { $spent } else { 0 }) $runState.Part $more $runState.Began }
        # назад шкала не йде ніколи: коли роботи раптом більшає, решта шляху просто довша, без зупинки
        if ($share -lt $runState.Raw) { $runState.Base = $runState.Share; $runState.From = $share }
        $runState.Raw = $share
        $runState.Share = [Math]::Max([double]$runState.Share, $runState.Base + (1.0 - $runState.Base) * ($share - $runState.From) / (1.0 - $runState.From))
        Set-Dial $ui.RunArc $runState.Share 700
        Set-TaskbarBar $win $(if ($runState.Errors) { 'Error' } elseif ($runState.Paused) { 'Paused' } else { 'Normal' }) $runState.Share
        $left = if ($runState.Began -and $runState.StepOn) { Get-TimeLeft $runState.Rows $spent $runState.Part $more } else { -3.0 }
        # між пунктами минає мить: лишаємо попередній напис
        if ($left -eq -3 -and $runState.Began) { return }
        $runState.Left = if ($left -ge 0 -and -not $runState.Paused -and -not $runState.Stopping) { Format-TimeLeft $left } else { '' }
        $ui.RunLeft.Text = if ($runState.Paused -or $runState.Stopping -or -not $runState.Began) { '' } elseif ($runState.Left) { "Залишилося: $($runState.Left)" } elseif ($left -eq -2) { 'Цей пункт триває довше, ніж зазвичай' } else { 'Скільки чекати, буде видно з наступного разу' }
    }
    # значок на панелі завдань показує підсумок, доки людина його не побачила
    $quietBar = { Set-TaskbarBar $win 'None'; Start-TaskbarFlash $win -Stop | Out-Null }
    # години: скільки триває пункт, коли Windows востаннє щось відповіла і скільки пройшло всього
    $showWait = {
        $now = if ($runState.Paused) { $runState.PausedAt } else { Get-Date }
        $quiet = ($now - $runState.LastWord).TotalSeconds; $slowly = $quiet -ge 30 -and -not $runState.Paused
        $ui.RunTime.Text = & $clock ($now - $runState.StepSince).TotalSeconds
        $ui.RunAll.Text = & $clock ($now - $runState.Since).TotalSeconds
        $ui.RunSeen.Text = if ($runState.Paused) { 'пауза' } elseif ($quiet -lt 4) { 'щойно' } elseif ($quiet -lt 60) { "$([int][Math]::Floor($quiet)) с тому" } else { "$(& $clock $quiet) тому" }
        $ui.RunSeen.Foreground = Get-Ink $(if ($slowly) { $Theme.Warn } else { $Theme.Text })
        & $moveDial
        & $beat (-not $runState.Paused) $(if ($runState.Paused) { $Theme.Edge } elseif ($slowly) { $Theme.Warn } else { $Theme.Accent })
        $ui.RunMiniText.Text = "$(if ($runState.Sum) { "$($runState.Over) із $($runState.Sum)  ·  " })$($ui.RunAll.Text)$(if ($runState.Left) { "  ·  $($runState.Left)" })"
        # місце під цей рядок є завжди: вікно не стрибає
        $text = if ($runState.Stopping) { 'Зупиню після цього кроку. Не вимикайте ПК.' } elseif ($slowly) { 'Windows довго мовчить, але крок ще виконується. Не вимикайте ПК.' } else { '' }
        $ui.RunWait.Text = $text; $ui.RunWait.Visibility = if ($text) { 'Visible' } else { 'Hidden' }
    }
    # паузу й час на відповідь людини до тривалості не додаємо
    $skipTime = { param([TimeSpan]$Span) $runState.StepSince += $Span; $runState.Since += $Span; $runState.LastWord = Get-Date }
    # кінець роботи: те саме вікно показує підсумок, а кнопка вгорі відкриває його знову
    $endRun = {
        param([string]$Short, [string]$Kind = 'ok')
        & $beat $false $(switch ($Kind) { 'fail' { $Theme.Bad } 'warn' { $Theme.Warn } default { $Theme.Accent } })
        foreach ($row in $runState.Rows) { if ($row.State -eq 'run') { & $setRow $row $(if ($Kind -eq 'ok') { 'ok' } else { 'warn' }) } elseif ($row.State -eq 'wait') { & $setRow $row 'skip' 'не виконувалося' } }
        $ui.RunLeft.Text = $runState.Left = ''
        $ui.RunHead.Text = 'Роботу завершено'; $ui.RunWait.Visibility = 'Hidden'; $ui.RunSeen.Text = $ui.RunTime.Text = '—'; $ui.RunSeen.Foreground = Get-Ink $Theme.Text
        $ui.RunPause.Visibility = $ui.RunHide.Visibility = 'Collapsed'
        $ui.RunCancel.IsEnabled = $true; $ui.RunCancel.Content = 'Закрити'; $ui.RunCancel.Background = $brush.ConvertFromString($Theme.Raised)
        $ui.RunMini.Visibility = 'Visible'; $ui.RunMiniText.Text = $Short
    }
    $ui.RunHide.Add_Click({ & $hideRun })
    $ui.RunMini.Add_Click({ & $openRun })
    $ui.RunCopy.Add_Click({
        try { [Windows.Clipboard]::SetText($runState.Log -join "`r`n"); $ui.RunCopy.Content = 'Скопійовано' } catch { $ui.RunCopy.Content = 'Не вдалося' }
        $back = New-Object Windows.Threading.DispatcherTimer; $back.Interval = [TimeSpan]::FromSeconds(2); $back.Add_Tick({ $this.Stop(); $ui.RunCopy.Content = 'Копіювати' }); $back.Start()
    })
    $script:StartGuiJob = $startEmbedded.GetNewClosure()
    $runTimer.Add_Tick({
        try {
        if ($runState.Output -and (Test-Path -LiteralPath $runState.Output)) {
            $fs = [IO.File]::Open($runState.Output,'Open','Read','ReadWrite')
            try { [void]$fs.Seek($runState.Position,'Begin'); $reader = New-Object IO.StreamReader($fs,[Text.Encoding]::UTF8); $chunk = $runState.Rest + $reader.ReadToEnd().Replace([string][char]0,''); $runState.Position = $fs.Position } finally { $fs.Close() }
            if ($chunk.Length -ne $runState.Rest.Length) { $runState.LastWord = Get-Date }
            $lines = $chunk -split "`n"; $runState.Rest = $lines[-1]
            foreach ($line in @($lines | Select-Object -First ($lines.Count - 1))) {
                $line = $line.TrimEnd()
                if ($line -match '^##Q\|ASK\|([0-9a-f]{32})\|([A-Za-z0-9+/=]+)$') {
                    # запитання фонового процесу показуємо у вікні, яке належить головному
                    $responsePath = "$($runState.File).$($Matches[1]).response"
                    $askData = $Matches[2]; $answer = ''
                    # запитання, поставлене попередньому вікну: процес уже вважає його відхиленим
                    if ($runState.Replay) { Set-Content -LiteralPath $responsePath -Value '' -Encoding ASCII; continue }
                    $statusBefore = $ui.RunStatus.Text; $asked = Get-Date
                    try {
                        $ask = [Text.Encoding]::UTF8.GetString([Convert]::FromBase64String($askData)) | ConvertFrom-Json
                        $ui.RunStatus.Text = 'Очікую вашої відповіді'
                        if ($win.WindowState -eq 'Minimized') { $win.WindowState = 'Normal' }
                        # Windows не завжди дозволяє вийти на передній план: тоді блимне значок
                        if (-not $win.Activate()) { Start-TaskbarFlash $win | Out-Null }
                        $answer = if ($ask.Buttons -eq 'Reg') { [string](Show-RegPreview @([string]$ask.Text -split "`n")) } else { [string](Show-Msg ([string]$ask.Text) ([string]$ask.Title) ([string]$ask.Buttons) ([string]$ask.Icon)) }
                    } catch { & $appendConsole "Не вдалося показати запитання: $($_.Exception.Message)" 'error' }
                    $ui.RunStatus.Text = $statusBefore; & $skipTime ((Get-Date) - $asked)
                    # спершу тимчасовий файл, щоб процес не прочитав порожню відповідь
                    Set-Content -LiteralPath "$responsePath.tmp" -Value $answer -Encoding ASCII
                    Move-Item -LiteralPath "$responsePath.tmp" -Destination $responsePath -Force
                } elseif ($line -match '^##Q\|GPU\|([A-Za-z0-9_-]+)$') {
                    if ($runState.Replay) { Set-Content -LiteralPath "$($runState.File).gpu.response" -Value '' -Encoding ASCII; continue }
                    $choice = Show-Msg 'Не вдалося визначити виробника відеокарти. Оберіть його:' 'Відеокарта' 'Choice:NVIDIA|AMD|Intel'
                    if ($choice -notin 'NVIDIA', 'AMD', 'Intel') { $choice = '' }
                    $responsePath = "$($runState.File).gpu.response"
                    Set-Content -LiteralPath $responsePath -Value $choice -Encoding ASCII
                } elseif ($line -match '^##P\|(\d+)\|(\d+)\|(RUN|DONE)\|(.*)$') {
                    $done = [int]$Matches[1]; $total = [int]$Matches[2]; $phase = $Matches[3]; $name = ($Matches[4] -replace '\s+', ' ').Trim()
                    $runState.StepDone = $done; $runState.StepTotal = $total
                    $ui.RunStep.Text = $name -replace '\s*\[[^\]]+\]\s*$', ''; $runState.StepName = $name
                    $row = & $rowOf $name; $took = ((Get-Date) - $runState.StepSince).TotalSeconds
                    $took = if ($took -lt 60) { '{0:0.0} с' -f $took } else { & $clock $took }
                    # скільки тривали кроки без вікна, невідомо
                    if ($runState.Replay) { $took = '' }
                    $sec = ((Get-Date) - $runState.StepSince).TotalSeconds
                    if ($phase -eq 'RUN') {
                        if (-not $runState.Began) {
                            $runState.Began = [Math]::Max(0.1, $sec)
                            if (-not $runState.Replay) { [void]$runState.Took.Add(@{ K = "start|$($runState.Action)"; S = $sec; B = 0 }) }
                        }
                    } else { $row.Took = $sec }
                    $runState.StepSince = Get-Date; $runState.Part = 0.0; $runState.StepOn = $phase -eq 'RUN'
                    if ($phase -eq 'RUN') {
                        $runState.StepErrorsStart = $runState.Errors
                        $runState.StepWarningsStart = $runState.Warning
                        & $setRow $row 'run'
                        & $appendConsole "▶ $name" 'step'
                    } elseif ($runState.Errors -gt $runState.StepErrorsStart) {
                        $runState.StepBad++; & $setRow $row 'fail' $took
                        & $appendConsole "⚠ $name — завершено з помилками" 'error'
                    } elseif ($runState.Warning -gt $runState.StepWarningsStart) {
                        $runState.StepWarn++; & $setRow $row 'warn' $took
                        & $appendConsole "! $name — завершено з попередженнями" 'warning'
                    } else {
                        $runState.Success++; & $setRow $row 'ok' $took
                        # невдалі й зупинені кроки не скажуть, скільки чекати наступного разу
                        if (-not $runState.Replay -and -not $runState.Stopping) { [void]$runState.Took.Add(@{ K = $row.Key; S = $sec; B = $row.Bytes }) }
                        & $appendConsole "✓ $name$(if ($took) { "  ·  $took" })" 'success'
                    }
                    # лічильник рахує завершені кроки, а не рядки журналу
                    & $showStats; & $showDial
                } elseif ($line -match '^##S\|([A-Z]+)\|([a-z]+)\|(\d+)\|(.*)$') {
                    $stepKey, $state, $part, $about = $Matches[1], $Matches[2], [int]$Matches[3], $Matches[4]
                    & $setStep $stepKey $state $part $about
                    if ($state -eq 'run' -and $runState.StepTotal) { $runState.Part = [double]$part; & $showDial; if ($about) { $ui.RunStatus.Text = $about } }
                } elseif ($line -match '^##W\|(\d+)\|(.*)$') {
                    # завантаження поза кроками «Після інсталяції»
                    $ui.RunStatus.Text = $Matches[2]
                    $runState.Part = [double]$Matches[1]; if ($runState.StepTotal) { & $showDial }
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
        $runState.Replay = $false
        # інсталятор може довго мовчати: час на картці показує, що робота йде
        if ($runState.Action -eq 'setup') { foreach ($k in $stepRows.Keys) { if ($stepRows[$k].State -eq 'run') { & $showStep $k } } }
        if (-not $runState.Process -or -not $runState.Process.HasExited) { & $showWait; return }
        # код завершення процесу, який запустило попереднє вікно, Windows може й не віддати
        $exit = try { $runState.Process.ExitCode } catch { $null }
        & $showWait; $runTimer.Stop(); $err = Get-Content "$($runState.File).err" -Raw -ErrorAction SilentlyContinue; $runState.Done = $true
        # PowerShell пише в stderr і службові записи (прогрес, попередження) у форматі CLIXML: це не помилки
        if ($err -match '^\s*#< CLIXML') {
            $err = (@([regex]::Matches($err, '<S S="Error">(.*?)</S>') | ForEach-Object { $_.Groups[1].Value -replace '_x000D__x000A_', ' ' }) -join ' ').Trim()
        }
        try {
            $historyDir = $LogDir
            $null = New-Item -ItemType Directory -Path $historyDir -Force
            $latestLog = Get-ChildItem -LiteralPath $LogDir, $Root -Filter 'ApexTune_*.txt' -File -ErrorAction SilentlyContinue | Sort-Object LastWriteTime -Descending | Select-Object -First 1
            if ($latestLog) { $runState.LogFile = $latestLog.FullName }
            $meta = [ordered]@{ Started = $runState.Started; Finished = (Get-Date).ToString('yyyy-MM-dd HH:mm:ss'); Action = $runState.Action; ExitCode = $exit; Success = $runState.Success; Warnings = $runState.Warning; Errors = $runState.Errors; Result = if ($runState.Errors -gt 0) { 'Потребує перевірки' } else { 'Завершено' }; LogFile = $runState.LogFile }
            $meta | ConvertTo-Json -Depth 5 | Set-Content -LiteralPath (Join-Path $historyDir ("ApexTune_run_{0}.json" -f (Get-Date -Format 'yyyyMMdd_HHmmss_fff'))) -Encoding UTF8
        } catch { & $appendConsole "Не вдалося зберегти метадані історії: $($_.Exception.Message)" 'warning' }
        $realErr = $runState.Errors
        $cancelled = Test-Path -LiteralPath "$($runState.File).cancel"
        if (@($runState.Summary | Where-Object { $_.State -eq 'cancel' }).Count) { $cancelled = $true }
        if ($realErr -gt 0) { $ui.RunStatus.Text = 'Подробиці в консолі.'; & $appendConsole "ПОМИЛКИ: $realErr" 'error' }
        elseif ($err) { $ui.RunStatus.Text = 'Деякі зміни діють лише після перезавантаження.'; & $appendConsole ("Примітка з фонового процесу: " + $err.Trim()) 'warning' }
        else { $ui.RunStatus.Text = if ($runState.Action -eq 'edgeback') { '' } else { 'Деякі зміни діють лише після перезавантаження.' }; & $appendConsole '> Завершено.' 'success' }
        if ($null -ne $exit -and $exit -ne 0 -and $realErr -eq 0 -and -not $err) { $ui.RunStatus.Text = "Процес завершився з кодом $exit" }
        $ui.RunStep.Text = if ($realErr -gt 0) { 'Завершено з помилками' } else { 'Готово' }
        if ($runState.Action -in 'clean', 'winsxs' -and -not $realErr) { $ui.RunStatus.Text = '' }
        if ($cancelled) {
            $ui.RunStep.Text = 'Скасовано'
            $ui.RunStatus.Text = if ($runState.Action -eq 'clean') { '' } else { 'Виконані кроки збережено в журналі відкату.' }
        }
        if ($runState.Action -eq 'apply' -and -not $cancelled -and -not $realErr) {
            $states = @($runState.Summary | ForEach-Object { $_.State })
            if ('warn' -in $states) { $ui.RunStep.Text = 'Виконано із зауваженнями'; $ui.RunStatus.Text = '' }
            elseif ('boot' -in $states) { $ui.RunStep.Text = 'Готово. Перезавантажте ПК, щоб завершити'; $ui.RunStatus.Text = '' }
        }
        if ($runState.Action -in 'undo', 'revert' -and -not $cancelled) {
            # «Готово» лише тоді, коли кожне значення перечитано і воно справді попереднє
            $states = @($runState.Summary | ForEach-Object { $_.State })
            $ui.RunStatus.Text = ''
            $ui.RunStep.Text = if ('backfail' -in $states -or $realErr) { $ui.RunStatus.Text = 'Невдалі записи лишилися в історії змін.'; 'Повернуто не все' }
                elseif ('backskip' -in $states) { 'Повернено, крім пропущеного' }
                elseif ('backboot' -in $states) { 'Повернено. Перезавантажте ПК, щоб завершити' }
                elseif (-not $states.Count) { 'Повертати нічого' } else { 'Готово: усе повернено' }
        }
        if ($runState.Action -eq 'setup') {
            $texts = @($runState.Job.Setup | ForEach-Object { if ($stepRows[$_].State -in 'wait', 'run') { & $setStep $_ 'stop' 0 $(if ($cancelled) { 'Скасовано' } else { 'Роботу перервано' }) }; $stepRows[$_].State })
            if ('fail' -in $texts -and -not $cancelled) { $ui.RunStep.Text = 'Завершено з помилками'; $ui.RunStatus.Text = 'Позначки біля кожного кроку показують результат.' }
            elseif ('warn' -in $texts -and -not $realErr -and -not $cancelled) { $ui.RunStep.Text = 'Завершено, дещо потребує уваги'; $ui.RunStatus.Text = 'Позначки біля кожного кроку показують результат.' }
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
        $kind = if ($realErr -gt 0) { 'fail' } elseif ($cancelled -or $runState.StepWarn) { 'warn' } else { 'ok' }
        & $endRun $(if ($cancelled) { 'Зупинено' } elseif ($realErr -gt 0) { 'Є помилки' } else { "Готово  ·  $($ui.RunAll.Text)" }) $kind
        & $showDial
        if (-not $cancelled -and -not $realErr) { $runState.Share = 1.0; Set-Dial $ui.RunArc 1 400 }
        Save-StepTimes $runState.Times $runState.Took
        # людина в іншому вікні: значок блимне й покаже підсумок, червоний після помилки
        Set-TaskbarBar $win $(if ($realErr) { 'Error' } elseif ($cancelled) { 'Paused' } else { 'Normal' }) $(if ($realErr) { 1.0 } else { $runState.Share })
        Start-TaskbarFlash $win | Out-Null
        if ($realErr -gt 0) { & $showConsole $true }
        if ($realErr -gt 0) { $ui.RunReport.Visibility = 'Visible' }
        & $lockUi $false
        if ($runState.Action -eq 'apply') {
            $script:Revertable = @(Get-RevertableKeys)
            # ці компоненти Windows остаточно вимкне перезавантаження, а старий стан лежить у кеші
            $boot = @($runState.Summary | Where-Object { $_.State -eq 'boot' } | ForEach-Object { $_.Id })
            if ($script:FeatureStateCache) { if ('HD_SMB1' -in $boot) { $script:FeatureStateCache['SMB1Protocol'] = 'DisablePending' }; if ('PR_RECALL' -in $boot) { $script:FeatureStateCache['Recall'] = 'DisablePending' } }
            if ($script:FeatureStateCache) { foreach ($r in @($runState.Summary | Where-Object { $_.State -in 'back', 'backboot' })) { if ($r.Id -eq 'HD_SMB1') { $script:FeatureStateCache['SMB1Protocol'] = 'EnablePending' } elseif ($r.Id -eq 'PR_RECALL') { $script:FeatureStateCache['Recall'] = 'EnablePending' } } }
            # зняті позначки: ці пункти відкочено разом із застосуванням інших
            foreach ($k in @($runState.Job.Revert)) {
                if (-not $k -or -not $boxes[$k]) { continue }
                $checked[$k] = $true
                if ($Choices.Contains($k)) { [void](& $syncPick $k) }
                $applied[$k] = [bool](& $isOn $k)
            }
            # «ok»: фоновий процес щойно перечитав пункт і побачив зміну. Удруге не питаємо, щоб вікно не завмирало
            $sure = @($runState.Summary | Where-Object { $_.State -eq 'ok' -and $_.Id -notin $OneShot -and $_.Id -ne 'APPS' -and -not $Choices.Contains([string]$_.Id) } | ForEach-Object { [string]$_.Id })
            foreach ($k in $boxes.Keys) {
                if (-not $boxes[$k].IsChecked -or $applied[$k] -or -not $checked[$k]) { continue }
                if ($k -in $sure -and -not $useless.ContainsKey($k)) { $applied[$k] = $true; [void]$unsure.Remove($k); continue }
                if ((& $isOn $k) -or ($k -in $boot -and $k -in $LateItems)) { $applied[$k] = $true }
                elseif ($Choices.Contains($k) -and (Test-Applied $k)) { $bulk.On = $true; $boxes[$k].IsChecked = $false; $bulk.On = $false }
            }
            & $refresh
        } elseif ($runState.Action -in 'undo', 'revert') {
            $script:Revertable = @(Get-RevertableKeys)
            # повернене відкатом: старий стан компонентів у кеші вже не дійсний
            if ($script:FeatureStateCache) { foreach ($r in @($runState.Summary | Where-Object { $_.State -in 'back', 'backboot' })) { if ($r.Id -eq 'HD_SMB1') { $script:FeatureStateCache['SMB1Protocol'] = 'EnablePending' } elseif ($r.Id -eq 'PR_RECALL') { $script:FeatureStateCache['Recall'] = 'EnablePending' } } }
            # пункти, яких відкат не торкався, вікно перечитає потроху вже після підсумку: інакше воно завмирало б
            $reread.Queue.Clear(); $reread.Changed = $false
            $touched = @($runState.Job.Revert) + @($runState.Job.Undo | ForEach-Object { $_.Key }) + @($runState.Summary | ForEach-Object { $_.Id })
            $bulk.On = $true
            foreach ($k in $boxes.Keys) {
                if ($k -notin $touched) { $boxes[$k].IsChecked = [bool]$applied[$k]; if ($k -notin $SlowKeys -and $checked[$k]) { [void]$reread.Queue.Add($k) }; continue }
                $checked[$k] = $true
                if ($Choices.Contains($k) -and -not (& $syncPick $k)) { & $setPick $k $Choices[$k].List[0].V }
                $applied[$k] = [bool](& $isOn $k)
                $boxes[$k].IsChecked = [bool]$applied[$k]
            }
            $bulk.On = $false
            & $refresh
            if ($reread.Queue.Count) { $rereadTimer.Start() }
        }
        elseif ($runState.Action -eq 'edgeback') {
            $applied['EDGEOFF'] = [bool](Test-Applied 'EDGEOFF')
            $bulk.On = $true; $boxes['EDGEOFF'].IsChecked = $applied['EDGEOFF']; $bulk.On = $false
            # повернули самі: нагадувати, що твік перестав діяти, не треба
            if (-not $applied['EDGEOFF']) { $script:Lost = @($script:Lost | Where-Object { $_ -ne 'EDGEOFF' }) }
            & $refresh; & $showLost; & $rememberState
        }
        if ($script:GuiCat.Page -eq 'settings' -and $ui.HistoryBox.IsExpanded) { & $loadHistory }
        # запам'ятовуємо видалені вбудовані програми, щоб помітити, якщо Windows їх поверне
        if ($runState.Action -eq 'apply' -and 'APPS' -in $runState.Job.Sel) { Add-RemovedApps @($runState.Job.Apps); & $showReturned }
        if ($gone.Count) {
            $store = @($gone | Where-Object { $_.Removed -and $_.App.Kind -eq 'store' } | ForEach-Object { ([string]$_.App.Key -split '_')[0] })
            if ($store.Count) { Add-RemovedApps $store; & $showReturned }
        }
        if ($runState.Action -in 'undo', 'revert') { & $showCrash }
        if ($runState.Action -in 'apply', 'undo', 'revert', 'fixupdate') { & $showBroken; if ($script:GuiCat.Page -eq 'help') { & $showHelp } }
        if ($runState.Action -eq 'setup' -and 'REG' -in $runState.Job.Setup) { $script:Revertable = @(Get-RevertableKeys); & $showBroken }
        if ($runState.Action -in 'fixupdate', 'setup') { & $showPulse }
        if ($runState.Action -in 'apply', 'undo', 'revert', 'setup') { & $showCompare }
        if ($runState.Action -in 'apply', 'undo', 'revert') {
            & $showLost; & $rememberState; & $showPulse
            if ($script:OnlyPicked) { $script:OnlyPicked = $false; & $filter }
        }
        if ($runState.Action -in 'clean', 'winsxs') { & $showFree; & $measure; & $addLater 'disks' 1 $checkDisks }
        if ($runState.Action -in 'install', 'update', 'updateall', 'uninstall', 'cleanup') {
            Start-AppStatus
            $script:InstalledReady = $false; $script:StartupShown = $false
            if ($script:GuiCat.Page -eq 'apps') { & $filter }
        }
        if ($left.Count) {
            & $quietBar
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
                $text += if ($runState.Job.Folder -like "$env:SystemDrive*") { 'Вона лежить на системному диску. Перенесіть цю папку на флешку або інший диск, інакше після перевстановлення Windows її не буде.' } else { 'На новій Windows запустіть із цієї папки Start.bat, відкрийте «Інструменти», «Після інсталяції» і натисніть «Повернути драйвери».' }
                if ((Show-Msg $text 'Копія драйверів' 'Choice:Показати папку!Закрити' 'Information') -eq 'Показати папку') { Start-Process explorer.exe "/select,`"$saved`"" }
            }
            & $quietBar
        } elseif ($runState.Summary) {
            $job = $runState.Job
            # твіки повторюємо і після зауважень, програми лише після помилок і скасування
            $states = if ($job.Action -eq 'cleanup') { @() } elseif ($job.Action -eq 'apply') { 'fail', 'warn', 'cancel' } else { 'fail', 'cancel' }
            $again = @($runState.Summary | Where-Object { $_.State -in $states -and $_.Id -notin 'POINT', 'COPY' } | ForEach-Object { $_.Id })
            # лише те, що справді застосувалося цього разу й має запис для відкату
            $fresh = if ($job.Action -eq 'apply') { @($runState.Summary | Where-Object { $_.State -in 'ok', 'boot', 'warn' -and $applied[$_.Id] -and $_.Id -in $script:Revertable } | ForEach-Object { $_.Id }) } else { @() }
            $fixed = $job.Action -eq 'fixupdate'
            if ($fixed -or $job.Action -eq 'winsxs') { $again = @() }
            & $keepState
            # підсумок з'являється сам, навіть якщо вікно виконання згорнуто
            & $hideRun
            $next = Show-Summary $runState.Summary $again.Count $cancelled $fresh.Count $(if ($fixed) { 'Перевірити оновлення' }) -NoBoot:($job.Action -in 'apply', 'undo', 'revert', 'clean', 'winsxs', 'edgeback')
            & $quietBar
            if ($next -eq 'extra') { Start-Process explorer.exe 'ms-settings:windowsupdate' }
            if ($next -eq 'restart') { & $restartPc 'Частина змін запрацює лише після перезавантаження.' }
            if ($next -eq 'undo') {
                # лише цей запуск: старіші записи тих самих пунктів лишаються в історії
                $lastRun = Get-UndoRuns | Where-Object { $_.Rows.Count } | Select-Object -First 1
                & $startEmbedded @{ Action = 'undo'; Undo = @($fresh | ForEach-Object { @{ Folder = $lastRun.Folder; Key = $_; Force = $false } }) }
            }
            elseif ($next -eq 'retry') {
                if ($job.Action -eq 'apply') { & $startEmbedded @{ Action = 'apply'; Sel = $again; Revert = @(); Apps = $job.Apps; EdgeData = [bool]$job.EdgeData; Retry = $true } }
                elseif ($job.Action -eq 'clean') { & $startEmbedded @{ Action = 'clean'; Clean = [string[]]@($again) } }
                elseif ($job.Action -in 'updateall', 'edgeback') { & $startEmbedded @{ Action = $job.Action } }
                else { & $startEmbedded @{ Action = $job.Action; Install = $again } }
            }
            elseif ($next -ne 'restart' -and $job.Action -in 'apply', 'undo', 'revert' -and @($runState.Summary | Where-Object { $_.State -in 'ok', 'back' -and $_.Id -in $ExplorerItems }).Count) {
                if ((Show-Msg "Частину змін буде видно лише після перезапуску Провідника.`n`nПанель завдань зникне на кілька секунд, а відкриті вікна папок закриються. Інші програми працюватимуть далі. Перезапустити зараз?" 'Перезапуск Провідника' 'Choice:Перезапустити!Пізніше' 'Question') -eq 'Перезапустити') { Restart-Explorer }
            }
        } else { & $openRun }
        } catch { & $appendConsole "Внутрішня помилка вікна: $($_.Exception.Message)" 'error' }
    })
    $ui.RunLog.Add_Click({ & $showConsole ($ui.RunConsoleBox.Visibility -ne 'Visible') })
    $ui.RunPause.Add_Click({
        if ($runState.Done -or -not $runState.File) { return }
        if ($runState.Paused) { Remove-Item "$($runState.File).pause" -Force -ErrorAction SilentlyContinue; $runState.Paused = $false; & $skipTime ((Get-Date) - $runState.PausedAt); $this.Content = 'Пауза'; $ui.RunStatus.Text = 'Виконання відновлено' }
        else { $null = New-Item "$($runState.File).pause" -ItemType File -Force; $runState.Paused = $true; $runState.PausedAt = Get-Date; $this.Content = 'Продовжити'; $ui.RunStatus.Text = 'Виконання призупинено' }
    })
    $ui.RunCancel.Add_Click({
        if ($runState.Done) { & $hideRun; & $quietBar; return }
        $null = New-Item "$($runState.File).cancel" -ItemType File -Force; $this.IsEnabled = $false; $this.Content = 'Зупиняю…'
        $runState.Stopping = $true; & $showWait
    })
    $ui.BtnUndo.Add_Click({
        if (-not $runState.Done) { return }
        if (-not @(Get-UndoRuns).Count) { (Show-Msg 'Історія порожня: ApexTune ще нічого не змінював на цьому ПК.' 'ApexTune' 'OK' 'Information') | Out-Null; return }
        $picks = Show-UndoHistory $win
        if ($picks) { & $startEmbedded @{ Action = 'undo'; Undo = @($picks) } }
    })
    # пункти для вікна «Що зміниться»
    $placeOf = @{}; foreach ($c in $categories) { foreach ($k in $c.K) { $placeOf[$k] = $c.T } }
    $script:PlanPicks = @{}
    $planOf = {
        param($Sel, $Back, $Apps)
        foreach ($i in $Items | Where-Object { $_.K -in $Sel }) {
            $k = $i.K; $notes = @()
            $option = if ($Choices.Contains($k)) { Get-PickOption $k $script:PlanPicks[$k] }
            if ($useless.ContainsKey($k)) { $notes += $useless[$k] } elseif ($unsure.ContainsKey($k)) { $notes += "Чи це вже діє, перевірити не вдалося. $($unsure[$k])" }
            if ($breakNotes.ContainsKey($k)) { $notes += $breakNotes[$k] }
            if ($planNotes.ContainsKey($k)) { $notes += $planNotes[$k] }
            if ($script:IsLaptop -and $laptopNotes.ContainsKey($k)) { $notes += "Це ноутбук. $($laptopNotes[$k])" }
            $names = @(if ($k -eq 'APPS') { $Apps | Where-Object { $_ } | ForEach-Object { $BundledApps[$_] -replace '\s*\(.*$', '' } }) -join ', '
            $about = if ($k -eq 'APPS') { if ($names) { "Буде видалено: $names." } else { 'Які саме програми видалити, ви виберете на наступному кроці.' } }
                elseif ($Choices.Contains($k)) { $option.P } elseif ($plainText.ContainsKey($k)) { $plainText[$k] } else { $i.Desc -replace '^Що робить:\s*', '' }
            $final = [string]$OneWayItems[$k]
            if ($k -eq 'EDGEOFF') {
                $about = if ($script:EdgeData) { 'Буде видалено браузер Edge разом із закладками, паролями, історією та кешем. WebView2 лишиться.' } else { 'Буде видалено браузер Edge. Його дані та WebView2 лишаться.' }
                if ($script:EdgeData) { $final = 'Дані Edge зникнуть назавжди, якщо їх не синхронізовано. Сам браузер можна встановити знову кнопкою на картці.' } else { $final = ''; $notes += 'Повернути Edge можна кнопкою на картці. Оновлення Windows може встановити його й само.' }
            }
            [pscustomobject]@{ Key = $k; Title = "$($i.Q -replace '\s*\[[^\]]+\]\s*$', '')$(if ($option) { ": $($option.T)" })"; Text = $about.Substring(0, 1).ToUpper() + $about.Substring(1); Place = $placeOf[$k]
                               Own = [string]$pcNotes[$k]; Risks = $notes; Final = $final; Boot = $k -in $RebootItems; Undo = $false }
        }
        foreach ($k in $Back) {
            [pscustomobject]@{ Key = $k; Title = $itemByKey[$k].Q -replace '\s*\[[^\]]+\]\s*$', ''; Text = 'Повернеться так, як було до ApexTune.'; Place = $placeOf[$k]
                               Own = ''; Risks = @(); Final = ''; Boot = $k -in $RebootItems; Undo = $true }
        }
    }
    # подробиці одного твіку
    $showDetails = {
        param([string]$Key)
        if ($script:Loading) { return }
        $i = $itemByKey[$Key]; $name = $i.Q -replace '\s*\[[^\]]+\]\s*$', ''; $about = $i.Desc -replace '^Що робить:\s*', ''
        $risks = @(if ($pcNotes.ContainsKey($Key)) { "Саме для вашого ПК: $($pcNotes[$Key])" }; if ($useless.ContainsKey($Key)) { $useless[$Key] } elseif ($unsure.ContainsKey($Key)) { "Чи це вже діє, перевірити не вдалося. $($unsure[$Key])" }; if ($breakNotes.ContainsKey($Key)) { $breakNotes[$Key] }; if ($planNotes.ContainsKey($Key)) { $planNotes[$Key] })
        $undo = & $undoText $Key
        $win.Cursor = 'Wait'
        try { $rows = @(Get-TweakDetails $Key @(Get-UndoRuns)) } finally { $win.Cursor = $null }
        Show-TweakDetails @{ Title = $name; About = $about.Substring(0, 1).ToUpper() + $about.Substring(1); Applied = [bool]$applied[$Key]; Boot = $Key -in $RebootItems; Undo = $undo; Risks = $risks; Unread = $Key -notin $TraceNone; Who = [string]$ForWhom[$Key] } $rows
    }
    # сторінка «Щось не працює?»
    $causesOf = {
        param([string[]]$Keys)
        foreach ($k in $Keys) {
            if (-not $itemByKey.ContainsKey($k)) { continue }
            $note = if ($breakNotes.ContainsKey($k)) { $breakNotes[$k] } elseif ($planNotes.ContainsKey($k)) { $planNotes[$k] } elseif ($plainText.ContainsKey($k)) { $plainText[$k] } else { $itemByKey[$k].Desc -replace '^Що робить:\s*', '' }
            [pscustomobject]@{ Key = $k; Title = $itemByKey[$k].Q -replace '\s*\[[^\]]+\]\s*$', ''; Note = $note; On = [bool]$applied[$k]; Undo = $k -in $script:Revertable }
        }
    }
    $showHelp = { Update-HelpPage $causesOf }
    Initialize-HelpPage $win $ui.HelpPanel {
        param([string]$What, $Data)
        if (-not $runState.Done -and $What -ne 'open') { return }
        switch ($What) {
            'open'   { Start-Process explorer.exe ([string]$Data) }
            'repair' {
                $tile = $script:HelpTiles.repair
                if ($tile.Busy) { return }
                $tile.Busy = $true; $tile.Text.Text = 'Перевіряю, що заважає оновленням…'
                Start-Background { Get-UpdateHealth } @() {
                    param($Result, $Failure)
                    $tile = $script:HelpTiles.repair; $tile.Busy = $false; $tile.Text.Text = $tile.About
                    # людина вже пішла з цієї сторінки або запустила інше: вікном не заважаємо
                    if ($script:GuiCat.Page -ne 'help' -or -not $runState.Done -or $ui.Search.Text.Trim()) { return }
                    if (-not $Result.Count) { (Show-Msg "Не вдалося перевірити Windows Update: $(if ($Failure) { $Failure } else { 'Windows не відповіла.' })" 'ApexTune' 'OK' 'Warning') | Out-Null; return }
                    if (Show-UpdateRepair $Result[0]) { & $startEmbedded @{ Action = 'fixupdate' } }
                } @('Get-UpdateHealth', 'Test-RestartPending', 'Get-RegValue', 'Format-Size', 'Get-ComputerSystemCached') @{ UpdateServices = $UpdateServices; UpdatePolicies = $UpdatePolicies; UpdatePolicyKey = $UpdatePolicyKey } 60
            }
            'sfc'    {
                if ((Show-Msg "Перевірити й відновити системні файли Windows?`n`nСпершу DISM завантажить справні копії з Microsoft, потім SFC замінить пошкоджені. Може тривати від 10 хвилин до години. Не вимикайте ПК." 'Перевірка системних файлів' 'YesNo' 'Question') -eq 'Yes') {
                    & $startEmbedded @{ Action = 'apply'; Sel = @('SYSREPAIR'); Revert = @(); Apps = @(); Retry = $true }
                }
            }
            'back'   {
                $choice = Show-ChangePlan 'Повернути, як було' 'Ці налаштування стануть такими, як до ApexTune. Застосувати їх знову можна будь-коли.' @(& $planOf @() @($Data) @())
                if ($choice -and $choice.Back.Count) { & $startEmbedded @{ Action = 'revert'; Revert = [string[]]@($choice.Back) } }
            }
        }
    }
    # запуск, який минулого разу обірвався
    $dropNotice = { param([string]$Id) foreach ($old in @($ui.Notices.Children | Where-Object { $_.Uid -eq $Id })) { $ui.Notices.Children.Remove($old) }; & $showOverview }
    $askBroken = {
        $run = $script:Broken
        if (-not $run -or -not $runState.Done) { return }
        $names = @($run.Rows | Where-Object { -not $_.Data.Undone } | ForEach-Object { $_.Key } | Select-Object -Unique).Count
        $answer = Show-Msg "Роботу від $($run.Time.ToString('dd.MM.yyyy HH:mm')) було перервано, можливо, через вимкнення ПК. ApexTune встиг змінити пунктів: $names.`n`nПерегляньте ці зміни й за потреби поверніть, як було, або лишіть їх." 'Перервана робота' 'Choice:Переглянути|Лишити зміни!Пізніше' 'Warning'
        if ($answer -eq 'Лишити зміни') { try { Set-RunSeen $run } catch { Save-Fault 'Позначка в історії змін' $_ }; & $showBroken }
        elseif ($answer -eq 'Переглянути') {
            $picks = Show-UndoHistory $win $run.Folder
            if ($picks) { & $startEmbedded @{ Action = 'undo'; Undo = @($picks) } }
        }
    }
    $showBroken = {
        $script:Broken = Get-BrokenRun @(Get-UndoRuns)
        if ($script:Broken) { & $showNotice 'broken' "⚠ Роботу від $($script:Broken.Time.ToString('dd.MM.yyyy HH:mm')) було перервано" $Theme.Warn $null $askBroken } else { & $dropNotice 'broken' }
    }
    # синій екран після застосування твіків
    $askCrash = {
        $c = $script:Crash
        if (-not $c -or -not $runState.Done) { return }
        $names = @{}; foreach ($i in $Items) { $names[$i.K] = $i.Q -replace '\s*\[[^\]]+\]\s*$', '' }
        $text = Get-CrashText $c $names
        $answer = Show-Msg $text 'Синій екран після змін' 'Choice:Переглянути зміни|Не нагадувати!Пізніше' 'Warning'
        if ($answer -eq 'Не нагадувати') { Save-CrashSeen $c; $script:Crash = $null; & $dropNotice 'crash' }
        elseif ($answer -eq 'Переглянути зміни') {
            $picks = Show-UndoHistory $win $c.Run.Folder
            if ($picks) { & $startEmbedded @{ Action = 'undo'; Undo = @($picks) } }
        }
    }
    # питаємо Windows про збої лише тоді, коли є що повертати
    $checkCrash = {
        $from = Get-CrashStart @(Get-UndoRuns)
        if (-not $from) { return }
        Start-Background $CrashCheck @($from) {
            param($Result)
            $script:Crash = Find-TweakCrash @($Result) @(Get-UndoRuns)
            if (-not $script:Crash) { return }
            & $showNotice 'crash' "⚠ Після змін ApexTune був синій екран: $($script:Crash.Time.ToString('dd.MM.yyyy HH:mm'))" $Theme.Warn $null $askCrash
            # вікно відкриваємо самі, лише поки людина ще нічого не почала
            $picked = @($allKeys | Where-Object { [bool]$boxes[$_].IsChecked -ne [bool]$applied[$_] }).Count
            if ($script:GuiCat.Page -eq 'overview' -and -not $picked -and $runState.Done -and -not $win.OwnedWindows.Count -and -not $ui.Search.Text) { & $askCrash }
        } @() $null 30
    }
    # після відкату нагадувати вже нема про що
    $showCrash = {
        if (-not $script:Crash) { return }
        $now = Find-TweakCrash @($script:Crash) @(Get-UndoRuns)
        if ($now -and ($now.Likely.Count -or -not $script:Crash.Likely.Count)) { $script:Crash = $now; return }
        Save-CrashSeen $script:Crash; $script:Crash = $null; & $dropNotice 'crash'
    }
    # вбудовані програми, які знову з'явилися
    $askReturned = {
        $list = @($script:Returned.Apps)
        if (-not $list.Count -or -not $runState.Done) { return }
        $names = @($list | ForEach-Object { $BundledApps[$_] -replace '\s*\(.*$', '' }) -join "`n•  "
        $why = if ($script:Returned.Updated) { 'Windows відтоді оновилася й могла встановити їх знову.' } else { 'Їх могла встановити Windows або ви самі.' }
        $answer = Show-Msg "Ви видалили ці програми через ApexTune, але вони знову є:`n`n•  $names`n`n$why Якщо видалити, зникнуть і їхні дані." 'Програми повернулися' 'Choice:Видалити знову|Лишити їх!Пізніше' 'Question'
        if ($answer -eq 'Лишити їх') { Save-RemovedApps @((Read-RemovedApps).Apps | Where-Object { $_ -notin $list }); & $showReturned }
        elseif ($answer -eq 'Видалити знову') { & $startEmbedded @{ Action = 'apply'; Sel = @('APPS'); Revert = @(); Apps = $list; Retry = $true } }
    }
    $showReturned = {
        $script:Returned = Get-ReturnedApps @(Get-UndoRuns)
        $n = @($script:Returned.Apps).Count
        if ($n) { & $showNotice 'returned' $(if ($script:Returned.Updated) { "⚠ Після оновлення Windows повернулися видалені програми: $n" } else { "⚠ Знову встановлено видалені програми: $n" }) $Theme.Warn $null $askReturned } else { & $dropNotice 'returned' }
    }
    # імпорт копії або профілю: що додасться, що вже діє, чого у файлі немає і які ризики
    $readImport = {
        param($Data, [string[]]$Wanted)
        $Wanted = @($Wanted | Where-Object { $_ } | ForEach-Object { if ($script:Children.ContainsKey([string]$_)) { $script:Children[[string]$_] } else { [string]$_ } } | Select-Object -Unique)
        $known = @($Wanted | Where-Object { $boxes.ContainsKey($_) })
        # у файлах старих версій варіанта немає: там був лише перший
        $filePicks = Read-Picks $Data.Choices
        foreach ($k in $Choices.Keys) { if ($k -in $known -and -not $filePicks.ContainsKey($k)) { $filePicks[$k] = $Choices[$k].List[0].V } }
        $other = @($known | Where-Object { $applied[$_] -and $Choices.Contains($_) -and $filePicks[$_] -ne (Get-Pick $_) })
        $dead = @($known | Where-Object { -not $applied[$_] -and $useless.ContainsKey($_) })
        $new = @($known | Where-Object { (-not $applied[$_] -and $_ -notin $dead) -or $_ -in $other })
        $extra = @($allKeys | Where-Object { $applied[$_] -and $_ -notin $known })
        $off = @($extra | Where-Object { $_ -in $script:Revertable }); $stuck = @($extra | Where-Object { $_ -notin $off })
        $same = @($known | Where-Object { $applied[$_] -and $_ -notin $other })
        # очищення й точка відновлення більше не твіки: старі файли можуть про них згадувати
        $strange = @($Wanted | Where-Object { -not $boxes.ContainsKey($_) -and $_ -notin $absent -and $_ -notin 'CLEAN', 'CLEANPLUS', 'RP' })
        $script:FilePicks = $filePicks
        return @{ New = $new; Same = $same; Dead = $dead; Off = $off; Stuck = $stuck; Strange = $strange; Absent = @($Wanted | Where-Object { $_ -in $absent }).Count; Picks = $filePicks }
    }
    # рядки для перегляду за вкладками. $Tick: чи позначити пункт одразу
    $viewRows = {
        param($File, [scriptblock]$Tick, [scriptblock]$Care)
        $script:PlanPicks = $File.Picks; $script:EdgeData = $false
        try { $plan = @(& $planOf @($File.New + $File.Same + $File.Dead) @($File.Off + $File.Stuck) @()) } finally { $script:PlanPicks = @{} }
        $byKey = @{}; foreach ($p in $plan) { $byKey[$p.Key] = $p }
        foreach ($sec in $sections) {
            foreach ($k in $sec.K) {
                $p = $byKey[$k]
                if (-not $p) { continue }
                $kind = if ($k -in $File.New) { 'new' } elseif ($k -in $File.Same) { 'same' } elseif ($k -in $File.Dead) { 'dead' } else { 'off' }
                [pscustomobject]@{ Item = $p; Kind = $kind; Tab = $placeOf[$k]; Section = $sec.T; Lock = $k -in $File.Stuck
                                   On = $kind -eq 'new' -and (-not $Tick -or (& $Tick $k))
                                   Care = $kind -eq 'new' -and $Care -and (& $Care $k)
                                   Why = $(if ($kind -eq 'dead') { [string]$useless[$k] } elseif ($k -in $File.Stuck) { 'Запису для відкату немає, тому вимкнути це звідси не можна.' } else { '' }) }
            }
        }
    }
    $tabNames = @($categories | Where-Object { $_.K.Count } | ForEach-Object { $_.T })
    $fileAge = { param($Data) $when = try { ([datetime]$Data.Created).ToString('dd.MM.yyyy HH:mm') } catch { '' }; "Файл створено $(if ($when) { $when } else { 'невідомо коли' }), версія ApexTune: $(if ($Data.Version) { Get-ShownVersion $Data.Version } else { 'невідома' })." }
    $showImport = {
        param([string]$Title, $Data, [string[]]$Wanted)
        $file = & $readImport $Data $Wanted
        $intro = "$(& $fileAge $Data) Поки ви не натиснете кнопку внизу, нічого не зміниться."
        if ($file.Strange.Count) { $intro += " Ця версія ApexTune не знає пунктів: $($file.Strange -join ', ')." }
        if ($file.Absent) { $intro += " Пропущено твіки, для яких на цьому ПК немає програми або батареї: $($file.Absent)." }
        return Show-TweakView $Title $intro @(& $viewRows $file) $tabNames $(if ($script:OtherUser) { "⚠ $script:OtherUser" })
    }
    # --- готові набори
    $risky = { param($k) $itemByKey[$k].RecType -eq 'no' -or [bool]$OneWayItems[$k] }
    $tickSet = { param($k) -not (& $avoid $k) -and -not (& $risky $k) }
    # не радимо саме на цьому ПК: такі кнопка «Позначити й обережні» не чіпає
    $careSet = { param($k) -not (& $avoid $k) -and (& $risky $k) }
    # позначає пункти набору. Попередній набір знімає, а те, що людина позначила сама, лишає
    $markSet = {
        param([string[]]$Keys, $Picks)
        $bulk.On = $true
        try {
            foreach ($k in @($script:SetMarks)) { if ($k -and -not $applied[$k]) { $boxes[$k].IsChecked = $false } }
            foreach ($k in $Choices.Keys) { if ($k -in $Keys -and $Picks.ContainsKey($k)) { & $setPick $k $Picks[$k]; $applied[$k] = [bool](& $isOn $k) } }
            $script:SetMarks = @($Keys | Where-Object { -not $applied[$_] -and -not $boxes[$_].IsChecked })
            foreach ($k in $Keys) { $boxes[$k].IsChecked = $true }
        } finally { $bulk.On = $false }
        $script:OnlyPicked = $true; $ui.Search.Text = ''; $searchTimer.Stop(); & $refresh; & $filter
    }
    $openSets = {
        if (-not $runState.Done -or $script:Loading -or $load.On) { return }
        $sets = @(Get-TweakSets); $read = @{}
        $cards = @(foreach ($s in $sets) {
            # варіант (наприклад, вигляд пошуку) змінює лише набір із файла
            $picks = if ($s.Choices) { $s.Choices } else { Get-PicksFor $allKeys }
            $f = & $readImport @{ Choices = $picks } $s.K; $f.Off = $f.Stuck = @(); $read[$s.Id] = $f
            $add = @($f.New | Where-Object { & $tickSet $_ }).Count
            @{ Id = $s.Id; T = $s.T; I = $s.I; For = $s.For; All = $f.New.Count + $f.Same.Count + $f.Dead.Count; On = $f.Same.Count; New = $f.New.Count; Add = $add; Left = $f.New.Count - $add + $f.Dead.Count }
        })
        while ($true) {
            $answer = Show-SetPicker $cards
            if (-not $answer) { return }
            $f = $read[$answer.Id]
            $name = @($sets | Where-Object { $_.Id -eq $answer.Id })[0].T
            if ($answer.Action -eq 'new') {
                $title = "Набір «$name»: що зміниться"; $intro = 'Лише ті твіки набору, які на цьому ПК ще не діють. Поки ви не натиснете кнопку внизу, нічого не зміниться.'
                $shown = @{ New = $f.New; Same = @(); Dead = @(); Off = @(); Stuck = @(); Picks = $f.Picks }
            } else {
                $title = "Набір «$name»: усі твіки"; $intro = 'Усі твіки цього набору за вкладками. Поки ви не натиснете кнопку внизу, нічого не зміниться.'
                $shown = $f
            }
            $choice = Show-TweakView $title $intro @(& $viewRows $shown $tickSet $careSet) $tabNames $(if ($script:OtherUser) { "⚠ $script:OtherUser" })
            # закрили перегляд: назад до вибору набору
            if (-not $choice) { continue }
            & $markSet $choice.Keys $f.Picks
            if ($choice.Action -eq 'apply') { $script:OnlyPicked = $false; & $refresh; & $filter; & $applyKeys @($choice.Keys) @() $false }
            return
        }
    }
    $ui.BtnSets.Add_Click({ & $openSets }); $ui.BtnSetsHome.Add_Click({ & $openSets })
    # твіки, перед якими варто мати точку відновлення: разові дії нічого у Windows не змінюють
    $needPoint = { param($Sel) [bool]@($Sel | Where-Object { $_ -notin $oneOff }).Count }
    # 'yes', 'no' або порожній рядок: людина передумала застосовувати
    $askPoint = { param($Sel) if (& $needPoint $Sel) { Show-RestoreQuestion } else { 'no' } }
    # застосовує саме ці пункти. $Quick: без запитання про точку відновлення
    $applyKeys = {
        param([string[]]$Keys, [string[]]$Back, [bool]$Quick)
        $keysNow = @($Keys | Where-Object { $_ }); $Back = @($Back | Where-Object { $_ }); $apps = @(); $edgeData = $false
        if ('EDGEOFF' -in $keysNow) { $edge = Show-EdgeDialog; if (-not $edge) { return }; $edgeData = $edge.Data }
        if ('APPS' -in $keysNow) {
            $apps = Show-AppPicker @(Get-BundledApps)
            if ($null -eq $apps) { return }
            if (-not $apps.Count) { $boxes['APPS'].IsChecked = $false; $keysNow = @($keysNow | Where-Object { $_ -ne 'APPS' }) }
        }
        if (-not $keysNow.Count -and -not $Back.Count) { return }
        $point = if ($Quick) { 'no' } else { & $askPoint $keysNow }
        if (-not $point) { return }
        & $startEmbedded @{ Action = 'apply'; Sel = $keysNow; Revert = $Back; Apps = $apps; EdgeData = $edgeData; Point = $point -eq 'yes' }
    }
    $useImport = {
        param($Choice)
        $bulk.On = $true
        try {
            foreach ($k in $Choices.Keys) { if ($k -in $Choice.Keys) { & $setPick $k $script:FilePicks[$k]; $applied[$k] = [bool](& $isOn $k) } }
            foreach ($k in $allKeys) {
                if (-not $applied[$k]) { $boxes[$k].IsChecked = $k -in $Choice.Keys } else { $boxes[$k].IsChecked = $k -notin $Choice.Back }
            }
        } finally { $bulk.On = $false }
        $script:OnlyPicked = $Choice.Action -eq 'mark'; & $refresh; & $filter
        if ($Choice.Action -ne 'apply') { return }
        & $applyKeys @($Choice.Keys) @($Choice.Back) $false
    }
    $ui.BtnApply.Add_Click({
        $sel = @($boxes.Keys | Where-Object { $boxes[$_].IsChecked -and -not $applied[$_] }); $back = @($applied.Keys | Where-Object { $applied[$_] -and -not $boxes[$_].IsChecked })
        $waited = $load.Waited; $load.Waited = $false
        if (-not (& $ensure ($sel + $back) $ui.BtnApply)) { return }
        if (-not $sel.Count -and -not $back.Count) { (Show-Msg $(if ($waited) { 'Перевірено: у Windows усе вибране вже так, як ви хотіли. Змінювати нічого.' } else { 'Нічого не вибрано для застосування або відкату.' }) ('ApexTune') ('OK') ('Information')) | Out-Null; return }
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
        $script:EdgeData = $false
        if ('EDGEOFF' -in $sel) { $edge = Show-EdgeDialog; if (-not $edge) { return }; $script:EdgeData = $edge.Data }
        $msg = 'Зніміть позначки з того, що передумали змінювати.'
        if ($sel.Count) { $msg += " Кожну зміну ApexTune запише в історію.$(if (& $needPoint $sel) { ' Далі він запитає, чи створити точку відновлення.' })" }
        if ($script:OtherUser) { $msg += "`n`n⚠ $script:OtherUser" }
        $choice = Show-ChangePlan 'Що зміниться' $msg @(& $planOf $sel $back $apps)
        if (-not $choice) { return }
        $bulk.On = $true
        foreach ($k in $sel) { if ($k -notin $choice.Keys) { $boxes[$k].IsChecked = $false } }
        foreach ($k in $back) { if ($k -notin $choice.Back) { $boxes[$k].IsChecked = $true } }
        $bulk.On = $false; & $refresh
        $sel = @($choice.Keys); $back = @($choice.Back)
        $point = & $askPoint $sel
        if (-not $point) { return }
        $script:GuiSel = $sel; $script:GuiRevert = $back
        & $startEmbedded @{ Action = 'apply'; Sel = $sel; Revert = $back; Apps = $apps; EdgeData = $script:EdgeData; Point = $point -eq 'yes' }
    })
    if (-not $script:LastCat) { $script:LastCat = 'Головна' }
    $startPage = [Math]::Max(0, [array]::IndexOf(@($categories | ForEach-Object { $_.T }), $script:LastCat))
    if ($script:Carry) { $startPage = $script:Carry.Page; $script:AppView = $script:Carry.AppView; $script:MaintView = $script:Carry.MaintView }
    $script:GuiCat = $navs[$startPage].Cat
    if ($script:Carry) { $spot.Seen[[string](& $viewName)] = $script:Carry.Spot }
    $navs[$startPage].Button.IsChecked = $true
    # Стан із минулого разу видно одразу, а Windows перевіряється у фоні. Без нього (перший запуск) пункти чекають на перевірку
    $seen = if ($script:Carry) { $script:Carry } else { Read-LastState $allKeys }
    if ($seen) {
        $script:Loading = $false; $load.At = $seen.At
        if (-not $script:Carry) {
            foreach ($k in $seen.Unsure.Keys) { $unsure[$k] = $seen.Unsure[$k] }
            foreach ($k in $seen.Useless.Keys) { $useless[$k] = $seen.Useless[$k] }
            $picks = Read-Picks $seen.Picks
            foreach ($k in $picks.Keys) { & $setPick $k $picks[$k] }
            $script:IsLaptop = $seen.Laptop; $script:Daily = $seen.Daily
            if ($seen.Pc -and -not $script:PcInfo) { $script:PcInfo = $seen.Pc; & $showFree; & $showPc }
        }
        & $showClean
        if ($script:IsLaptop) { foreach ($n in $noteBlocks.Values) { $n.Visibility = 'Visible' } }
        $bulk.On = $true
        foreach ($k in $allKeys) {
            $applied[$k] = $k -in $seen.Applied
            $boxes[$k].IsChecked = if ($script:Carry) { $k -in $script:Carry.Checked } else { $applied[$k] }
            if ($script:Carry -and $k -notin $script:Carry.Again) { $checked[$k] = $true }
        }
        $bulk.On = $false
    }
    & $filter
    & $refresh
    # імпорт звіряється з усіма пунктами одразу, тому чекає на кінець перевірки
    $lockNames = if ($seen) { 'BtnMore', 'BackupPanel', 'BtnSets', 'BtnSetsHome' } else { 'BtnSets', 'BtnSetsHome', 'BtnUndoPage', 'BtnAuto', 'BtnCat', 'BtnNone', 'BtnFilter', 'BtnMore', 'BackupPanel', 'CleanPanel', 'BtnApply', 'BtnUndo', 'Hub', 'BtnInstall', 'BtnUpdateAll', 'AppsPanel', 'InstalledPanel', 'SetupPanel', 'HelpPanel' }
    foreach ($name in $lockNames) { $ui[$name].IsEnabled = $false }
    if (-not $seen) { foreach ($c in $boxes.Values) { $c.IsEnabled = $false } }

    # перевіряє один пункт. Те, що людина тим часом позначила чи зняла, лишається за нею
    $checkOne = {
        param([string]$Key)
        $was = [bool]$applied[$Key]; $doubted = $unsure.ContainsKey($Key) -or $useless.ContainsKey($Key); $chosen = [bool]$boxes[$Key].IsChecked -ne $was
        try {
            if ($Choices.Contains($Key) -and -not $chosen) { $null = & $syncPick $Key }
            $applied[$Key] = [bool](& $isOn $Key)
            if (-not $chosen) { $bulk.On = $true; $boxes[$Key].IsChecked = $applied[$Key]; $bulk.On = $false }
            & $showState $Key
        } catch { $bulk.On = $false }
        $checked[$Key] = $true; $boxes[$Key].IsEnabled = $true
        if ($applied[$Key] -ne $was -or $doubted -ne ($unsure.ContainsKey($Key) -or $useless.ContainsKey($Key))) { $load.Changed = $true }
    }
    # після відкату: решта пунктів по кілька за раз. Два твіки можуть міняти те саме значення, тому перечитати їх треба
    $reread = @{ Queue = New-Object Collections.ArrayList; Changed = $false }
    $rereadTimer = New-Object Windows.Threading.DispatcherTimer([Windows.Threading.DispatcherPriority]::Background)
    $rereadTimer.Interval = [TimeSpan]::FromMilliseconds(15)
    $rereadTimer.Add_Tick({
        # повна перевірка прочитає все сама
        if ($load.On) { $reread.Queue.Clear(); $rereadTimer.Stop(); return }
        if (-not $runState.Done -or $win.OwnedWindows.Count) { return }
        $pace = [Diagnostics.Stopwatch]::StartNew()
        while ($reread.Queue.Count -and $pace.ElapsedMilliseconds -lt 20) {
            $k = [string]$reread.Queue[0]; $reread.Queue.RemoveAt(0)
            $load.Changed = $false; & $checkOne $k; if ($load.Changed) { $reread.Changed = $true }
        }
        if ($reread.Queue.Count) { return }
        $rereadTimer.Stop()
        if ($reread.Changed) { & $refresh; & $showLost; & $rememberState; & $keepState }
    })
    # наступний пункт черги; повільні стоять у ній, доки Windows не відповість на загальний запит
    $nextKey = {
        for ($n = 0; $n -lt $load.Queue.Count; $n++) {
            $k = [string]$load.Queue[$n]
            if ($checked[$k]) { $load.Queue.RemoveAt($n); $n--; continue }
            if ($k -in $SlowKeys -and -not $load.Slow) { continue }
            $load.Queue.RemoveAt($n); return $k
        }
    }
    $startCheck = {
        param([switch]$Asked)
        if (-not $Asked) { $script:SlowState = $null; & $askSlow }
        $load.On = $true; $load.Slow = $false; $load.Changed = $false; $load.Queue.Clear()
        foreach ($k in $allKeys) { if (-not $checked[$k]) { [void]$load.Queue.Add($k) } }
        # повторна перевірка вікна не закриває: стан уже відомий
        foreach ($name in $(if ($load.First) { $lockNames } else { 'BtnMore', 'BackupPanel', 'BtnSets', 'BtnSetsHome' })) { $ui[$name].IsEnabled = $false }
        $loadTimer.Interval = [TimeSpan]::FromMilliseconds(1); $loadTimer.Start()
    }
    # чужий обліковий запис: про нього варто знати до першого застосування
    $checkAccount = {
        Start-Background $AccountCheck @() {
            param($Result)
            if (-not $Result.Count) { return }
            $script:OtherUser = "ApexTune працює від імені «$($Result[0].Admin)», а у Windows увійшов «$($Result[0].Desk)». Вигляд, Провідник, приватність, автозавантаження й програми зміняться у профілі «$($Result[0].Admin)». Щоб налаштувати профіль «$($Result[0].Desk)», тимчасово зробіть його адміністратором і запустіть ApexTune знову."
            & $showNotice 'account' "⚠ Інший обліковий запис: $($Result[0].Admin)" $Theme.Warn $null { (Show-Msg $script:OtherUser 'Інший обліковий запис' 'OK' 'Warning') | Out-Null }
        } @() $null 60
    }
    $growTimer = New-Object Windows.Threading.DispatcherTimer([Windows.Threading.DispatcherPriority]::ApplicationIdle)
    $growTimer.Interval = [TimeSpan]::FromMilliseconds(120)
    $growTimer.Add_Tick({
        if ($script:PagesReady) { $growTimer.Stop(); return }
        if (-not $runState.Done -or $load.On -or $win.OwnedWindows.Count) { return }
        Initialize-AppPages $win $ui.AppsPanel
        if (-not (Add-AppCards 15)) { $growTimer.Stop() }
    })
    $loadTimer = New-Object Windows.Threading.DispatcherTimer([Windows.Threading.DispatcherPriority]::Background)
    $loadTimer.Interval = [TimeSpan]::FromMilliseconds(1)
    $loadTimer.Add_Tick({
        # поки йде робота, Windows зайнята нею: перевірка почекає
        if (-not $runState.Done) { $loadTimer.Interval = [TimeSpan]::FromMilliseconds(500); return }
        # кілька пунктів за раз, але недовго: вікно весь час відповідає
        $pace = [Diagnostics.Stopwatch]::StartNew()
        while ($true) {
            if ($slow.Done -and -not $load.Slow) {
                $load.Slow = $true; $loadTimer.Interval = [TimeSpan]::FromMilliseconds(1)
                try {
                    if ($script:SlowState.System) { $script:ComputerSystemCache = $script:SlowState.System }
                    if ($script:SlowState.Boot) { $script:BootTime = $script:SlowState.Boot }
                    if ($script:SlowState.Features) { $script:FeatureStateCache = @{} + $script:SlowState.Features } else { Preload-FeatureStates @('Recall', 'SMB1Protocol') }
                    if (-not $script:Carry) { $script:IsLaptop = if ($null -ne $script:SlowState.Laptop) { [bool]$script:SlowState.Laptop } else { Test-Laptop } }
                    foreach ($n in $noteBlocks.Values) { $n.Visibility = if ($script:IsLaptop) { 'Visible' } else { 'Collapsed' } }
                } catch { }
            }
            # те, на що чекала кнопка, перевірено: натискаємо її
            if ($load.Go -and -not @($load.Need | Where-Object { -not $checked[$_] }).Count) {
                $load.Press = $load.Go; $load.Go = $null; $load.Need = @(); $load.Waited = $true; & $refresh
                [void]$win.Dispatcher.BeginInvoke([Action]{ $load.Press.RaiseEvent((New-Object Windows.RoutedEventArgs ([Windows.Controls.Primitives.ButtonBase]::ClickEvent))); $load.Waited = $false })
                return
            }
            $key = & $nextKey
            if (-not $key) {
                if (-not $load.Queue.Count) { break }
                # решта пунктів чекає на Windows. Якщо вона мовчить надто довго, питаємо звичайним способом
                if (-not $slow.Since) { $slow.Since = Get-Date; $loadTimer.Interval = [TimeSpan]::FromMilliseconds(50) }
                if (((Get-Date) - $slow.Since).TotalSeconds -ge 20) { $slow.Done = $true; continue }
                return
            }
            & $checkOne $key
            if ($script:Loading) {
                $ui.BaseNow.Text = "$($checked.Count)"; Set-Dial $ui.BaseArc ($checked.Count / $allKeys.Count) 200
                $ui.Warn.Text = "Перевіряю налаштування Windows: $($checked.Count) з $($allKeys.Count)"
            } else { & $showCheck }
            if ($pace.ElapsedMilliseconds -gt 25) { return }
        }
        # відкрито вікно з питанням: зміни на екрані почекають, доки його закриють
        if ($win.OwnedWindows.Count) { $loadTimer.Interval = [TimeSpan]::FromMilliseconds(200); return }
        $loadTimer.Stop(); $first = $load.First; $wasLoading = $script:Loading
        $load.First = $false; $load.On = $false; $script:Loading = $false; $script:SlowState = $null
        $load.At = if ($first -and $script:Carry.Full) { $script:Carry.At } else { Get-Date }
        foreach ($name in $lockNames) { $ui[$name].IsEnabled = $true }
        $check = Get-LostTweaks @($applied.Keys | Where-Object { $applied[$_] }) $allKeys
        & $showReturned
        # про повернуті програми є окреме повідомлення
        $script:Held = @($check.Keys | Where-Object { $unsure.ContainsKey($_) })
        # вимкнене до перезавантаження Windows може ще показувати ввімкненим
        $wait = @((Get-RestartNeed @(Get-UndoRuns)).Keys)
        $script:Lost = @($check.Keys | Where-Object { $_ -notin $script:Held -and $_ -notin $wait -and ($_ -ne 'APPS' -or -not @($script:Returned.Apps).Count) }); $script:LostUpdated = $check.Updated; $script:LostPicks = $check.Picks
        & $showLost; & $showPulse
        # поки є що показати, пам'ятаємо попередній стан: нагадування переживе перезапуск
        if (-not $script:Lost.Count) { & $rememberState }
        & $refresh
        if ($wasLoading -or $load.Changed) { & $filter }
        & $keepState
        if (-not $first) { return }
        # решта перевірок іде по одній: разом вони надовго завантажували б диск і процесор старого ПК
        & $showFree
        if (-not $script:AutoResumeSetup -and -not $script:Carry.Full) { & $addLater 'crash' 0 $checkCrash }
        & $addLater 'account' 0 $checkAccount
        & $addLater 'release' 0 { Start-Background $ReleaseCheck @($AppVersion) {
            param($Result)
            if ($Result.Count) { & $showNotice 'update' "Оновити до $($Result[0].Version)" $Theme.AccentText $Result[0] $startUpdate }
        } @() $null 30 }
        & $addLater 'pc' 0 $checkPc
        & $addLater 'smb' 2 { Start-Background $SmbCheck @() {
            param($Result)
            $names = @($Result | Where-Object { $_ })
            if ($names.Count) { $pcNotes['HD_SMB1'] = "Зараз через SMBv1 відкрито мережеві папки: $($names -join ', '). Після вимкнення вони стануть недоступні."; if ($script:InfoKey -eq 'HD_SMB1') { & $showInfo 'HD_SMB1' } }
        } @() $null 60 }
        & $addLater 'boots' 4 $readBoots
        $few = try { $d = New-Object IO.DriveInfo $env:SystemDrive; $d.AvailableFreeSpace / $d.TotalSize -lt 0.1 } catch { $false }
        if ($few -or (& $isOld 'Disks')) { & $addLater 'disks' 10 $checkDisks }
        if (& $isOld 'Clean') { & $addLater 'sizes' 20 $measure }
        # картки каталогу готуємо заздалегідь, потроху: тоді розділ «Програми» відкривається одразу
        $growTimer.Start()
        $updated = Get-UpdateResult
        if ($updated -eq 'ok') { & $showNotice 'updated' "✓ Оновлено до $(Get-ShownVersion $AppVersion)" $Theme.AccentText $null { $ui.Notices.Children.Remove($this); & $showOverview } }
        elseif ($updated) { (Show-Msg "Оновлення не вдалося: $updated" 'ApexTune' 'OK' 'Warning') | Out-Null }
        if ($script:UpdateInstall) { & $script:UpdateInstall }
        Add-Content -LiteralPath (Join-Path $LogDir 'startup.txt') -Value ('{0:yyyy-MM-dd HH:mm:ss}  стан системи перевірено за {1:N1} с' -f (Get-Date), $timer.Elapsed.TotalSeconds) -Encoding UTF8 -ErrorAction SilentlyContinue
        # робота, яка пережила збій вікна, важливіша за решту нагадувань
        if (& $attachJob) { return }
        & $showBroken
        if ($script:Broken -and -not $script:AutoResumeSetup -and -not $script:Carry.Full) { & $askBroken }
        if ($script:AutoResumeSetup) {
            $script:AutoResumeSetup = $false
            $pending = @(Get-SetupResume)
            if ($pending.Count -gt 0 -and $script:StartGuiJob) {
                & $script:StartGuiJob @{ Action = 'setup'; Setup = $pending }
            } else {
                [void](Show-Msg 'Не знайдено збережених кроків для автоматичного продовження. Можна продовжити встановлення вручну з меню.' 'ApexTune' 'OK' 'Information')
            }
        }
    })
    & $refresh
    $win.Add_Closing({ if (-not $runState.Done) { $_.Cancel = $true; (Show-Msg ('Дочекайтеся завершення поточної операції або зупиніть її у вікні виконання.') ('ApexTune') ('OK') ('Information')) | Out-Null } })
    $win.Add_Closed({ & $keepState; $loadTimer.Stop(); $rereadTimer.Stop(); $growTimer.Stop(); $laterTimer.Stop(); $searchTimer.Stop(); $hoverTimer.Stop(); $runTimer.Stop(); if ($script:SpaceView -and $script:SpaceView.Scan) { $script:SpaceView.Scan.Cancel = $true }; $script:LastCat = $script:GuiCat.T })

    # keep the window inside smaller screens
    $area = [Windows.SystemParameters]::WorkArea
    $win.MinWidth = [Math]::Min($win.MinWidth, $area.Width); $win.MinHeight = [Math]::Min($win.MinHeight, $area.Height)
    $win.Width = [Math]::Min($win.Width, $area.Width); $win.Height = [Math]::Min($win.Height, $area.Height)

    # dark title bar (cosmetic, ignored if unsupported)
    $win.Add_SourceInitialized({ Set-DarkTitle $this })
    # власний значок замість значка PowerShell: вікно, панель завдань і консоль
    try {
        $iconFile = Join-Path $Root 'App\Assets\ApexTune.ico'
        $shell = Get-ShellApi
        [void]$shell::SetCurrentProcessExplicitAppUserModelID('GeHixgod.ApexTune')
        $win.Icon = [Windows.Media.Imaging.BitmapFrame]::Create([uri]$iconFile)
        # значок із файлу (0x10) читає сама Windows: System.Drawing заради цього не завантажуємо
        if (-not $script:ConsoleIcons) { $script:ConsoleIcons = @(foreach ($size in 16, 32) { $shell::LoadImageW([IntPtr]::Zero, $iconFile, 1, $size, $size, 0x10) }) }
        foreach ($n in 0, 1) { if ($script:ConsoleIcons[$n] -ne [IntPtr]::Zero) { [void]$shell::SendMessageW($shell::GetConsoleWindow(), 0x80, [IntPtr]$n, $script:ConsoleIcons[$n]) } }
    } catch { }
    Write-Host ('Вікно готове за {0:N1} с' -f $timer.Elapsed.TotalSeconds) -ForegroundColor DarkGray
    # перший відлік починається вже з вікна, тож пишемо й повний час: від появи процесу, разом із PowerShell і читанням коду
    $whole = if (-not $script:Carry) { try { '{0:N1}' -f ((Get-Date) - [Diagnostics.Process]::GetCurrentProcess().StartTime).TotalSeconds } catch { '' } }
    Add-Content -LiteralPath (Join-Path $LogDir 'startup.txt') -Value ('{0:yyyy-MM-dd HH:mm:ss}  вікно готове за {1:N1} с{2}{3}' -f (Get-Date), $timer.Elapsed.TotalSeconds, $(if (-not $script:Loading) { ', зі станом минулого разу' }), $(if ($whole) { ", від запуску програми $whole с" })) -Encoding UTF8 -ErrorAction SilentlyContinue
    $win.Add_ContentRendered({ & $startCheck -Asked; Confirm-Update })
    [void]$win.ShowDialog()
    if ($runState.File) {
        $runFilePattern = '{0}*' -f [string]$runState.File
        Remove-Item -Path $runFilePattern -Force -ErrorAction SilentlyContinue
    }
    return $script:GuiAction
}


