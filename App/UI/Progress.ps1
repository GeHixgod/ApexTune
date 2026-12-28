# Вікно прогресу та фоновий процес, який виконує дії
function Invoke-Job([string]$File) {
    $job = Import-Clixml -LiteralPath $File
    $script:Ctl = $File
    # смуги прогресу командлетів засмічують stderr прихованого процесу
    $global:ProgressPreference = 'SilentlyContinue'
    Add-Type -AssemblyName PresentationFramework, Microsoft.VisualBasic
    # консоль прихована, тому всі запитання показуємо вікнами
    # невидиме вікно поверх усіх: без власника запит із прихованого процесу не видно
    function New-TopOwner {
        $o = New-Object Windows.Window -Property @{ Width = 1; Height = 1; Left = -10000; Top = -10000; WindowStyle = 'None'; ShowInTaskbar = $false; Topmost = $true }
        $o.Show(); [void]$o.Activate()
        return $o
    }
    function Show-Top([string]$Text, [string]$Buttons = 'OK') {
        $o = New-TopOwner
        try { [Windows.MessageBox]::Show($o, $Text, 'WinGeHi', $Buttons, 'Question') } finally { $o.Close() }
    }
    function Read-Host([string]$Prompt) {
        if ($Prompt -match 'атисніть|Press') { [void](Show-Top $Prompt); return '' }
        $null = (New-TopOwner).Close()
        if ($Prompt -match 'Ваш вибір') { return [Microsoft.VisualBasic.Interaction]::InputBox("$Prompt (номер зі списку у вікні прогресу)", 'WinGeHi') }
        $a = [Microsoft.VisualBasic.Interaction]::InputBox($Prompt, 'WinGeHi', '1')
        if (-not $a) { throw 'Скасовано користувачем' }
        return $a
    }
    function Ask-YN([string]$Text) { (Show-Top $Text 'YesNo') -eq 'Yes' }
    function Clear-Host { }
    switch ($job.Action) {
        'setup'     { Invoke-Setup ([string[]]$job.Setup) }
        'install'   { Install-Apps ([string[]]$job.Install) }
        'uninstall' {
            if (-not (Wait-JobControl)) { return }
            $label = "Видалення: $($job.Uninstall.DisplayName)"
            [Console]::Out.WriteLine("##P|0|1|RUN|$label"); [Console]::Out.Flush()
            Uninstall-App $job.Uninstall
            [Console]::Out.WriteLine("##P|1|1|DONE|$label"); [Console]::Out.Flush()
        }
        'restore'   { Invoke-Restore $job.Backup }
        'apply' {
            $script:GuiSel = @($job.Sel | Where-Object { $_ })
            if ($job.Revert) { Invoke-Revert ([string[]]$job.Revert) }
            if ($script:GuiSel) { Invoke-Optimize }
        }
    }
}

