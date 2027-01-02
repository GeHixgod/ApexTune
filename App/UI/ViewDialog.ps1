# Вікно «Готові набори» і перегляд твіків із копії, профілю чи набору за вкладками.

# $Cards: об'єкти з Id, T, I, For, All, On (вже діє), New (зміниться), Add (з них одразу позначено), Left (лишиться без позначки).
# Повертає @{ Action = 'new' (лише те, що зміниться) або 'view' (усі твіки); Id } чи $null
function Show-SetPicker($Cards) {
    $w = New-AppDialog 'Готові набори' '«Що зміниться» покаже лише ті твіки набору, які на цьому ПК ще не діють, і звідти їх можна застосувати. «Усі твіки» покаже набір повністю.' 860
    $w.FindName('Scroll').MaxHeight = [Math]::Max(200, [Math]::Min(560, [Windows.SystemParameters]::WorkArea.Height - 240))
    $brush = New-Object Windows.Media.BrushConverter
    $grid = New-Object Windows.Controls.Primitives.UniformGrid; $grid.Columns = 2; $grid.Margin = '-5,0'
    $body = $w.FindName('Body')
    foreach ($s in $Cards) {
        $box = New-Object Windows.Controls.Border
        $box.Background = $brush.ConvertFromString($Theme.Card); $box.BorderBrush = $brush.ConvertFromString($Theme.Line); $box.BorderThickness = '1'; $box.CornerRadius = '12'; $box.Padding = '16,13'; $box.Margin = '5'
        $in = New-Object Windows.Controls.DockPanel
        $row = New-Object Windows.Controls.StackPanel; $row.Orientation = 'Horizontal'; $row.Margin = '0,12,0,0'
        [Windows.Controls.DockPanel]::SetDock($row, 'Bottom')
        foreach ($b in @('Що зміниться', 'new'), @('Усі твіки', 'view')) {
            $button = New-Object Windows.Controls.Button
            $button.Content = $b[0]; $button.Tag = @{ Action = $b[1]; Id = $s.Id }; $button.Margin = '0,0,8,0'
            if ($b[1] -eq 'new') { $button.Background = $brush.ConvertFromString($Theme.Accent); $button.Foreground = $brush.ConvertFromString($Theme.OnAccent); $button.IsEnabled = $s.New -gt 0 }
            [Windows.Automation.AutomationProperties]::SetName($button, "$($b[0]): $($s.T)")
            $button.Add_Click({ $from = [Windows.Window]::GetWindow($this); $from.Tag = $this.Tag; $from.Close() })
            [void]$row.Children.Add($button)
        }
        [void]$in.Children.Add($row)
        $text = New-Object Windows.Controls.StackPanel
        $head = New-Object Windows.Controls.StackPanel; $head.Orientation = 'Horizontal'
        $icon = New-DialogText ([string][char]$s.I) $Theme.Accent 20 '0,0,10,0'; $icon.FontFamily = New-Object Windows.Media.FontFamily('Segoe MDL2 Assets'); $icon.VerticalAlignment = 'Center'
        $name = New-DialogText $s.T $Theme.Text 16; $name.FontWeight = 'SemiBold'
        [void]$head.Children.Add($icon); [void]$head.Children.Add($name)
        [void]$text.Children.Add($head)
        [void]$text.Children.Add((New-DialogText $s.For $Theme.Soft 13 '0,6,0,6'))
        $sum = if ($s.New) { "Твіків: $($s.All)  ·  уже діє: $($s.On)  ·  зміниться: $($s.New)" } else { "Твіків: $($s.All)  ·  усе, що підходить цьому ПК, уже діє" }
        [void]$text.Children.Add((New-DialogText $sum $Theme.AccentText 13))
        # місце під цей рядок є завжди, щоб кнопки в сусідніх картках стояли рівно
        [void]$text.Children.Add((New-DialogText $(if ($s.Left) { "Спершу без позначки: $($s.Left). Причини буде видно у вікні набору." } else { ' ' }) $Theme.Muted 12 '0,3,0,0'))
        [void]$in.Children.Add($text)
        $box.Child = $in
        if ($s.Id -eq 'gehi') { $box.Margin = '0,5'; [void]$body.Children.Add($box) } else { [void]$grid.Children.Add($box) }
    }
    [void]$body.Children.Add($grid)
    Add-DialogButton $w 'Закрити' '' -Cancel
    [void]$w.ShowDialog()
    if ($w.Tag -is [hashtable]) { return $w.Tag }
}

