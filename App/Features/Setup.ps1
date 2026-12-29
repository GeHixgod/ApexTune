function Get-SystemSummary {
    if (-not $script:SummaryCache) { $script:SummaryCache = Read-SystemSummary }
    return $script:SummaryCache
}

function Read-SystemSummary {
    try {
        $cpu = (Get-CimInstance Win32_Processor -ErrorAction Stop | Select-Object -First 1).Name
        $ram = [math]::Round((Get-CimInstance Win32_ComputerSystem -ErrorAction Stop).TotalPhysicalMemory / 1GB)
        $gpu = (Get-CimInstance Win32_VideoController -ErrorAction SilentlyContinue | Select-Object -First 1).Name
        if ($gpu -and $gpu.Length -gt 42) { $gpu = $gpu.Substring(0,39) + '...' }
        return ("{0} | RAM {1} ГБ | {2}" -f $cpu, $ram, $gpu)
    } catch { return "Windows $($script:WinLabel)" }
}

# ---------------------------------------------------------------------
#  ПЕРШИЙ СТАРТ: початкове налаштування чистої Windows
#  Файли лежать у папці Setup поруч зі скриптом (працює без інтернету)
# ---------------------------------------------------------------------
$SetupDir = Join-Path $Root 'Setup'

$SetupSteps = @(
    @{ K='REG';     Dir='1_Reg';     Ext='*.reg';                  T='1. Свої .reg-твіки';            D='Імпортує всі .reg з папки (наприклад, заборону драйверів через Windows Update). Відкату для них скрипт не робить.' },
    @{ K='LAN';     Dir='2_LAN';     Ext='*.inf','*.exe','*.msi';  T='2. Драйвер мережі';             D='Папка з .inf встановлюється через pnputil, інсталятор .exe або .msi запускається як є. Працює без інтернету.' },
    @{ K='CHIPSET'; Dir='3_Chipset'; Ext='*.exe','*.msi';          T='3. Драйвери чипсета';           D='Визначає процесор (AMD чи Intel). Запускає інсталятор з папки, інакше відкриває сайт виробника.' },
    @{ K='GPU';     Dir='4_GPU';     Ext='*.exe';                  T='4. Драйвер відеокарти';         D='Визначає відеокарту (NVIDIA, AMD, Intel). Запускає відповідний файл з папки, інакше відкриває сайт.' },
    @{ K='DIRECTX'; Dir='5_DirectX'; Ext='*.exe';                  T='5. DirectX (June 2010)';        D='Додає старі бібліотеки DirectX для ігор. Запускає redist з папки, інакше відкриває сайт Microsoft.' },
    @{ K='VCREDIST';Dir='6_VCRedist';Ext='*.exe';                  T='6. Visual C++ 2005–2022 x86/x64'; D='Офлайн: інсталятори в підпапках 2005, 2008, 2010, 2012, 2013, 2015+. Без файлів відкриває сайт Microsoft.' }
)

# Hardware detection: works on a clean Windows without vendor drivers (PCI vendor IDs)
function Get-Hardware {
    if (-not $script:HardwareCache) { $script:HardwareCache = Read-Hardware }
    return $script:HardwareCache
}

function Read-Hardware {
    $hw = @{ Cpu = ''; Gpu = @(); Board = '' }
    try {
        $m = (Get-CimInstance Win32_Processor -ErrorAction Stop | Select-Object -First 1).Manufacturer
        if ($m -match 'AMD') { $hw.Cpu = 'AMD' } elseif ($m -match 'Intel') { $hw.Cpu = 'Intel' }
    } catch { }
    try {
        $ids = @(Get-CimInstance Win32_VideoController -ErrorAction Stop | ForEach-Object { $_.PNPDeviceID })
        if ($ids -match 'VEN_10DE') { $hw.Gpu += 'NVIDIA' }
        if ($ids -match 'VEN_1002') { $hw.Gpu += 'AMD' }
        if ($ids -match 'VEN_8086') { $hw.Gpu += 'Intel' }
    } catch { }
    try {
        $b = Get-CimInstance Win32_BaseBoard -ErrorAction Stop
        $hw.Board = "$($b.Manufacturer) $($b.Product)".Trim()
    } catch { }
    return $hw
}

$Sites = @{
    ChipsetAMD   = 'https://www.amd.com/en/support/download/drivers.html'
    ChipsetIntel = 'https://www.intel.com/content/www/us/en/support/detect.html'
    NVIDIA       = 'https://www.techpowerup.com/download/techpowerup-nvcleanstall/', 'https://www.nvidia.com/en-us/drivers/'
    AMD          = 'https://www.amd.com/en/support/download/drivers.html'
    Intel        = 'https://www.intel.com/content/www/us/en/download-center/home.html'
    DirectX      = 'https://www.microsoft.com/en-us/download/details.aspx?id=8109'
    VCRedist     = 'https://learn.microsoft.com/en-us/cpp/windows/latest-supported-vc-redist'
}

