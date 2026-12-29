# Власне вікно запитань і повідомлень у стилі програми (замість системного MessageBox)
function global:Show-Msg {
    param([string]$Text, [string]$Title = 'ApexTune', [string]$Buttons = 'OK', [string]$Icon = 'Information')
    Add-Type -AssemblyName PresentationFramework
    [xml]$x = @'
<Window xmlns="http://schemas.microsoft.com/winfx/2006/xaml/presentation" xmlns:x="http://schemas.microsoft.com/winfx/2006/xaml"
        WindowStyle="None" AllowsTransparency="True" Background="Transparent" ShowInTaskbar="False" Topmost="False"
        Width="460" SizeToContent="Height" WindowStartupLocation="CenterOwner" FontFamily="Segoe UI" Foreground="#ECEEF1">
  <Window.Resources>
    <Style TargetType="Button">
      <Setter Property="Foreground" Value="#ECEEF1"/><Setter Property="Background" Value="#181818"/>
      <Setter Property="MinWidth" Value="96"/><Setter Property="Margin" Value="8,0,0,0"/><Setter Property="Cursor" Value="Hand"/>
      <Setter Property="Template"><Setter.Value>
        <ControlTemplate TargetType="Button">
          <Border x:Name="b" Background="{TemplateBinding Background}" BorderBrush="Transparent" BorderThickness="2" CornerRadius="6" Padding="14,7">
            <ContentPresenter HorizontalAlignment="Center"/>
          </Border>
          <ControlTemplate.Triggers>
            <Trigger Property="IsMouseOver" Value="True"><Setter TargetName="b" Property="Opacity" Value="0.85"/></Trigger>
            <Trigger Property="IsKeyboardFocused" Value="True"><Setter TargetName="b" Property="BorderBrush" Value="#8BE8BD"/></Trigger>
          </ControlTemplate.Triggers>
        </ControlTemplate>
      </Setter.Value></Setter>
    </Style>
  </Window.Resources>
  <Border Background="#101010" BorderBrush="#292929" BorderThickness="1" CornerRadius="12" Padding="22,18">
    <StackPanel>
      <StackPanel Orientation="Horizontal" Margin="0,0,0,12">
        <Ellipse x:Name="Dot" Width="10" Height="10" Margin="0,0,10,0" VerticalAlignment="Center"/>
        <TextBlock x:Name="Head" FontSize="16" FontWeight="SemiBold"/>
      </StackPanel>
      <ScrollViewer MaxHeight="360" VerticalScrollBarVisibility="Auto">
        <TextBlock x:Name="Body" TextWrapping="Wrap" FontSize="14" Foreground="#ECEEF1"/>
      </ScrollViewer>
      <StackPanel x:Name="Row" Orientation="Horizontal" HorizontalAlignment="Right" Margin="0,20,0,0"/>
    </StackPanel>
  </Border>
</Window>
'@
    $w = [Windows.Markup.XamlReader]::Load((New-Object System.Xml.XmlNodeReader $x))
    $brush = New-Object Windows.Media.BrushConverter
    $accent = switch ($Icon) { 'Warning' { '#E5B567' } 'Error' { '#F07878' } default { '#4CC28A' } }
    $w.FindName('Dot').Fill = $brush.ConvertFromString($accent)
    $w.FindName('Head').Text = $Title
    $w.FindName('Body').Text = $Text
    $w.Title = $Title
    # Діалог належить головному вікну ApexTune: не залишається поверх інших програм після Alt+Tab.
    if ($global:ApexTuneMainWindow -and $global:ApexTuneMainWindow.IsVisible) {
        try { $w.Owner = $global:ApexTuneMainWindow; $w.WindowStartupLocation = 'CenterOwner' } catch { $w.WindowStartupLocation = 'CenterScreen' }
    } else { $w.WindowStartupLocation = 'CenterScreen' }
    $list = @()
    if ($Buttons -like 'Choice:*') {
        # довільні варіанти: 'Choice:AMD|Intel'; повертається назва варіанта або порожній рядок
        foreach ($option in $Buttons.Substring(7) -split '\|') { $list += , @($option, $option) }
        $list += , @('No', 'Пропустити')
    }
    elseif ($Buttons -eq 'YesNo') { $list += , @('Yes', 'Так'); $list += , @('No', 'Ні') } else { $list += , @('OK', 'Гаразд') }
    foreach ($pair in $list) {
        $b = New-Object Windows.Controls.Button
        $b.Content = $pair[1]; $b.Tag = $pair[0]
        if ($pair[0] -ne 'No') { $b.IsDefault = ($Buttons -notlike 'Choice:*'); $b.Background = $brush.ConvertFromString('#4CC28A'); $b.Foreground = $brush.ConvertFromString('#FFFFFF') }
        else { $b.IsCancel = $true }
        $b.Add_Click({ $win = [Windows.Window]::GetWindow($this); $win.Tag = $this.Tag; $win.Close() })
        [void]$w.FindName('Row').Children.Add($b)
    }
    $w.Add_MouseLeftButtonDown({ try { $this.DragMove() } catch { } })
    [void]$w.ShowDialog()
    if ($w.Tag) { return [string]$w.Tag }
    # закрито без кнопки (Alt+F4): це завжди відмова
    if ($Buttons -eq 'YesNo') { 'No' } else { 'OK' }
}
