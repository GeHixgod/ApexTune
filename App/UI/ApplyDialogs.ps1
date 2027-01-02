# Вікна навколо «Застосувати»: вибір вбудованих програм, перегляд змін і підсумок

function New-AppDialog([string]$Title, [string]$Intro, [int]$Width = 720) {
    Add-Type -AssemblyName PresentationFramework
    $xaml = @'
<Window xmlns="http://schemas.microsoft.com/winfx/2006/xaml/presentation" xmlns:x="http://schemas.microsoft.com/winfx/2006/xaml"
        WindowStyle="None" AllowsTransparency="True" Background="Transparent" ShowInTaskbar="False"
        SizeToContent="Height" WindowStartupLocation="CenterOwner" FontFamily="Segoe UI" Foreground="%Text%">
  <Window.Resources>
<!--THEME-->
    <Style x:Key="DialogButton" TargetType="Button" BasedOn="{StaticResource {x:Type Button}}">
      <Setter Property="MinWidth" Value="96"/><Setter Property="Margin" Value="8,0,0,0"/>
    </Style>
  </Window.Resources>
  <Border Background="%Card%" BorderBrush="%Frame%" BorderThickness="1" CornerRadius="16" Padding="22,18">
    <StackPanel>
      <DockPanel Margin="0,0,0,8">
        <Button x:Name="Shut" DockPanel.Dock="Right" Style="{StaticResource Shut}" ToolTip="Закрити" AutomationProperties.Name="Закрити"/>
        <TextBlock x:Name="Head" FontSize="16" FontWeight="SemiBold" TextWrapping="Wrap"/>
      </DockPanel>
      <TextBlock x:Name="Intro" TextWrapping="Wrap" FontSize="14" Foreground="%Soft%" Margin="0,0,0,12"/>
      <Border Background="%Deep%" BorderBrush="%Line%" BorderThickness="1" CornerRadius="8" Padding="14,10">
        <ScrollViewer x:Name="Scroll" MaxHeight="420" VerticalScrollBarVisibility="Auto"><StackPanel x:Name="Body"/></ScrollViewer>
      </Border>
      <StackPanel x:Name="Row" Orientation="Horizontal" HorizontalAlignment="Right" Margin="0,18,0,0"/>
    </StackPanel>
  </Border>
</Window>
'@
    $w = New-ThemedWindow $xaml
    $w.Title = $Title; $w.Width = $Width
    $w.FindName('Head').Text = $Title
    # хрестик закриває вікно без відповіді, як Esc: нічого не змінюється
    $w.FindName('Shut').Add_Click({ [Windows.Window]::GetWindow($this).Close() })
    $w.FindName('Intro').Text = $Intro
    # на малих екранах список коротший, щоб кнопки лишалися видимими
    $w.FindName('Scroll').MaxHeight = [Math]::Max(160, [Math]::Min(420, [Windows.SystemParameters]::WorkArea.Height - 300))
    if ($global:ApexTuneMainWindow -and $global:ApexTuneMainWindow.IsVisible) { $w.Owner = $global:ApexTuneMainWindow }
    else { $w.WindowStartupLocation = 'CenterScreen' }
    $w.Add_MouseLeftButtonDown({ try { $this.DragMove() } catch { } })
    return $w
}

function Add-DialogText($Window, [string]$Text, [string]$Color = $Theme.Text, [double]$Size = 13, [string]$Margin = '0,0,0,2', [switch]$Bold, [switch]$Mono) {
    $t = New-Object Windows.Controls.TextBlock
    $t.Text = $Text; $t.TextWrapping = 'Wrap'; $t.FontSize = $Size; $t.Margin = $Margin
    $t.Foreground = (New-Object Windows.Media.BrushConverter).ConvertFromString($Color)
    if ($Bold) { $t.FontWeight = 'SemiBold' }
    if ($Mono) { $t.FontFamily = New-Object Windows.Media.FontFamily('Consolas') }
    [void]$Window.FindName('Body').Children.Add($t)
}

function Add-DialogButton($Window, [string]$Text, [string]$Result, [switch]$Primary, [switch]$Cancel) {
    $b = New-Object Windows.Controls.Button
    $b.Style = $Window.FindResource('DialogButton')
    $b.Content = $Text; $b.Tag = $Result
    if ($Primary) {
        $brush = New-Object Windows.Media.BrushConverter
        $b.IsDefault = $true; $b.Background = $brush.ConvertFromString($Theme.Accent); $b.Foreground = $brush.ConvertFromString($Theme.OnAccent)
    }
    if ($Cancel) { $b.IsCancel = $true }
    $b.Add_Click({ $win = [Windows.Window]::GetWindow($this); $win.Tag = $this.Tag; $win.Close() })
    [void]$Window.FindName('Row').Children.Add($b)
}

