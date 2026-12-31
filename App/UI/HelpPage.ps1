# Сторінка «Щось не працює?», подробиці твіку та перегляд .reg

# --- подробиці твіку ---
# $Info: Title, About, Applied, Boot, Undo (рядок про відкат), Risks
function Show-TweakDetails($Info, $Rows) {
    $w = New-AppDialog $Info.Title $Info.About 820
    $body = $w.FindName('Body')
    $w.FindName('Scroll').MaxHeight = [Math]::Max(160, [Math]::Min(520, [Windows.SystemParameters]::WorkArea.Height - 320))
    if (@($Rows).Count) {
        $grid = New-Object Windows.Controls.Grid
        foreach ($size in 2.6, 1.2, 1.2) {
            $col = New-Object Windows.Controls.ColumnDefinition
            $col.Width = New-Object Windows.GridLength($size, [Windows.GridUnitType]::Star); $grid.ColumnDefinitions.Add($col)
        }
        $put = {
            param($Element, $Row, $Col)
            [Windows.Controls.Grid]::SetRow($Element, $Row); [Windows.Controls.Grid]::SetColumn($Element, $Col); [void]$grid.Children.Add($Element)
        }
        $grid.RowDefinitions.Add((New-Object Windows.Controls.RowDefinition))
        $n = 0
        foreach ($head in 'Що змінює', $(if ($Info.Applied) { 'До ApexTune' } else { 'Зараз' }), $(if ($Info.Applied) { 'Зараз' } else { 'Буде' })) { & $put (New-DialogText $head $Theme.Faint 12 '0,0,12,4') 0 $n; $n++ }
        $n = 1
        foreach ($r in $Rows) {
            $grid.RowDefinitions.Add((New-Object Windows.Controls.RowDefinition))
            $cell = New-Object Windows.Controls.StackPanel; $cell.Margin = '0,3,12,5'
            [void]$cell.Children.Add((New-DialogText (Get-UndoLabel $r.Data) $Theme.Text 13))
            $place = Get-DetailPlace $r.Data
            if ($place) { [void]$cell.Children.Add((New-DialogText $place $Theme.Faint 12)) }
            & $put $cell $n 0
            $now = Format-UndoValue $r.Data $r.Now
            if ($Info.Applied) {
                $was = if ($r.Old -ne '') { Format-UndoValue $r.Data $r.Old } else { 'невідомо' }
                & $put (New-DialogText $was $Theme.Muted 13 '0,3,12,5') $n 1
                & $put (New-DialogText $now $Theme.AccentText 13 '0,3,0,5') $n 2
            } else {
                $new = if ($r.New -ne '') { Format-UndoValue $r.Data $r.New } else { $now }
                if ($r.Now -eq '<gone>') { $new = 'пропустить' }
                & $put (New-DialogText $now $Theme.Muted 13 '0,3,12,5') $n 1
                & $put (New-DialogText $(if ($r.Now -eq $r.New) { 'вже так' } else { $new }) $(if ($r.Now -eq $r.New -or $r.Now -eq '<gone>') { $Theme.Muted } else { $Theme.AccentText }) 13 '0,3,0,5') $n 2
            }
            $n++
        }
        [void]$body.Children.Add($grid)
    } elseif ($Info.Unread) { Add-DialogText $w 'Не вдалося прочитати, що зараз налаштовано на цьому ПК.' $Theme.Warn 13 }
    else { Add-DialogText $w 'Це разова дія: вона не залишає у Windows постійних налаштувань.' $Theme.Soft 13 }
    $gap = '0,14,0,0'
    foreach ($fact in @('Кому це потрібно', $Info.Who), @('Перезавантаження', $(if ($Info.Boot) { 'Потрібне' } else { 'Не потрібне' })), @('Відкат', $Info.Undo)) {
        Add-DialogText $w "$($fact[0]): $($fact[1])" $Theme.Soft 13 $gap; $gap = '0,4,0,0'
    }
    foreach ($risk in $Info.Risks) { Add-DialogText $w "⚠ $risk" $Theme.Risk 13 '0,6,0,0' }
    Add-DialogButton $w 'Закрити' '' -Cancel
    [void]$w.ShowDialog()
}

