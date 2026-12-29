# Оновлення ApexTune: завантажити архів релізу, звірити SHA-256, замінити файли після закриття вікна.
# Папки Data і Setup не чіпаємо. Попередня версія лежить у Data\Update\previous, доки нова не стане на місце.

# Працює в окремому середовищі (Start-Background), тому функцій програми не бачить
$UpdateDownload = {
    param($Url, $Sha256, $Version, $Dir)
    $ProgressPreference = 'SilentlyContinue'
    try {
        [Net.ServicePointManager]::SecurityProtocol = [Net.ServicePointManager]::SecurityProtocol -bor [Net.SecurityProtocolType]::Tls12
        if (Test-Path -LiteralPath $Dir) { Remove-Item -LiteralPath $Dir -Recurse -Force -ErrorAction Stop }
        $null = New-Item -ItemType Directory -Path $Dir -Force
        $zip = Join-Path $Dir 'ApexTune.zip'
        Invoke-WebRequest $Url -OutFile $zip -UseBasicParsing -TimeoutSec 300 -UserAgent 'ApexTune' -ErrorAction Stop
        $sha = [Security.Cryptography.SHA256]::Create(); $stream = [IO.File]::OpenRead($zip)
        try { $sum = [BitConverter]::ToString($sha.ComputeHash($stream)) -replace '-', '' } finally { $stream.Close() }
        if ($sum -ne $Sha256) { throw 'Контрольна сума архіву не збігається. Файли не змінено.' }
        Add-Type -AssemblyName System.IO.Compression.FileSystem
        [IO.Compression.ZipFile]::ExtractToDirectory($zip, (Join-Path $Dir 'files'))
        $main = Join-Path $Dir 'files\ApexTune\ApexTune.ps1'
        if (-not (Test-Path -LiteralPath $main) -or -not (Test-Path -LiteralPath (Join-Path $Dir 'files\ApexTune\App\UI\Gui.ps1')) -or
            -not [IO.File]::ReadAllText($main).Contains("AppVersion = '$Version'")) { throw 'Архів релізу має неочікуваний вміст. Файли не змінено.' }
        [pscustomobject]@{ Ok = $true; Text = '' }
    } catch { [pscustomobject]@{ Ok = $false; Text = $_.Exception.Message } }
}

# Цей текст виконує окремий прихований PowerShell, коли вікно вже закрите
$UpdateHelper = {
    param([int]$Wait, [string]$Root)
    $Root = [IO.Path]::GetFullPath($Root)
    $dir = Join-Path $Root 'Data\Update'
    $new = Join-Path $dir 'files\ApexTune'; $old = Join-Path $dir 'previous'; $note = Join-Path $Root 'Data\update.txt'
    $parts = 'ApexTune.ps1', 'Start.bat', 'App'
    Remove-Item -LiteralPath $note -Force -ErrorAction SilentlyContinue
    try {
        Wait-Process -Id $Wait -Timeout 60 -ErrorAction SilentlyContinue
        if (Get-Process -Id $Wait -ErrorAction SilentlyContinue) { throw 'ApexTune не закрився вчасно.' }
        $null = New-Item -ItemType Directory -Path $old -Force -ErrorAction Stop
        foreach ($p in $parts) { if (Test-Path -LiteralPath (Join-Path $Root $p)) { Copy-Item -LiteralPath (Join-Path $Root $p) -Destination $old -Recurse -Force -ErrorAction Stop } }
        try {
            foreach ($p in $parts) {
                $target = Join-Path $Root $p
                if (Test-Path -LiteralPath $target) { Remove-Item -LiteralPath $target -Recurse -Force -ErrorAction Stop }
                Copy-Item -LiteralPath (Join-Path $new $p) -Destination $Root -Recurse -Force -ErrorAction Stop
            }
        } catch {
            $why = $_.Exception.Message
            foreach ($p in $parts) {
                if (-not (Test-Path -LiteralPath (Join-Path $old $p))) { continue }
                Remove-Item -LiteralPath (Join-Path $Root $p) -Recurse -Force -ErrorAction SilentlyContinue
                Copy-Item -LiteralPath (Join-Path $old $p) -Destination $Root -Recurse -Force
            }
            throw "$why Попередню версію повернуто."
        }
        Set-Content -LiteralPath $note -Value 'ok' -Encoding UTF8
    } catch { Set-Content -LiteralPath $note -Value $_.Exception.Message -Encoding UTF8 }
    Start-Process powershell.exe -WindowStyle Hidden -ArgumentList "-NoProfile -ExecutionPolicy Bypass -WindowStyle Hidden -File `"$(Join-Path $Root 'ApexTune.ps1')`""
}

# Запускає заміну файлів; після цього головне вікно має закритися
function Start-UpdateInstall {
    $file = Join-Path $Root 'Data\Update\install.ps1'
    [IO.File]::WriteAllText($file, $UpdateHelper.ToString(), (New-Object Text.UTF8Encoding($true)))
    Start-Process powershell.exe -WindowStyle Hidden -ErrorAction Stop -ArgumentList "-NoProfile -ExecutionPolicy Bypass -File `"$file`" -Wait $PID -Root `"$($Root.TrimEnd('\'))\.`""
}

# Результат останнього оновлення: '' нічого не було, 'ok' або текст помилки
function Get-UpdateResult {
    $note = Join-Path $Root 'Data\update.txt'
    if (-not (Test-Path -LiteralPath $note)) { return '' }
    $text = ([string](Get-Content -LiteralPath $note -Raw -Encoding UTF8 -ErrorAction SilentlyContinue)).Trim()
    Remove-Item -LiteralPath $note -Force -ErrorAction SilentlyContinue
    Remove-Item -LiteralPath (Join-Path $Root 'Data\Update') -Recurse -Force -ErrorAction SilentlyContinue
    return $text
}
