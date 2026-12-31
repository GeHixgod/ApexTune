# Назва й видання Windows без опитування заліза
function Get-WindowsName {
    $os = if ($script:WinBuild -ge 22000) { 'Windows 11' } else { 'Windows 10' }
    $edition = switch ($script:EditionId) {
        'Professional' { 'Pro' } 'Core' { 'Home' } 'CoreSingleLanguage' { 'Home Single Language' }
        'ProfessionalWorkstation' { 'Pro for Workstations' } 'ProfessionalEducation' { 'Pro Education' }
        'EnterpriseS' { 'Enterprise LTSC' } 'IoTEnterprise' { 'IoT Enterprise' } 'IoTEnterpriseS' { 'IoT Enterprise LTSC' }
        default { $script:EditionId }
    }
    return "$os $edition".Trim()
}
function Get-HeaderInfo { "$(Get-WindowsName) $($script:WinLabel)" }

# Ноутбук чи стаціонарний ПК: тип системи та тип корпусу з BIOS.
# Батарею не враховуємо, бо ДБЖ на стаціонарному ПК теж виглядає як батарея.
function Test-Laptop {
    try {
        $cs = Get-ComputerSystemCached; if ($cs -and $cs.PCSystemType -eq 2) { return $true }
    } catch { }
    try {
        $types = @((Get-CimInstance Win32_SystemEnclosure -ErrorAction Stop).ChassisTypes)
        if ($types | Where-Object { $_ -in 8, 9, 10, 11, 14, 30, 31, 32 }) { return $true }
    } catch { }
    return $false
}

# ---------------------------------------------------------------------
#  ПЕРШИЙ СТАРТ: початкове налаштування чистої Windows
#  Файли лежать у папці Setup поруч зі скриптом (працює без інтернету)
# ---------------------------------------------------------------------
$SetupDir = Join-Path $Root 'Setup'

$SetupSteps = @(
    @{ K='REG';     Dir='1_Reg';     Ext='*.reg';                  T='1. Свої .reg-твіки';            D='Спершу показує, що кожен .reg із папки додасть, змінить і видалить, а потім питає про імпорт. Повернути, як було, можна в «Історії змін».' },
    @{ K='LAN';     Dir='2_LAN';     Ext='*.inf','*.exe','*.msi';  T='2. Драйвер мережі';             D='Папка з .inf встановлюється через pnputil, інсталятор .exe або .msi запускається як є. Працює без інтернету.' },
    @{ K='CHIPSET'; Dir='3_Chipset'; Ext='*.exe','*.msi';          T='3. Драйвери чипсета';           D='Визначає процесор (AMD чи Intel). Запускає інсталятор з папки, інакше відкриває сайт виробника.' },
    @{ K='GPU';     Dir='4_GPU';     Ext='*.exe';                  T='4. Драйвер відеокарти';         D='Визначає відеокарту (NVIDIA, AMD, Intel). Запускає відповідний файл з папки, інакше відкриває сайт.' },
    @{ K='DIRECTX'; Dir='5_DirectX'; Ext='*.exe';                  T='5. DirectX (June 2010)';        D='Автоматично завантажує офлайн-пакет Microsoft, розпаковує та встановлює додаткові бібліотеки для старих ігор.' },
    @{ K='VCREDIST';Dir='6_VCRedist';Ext='*.exe';                  T='6. Microsoft Visual C++ (x86 + x64)'; D='Перевіряє встановлені бібліотеки та автоматично завантажує відсутні пакети з офіційних серверів Microsoft.' }
)


# ---------------------------------------------------------------------
# Попередня перевірка компонентів і драйверів
# ---------------------------------------------------------------------
# Оцінка драйверів лише за тим, що реально видно на ПК. Чи є новіша версія,
# надійно визначити не можна, тому зелена галочка означає "встановлено й працює".
#   bad     - пристрій повідомляє про помилку або не знайдений
#   partial - базовий драйвер Windows замість фірмового, або драйвер відеокарти старший за рік
function Get-DriverStatus([string]$Kind, $Drivers, $ErrorIds) {
    $list = @(switch ($Kind) {
        'gpu'  { $Drivers | Where-Object { $_.DeviceClass -eq 'DISPLAY' -and $_.DeviceID -like 'PCI\*' } }
        'net'  { $Drivers | Where-Object { $_.DeviceClass -eq 'NET' -and ($_.DeviceID -like 'PCI\*' -or $_.DeviceID -like 'USB\*') } }
        'chip' { $Drivers | Where-Object { $_.DeviceClass -eq 'SYSTEM' -and $_.DeviceName -match '(?i)chipset|SMBus|GPIO|Serial IO|PSP|Management Engine|LPC' } }
    })
    if (-not $list.Count) {
        if ($Kind -eq 'chip') { return @{ State = 'unknown'; Text = 'Пристрої чипсета не розпізнано'; Url = $null } }
        return @{ State = 'bad'; Text = 'Пристрій не знайдено або драйвер не встановлено'; Url = $null }
    }

    $broken = @($list | Where-Object { $ErrorIds -contains $_.DeviceID })
    $branded = @($list | Where-Object { $_.DriverProviderName -and $_.DriverProviderName -notmatch 'Microsoft' })
    $d = if ($broken.Count) { $broken[0] } elseif ($branded.Count) { $branded[0] } else { $list[0] }
    # з кількох відеокарт показуємо ту, що потребує уваги
    if ($Kind -eq 'gpu' -and -not $broken.Count) {
        $weak = @($list | Where-Object { $_.DriverProviderName -match 'Microsoft' -or ($_.DriverDate -and $_.DriverDate -lt (Get-Date).AddYears(-1)) })
        if ($weak.Count) { $d = $weak[0] }
    }

    $date = if ($d.DriverDate) { ([datetime]$d.DriverDate).ToString('yyyy-MM-dd') } else { 'невідома' }
    $info = "$($d.DeviceName) — v$($d.DriverVersion), дата $date"
    $url = switch -Regex ("$($d.DeviceName) $($d.DriverProviderName)") {
        'NVIDIA'                     { 'https://www.nvidia.com/Download/index.aspx'; break }
        'AMD|Advanced Micro|Radeon'  { 'https://www.amd.com/en/support/download/drivers.html'; break }
        'Intel'                      { 'https://www.intel.com/content/www/us/en/download-center/home.html'; break }
        'Realtek'                    { 'https://www.realtek.com/Download/List?cate_id=584'; break }
        default                      { $null }
    }

    if ($broken.Count) { return @{ State = 'bad'; Text = "$info · Windows повідомляє про помилку пристрою"; Url = $url } }
    if ($Kind -eq 'gpu' -and $d.DriverProviderName -match 'Microsoft') {
        return @{ State = 'partial'; Text = "$info · Базовий драйвер Windows: встановіть драйвер виробника"; Url = $url }
    }
    if ($Kind -eq 'chip' -and -not $branded.Count) {
        return @{ State = 'partial'; Text = "$info · Лише базові драйвери Windows: радимо пакет чипсета"; Url = $url }
    }
    if ($Kind -eq 'gpu' -and $d.DriverDate -and $d.DriverDate -lt (Get-Date).AddYears(-1)) {
        return @{ State = 'partial'; Text = "$info · Драйверу понад рік: варто оновити"; Url = $url }
    }
    return @{ State = 'ok'; Text = "$info · Встановлено й працює"; Url = $url }
}