function Open-Site([string[]]$Urls) {
    foreach ($u in $Urls) { Log "    Відкриваю: $u" 'Yellow'; Start-Process $u }
}

function Select-Vendor([string]$What, [string[]]$Options) {
    Write-Host "    Не вдалося визначити $What."
    for ($i = 0; $i -lt $Options.Count; $i++) { Write-Host "      [$($i + 1)] $($Options[$i])" }
    $c = Read-Host '    Ваш вибір (Enter - пропустити)'
    if ($c -match '^\d$' -and [int]$c -ge 1 -and [int]$c -le $Options.Count) { return $Options[[int]$c - 1] }
}

function Request-GpuVendor {
    # Фоновий процес просить головний GUI показати власне вікно вибору.
    # Відповідь передається через файл поруч із керуючим XML-файлом завдання.
    $requestId = [guid]::NewGuid().ToString('N')
    $responsePath = "$($script:Ctl).gpu.response"
    Remove-Item -LiteralPath $responsePath -Force -ErrorAction SilentlyContinue
    [Console]::Out.WriteLine("##Q|GPU|$requestId"); [Console]::Out.Flush()
    while (-not (Test-Path -LiteralPath $responsePath)) {
        if (Test-Path -LiteralPath "$($script:Ctl).cancel") { return $null }
        Start-Sleep -Milliseconds 200
    }
    $vendor = (Get-Content -LiteralPath $responsePath -Raw -ErrorAction SilentlyContinue).Trim()
    Remove-Item -LiteralPath $responsePath -Force -ErrorAction SilentlyContinue
    if ($vendor -in @('NVIDIA','AMD','Intel')) { return $vendor }
    return $null
}

function Get-SetupFiles($Step) {
    $dir = Join-Path $SetupDir $Step.Dir
    if (-not (Test-Path -LiteralPath $dir)) { return }
    foreach ($ext in $Step.Ext) { Get-ChildItem -LiteralPath $dir -Filter $ext -File -Recurse -ErrorAction SilentlyContinue }
}