# Стани рядка: колір смужки, назва на мітці та підпис праворуч
$ViewKinds = [ordered]@{
    new  = @{ T = 'Зміниться';                 C = 'Accent' }
    same = @{ T = 'Уже діє';                   C = 'Edge' }
    dead = @{ T = 'Не діє у вашій Windows';    C = 'WarnLine' }
    off  = @{ T = 'Є у вас, немає у файлі';    C = 'Risk' }
}

# Твіки з файла за вкладками. $Rows: об'єкти з Item (як у Show-ChangePlan), Kind (ключ $ViewKinds), Tab, Section, On, Lock.
# Care: твік «Обережно» або невідкочуваний: такі позначає окрема кнопка після попередження.
# $Tabs: назви вкладок по черзі. Повертає те саме, що Show-ChangePlan: @{ Action; Keys; Back } чи $null
function Show-TweakView([string]$Title, [string]$Intro, $Rows, [string[]]$Tabs, [string]$Note = '') {
    $xaml = @'
<Window xmlns="http://schemas.microsoft.com/winfx/2006/xaml/presentation" xmlns:x="http://schemas.microsoft.com/winfx/2006/xaml"
        WindowStyle="None" AllowsTransparency="True" Background="Transparent" ShowInTaskbar="False"
        WindowStartupLocation="CenterOwner" FontFamily="Segoe UI" Foreground="%Text%">
  <Window.Resources>
<!--THEME-->
    <Style x:Key="DialogButton" TargetType="Button" BasedOn="{StaticResource {x:Type Button}}">
      <Setter Property="MinWidth" Value="96"/><Setter Property="Margin" Value="8,0,0,0"/>
    </Style>
  </Window.Resources>
  <Border Background="%Card%" BorderBrush="%Frame%" BorderThickness="1" CornerRadius="16" Padding="22,18">
    <DockPanel>
      <DockPanel DockPanel.Dock="Top" Margin="0,0,0,6">
        <Button x:Name="Shut" DockPanel.Dock="Right" Style="{StaticResource Shut}" ToolTip="Закрити" AutomationProperties.Name="Закрити"/>
        <TextBlock x:Name="Head" FontSize="16" FontWeight="SemiBold" TextWrapping="Wrap"/>
      </DockPanel>
      <TextBlock x:Name="Intro" DockPanel.Dock="Top" TextWrapping="Wrap" FontSize="13" Foreground="%Soft%" Margin="0,0,0,10"/>
      <Border x:Name="Alert" DockPanel.Dock="Top" Visibility="Collapsed" Background="%WarnBack%" BorderBrush="%WarnLine%" BorderThickness="1" CornerRadius="8" Padding="14,8" Margin="0,0,0,10">
        <TextBlock x:Name="AlertText" Foreground="%Warn%" FontSize="13" TextWrapping="Wrap"/>
      </Border>
      <Border DockPanel.Dock="Top" Height="6" CornerRadius="3" Background="%Deep%" Margin="0,0,0,8"><Grid x:Name="Bar"/></Border>
      <WrapPanel x:Name="Kinds" DockPanel.Dock="Top" Margin="0,0,0,6"/>
      <DockPanel DockPanel.Dock="Bottom" Margin="0,14,0,0" LastChildFill="True">
        <StackPanel x:Name="Row" DockPanel.Dock="Right" Orientation="Horizontal"/>
        <TextBlock x:Name="Sum" FontSize="14" Foreground="%Soft%" VerticalAlignment="Center" TextWrapping="Wrap"/>
      </DockPanel>
      <Grid>
        <Grid.ColumnDefinitions><ColumnDefinition Width="222"/><ColumnDefinition Width="*"/></Grid.ColumnDefinitions>
        <ListBox x:Name="Tabs" Margin="0,0,12,0" ScrollViewer.VerticalScrollBarVisibility="Auto"/>
        <Border Grid.Column="1" Background="%Deep%" BorderBrush="%Line%" BorderThickness="1" CornerRadius="8" Padding="12,4,6,8">
          <ScrollViewer x:Name="Scroll" VerticalScrollBarVisibility="Auto" Focusable="False"><StackPanel x:Name="Body" Margin="0,0,8,0"/></ScrollViewer>
        </Border>
      </Grid>
    </DockPanel>
  </Border>
</Window>
'@
    $w = New-ThemedWindow $xaml
    $w.Title = $Title; $area = [Windows.SystemParameters]::WorkArea
    $w.Width = [Math]::Min(940, $area.Width - 20); $w.Height = [Math]::Min(700, $area.Height - 40)
    $brush = New-Object Windows.Media.BrushConverter
    $vs = @{ Rows = @(); Heads = @(); Tab = ''; Kind = ''; Chips = @{}; Go = $null; Mark = $null; W = $w }
    foreach ($n in 'Head', 'Intro', 'Alert', 'AlertText', 'Bar', 'Kinds', 'Row', 'Sum', 'Tabs', 'Scroll', 'Body') { $vs[$n] = if ($n -eq 'Tabs') { $null } else { $w.FindName($n) } }
    $vs.List = $w.FindName('Tabs')
    $vs.Head.Text = $Title; $vs.Intro.Text = $Intro
    $w.FindName('Shut').Add_Click({ [Windows.Window]::GetWindow($this).Close() })
    $alerts = @($Note | Where-Object { $_ }) + @(Get-ApplyAlerts)
    if ($alerts.Count) { $vs.AlertText.Text = $alerts -join "`n"; $vs.Alert.Visibility = 'Visible' }

    $vCount = {
        $yes = @($vs.Rows | Where-Object { $_.Check.IsEnabled -and $_.Row.Kind -eq 'new' -and $_.Check.IsChecked }).Count
        $no = @($vs.Rows | Where-Object { $_.Row.Kind -eq 'off' -and $_.Check.IsEnabled -and $_.Check.IsChecked }).Count
        $vs.Sum.Text = "Позначено: $yes$(if ($no) { "  ·  вимкнути: $no" })"
        if ($vs.Go) { $vs.Go.Content = "Застосувати ($($yes + $no))"; $vs.Go.IsEnabled = ($yes + $no) -gt 0 }
        $vs.Mark.IsEnabled = ($yes + $no) -gt 0
        if ($vs.Care) { $vs.Care.Content = if (@($vs.Risky | Where-Object { -not $_.Check.IsChecked }).Count) { "Позначити й обережні ($($vs.Risky.Count))" } else { 'Зняти обережні' } }
    }
    # рядки будуємо один раз, вкладки й мітки лише показують або ховають їх
    $vShow = {
        foreach ($h in $vs.Heads) { $h.Seen = 0 }
        foreach ($r in $vs.Rows) {
            $ok = (-not $vs.Tab -or $r.Row.Tab -eq $vs.Tab) -and (-not $vs.Kind -or $r.Row.Kind -eq $vs.Kind)
            $r.Box.Visibility = if ($ok) { 'Visible' } else { 'Collapsed' }
            if ($ok) { $r.Head.Seen++ }
        }
        foreach ($h in $vs.Heads) { $h.Text.Visibility = if ($h.Seen) { 'Visible' } else { 'Collapsed' }; $h.Text.Text = "$(if (-not $vs.Tab) { "$($h.Tab)  ›  " })$($h.Name)" }
        $vs.Empty.Visibility = if (@($vs.Heads | Where-Object { $_.Seen }).Count) { 'Collapsed' } else { 'Visible' }
        foreach ($id in $vs.Chips.Keys) {
            $on = $vs.Kind -eq $id
            $vs.Chips[$id].Background = $brush.ConvertFromString($(if ($on) { $Theme.AccentPick } else { 'Transparent' }))
        }
        $vs.Scroll.ScrollToTop()
    }

    # смужка: скільки чого
    foreach ($id in $ViewKinds.Keys) {
        $n = @($Rows | Where-Object { $_.Kind -eq $id }).Count
        if (-not $n) { continue }
        $color = $brush.ConvertFromString($Theme[$ViewKinds[$id].C])
        $col = New-Object Windows.Controls.ColumnDefinition; $col.Width = New-Object Windows.GridLength($n, [Windows.GridUnitType]::Star)
        [void]$vs.Bar.ColumnDefinitions.Add($col)
        $piece = New-Object Windows.Controls.Border; $piece.Background = $color; $piece.CornerRadius = '3'; $piece.Margin = '0,0,2,0'
        [Windows.Controls.Grid]::SetColumn($piece, $vs.Bar.ColumnDefinitions.Count - 1); [void]$vs.Bar.Children.Add($piece)
        $chip = New-Object Windows.Controls.Button; $chip.Padding = '9,4'; $chip.Margin = '0,0,6,4'; $chip.FontSize = 13; $chip.Tag = $id
        $chip.ToolTip = 'Показати лише ці твіки. Ще одне натискання покаже всі'
        $line = New-Object Windows.Controls.StackPanel; $line.Orientation = 'Horizontal'
        $dot = New-Object Windows.Shapes.Ellipse; $dot.Width = 9; $dot.Height = 9; $dot.Fill = $color; $dot.Margin = '0,1,7,0'; $dot.VerticalAlignment = 'Center'
        [void]$line.Children.Add($dot); [void]$line.Children.Add((New-DialogText "$($ViewKinds[$id].T): $n" $Theme.Soft 13))
        $chip.Content = $line
        [Windows.Automation.AutomationProperties]::SetName($chip, "$($ViewKinds[$id].T): $n")
        $chip.Add_Click({ $vs.Kind = if ($vs.Kind -eq $this.Tag) { '' } else { [string]$this.Tag }; & $vShow })
        $vs.Chips[$id] = $chip; [void]$vs.Kinds.Children.Add($chip)
    }

    # вкладки: скільки твіків у файлі й скільки з них щось змінять
    foreach ($tab in @('') + $Tabs) {
        $mine = @($Rows | Where-Object { -not $tab -or $_.Tab -eq $tab })
        $inFile = @($mine | Where-Object { $_.Kind -ne 'off' }).Count; $will = @($mine | Where-Object { $_.Kind -eq 'new' }).Count
        $it = New-Object Windows.Controls.ListBoxItem; $it.Tag = $tab
        $line = New-Object Windows.Controls.DockPanel; $line.Width = 184
        $num = New-DialogText "$inFile" $(if ($inFile) { $Theme.AccentText } else { $Theme.Faint }) 16 '8,0,0,0'; $num.FontWeight = 'SemiBold'; $num.VerticalAlignment = 'Center'; [Windows.Controls.DockPanel]::SetDock($num, 'Right')
        $text = New-Object Windows.Controls.StackPanel
        $name = if ($tab) { $tab } else { 'Усі вкладки' }
        $small = if ($will) { "зміниться: $will" } elseif ($inFile) { 'без змін' } else { 'нічого' }
        [void]$text.Children.Add((New-DialogText $name $Theme.Text 14)); [void]$text.Children.Add((New-DialogText $small $Theme.Muted 12))
        [void]$line.Children.Add($num); [void]$line.Children.Add($text); $it.Content = $line
        [Windows.Automation.AutomationProperties]::SetName($it, "$name. Твіків: $inFile, $small")
        [void]$vs.List.Items.Add($it)
    }
    $vs.List.Add_SelectionChanged({ $vs.Tab = [string]$this.SelectedItem.Tag; & $vShow })

    foreach ($r in $Rows) {
        $p = $r.Item
        $head = $vs.Heads | Where-Object { $_.Tab -eq $r.Tab -and $_.Name -eq $r.Section } | Select-Object -First 1
        if (-not $head) {
            $t = New-DialogText '' $Theme.Muted 12 '0,10,0,4'; $t.FontWeight = 'SemiBold'
            [void]$vs.Body.Children.Add($t)
            $head = @{ Tab = $r.Tab; Name = $r.Section; Text = $t; Seen = 0 }; $vs.Heads += $head
        }
        $quiet = $r.Kind -in 'same', 'dead' -or $r.Lock
        $box = New-Object Windows.Controls.Border
        $box.BorderThickness = '3,0,0,0'; $box.BorderBrush = $brush.ConvertFromString($Theme[$ViewKinds[$r.Kind].C]); $box.Padding = '10,3,0,3'; $box.Margin = '0,0,0,5'
        $line = New-Object Windows.Controls.DockPanel
        $tag = if ($r.Lock) { 'лишиться як є' } elseif ($r.Kind -eq 'off') { 'вимкнути' } elseif ($r.Kind -eq 'new') { if ($p.Boot) { 'після перезавантаження' } else { '' } } elseif ($r.Kind -eq 'same') { '✓ уже діє' } else { 'не діє у вашій Windows' }
        if ($r.Care) { $tag = if ($tag) { "обережно  ·  $tag" } else { 'обережно' } }
        $right = New-DialogText $tag $Theme.Muted 12 '10,2,0,0'; $right.VerticalAlignment = 'Top'; [Windows.Controls.DockPanel]::SetDock($right, 'Right')
        [void]$line.Children.Add($right)
        $in = New-Object Windows.Controls.StackPanel
        [void]$in.Children.Add((New-DialogText $p.Title $(if ($quiet) { $Theme.Muted } else { $Theme.Text }) 14))
        if ($r.Kind -eq 'new') {
            if ($p.Text) { [void]$in.Children.Add((New-DialogText $p.Text $Theme.Muted 12)) }
            if ($p.Own) { [void]$in.Children.Add((New-DialogText "Саме для вашого ПК: $($p.Own)" $Theme.Warn 12)) }
            foreach ($n in $p.Risks) { [void]$in.Children.Add((New-DialogText "⚠ $n" $Theme.Risk 12)) }
            if ($p.Final) { [void]$in.Children.Add((New-DialogText "✕ $($p.Final)" $Theme.Bad 12)) }
        } elseif ($r.Why) { [void]$in.Children.Add((New-DialogText $r.Why $Theme.Faint 12)) }
        $check = New-Object Windows.Controls.CheckBox; $check.Style = $w.FindResource('PlainCheck'); $check.Margin = '0'
        # те, чого змінити не можна, галочки не має: лише рядок для читання
        if ($quiet) { $check.IsEnabled = $false; $in.Margin = '30,0,0,0'; [void]$line.Children.Add($in) }
        else {
            $check.Content = $in; $check.IsChecked = [bool]$r.On
            [Windows.Automation.AutomationProperties]::SetName($check, "$($p.Title). $tag $($p.Text) $($p.Own) $($p.Risks -join ' ') $($p.Final)")
            $check.Add_Checked($vCount); $check.Add_Unchecked($vCount)
            [void]$line.Children.Add($check)
        }
        $box.Child = $line; [void]$vs.Body.Children.Add($box)
        $vs.Rows += @{ Row = $r; Check = $check; Box = $box; Head = $head }
    }
    $vs.Empty = New-DialogText 'Тут нічого немає.' $Theme.Muted 14 '0,10,0,0'; [void]$vs.Body.Children.Add($vs.Empty)

    Add-DialogButton $w 'Скасувати' '' -Cancel
    Add-DialogButton $w 'Лише позначити' 'mark'; Add-DialogButton $w 'Застосувати' 'apply' -Primary
    $vs.Mark = $vs.Row.Children[1]; $vs.Go = $vs.Row.Children[2]
    $vs.Risky = @($vs.Rows | Where-Object { $_.Row.Care -and $_.Check.IsEnabled })
    if ($vs.Risky.Count) {
        $care = New-Object Windows.Controls.Button; $care.Style = $w.FindResource('DialogButton'); $care.Foreground = $brush.ConvertFromString($Theme.Warn)
        $care.Add_Click({
            $left = @($vs.Risky | Where-Object { -not $_.Check.IsChecked })
            if ($left.Count) {
                $lines = @(foreach ($r in $left) { $r.Row.Item.Title; if ($r.Row.Item.Final) { @{ T = "✕ $($r.Row.Item.Final)"; C = $Theme.Bad } } })
                $why = 'Ці твіки знижують захист, вимикають щось потрібне або не повертаються. Позначайте їх, лише якщо знаєте, навіщо вони вам.'
                if ((Show-QuickAsk 'Позначити й обережні твіки?' $why $lines @(@{ T = 'Скасувати' }, @{ T = 'Позначити'; V = 'yes'; Main = $true }) $vs.W) -ne 'yes') { return }
            }
            foreach ($r in $vs.Risky) { $r.Check.IsChecked = [bool]$left.Count }
        })
        $vs.Row.Children.Insert(0, $care); $vs.Care = $care
    }
    $vs.List.SelectedIndex = 0
    & $vCount
    if ($global:ApexTuneMainWindow -and $global:ApexTuneMainWindow.IsVisible) { $w.Owner = $global:ApexTuneMainWindow } else { $w.WindowStartupLocation = 'CenterScreen' }
    $w.Add_MouseLeftButtonDown({ try { $this.DragMove() } catch { } })
    [void]$w.ShowDialog()
    if (-not $w.Tag) { return $null }
    $yes = @($vs.Rows | Where-Object { $_.Check.IsEnabled -and $_.Check.IsChecked } | ForEach-Object { $_.Row })
    return @{ Action = [string]$w.Tag; Keys = @($yes | Where-Object { $_.Kind -eq 'new' } | ForEach-Object { $_.Item.Key }); Back = @($yes | Where-Object { $_.Kind -eq 'off' } | ForEach-Object { $_.Item.Key }) }
}

# Коротке вікно з переліком і кнопками. $Lines: рядки тексту, @{ T; C } для іншого кольору. Повертає позначку кнопки або ''
function Show-QuickAsk([string]$Title, [string]$Intro, $Lines, $Buttons, $Owner) {
    $w = New-AppDialog $Title $Intro 620
    if ($Owner) { $w.Owner = $Owner }
    foreach ($l in $Lines) { if ($l -is [hashtable]) { Add-DialogText $w $l.T $l.C 13 '0,0,0,5' } else { Add-DialogText $w $l $Theme.Text 13 '0,0,0,5' } }
    foreach ($b in $Buttons) { Add-DialogButton $w $b.T ([string]$b.V) -Primary:([bool]$b.Main) -Cancel:(-not $b.V) }
    [void]$w.ShowDialog()
    return [string]$w.Tag
}