# П'ять результатів у порядку рядків на сторінці
function Get-SetupAudit {
    $total = 0; $found = 0
    foreach ($year in '2005','2008','2010','2012','2013','2015+') {
        foreach ($arch in 'x86','x64') {
            if ($arch -eq 'x64' -and -not [Environment]::Is64BitOperatingSystem) { continue }
            $total++
            if (Test-VCRuntimeInstalled $year $arch) { $found++ }
        }
    }
    @{ State = if ($found -eq $total) { 'ok' } elseif ($found) { 'partial' } else { 'bad' }; Text = "$found із $total пакетів встановлено" }

    $dirs = @((Join-Path $env:WINDIR 'System32'))
    if ([Environment]::Is64BitOperatingSystem) { $dirs += Join-Path $env:WINDIR 'SysWOW64' }
    $dll = 'D3DX9_43.dll','D3DX10_43.dll','D3DX11_43.dll','XAudio2_7.dll','XInput1_3.dll'
    $dxTotal = $dirs.Count * $dll.Count
    $dx = @(foreach ($dir in $dirs) { foreach ($n in $dll) { if (Test-Path -LiteralPath (Join-Path $dir $n)) { $n } } }).Count
    @{ State = if ($dx -eq $dxTotal) { 'ok' } elseif ($dx) { 'partial' } else { 'bad' }; Text = "Виявлено $dx із $dxTotal legacy-бібліотек" }

    $drivers = @(Get-CimInstance Win32_PnPSignedDriver -ErrorAction Stop)
    # код 22 = пристрій вимкнений користувачем, це не помилка
    $errorIds = @(Get-CimInstance Win32_PnPEntity -Filter 'ConfigManagerErrorCode <> 0 AND ConfigManagerErrorCode <> 22' -ErrorAction SilentlyContinue | ForEach-Object { $_.DeviceID })
    foreach ($kind in 'gpu','chip','net') { Get-DriverStatus $kind $drivers $errorIds }
}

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
    $script:SiteOpened = $true
    foreach ($u in $Urls) { Log "    Відкриваю: $u" 'Yellow'; Start-Process $u }
}

function Select-Vendor([string]$What, [string[]]$Options) {
    if ($script:Ctl) {
        $c = Show-Msg "Не вдалося визначити $What. Оберіть виробника:" 'ApexTune' ('Choice:' + ($Options -join '|')) 'Question'
        if ($c -in $Options) { return $c }
        return
    }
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
        if (-not (Test-GuiAlive)) { return $null }
        Start-Sleep -Milliseconds 200
    }
    $vendor = (Get-Content -LiteralPath $responsePath -Raw -ErrorAction SilentlyContinue).Trim()
    Remove-Item -LiteralPath $responsePath -Force -ErrorAction SilentlyContinue
    if ($vendor -in @('NVIDIA','AMD','Intel')) { return $vendor }
    return $null
}

# Папки Setup в архіві немає: вона з'являється, коли людина береться за налаштування.
# Готовий .reg кладемо лише разом із новою папкою 1_Reg: якщо його потім видалити, він не повернеться.
function Initialize-SetupFolder {
    $assets = Join-Path $Root 'App\Assets\Setup'
    foreach ($s in $SetupSteps) {
        $dir = Join-Path $SetupDir $s.Dir
        if (Test-Path -LiteralPath $dir) { continue }
        $null = New-Item -ItemType Directory -Path $dir -Force -ErrorAction Stop
        if ($s.K -eq 'REG') { Copy-Item -Path (Join-Path $assets '*.reg') -Destination $dir -ErrorAction Stop }
        if ($s.K -eq 'VCREDIST') { foreach ($y in '2005', '2008', '2010', '2012', '2013', '2015+') { $null = New-Item -ItemType Directory -Path (Join-Path $dir $y) -Force } }
    }
    $about = Join-Path $SetupDir 'README.txt'
    if (-not (Test-Path -LiteralPath $about)) { Copy-Item -LiteralPath (Join-Path $assets 'README.txt') -Destination $about }
}