# Повертає назви пакетів, які треба видалити; $null означає скасування
function Show-AppPicker([string[]]$Names) {
    $keepPath = Join-Path $Root 'Data\KeepApps.txt'
    $keep = @(Get-Content -LiteralPath $keepPath -ErrorAction SilentlyContinue)
    $w = New-AppDialog 'Які вбудовані програми видалити?' 'Позначені програми буде видалено разом з їхніми даними для всіх користувачів. Зніміть позначки з тих, що вам потрібні: вибір збережеться.' 560
    $checks = @()
    foreach ($n in $Names) {
        $c = New-Object Windows.Controls.CheckBox
        $c.Style = $w.FindResource('PlainCheck')
        $c.Content = [string]$BundledApps[$n]; $c.ToolTip = $n; $c.Uid = $n; $c.IsChecked = ($n -notin $keep -and $n -ne 'Microsoft.GetHelp')
        $c.Foreground = $w.Foreground; $c.FontSize = 14
        [void]$w.FindName('Body').Children.Add($c)
        $checks += $c
    }
    foreach ($pair in @('Усі', $true), @('Жодної', $false)) {
        $b = New-Object Windows.Controls.Button
        $b.Style = $w.FindResource('DialogButton'); $b.Background = 'Transparent'
        $b.Content = $pair[0]; $b.Tag = @{ Checks = $checks; Value = $pair[1] }
        $b.Add_Click({ foreach ($c in $this.Tag.Checks) { $c.IsChecked = $this.Tag.Value } })
        [void]$w.FindName('Row').Children.Add($b)
    }
    Add-DialogButton $w 'Скасувати' '' -Cancel
    Add-DialogButton $w 'Далі' 'ok' -Primary
    [void]$w.ShowDialog()
    if ($w.Tag -ne 'ok') { return $null }
    @($checks | Where-Object { -not $_.IsChecked } | ForEach-Object { $_.Uid }) | Set-Content -LiteralPath $keepPath -Encoding UTF8
    return , @($checks | Where-Object { $_.IsChecked } | ForEach-Object { $_.Uid })
}

