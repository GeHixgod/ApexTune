function Ask-YN([string]$Text) {
    $a = Read-Host "$Text [Y/N]"
    return ($a -match '^[YyТт]')
}

function Info([string]$m, [string]$c = 'Gray') {
    if ($script:Ctl) {
        $kind = switch -Regex ($c) { 'Green' { 'success'; break } 'Red' { 'error'; break } 'Cyan' { 'step'; break } 'DarkYellow' { 'warning'; break } default { 'info' } }
        [Console]::Out.WriteLine("##L|$kind|$m"); [Console]::Out.Flush()
    } else { Write-Host $m -ForegroundColor $c }
}

$cv = Get-ItemProperty 'HKLM:\SOFTWARE\Microsoft\Windows NT\CurrentVersion' -ErrorAction SilentlyContinue
$script:WinBuild = [int]$cv.CurrentBuildNumber
$script:WinLabel = "$($cv.DisplayVersion) (build $($cv.CurrentBuildNumber).$($cv.UBR))"

# ---------------------------------------------------------------------
#  Допоміжні функції
# ---------------------------------------------------------------------
function Log([string]$Msg, [string]$Color = 'Gray') {
    if ($script:Ctl) {
        $kind = switch -Regex ($Color) {
            'Green' { 'success'; break }
            'Red' { 'error'; break }
           
            'Cyan' { 'step'; break }
            'DarkYellow' { 'warning'; break }
            default { 'info' }
        }
        # зауваження поточного кроку потрапляють у підсумок
        if ($kind -eq 'error') { $script:StepErrors += @($Msg.Trim()) }
        elseif ($kind -eq 'warning') { $script:StepWarnings += @($Msg.Trim()) }
        [Console]::Out.WriteLine("##L|$kind|$Msg")
        [Console]::Out.Flush()
    } else { Write-Host $Msg -ForegroundColor $Color }
    if ($script:LogPath) {
        Add-Content -Path $script:LogPath -Value ("[{0}] {1}" -f (Get-Date -Format 'HH:mm:ss'), $Msg) -Encoding UTF8
    }
}

function Add-Undo([string]$Type, [string]$Target, [string]$Name = '', [string]$Kind = '', [string]$Old = '') {
    [pscustomobject]@{ Type = $Type; Target = $Target; Name = $Name; Kind = $Kind; Old = $Old; Item = $script:CurrentItem } |
        Export-Csv -Path $script:UndoPath -Append -NoTypeInformation -Encoding UTF8
}

function Get-RegValue([string]$Path, [string]$Name) {
    try { return (Get-ItemProperty -LiteralPath $Path -Name $Name -ErrorAction Stop).$Name } catch { return $null }
}

function Set-Reg {
    param([string]$Path, [string]$Name, $Value, [string]$Kind = 'DWord', [switch]$NoUndo)
    try {
        $old = '<absent>'
        $exists = Test-Path -LiteralPath $Path
        if ($exists) {
            $cur = Get-ItemProperty -LiteralPath $Path -Name $Name -ErrorAction SilentlyContinue
            if ($null -ne $cur -and $null -ne $cur.$Name) {
                $curVal = $cur.$Name
                $same = switch ($Kind) {
                    'DWord'  { ($curVal -as [int64]) -eq ([int64]$Value) }
                    'Binary' { (@($curVal) -join ',') -eq (@($Value) -join ',') }
                    default  { [string]$curVal -eq [string]$Value }
                }
                if ($same) { $script:Skipped++; return }
                $old = if ($Kind -eq 'Binary') { @($curVal) -join ',' } else { [string]$curVal }
            }
        }
        if ($script:Scan) { Add-Plan "$Path\${Name}: $(Format-PlanValue $old) → $(Format-PlanValue $Value)"; $script:Pending++; return }
        if (-not $exists) { New-Item -Path $Path -Force | Out-Null }
        if (-not $NoUndo) { Add-Undo 'reg' $Path $Name $Kind $old }
        Log "reg: $Path\$Name = $Value"
        Set-ItemProperty -LiteralPath $Path -Name $Name -Value $Value -Type $Kind -ErrorAction Stop
    } catch {
        Log (Tr 'warnReg' $Path $Name ($_.Exception.Message)) 'DarkYellow'
    }
}