# --- перегляд .reg ---
# Повертає Yes або No
function Show-RegPreview([string[]]$Files) {
    $list = @(Get-RegPreview $Files)
    $w = New-AppDialog 'Що змінять ваші .reg' 'Ще нічого не імпортовано. Перегляньте, що саме зміниться в реєстрі. Потім кожен файл можна буде повернути через «Історію змін».' 860
    $w.FindName('Scroll').MaxHeight = [Math]::Max(160, [Math]::Min(560, [Windows.SystemParameters]::WorkArea.Height - 280))
    $kinds = [ordered]@{
        del    = @{ T = 'Видалиться';          C = $Theme.Bad;        W = 'delkey', 'del' }
        change = @{ T = 'Зміниться';           C = $Theme.Warn;       W = @('change') }
        add    = @{ T = 'Додасться';           C = $Theme.AccentText; W = 'add', 'newkey' }
    }
    $top = '0,0,0,2'
    foreach ($f in $list) {
        Add-DialogText $w $f.Name $Theme.Text 14 $top -Bold; $top = '0,18,0,2'
        if ($f.Bad) { Add-DialogText $w 'Це не файл реєстру: Windows його не імпортує.' $Theme.Bad 13; continue }
        $same = @($f.Rows | Where-Object { $_.What -eq 'same' }).Count
        $sum = @(foreach ($k in $kinds.Values) { $n = @($f.Rows | Where-Object { $_.What -in $k.W }).Count; if ($n) { "$($k.T): $n" } }) + @(if ($same) { "Уже так: $same" })
        Add-DialogText $w $(if ($sum.Count) { $sum -join '  ·  ' } else { 'Файл нічого не змінює.' }) $Theme.Muted 13
        if ($f.Unread) { Add-DialogText $w "⚠ Рядків, які не вдалося розпізнати: $($f.Unread). Перегляньте файл у Блокноті: їх відкат не поверне." $Theme.Risk 13 '0,2,0,0' }
        $left = 200
        foreach ($k in $kinds.Values) {
            $rows = @($f.Rows | Where-Object { $_.What -in $k.W })
            if (-not $rows.Count) { continue }
            Add-DialogText $w "$($k.T) ($($rows.Count))" $k.C 13 '0,8,0,2' -Bold
            $path = ''
            foreach ($r in @($rows | Select-Object -First $left)) {
                if ($r.What -in 'delkey', 'newkey') {
                    Add-DialogText $w $(if ($r.What -eq 'delkey') { "Розділ з усім вмістом: $($r.Path)" } else { "Порожній розділ: $($r.Path)" }) $Theme.Text 13 '12,3,0,0'; $path = ''; continue
                }
                if ($r.Path -ne $path) { $path = $r.Path; Add-DialogText $w $path $Theme.Faint 12 '12,5,0,0' }
                $name = if ($r.Name) { $r.Name } else { '(типове значення)' }
                $text = switch ($r.What) { 'del' { "$name  =  $(Format-RegValue $r.Now)" } 'add' { "$name  =  $(Format-RegValue $r.New)" } default { "$($name):  $(Format-RegValue $r.Now)  →  $(Format-RegValue $r.New)" } }
                Add-DialogText $w $text $Theme.Text 13 '24,1,0,0'
            }
            if ($rows.Count -gt $left) { Add-DialogText $w "та ще $($rows.Count - $left)" $Theme.Muted 13 '24,2,0,0' }
            $left = [Math]::Max(0, $left - $rows.Count)
        }
    }
    Add-DialogButton $w 'Не імпортувати' 'No' -Cancel
    Add-DialogButton $w 'Імпортувати' 'Yes' -Primary
    if (-not @($list | Where-Object { -not $_.Bad }).Count) { @($w.FindName('Row').Children)[-1].IsEnabled = $false }
    [void]$w.ShowDialog()
    if ($w.Tag -eq 'Yes') { return 'Yes' }
    return 'No'
}

