# Телеметрія встановлених програм. Картку бачить лише той, у кого програма є на ПК.
# Reg: правила, які описав сам виробник; у NVIDIA таких описів немає, про це сказано на картці.
$AppDataList = [ordered]@{
    TM_FIREFOX = @{ T = 'Firefox'; Exe = 'firefox.exe'; Reg = @(, @('HKLM:\SOFTWARE\Policies\Mozilla\Firefox', 'DisableTelemetry', 1)) }
    TM_BRAVE   = @{ T = 'Brave'; Exe = 'brave.exe'; Reg = @(
        @('HKLM:\SOFTWARE\Policies\BraveSoftware\Brave', 'BraveP3AEnabled', 0),
        @('HKLM:\SOFTWARE\Policies\BraveSoftware\Brave', 'BraveStatsPingEnabled', 0)) }
    TM_VSCODE  = @{ T = 'VS Code'; Reg = @(, @('HKLM:\SOFTWARE\Policies\Microsoft\VSCode', 'TelemetryLevel', 'off')) }
    TM_OFFICE  = @{ T = 'Microsoft Office'; Reg = @(, @('HKCU:\Software\Policies\Microsoft\office\common\clienttelemetry', 'SendTelemetry', 3)) }
    TM_NVIDIA  = @{ T = 'NVIDIA'; Service = 'NvTelemetryContainer'; Reg = @(
        @('HKLM:\SYSTEM\CurrentControlSet\Services\nvlddmkm\Global\Startup', 'SendTelemetryData', 0),
        @('HKLM:\SOFTWARE\NVIDIA Corporation\NvControlPanel2\Client', 'OptInOrOutPreference', 0)) }
    TM_AMD     = @{ T = 'AMD User Experience Program'; Service = 'AUEPLauncher'; Task = 'StartAUEP'; Reg = @() }
}

# Програма, зареєстрована у Windows, файл якої справді є на диску
function Test-AppPath([string]$Exe) {
    foreach ($hive in 'HKCU:', 'HKLM:') {
        $file = [string](Get-RegValue "$hive\SOFTWARE\Microsoft\Windows\CurrentVersion\App Paths\$Exe" '(default)')
        if ($file -and [IO.File]::Exists([Environment]::ExpandEnvironmentVariables($file.Trim('"')))) { return $true }
    }
    return $false
}

function Test-RegKey([string]$Path) {
    $key = try { Open-RegKey $Path } catch { $null }
    if (-not $key) { return $false }
    $key.Close(); return $true
}

# Завдання Планувальника: читаємо з реєстру, бо сам Планувальник відповідає повільно
function Test-TaskKnown([string]$Name) { Test-RegKey "HKLM:\SOFTWARE\Microsoft\Windows NT\CurrentVersion\Schedule\TaskCache\Tree\$Name" }

# Чи є програма на цьому ПК. Усе читається миттєво
function Test-AppHere([string]$Key) {
    switch ($Key) {
        'TM_VSCODE' {
            $files = @("$env:LOCALAPPDATA\Programs\Microsoft VS Code\Code.exe", "$env:ProgramFiles\Microsoft VS Code\Code.exe")
            foreach ($hive in 'HKCU:', 'HKLM:') { if ([string](Get-RegValue "$hive\SOFTWARE\Classes\Applications\Code.exe\shell\open\command" '(default)') -match '^"([^"]+)"') { $files += $Matches[1] } }
            return [bool]@($files | Where-Object { [IO.File]::Exists($_) }).Count
        }
        'TM_OFFICE' { return [bool]@('winword.exe', 'excel.exe', 'outlook.exe', 'powerpnt.exe' | Where-Object { Test-AppPath $_ }).Count }
        # Enum\Count: скільки відеокарт обслуговує драйвер просто зараз. Після заміни відеокарти драйвер міг лишитися без роботи
        'TM_NVIDIA' { return [int](Get-RegValue 'HKLM:\SYSTEM\CurrentControlSet\Services\nvlddmkm\Enum' 'Count') -gt 0 }
        'TM_AMD'    { return ($null -ne (Get-RegValue 'HKLM:\SYSTEM\CurrentControlSet\Services\AUEPLauncher' 'ImagePath')) -or (Test-TaskKnown 'StartAUEP') }
        # друга адреса: версія з Microsoft Store
        default     { return (Test-AppPath $AppDataList[$Key].Exe) -or [IO.File]::Exists("$env:LOCALAPPDATA\Microsoft\WindowsApps\$($AppDataList[$Key].Exe)") }
    }
}

# Чи є у ПК батарея. Другий байт відповіді Windows: 128 означає, що її немає, 255 що стан невідомий
function Test-Battery {
    try {
        $power = New-NativeType 'Battery' @(, @('kernel32.dll', 'GetSystemPowerStatus', [bool], @([byte[]])))
        $state = New-Object byte[] 12
        return $power::GetSystemPowerStatus($state) -and $state[1] -ne 255 -and -not ($state[1] -band 128)
    } catch { return $false }
}

# Картки, які є лише там, де є сама програма або батарея
$HereOnly = @($AppDataList.Keys) + 'BR_CLEAN', 'TB_BATTERY'
function Test-TweakHere([string]$Key) {
    switch ($Key) {
        'BR_CLEAN'   { return Test-AppHere 'TM_BRAVE' }
        'TB_BATTERY' { return Test-Battery }
        default      { return Test-AppHere $Key }
    }
}
function Get-AbsentApps { @($HereOnly | Where-Object { -not (Test-TweakHere $_) }) }

