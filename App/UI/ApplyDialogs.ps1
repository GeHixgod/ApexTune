# Вікна навколо «Застосувати»: вибір вбудованих програм, перегляд змін і підсумок

function New-AppDialog([string]$Title, [string]$Intro, [int]$Width = 720) {
    Add-Type -AssemblyName PresentationFramework
    [xml]$x = @'
<Window xmlns="http://schemas.microsoft.com/winfx/2006/xaml/presentation" xmlns:x="http://schemas.microsoft.com/winfx/2006/xaml"
        WindowStyle="None" AllowsTransparency="True" Background="Transparent" ShowInTaskbar="False"
        SizeToContent="Height" WindowStartupLocation="CenterOwner" FontFamily="Segoe UI" Foreground="#ECEEF1">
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
      <TextBlock x:Name="Head" FontSize="17" FontWeight="SemiBold" Margin="0,0,0,8"/>
      <TextBlock x:Name="Intro" TextWrapping="Wrap" FontSize="13.5" Foreground="#B9C0CA" Margin="0,0,0,12"/>
      <Border Background="#0B0B0B" BorderBrush="#292929" BorderThickness="1" CornerRadius="8" Padding="14,10">
        <ScrollViewer x:Name="Scroll" MaxHeight="420" VerticalScrollBarVisibility="Auto"><StackPanel x:Name="Body"/></ScrollViewer>
      </Border>
      <StackPanel x:Name="Row" Orientation="Horizontal" HorizontalAlignment="Right" Margin="0,18,0,0"/>
    </StackPanel>
  </Border>
</Window>
'@
    $w = [Windows.Markup.XamlReader]::Load((New-Object System.Xml.XmlNodeReader $x))
    $w.Title = $Title; $w.Width = $Width
    $w.FindName('Head').Text = $Title
    $w.FindName('Intro').Text = $Intro
    # на малих екранах список коротший, щоб кнопки лишалися видимими
    $w.FindName('Scroll').MaxHeight = [Math]::Max(160, [Math]::Min(420, [Windows.SystemParameters]::WorkArea.Height - 300))
    if ($global:ApexTuneMainWindow -and $global:ApexTuneMainWindow.IsVisible) { $w.Owner = $global:ApexTuneMainWindow }
    else { $w.WindowStartupLocation = 'CenterScreen' }
    $w.Add_MouseLeftButtonDown({ try { $this.DragMove() } catch { } })
    return $w
}

function Add-DialogText($Window, [string]$Text, [string]$Color = '#ECEEF1', [double]$Size = 13, [string]$Margin = '0,0,0,2', [switch]$Bold, [switch]$Mono) {
    $t = New-Object Windows.Controls.TextBlock
    $t.Text = $Text; $t.TextWrapping = 'Wrap'; $t.FontSize = $Size; $t.Margin = $Margin
    $t.Foreground = (New-Object Windows.Media.BrushConverter).ConvertFromString($Color)
    if ($Bold) { $t.FontWeight = 'SemiBold' }
    if ($Mono) { $t.FontFamily = New-Object Windows.Media.FontFamily('Consolas') }
    [void]$Window.FindName('Body').Children.Add($t)
}

function Add-DialogButton($Window, [string]$Text, [string]$Result, [switch]$Primary, [switch]$Cancel) {
    $b = New-Object Windows.Controls.Button
    $b.Content = $Text; $b.Tag = $Result
    if ($Primary) {
        $brush = New-Object Windows.Media.BrushConverter
        $b.IsDefault = $true; $b.Background = $brush.ConvertFromString('#4CC28A'); $b.Foreground = $brush.ConvertFromString('#FFFFFF')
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
        $c.Content = "$($BundledApps[$n])  ($n)"; $c.Uid = $n; $c.IsChecked = ($n -notin $keep)
        $c.Foreground = $w.Foreground; $c.FontSize = 13.5; $c.Margin = '0,4,0,4'
        [void]$w.FindName('Body').Children.Add($c)
        $checks += $c
    }
    foreach ($pair in @('Усі', $true), @('Жодної', $false)) {
        $b = New-Object Windows.Controls.Button
        $b.Content = $pair[0]; $b.Tag = @{ Checks = $checks; Value = $pair[1] }
        $b.Add_Click({ foreach ($c in $this.Tag.Checks) { $c.IsChecked = $this.Tag.Value } })
        [void]$w.FindName('Row').Children.Add($b)
    }
    Add-DialogButton $w 'Далі' 'ok' -Primary
    Add-DialogButton $w 'Скасувати' '' -Cancel
    [void]$w.ShowDialog()
    if ($w.Tag -ne 'ok') { return $null }
    @($checks | Where-Object { -not $_.IsChecked } | ForEach-Object { $_.Uid }) | Set-Content -LiteralPath $keepPath -Encoding UTF8
    return , @($checks | Where-Object { $_.IsChecked } | ForEach-Object { $_.Uid })
}

# Список змін перед застосуванням. $Plan: об'єкти з Title, Lines, Undo
function Show-ChangePlan([string]$Intro, $Plan) {
    $w = New-AppDialog 'Що зміниться' $Intro 780
    foreach ($p in $Plan) {
        Add-DialogText $w "$(if ($p.Undo) { '↶ Відкат: ' })$($p.Title)" $(if ($p.Undo) { '#F0C674' } else { '#8BE8BD' }) 13.5 '0,8,0,3' -Bold
        foreach ($l in $p.Lines) { Add-DialogText $w $l '#B9C0CA' 12 '12,0,0,2' -Mono }
    }
    Add-DialogButton $w 'Застосувати' 'ok' -Primary
    Add-DialogButton $w 'Скасувати' '' -Cancel
    [void]$w.ShowDialog()
    return ($w.Tag -eq 'ok')
}

# Підсумок завдання. Повертає $true, якщо треба повторити невдалі кроки
function Show-Summary($Results, [int]$RetryCount, [bool]$Cancelled) {
    $groups = @(
        @{ S = 'fail';   T = 'Не вдалося';               C = '#F07878' },
        @{ S = 'warn';   T = 'Виконано із зауваженнями'; C = '#E5B567' },
        @{ S = 'cancel'; T = 'Не виконано: скасовано';   C = '#E5B567' },
        @{ S = 'ok';     T = 'Виконано';                 C = '#8BE8BD' },
        @{ S = 'skip';   T = 'Пропущено: уже застосовано'; C = '#9BA3AE' }
    )
    $counts = foreach ($g in $groups) { $n = @($Results | Where-Object { $_.State -eq $g.S }).Count; if ($n) { "$($g.T.ToLower()): $n" } }
    $w = New-AppDialog $(if ($Cancelled) { 'Роботу скасовано' } else { 'Підсумок' }) (($counts -join '  ·  ') + '. Деякі зміни діють лише після перезавантаження.')
    foreach ($g in $groups) {
        $rows = @($Results | Where-Object { $_.State -eq $g.S })
        if (-not $rows.Count) { continue }
        Add-DialogText $w "$($g.T) ($($rows.Count))" $g.C 14 '0,8,0,4' -Bold
        foreach ($r in $rows) {
            Add-DialogText $w $r.Title '#ECEEF1' 13 '12,0,0,2'
            if ($r.Note) { Add-DialogText $w $r.Note '#9BA3AE' 12 '24,0,0,4' }
        }
    }
    if ($RetryCount) { Add-DialogButton $w "Повторити невдалі ($RetryCount)" 'retry' -Primary }
    Add-DialogButton $w 'Закрити' '' -Cancel
    [void]$w.ShowDialog()
    return ($w.Tag -eq 'retry')
}
