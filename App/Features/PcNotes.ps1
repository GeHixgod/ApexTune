# Попередження саме для цього ПК: лише тоді, коли збіг справді знайдено. Усе тут читається миттєво.

# Сеанс віддаленого робочого стола
function Test-RemoteSession {
    try { return (New-NativeType 'Screen' @(, @('user32.dll', 'GetSystemMetrics', [int], @([int]))))::GetSystemMetrics(0x1000) -ne 0 } catch { return $false }
}

# ПК, яким керує робота чи навчання: домен або служба керування пристроями
function Test-ManagedPc {
    if (Get-RegValue 'HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Group Policy\State\Machine' 'Distinguished-Name') { return $true }
    try {
        $all = Open-RegKey 'HKLM:\SOFTWARE\Microsoft\Enrollments'
        if (-not $all) { return $false }
        try { $ids = $all.GetSubKeyNames() } finally { $all.Close() }
        foreach ($id in $ids) {
            $path = "HKLM:\SOFTWARE\Microsoft\Enrollments\$id"
            if ((Get-RegValue $path 'ProviderID') -eq 'MS DM Server' -and (Get-RegValue $path 'EnrollmentState') -eq 1) { return $true }
        }
    } catch { }
    return $false
}

# Папки людини, які зараз лежать у OneDrive
function Get-OneDriveFolders {
    $names = [ordered]@{ 'Desktop' = 'Робочий стіл'; 'Personal' = 'Документи'; 'My Pictures' = 'Зображення' }
    foreach ($n in $names.Keys) { if ([string](Get-RegValue 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Explorer\User Shell Folders' $n) -match '\\OneDrive[^\\]*(\\|$)') { $names[$n] } }
}

# Ключ твіку -> чому саме на цьому ПК варто подумати
function Get-PcNotes([string]$Cpu = [string](Get-RegValue 'HKLM:\HARDWARE\DESCRIPTION\System\CentralProcessor\0' 'ProcessorNameString')) {
    $list = @{}
    # два чиплети, велика кеш-пам'ять лише на одному: гру на потрібний чиплет спрямовує Game Bar
    if ($Cpu -match '\b(7900X3D|7950X3D|9900X3D|9950X3D|7945HX3D|9955HX3D)\b') {
        $list.GAMEBAR = "У вас Ryzen $($Matches[1]). На ньому Game Bar допомагає Windows запускати ігри на швидшій половині процесора. Без нього ігри можуть працювати повільніше, тому краще не вимикати."
        $list.POWERPLAN = "У вас Ryzen $($Matches[1]). Для ігор на ньому AMD радить збалансований план живлення: з іншим планом гра може потрапити на повільнішу половину процесора."
    }
    if (Test-RemoteSession) { $list.HD_RDP = 'Ви зараз підключені до цього ПК віддалено. Коли сеанс завершиться, підключитися знову не вийде.' }
    $service = { param($Name) $null -ne (Get-RegValue "HKLM:\SYSTEM\CurrentControlSet\Services\$Name" 'ImagePath') }
    if ((& $service 'FACEITService') -or (& $service 'FACEIT')) { $list.COREISO = 'Встановлено FACEIT Anti-Cheat. Він може вимагати цей захист: якщо гра не запуститься, поверніть цей пункт.' }
    elseif (& $service 'vgk') { $list.COREISO = "Встановлено античит Riot Vanguard. Без цього захисту він не зможе працювати лише під час гри й запускатиметься разом із Windows." }
    $cloud = @(Get-OneDriveFolders)
    if ($cloud.Count) { $list.ONEDRIVE = "У OneDrive зараз лежать ваші папки: $($cloud -join ', '). Спершу перенесіть файли з них на диск, інакше нові файли більше не потраплятимуть у хмару, а частина старих лишиться тільки там." }
    return $list
}

# Мережеві папки, які зараз відкрито через старий SMBv1. Windows відповідає не одразу, тому у фоні
$SmbCheck = { @(Get-SmbConnection -ErrorAction Stop | Where-Object { [string]$_.Dialect -like '1*' } | ForEach-Object { [string]$_.ServerName } | Select-Object -Unique) }
