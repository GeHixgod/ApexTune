# Історія змін: ліворуч запуски, праворуч «було, зараз, стане» для кожного пункту.
# Поки людина не натисне «Повернути», вікно лише читає. Повертає список для Invoke-Undo або $null.
$UndoStates = @{
    back    = @{ T = 'Повернеться';                  C = $Theme.AccentText; Can = $true;  On = $true }
    unknown = @{ T = 'Поточний стан невідомий';      C = $Theme.Soft; Can = $true;  On = $true }
    changed = @{ T = 'Змінено після ApexTune';       C = $Theme.Risk; Can = $true;  On = $false }
    newer   = @{ T = 'Змінено пізнішим запуском';    C = $Theme.Risk; Can = $true;  On = $false }
    same    = @{ T = 'Уже повернено';                C = $Theme.Muted; Can = $false; On = $false }
    gone    = @{ T = 'У Windows цього вже немає';    C = $Theme.Muted; Can = $false; On = $false }
    foreign = @{ T = 'Інший обліковий запис або ПК'; C = $Theme.Muted; Can = $false; On = $false }
}

function New-DialogText([string]$Text, [string]$Color = $Theme.Text, [double]$Size = 13, [string]$Margin = '0') {
    $t = New-Object Windows.Controls.TextBlock
    $t.Text = $Text; $t.TextWrapping = 'Wrap'; $t.FontSize = $Size; $t.Margin = $Margin; $t.Foreground = $Color
    return $t
}

function New-UndoTable($Rows) {
    $grid = New-Object Windows.Controls.Grid
    foreach ($size in 2.2, 1.2, 1.2, 1.2) {
        $col = New-Object Windows.Controls.ColumnDefinition
        $col.Width = New-Object Windows.GridLength($size, [Windows.GridUnitType]::Star); $grid.ColumnDefinitions.Add($col)
    }
    $put = {
        param($Text, $Color, $Row, $Col)
        $t = New-DialogText $Text $Color 12 '0,1,10,1'
        [Windows.Controls.Grid]::SetRow($t, $Row); [Windows.Controls.Grid]::SetColumn($t, $Col); [void]$grid.Children.Add($t)
        $t
    }
    $grid.RowDefinitions.Add((New-Object Windows.Controls.RowDefinition))
    $n = 0; foreach ($head in 'Параметр', 'Було', 'Зараз', 'Стане') { $null = & $put $head $Theme.Faint 0 $n; $n++ }
    $wills = @(); $n = 1
    foreach ($r in $Rows) {
        $grid.RowDefinitions.Add((New-Object Windows.Controls.RowDefinition))
        $name = & $put (Get-UndoLabel $r.Data) $Theme.Soft $n 0
        $name.ToolTip = "$($r.Data.Target) $($r.Data.Name)".Trim()
        $now = Format-UndoValue $r.Data $r.Now
        $null = & $put (Format-UndoValue $r.Data $r.Was) $Theme.Muted $n 1
        $null = & $put $now $Theme.Muted $n 2
        $wills += @{ Text = (& $put '' $Theme.Text $n 3); Now = $now; Will = Format-UndoValue $r.Data $r.Will }
        $n++
    }
    return @{ Grid = $grid; Wills = $wills }
}