function Start-Installer([string]$Path, [string[]]$Params = @()) {
    Log "  > $(Split-Path $Path -Leaf)"
    $a = @{ Wait = $true; PassThru = $true; WorkingDirectory = (Split-Path $Path -Parent) }
    if ($Path -like '*.msi') { $a.FilePath = 'msiexec.exe'; $a.ArgumentList = @('/i', "`"$Path`"") + $Params }
    else { $a.FilePath = $Path; if ($Params.Count) { $a.ArgumentList = $Params } }
    $p = Start-Process @a
    switch ($p.ExitCode) {
        0       { Log '    Готово.' 'Green' }
        3010    { Log '    Готово, потрібне перезавантаження.' 'Yellow' }
        1638    { Log '    Уже встановлена новіша версія.' 'DarkGray' }
        default { Log "    Код завершення: $($p.ExitCode). Перевірте результат." 'DarkYellow' }
    }
}

function Invoke-SetupStep($Step) {
    Log "> $($Step.T)" 'Cyan'
    $files = @(Get-SetupFiles $Step | Sort-Object FullName)
    $hw = Get-Hardware
    switch ($Step.K) {
        'REG' {
            if (-not $files) { Log "    Немає .reg у Setup\$($Step.Dir)." 'DarkYellow'; return }
            $files | ForEach-Object { Log "    $($_.Name)" }
            if (-not (Ask-YN 'Імпортувати ці файли в реєстр (без відкату)')) { return }
            $failed = 0
            foreach ($f in $files) {
                reg.exe import "$($f.FullName)"
                if ($LASTEXITCODE -ne 0) { $failed++; Log "    Помилка імпорту: $($f.Name)" 'Red' }
            }
            if ($failed -eq 0) {
                $msg = "Реєстр імпортовано. Тепер можна вмикати інтернет.`n`nЯкщо мережа не з'являється, виконайте крок 2 (драйвер мережі)."
                Log '    Тепер можна вмикати інтернет.' 'Green'
                (Show-Msg ($msg) ('ApexTune') ('OK') ('Information')) | Out-Null
            }
        }
        'LAN' {
            if (-not $files) {
                Log "    Немає драйвера в Setup\$($Step.Dir)." 'DarkYellow'
                if ($hw.Board) {
                    Log "    Ваша плата: $($hw.Board). Драйвер мережі є на сайті її виробника (без інтернету завантажте з іншого пристрою)." 'Yellow'
                    Open-Site ('https://www.google.com/search?q=' + [uri]::EscapeDataString("$($hw.Board) LAN driver support"))
                }
                return
            }
            if ($files | Where-Object Extension -eq '.inf') {
                pnputil.exe /add-driver (Join-Path (Join-Path $SetupDir $Step.Dir) '*.inf') /subdirs /install
                Log "    pnputil: код $LASTEXITCODE (0 або 3010 означає успіх)."
            } else { foreach ($f in $files) { Start-Installer $f.FullName } }
        }
        'CHIPSET' {
            $cpu = $hw.Cpu
            if (-not $cpu) { $cpu = Select-Vendor 'процесор' 'AMD', 'Intel' }
            if (-not $cpu) { return }
            Log "    Процесор: $cpu"
            # skip an installer that is clearly for the other vendor
            $other = if ($cpu -eq 'AMD') { 'intel' } else { 'amd' }
            $fit = @($files | Where-Object Name -notmatch $other)
            if ($fit) { foreach ($f in $fit) { Start-Installer $f.FullName } }
            else { Open-Site $Sites["Chipset$cpu"] }
        }
        'GPU' {
            $gpus = @($hw.Gpu)
            if (-not $gpus) { $selectedGpu = Request-GpuVendor; if ($selectedGpu) { $gpus = @($selectedGpu) } else { Log '    Вибір виробника відеокарти скасовано. Крок пропущено.' 'DarkYellow'; return } }
            $mark = @{ NVIDIA = 'nvcleanstall|nvidia|desktop-win|notebook-win'; AMD = 'amd|adrenalin|radeon'; Intel = 'intel|gfx_win' }
            foreach ($g in $gpus) {
                # integrated graphics next to a discrete card: its driver is optional
                if ($g -eq 'Intel' -and $gpus.Count -gt 1 -and -not (Ask-YN '    Встановити також драйвер вбудованої графіки Intel')) { continue }
                Log "    Відеокарта: $g"
                $fit = @($files | Where-Object Name -match $mark[$g])
                if ($fit.Count -gt 1) { $fit = @($fit | Select-Object -First 1); Log "    Запускаю лише один файл: $($fit[0].Name)" }
                if ($fit) { Start-Installer $fit[0].FullName } else { Open-Site $Sites[$g] }
            }
        }
        'DIRECTX' {
            $setup  = $files | Where-Object Name -eq 'DXSETUP.exe' | Select-Object -First 1
            $redist = $files | Where-Object Name -like 'directx*redist*.exe' | Select-Object -First 1
            if ($setup) { Start-Installer $setup.FullName @('/silent') }
            elseif ($redist) {
                $tmp = Join-Path $env:TEMP 'ApexTune_DirectX'
                New-Item -ItemType Directory -Path $tmp -Force | Out-Null
                Start-Installer $redist.FullName @('/Q', "/T:`"$tmp`"")
                Start-Installer (Join-Path $tmp 'DXSETUP.exe') @('/silent')
                Remove-Item -LiteralPath $tmp -Recurse -Force -ErrorAction SilentlyContinue
            } else { Open-Site $Sites.DirectX }
        }
        'VCREDIST' {
            if (-not $files) { Open-Site $Sites.VCRedist; return }
            foreach ($f in $files) {
                # each generation has its own silent switches; the year comes from the path
                $rel = $f.FullName.Substring($SetupDir.Length)
                $p = if ($rel -match '2005') { @('/Q') }
                     elseif ($rel -match '2008') { @('/q') }
                     elseif ($rel -match '2010') { @('/q', '/norestart') }
                     elseif ($rel -match '2012|2013') { @('/q', '/norestart') }
                     else { @('/install', '/quiet', '/norestart') }
                Start-Installer $f.FullName $p
            }
        }
    }
}

function Invoke-Setup([string[]]$Keys) {
    $script:LogPath = Join-Path $LogDir "ApexTune_setup_$(Get-Date -Format 'yyyyMMdd_HHmmss').txt"
    $selected = @($SetupSteps | Where-Object { $_.K -in $Keys })
    $total = $selected.Count; $done = 0
    foreach ($s in $selected) {
        if (-not (Wait-JobControl)) { break }
        [Console]::Out.WriteLine("##P|$done|$total|RUN|$($s.T)"); [Console]::Out.Flush()
        try { Invoke-SetupStep $s } catch { Log "    Помилка: $($_.Exception.Message)" 'Red' }
        $done++
        [Console]::Out.WriteLine("##P|$done|$total|DONE|$($s.T)"); [Console]::Out.Flush()
    }

    if (Test-Path -LiteralPath "$($script:Ctl).cancel") { return }
    # once every step has been run, suggest moving on to the tweaks
    $script:DoneSteps = @(@($script:DoneSteps) + $Keys | Where-Object { $_ } | Select-Object -Unique)
    if ($script:DoneSteps.Count -ge $SetupSteps.Count) {
        $msg = "Усі кроки першого старту запущено. Перевірте в консолі, чи не було помилок.`n`nРадимо перезавантажити ПК, а потім налаштувати Windows твіками ApexTune.`n`nПерейти до твиків зараз?"
        if ((Show-Msg ($msg) ('ApexTune') ('YesNo') ('Information')) -eq 'Yes') { $script:OnSetup = $false }
        $script:DoneSteps = @()
    }
}

