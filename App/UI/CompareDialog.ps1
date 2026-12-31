# Вікно «Було / стало». $C: відповідь Get-Comparison, $Restart: чи ще потрібне перезавантаження. Повертає 'reset', якщо людина починає порівняння заново
function Show-Comparison($C, [bool]$Restart) {
    $w = New-AppDialog 'Було / стало' 'Як змінився ПК від першого застосування твіків. ApexTune нічого не оцінює: це справжні заміри.' 640
    $grid = New-Object Windows.Controls.Grid
    foreach ($size in 2.4, 1, 1, 1.1) { $col = New-Object Windows.Controls.ColumnDefinition; $col.Width = New-Object Windows.GridLength($size, [Windows.GridUnitType]::Star); $grid.ColumnDefinitions.Add($col) }
    $put = {
        param([string]$Text, [string]$Color, [double]$Size, [int]$Row, [int]$Col, [string]$Margin = '0,10,10,0', [bool]$Bold)
        while ($grid.RowDefinitions.Count -le $Row) { $r = New-Object Windows.Controls.RowDefinition; $r.Height = 'Auto'; $grid.RowDefinitions.Add($r) }
        $t = New-DialogText $Text $Color $Size $Margin
        if ($Bold) { $t.FontWeight = 'SemiBold' }
        [Windows.Controls.Grid]::SetRow($t, $Row); [Windows.Controls.Grid]::SetColumn($t, $Col); [void]$grid.Children.Add($t)
        $t
    }
    $n = 1; foreach ($head in 'Було', 'Стало', 'Різниця') { $null = & $put $head $Theme.Faint 13 0 $n '0,0,10,0'; $n++ }
    $have = $C.Base -and $C.Changed
    $rows = @(
        @{ T = 'Час запуску Windows'; Was = $C.BootWas; Now = $C.BootNow; Least = 1000; F = { param($v) Format-Seconds $v }
           D = $(if ($null -ne $C.BootWas -and $null -ne $C.BootNow) { "Середнє значення: запусків до змін $($C.BootWasN), після $($C.BootNowN)." } elseif (-not $C.Logged) { 'Windows не вела журналу запусків на цьому ПК.' } elseif ($null -eq $C.BootWas) { 'У журналі Windows немає запусків до першої зміни.' } elseif ($C.Changed) { 'Запусків після останньої зміни ще не було. Windows записує їх за кілька хвилин після входу.' } else { 'З''явиться після твіків і перезавантаження.' }) }
        @{ T = 'Зайнята пам''ять'; Was = $(if ($C.Base) { $C.Base.Ram }); Now = $(if ($have -or -not $C.Base) { $C.Now.Ram }); Least = 200MB; F = { param($v) Format-Size $v }; D = 'Разом з усіма відкритими програмами, крім самого ApexTune.' }
        @{ T = 'Процеси'; Was = $(if ($C.Base) { $C.Base.Procs }); Now = $(if ($have -or -not $C.Base) { $C.Now.Procs }); Least = 4; F = { param($v) "$([int]$v)" }; D = 'Скільки програм і служб працює одночасно.' }
    )
    $n = 1
    foreach ($r in $rows) {
        $null = & $put $r.T $Theme.Text 14 $n 0 '0,12,10,0' $true
        $null = & $put $(if ($null -ne $r.Was) { & $r.F $r.Was } else { '—' }) $Theme.Soft 16 $n 1
        $null = & $put $(if ($null -ne $r.Now) { & $r.F $r.Now } else { '—' }) $Theme.Text 16 $n 2 '0,10,10,0' $true
        if ($null -ne $r.Was -and $null -ne $r.Now) {
            if (Test-RealGap $r.Was $r.Now $r.Least) { $less = $r.Now -lt $r.Was; $null = & $put "$(if ($less) { '−' } else { '+' })$(& $r.F ([Math]::Abs($r.Now - $r.Was)))" $(if ($less) { $Theme.AccentText } else { $Theme.Warn }) 16 $n 3 '0,10,0,0' $true }
            else { $null = & $put 'майже так само' $Theme.Muted 13 $n 3 '0,13,0,0' }
        }
        $d = & $put $r.D $Theme.Muted 12 ($n + 1) 0 '0,1,0,0'; [Windows.Controls.Grid]::SetColumnSpan($d, 4)
        $n += 2
    }
    [void]$w.FindName('Body').Children.Add($grid)
    $ago = { param([int]$Sec) if ($Sec -lt 3600) { "$([Math]::Max(1, [int][Math]::Floor($Sec / 60))) хв" } else { "$([int][Math]::Floor($Sec / 3600)) год $([int][Math]::Floor($Sec % 3600 / 60)) хв" } }
    $notes = @()
    if (-not $C.Base) { $notes += 'Пам''ять і процеси ApexTune запам''ятає сам перед наступним застосуванням твіків. Можна й зараз: натисніть «Запам''ятати зараз».' }
    elseif (-not $C.Changed) { $notes += "Стан «Було» запам'ятовано $($C.Base.Time.ToString('dd.MM.yyyy HH:mm')). «Стало» з'явиться після твіків." }
    else {
        if ($Restart) { $notes += 'Частина змін ще чекає на перезавантаження. Порівнюйте після нього.' }
        $a = $C.Base.Up; $b = $C.Now.Up
        if ($a -ge 0 -and $b -ge 0) {
            $text = "Заміри «Було» зроблено $($C.Base.Time.ToString('dd.MM.yyyy HH:mm')), через $(& $ago $a) після входу у Windows, «Стало» зараз, через $(& $ago $b)."
            # одразу після входу програм запущено менше, ніж за кілька годин роботи
            if ([Math]::Abs($a - $b) -gt 1800 -or ([Math]::Min($a, $b) -lt 300 -and [Math]::Abs($a - $b) -gt 120)) { $text += ' Умови різні. Щоб порівняння було чесним, відкрийте це вікно приблизно через той самий час після входу.' }
            $notes += $text
        }
        $notes += 'Невелика різниця в пам''яті та процесах залежить від відкритих програм і нічого не означає.'
    }
    $gap = '0,16,0,0'; foreach ($t in $notes) { Add-DialogText $w $t $Theme.Muted 13 $gap; $gap = '0,6,0,0' }
    Add-DialogButton $w $(if ($C.Base) { 'Почати порівняння заново' } else { 'Запам''ятати зараз' }) 'reset'
    Add-DialogButton $w 'Закрити' '' -Primary
    @($w.FindName('Row').Children)[-1].IsCancel = $true
    [void]$w.ShowDialog()
    return [string]$w.Tag
}