function Get-SetupFiles($Step) {
    $dir = Join-Path $SetupDir $Step.Dir
    if (-not (Test-Path -LiteralPath $dir)) { return }
    foreach ($ext in $Step.Ext) { Get-ChildItem -LiteralPath $dir -Filter $ext -File -Recurse -ErrorAction SilentlyContinue }
}

# Хід поточного кроку для головного вікна: рядок ##S|крок|стан|відсоток|текст.
# Стани: wait, run, done, warn, fail, skip, later. Частка: скільки зроблено з теперішньої частини кроку, від 0 до 1
function Send-SetupState([string]$Key, [string]$State, [int]$Percent = 0, [string]$Text = '') {
    if (-not $script:Ctl) { return }
    [Console]::Out.WriteLine("##S|$Key|$State|$Percent|$(($Text -replace '\s+', ' ').Trim())"); [Console]::Out.Flush()
}
function Send-SetupProgress([string]$Text, [double]$Part = 0) {
    if (-not $script:SetupKey) { return }
    $all = [Math]::Max(1, [int]$script:SubTotal)
    Send-SetupState $script:SetupKey 'run' ([Math]::Min(99, [int][Math]::Floor(100 * ([int]$script:SubDone + $Part) / $all))) $Text
}

function Start-Installer([string]$Path, [string[]]$Params = @()) {
    Log "  > $(Split-Path $Path -Leaf)"
    Send-SetupProgress "Працює інсталятор $(Split-Path $Path -Leaf)" 0.7
    $a = @{ Wait = $true; PassThru = $true; WorkingDirectory = (Split-Path $Path -Parent) }
    if ($Path -like '*.msi') { $a.FilePath = 'msiexec.exe'; $a.ArgumentList = @('/i', "`"$Path`"") + $Params }
    else { $a.FilePath = $Path; if ($Params.Count) { $a.ArgumentList = $Params } }
    $p = Start-Process @a
    switch ($p.ExitCode) {
        0       { Log '    Готово.' 'Green'; return $true }
        3010    { Log '    Готово, потрібне перезавантаження.' 'Yellow'; return $true }
        1641    { Log '    Інсталятор ініціював перезавантаження.' 'Yellow'; return $true }
        1638    { Log '    Уже встановлена новіша версія.' 'DarkGray'; return $true }
        1602    {
            # VC Redistributable may return 1602 when setup is cancelled or interrupted.
            # Never report this as success; verify the runtime registration first.
            if ($Path -match 'VC_([^_]+)_(x86|x64)\.exe$') {
                $year = $Matches[1]; $arch = $Matches[2]
                if (Test-VCRuntimeInstalled $year $arch) {
                    Log "    Інсталятор повернув 1602, але Visual C++ $year $arch присутній у системі — вважаю компонент встановленим." 'Green'
                    return $true
                }
            }
            Log '    Встановлення скасовано інсталятором (код 1602). Компонент не підтверджено.' 'DarkYellow'
            return $false
        }
        default { Log "    Код завершення: $($p.ExitCode). Компонент не підтверджено як встановлений." 'DarkYellow'; return $false }
    }
}


# Завантаження інсталяторів лише з офіційних серверів Microsoft.
$script:SetupDownloadDir = Join-Path $SetupDir 'Downloads'

function Resolve-MicrosoftDownloadUrl([string]$DownloadId, [string]$FileName) {
    try {
        [Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12
        foreach ($pageUrl in @("https://www.microsoft.com/en-us/download/confirmation.aspx?id=$DownloadId", "https://www.microsoft.com/en-us/download/details.aspx?id=$DownloadId")) {
            $page = Invoke-WebRequest -Uri $pageUrl -UseBasicParsing -ErrorAction Stop
            $content = ([System.Net.WebUtility]::HtmlDecode($page.Content) -replace '\\/', '/')
            $matches = [regex]::Matches($content, '(?i)https?://download\.microsoft\.com/[^"''\s<>]+')
            foreach ($m in $matches) {
                $candidate = $m.Value.TrimEnd(')', ',', ';')
                if ($candidate -match [regex]::Escape($FileName)) { return $candidate }
            }
        }
    } catch { Log "    Не вдалося отримати пряме посилання з Microsoft Download Center: $($_.Exception.Message)" 'DarkYellow' }
    return $null
}

# Завантаження з видимим ходом: спершу BITS, а якщо він недоступний, звичайний запит
function Receive-SetupFile([string]$Url, [string]$Path, [string]$Name) {
    $say = {
        param([long]$Got, [long]$All)
        if ($All -gt 0) { Send-SetupProgress "Завантажую ${Name}: $(Format-Size $Got) з $(Format-Size $All)" (0.6 * $Got / $All) } else { Send-SetupProgress "Завантажую ${Name}: $(Format-Size $Got)" 0.1 }
    }
    $stopped = { $script:Ctl -and (Test-Path -LiteralPath "$($script:Ctl).cancel") }
    Send-SetupProgress "Завантажую $Name"
    $job = $null
    try {
        $job = Start-BitsTransfer -Source $Url -Destination $Path -TransferType Download -Asynchronous -ErrorAction Stop
        $last = -1L; $moved = Get-Date
        while ($true) {
            $now = Get-BitsTransfer -JobId $job.JobId -ErrorAction Stop
            $state = [string]$now.JobState; $got = [long]$now.BytesTransferred
            if ($state -eq 'Transferred') { Complete-BitsTransfer -BitsJob $now -ErrorAction Stop; $job = $null; return }
            if ($state -in 'Error', 'Cancelled', 'Suspended') { throw "BITS: $state $($now.ErrorDescription)" }
            if ($got -ne $last) { $last = $got; $moved = Get-Date }
            elseif (((Get-Date) - $moved).TotalSeconds -gt 45) { throw 'BITS: немає руху' }
            if (& $stopped) { throw 'Скасовано.' }
            # розмір ще невідомий: BITS повертає найбільше можливе число
            & $say $got $(if ([double]$now.BytesTotal -lt 1TB) { [long]$now.BytesTotal } else { 0 })
            Start-Sleep -Milliseconds 500
        }
    } catch {
        if (& $stopped) { throw 'Скасовано.' }
        Log '    BITS недоступний, використовую WebRequest...' 'DarkGray'
    } finally { if ($job) { try { Get-BitsTransfer -JobId $job.JobId -ErrorAction Stop | Remove-BitsTransfer -ErrorAction Stop } catch { } } }
    $ask = [Net.WebRequest]::Create($Url); $ask.Timeout = 30000
    if ($ask -is [Net.HttpWebRequest]) { $ask.UserAgent = 'ApexTune'; $ask.ReadWriteTimeout = 60000 }
    $answer = $ask.GetResponse(); $from = $null; $to = $null
    try {
        $from = $answer.GetResponseStream(); $to = [IO.File]::Create($Path)
        $buffer = New-Object byte[] 262144; [long]$got = 0; $shown = [Diagnostics.Stopwatch]::StartNew()
        while (($n = $from.Read($buffer, 0, $buffer.Length)) -gt 0) {
            $to.Write($buffer, 0, $n); $got += $n
            if ($shown.ElapsedMilliseconds -lt 500) { continue }
            if (& $stopped) { throw 'Скасовано.' }
            & $say $got ([long]$answer.ContentLength); $shown.Restart()
        }
        if ($answer.ContentLength -gt 0 -and $got -ne $answer.ContentLength) { throw 'Завантажений файл порожній або неповний.' }
    } finally { foreach ($x in $to, $from, $answer) { if ($x) { $x.Dispose() } } }
}

function Get-OfficialSetupFile([string]$Name, [string]$Url, [long]$MinBytes = 100KB) {
    if (-not (Test-Path -LiteralPath $script:SetupDownloadDir)) {
        New-Item -ItemType Directory -Path $script:SetupDownloadDir -Force | Out-Null
    }
    $target = Join-Path $script:SetupDownloadDir $Name
    if ($Url -match '^MDC:(\d+):(.+)$') { $Url = Resolve-MicrosoftDownloadUrl $Matches[1] $Matches[2] }
    if (-not $Url) { Log "    Не вдалося отримати офіційне посилання для $Name." 'Red'; return $null }
    if (Test-Path -LiteralPath $target) {
        $sig = Get-AuthenticodeSignature -LiteralPath $target
        if ((Get-Item -LiteralPath $target).Length -ge $MinBytes -and $sig.Status -eq 'Valid' -and $sig.SignerCertificate.Subject -match 'Microsoft') {
            Log "    Використовую кеш: $Name" 'DarkGray'
            return $target
        }
        Remove-Item -LiteralPath $target -Force -ErrorAction SilentlyContinue
    }

    $part = "$target.download"
    Remove-Item -LiteralPath $part -Force -ErrorAction SilentlyContinue
    Log "    Завантажую $Name з Microsoft..." 'Cyan'
    try {
        try { [Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12 } catch { }
        Receive-SetupFile $Url $part $Name
        if (-not (Test-Path -LiteralPath $part) -or (Get-Item -LiteralPath $part).Length -lt $MinBytes) {
            throw 'Завантажений файл порожній або неповний.'
        }
        $sig = Get-AuthenticodeSignature -LiteralPath $part
        if ($sig.Status -ne 'Valid' -or $sig.SignerCertificate.Subject -notmatch 'Microsoft') {
            throw "Не вдалося підтвердити цифровий підпис Microsoft (стан: $($sig.Status)). Файл не буде запущено."
        }
        Move-Item -LiteralPath $part -Destination $target -Force
        Log "    Завантаження перевірено: цифровий підпис Microsoft дійсний." 'Green'
        return $target
    } catch {
        Remove-Item -LiteralPath $part -Force -ErrorAction SilentlyContinue
        Log "    Не вдалося завантажити $Name : $($_.Exception.Message)" 'Red'
        return $null
    }
}

function Test-VCRuntimeInstalled([string]$Year, [string]$Arch) {
    # Check both registry views. On 64-bit Windows the x86 v14 runtime is
    # commonly registered in the 32-bit view (WOW6432Node), not the native view.
    $views = @([Microsoft.Win32.RegistryView]::Registry32)
    if ([Environment]::Is64BitOperatingSystem) { $views += [Microsoft.Win32.RegistryView]::Registry64 }

    foreach ($view in $views) {
        $base = $null
        try {
            $base = [Microsoft.Win32.RegistryKey]::OpenBaseKey([Microsoft.Win32.RegistryHive]::LocalMachine, $view)
            if ($Year -eq '2015+') {
                $key = $base.OpenSubKey("SOFTWARE\Microsoft\VisualStudio\14.0\VC\Runtimes\$Arch")
                if ($key) {
                    try {
                        $installed = $key.GetValue('Installed', 0)
                        if ([int]$installed -eq 1) { return $true }
                    } finally { $key.Dispose() }
                }
                continue
            }

            $uninstall = $base.OpenSubKey('SOFTWARE\Microsoft\Windows\CurrentVersion\Uninstall')
            if (-not $uninstall) { continue }
            try {
                foreach ($subName in $uninstall.GetSubKeyNames()) {
                    $entry = $uninstall.OpenSubKey($subName)
                    if (-not $entry) { continue }
                    try {
                        $display = [string]$entry.GetValue('DisplayName', '')
                        if ($display -notmatch '(?i)Microsoft Visual C\+\+.*' -or $display -notmatch [regex]::Escape($Year)) { continue }
                        if ($Arch -eq 'x86' -and $view -eq [Microsoft.Win32.RegistryView]::Registry32) { return $true }
                        if ($Arch -eq 'x64' -and $view -eq [Microsoft.Win32.RegistryView]::Registry64) { return $true }
                        # Some legacy entries explicitly identify architecture in DisplayName.
                        if ($Arch -eq 'x86' -and $display -match '(?i)x86|32-bit') { return $true }
                        if ($Arch -eq 'x64' -and $display -match '(?i)x64|64-bit') { return $true }
                    } finally { $entry.Dispose() }
                }
            } finally { $uninstall.Dispose() }
        } catch {
            # A registry view may be unavailable on 32-bit Windows; continue with the other view.
        } finally {
            if ($base) { $base.Dispose() }
        }
    }
    return $false
}

function Install-VCRuntimePackage([string]$Year, [string]$Arch, [string]$Url, [string[]]$Keys) {
    if (Test-VCRuntimeInstalled $Year $Arch) {
        Log "    Visual C++ $Year $Arch вже встановлено — пропускаю." 'DarkGray'
        return
    }
    $name = "VC_$($Year)_$($Arch).exe"
    $path = Get-OfficialSetupFile $name $Url 200KB
    if ($path) { Start-Installer $path $Keys }
}

function Install-DirectXJune2010($LocalFiles) {
    $dxSetup = @($LocalFiles | Where-Object Name -ieq 'DXSETUP.exe' | Select-Object -First 1)
    if ($dxSetup.Count) { Start-Installer $dxSetup[0].FullName @('/silent'); return }
    $redist = @($LocalFiles | Where-Object Name -like 'directx*redist*.exe' | Select-Object -First 1)
    if (-not $redist.Count) {
        # Official Microsoft Download Center package (June 2010 offline redist).
        $url = 'https://download.microsoft.com/download/8/4/a/84a35bf1-dafe-4ae8-82af-ad2ae20b6b14/directx_Jun2010_redist.exe'
        $downloaded = Get-OfficialSetupFile 'directx_Jun2010_redist.exe' $url 50MB
        if (-not $downloaded) {
            Log '    Автоматичне завантаження DirectX не вдалося. Перевірте інтернет або покладіть офлайн-пакет у Setup\5_DirectX.' 'Yellow'
            return
        }
        $redist = @([pscustomobject]@{ FullName = $downloaded })
    }
    $tmp = Join-Path $env:TEMP ('ApexTune_DirectX_' + [guid]::NewGuid().ToString('N'))
    New-Item -ItemType Directory -Path $tmp -Force | Out-Null
    try {
        Log '    Розпаковую пакет DirectX...' 'Cyan'
        Send-SetupProgress 'Розпаковую пакет DirectX' 0.6
        $extract = Start-Process -FilePath $redist[0].FullName -ArgumentList @('/Q', "/T:$tmp") -Wait -PassThru
        if ($extract.ExitCode -ne 0) { throw "Помилка розпакування DirectX (код $($extract.ExitCode))." }
        $setupExe = Join-Path $tmp 'DXSETUP.exe'
        if (-not (Test-Path -LiteralPath $setupExe)) { throw 'У пакеті не знайдено DXSETUP.exe.' }
        Start-Installer $setupExe @('/silent')
    } catch { Log "    DirectX: $($_.Exception.Message)" 'Red' }
    finally { Remove-Item -LiteralPath $tmp -Recurse -Force -ErrorAction SilentlyContinue }
}

function Install-VisualCRuntimes($LocalFiles) {
    # Локальні пакети з Setup\6_VCRedist мають пріоритет над мережевими.
    $local = @($LocalFiles)
    $map = @(
        @{ Year='2005'; Arch='x86'; Pattern='*2005*x86*.exe'; Url=$null; Args=@('/Q') },
        @{ Year='2005'; Arch='x64'; Pattern='*2005*x64*.exe'; Url=$null; Args=@('/Q') },
        @{ Year='2008'; Arch='x86'; Pattern='*2008*x86*.exe'; Url='https://download.microsoft.com/download/5/D/8/5D8C65CB-C849-4025-8E95-C3966CAFD8AE/vcredist_x86.exe'; Args=@('/q') },
        @{ Year='2008'; Arch='x64'; Pattern='*2008*x64*.exe'; Url='https://download.microsoft.com/download/5/D/8/5D8C65CB-C849-4025-8E95-C3966CAFD8AE/vcredist_x64.exe'; Args=@('/q') },
        @{ Year='2010'; Arch='x86'; Pattern='*2010*x86*.exe'; Url='https://download.microsoft.com/download/1/6/5/165255E7-1014-4D0A-B094-B6A430A6BFFC/vcredist_x86.exe'; Args=@('/q','/norestart') },
        @{ Year='2010'; Arch='x64'; Pattern='*2010*x64*.exe'; Url='https://download.microsoft.com/download/1/6/5/165255E7-1014-4D0A-B094-B6A430A6BFFC/vcredist_x64.exe'; Args=@('/q','/norestart') },
        @{ Year='2012'; Arch='x86'; Pattern='*2012*x86*.exe'; Url='https://download.microsoft.com/download/1/6/B/16B06F60-3B20-4FF2-B699-5E9B7962F9AE/VSU_4/vcredist_x86.exe'; Args=@('/q','/norestart') },
        @{ Year='2012'; Arch='x64'; Pattern='*2012*x64*.exe'; Url='https://download.microsoft.com/download/1/6/B/16B06F60-3B20-4FF2-B699-5E9B7962F9AE/VSU_4/vcredist_x64.exe'; Args=@('/q','/norestart') },
        @{ Year='2013'; Arch='x86'; Pattern='*2013*x86*.exe'; Url='https://aka.ms/highdpimfc2013x86enu'; Args=@('/install','/quiet','/norestart') },
        @{ Year='2013'; Arch='x64'; Pattern='*2013*x64*.exe'; Url='https://aka.ms/highdpimfc2013x64enu'; Args=@('/install','/quiet','/norestart') },
        @{ Year='2015+'; Arch='x86'; Pattern='*2015*x86*.exe'; Url='https://aka.ms/vc14/vc_redist.x86.exe'; Args=@('/install','/quiet','/norestart') },
        @{ Year='2015+'; Arch='x64'; Pattern='*2015*x64*.exe'; Url='https://aka.ms/vc14/vc_redist.x64.exe'; Args=@('/install','/quiet','/norestart') }
    )
    $script:SubTotal = $map.Count; $script:SubDone = -1
    foreach ($item in $map) {
        $script:SubDone++
        if ($script:Ctl -and (Test-Path -LiteralPath "$($script:Ctl).cancel")) { return }
        Send-SetupProgress "Visual C++ $($item.Year) $($item.Arch)"
        if ($item.Year -eq '2005') {
            $candidate = @($local | Where-Object { $_.FullName -match '2005' -and $_.Name -match $item.Arch }) | Select-Object -First 1
            if (Test-VCRuntimeInstalled '2005' $item.Arch) { Log "    Visual C++ 2005 $($item.Arch) вже встановлено — пропускаю." 'DarkGray' }
            elseif ($candidate) { Start-Installer $candidate.FullName $item.Args }
            else {
                $file2005 = if ($item.Arch -eq 'x64') { 'vcredist_x64.exe' } else { 'vcredist_x86.exe' }
                $url2005 = Get-OfficialSetupFile "VC_2005_$($item.Arch).exe" "MDC:26347:$file2005" 150KB
                if ($url2005) { Start-Installer $url2005 $item.Args }
            }
            continue
        }
        $candidate = @($local | Where-Object { $_.FullName -match [regex]::Escape($item.Year.Replace('+','')) -and $_.Name -match $item.Arch } | Select-Object -First 1)
        if ($candidate.Count) {
            if (Test-VCRuntimeInstalled $item.Year $item.Arch) { Log "    Visual C++ $($item.Year) $($item.Arch) вже встановлено — пропускаю." 'DarkGray' }
            else { Start-Installer $candidate[0].FullName $item.Args }
        } else {
            Install-VCRuntimePackage $item.Year $item.Arch $item.Url $item.Args
        }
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
            Send-SetupProgress 'Чекаю на вашу відповідь'
            # головне вікно покаже, що кожен файл додасть, змінить і видалить
            if ((Show-Msg (@($files | ForEach-Object { $_.FullName }) -join "`n") 'ApexTune' 'Reg' 'Question') -ne 'Yes') { Log '    Імпорт пропущено.' 'DarkGray'; $script:StepSkipped = 'Імпорт пропущено'; return }
            $failed = 0; $saved = 0; $script:SubTotal = $files.Count; $script:SubDone = -1
            $backup = Join-Path $BackupRoot "Backup_$(Get-Date -Format 'yyyyMMdd_HHmmss')"; $null = New-Item -ItemType Directory -Path $backup -Force
            $script:UndoPath = Join-Path $backup 'undo.csv'; $script:RegLost = @(); $script:RunFirst = @($script:Results | Where-Object { $_ }).Count
            Save-UndoRun $backup $false
            foreach ($f in $files) {
                $script:SubDone++; Send-SetupProgress "Імпортую $($f.Name)"
                # журнал відкату пишемо до імпорту: якщо роботу обірвуть, буде що повертати
                try { $saved += (Save-RegUndo $f.FullName "REG:$($f.Name)").Rows.Count; Save-UndoRun $backup $false } catch {
                    Log "    Не вдалося підготувати відкат для $($f.Name): $($_.Exception.GetBaseException().Message)"
                    if ((Show-Msg "Не вдалося записати, що саме змінить $($f.Name), тому повернути його через «Історію змін» не вийде.`n`n$($_.Exception.GetBaseException().Message)`n`nІмпортувати цей файл усе одно?" 'ApexTune' 'YesNo' 'Warning') -ne 'Yes') { Log "    Пропущено: $($f.Name)" 'DarkYellow'; continue }
                }
                reg.exe import "$($f.FullName)"
                if ($LASTEXITCODE -ne 0) { $failed++; Log "    Помилка імпорту: $($f.Name)" 'Red' }
            }
            Save-UndoRun $backup $true; $script:UndoPath = $null
            if ($saved) { Log '    Повернути, як було, можна в «Налаштування» → «Історія змін».' }
            if ($failed -eq 0) {
                $msg = "Реєстр імпортовано. Тепер можна вмикати інтернет.$(if ($saved) { ' Повернути, як було, можна в «Історії змін».' })`n`nЯкщо мережа не з'являється, виконайте крок 2 (драйвер мережі)."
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
                Send-SetupProgress 'Windows встановлює драйвери з папки' 0.3
                pnputil.exe /add-driver (Join-Path (Join-Path $SetupDir $Step.Dir) '*.inf') /subdirs /install
                # 3010 і 1641: треба перезавантажити; 259: такі самі або новіші драйвери вже стоять
                switch ($LASTEXITCODE) {
                    0       { Log '    Драйвери встановлено.' 'Green' }
                    { $_ -in 3010, 1641 } { Log '    Драйвери встановлено. Перезавантажте ПК, щоб вони запрацювали.' 'Green' }
                    259     { Log '    Нових драйверів немає: для пристроїв цього ПК такі самі або новіші вже встановлено.' }
                    default { Log "    Windows не встановила драйвери (pnputil, код $LASTEXITCODE)." 'Red' }
                }
            } else { $script:SubTotal = $files.Count; $script:SubDone = -1; foreach ($f in $files) { $script:SubDone++; Start-Installer $f.FullName } }
        }
        'CHIPSET' {
            $cpu = $hw.Cpu
            if (-not $cpu) { $cpu = Select-Vendor 'процесор' 'AMD', 'Intel' }
            if (-not $cpu) { return $false }
            Log "    Процесор: $cpu"
            # skip an installer that is clearly for the other vendor
            $other = if ($cpu -eq 'AMD') { 'intel' } else { 'amd' }
            $fit = @($files | Where-Object Name -notmatch $other)
            if ($fit) {
                $script:SubTotal = $fit.Count; $script:SubDone = -1
                $results = @($fit | ForEach-Object { $script:SubDone++; Start-Installer $_.FullName })
                return ($results.Count -gt 0 -and @($results | Where-Object { $_ -eq $false }).Count -eq 0)
            } else {
                Open-Site $Sites["Chipset$cpu"]
                return $false
            }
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
        'DIRECTX' { Install-DirectXJune2010 $files }
        'VCREDIST' { Install-VisualCRuntimes $files }
    }
}

# Продовження першого старту після перезавантаження.
$script:SetupResumePath = Join-Path $DataDir 'SetupResume.json'

$script:SetupResumeTaskName = 'ApexTune-ContinueSetup'

function Register-SetupResumeStartup {
    try {
        $powerShell = Join-Path $PSHOME 'powershell.exe'
        $scriptPath = Join-Path $Root 'ApexTune.ps1'
        $action = New-ScheduledTaskAction -Execute $powerShell -Argument "-NoProfile -ExecutionPolicy Bypass -WindowStyle Hidden -File `"$scriptPath`" -AutoResume"
        $trigger = New-ScheduledTaskTrigger -AtLogOn -User "$env:USERDOMAIN\$env:USERNAME"
        $principal = New-ScheduledTaskPrincipal -UserId "$env:USERDOMAIN\$env:USERNAME" -LogonType Interactive -RunLevel Highest
        $settings = New-ScheduledTaskSettingsSet -StartWhenAvailable -ExecutionTimeLimit (New-TimeSpan -Hours 2)
        Register-ScheduledTask -TaskName $script:SetupResumeTaskName -Action $action -Trigger $trigger -Principal $principal -Settings $settings -Description 'ApexTune: автоматичне продовження встановлення після перезавантаження' -Force -ErrorAction Stop | Out-Null
        Log 'Автозапуск продовження зареєстровано у Планувальнику завдань.' 'Green'
        return $true
    } catch {
        Log "Не вдалося зареєструвати автоматичне продовження: $($_.Exception.Message)" 'Red'
        return $false
    }
}

function Unregister-SetupResumeStartup {
    try {
        if (Get-ScheduledTask -TaskName $script:SetupResumeTaskName -ErrorAction SilentlyContinue) {
            Unregister-ScheduledTask -TaskName $script:SetupResumeTaskName -Confirm:$false -ErrorAction Stop
        }
    } catch {
        Log "Не вдалося видалити завдання автозапуску: $($_.Exception.Message)" 'DarkYellow'
    }
}

function Save-SetupResume([string[]]$Keys) {
    $remaining = @($Keys | Where-Object { $_ -and $_ -ne 'CHIPSET' } | Select-Object -Unique)
    if (-not $remaining.Count) { return $false }
    $payload = [ordered]@{
        App = 'ApexTune'
        Created = (Get-Date).ToString('o')
        Root = $Root
        Remaining = $remaining
    }
    $parent = Split-Path -Parent $script:SetupResumePath
    $null = New-Item -ItemType Directory -Path $parent -Force
    $payload | ConvertTo-Json -Depth 4 | Set-Content -LiteralPath $script:SetupResumePath -Encoding UTF8
    return $true
}

function Get-SetupResume {
    if (-not (Test-Path -LiteralPath $script:SetupResumePath)) { return $null }
    try {
        $data = Get-Content -LiteralPath $script:SetupResumePath -Raw -ErrorAction Stop | ConvertFrom-Json -ErrorAction Stop
        if ($data.App -ne 'ApexTune' -or -not $data.Remaining) { return $null }
        return @($data.Remaining | Where-Object { $_ -in @($SetupSteps | ForEach-Object { $_.K }) })
    } catch {
        Log "Не вдалося прочитати контрольну точку продовження: $($_.Exception.Message)" 'DarkYellow'
        return $null
    }
}

function Invoke-Setup([string[]]$Keys) {
    $script:LogPath = Join-Path $LogDir "ApexTune_setup_$(Get-Date -Format 'yyyyMMdd_HHmmss').txt"
    $selected = @($SetupSteps | Where-Object { $_.K -in $Keys })
    try { Initialize-SetupFolder } catch { Log "    Не вдалося створити папку Setup: $($_.Exception.Message)" 'DarkYellow' }
    $total = $selected.Count; $done = 0
    for ($i = 0; $i -lt $selected.Count; $i++) {
        $s = $selected[$i]
        if (-not (Wait-JobControl)) { break }
        [Console]::Out.WriteLine("##P|$done|$total|RUN|$($s.T)"); [Console]::Out.Flush()
        # Зберігаємо контрольну точку ДО запуску інсталятора: деякі пакети чипсета
        # можуть самостійно ініціювати перезавантаження (код 1641).
        $checkpointSaved = $false
        if ($s.K -eq 'CHIPSET' -and $i -lt ($selected.Count - 1)) {
            $remainingKeys = @($selected[($i + 1)..($selected.Count - 1)] | ForEach-Object { $_.K })
            $checkpointSaved = Save-SetupResume $remainingKeys
        }
        Start-Step
        $script:SetupKey = $s.K; $script:SubTotal = 1; $script:SubDone = 0; $script:SiteOpened = $false; $script:StepSkipped = ''
        Send-SetupState $s.K 'run'
        try { $stepResult = Invoke-SetupStep $s } catch { $stepResult = $false; Log "    Помилка: $($_.Exception.Message)" 'Red' }
        $script:SetupKey = ''
        if ($script:StepErrors) { Send-SetupState $s.K 'fail' 100 $script:StepErrors[0] }
        elseif ($script:StepSkipped) { Send-SetupState $s.K 'skip' 100 $script:StepSkipped }
        elseif ($script:SiteOpened) { Send-SetupState $s.K 'warn' 100 'Відкрито сайт: завантажте драйвер і встановіть його самі' }
        elseif ($script:StepWarnings) { Send-SetupState $s.K 'warn' 100 $script:StepWarnings[0] }
        else { Send-SetupState $s.K 'done' 100 }
        $done++
        [Console]::Out.WriteLine("##P|$done|$total|DONE|$($s.T)"); [Console]::Out.Flush()

        # Після встановлення чипсета зберігаємо решту вибраних кроків.
        # Якщо користувач перезавантажить ПК пізніше, продовження буде доступне в меню.
        if ($s.K -eq 'CHIPSET' -and $i -lt ($selected.Count - 1)) {
            if ($checkpointSaved -and $stepResult -eq $true) {
                foreach ($k in $remainingKeys) { Send-SetupState $k 'later' }
                $msg = "Драйвер чипсета оброблено. Для коректного застосування змін рекомендується перезавантажити ПК.`n`nПерезавантажити зараз?`n`nЯкщо вибрати «Ні», контрольна точка залишиться збереженою — після перезапуску відкрийте ApexTune і натисніть «Продовжити встановлення»."
                if ((Show-Msg ($msg) ('ApexTune') ('YesNo') ('Question')) -eq 'Yes') {
                    if (Register-SetupResumeStartup) {
                        Log 'Користувач погодився на перезавантаження. ApexTune автоматично продовжить роботу після входу в Windows.' 'Yellow'
                        Restart-Computer -Force
                        return
                    } else {
                        [void](Show-Msg 'Не вдалося налаштувати автоматичний запуск. Перезавантаження скасовано, щоб не втратити продовження. Після усунення проблеми можна запустити ApexTune вручну.' 'ApexTune' 'OK' 'Warning')
                        return
                    }
                } else {
                    if (Register-SetupResumeStartup) {
                        Log 'Перезавантаження відкладено. ApexTune автоматично відкриється під час наступного входу до Windows і продовжить встановлення.' 'Yellow'
                        [void](Show-Msg 'Добре. ApexTune автоматично запуститься під час наступного входу до Windows та продовжить встановлення зі збереженого місця. Перезавантажте ПК, коли буде зручно.' 'ApexTune' 'OK' 'Information')
                    } else {
                        Log 'Не вдалося налаштувати автоматичний запуск. Контрольна точка збережена; продовження після наступного запуску Windows не гарантовано.' 'Red'
                        [void](Show-Msg 'Не вдалося налаштувати автоматичний запуск ApexTune. Контрольна точка збережена, але після перезапуску програму доведеться відкрити вручну.' 'ApexTune' 'OK' 'Warning')
                    }
                    return
                }
            } elseif ($checkpointSaved) {
                Remove-Item -LiteralPath $script:SetupResumePath -Force -ErrorAction SilentlyContinue
                Log 'Контрольну точку прибрано: встановлення чипсета не підтверджено.' 'DarkYellow'
            }
        }
    }

    if (Test-Path -LiteralPath "$($script:Ctl).cancel") { return }
    # Видаляємо контрольну точку лише після завершення збереженого набору кроків.
    if ($script:SetupResumePath -and (Test-Path -LiteralPath $script:SetupResumePath)) {
        $savedKeys = @(Get-SetupResume)
        if ($savedKeys.Count -and ((@($Keys) -join ',') -eq ($savedKeys -join ','))) {
            try { Remove-Item -LiteralPath $script:SetupResumePath -Force -ErrorAction Stop } catch { Log "Не вдалося очистити контрольну точку: $($_.Exception.Message)" 'DarkYellow' }
            Unregister-SetupResumeStartup
        }
    }
    $script:DoneSteps = @(@($script:DoneSteps) + $Keys | Where-Object { $_ } | Select-Object -Unique)
    if ($script:DoneSteps.Count -ge $SetupSteps.Count) {
        $msg = "Усі кроки першого старту запущено. Перевірте в консолі, чи не було помилок.`n`nРадимо перезавантажити ПК, а потім налаштувати Windows твіками ApexTune.`n`nПерейти до твиків зараз?"
        if ((Show-Msg ($msg) ('ApexTune') ('YesNo') ('Information')) -eq 'Yes') { $script:OnSetup = $false }
        $script:DoneSteps = @()
    }
}