# --- програми Razer і Logitech, які Windows ставить сама, щойно побачить мишу чи клавіатуру ---
# Установники кладуть себе саме в ці папки. Заборона записувати туди й запускати звідти їх зупиняє, нічого не видаляючи
function Get-VendorFolders {
    $files = if ($env:ProgramW6432) { $env:ProgramW6432 } else { $env:ProgramFiles }
    # програми Razer уже встановлено: їхнім оновленням не заважаємо
    $razer = @(@("${env:ProgramFiles(x86)}\Razer", "$files\Razer") | Where-Object { [IO.Directory]::Exists($_) }).Count -gt 0
    @{ Path = "$env:SystemRoot\Installer\Razer"; Used = $razer }
    @{ Path = "$files\LogiDownloadAssistant"; Used = $false }
}

function Test-FolderLocked([string]$Path) {
    if (-not [IO.Directory]::Exists($Path)) { return $false }
    $rules = (New-Object Security.AccessControl.DirectorySecurity($Path, 'Access')).GetAccessRules($true, $false, [Security.Principal.SecurityIdentifier])
    return [bool]@($rules | Where-Object { [string]$_.AccessControlType -eq 'Deny' -and $_.IdentityReference.Value -eq 'S-1-1-0' -and ([int]$_.FileSystemRights -band 0x22) -eq 0x22 }).Count
}

# 0x22: створювати файли та запускати їх. Читати й видаляти можна й далі
function Lock-Folder([string]$Path) {
    $null = [IO.Directory]::CreateDirectory($Path)
    $null = icacls.exe $Path /deny '*S-1-1-0:(OI)(CI)(WD,AD,X)'
    if ($LASTEXITCODE -ne 0) { throw "Не вдалося заблокувати папку $Path (icacls, код $LASTEXITCODE)." }
}

function Unlock-Folder([string]$Path) {
    if (-not [IO.Directory]::Exists($Path)) { return }
    $null = icacls.exe $Path /remove:d '*S-1-1-0'
    if ($LASTEXITCODE -ne 0) { throw "Не вдалося розблокувати папку $Path (icacls, код $LASTEXITCODE)." }
    # порожню папку створив сам твік
    if (-not [IO.Directory]::GetFileSystemEntries($Path).Count) { [IO.Directory]::Delete($Path) }
}

function Set-VendorBlock {
    Set-Reg 'HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Device Installer' 'DisableCoInstallers' 1
    foreach ($f in @(Get-VendorFolders)) {
        if ($script:Tracing) { if (-not $f.Used) { Add-Trace 'action' 'applock' $f.Path '' 'locked' }; continue }
        if ($f.Used) { if (-not $script:Scan) { Log '  Програми Razer уже встановлено, тому їхню папку не чіпаю.' }; continue }
        Act (-not (Test-FolderLocked $f.Path)) {
            Add-Undo 'action' 'applock' $f.Path '' 'open' 'locked'
            Lock-Folder $f.Path
        }
    }
}

# --- старий переглядач фото: у Windows він лишився, але показує себе лише для TIFF ---
function Set-PhotoViewer {
    $type = 'PhotoViewer.FileAssoc.Tiff'; $about = 'SOFTWARE\Microsoft\Windows Photo Viewer\Capabilities'
    if (-not $script:Tracing -and (-not [IO.File]::Exists("$env:ProgramFiles\Windows Photo Viewer\PhotoViewer.dll") -or -not (Test-RegKey "HKLM:\SOFTWARE\Classes\$type\shell\open"))) { Set-NoUse 'У цій Windows немає старого переглядача фото.'; return }
    Set-Reg 'HKLM:\SOFTWARE\RegisteredApplications' 'Windows Photo Viewer' $about -Kind String
    foreach ($ext in '.jpg', '.jpeg', '.jpe', '.jfif', '.png', '.bmp', '.dib', '.gif', '.wdp', '.jxr') {
        # список у «Програмах за замовчуванням» і меню «Відкрити за допомогою». Програму, яка відкриває фото зараз, не міняємо
        Set-Reg "HKLM:\$about\FileAssociations" $ext $type -Kind String
        Set-Reg "HKCU:\Software\Classes\$ext\OpenWithProgids" $type '' -Kind String
    }
}

function Set-AppData([string]$Key) {
    $app = $AppDataList[$Key]
    $here = Test-AppHere $Key
    if (-not $here -and -not $script:Tracing) { Set-NoUse "Цієї програми на ПК немає: $($app.T)."; return }
    foreach ($r in $app.Reg) { Set-Reg $r[0] $r[1] $r[2] -Kind $(if ($r[2] -is [string]) { 'String' } else { 'DWord' }) }
    # службу й завдання показуємо в подробицях лише тоді, коли вони є. Без самої програми показуємо, що твік робив би
    if ($app.Service -and (($app.Task -and -not $here) -or $null -ne (Get-RegValue "HKLM:\SYSTEM\CurrentControlSet\Services\$($app.Service)" 'ImagePath'))) { Disable-Svc $app.Service }
    if ($app.Task -and (-not $here -or (Test-TaskKnown $app.Task))) { Disable-Task '\' $app.Task }
}
