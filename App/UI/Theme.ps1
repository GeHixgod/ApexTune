# Спільне оформлення всіх вікон ApexTune. Стилі підставляються замість <!--THEME--> у розмітці.
# Єдина таблиця кольорів: у коді $Theme.Card, у розмітці %Card%. Розміри тексту: 12, 13, 14, 16, 20, 24 і 44 (число на шкалі); скруглення: 6 мітки, 8 кнопки, 12 картки, 16 панелі та вікна.
$global:Theme = @{
    # тло. Glow: світло посередині головного вікна
    Back = '#090D0C'; Side = '#0C1210'; Deep = '#050A08'; Card = '#101816'; CardHover = '#14201C'; Raised = '#1A2622'; RaisedOn = '#263A32'; Glow = '#123B2B'
    # лінії. Frame: рамка вікон і меню над сторінкою
    Line = '#1F322B'; Frame = '#2C473C'; Edge = '#5B7A6D'; Thumb = '#35524A'
    # текст
    Text = '#ECF3F0'; Soft = '#C5D2CC'; Muted = '#94A69E'; Faint = '#7F9389'; White = '#FFFFFF'
    # основний колір. Halo: один шар сяйва навколо шкали
    Accent = '#3DF2A0'; AccentText = '#8CFFCB'; AccentLine = '#3F6A59'; AccentBack = '#0E2A1F'; AccentPick = '#12382A'; OnAccent = '#03150D'; Halo = '#043DF2A0'
    # увага, ризик, помилка
    Warn = '#F0C674'; WarnLine = '#8A6A2C'; WarnBack = '#33290F'; Risk = '#F0A35E'; Bad = '#FF9AA2'; BadBack = '#351B22'; BadButton = '#7A3338'
}
# обведення «Focus…» Windows малює сама й лише тоді, коли вікном керують із клавіатури, а не після кліку мишею
$ThemeStyles = @'
    <Style x:Key="Focus"><Setter Property="Control.Template"><Setter.Value><ControlTemplate><Border Margin="0" BorderBrush="%AccentText%" BorderThickness="2" CornerRadius="8" SnapsToDevicePixels="True"/></ControlTemplate></Setter.Value></Setter></Style>
    <Style x:Key="FocusMark"><Setter Property="Control.Template"><Setter.Value><ControlTemplate><Border Margin="-5,-3" BorderBrush="%AccentText%" BorderThickness="2" CornerRadius="8" SnapsToDevicePixels="True"/></ControlTemplate></Setter.Value></Setter></Style>
    <Style x:Key="FocusCard"><Setter Property="Control.Template"><Setter.Value><ControlTemplate><Border Margin="0" BorderBrush="%AccentText%" BorderThickness="2" CornerRadius="12" SnapsToDevicePixels="True"/></ControlTemplate></Setter.Value></Setter></Style>
    <Style TargetType="Button">
      <Setter Property="FocusVisualStyle" Value="{StaticResource Focus}"/>
      <Setter Property="Padding" Value="14,8"/><Setter Property="Background" Value="%Raised%"/>
      <Setter Property="Foreground" Value="%Text%"/><Setter Property="FontSize" Value="13"/>
      <Setter Property="Cursor" Value="Hand"/><Setter Property="Margin" Value="0,0,8,8"/><Setter Property="HorizontalContentAlignment" Value="Center"/>
      <Setter Property="Template"><Setter.Value>
        <ControlTemplate TargetType="Button">
          <Grid x:Name="root">
            <Border Background="{TemplateBinding Background}" CornerRadius="8" Padding="{TemplateBinding Padding}">
              <ContentPresenter HorizontalAlignment="{TemplateBinding HorizontalContentAlignment}" VerticalAlignment="Center"/>
            </Border>
            <Border x:Name="light" Background="%White%" Opacity="0" CornerRadius="8" IsHitTestVisible="False"/>
          </Grid>
          <ControlTemplate.Triggers>
            <Trigger Property="IsMouseOver" Value="True"><Setter TargetName="light" Property="Opacity" Value="0.08"/></Trigger>
            <Trigger Property="IsPressed" Value="True"><Setter TargetName="light" Property="Opacity" Value="0.16"/></Trigger>
            <Trigger Property="IsEnabled" Value="False"><Setter TargetName="root" Property="Opacity" Value="0.4"/></Trigger>
          </ControlTemplate.Triggers>
        </ControlTemplate>
      </Setter.Value></Setter>
    </Style>
    <Style x:Key="Shut" TargetType="Button" BasedOn="{StaticResource {x:Type Button}}">
      <Setter Property="Background" Value="Transparent"/><Setter Property="Padding" Value="9"/><Setter Property="Margin" Value="12,-8,-12,-4"/>
      <Setter Property="VerticalAlignment" Value="Top"/><Setter Property="IsTabStop" Value="False"/>
      <Setter Property="ContentTemplate"><Setter.Value>
        <DataTemplate><Path Data="M 1,1 L 11,11 M 11,1 L 1,11" Width="12" Height="12" Stroke="%Soft%" StrokeThickness="1.5" StrokeStartLineCap="Round" StrokeEndLineCap="Round"/></DataTemplate>
      </Setter.Value></Setter>
      <Setter Property="Content" Value="x"/>
    </Style>
    <Style x:Key="PlainCheck" TargetType="CheckBox">
      <Setter Property="FocusVisualStyle" Value="{StaticResource FocusMark}"/>
      <Setter Property="Foreground" Value="%Text%"/><Setter Property="Cursor" Value="Hand"/><Setter Property="Margin" Value="0,5"/>
      <Setter Property="Template"><Setter.Value>
        <ControlTemplate TargetType="CheckBox">
          <DockPanel Background="Transparent">
            <Border x:Name="box" Width="18" Height="18" CornerRadius="6" BorderBrush="%Edge%" BorderThickness="2" Margin="0,1,10,0" VerticalAlignment="Top" Background="Transparent">
              <Path x:Name="tick" Data="M 2,7 L 5.5,10.5 L 12,3.5" Stroke="%OnAccent%" StrokeThickness="2.2" Visibility="Hidden"/>
            </Border>
            <ContentPresenter VerticalAlignment="Center"/>
          </DockPanel>
          <ControlTemplate.Triggers>
            <Trigger Property="IsMouseOver" Value="True"><Setter TargetName="box" Property="BorderBrush" Value="%AccentText%"/></Trigger>
            <Trigger Property="IsChecked" Value="True">
              <Setter TargetName="box" Property="Background" Value="%Accent%"/>
              <Setter TargetName="box" Property="BorderBrush" Value="%Accent%"/>
              <Setter TargetName="tick" Property="Visibility" Value="Visible"/>
            </Trigger>
          </ControlTemplate.Triggers>
        </ControlTemplate>
      </Setter.Value></Setter>
    </Style>
    <Style x:Key="Switch" TargetType="CheckBox">
      <Setter Property="FocusVisualStyle" Value="{StaticResource FocusMark}"/>
      <Setter Property="Foreground" Value="%Muted%"/><Setter Property="FontSize" Value="13"/><Setter Property="Cursor" Value="Hand"/><Setter Property="VerticalAlignment" Value="Center"/>
      <Setter Property="Template"><Setter.Value>
        <ControlTemplate TargetType="CheckBox">
          <DockPanel Background="Transparent">
            <Border x:Name="track" DockPanel.Dock="Right" Width="40" Height="22" CornerRadius="11" Background="%Line%" BorderBrush="%Edge%" BorderThickness="1" Margin="10,0,0,0">
              <Ellipse x:Name="knob" Width="12" Height="12" Fill="%Muted%" HorizontalAlignment="Left" Margin="4,0"/>
            </Border>
            <ContentPresenter HorizontalAlignment="Right" VerticalAlignment="Center"/>
          </DockPanel>
          <ControlTemplate.Triggers>
            <Trigger Property="IsChecked" Value="True">
              <Setter TargetName="track" Property="Background" Value="%Accent%"/><Setter TargetName="track" Property="BorderBrush" Value="%Accent%"/>
              <Setter TargetName="knob" Property="Fill" Value="%OnAccent%"/><Setter TargetName="knob" Property="HorizontalAlignment" Value="Right"/>
            </Trigger>
            <Trigger Property="IsMouseOver" Value="True"><Setter TargetName="track" Property="BorderBrush" Value="%AccentText%"/></Trigger>
            <Trigger Property="IsEnabled" Value="False"><Setter TargetName="track" Property="Opacity" Value="0.4"/></Trigger>
          </ControlTemplate.Triggers>
        </ControlTemplate>
      </Setter.Value></Setter>
    </Style>
    <Style TargetType="RadioButton">
      <Setter Property="FocusVisualStyle" Value="{StaticResource FocusMark}"/>
      <Setter Property="Foreground" Value="%Text%"/><Setter Property="Cursor" Value="Hand"/><Setter Property="Margin" Value="0,0,0,10"/>
      <Setter Property="Template"><Setter.Value>
        <ControlTemplate TargetType="RadioButton">
          <DockPanel Background="Transparent">
            <Grid Width="18" Height="18" Margin="0,2,12,0" VerticalAlignment="Top">
              <Ellipse x:Name="ring" Stroke="%Edge%" StrokeThickness="2"/>
              <Ellipse x:Name="dot" Width="8" Height="8" Fill="%Accent%" Visibility="Hidden"/>
            </Grid>
            <ContentPresenter/>
          </DockPanel>
          <ControlTemplate.Triggers>
            <Trigger Property="IsMouseOver" Value="True"><Setter TargetName="ring" Property="Stroke" Value="%AccentText%"/></Trigger>
            <Trigger Property="IsChecked" Value="True"><Setter TargetName="ring" Property="Stroke" Value="%Accent%"/><Setter TargetName="dot" Property="Visibility" Value="Visible"/></Trigger>
          </ControlTemplate.Triggers>
        </ControlTemplate>
      </Setter.Value></Setter>
    </Style>
    <Style TargetType="ScrollBar">
      <Style.Resources>
        <s:Double xmlns:s="clr-namespace:System;assembly=mscorlib" x:Key="{x:Static SystemParameters.VerticalScrollBarButtonHeightKey}">56</s:Double>
      </Style.Resources>
      <Setter Property="Width" Value="8"/><Setter Property="MinWidth" Value="8"/>
      <Setter Property="Template"><Setter.Value>
        <ControlTemplate TargetType="ScrollBar">
          <Grid Background="Transparent">
            <Track x:Name="PART_Track" IsDirectionReversed="True">
              <Track.Thumb>
                <Thumb><Thumb.Template><ControlTemplate TargetType="Thumb">
                  <Border x:Name="t" Background="%Thumb%" CornerRadius="3" Margin="1"/>
                  <ControlTemplate.Triggers><Trigger Property="IsMouseOver" Value="True"><Setter TargetName="t" Property="Background" Value="%Edge%"/></Trigger></ControlTemplate.Triggers>
                </ControlTemplate></Thumb.Template></Thumb>
              </Track.Thumb>
            </Track>
          </Grid>
          <ControlTemplate.Triggers>
            <Trigger Property="IsEnabled" Value="False"><Setter TargetName="PART_Track" Property="Visibility" Value="Hidden"/></Trigger>
            <Trigger Property="Orientation" Value="Horizontal"><Setter TargetName="PART_Track" Property="IsDirectionReversed" Value="False"/></Trigger>
          </ControlTemplate.Triggers>
        </ControlTemplate>
      </Setter.Value></Setter>
      <Style.Triggers>
        <Trigger Property="Orientation" Value="Horizontal">
          <Setter Property="Width" Value="Auto"/><Setter Property="MinWidth" Value="0"/><Setter Property="Height" Value="8"/>
        </Trigger>
      </Style.Triggers>
    </Style>
    <Style TargetType="TextBox">
      <Setter Property="Template"><Setter.Value>
        <ControlTemplate TargetType="TextBox">
          <Border x:Name="b" Background="{TemplateBinding Background}" BorderBrush="{TemplateBinding BorderBrush}" BorderThickness="{TemplateBinding BorderThickness}">
            <ScrollViewer x:Name="PART_ContentHost"/>
          </Border>
          <ControlTemplate.Triggers><Trigger Property="IsEnabled" Value="False"><Setter TargetName="b" Property="Opacity" Value="0.4"/></Trigger></ControlTemplate.Triggers>
        </ControlTemplate>
      </Setter.Value></Setter>
    </Style>
    <Style TargetType="ListBox">
      <Setter Property="Background" Value="Transparent"/><Setter Property="BorderThickness" Value="0"/><Setter Property="Foreground" Value="%Text%"/>
      <Setter Property="ScrollViewer.HorizontalScrollBarVisibility" Value="Disabled"/>
    </Style>
    <Style TargetType="ListBoxItem">
      <Setter Property="Foreground" Value="%Text%"/><Setter Property="FontSize" Value="13"/><Setter Property="Cursor" Value="Hand"/>
      <Setter Property="Template"><Setter.Value>
        <ControlTemplate TargetType="ListBoxItem">
          <Border x:Name="b" Background="Transparent" CornerRadius="6" Padding="10,7" Margin="0,0,0,2"><ContentPresenter/></Border>
          <ControlTemplate.Triggers>
            <Trigger Property="IsMouseOver" Value="True"><Setter TargetName="b" Property="Background" Value="%Raised%"/></Trigger>
            <Trigger Property="IsSelected" Value="True"><Setter TargetName="b" Property="Background" Value="%AccentPick%"/></Trigger>
          </ControlTemplate.Triggers>
        </ControlTemplate>
      </Setter.Value></Setter>
    </Style>
    <Style TargetType="ProgressBar">
      <Setter Property="Template"><Setter.Value>
        <ControlTemplate TargetType="ProgressBar">
          <Grid>
            <Border x:Name="PART_Track" Background="%Line%" CornerRadius="3"/>
            <Border x:Name="PART_Indicator" Background="%Accent%" CornerRadius="3" HorizontalAlignment="Left"/>
          </Grid>
        </ControlTemplate>
      </Setter.Value></Setter>
    </Style>
    <Style TargetType="ComboBox">
      <Setter Property="FocusVisualStyle" Value="{StaticResource Focus}"/>
      <Setter Property="Foreground" Value="%Text%"/><Setter Property="FontSize" Value="13"/><Setter Property="Cursor" Value="Hand"/><Setter Property="MaxDropDownHeight" Value="320"/>
      <Setter Property="Template"><Setter.Value>
        <ControlTemplate TargetType="ComboBox">
          <Grid x:Name="root">
            <ToggleButton x:Name="face" Focusable="False" ClickMode="Press" IsChecked="{Binding IsDropDownOpen, Mode=TwoWay, RelativeSource={RelativeSource TemplatedParent}}">
              <ToggleButton.Template><ControlTemplate TargetType="ToggleButton">
                <Border x:Name="b" Background="%Raised%" BorderBrush="%Edge%" BorderThickness="1" CornerRadius="6">
                  <Path Data="M 0,0 L 4,4 L 8,0" Stroke="%Soft%" StrokeThickness="1.6" HorizontalAlignment="Right" VerticalAlignment="Center" Margin="0,1,11,0"/>
                </Border>
                <ControlTemplate.Triggers><Trigger Property="IsMouseOver" Value="True"><Setter TargetName="b" Property="BorderBrush" Value="%AccentText%"/></Trigger></ControlTemplate.Triggers>
              </ControlTemplate></ToggleButton.Template>
            </ToggleButton>
            <ContentPresenter Content="{TemplateBinding SelectionBoxItem}" Margin="11,5,30,6" VerticalAlignment="Center" IsHitTestVisible="False"/>
            <Popup x:Name="PART_Popup" Placement="Bottom" AllowsTransparency="True" Focusable="False" IsOpen="{TemplateBinding IsDropDownOpen}">
              <Border Background="%Raised%" BorderBrush="%Line%" BorderThickness="1" CornerRadius="8" Padding="4,4,4,2" Margin="0,4,0,0" MinWidth="{Binding ActualWidth, RelativeSource={RelativeSource TemplatedParent}}">
                <ScrollViewer MaxHeight="{TemplateBinding MaxDropDownHeight}" VerticalScrollBarVisibility="Auto"><ItemsPresenter/></ScrollViewer>
              </Border>
            </Popup>
          </Grid>
          <ControlTemplate.Triggers>
            <Trigger Property="IsEnabled" Value="False"><Setter TargetName="root" Property="Opacity" Value="0.5"/></Trigger>
          </ControlTemplate.Triggers>
        </ControlTemplate>
      </Setter.Value></Setter>
    </Style>
    <Style TargetType="ComboBoxItem">
      <Setter Property="Foreground" Value="%Text%"/><Setter Property="FontSize" Value="13"/><Setter Property="Cursor" Value="Hand"/>
      <Setter Property="Template"><Setter.Value>
        <ControlTemplate TargetType="ComboBoxItem">
          <Border x:Name="b" Background="Transparent" CornerRadius="6" Padding="10,6" Margin="0,0,0,2"><ContentPresenter/></Border>
          <ControlTemplate.Triggers>
            <Trigger Property="IsSelected" Value="True"><Setter TargetName="b" Property="Background" Value="%AccentPick%"/></Trigger>
            <Trigger Property="IsHighlighted" Value="True"><Setter TargetName="b" Property="Background" Value="%RaisedOn%"/></Trigger>
          </ControlTemplate.Triggers>
        </ControlTemplate>
      </Setter.Value></Setter>
    </Style>
    <Style TargetType="ToolTip">
      <Setter Property="Foreground" Value="%Text%"/>
      <Setter Property="Template"><Setter.Value>
        <ControlTemplate TargetType="ToolTip">
          <Border Background="%Raised%" BorderBrush="%Line%" BorderThickness="1" CornerRadius="6" Padding="10,7" MaxWidth="420">
            <ContentPresenter><ContentPresenter.Resources><Style TargetType="TextBlock"><Setter Property="TextWrapping" Value="Wrap"/><Setter Property="FontSize" Value="13"/></Style></ContentPresenter.Resources></ContentPresenter>
          </Border>
        </ControlTemplate>
      </Setter.Value></Setter>
    </Style>