# --- ремонт Windows Update: що не так і що зробить ремонт. $true: запускати ---
function Show-UpdateRepair($Health) {
    $w = New-AppDialog 'Ремонт Windows Update' 'Ось що видно зараз. Поки ви не натиснете «Полагодити», нічого не зміниться.' 640
    foreach ($n in $Health.Notes) {
        $sign, $color = switch ($n.State) { 'ok' { '✓', $Theme.AccentText } 'warn' { '!', $Theme.Warn } default { '✕', $Theme.Bad } }
        Add-DialogText $w "$sign  $($n.Text)" $color 13 '0,2,0,4'
    }
    if (-not $Health.Restart) {
        Add-DialogText $w 'Що зробить ремонт' $Theme.Text 14 '0,12,0,4' -Bold
        foreach ($t in 'Увімкне служби оновлення та прибере заборони, якщо вони є.', 'Очистить кеш Windows Update. Незавершені завантаження почнуться спочатку.', 'Запустить служби й перевірить, що вони працюють.') { Add-DialogText $w "•  $t" $Theme.Soft 13 }
        Add-DialogText $w '⚠ Список уже встановлених оновлень у «Параметрах» стане порожнім. Самі оновлення лишаться.' $Theme.Risk 13 '0,8,0,0'
        Add-DialogText $w 'Мережеві налаштування, програми та файли ремонт не чіпає.' $Theme.Muted 13 '0,6,0,0'
    }
    Add-DialogButton $w $(if ($Health.Restart) { 'Закрити' } else { 'Скасувати' }) '' -Cancel
    if (-not $Health.Restart) { Add-DialogButton $w 'Полагодити' 'ok' -Primary }
    [void]$w.ShowDialog()
    return $w.Tag -eq 'ok'
}

# --- сторінка ---
# $Act: що робити, коли людина натисне кнопку (repair, sfc, back, open); аргументи: дія та дані
function Initialize-HelpPage($Window, $Panel, [scriptblock]$Act) {
    $script:HelpAct = $Act; $script:HelpCards = @(); $script:HelpTiles = @{}
    $fix = New-Object Windows.Controls.Primitives.UniformGrid; $fix.Columns = 2; $fix.Margin = '0,0,-8,0'
    foreach ($t in @(
        @{ K = 'repair'; T = 'Ремонт Windows Update'; D = 'Якщо оновлення не завантажуються або не встановлюються. Спершу побачите, що не так.' },
        @{ K = 'sfc';    T = 'Перевірка системних файлів'; D = 'Якщо Windows видає помилки або збоїть. Триває від 10 хвилин, потрібен інтернет.' })) {
        $b = New-Object Windows.Controls.Button
        $b.Style = $Window.FindResource('Tile'); $b.Tag = $t.K
        $in = New-Object Windows.Controls.StackPanel
        $name = New-DialogText $t.T $Theme.Text 14; $name.FontWeight = 'SemiBold'
        $about = New-DialogText $t.D $Theme.Muted 13 '0,4,0,0'
        [void]$in.Children.Add($name); [void]$in.Children.Add($about); $script:HelpTiles[$t.K] = @{ Text = $about; About = $t.D; Busy = $false }
        $b.Content = $in
        [Windows.Automation.AutomationProperties]::SetName($b, "$($t.T). $($t.D)")
        $b.Add_Click({ & $script:HelpAct $this.Tag $null })
        [void]$fix.Children.Add($b)
    }
    [void]$Panel.Children.Add($fix)
    $head = New-DialogText 'Що перестало працювати?' $Theme.Soft 14 '4,12,0,8'; $head.FontWeight = 'SemiBold'
    [void]$Panel.Children.Add($head)
    foreach ($p in $ProblemList) {
        $e = New-Object Windows.Controls.Expander
        $e.Header = $p.T
        $box = New-Object Windows.Controls.StackPanel; $e.Content = $box
        [void]$Panel.Children.Add($e)
        $script:HelpCards += @{ Problem = $p; Card = $e; Box = $box }
    }
}

