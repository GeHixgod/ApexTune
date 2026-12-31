# Оновлення ApexTune: завантажити архів релізу, звірити SHA-256, замінити файли після закриття вікна.
# Папки Data і Setup не чіпаємо. Нову версію спершу повністю записуємо на диск, а тоді лише перейменовуємо папки.
# Попередня лежить у Data\Update\previous, доки нова не відкриє вікно. Поки цього не сталося, поруч є restore.ps1:
# Start.bat запускає його замість програми, і він повертає попередню версію, якщо зникло світло або нова не відкрилася.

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

# Повертає попередню версію. $Inside: викликано з самої заміни файлів, коли вона не вдалася
$UpdateRestore = {
    param([string]$Root, [switch]$Inside)
    $dir = $PSScriptRoot
    if (-not $Root) { $Root = Split-Path (Split-Path $dir) }
    $Root = [IO.Path]::GetFullPath($Root).TrimEnd('\')
    $old = Join-Path $dir 'previous'; $main = Join-Path $Root 'ApexTune.ps1'; $gate = $null; $held = $false; $fail = ''
    try {
        $live = $false
        if (-not $Inside) {
            try {
                $gate = New-Object Threading.Mutex($false, 'Global\ApexTune_Update')
                $held = try { $gate.WaitOne(0) } catch { $true }
            } catch { }
            # заміна файлів триває просто зараз і сама відкриє вікно
            if ($gate -and -not $held) { return }
            # нова версія вже працює або ще відкривається: повертати нічого
            $open = $null
            $live = try { [Threading.Mutex]::TryOpenExisting('Global\ApexTune_GUI', [ref]$open) } catch { $true }
            if ($open) { $open.Dispose() }
            if (-not $live) {
                try {
                    $id, $since = [IO.File]::ReadAllText((Join-Path $dir 'started.txt')).Trim() -split '\|'
                    $live = [Math]::Abs((Get-Process -Id ([int]$id) -ErrorAction Stop).StartTime.ToUniversalTime().Ticks - [long]$since) -lt 20000000
                } catch { }
            }
        }
        if (-not $live) {
            $bad = Join-Path $dir "failed_$([guid]::NewGuid().ToString('N'))"; $null = [IO.Directory]::CreateDirectory($bad)
            # чого немає в previous, те ще не чіпали або вже повернули: можна починати знову з будь-якого місця
            $app = Join-Path $old 'App'
            if ([IO.Directory]::Exists($app)) {
                if ([IO.Directory]::Exists("$Root\App")) { [IO.Directory]::Move("$Root\App", "$bad\App") }
                [IO.Directory]::Move($app, "$Root\App")
            }
            foreach ($p in 'ApexTune.ps1', 'Start.bat') {
                $from = Join-Path $old $p; $to = Join-Path $Root $p
                if (-not [IO.File]::Exists($from)) { continue }
                if ([IO.File]::Exists($to)) { [IO.File]::Replace($from, $to, (Join-Path $bad $p)) } else { [IO.File]::Move($from, $to) }
            }
            if (-not $Inside) { [IO.File]::WriteAllText((Join-Path $Root 'Data\update.txt'), 'роботу було перервано або нова версія не відкрилася. Попередню версію повернуто, ваші копії, журнали та папка Setup на місці.', (New-Object Text.UTF8Encoding($true))) }
            [IO.File]::Delete((Join-Path $dir 'restore.ps1'))
        }
    } catch { $fail = $_.Exception.Message } finally { if ($gate) { if ($held) { try { $gate.ReleaseMutex() } catch { } }; $gate.Dispose() } }
    if ($Inside) { if ($fail) { throw $fail }; return }
    if ($fail) {
        Add-Type -AssemblyName PresentationFramework
        [void][Windows.MessageBox]::Show("Не вдалося повернути попередню версію: $fail`n`nЇї файли лежать у папці $old. Можна також завантажити ApexTune знову: ваші копії та журнали залишаться.", 'ApexTune')
        return
    }
    Start-Process powershell.exe -WindowStyle Hidden -ArgumentList "-NoProfile -ExecutionPolicy Bypass -WindowStyle Hidden -File `"$main`""
}

# Цей текст виконує окремий прихований PowerShell, коли вікно вже закрите
$UpdateHelper = {
    param([int]$Wait, [string]$Root)
    $Root = [IO.Path]::GetFullPath($Root).TrimEnd('\')
    $dir = Join-Path $Root 'Data\Update'
    $new = Join-Path $dir 'files\ApexTune'; $old = Join-Path $dir 'previous'; $note = Join-Path $Root 'Data\update.txt'; $mark = Join-Path $dir 'restore.ps1'
    $utf = New-Object Text.UTF8Encoding($true); $gate = $null
    Remove-Item -LiteralPath $note -Force -ErrorAction SilentlyContinue
    try {
        Wait-Process -Id $Wait -Timeout 60 -ErrorAction SilentlyContinue
        if (Get-Process -Id $Wait -ErrorAction SilentlyContinue) { throw 'ApexTune не закрився вчасно.' }
        $gate = New-Object Threading.Mutex($false, 'Global\ApexTune_Update')
        $held = try { $gate.WaitOne(5000) } catch { $true }
        if (-not $held) { throw 'Інше оновлення ще триває.' }
        foreach ($p in 'ApexTune.ps1', 'Start.bat', 'App\UI\Gui.ps1') { if (-not [IO.File]::Exists((Join-Path $new $p))) { throw "У новій версії немає файлу $p." } }
        if ([IO.Directory]::Exists($old)) { [IO.Directory]::Delete($old, $true) }
        $null = [IO.Directory]::CreateDirectory($old)
        # нові файли мають справді лежати на диску, а не в пам'яті: інакше після вимкнення світла вони будуть порожні
        foreach ($f in @([IO.Directory]::GetFiles($new, '*', 'AllDirectories')) + (Join-Path $dir 'restore.new')) {
            $s = [IO.File]::Open($f, 'Open', 'ReadWrite', 'Read'); try { $s.Flush($true) } finally { $s.Close() }
        }
        [IO.File]::Move((Join-Path $dir 'restore.new'), $mark)
        try {
            # антивірус може на мить тримати файл, тому кілька секунд пробуємо ще
            $try = { param($Do) for ($n = 0; ; $n++) { try { & $Do; break } catch { if ($n -ge 20) { throw }; Start-Sleep -Milliseconds 250 } } }
            & $try { [IO.Directory]::Move("$Root\App", "$old\App") }
            & $try { [IO.Directory]::Move("$new\App", "$Root\App") }
            foreach ($p in 'ApexTune.ps1', 'Start.bat') {
                & $try { if ([IO.File]::Exists("$Root\$p")) { [IO.File]::Replace("$new\$p", "$Root\$p", "$old\$p") } else { [IO.File]::Move("$new\$p", "$Root\$p") } }
            }
        } catch {
            $why = $_.Exception.GetBaseException().Message
            & $mark -Root $Root -Inside
            throw "$why Попередню версію повернуто."
        }
        [IO.File]::WriteAllText($note, 'ok', $utf)
    } catch { [IO.File]::WriteAllText($note, $_.Exception.Message, $utf) }
    $p = Start-Process powershell.exe -PassThru -WindowStyle Hidden -ArgumentList "-NoProfile -ExecutionPolicy Bypass -WindowStyle Hidden -File `"$(Join-Path $Root 'ApexTune.ps1')`""
    # доки вікно відкривається, Start.bat не має вважати нову версію несправною
    try { if ([IO.File]::Exists($mark)) { [IO.File]::WriteAllText((Join-Path $dir 'started.txt'), "$($p.Id)|$($p.StartTime.ToUniversalTime().Ticks)") } } catch { }
    if ($gate) { try { $gate.ReleaseMutex() } catch { }; $gate.Dispose() }
}

# Кладе поруч обидва сценарії: заміну файлів і повернення попередньої версії
function Save-UpdateScripts([string]$Dir) {
    $utf = New-Object Text.UTF8Encoding($true)
    [IO.File]::WriteAllText((Join-Path $Dir 'install.ps1'), $UpdateHelper.ToString(), $utf)
    [IO.File]::WriteAllText((Join-Path $Dir 'restore.new'), $UpdateRestore.ToString(), $utf)
}

# Запускає заміну файлів; після цього головне вікно має закритися
function Start-UpdateInstall {
    $dir = Join-Path $Root 'Data\Update'; $file = Join-Path $dir 'install.ps1'
    Save-UpdateScripts $dir
    Start-Process powershell.exe -WindowStyle Hidden -ErrorAction Stop -ArgumentList "-NoProfile -ExecutionPolicy Bypass -File `"$file`" -Wait $PID -Root `"$($Root.TrimEnd('\'))\.`""
}

# Вікно відкрилося: нова версія справна, повертати попередню вже не треба
function Confirm-Update {
    $file = Join-Path $Root 'Data\Update\restore.ps1'
    # якщо файл лишиться, Start.bat наступного разу поверне попередню версію
    try { if ([IO.File]::Exists($file)) { [IO.File]::Delete($file) } } catch { Save-Fault 'Завершення оновлення' $_ }
}

# Результат останнього оновлення: '' нічого не було, 'ok' або текст помилки
function Get-UpdateResult {
    $note = Join-Path $Root 'Data\update.txt'; $dir = Join-Path $Root 'Data\Update'; $text = ''
    if (Test-Path -LiteralPath $note) {
        $text = ([string](Get-Content -LiteralPath $note -Raw -Encoding UTF8 -ErrorAction SilentlyContinue)).Trim()
        Remove-Item -LiteralPath $note -Force -ErrorAction SilentlyContinue
    } elseif (-not (Test-Path -LiteralPath (Join-Path $dir 'previous'))) { return '' }
    Remove-Item -LiteralPath $dir -Recurse -Force -ErrorAction SilentlyContinue
    return $text
}