'@

# Коротка поява елемента. Якщо у Windows вимкнено анімацію, елемент просто видно одразу
function Start-Fade($Element, [int]$Ms = 140, [double]$From = 0) {
    if (-not [Windows.SystemParameters]::ClientAreaAnimation) { return }
    $move = New-Object Windows.Media.Animation.DoubleAnimation($From, 1, [Windows.Duration][TimeSpan]::FromMilliseconds($Ms))
    $move.EasingFunction = New-Object Windows.Media.Animation.QuadraticEase
    $move.FillBehavior = 'Stop'
    $Element.BeginAnimation([Windows.UIElement]::OpacityProperty, $move)
}

# Шкала на 270 градусів: на головній і у вікні виконання. Сяйво намальоване градієнтом, без ефектів розмиття:
# вони перемальовуються на процесорі й сповільнювали б вікно на слабких відеокартах
function Get-DialXaml([string]$Name) {
    $arc = 'M 47.93,202.07 A 109,109 0 1 1 202.07,202.07'
    # сяйво: прозорі дуги одна на одній, від широкої до вузької. Так воно згасає рівно з усіх боків, і на кінцях шкали теж
    $halo = -join (19..61 | Where-Object { $_ % 3 -eq 1 } | ForEach-Object { "<Path Data=`"$arc`" Stroke=`"%Halo%`" StrokeThickness=`"$_`" StrokeStartLineCap=`"Round`" StrokeEndLineCap=`"Round`"/>" })
    return @"
<Grid Width="250" Height="216" HorizontalAlignment="Center">
  <Canvas IsHitTestVisible="False">
    $halo
    <Path Data="$arc" Stroke="%Raised%" StrokeThickness="15" StrokeStartLineCap="Round" StrokeEndLineCap="Round"/>
    <Path x:Name="$($Name)Arc" Data="$arc" Stroke="%Accent%" StrokeThickness="15" StrokeStartLineCap="Round" StrokeEndLineCap="Round" StrokeDashCap="Round" StrokeDashArray="34.3,99" StrokeDashOffset="34.17"/>
  </Canvas>
  <StackPanel VerticalAlignment="Center" Margin="0,8,0,0">
    <StackPanel Orientation="Horizontal" HorizontalAlignment="Center">
      <TextBlock x:Name="$($Name)Now" FontSize="44" FontWeight="SemiBold"/>
      <TextBlock x:Name="$($Name)Total" FontSize="20" Foreground="%Muted%" FontWeight="SemiBold" VerticalAlignment="Bottom" Margin="2,0,0,8"/>
    </StackPanel>
    <TextBlock x:Name="$($Name)Cap" FontSize="13" Foreground="%Muted%" HorizontalAlignment="Center"/>
  </StackPanel>
</Grid>
"@
}
# $Share: від 0 до 1. Нуль видно як крапку на початку шкали. $Ms: за скільки мілісекунд дійти до нового місця.
# Дуга намальована повністю, а видно лише її початок: зсув пунктиру Windows рухає сама, без участі програми.
# Це хід роботи, а не прикраса, тому він рухається й тоді, коли анімацію у Windows вимкнено
function Set-Dial($Path, [double]$Share, [int]$Ms = 0) {
    $to = 34.243 * (1 - [Math]::Max(0.002, [Math]::Min(1.0, $Share))); $what = [Windows.Shapes.Shape]::StrokeDashOffsetProperty
    # дуга та сама: не змушуємо вікно малювати її знову
    if ($null -ne $Path.Tag -and [Math]::Abs([double]$Path.Tag - $to) -lt 0.004) { return }
    $Path.Tag = $to
    if (-not $Ms) { $Path.BeginAnimation($what, $null); $Path.StrokeDashOffset = $to; return }
    $move = New-Object Windows.Media.Animation.DoubleAnimation($to, [Windows.Duration][TimeSpan]::FromMilliseconds($Ms))
    [Windows.Media.Animation.Timeline]::SetDesiredFrameRate($move, 30)
    $Path.BeginAnimation($what, $move)
}

function New-ThemedWindow([string]$Xaml) {
    Add-Type -AssemblyName PresentationFramework
    # якщо в Windows увімкнено «завжди підкреслювати клавіші доступу», обведення лишалося б і після кліку
    try { [Windows.Input.KeyboardNavigation].GetProperty('AlwaysShowFocusVisual', [Reflection.BindingFlags]'Static,NonPublic').SetValue($null, $false, $null) } catch { }
    $text = $Xaml.Replace('<!--THEME-->', $ThemeStyles)
    foreach ($name in $Theme.Keys) { $text = $text.Replace("%$name%", $Theme[$name]) }
    [xml]$x = $text
    return [Windows.Markup.XamlReader]::Load((New-Object System.Xml.XmlNodeReader $x))
}