# $Causes: функція, яка для списку ключів повертає Key, Title, Note, On (зараз діє), Undo (можна повернути)
function Update-HelpPage([scriptblock]$Causes) {
    foreach ($h in $script:HelpCards) {
        $all = @(& $Causes $h.Problem.Keys); $on = @($all | Where-Object { $_.On }); $can = @($on | Where-Object { $_.Undo })
        $h.Card.Tag = if ($on.Count) { "може бути через твіки: $($on.Count)" } else { '' }
        $h.Box.Children.Clear()
        if (-not $on.Count) { [void]$h.Box.Children.Add((New-DialogText 'Жоден твік, який на це впливає, зараз не діє. Причина, найімовірніше, не в ApexTune.' $Theme.Soft 13 '0,0,0,6')) }
        else { [void]$h.Box.Children.Add((New-DialogText 'Це могли спричинити твіки, які зараз діють:' $Theme.Soft 13 '0,0,0,6')) }
        foreach ($c in $on) {
            $row = New-Object Windows.Controls.DockPanel; $row.Margin = '0,4,0,6'
            if ($c.Undo) {
                $b = New-Object Windows.Controls.Button
                $b.Content = 'Повернути'; $b.Tag = [string[]]@($c.Key); $b.Margin = '14,0,0,0'; $b.VerticalAlignment = 'Center'
                [Windows.Automation.AutomationProperties]::SetName($b, "Повернути: $($c.Title)")
                $b.Add_Click({ & $script:HelpAct 'back' $this.Tag })
                [Windows.Controls.DockPanel]::SetDock($b, 'Right'); [void]$row.Children.Add($b)
            }
            $text = New-Object Windows.Controls.StackPanel
            $name = New-DialogText $c.Title $Theme.Text 14
            [void]$text.Children.Add($name)
            if ($c.Note) { [void]$text.Children.Add((New-DialogText $c.Note $Theme.Muted 13 '0,1,0,0')) }
            if (-not $c.Undo) { [void]$text.Children.Add((New-DialogText 'Повернути звідси не можна: дія незворотна або її застосовано не через ApexTune.' $Theme.Warn 13 '0,1,0,0')) }
            [void]$row.Children.Add($text); [void]$h.Box.Children.Add($row)
        }
        [void]$h.Box.Children.Add((New-DialogText $h.Problem.Tip $Theme.Muted 13 '0,4,0,10'))
        $line = New-Object Windows.Controls.WrapPanel
        if ($can.Count -gt 1) {
            $b = New-Object Windows.Controls.Button; $b.Content = "Повернути всі ($($can.Count))"; $b.Tag = [string[]]@($can | ForEach-Object { $_.Key })
            $b.Add_Click({ & $script:HelpAct 'back' $this.Tag }); [void]$line.Children.Add($b)
        }
        if ($h.Problem.Open) {
            $b = New-Object Windows.Controls.Button; $b.Background = 'Transparent'; $b.Tag = $h.Problem.Open
            $b.Content = if ($h.Problem.Open -like 'ms-windows-store*') { 'Відкрити Microsoft Store' } else { 'Відкрити параметри Windows' }
            $b.Add_Click({ & $script:HelpAct 'open' $this.Tag }); [void]$line.Children.Add($b)
        }
        if ($line.Children.Count) { [void]$h.Box.Children.Add($line) }
    }
}
