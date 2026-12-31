# «Очищення диска»: категорії з розміром і галочками, вікно «Очищення диска» Windows і старі файли оновлень.
# Розмір рахує головне вікно, а видаляє фоновий процес. Обоє беруть список файлів з одного місця: $CleanScan.

# On: позначено одразу. Те, за чим людина може шкодувати, спершу не позначене
$CleanList = @(
    @{ K = 'temp';     On = $true;  T = 'Тимчасові файли';            D = 'Лише старші за добу: новіші можуть бути потрібні програмам.' }
    @{ K = 'thumbs';   On = $true;  T = 'Ескізи';                     D = 'Маленькі зображення файлів у Провіднику. Windows створить їх знову.' }
    @{ K = 'reports';  On = $true;  T = 'Звіти про помилки';          D = 'Записи про збої програм, які Windows готувала для Microsoft.' }
    @{ K = 'delivery'; On = $true;  T = 'Кеш для роздачі оновлень';   D = 'Копії оновлень, які Windows тримає для інших ПК.' }
    @{ K = 'update';   On = $false; T = 'Завантажені оновлення';      D = 'Файли Windows Update. Якщо оновлення ще не встановлено, воно завантажиться знову.' }
    @{ K = 'shaders';  On = $false; T = 'Кеш шейдерів';               D = 'Після очищення перший запуск ігор буде довшим.' }
    @{ K = 'dumps';    On = $false; T = 'Знімки пам''яті після збоїв'; D = 'Лишіть, якщо з''ясовуєте причину синього екрана або збою програми.' }
    @{ K = 'bin';      On = $false; T = 'Кошик';                      D = 'Усе, що лежить у Кошику на всіх дисках, зникне назавжди.' }
)

# Кошик Windows: скільки займає й очищення. Розмір структури залежить від розрядності процесу
$BinSource = @'
using System; using System.Runtime.InteropServices;
namespace ApexTune { public static class Bin {
  [DllImport("shell32.dll", CharSet = CharSet.Unicode)] static extern int SHQueryRecycleBinW(string root, IntPtr info);
  [DllImport("shell32.dll", CharSet = CharSet.Unicode)] static extern int SHEmptyRecycleBinW(IntPtr owner, string root, uint flags);
  public static long[] Query() {
    bool wide = IntPtr.Size == 8; IntPtr p = Marshal.AllocHGlobal(24);
    try {
      for (int i = 0; i < 24; i += 4) Marshal.WriteInt32(p, i, 0);
      Marshal.WriteInt32(p, wide ? 24 : 20);
      if (SHQueryRecycleBinW(null, p) != 0) return new long[] { 0, 0 };
      return new long[] { Marshal.ReadInt64(p, wide ? 8 : 4), Marshal.ReadInt64(p, wide ? 16 : 12) };
    } finally { Marshal.FreeHGlobal(p); }
  }
  public static int Empty() { return SHEmptyRecycleBinW(IntPtr.Zero, null, 7); }
}}
'@

# Папки, від яких рахуються всі шляхи. Порожня змінна середовища не повинна перетворитися на корінь диска
function Get-CleanDirs {
    $dirs = @{ Temp = [string]$env:TEMP; Local = [string]$env:LOCALAPPDATA; Low = ''; Data = [string]$env:ProgramData; Win = [string]$env:SystemRoot }
    if ($dirs.Local) { $dirs.Low = Join-Path (Split-Path $dirs.Local) 'LocalLow' }
    foreach ($k in @($dirs.Keys)) { if ($dirs[$k] -notmatch '^[A-Za-z]:\\[^\\]') { $dirs[$k] = '' } }
    # запущено просто з Temp: себе не видаляємо
    if ($Root) { $dirs.Self = [string]$Root }
    return $dirs
}