function Show-Progress($Job) {
    $file = Join-Path $env:TEMP "WinGeHi_job_$PID.xml"
    $out = "$file.log"
    Remove-Item "$file*" -Force -ErrorAction SilentlyContinue
    $Job | Export-Clixml -LiteralPath $file
    [xml]$x = @'
<Window xmlns="http://schemas.microsoft.com/winfx/2006/xaml/presentation" xmlns:x="http://schemas.microsoft.com/winfx/2006/xaml"
        Title="WinGeHi: виконання" Width="820" Height="560" WindowStartupLocation="CenterScreen" Background="#0E1014" Foreground="#ECEEF2">
  <Window.Resources>
    <Style TargetType="Button">
      <Setter Property="Foreground" Value="#F1F5F9"/><Setter Property="Background" Value="#252D3A"/>
      <Setter Property="BorderThickness" Value="0"/><Setter Property="Padding" Value="18,8"/>
      <Setter Property="FontWeight" Value="SemiBold"/><Setter Property="Cursor" Value="Hand"/>
    </Style>
  </Window.Resources>
  <DockPanel Margin="18">
    <Border DockPanel.Dock="Top" Background="#171C25" BorderBrush="#293241" BorderThickness="1" CornerRadius="14" Padding="16" Margin="0,0,0,14">
      <Grid>
        <Grid.ColumnDefinitions><ColumnDefinition Width="Auto"/><ColumnDefinition Width="*"/><ColumnDefinition Width="Auto"/></Grid.ColumnDefinitions>
        <Border Width="42" Height="42" CornerRadius="12" Background="#1D5737" VerticalAlignment="Center">
          <TextBlock Text="W" FontSize="25" FontWeight="Bold" Foreground="#8BE0A8" HorizontalAlignment="Center" VerticalAlignment="Center"/>
        </Border>
        <StackPanel Grid.Column="1" Margin="13,0,0,0" VerticalAlignment="Center">
          <TextBlock Text="WinGeHi" FontSize="19" FontWeight="Bold"/>
          <TextBlock Text="Центр виконання завдань" Foreground="#8793A5" FontSize="12"/>
        </StackPanel>
        <TextBlock x:Name="Percent" Grid.Column="2" Text="0%" FontSize="24" FontWeight="Bold" Foreground="#65D995" VerticalAlignment="Center"/>
      </Grid>
    </Border>
    <TextBlock x:Name="Step" DockPanel.Dock="Top" FontSize="15" Text="Перевіряю стан системи..."/>
    <ProgressBar x:Name="Bar" DockPanel.Dock="Top" Height="12" Margin="0,12,0,14" IsIndeterminate="True" Foreground="#36B875" Background="#252D3A"/>
    <StackPanel DockPanel.Dock="Bottom" Orientation="Horizontal" HorizontalAlignment="Right" Margin="0,12,0,0">
      <Button x:Name="Pause" Content="Призупинити"/>
      <Button x:Name="Stop" Content="Скасувати" Margin="8,0,0,0" Background="#713B43"/>
    </StackPanel>
    <Border Background="#090C11" BorderBrush="#293241" BorderThickness="1" CornerRadius="10" Padding="10">
      <TextBox x:Name="Out" IsReadOnly="True" Background="Transparent" BorderThickness="0" Foreground="#B9C8D9" FontFamily="Consolas" FontSize="12" TextWrapping="Wrap" VerticalScrollBarVisibility="Auto"/>
    </Border>
  </DockPanel>
</Window>
'@
    $w = [Windows.Markup.XamlReader]::Load((New-Object Xml.XmlNodeReader $x))
    $u = @{}; foreach ($n in 'Step', 'Bar', 'Percent', 'Pause', 'Stop', 'Out') { $u[$n] = $w.FindName($n) }
    if ($Job.Action -ne 'apply') { $u.Pause.IsEnabled = $false; $u.Stop.IsEnabled = $false }
    $proc = Start-Process powershell.exe -NoNewWindow -PassThru -RedirectStandardOutput $out -RedirectStandardError "$file.err" -ArgumentList "-NoProfile -ExecutionPolicy Bypass -File `"$(Join-Path $Root 'WinGeHi_uk.ps1')`" -JobFile `"$file`""
    $st = @{ Pos = 0; Rest = ''; Done = $false }
    $read = {
        if (-not (Test-Path -LiteralPath $out)) { return }
        $fs = [IO.File]::Open($out, 'Open', 'Read', 'ReadWrite')
        try {
            [void]$fs.Seek($st.Pos, 'Begin')
            $sr = New-Object IO.StreamReader($fs, [Text.Encoding]::UTF8)
            $text = $st.Rest + $sr.ReadToEnd().Replace("`0", '')
            $st.Pos = $fs.Position
        } finally { $fs.Close() }
        $lines = $text -split "`n"
        $st.Rest = $lines[-1]
        for ($i = 0; $i -lt $lines.Count - 1; $i++) {
            $l = $lines[$i].TrimEnd()
            if ($l -match '^##P\|(\d+)\|(\d+)\|(.*)$') {
                $u.Bar.IsIndeterminate = $false; $u.Bar.Maximum = [int]$Matches[2]; $u.Bar.Value = [int]$Matches[1]
                $pct = if ([int]$Matches[2] -gt 0) { [Math]::Min(100, [int][Math]::Floor(100 * [int]$Matches[1] / [int]$Matches[2])) } else { 0 }
                $u.Percent.Text = "$pct%"
                $u.Step.Text = "Виконано $($Matches[1]) з $($Matches[2]): $($Matches[3])"
            } elseif ($l) { $u.Out.AppendText("$l`r`n"); $u.Out.ScrollToEnd() }
        }
    }
    $timer = New-Object Windows.Threading.DispatcherTimer
    $timer.Interval = [TimeSpan]::FromMilliseconds(300)
    $timer.Add_Tick({
        $ended = $proc.HasExited
        & $read
        if (-not $ended) { return }
        $timer.Stop(); $st.Done = $true
        $err = Get-Content "$file.err" -Raw -ErrorAction SilentlyContinue
        if ($err) { $u.Out.AppendText("`r`nПОМИЛКИ:`r`n$err") }
        $u.Bar.IsIndeterminate = $false; if ($u.Bar.Value -eq 0) { $u.Bar.Value = $u.Bar.Maximum }; $u.Percent.Text = '100%'
        $u.Step.Text = if ($err) { 'Завершено з помилками' } else { 'Завершено. Деякі зміни діють після перезавантаження.' }
        $u.Pause.IsEnabled = $false; $u.Stop.IsEnabled = $true; $u.Stop.Content = 'Закрити'
    })
    $u.Pause.Add_Click({
        if (Test-Path "$file.pause") { Remove-Item "$file.pause"; $this.Content = 'Призупинити' }
        else { $null = New-Item "$file.pause" -ItemType File; $this.Content = 'Продовжити' }
    })
    $u.Stop.Add_Click({
        if ($st.Done) { $w.Close(); return }
        $null = New-Item "$file.cancel" -ItemType File -Force
        $this.IsEnabled = $false; $this.Content = 'Зупиняю після поточного кроку...'
    })
    $w.Add_Closing({ if (-not $st.Done) { $_.Cancel = $true } })
    $timer.Start()
    [void]$w.ShowDialog()
    Remove-Item "$file*" -Force -ErrorAction SilentlyContinue
}
