# «Було / стало»: час запуску Windows, зайнята пам'ять і кількість процесів до та після твіків.
# Data\Compare.json: стан перед першим застосуванням. Час запуску не міряємо самі: його записує в журнал Windows.
$CompareFile = Join-Path $Root 'Data\Compare.json'

# Скільки пам'яті зайнято й скільки процесів працює просто зараз. Up: секунд після входу у Windows
function Get-LoadNow {
    $api = New-NativeType 'Load' @(, @('psapi.dll', 'GetPerformanceInfo', [int], @([IntPtr], [int])))
    $m = [Runtime.InteropServices.Marshal]; $word = [IntPtr]::Size; $size = 11 * $word + 3 * 4
    # запас на вирівнювання наприкінці структури
    $size = [int]([Math]::Ceiling($size / $word) * $word); $box = $m::AllocHGlobal($size)
    try {
        $m::WriteInt32($box, 0, $size)
        if (-not $api::GetPerformanceInfo($box, $size)) { throw 'Windows не повідомила, скільки пам''яті зайнято.' }
        $at = { param($n) [long]$m::ReadIntPtr($box, $word * $n) }
        $page = & $at 10; $me = [Diagnostics.Process]::GetCurrentProcess()
        # пам'ять самої програми не рахуємо: вона щоразу різна
        # [long]0: із простим 0 PowerShell 5.1 рахує як Int32 і падає на числах понад 2 ГБ
        $used = ((& $at 4) - (& $at 5)) * $page - $me.WorkingSet64
        $shell = @([Diagnostics.Process]::GetProcessesByName('explorer') | Where-Object { $_.SessionId -eq $me.SessionId } | ForEach-Object { try { $_.StartTime } catch { } } | Sort-Object)
        return @{ Time = Get-Date; Ram = [Math]::Max([long]0, [long]$used); Procs = $m::ReadInt32($box, 11 * $word + 4); Up = $(if ($shell.Count) { [int]((Get-Date) - $shell[0]).TotalSeconds } else { -1 }) }
    } finally { $m::FreeHGlobal($box) }
}

function Read-Baseline {
    try {
        $b = [IO.File]::ReadAllText($CompareFile) | ConvertFrom-Json
        return @{ Time = [datetime]$b.Time; Ram = [long]$b.Ram; Procs = [int]$b.Procs; Up = [int]$b.Up; Manual = [bool]$b.Manual }
    } catch { return $null }
}

# $Manual: людина почала порівняння заново
function Save-Baseline([switch]$Manual) {
    try {
        if (-not $Manual -and (Read-Baseline)) { return }
        $now = Get-LoadNow
        Set-FileSafely $CompareFile ([ordered]@{ App = 'ApexTune'; Time = $now.Time.ToString('s'); Ram = $now.Ram; Procs = $now.Procs; Up = $now.Up; Manual = [bool]$Manual } | ConvertTo-Json)
    } catch { }
}

# Останні запуски з журналу Windows (подія 100). Запуски одразу після оновлень довші за звичайні, їх не беремо
$BootCheck = {
    param([int]$Max = 120)
    $list = try { @(Get-WinEvent -FilterHashtable @{ LogName = 'Microsoft-Windows-Diagnostics-Performance/Operational'; Id = 100 } -MaxEvents $Max -ErrorAction Stop) } catch { @() }
    foreach ($e in $list) {
        $d = @{}; foreach ($x in ([xml]$e.ToXml()).Event.EventData.Data) { $d[[string]$x.Name] = [string]$x.'#text' }
        if ($d.BootIsRebootAfterInstall -eq 'true' -or [int]$d.BootTime -le 0) { continue }
        [pscustomobject]@{ Time = $e.TimeCreated; Ms = [int]$d.BootTime }
    }
}

function Get-Middle([long[]]$Numbers) {
    $s = @($Numbers | Sort-Object)
    if (-not $s.Count) { return $null }
    $n = [int][Math]::Floor($s.Count / 2)
    if ($s.Count % 2) { return [double]$s[$n] }
    return ($s[$n - 1] + $s[$n]) / 2.0
}

# Усе для порівняння. Boot: медіана до п'яти запусків перед першою зміною та після останньої
function Get-Comparison($Runs, $Boots, $Now = (Get-LoadNow)) {
    $base = Read-Baseline
    $runs_ = @($Runs | Where-Object { $_ -and -not $_.Foreign } | Sort-Object Time)
    $from = if ($base -and $base.Manual) { $base.Time } elseif ($runs_.Count) { $runs_[0].Time } elseif ($base) { $base.Time }
    # остання зміна: застосування або відкат, але лише після початку порівняння
    $last = $null
    foreach ($r in $runs_) {
        if ($base -and $base.Manual -and $r.Time -lt $base.Time) { $times = @() } else { $times = @($r.Time) }
        $times += @($r.Rows | ForEach-Object { if ($_.Data.Undone) { try { [datetime]$_.Data.Undone } catch { } } } | Where-Object { -not $from -or $_ -ge $from })
        foreach ($t in $times) { if (-not $last -or $t -gt $last) { $last = $t } }
    }
    $before = @(if ($from) { $Boots | Where-Object { $_.Time -lt $from } | Sort-Object Time -Descending | Select-Object -First 5 })
    $after = @(if ($last) { $Boots | Where-Object { $_.Time -gt $last } | Sort-Object Time -Descending | Select-Object -First 5 })
    return @{ Base = $base; Now = $Now; Changed = $last; From = $from; Logged = [bool]@($Boots).Count
              BootWas = Get-Middle @($before | ForEach-Object { $_.Ms }); BootWasN = $before.Count; BootNow = Get-Middle @($after | ForEach-Object { $_.Ms }); BootNowN = $after.Count }
}

# Мала різниця нічого не означає: $true, якщо вона помітна
function Test-RealGap($Was, $Now, $Least) { [Math]::Abs($Now - $Was) -ge [Math]::Max([double]$Least, 0.03 * $Was) }

function Format-Seconds($Ms) { '{0:0.0} с' -f ($Ms / 1000) }
