# Власне вікно запитань і повідомлень у стилі програми (замість системного MessageBox)
function global:Show-Msg {
    param([string]$Text, [string]$Title = 'ApexTune', [string]$Buttons = 'OK', [string]$Icon = 'Information')
    Add-Type -AssemblyName PresentationFramework
    $xaml = @'
<Window xmlns="http://schemas.microsoft.com/winfx/2006/xaml/presentation" xmlns:x="http://schemas.microsoft.com/winfx/2006/xaml"
        WindowStyle="None" AllowsTransparency="True" Background="Transparent" ShowInTaskbar="False" Topmost="False"
        Width="460" SizeToContent="Height" WindowStartupLocation="CenterOwner" FontFamily="Segoe UI" Foreground="%Text%">
  <Window.Resources>
<!--THEME-->
    <Style x:Key="DialogButton" TargetType="Button" BasedOn="{StaticResource {x:Type Button}}">
      <Setter Property="MinWidth" Value="96"/><Setter Property="Margin" Value="8,0,0,0"/>
    </Style>
  </Window.Resources>
  <Border Background="%Card%" BorderBrush="%Frame%" BorderThickness="1" CornerRadius="16" Padding="22,18">
    <StackPanel>
      <DockPanel Margin="0,0,0,12">
        <Button x:Name="Shut" DockPanel.Dock="Right" Style="{StaticResource Shut}" ToolTip="Закрити" AutomationProperties.Name="Закрити"/>
        <Ellipse x:Name="Dot" Width="10" Height="10" Margin="0,0,10,0" VerticalAlignment="Center"/>
        <TextBlock x:Name="Head" FontSize="16" FontWeight="SemiBold" TextWrapping="Wrap"/>
      </DockPanel>
      <ScrollViewer MaxHeight="360" VerticalScrollBarVisibility="Auto">
        <TextBlock x:Name="Body" TextWrapping="Wrap" FontSize="14" Foreground="%Text%"/>
      </ScrollViewer>
      <StackPanel x:Name="Row" Orientation="Horizontal" HorizontalAlignment="Right" Margin="0,20,0,0"/>
    </StackPanel>
  </Border>
</Window>
'@
    $w = New-ThemedWindow $xaml
    $brush = New-Object Windows.Media.BrushConverter
    $accent = switch ($Icon) { 'Warning' { $Theme.Warn } 'Error' { $Theme.Bad } default { $Theme.Accent } }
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
        # після «!» напис кнопки, яка нічого не вибирає: 'Choice:Оновити!Пізніше'
        $options, $skip = $Buttons.Substring(7) -split '!', 2
        foreach ($option in $options -split '\|') { $list += , @($option, $option) }
        $list += , @('No', $(if ($skip) { $skip } else { 'Пропустити' }))
    }
    elseif ($Buttons -eq 'YesNo') { $list += , @('No', 'Ні'); $list += , @('Yes', 'Так') } else { $list += , @('OK', 'Гаразд') }
    foreach ($pair in $list) {
        $b = New-Object Windows.Controls.Button
        $b.Style = $w.FindResource('DialogButton')
        $b.Content = $pair[1]; $b.Tag = $pair[0]
        if ($pair[0] -eq 'No') { $b.IsCancel = $true }
        elseif ($Buttons -notlike 'Choice:*') { $b.IsDefault = $true; $b.Background = $brush.ConvertFromString($Theme.Accent); $b.Foreground = $brush.ConvertFromString($Theme.OnAccent) }
        $b.Add_Click({ $win = [Windows.Window]::GetWindow($this); $win.Tag = $this.Tag; $win.Close() })
        [void]$w.FindName('Row').Children.Add($b)
    }
    $w.Add_MouseLeftButtonDown({ try { $this.DragMove() } catch { } })
    $w.FindName('Shut').Add_Click({ [Windows.Window]::GetWindow($this).Close() })
    [void]$w.ShowDialog()
    if ($w.Tag) { return [string]$w.Tag }
    # закрито хрестиком або Alt+F4: це завжди відмова
    if ($Buttons -eq 'OK') { 'OK' } else { 'No' }
}