# Спільне вікно «Що зміниться»: перед застосуванням, під час імпорту копії та завантаження профілю.
# Простими словами, без шляхів реєстру (вони є в журналі).
# $Plan і $Off: об'єкти з Key, Title, Text, Place, Risks, Final (чому не повернути), Boot, Undo.
# $Off: що можна ще й вимкнути (типово ні). $Quiet: рядки «Заголовок = перелік», згорнуті внизу.
# Повертає @{ Action = 'apply' або 'mark'; Keys; Back } чи $null.
function Show-ChangePlan([string]$Title, [string]$Intro, $Plan, $Off = @(), [string]$OffTitle = '', $Quiet = @(), [switch]$CanMark) {
    $w = New-AppDialog $Title $Intro 760
    $w.FindName('Scroll').MaxHeight = [Math]::Max(160, [Math]::Min(560, [Windows.SystemParameters]::WorkArea.Height - 280))
    $body = $w.FindName('Body')
    $alerts = @(Get-ApplyAlerts)
    if ($alerts.Count) {
        $box = New-Object Windows.Controls.Border
        $box.Background = $Theme.WarnBack; $box.BorderBrush = $Theme.WarnLine; $box.BorderThickness = '1'; $box.CornerRadius = '8'; $box.Padding = '14,9'; $box.Margin = '0,0,0,12'
        $box.Child = New-DialogText ($alerts -join "`n") $Theme.Warn 13
        $stack = $w.FindName('Intro').Parent; $stack.Children.Insert($stack.Children.IndexOf($w.FindName('Intro')) + 1, $box)
        $w.FindName('Scroll').MaxHeight = [Math]::Max(160, $w.FindName('Scroll').MaxHeight - 60)
    }
    $cs = @{ Cards = @(); Go = $null; Mark = $null; Off = $null; OffCards = @() }
    $cCount = {
        $n = @($cs.Cards | Where-Object { $_.Check.IsChecked -and $_.Check.IsEnabled }).Count
        if ($cs.Go) { $cs.Go.Content = "Застосувати ($n)"; $cs.Go.IsEnabled = $n -gt 0 }
        if ($cs.Mark) { $cs.Mark.IsEnabled = $n -gt 0 }
    }
    $add = {
        param($p, [bool]$On, $Host_)
        $in = New-Object Windows.Controls.StackPanel
        $line = New-Object Windows.Controls.WrapPanel
        $name = New-DialogText $p.Title $Theme.Text 14 '0,0,8,0'; $name.FontWeight = 'SemiBold'
        [void]$line.Children.Add($name)
        $tags = @(if ($p.Place) { $p.Place }; if ($p.Boot) { 'після перезавантаження' })
        if ($tags.Count) { $tag = New-DialogText ($tags -join '  ·  ') $Theme.Faint 12; $tag.VerticalAlignment = 'Center'; [void]$line.Children.Add($tag) }
        [void]$in.Children.Add($line)
        [void]$in.Children.Add((New-DialogText $p.Text $Theme.Soft 13 '0,1,0,0'))
        if ($p.Own) { $own = New-DialogText "Саме для вашого ПК: $($p.Own)" $Theme.Warn 13 '0,2,0,0'; $own.FontWeight = 'SemiBold'; [void]$in.Children.Add($own) }
        foreach ($n in $p.Risks) { [void]$in.Children.Add((New-DialogText "⚠ $n" $Theme.Risk 13 '0,2,0,0')) }
        if ($p.Final) { [void]$in.Children.Add((New-DialogText "✕ $($p.Final)" $Theme.Bad 13 '0,2,0,0')) }
        $c = New-Object Windows.Controls.CheckBox
        $c.Style = $w.FindResource('PlainCheck'); $c.Content = $in; $c.IsChecked = $On; $c.Margin = '0,5'
        [Windows.Automation.AutomationProperties]::SetName($c, "$($p.Title). $($p.Text) $($p.Own) $($p.Risks -join ' ') $($p.Final)")
        $c.Add_Checked($cCount); $c.Add_Unchecked($cCount)
        [void]$Host_.Children.Add($c)
        $cs.Cards += @{ Check = $c; Item = $p }
        $c
    }
    $groups = @(
        @{ T = 'Не можна повернути';            C = $Theme.Bad; L = @($Plan | Where-Object { -not $_.Undo -and $_.Final }) }
        @{ T = 'Може вплинути на роботу';       C = $Theme.Risk; L = @($Plan | Where-Object { -not $_.Undo -and -not $_.Final -and ($_.Risks -or $_.Own) }) }
        @{ T = 'Без відомих побічних наслідків'; C = $Theme.AccentText; L = @($Plan | Where-Object { -not $_.Undo -and -not $_.Final -and -not $_.Risks -and -not $_.Own }) }
        @{ T = 'Буде повернено, як було';       C = $Theme.Warn; L = @($Plan | Where-Object { $_.Undo }) }
    )
    $gap = '0,0,0,2'
    foreach ($g in $groups) {
        if (-not $g.L.Count) { continue }
        Add-DialogText $w "$($g.T): $($g.L.Count)" $g.C 14 $gap -Bold; $gap = '0,12,0,2'
        foreach ($p in $g.L) { $null = & $add $p $true $body }
    }
    if (-not @($Plan).Count) { Add-DialogText $w 'Додавати нічого.' $Theme.Soft 14 '0,2,0,4' }
    if (@($Off).Count) {
        $cs.Off = New-Object Windows.Controls.CheckBox
        $cs.Off.Style = $w.FindResource('PlainCheck'); $cs.Off.Margin = '0,14,0,2'
        $cs.Off.Content = New-DialogText $OffTitle $Theme.Warn 14
        $offBox = New-Object Windows.Controls.StackPanel; $offBox.Margin = '28,0,0,0'
        # видно завжди, але діє лише з увімкненою галочкою
        foreach ($p in $Off) { $c = & $add $p $true $offBox; $c.IsEnabled = $false; $c.Opacity = 0.55; $cs.OffCards += $c }
        $cs.Off.Add_Click({ foreach ($c in $cs.OffCards) { $c.IsEnabled = [bool]$this.IsChecked; $c.Opacity = if ($c.IsEnabled) { 1 } else { 0.55 } }; & $cCount })
        [void]$body.Children.Add($cs.Off); [void]$body.Children.Add($offBox)
    }
    foreach ($q in $Quiet) { Add-DialogText $w $q $Theme.Muted 13 '0,12,0,0' }
    Add-DialogButton $w 'Скасувати' '' -Cancel
    if ($CanMark) { Add-DialogButton $w 'Лише позначити' 'mark'; $cs.Mark = $w.FindName('Row').Children[1] }
    Add-DialogButton $w 'Застосувати' 'apply' -Primary
    $cs.Go = @($w.FindName('Row').Children)[-1]
    & $cCount
    [void]$w.ShowDialog()
    if (-not $w.Tag) { return $null }
    $yes = @($cs.Cards | Where-Object { $_.Check.IsChecked -and $_.Check.IsEnabled } | ForEach-Object { $_.Item })
    return @{ Action = [string]$w.Tag; Keys = @($yes | Where-Object { -not $_.Undo } | ForEach-Object { $_.Key }); Back = @($yes | Where-Object { $_.Undo } | ForEach-Object { $_.Key }) }
}

