# Режим відкату: вибір окремих параметрів.
# Повертає @{ Mode = 'selected'; Keys = ... }, @{ Mode = 'full' } або $null.
function Show-UndoDialog($Owner, [string[]]$Keys) {
    [xml]$x = @'
<Window xmlns="http://schemas.microsoft.com/winfx/2006/xaml/presentation"
        xmlns:x="http://schemas.microsoft.com/winfx/2006/xaml"
        Title="ApexTune: режим відкату" Width="720" Height="680" WindowStartupLocation="CenterOwner"
        Background="#0E0F11" Foreground="#ECEEF1" FontFamily="Segoe UI">
  <DockPanel Margin="20">
    <TextBlock DockPanel.Dock="Top" Text="Режим відкату змін" FontSize="20" FontWeight="SemiBold"/>
    <TextBlock x:Name="Info" DockPanel.Dock="Top" TextWrapping="Wrap" Foreground="#9BA3AE" FontSize="13" Margin="0,4,0,12"/>
    <StackPanel x:Name="Top" DockPanel.Dock="Top" Orientation="Horizontal"/>
    <DockPanel x:Name="Bottom" DockPanel.Dock="Bottom" Margin="0,10,0,0" LastChildFill="False"/>
    <ScrollViewer VerticalScrollBarVisibility="Auto"><StackPanel x:Name="List" Margin="0,0,10,0"/></ScrollViewer>
  </DockPanel>
</Window>
'@
    $dlg = [Windows.Markup.XamlReader]::Load((New-Object System.Xml.XmlNodeReader $x))
    $dlg.Resources = $Owner.Resources
    $dlg.Owner = $Owner
    $dlg.Height = [Math]::Min($dlg.Height, [Windows.SystemParameters]::WorkArea.Height)
    $brush = New-Object Windows.Media.BrushConverter
    $dlg.FindName('Info').Text = if ($Keys.Count) { 'Позначте, що повернути до попереднього стану. Решта налаштувань не зміниться.' }
        else { 'Немає записів для вибіркового відкату. Старі копії можна відкотити лише повністю.' }

    $checks = @()
    foreach ($key in $Keys) {
        $item = $Items | Where-Object { $_.K -eq $key } | Select-Object -First 1
        $panel = New-Object Windows.Controls.StackPanel
        $title = New-Object Windows.Controls.TextBlock
        $title.Text = if ($item) { $item.Q } else { Tr "q_$key" }
        $title.FontSize = 14.5; $title.TextWrapping = 'Wrap'; $title.Foreground = $brush.ConvertFromString('#ECEEF1')
        [void]$panel.Children.Add($title)
        if ($item -and $item.Desc) {
            $desc = New-Object Windows.Controls.TextBlock
            $about = $item.Desc -replace '^Що робить:\s*', ''
            $desc.Text = $about.Substring(0, 1).ToUpper() + $about.Substring(1)
            $desc.FontSize = 12; $desc.TextWrapping = 'Wrap'; $desc.Foreground = $brush.ConvertFromString('#9BA3AE')
            [void]$panel.Children.Add($desc)
        }
        $c = New-Object Windows.Controls.CheckBox
        $c.Content = $panel; $c.Uid = $key
        $checks += $c
        [void]$dlg.FindName('List').Children.Add($c)
    }

    $all = New-Object Windows.Controls.Button; $all.Content = 'Вибрати все'
    $none = New-Object Windows.Controls.Button; $none.Content = 'Зняти вибір'
    $all.Add_Click({ foreach ($c in $checks) { $c.IsChecked = $true } })
    $none.Add_Click({ foreach ($c in $checks) { $c.IsChecked = $false } })
    foreach ($b in $all, $none) { [void]$dlg.FindName('Top').Children.Add($b) }

    $full = New-Object Windows.Controls.Button; $full.Content = 'Повний відкат з копії…'
    [Windows.Controls.DockPanel]::SetDock($full, 'Left')
    $full.Add_Click({ $dlg.Tag = 'full'; $dlg.DialogResult = $true })
    $ok = New-Object Windows.Controls.Button
    $ok.Content = 'Відкотити вибрані (0)'; $ok.IsEnabled = $false
    $ok.Background = $brush.ConvertFromString('#4CC28A'); $ok.Foreground = $brush.ConvertFromString('#06251A')
    [Windows.Controls.DockPanel]::SetDock($ok, 'Right')
    $ok.Add_Click({ $dlg.Tag = 'selected'; $dlg.DialogResult = $true })
    foreach ($b in $full, $ok) { [void]$dlg.FindName('Bottom').Children.Add($b) }

    $count = {
        $n = @($checks | Where-Object { $_.IsChecked }).Count
        $ok.Content = "Відкотити вибрані ($n)"; $ok.IsEnabled = $n -gt 0
    }
    foreach ($c in $checks) { $c.Add_Checked($count); $c.Add_Unchecked($count) }

    if (-not $dlg.ShowDialog()) { return $null }
    if ($dlg.Tag -eq 'full') { return @{ Mode = 'full' } }
    $picked = @($checks | Where-Object { $_.IsChecked } | ForEach-Object { $_.Uid })
    if ((Show-Msg "Відкотити вибрані параметри: $($picked.Count)?" 'ApexTune' 'YesNo' 'Question') -ne 'Yes') { return $null }
    return @{ Mode = 'selected'; Keys = $picked }
}
