# Одночасно працює лише одне завдання. Фоновий процес переживає збій вікна, тому нове вікно має знати, що робота ще триває.
# Замок тримає сам процес завдання: якщо він зникне, Windows зніме замок сама. Data\active.json лише каже, де шукати хід роботи.
$ActiveFile = Join-Path $Root 'Data\active.json'

# $false: інше завдання ще працює
function Enter-Job([string]$File, [string]$Action, [int]$Wait = 3000) {
    try {
        $script:JobLock = New-Object Threading.Mutex($false, 'Global\ApexTune_Job')
        # покинутий замок означає, що попередній процес обірвався: він тепер наш
        $mine = try { $script:JobLock.WaitOne($Wait) } catch { $_.Exception.GetBaseException() -is [Threading.AbandonedMutexException] }
    } catch { $mine = $false }
    if (-not $mine) { if ($script:JobLock) { $script:JobLock.Dispose() }; $script:JobLock = $null; return $false }
    try {
        $since = [Diagnostics.Process]::GetCurrentProcess().StartTime.ToUniversalTime().Ticks
        Set-FileSafely $ActiveFile ([ordered]@{ App = 'ApexTune'; Pid = $PID; Since = "$since"; File = $File; Action = $Action } | ConvertTo-Json)
    } catch { Save-Fault 'Позначка про завдання, яке виконується' $_ }
    return $true
}

function Exit-Job {
    if (-not $script:JobLock) { return }
    try { [IO.File]::Delete($ActiveFile) } catch { }
    try { $script:JobLock.ReleaseMutex() } catch { }
    $script:JobLock.Dispose(); $script:JobLock = $null
}

# Завдання, яке працює просто зараз, або $null. Файл обірваної роботи не заважає: звіряємо номер процесу й час його запуску
function Get-ActiveJob {
    if (-not [IO.File]::Exists($ActiveFile)) { return $null }
    try {
        $mark = [IO.File]::ReadAllText($ActiveFile) | ConvertFrom-Json
        $p = Get-Process -Id ([int]$mark.Pid) -ErrorAction Stop
        if ([Math]::Abs($p.StartTime.ToUniversalTime().Ticks - [long]$mark.Since) -gt 20000000 -or -not [IO.File]::Exists([string]$mark.File)) { return $null }
        return @{ Process = $p; File = [string]$mark.File; Action = [string]$mark.Action; Started = $p.StartTime }
    } catch { return $null }
}