function Disable-Svc([string]$Name) {
    try {
        $s = Get-Service -Name $Name -ErrorAction SilentlyContinue
        if (-not $s -or $s.StartType -eq 'Disabled') { $script:Skipped++; return }
        if ($script:Scan) { Add-Plan "служба ${Name}: $($s.StartType) → вимкнена"; $script:Pending++; return }
        $kind = [string]$s.StartType
        if ($kind -eq 'Automatic') {
            $d = (Get-ItemProperty "HKLM:\SYSTEM\CurrentControlSet\Services\$Name" -ErrorAction SilentlyContinue).DelayedAutostart
            if ($d -eq 1) { $kind = 'AutomaticDelayed' }
        }
        Add-Undo 'service' $Name '' '' $kind
        Stop-Service -Name $Name -Force -ErrorAction SilentlyContinue
        Set-Service -Name $Name -StartupType Disabled -ErrorAction Stop
        Log (Tr 'svcOff' $Name)
    } catch {
        Log (Tr 'warnSvc' $Name ($_.Exception.Message)) 'DarkYellow'
    }
}

function Disable-Task([string]$Path, [string]$Name) {
    try {
        $t = Get-ScheduledTask -TaskPath $Path -TaskName $Name -ErrorAction SilentlyContinue
        if (-not $t -or $t.State -eq 'Disabled') { $script:Skipped++; return }
        if ($script:Scan) { Add-Plan "завдання $Path$Name → вимкнено"; $script:Pending++; return }
        Add-Undo 'task' $Path $Name
        Log "task: вимкнути $Path$Name"
        Disable-ScheduledTask -InputObject $t -ErrorAction Stop | Out-Null
    } catch {
        Log (Tr 'warnStep' ($_.Exception.Message)) 'DarkYellow'
    }
}

# Папки, які чистять «Temp» і «Кеш шейдерів». Ті самі папки вимірює головне вікно
function Get-CleanFolders([string]$Key) {
    $low = Join-Path (Split-Path $env:LOCALAPPDATA) 'LocalLow'
    $list = if ($Key -eq 'CLEAN') { [string]$env:TEMP, "$env:SystemRoot\Temp" }
    else {
        foreach ($p in 'D3DSCache', 'NVIDIA\DXCache', 'NVIDIA\GLCache', 'AMD\DxCache', 'AMD\DxcCache', 'AMD\Dx9Cache', 'AMD\VkCache', 'AMD\GLCache') { Join-Path $env:LOCALAPPDATA $p }
        foreach ($p in 'NVIDIA\PerDriverVersion\DXCache', 'NVIDIA\PerDriverVersion\GLCache', 'Intel\ShaderCache') { Join-Path $low $p }
    }
    return @($list | Where-Object { $_ -and (Test-Path -LiteralPath $_) } | Select-Object -Unique)
}

# Розмір папок у байтах; посилання на інші місця не рахуємо
$FolderSize = {
    param([string[]]$Paths)
    [long]$sum = 0
    $stack = New-Object 'Collections.Generic.Stack[string]'
    foreach ($p in $Paths) { if ([IO.File]::Exists($p)) { $sum += (New-Object IO.FileInfo($p)).Length } else { $stack.Push($p) } }
    while ($stack.Count) {
        try {
            foreach ($e in (New-Object IO.DirectoryInfo($stack.Pop())).EnumerateFileSystemInfos()) {
                if ($e.Attributes -band [IO.FileAttributes]::ReparsePoint) { continue }
                if ($e -is [IO.DirectoryInfo]) { $stack.Push($e.FullName) } else { $sum += $e.Length }
            }
        } catch { }
    }
    return $sum
}
function Get-FolderSize([string[]]$Paths) { & $FolderSize $Paths }

function Format-Size([long]$Bytes) {
    if ($Bytes -ge 1TB) { return '{0:0.0} ТБ' -f ($Bytes / 1TB) }
    if ($Bytes -ge 1GB) { return '{0:0.0} ГБ' -f ($Bytes / 1GB) }
    if ($Bytes -ge 1MB) { return '{0:0} МБ' -f ($Bytes / 1MB) }
    return '{0:0} КБ' -f [Math]::Ceiling($Bytes / 1KB)
}

