# Вікно прогресу та фоновий процес, який виконує дії
function Invoke-Job([string]$File) {
    $job = Import-Clixml -LiteralPath $File
    $script:Ctl = $File
    # смуги прогресу командлетів засмічують stderr прихованого процесу
    $global:ProgressPreference = 'SilentlyContinue'
    # Процес прихований, тому власних вікон не показує: їх не видно, і завдання
    # зависало б на невидимому запиті. Усі запитання показує головне вікно ApexTune,
    # а відповідь повертається файлом поруч із файлом завдання.
    function Show-Msg {
        param([string]$Text, [string]$Title = 'ApexTune', [string]$Buttons = 'OK', [string]$Icon = 'Information')
        $refuse = if ($Buttons -eq 'OK') { 'OK' } else { 'No' }
        if (Test-Path -LiteralPath "$File.cancel") { return $refuse }
        $id = [guid]::NewGuid().ToString('N')
        $response = "$File.$id.response"
        $json = @{ Text = $Text; Title = $Title; Buttons = $Buttons; Icon = $Icon } | ConvertTo-Json -Compress
        $data = [Convert]::ToBase64String([Text.Encoding]::UTF8.GetBytes($json))
        [Console]::Out.WriteLine("##Q|ASK|$id|$data"); [Console]::Out.Flush()
        while (-not (Test-Path -LiteralPath $response)) {
            if (Test-Path -LiteralPath "$File.cancel") { return $refuse }
            # головне вікно закрилося аварійно: відповіді вже не буде
            if ($job.GuiPid -and -not (Get-Process -Id $job.GuiPid -ErrorAction SilentlyContinue)) { return $refuse }
            Start-Sleep -Milliseconds 200
        }
        $answer = ([string](Get-Content -LiteralPath $response -Raw -ErrorAction SilentlyContinue)).Trim()
        Remove-Item -LiteralPath $response -Force -ErrorAction SilentlyContinue
        if ($answer) { return $answer }
        return $refuse
    }
    function Ask-YN([string]$Text) { (Show-Msg $Text 'ApexTune' 'YesNo' 'Question') -eq 'Yes' }
    # консолі немає, тому текстовий запит тут завис би назавжди
    function Read-Host([string]$Prompt) { throw "Фонове завдання не може поставити текстовий запит: $Prompt" }
    function Clear-Host { }
    switch ($job.Action) {
        'setup'     { Invoke-Setup ([string[]]$job.Setup) }
        'install'   { Install-Apps ([string[]]$job.Install) }
        'update'    { Install-Apps ([string[]]$job.Install) -Update }
        'updateall' { Update-AllApps }
        'appstatus' {
            Get-AppStatus | ConvertTo-Json -Depth 4 | Set-Content -LiteralPath "$File.json" -Encoding UTF8
        }
        'uninstall' {
            if (-not (Wait-JobControl)) { return }
            $label = "Видалення: $($job.Uninstall.DisplayName)"
            [Console]::Out.WriteLine("##P|0|1|RUN|$label"); [Console]::Out.Flush()
            Uninstall-App $job.Uninstall
            [Console]::Out.WriteLine("##P|1|1|DONE|$label"); [Console]::Out.Flush()
        }
        'restore'   { Invoke-Restore $job.Backup }
        'revert'    { Invoke-Revert ([string[]]$job.Revert) }
        'apply' {
            $script:GuiSel = @($job.Sel | Where-Object { $_ })
            $script:AppsPick = @($job.Apps | Where-Object { $_ })
            $script:IsRetry = [bool]$job.Retry
            if ($job.Revert) { Invoke-Revert ([string[]]$job.Revert) }
            if ($script:GuiSel) { Invoke-Optimize }
        }
    }
    if ($script:Results) {
        $json = ConvertTo-Json -InputObject @($script:Results) -Compress
        [Console]::Out.WriteLine("##R|$([Convert]::ToBase64String([Text.Encoding]::UTF8.GetBytes($json)))"); [Console]::Out.Flush()
    }
}