# Рекомендація перед застосуванням. Повертає 'yes', 'no' або порожній рядок, коли вікно закрили: тоді нічого не застосовуємо
function Show-RestoreQuestion {
    $w = New-AppDialog 'Створити точку відновлення?' 'Радимо створити. Якщо після змін Windows запрацює погано або не запуститься, точка дасть змогу повернути систему до поточного стану.' 560
    Add-DialogText $w '«Так»: спершу точка відновлення, потім вибрані зміни. Створення може тривати кілька хвилин.' $Theme.Text 13 '0,2,0,6'
    Add-DialogText $w '«Ні»: зміни почнуться одразу. Повернути їх можна буде лише через «Історію змін».' $Theme.Text 13 '0,0,0,6'
    Add-DialogText $w 'Якщо захист системи вимкнено, ApexTune увімкне його: без нього Windows точок не створює.' $Theme.Muted 13 '0,0,0,2'
    Add-DialogButton $w 'Ні' 'no'
    Add-DialogButton $w 'Так' 'yes' -Primary
    # Esc це не «Ні»: людина передумала застосовувати
    $w.Add_PreviewKeyDown({ if ([string]$_.Key -eq 'Escape') { $_.Handled = $true; $this.Close() } })
    [void]$w.ShowDialog()
    return [string]$w.Tag
}

# Підсумок завдання. Повертає 'retry' (повторити невдалі), 'undo' (відкотити щойно зроблене), 'restart' або порожній рядок
function Show-Summary($Results, [int]$RetryCount, [bool]$Cancelled, [int]$UndoCount, [string]$Extra = '', [switch]$NoBoot) {
    $groups = @(
        @{ S = 'backfail'; T = 'Не повернуто';           C = $Theme.Bad },
        @{ S = 'fail';   T = 'Не вдалося';               C = $Theme.Bad },
        @{ S = 'warn';   T = 'Виконано із зауваженнями'; C = $Theme.Warn },
        @{ S = 'cancel'; T = 'Не виконано: скасовано';   C = $Theme.Warn },
        @{ S = 'backcancel'; T = 'Не повернуто: скасовано'; C = $Theme.Warn },
        @{ S = 'backskip'; T = 'Пропущено, лишилося як є'; C = $Theme.Warn },
        @{ S = 'backboot'; T = 'Повернено, потрібне перезавантаження'; C = $Theme.Warn },
        @{ S = 'back';   T = 'Повернено й перевірено';   C = $Theme.AccentText },
        @{ S = 'boot';   T = 'Змінено, запрацює після перезавантаження'; C = $Theme.Warn },
        @{ S = 'ok';     T = 'Виконано';                 C = $Theme.AccentText },
        @{ S = 'skip';   T = 'Уже діє, змінювати не треба'; C = $Theme.Muted }
    )
    $counts = foreach ($g in $groups) { $n = @($Results | Where-Object { $_.State -eq $g.S }).Count; if ($n) { "$($g.T): $n" } }
    $boot = [bool]@($Results | Where-Object { $_.State -in 'boot', 'backboot' }).Count
    $w = New-AppDialog $(if ($Cancelled) { 'Роботу скасовано' } else { 'Підсумок' }) (($counts -join '  ·  ') + $(if ($NoBoot -or $boot) { '.' } else { '. Деякі зміни діють лише після перезавантаження.' }))
    foreach ($g in $groups) {
        $rows = @($Results | Where-Object { $_.State -eq $g.S })
        if (-not $rows.Count) { continue }
        Add-DialogText $w "$($g.T) ($($rows.Count))" $g.C 14 '0,8,0,4' -Bold
        foreach ($r in $rows) {
            Add-DialogText $w $r.Title $Theme.Text 13 '12,0,0,2'
            if ($r.Note) { Add-DialogText $w $r.Note $Theme.Muted 12 '24,0,0,4' }
        }
    }
    if ($UndoCount) { Add-DialogButton $w "Відкотити ці зміни ($UndoCount)" 'undo' }
    if ($Extra) { Add-DialogButton $w $Extra 'extra' }
    if ($boot) { Add-DialogButton $w 'Перезавантажити зараз' 'restart' }
    Add-DialogButton $w 'Закрити' '' -Cancel
    if ($RetryCount) { Add-DialogButton $w "Повторити невдалі ($RetryCount)" 'retry' -Primary }
    # усі чотири кнопки у звичайну ширину не вміщаються
    if ($boot -and $RetryCount) { $w.Width = 840 }
    [void]$w.ShowDialog()
    return [string]$w.Tag
}