# Що саме можна видалити в цих папках. У Temp лишаємо все, що створювали чи змінювали
# за останню добу: це можуть бути файли встановлення, яке чекає на перезавантаження.
$CleanTargets = {
    param([string[]]$Folders, [int]$Hours)
    $since = (Get-Date).AddHours(-$Hours)
    foreach ($folder in $Folders) {
        foreach ($item in @(Get-ChildItem -LiteralPath $folder -Force -ErrorAction SilentlyContinue)) {
            # ApexTune_*: файли завдання, яке зараз виконується. Посилання на інші місця не чіпаємо
            if ($item.Name -like 'ApexTune_*' -or ($item.Attributes -band [IO.FileAttributes]::ReparsePoint)) { continue }
            if ($Hours) {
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
$CleanHours = @{ CLEAN = 24; CLEANPLUS = 0 }

function Clear-Folders([string]$Key) {
    $targets = @(& $CleanTargets @(Get-CleanFolders $Key) $CleanHours[$Key])
    if (-not $targets.Count) { $script:StepInfo = 'Немає чого видаляти.'; Log "    $($script:StepInfo)" 'Green'; return }
    $before = Get-FolderSize $targets
    foreach ($t in $targets) { Remove-Item -LiteralPath $t -Recurse -Force -ErrorAction SilentlyContinue }
    $left = Get-FolderSize @($targets | Where-Object { Test-Path -LiteralPath $_ })
    $script:StepInfo = "Звільнено $(Format-Size ([Math]::Max(0, $before - $left)))."
    if ($left -gt 1MB) { $script:StepInfo += " Ще $(Format-Size $left) зайняті програмами, які зараз працюють." }
    Log "    $($script:StepInfo)" 'Green'
}

function Act([bool]$Needed, [scriptblock]$Do) {
    if (-not $Needed) { $script:Skipped++; return }
    if ($script:Scan) { $script:Pending++; return }
    & $Do
}

function Begin-Group { $script:Skipped = 0 }
function End-Group { if ($script:Skipped -gt 0) { Log (Tr 'skipInfo' $script:Skipped) 'DarkGray' } }

# Результати кроків для підсумку: ok / warn / fail / skip / cancel
function Start-Step { $script:StepErrors = @(); $script:StepWarnings = @(); $script:StepInfo = '' }
function Add-Result([string]$Id, [string]$Title, [string]$State, [string]$Note = '') {
    $script:Results += @([pscustomobject]@{ Id = $Id; Title = $Title; State = $State; Note = $Note })
}
function Complete-Step([string]$Id, [string]$Title) {
    if ($script:StepErrors) { Add-Result $Id $Title 'fail' ($script:StepErrors -join "`n") }
    elseif ($script:StepWarnings) { Add-Result $Id $Title 'warn' ($script:StepWarnings -join "`n") }
    else { Add-Result $Id $Title 'ok' $script:StepInfo }
    return $script:Results[-1].State
}

# План продуктивності шукаємо за GUID: назви у powercfg перекладені.
# Копії «Максимальної продуктивності» мають інший GUID, але зберігають посилання на назву в реєстрі.
function Find-PerformancePlan([string[]]$Guids, [hashtable]$Names) {
    foreach ($p in @(@('e9a42b02-d5df-448d-aa00-03f14749eb61', 'Ultimate Performance|Максимальна продуктивність|Максимальная производительность'),
                     @('8c5e7fda-e8bf-4a96-9a85-a6e23a8c635c', 'High performance|Висока продуктивність|Высокая производительность'))) {
        if ($Guids -contains $p[0]) { return $p[0] }
        $hit = $Guids | Where-Object { $Names[$_] -match $p[1] } | Select-Object -First 1
        if ($hit) { return $hit }
    }
    return $null
}

# Кеш CIM для швидкого старту (без повторних повільних запитів)
function Get-ComputerSystemCached {
    if ($null -eq $script:ComputerSystemCache) {
        $script:ComputerSystemCache = Get-CimInstance Win32_ComputerSystem -ErrorAction SilentlyContinue
    }
    return $script:ComputerSystemCache
}

function Preload-FeatureStates([string[]]$Names) {
    if (-not $script:FeatureStateCache) { $script:FeatureStateCache = @{} }
    $missing = @($Names | Where-Object { $_ -and -not $script:FeatureStateCache.ContainsKey($_) })
    if (-not $missing.Count) { return }
    $filter = ($missing | ForEach-Object { "Name='$_'" }) -join ' OR '
    foreach ($n in $missing) { $script:FeatureStateCache[$n] = 'NotPresent' }
    foreach ($f in @(Get-CimInstance Win32_OptionalFeature -Filter $filter -ErrorAction SilentlyContinue)) {
        if ($f.InstallState -eq 1) { $script:FeatureStateCache[$f.Name] = 'Enabled' }
        elseif ($f.InstallState -eq 2) { $script:FeatureStateCache[$f.Name] = 'Disabled' }
    }
}

# CIM набагато швидший за Get-WindowsOptionalFeature (DISM)
function Get-FeatureState([string]$Name) {
    if (-not $script:FeatureStateCache) { $script:FeatureStateCache = @{} }
    if ($script:FeatureStateCache.ContainsKey($Name)) { return $script:FeatureStateCache[$Name] }
    $f = Get-CimInstance Win32_OptionalFeature -Filter "Name='$Name'" -ErrorAction SilentlyContinue
    $state = if ($f.InstallState -eq 1) { 'Enabled' } elseif ($f.InstallState -eq 2) { 'Disabled' } else { 'NotPresent' }
    $script:FeatureStateCache[$Name] = $state
    return $state
}

function Get-RecallState { Get-FeatureState 'Recall' }

function Get-OneDriveSetup {
    foreach ($p in "$env:SystemRoot\System32\OneDriveSetup.exe", "$env:SystemRoot\SysWOW64\OneDriveSetup.exe") {
        if (Test-Path -LiteralPath $p) { return $p }
    }
    return $null
}

function Test-OneDriveInstalled {
    foreach ($p in "$env:LOCALAPPDATA\Microsoft\OneDrive\OneDrive.exe",
                   "$env:ProgramFiles\Microsoft OneDrive\OneDrive.exe",
                   "${env:ProgramFiles(x86)}\Microsoft OneDrive\OneDrive.exe") {
        if (Test-Path -LiteralPath $p) { return $true }
    }
    return $false
}

function Set-AdsOff {
    $cdm = 'HKCU:\Software\Microsoft\Windows\CurrentVersion\ContentDeliveryManager'
    foreach ($n in 'SubscribedContent-338387Enabled', 'SubscribedContent-338388Enabled', 'SubscribedContent-338389Enabled',
                   'SubscribedContent-353694Enabled', 'SubscribedContent-353696Enabled', 'SubscribedContent-310093Enabled',
                   'SystemPaneSuggestionsEnabled', 'SoftLandingEnabled', 'RotatingLockScreenOverlayEnabled',
                   'SilentInstalledAppsEnabled', 'OemPreInstalledAppsEnabled', 'PreInstalledAppsEnabled') {
        Set-Reg $cdm $n 0
    }
}


# Фактичний стан HAGS від графічного драйвера (коли в реєстрі немає значення)
function Test-HagsOn {
    try {
        if (-not ('ApexTune.Hags' -as [type])) {
            Add-Type -TypeDefinition @'
using System; using System.Runtime.InteropServices;
namespace ApexTune { public static class Hags {
  [StructLayout(LayoutKind.Sequential)] struct Info { public uint h; public uint lo; public int hi; public uint n; public int p; }
  [StructLayout(LayoutKind.Sequential)] struct List { public uint n; public IntPtr a; }
  [StructLayout(LayoutKind.Sequential)] struct Query { public uint h; public int type; public IntPtr data; public uint size; }
  [DllImport("gdi32.dll")] static extern int D3DKMTEnumAdapters2(ref List l);
  [DllImport("gdi32.dll")] static extern int D3DKMTQueryAdapterInfo(ref Query q);
  public static bool On() {
    var l = new List(); if (D3DKMTEnumAdapters2(ref l) != 0) return false;
    int s = Marshal.SizeOf(typeof(Info)); l.a = Marshal.AllocHGlobal(s * (int)l.n); IntPtr d = Marshal.AllocHGlobal(4);
    try {
      if (D3DKMTEnumAdapters2(ref l) != 0) return false;
      for (int i = 0; i < l.n; i++) {
        var a = (Info)Marshal.PtrToStructure(IntPtr.Add(l.a, i * s), typeof(Info));
        Marshal.WriteInt32(d, 0);
        var q = new Query { h = a.h, type = 70, data = d, size = 4 };
        if (D3DKMTQueryAdapterInfo(ref q) == 0 && (Marshal.ReadInt32(d) & 2) != 0) return true;
      }
      return false;
    } finally { Marshal.FreeHGlobal(l.a); Marshal.FreeHGlobal(d); }
  }
}}
'@
        }
        return [ApexTune.Hags]::On()
    } catch { return $false }
}

# Кооперативне керування фоновим завданням. Перевіряється лише між
# системними кроками: активну системну команду примусово не перериваємо.
function Wait-JobControl {
    if (-not $script:Ctl) { return $true }
    while ((Test-Path -LiteralPath "$($script:Ctl).pause") -and -not (Test-Path -LiteralPath "$($script:Ctl).cancel")) { Start-Sleep -Milliseconds 250 }
    if (Test-Path -LiteralPath "$($script:Ctl).cancel") {
        Log 'Скасування запитано. Поточний безпечний крок завершено; наступні кроки не запускатимуться.' 'Yellow'
        return $false
    }
    return $true
}
