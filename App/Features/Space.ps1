# Що займає місце на диску. Лише перегляд: звідси нічого не видаляється.
$SpaceSource = @'
using System; using System.Collections.Generic; using System.IO; using System.Runtime.InteropServices;
namespace ApexTune {
  public sealed class SpaceItem { public string Name; public string Path; public long Size; public long OwnFiles; public SpaceItem Parent; public List<SpaceItem> Items = new List<SpaceItem>(); }
  public sealed class Space {
    [StructLayout(LayoutKind.Sequential, Pack = 4, CharSet = CharSet.Unicode)] struct Data {
      public uint Attributes; public long Created; public long Accessed; public long Written; public uint SizeHigh; public uint SizeLow; public uint Tag; public uint Reserved;
      [MarshalAs(UnmanagedType.ByValTStr, SizeConst = 260)] public string Name; [MarshalAs(UnmanagedType.ByValTStr, SizeConst = 14)] public string Short; }
    [DllImport("kernel32.dll", CharSet = CharSet.Unicode, SetLastError = true)] static extern IntPtr FindFirstFileExW(string name, int level, out Data data, int op, IntPtr filter, int flags);
    [DllImport("kernel32.dll", CharSet = CharSet.Unicode)] static extern bool FindNextFileW(IntPtr h, out Data data);
    [DllImport("kernel32.dll")] static extern bool FindClose(IntPtr h);
    public volatile bool Cancel; public volatile int Files; public volatile int Denied; public volatile string Now = "";
    public SpaceItem Root; public List<SpaceItem> Big = new List<SpaceItem>(); long least;
    const long Small = 1048576;
    public void Scan(string path) {
      Root = new SpaceItem { Name = path, Path = path };
      Walk(Root, @"\\?\" + path.TrimEnd('\\'), 0);
      Big.Sort(delegate(SpaceItem a, SpaceItem b) { return b.Size.CompareTo(a.Size); });
    }
    void Walk(SpaceItem dir, string full, int depth) {
      if (Cancel) return;
      if (depth < 4) Now = dir.Path;
      Data d; IntPtr h = FindFirstFileExW(full + @"\*", 1, out d, 0, IntPtr.Zero, 2);
      if (h == new IntPtr(-1)) { Denied++; return; }
      try {
        do {
          if (d.Name == "." || d.Name == "..") continue;
          if ((d.Attributes & 0x10) != 0) {
            // посилання на інші місця рахувати не можна: вийшло б двічі
            if ((d.Attributes & 0x400) != 0 && (d.Tag == 0xA0000003 || d.Tag == 0xA000000C)) continue;
            if (depth > 200) continue;
            var sub = new SpaceItem { Name = d.Name, Path = dir.Path.TrimEnd('\\') + "\\" + d.Name, Parent = dir };
            Walk(sub, full + "\\" + d.Name, depth + 1);
            dir.Size += sub.Size;
            if (sub.Size >= Small) dir.Items.Add(sub);
          } else {
            Files++;
            // файл OneDrive, який лежить лише в хмарі, місця на диску не займає
            if ((d.Attributes & 0x401000) != 0) continue;
            long size = ((long)d.SizeHigh << 32) | d.SizeLow;
            dir.Size += size; dir.OwnFiles += size;
            if (size > least) Remember(dir, d.Name, size);
          }
        } while (!Cancel && FindNextFileW(h, out d));
      } finally { FindClose(h); }
      dir.Items.Sort(delegate(SpaceItem a, SpaceItem b) { return b.Size.CompareTo(a.Size); });
    }
    void Remember(SpaceItem dir, string name, long size) {
      if (size < 10 * Small) return;
      Big.Add(new SpaceItem { Name = name, Path = dir.Path.TrimEnd('\\') + "\\" + name, Size = size });
      if (Big.Count < 100) return;
      Big.Sort(delegate(SpaceItem a, SpaceItem b) { return b.Size.CompareTo(a.Size); });
      Big.RemoveRange(50, Big.Count - 50); least = Big[49].Size;
    }
  }
}
'@

function New-SpaceText([string]$Text, [string]$Color = $Theme.Muted, [double]$Size = 13) {
    $t = New-Object Windows.Controls.TextBlock
    $t.Text = $Text; $t.Foreground = $Color; $t.FontSize = $Size; $t.TextWrapping = 'Wrap'
    return $t
}

function Show-SpacePage($Panel, [string[]]$Drives) {
    $Panel.Children.Clear()
    $head = New-SpaceText 'Що займає місце' $Theme.Text 16; $head.FontWeight = 'SemiBold'; $head.Margin = '0,0,0,2'
    $about = New-SpaceText 'Лише перегляд: ApexTune тут нічого не видаляє. Виберіть диск, а потім відкривайте папки.'
    $about.Margin = '0,0,0,10'
    $bar = New-Object Windows.Controls.WrapPanel
    foreach ($d in $Drives) {
        $b = New-Object Windows.Controls.Button
        $b.Content = "Перевірити $d"; $b.Tag = "$d\"
        $b.Add_Click({ Start-SpaceScan $this.Tag })
        [void]$bar.Children.Add($b)
    }
    $body = New-Object Windows.Controls.StackPanel
    foreach ($el in $head, $about, $bar, $body) { [void]$Panel.Children.Add($el) }
    $script:SpaceView = @{ Bar = $bar; Body = $body; Scan = $null; Mode = 'folders' }
}

function Start-SpaceScan([string]$Drive) {
    $view = $script:SpaceView
    if (-not ('ApexTune.Space' -as [type])) { Add-Type -TypeDefinition $SpaceSource -IgnoreWarnings }
    $scan = New-Object ApexTune.Space
    $view.Scan = $scan; $view.Bar.IsEnabled = $false
    $view.Body.Children.Clear()
    $status = New-SpaceText "Рахую $Drive"; $status.Margin = '0,4,0,8'; $status.TextWrapping = 'NoWrap'; $status.TextTrimming = 'CharacterEllipsis'
    $stop = New-Object Windows.Controls.Button
    $stop.Content = 'Зупинити'; $stop.HorizontalAlignment = 'Left'; $stop.Add_Click({ $script:SpaceView.Scan.Cancel = $true })
    [void]$view.Body.Children.Add($status); [void]$view.Body.Children.Add($stop)
    $timer = New-Object Windows.Threading.DispatcherTimer
    $timer.Interval = [TimeSpan]::FromMilliseconds(300); $timer.Tag = $status
    $timer.Add_Tick({ $s = $script:SpaceView.Scan; $this.Tag.Text = "Файлів: $('{0:N0}' -f $s.Files)  ·  $($s.Now)" })
    $view.Timer = $timer; $timer.Start()
    Start-Background { param($Scan, $Path) $Scan.Scan($Path) } @($scan, $Drive) {
        $view = $script:SpaceView
        $view.Timer.Stop(); $view.Bar.IsEnabled = $true; $view.Body.Children.Clear()
        if ($view.Scan.Cancel -or -not $view.Scan.Root) { [void]$view.Body.Children.Add((New-SpaceText 'Перевірку зупинено.')); return }
        $view.Mode = 'folders'; Show-SpaceFolder $view.Scan.Root
    }
}

function New-SpaceRow([string]$Name, [string]$Note, [long]$Size, [long]$Total, $Folder, [string]$Path) {
    $row = New-Object Windows.Controls.DockPanel
    if ($Path) {
        $show = New-Object Windows.Controls.Button
        $show.Content = 'Показати'; $show.FontSize = 12; $show.Padding = '10,4'; $show.Margin = '12,0,0,0'; $show.Background = 'Transparent'; $show.VerticalAlignment = 'Center'; $show.Tag = $Path
        $show.ToolTip = 'Відкрити у Провіднику'
        [Windows.Automation.AutomationProperties]::SetName($show, "Показати $Name у Провіднику")
        $show.Add_Click({ Start-Process explorer.exe "/select,`"$($this.Tag)`"" })
        [Windows.Controls.DockPanel]::SetDock($show, 'Right'); [void]$row.Children.Add($show)
    }
    $value = New-SpaceText (Format-Size $Size) $Theme.Text 14
    $value.Width = 84; $value.TextAlignment = 'Right'; $value.VerticalAlignment = 'Center'
    [Windows.Controls.DockPanel]::SetDock($value, 'Right'); [void]$row.Children.Add($value)
    if ($Folder) {
        $open = New-Object Windows.Controls.Button
        $open.Content = 'Відкрити'; $open.FontSize = 12; $open.Padding = '10,4'; $open.Margin = '12,0,0,0'; $open.VerticalAlignment = 'Center'; $open.Tag = $Folder
        [Windows.Automation.AutomationProperties]::SetName($open, "Відкрити $Name")
        $open.Add_Click({ Show-SpaceFolder $this.Tag })
        [Windows.Controls.DockPanel]::SetDock($open, 'Right'); [void]$row.Children.Insert(0, $open)
    }
    $info = New-Object Windows.Controls.StackPanel
    $title = New-SpaceText $Name $Theme.Text 14; $title.TextWrapping = 'NoWrap'; $title.TextTrimming = 'CharacterEllipsis'
    [void]$info.Children.Add($title)
    if ($Note) { $n = New-SpaceText $Note $Theme.Muted 12; $n.TextWrapping = 'NoWrap'; $n.TextTrimming = 'CharacterEllipsis'; $n.ToolTip = $Note; [void]$info.Children.Add($n) }
    $line = New-Object Windows.Controls.ProgressBar
    $line.Height = 4; $line.Margin = '0,5,0,0'; $line.Maximum = [Math]::Max([long]1, $Total); $line.Value = $Size
    [void]$info.Children.Add($line); [void]$row.Children.Add($info)
    $card = New-Object Windows.Controls.Border
    $card.Background = $Theme.Card; $card.BorderBrush = $Theme.Line; $card.BorderThickness = '1'; $card.CornerRadius = '12'; $card.Padding = '14,9'; $card.Margin = '0,0,0,4'
    $card.Child = $row
    return $card
}

function Show-SpaceFolder($Folder) {
    $view = $script:SpaceView; $body = $view.Body
    $body.Children.Clear(); $view.Folder = $Folder
    # шлях угорі: кожну частину можна натиснути, щоб повернутися
    $path = New-Object Windows.Controls.WrapPanel
    $chain = @(); for ($f = $Folder; $f; $f = $f.Parent) { $chain = @($f) + $chain }
    foreach ($f in $chain) {
        $b = New-Object Windows.Controls.Button
        $b.Content = $f.Name.TrimEnd('\'); $b.Tag = $f; $b.Padding = '10,5'; $b.Margin = '0,0,4,8'
        if ($f -eq $Folder -and $view.Mode -eq 'folders') { $b.Background = $Theme.RaisedOn } else { $b.Background = 'Transparent' }
        $b.Add_Click({ $script:SpaceView.Mode = 'folders'; Show-SpaceFolder $this.Tag })
        [void]$path.Children.Add($b)
    }
    $big = New-Object Windows.Controls.Button
    $big.Content = 'Найбільші файли'; $big.Padding = '10,5'; $big.Margin = '12,0,0,8'
    $big.Background = if ($view.Mode -eq 'files') { $Theme.RaisedOn } else { 'Transparent' }
    $big.Add_Click({ $script:SpaceView.Mode = 'files'; Show-SpaceFolder $script:SpaceView.Scan.Root })
    [void]$path.Children.Add($big)
    [void]$body.Children.Add($path)
    $note = "Разом: $(Format-Size $Folder.Size)."
    if ($view.Scan.Denied) { $note += " Windows не дозволила прочитати папок: $($view.Scan.Denied)." }
    if ($Folder.Path -like "$env:SystemRoot*" ) { $note += ' У папці Windows той самий файл може рахуватися двічі, тому справжній розмір менший. Не видаляйте звідси нічого вручну.' }
    $t = New-SpaceText $note; $t.Margin = '2,0,0,8'; [void]$body.Children.Add($t)
    if ($view.Mode -eq 'files') {
        $top = if ($view.Scan.Big.Count) { $view.Scan.Big[0].Size } else { 1 }
        foreach ($f in @($view.Scan.Big | Select-Object -First 50)) { [void]$body.Children.Add((New-SpaceRow $f.Name (Split-Path $f.Path) $f.Size $top $null $f.Path)) }
        if (-not $view.Scan.Big.Count) { [void]$body.Children.Add((New-SpaceText 'Файлів, більших за 10 МБ, немає.')) }
        return
    }
    $rows = @($Folder.Items | Select-Object -First 40)
    foreach ($f in $rows) { [void]$body.Children.Add((New-SpaceRow $f.Name '' $f.Size $Folder.Size $(if ($f.Items.Count) { $f }) $f.Path)) }
    if ($Folder.OwnFiles -gt 1MB) { [void]$body.Children.Add((New-SpaceRow 'Файли просто в цій папці' '' $Folder.OwnFiles $Folder.Size $null '')) }
    $rest = $Folder.Size - $Folder.OwnFiles; foreach ($f in $rows) { $rest -= $f.Size }
    if ($rest -gt 1MB) { [void]$body.Children.Add((New-SpaceRow 'Решта, менші папки' '' $rest $Folder.Size $null '')) }
}