function Show-UndoHistory($Owner, [string]$Folder) {
    $xaml = @'
<Window xmlns="http://schemas.microsoft.com/winfx/2006/xaml/presentation" xmlns:x="http://schemas.microsoft.com/winfx/2006/xaml"
        Title="ApexTune: історія змін" Width="1000" Height="720" MinWidth="820" MinHeight="520" WindowStartupLocation="CenterOwner" ShowInTaskbar="False"
        Background="%Back%" Foreground="%Text%" FontFamily="Segoe UI" UseLayoutRounding="True" TextOptions.TextFormattingMode="Display">
  <Window.Resources>
<!--THEME-->
  </Window.Resources>
  <DockPanel Margin="20,16,20,16">
    <TextBlock DockPanel.Dock="Top" Text="Історія змін" FontSize="20" FontWeight="SemiBold"/>
    <TextBlock DockPanel.Dock="Top" Text="Виберіть запуск і перегляньте, що повернеться. Поки ви не натиснете «Повернути», нічого не зміниться." TextWrapping="Wrap" Foreground="%Muted%" FontSize="13" Margin="0,4,0,14"/>
    <Border DockPanel.Dock="Left" Width="250" Background="%Side%" BorderBrush="%Line%" BorderThickness="1" CornerRadius="12" Padding="6" Margin="0,0,16,0"><ListBox x:Name="Runs"/></Border>
    <DockPanel DockPanel.Dock="Bottom" Margin="0,12,0,0">
      <Button x:Name="Go" DockPanel.Dock="Right" Background="%Accent%" Foreground="%OnAccent%" FontWeight="SemiBold" Padding="22,9" Margin="0"/>
      <Button x:Name="Close" DockPanel.Dock="Right" Content="Закрити" IsCancel="True" Padding="16,9" Margin="0,0,8,0"/>
      <TextBlock x:Name="Foot" Foreground="%Muted%" FontSize="13" TextWrapping="Wrap" VerticalAlignment="Center" Margin="0,0,12,0"/>
    </DockPanel>
    <StackPanel DockPanel.Dock="Top">
      <RadioButton x:Name="One" IsChecked="True" Margin="0,0,0,6"><TextBlock x:Name="OneText" FontSize="14"/></RadioButton>
      <RadioButton x:Name="Since" Margin="0,0,0,8"><TextBlock x:Name="SinceText" FontSize="14"/></RadioButton>
      <TextBlock x:Name="Note" Foreground="%Warn%" FontSize="13" TextWrapping="Wrap" Margin="0,0,0,8" Visibility="Collapsed"/>
      <WrapPanel><Button x:Name="All" Content="Вибрати все" Padding="12,6"/><Button x:Name="None" Content="Зняти вибір" Padding="12,6"/></WrapPanel>
    </StackPanel>
    <ScrollViewer x:Name="Scroll" VerticalScrollBarVisibility="Auto"><StackPanel x:Name="List" Margin="0,0,10,0"/></ScrollViewer>
  </DockPanel>
</Window>
'@
    $hw = New-ThemedWindow $xaml
    $hw.Owner = $Owner
    $area = [Windows.SystemParameters]::WorkArea
    $hw.MinHeight = [Math]::Min($hw.MinHeight, $area.Height); $hw.Height = [Math]::Min($hw.Height, $area.Height); $hw.Width = [Math]::Min($hw.Width, $area.Width)
    $hw.Add_SourceInitialized({ Set-DarkTitle $this })
    $hx = @{}; foreach ($n in 'Runs', 'Go', 'Foot', 'One', 'OneText', 'Since', 'SinceText', 'Note', 'All', 'None', 'Scroll', 'List') { $hx[$n] = $hw.FindName($n) }
    $hs = @{ Runs = @(Get-UndoRuns); Cards = @(); Cache = @{}; Busy = $false; Result = $null; Chosen = @() }

    foreach ($run in $hs.Runs) {
        $panel = New-Object Windows.Controls.StackPanel
        [void]$panel.Children.Add((New-DialogText $run.Time.ToString('dd.MM.yyyy  HH:mm') $Theme.Text 14))
        $mark = if ($run.Broken) { 'журнал пошкоджено' } elseif ($run.Rows.Count -and -not $run.Left) { 'скасовано' } elseif (-not $run.Finished) { 'перервано' } elseif ($run.Left -lt $run.Rows.Count) { 'скасовано частково' } else { '' }
        [void]$panel.Children.Add((New-DialogText "Пунктів: $($run.Count)$(if ($mark) { "  ·  $mark" })" $(if ($mark -and $run.Left) { $Theme.Warn } else { $Theme.Muted }) 12 '0,2,0,0'))
        $it = New-Object Windows.Controls.ListBoxItem
        $it.Content = $panel; $it.Tag = $run; $it.ToolTip = $run.Folder
        [Windows.Automation.AutomationProperties]::SetName($it, "$($run.Time.ToString('dd.MM.yyyy HH:mm')), $($run.Count) $mark")
        [void]$hx.Runs.Items.Add($it)
    }

    $hCount = {
        if ($hs.Busy) { return }
        $n = 0
        foreach ($card in $hs.Cards) {
            $on = [bool]$card.Check.IsChecked; if ($on) { $n++ }
            foreach ($w in $card.Wills) { $w.Text.Text = if ($on) { $w.Will } else { $w.Now }; $w.Text.Foreground = if ($on) { $Theme.AccentText } else { $Theme.Muted } }
        }
        $hx.Go.Content = "Повернути ($n)"; $hx.Go.IsEnabled = $n -gt 0
    }
    $hShow = {
        if ($hs.Busy -or -not $hx.Runs.SelectedItem) { return }
        $run = $hx.Runs.SelectedItem.Tag; $at = $hx.Runs.SelectedIndex
        $hs.Busy = $true; $hw.Cursor = 'Wait'
        try {
            $when = $run.Time.ToString('dd.MM.yyyy HH:mm')
            $hx.OneText.Text = "Скасувати лише запуск $when"
            $hx.SinceText.Text = "Повернути все до $($when): цей запуск і новіші ($($at + 1))"
            $hx.Since.IsEnabled = $at -gt 0
            if ($at -eq 0) { $hx.One.IsChecked = $true }
            $hs.Chosen = @(if ($hx.Since.IsChecked) { $hs.Runs[0..$at] } else { $run })
            $notes = @()
            if (@($hs.Chosen | Where-Object { $_.Broken }).Count) { $notes += 'Один із журналів пошкоджено, його записи прочитати не вдалося.' }
            if (@($hs.Chosen | Where-Object { -not $_.Finished }).Count) { $notes += 'Роботу було перервано. Тут показано все, що ApexTune встиг змінити.' }
            if (@($hs.Chosen | Where-Object { $_.Old -and $_.Left }).Count) { $notes += 'Є записи старої версії ApexTune. Для них не видно, чи змінювали ви щось самі пізніше: перевірте стовпець «Зараз».' }
            $hx.Note.Text = $notes -join "`n"; $hx.Note.Visibility = if ($notes.Count) { 'Visible' } else { 'Collapsed' }
            $hx.List.Children.Clear(); $hs.Cards = @()
            foreach ($item in @(Get-UndoPlan $hs.Chosen $hs.Runs @() $hs.Cache)) {
                $look = $UndoStates[$item.State]
                $box = New-Object Windows.Controls.Border
                $box.Background = $Theme.Card; $box.CornerRadius = '12'; $box.Padding = '14,9'; $box.Margin = '0,0,0,6'
                $in = New-Object Windows.Controls.StackPanel; $box.Child = $in
                $text = New-Object Windows.Controls.StackPanel
                [void]$text.Children.Add((New-DialogText $item.Title $Theme.Text 14))
                [void]$text.Children.Add((New-DialogText $look.T $look.C 12.5 '0,1,0,0'))
                $c = New-Object Windows.Controls.CheckBox
                $c.Style = $hw.FindResource('PlainCheck'); $c.Content = $text; $c.Margin = '0'
                $c.IsEnabled = $look.Can; $c.IsChecked = $look.On
                [Windows.Automation.AutomationProperties]::SetName($c, "$($item.Title). $($look.T)")
                $c.Add_Checked($hCount); $c.Add_Unchecked($hCount)
                [void]$in.Children.Add($c)
                if ($PartWayItems[$item.Key]) { [void]$in.Children.Add((New-DialogText "⚠ $($PartWayItems[$item.Key])" $Theme.Risk 13 '28,3,0,0')) }
                foreach ($lost in @($hs.Chosen | Where-Object { $_.Folder -in $item.Runs -or $item.State -eq 'same' } | ForEach-Object { $_.Lost } | Where-Object { $_ -and $_.K -eq $item.Key })) { [void]$in.Children.Add((New-DialogText "⚠ Рядків файлу, які ApexTune не розпізнав: $($lost.N). Їх відкат не поверне." $Theme.Risk 13 '28,3,0,0')) }
                # тисячі рядків вікно малювало б надто довго
                $shown = @($item.Rows.Values | Select-Object -First 200)
                $table = New-UndoTable $shown
                $table.Grid.Margin = '28,6,0,0'
                if ($item.Rows.Count -gt 3) {
                    # довгі списки згорнуто, щоб вікно лишалося оглядним
                    $table.Grid.Visibility = 'Collapsed'
                    $more = New-Object Windows.Controls.Button
                    $more.Content = "Показати значення ($($item.Rows.Count))"; $more.Tag = $table.Grid; $more.Padding = '8,3'; $more.FontSize = 12
                    $more.HorizontalAlignment = 'Left'; $more.Margin = '24,5,0,0'
                    $more.Add_Click({ $this.Tag.Visibility = 'Visible'; $this.Visibility = 'Collapsed' })
                    [void]$in.Children.Add($more)
                }
                [void]$in.Children.Add($table.Grid)
                if ($item.Rows.Count -gt $shown.Count) { [void]$in.Children.Add((New-DialogText "Показано перші $($shown.Count) з $($item.Rows.Count). Повернуться всі." $Theme.Muted 12 '28,3,0,0')) }
                [void]$hx.List.Children.Add($box)
                $hs.Cards += @{ Check = $c; Item = $item; Wills = $table.Wills }
            }
            $lost = @($hs.Chosen | ForEach-Object { $_.OneWay } | Where-Object { $_ } | Select-Object -Unique)
            if ($lost.Count) {
                [void]$hx.List.Children.Add((New-DialogText 'Відкат не поверне' $Theme.Bad 14 '2,10,0,4'))
                foreach ($k in $lost) {
                    $about = $OneWayItems[$k]
                    if ($k -eq 'APPS') { $gone = @($hs.Chosen | ForEach-Object { $_.Apps } | Where-Object { $_ } | Select-Object -Unique | ForEach-Object { if ($BundledApps[$_]) { $BundledApps[$_] -replace '\s*\(.*$', '' } else { $_ } }); if ($gone.Count) { $about += " Вибрані тоді: $($gone -join ', ')." } }
                    [void]$hx.List.Children.Add((New-DialogText "•  $about" $Theme.Soft 13 '2,0,0,4'))
                }
            }
            $hx.Scroll.ScrollToTop()
        } finally { $hs.Busy = $false; $hw.Cursor = $null }
        & $hCount
    }
    $hx.Foot.Text = 'Відкат ніколи не повертає видалених програм та очищених файлів.'
    $hx.Runs.Add_SelectionChanged($hShow)
    # Checked спрацьовує лише для ввімкненої кнопки, тому обидві ведуть до одного перерахунку
    $hx.One.Add_Checked($hShow); $hx.Since.Add_Checked($hShow)
    $hx.All.Add_Click({ $hs.Busy = $true; foreach ($card in $hs.Cards) { if ($card.Check.IsEnabled) { $card.Check.IsChecked = $true } }; $hs.Busy = $false; & $hCount })
    $hx.None.Add_Click({ $hs.Busy = $true; foreach ($card in $hs.Cards) { $card.Check.IsChecked = $false }; $hs.Busy = $false; & $hCount })
    $hx.Go.Add_Click({
        $picked = @($hs.Cards | Where-Object { $_.Check.IsChecked })
        $own = @($picked | Where-Object { $_.Item.State -in 'changed', 'newer' }).Count
        $ask = "Повернути вибране: $($picked.Count)?"
        if ($own) { $ask += "`n`nЗ них змінено вже після цього запуску: $own. Новіші значення буде замінено старими." }
        if ((Show-Msg $ask 'Історія змін' 'YesNo' $(if ($own) { 'Warning' } else { 'Question' })) -ne 'Yes') { return }
        $hs.Result = @(foreach ($card in $picked) { foreach ($run in $hs.Chosen) { @{ Folder = $run.Folder; Key = $card.Item.Key; Force = $card.Item.State -in 'changed', 'newer' } } })
        $hw.Close()
    })
    $first = 0
    if ($Folder) { for ($n = 0; $n -lt $hs.Runs.Count; $n++) { if ($hs.Runs[$n].Folder -eq $Folder) { $first = $n } } }
    $hx.Runs.SelectedIndex = $first
    [void]$hw.ShowDialog()
    if ($hs.Result) { return , $hs.Result }
    return $null
}