# Що саме можна видалити: повертає повні шляхи. Працює і в окремому середовищі, тому не кличе функцій програми
$CleanScan = {
    param([hashtable]$Dirs, [string]$Key)
    $wer = 'Microsoft\Windows\WER'
    $places = @(switch ($Key) {
        'temp'     { @('Temp', '', '*', 24), @('Win', 'Temp', '*', 24) }
        'thumbs'   { , @('Local', 'Microsoft\Windows\Explorer', 'thumbcache_*.db', 0) }
        'reports'  { foreach ($p in 'ReportArchive', 'ReportQueue', 'Temp') { , @('Data', "$wer\$p", '*', 0) }; foreach ($p in 'ReportArchive', 'ReportQueue') { , @('Local', "$wer\$p", '*', 0) } }
        'delivery' { , @('Win', 'ServiceProfiles\NetworkService\AppData\Local\Microsoft\Windows\DeliveryOptimization\Cache', '*', 0) }
        'update'   { , @('Win', 'SoftwareDistribution\Download', '*', 0) }
        'dumps'    { @('Win', 'Minidump', '*.dmp', 0), @('Win', '', 'MEMORY.DMP', 0), @('Win', 'LiveKernelReports', '*.dmp', 0), @('Local', 'CrashDumps', '*.dmp', 0) }
        'shaders'  {
            foreach ($p in 'D3DSCache', 'NVIDIA\DXCache', 'NVIDIA\GLCache', 'AMD\DxCache', 'AMD\DxcCache', 'AMD\Dx9Cache', 'AMD\VkCache', 'AMD\GLCache') { , @('Local', $p, '*', 0) }
            foreach ($p in 'NVIDIA\PerDriverVersion\DXCache', 'NVIDIA\PerDriverVersion\GLCache', 'Intel\ShaderCache') { , @('Low', $p, '*', 0) }
        }
    })
    $seen = @{}
    foreach ($place in $places) {
        $base = [string]$Dirs[$place[0]]
        if (-not $base) { continue }
        $folder = if ($place[1]) { [IO.Path]::Combine($base, $place[1]) } else { $base }
        $id = "$($folder.TrimEnd('\'))|$($place[2])".ToLowerInvariant()
        if ($seen[$id] -or -not [IO.Directory]::Exists($folder)) { continue }
        $seen[$id] = $true
        $since = (Get-Date).AddHours(-$place[3])
        foreach ($item in @(Get-ChildItem -LiteralPath $folder -Filter $place[2] -Force -ErrorAction SilentlyContinue)) {
            # ApexTune_*: файли завдання, яке зараз виконується. Посилання на інші місця не чіпаємо
            if ($item.Name -like 'ApexTune_*' -or ($item.Attributes -band [IO.FileAttributes]::ReparsePoint)) { continue }
            if ($Dirs.Self -and ($Dirs.Self + '\').StartsWith($item.FullName + '\', [StringComparison]::OrdinalIgnoreCase)) { continue }
            # у Temp лишаємо все, що створювали чи змінювали за останню добу
            if ($place[3]) {
                if ($item.LastWriteTime -gt $since -or $item.CreationTime -gt $since) { continue }
                if ($item.PSIsContainer) {
                    $fresh = $false
                    try {
                        foreach ($e in $item.EnumerateFileSystemInfos('*', [IO.SearchOption]::AllDirectories)) {
                            if ($e.LastWriteTime -gt $since -or $e.CreationTime -gt $since) { $fresh = $true; break }
                        }
                    } catch { $fresh = $true }
                    if ($fresh) { continue }
                }
            }
            $item.FullName
        }
    }
}

# Розміри всіх категорій, для Start-Background
$CleanMeasure = {
    param($ScanCode, $SizeCode, $BinCode, [hashtable]$Dirs, [string[]]$Keys)
    $scan = [scriptblock]::Create($ScanCode); $size = [scriptblock]::Create($SizeCode)
    foreach ($k in $Keys) {
        $bytes = [long]0
        if ($k -eq 'bin') {
            try { if (-not ('ApexTune.Bin' -as [type])) { Add-Type -TypeDefinition $BinCode }; $bytes = [ApexTune.Bin]::Query()[0] } catch { }
        } else { $paths = @(& $scan $Dirs $k); if ($paths.Count) { $bytes = & $size $paths } }
        [pscustomobject]@{ Key = $k; Size = [long]$bytes }
    }
}

# --- виконання у фоновому процесі ---
function Remove-CleanFiles([string]$Key) {
    $targets = @(& $CleanScan (Get-CleanDirs) $Key)
    if (-not $targets.Count) { $script:StepInfo = 'Немає чого видаляти.'; return }
    $before = Get-FolderSize $targets
    foreach ($t in $targets) { Remove-Item -LiteralPath $t -Recurse -Force -ErrorAction SilentlyContinue }
    $left = Get-FolderSize @($targets | Where-Object { Test-Path -LiteralPath $_ })
    $script:StepInfo = "Звільнено $(Format-Size ([Math]::Max([long]0, [long]($before - $left))))."
    if ($left -gt 1MB) { $script:StepInfo += " Ще $(Format-Size $left) зайняті програмами, які зараз працюють." }
}

# Чи Windows саме щось встановлює або чекає на перезавантаження: тоді її файлів не чіпаємо
function Get-ServicingBusy {
    if (Test-RestartPending) { return 'Пропущено: Windows чекає на перезавантаження, щоб завершити оновлення.' }
    if (Get-Process -Name TiWorker -ErrorAction SilentlyContinue) { return 'Пропущено: Windows зараз встановлює оновлення. Спробуйте пізніше.' }
    return ''
}

$CleanSteps = @{
    update = {
        $busy = Get-ServicingBusy
        if ($busy) { Log "    $busy" 'DarkYellow'; return }
        $run = @(Get-Service -Name 'wuauserv', 'BITS' -ErrorAction SilentlyContinue | Where-Object { [string]$_.Status -eq 'Running' } | ForEach-Object { $_.Name })
        try {
            foreach ($n in $run) { Stop-Service -Name $n -Force -ErrorAction SilentlyContinue -WarningAction SilentlyContinue }
            Remove-CleanFiles 'update'
        } finally { foreach ($n in $run) { Start-Service -Name $n -ErrorAction SilentlyContinue -WarningAction SilentlyContinue } }
    }
    delivery = {
        if (-not (Get-Command Delete-DeliveryOptimizationCache -ErrorAction SilentlyContinue)) { Log '    У цій Windows немає команди для очищення цього кешу.' 'DarkYellow'; return }
        $size = Get-FolderSize @(& $CleanScan (Get-CleanDirs) 'delivery')
        Delete-DeliveryOptimizationCache -Force -ErrorAction Stop | Out-Null
        $left = Get-FolderSize @(& $CleanScan (Get-CleanDirs) 'delivery')
        $script:StepInfo = if ($size) { "Звільнено $(Format-Size ([Math]::Max([long]0, [long]($size - $left))))." } else { 'Немає чого видаляти.' }
    }
    bin = {
        if (-not ('ApexTune.Bin' -as [type])) { Add-Type -TypeDefinition $BinSource }
        $was = [ApexTune.Bin]::Query()
        if (-not $was[1]) { $script:StepInfo = 'Немає чого видаляти.'; return }
        $code = [ApexTune.Bin]::Empty(); $left = [ApexTune.Bin]::Query()
        if ($code -ne 0 -and $left[1]) { throw "Windows не очистила Кошик (код $code)." }
        $script:StepInfo = "Звільнено $(Format-Size ([Math]::Max([long]0, [long]($was[0] - $left[0]))))."
    }
}

function Invoke-Clean([string[]]$Keys) {
    $script:RunDone = $false
    $script:LogPath = Join-Path $LogDir "ApexTune_clean_$(Get-Date -Format 'yyyyMMdd_HHmmss').txt"
    $steps = @($CleanList | Where-Object { $_.K -in $Keys }); $n = 0
    foreach ($s in $steps) {
        if (-not (Wait-JobControl)) { foreach ($rest in $steps[$n..($steps.Count - 1)]) { Add-Result $rest.K $rest.T 'cancel' }; return }
        [Console]::Out.WriteLine("##P|$n|$($steps.Count)|RUN|$($s.T)"); [Console]::Out.Flush()
        Start-Step; Log "> $($s.T)" 'Cyan'
        try { if ($CleanSteps.ContainsKey($s.K)) { & $CleanSteps[$s.K] | Out-Null } else { Remove-CleanFiles $s.K } } catch { Log "    $($_.Exception.Message)" 'Red' }
        if ($script:StepInfo) { Log "    $($script:StepInfo)" 'Green' }
        $null = Complete-Step $s.K $s.T; $n++
        [Console]::Out.WriteLine("##P|$n|$($steps.Count)|DONE|$($s.T)"); [Console]::Out.Flush()
    }
    $script:RunDone = $true
}

# Замінені версії компонентів Windows. Без /ResetBase: з ним установлені оновлення вже не можна було б видалити
# https://learn.microsoft.com/windows-hardware/manufacture/desktop/clean-up-the-winsxs-folder
function Invoke-ComponentCleanup {
    $script:RunDone = $false
    $script:LogPath = Join-Path $LogDir "ApexTune_clean_$(Get-Date -Format 'yyyyMMdd_HHmmss').txt"
    $title = 'Старі файли оновлень Windows'
    [Console]::Out.WriteLine("##P|0|1|RUN|$title"); [Console]::Out.Flush()
    Start-Step; Log "> $title" 'Cyan'
    try {
        $busy = Get-ServicingBusy
        if ($busy) { Log "    $busy" 'DarkYellow' }
        else {
            $free = { (New-Object IO.DriveInfo $env:SystemDrive).AvailableFreeSpace }
            $before = & $free; $tail = @()
            & dism.exe /Online /Cleanup-Image /StartComponentCleanup 2>&1 | ForEach-Object {
                $line = ([string]$_).Trim()
                if ($line -match '(\d{1,3})[.,]\d\s*%') { [Console]::Out.WriteLine("##S|WINSXS|run|$([Math]::Min(100, [int]$Matches[1]))|"); [Console]::Out.Flush() }
                elseif ($line) { $tail = @($tail + $line | Select-Object -Last 4) }
            }
            $code = $LASTEXITCODE
            if ($code -notin 0, 3010) { throw "DISM завершився з кодом $code. $($tail -join ' ')" }
            $won = (& $free) - $before
            $script:StepInfo = if ($won -gt 50MB) { "Звільнено приблизно $(Format-Size $won)." } else { 'Старих файлів майже не було.' }
            if ($code -eq 3010) { $script:StepInfo += ' Щоб завершити, перезавантажте ПК.' }
            Log "    $($script:StepInfo)" 'Green'
        }
    } catch { Log "    $($_.Exception.Message)" 'Red' }
    $null = Complete-Step 'WINSXS' $title
    [Console]::Out.WriteLine("##P|1|1|DONE|$title"); [Console]::Out.Flush()
    $script:RunDone = $true
}

# --- картка в «Обслуговуванні» ---
# $Act: що робити після натискання: clean (ключі), windows, updates, measure
function Initialize-CleanPanel($Window, $Panel, [scriptblock]$Act) {
    $script:CleanAct = $Act; $script:CleanRows = [ordered]@{}
    $text = {
        param($Text, $Color, $Size, $Margin)
        $t = New-Object Windows.Controls.TextBlock
        $t.Text = $Text; $t.Foreground = $Color; $t.FontSize = $Size; $t.Margin = $Margin; $t.TextWrapping = 'Wrap'
        $t
    }
    $newCard = {
        param($Child, $Margin)
        $c = New-Object Windows.Controls.Border
        $c.Background = $Theme.Card; $c.BorderBrush = $Theme.Line; $c.BorderThickness = '1'; $c.CornerRadius = '12'; $c.Padding = '16,12'; $c.Margin = $Margin; $c.Child = $Child
        $c
    }
    $head = & $text 'Очищення диска' $Theme.Soft 14 '4,8,0,8'; $head.FontWeight = 'SemiBold'
    [void]$Panel.Children.Add($head)
    $body = New-Object Windows.Controls.StackPanel
    foreach ($s in $CleanList) {
        $c = New-Object Windows.Controls.CheckBox
        $c.Style = $Window.FindResource('PlainCheck'); $c.IsChecked = $s.On; $c.Uid = $s.K; $c.Margin = '0,4'
        $row = New-Object Windows.Controls.DockPanel
        $size = & $text '…' $Theme.Muted 14 '16,0,0,0'
        $size.VerticalAlignment = 'Center'; $size.TextAlignment = 'Right'; $size.MinWidth = 72
        [Windows.Controls.DockPanel]::SetDock($size, 'Right')
        $info = New-Object Windows.Controls.StackPanel
        [void]$info.Children.Add((& $text $s.T $Theme.Text 14 '0'))
        [void]$info.Children.Add((& $text $s.D $Theme.Muted 13 '0,1,0,0'))
        [void]$row.Children.Add($size); [void]$row.Children.Add($info); $c.Content = $row
        [Windows.Automation.AutomationProperties]::SetName($c, "$($s.T). $($s.D)")
        $c.Add_Checked({ Update-CleanTotal }); $c.Add_Unchecked({ Update-CleanTotal })
        $script:CleanRows[$s.K] = @{ Check = $c; Text = $size; Size = $null }
        [void]$body.Children.Add($c)
    }
    $bar = New-Object Windows.Controls.DockPanel; $bar.Margin = '0,10,0,0'
    $script:CleanBtn = New-Object Windows.Controls.Button
    $script:CleanBtn.Background = $Theme.Accent; $script:CleanBtn.Foreground = $Theme.OnAccent; $script:CleanBtn.FontWeight = 'SemiBold'; $script:CleanBtn.Margin = '0'
    $script:CleanBtn.Add_Click({ & $script:CleanAct 'clean' @($script:CleanRows.Keys | Where-Object { $script:CleanRows[$_].Check.IsChecked }) })
    [Windows.Controls.DockPanel]::SetDock($script:CleanBtn, 'Right')
    $again = New-Object Windows.Controls.Button
    $again.Content = 'Порахувати знову'; $again.Background = 'Transparent'; $again.Margin = '0'; $again.HorizontalAlignment = 'Left'
    $again.Add_Click({ & $script:CleanAct 'measure' $null })
    [void]$bar.Children.Add($script:CleanBtn); [void]$bar.Children.Add($again)
    [void]$body.Children.Add($bar)
    [void]$Panel.Children.Add((& $newCard $body '0,0,0,6'))
    foreach ($t in @(
        @{ K = 'windows'; T = 'Вікно «Очищення диска» Windows'; D = 'Стандартний засіб Windows: показує більше категорій, зокрема попередню версію Windows. Що видалити, вибираєте там самі.'; B = 'Відкрити' },
        @{ K = 'updates'; T = 'Старі файли оновлень'; D = 'Прибирає версії системних файлів, які Windows уже замінила новішими. Триває від кількох хвилин до пів години.'; B = 'Прибрати…' })) {
        $line = New-Object Windows.Controls.DockPanel
        $b = New-Object Windows.Controls.Button; $b.Content = $t.B; $b.Tag = $t.K; $b.Margin = '16,0,0,0'; $b.VerticalAlignment = 'Center'; $b.MinWidth = 104
        [Windows.Automation.AutomationProperties]::SetName($b, "$($t.B) $($t.T)")
        $b.Add_Click({ & $script:CleanAct $this.Tag $null })
        [Windows.Controls.DockPanel]::SetDock($b, 'Right')
        $info = New-Object Windows.Controls.StackPanel
        [void]$info.Children.Add((& $text $t.T $Theme.Text 14 '0')); [void]$info.Children.Add((& $text $t.D $Theme.Muted 13 '0,2,0,0'))
        [void]$line.Children.Add($b); [void]$line.Children.Add($info)
        [void]$Panel.Children.Add((& $newCard $line '0,0,0,6'))
    }
    Update-CleanTotal
}

# Скільки звільнить кнопка внизу картки
function Update-CleanTotal {
    if (-not $script:CleanBtn) { return }
    $on = @($script:CleanRows.Values | Where-Object { $_.Check.IsChecked }); $known = @($script:CleanRows.Values | Where-Object { $null -ne $_.Size }).Count
    $sum = [long]0; foreach ($r in $on) { $sum += [long]$r.Size }
    $script:CleanBtn.IsEnabled = $on.Count -and $known -and $sum
    $script:CleanBtn.Content = if ($known) { "Очистити вибране ($(Format-Size $sum))" } else { 'Рахую…' }
}

function Update-CleanSizes($Result) {
    foreach ($r in $Result) {
        $row = $script:CleanRows[[string]$r.Key]
        if (-not $row) { continue }
        $row.Size = [long]$r.Size
        $row.Text.Text = if ($r.Size) { Format-Size $r.Size } else { 'порожньо' }
        $row.Text.Foreground = if ($r.Size) { $Theme.AccentText } else { $Theme.Faint }
    }
    Update-CleanTotal
}