function Show-Progress($Job) {
    $file = Join-Path $env:TEMP "ApexTune_job_$PID.xml"
    $out = "$file.log"
    Remove-Item "$file*" -Force -ErrorAction SilentlyContinue
    $Job | Export-Clixml -LiteralPath $file
    [xml]$x = @'
<Window xmlns="http://schemas.microsoft.com/winfx/2006/xaml/presentation" xmlns:x="http://schemas.microsoft.com/winfx/2006/xaml"
        Title="ApexTune: виконання" Width="820" Height="560" WindowStartupLocation="CenterScreen" Background="#000000" Foreground="#ECEEF1">
  <Window.Resources>
    <Style TargetType="Button">
      <Setter Property="Foreground" Value="#ECEEF1"/><Setter Property="Background" Value="#292929"/>
      <Setter Property="BorderThickness" Value="0"/><Setter Property="Padding" Value="18,8"/>
      <Setter Property="FontWeight" Value="SemiBold"/><Setter Property="Cursor" Value="Hand"/>
    </Style>
  </Window.Resources>
  <DockPanel Margin="18">
    <Border DockPanel.Dock="Top" Background="#080808" BorderBrush="#292929" BorderThickness="1" CornerRadius="14" Padding="16" Margin="0,0,0,14">
      <Grid>
        <Grid.ColumnDefinitions><ColumnDefinition Width="Auto"/><ColumnDefinition Width="*"/><ColumnDefinition Width="Auto"/></Grid.ColumnDefinitions>
        <Border Width="42" Height="42" CornerRadius="12" Background="#141414" VerticalAlignment="Center">
          <TextBlock Text="A" FontSize="25" FontWeight="Bold" Foreground="#8BE8BD" HorizontalAlignment="Center" VerticalAlignment="Center"/>
        </Border>
        <StackPanel Grid.Column="1" Margin="13,0,0,0" VerticalAlignment="Center">
          <TextBlock Text="ApexTune" FontSize="19" FontWeight="Bold"/>
          <TextBlock Text="Центр виконання завдань" Foreground="#9BA3AE" FontSize="12"/>
        </StackPanel>
        <TextBlock x:Name="Percent" Grid.Column="2" Text="0%" FontSize="24" FontWeight="Bold" Foreground="#8BE8BD" VerticalAlignment="Center"/>
      </Grid>
    </Border>
    <TextBlock x:Name="Step" DockPanel.Dock="Top" FontSize="15" Text="Перевіряю стан системи..."/>
    <ProgressBar x:Name="Bar" DockPanel.Dock="Top" Height="12" Margin="0,12,0,14" IsIndeterminate="True" Foreground="#4CC28A" Background="#292929"/>
    <StackPanel DockPanel.Dock="Bottom" Orientation="Horizontal" HorizontalAlignment="Right" Margin="0,12,0,0">
      <Button x:Name="Pause" Content="Призупинити"/>
      <Button x:Name="Stop" Content="Скасувати" Margin="8,0,0,0" Background="#7A3338"/>
    </StackPanel>
    <Border Background="#000000" BorderBrush="#292929" BorderThickness="1" CornerRadius="10" Padding="10">
      <TextBox x:Name="Out" IsReadOnly="True" Background="Transparent" BorderThickness="0" Foreground="#B9C8D9" FontFamily="Consolas" FontSize="12" TextWrapping="Wrap" VerticalScrollBarVisibility="Auto"/>
    </Border>
  </DockPanel>
</Window>
'@
    $w = [Windows.Markup.XamlReader]::Load((New-Object Xml.XmlNodeReader $x))
    $u = @{}; foreach ($n in 'Step', 'Bar', 'Percent', 'Pause', 'Stop', 'Out') { $u[$n] = $w.FindName($n) }
    if ($Job.Action -ne 'apply') { $u.Pause.IsEnabled = $false; $u.Stop.IsEnabled = $false }
    $proc = Start-Process powershell.exe -NoNewWindow -PassThru -RedirectStandardOutput $out -RedirectStandardError "$file.err" -ArgumentList "-NoProfile -ExecutionPolicy Bypass -File `"$(Join-Path $Root 'ApexTune.ps1')`" -JobFile `"$file`""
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
