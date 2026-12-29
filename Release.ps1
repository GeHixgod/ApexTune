# Збирання релізу ApexTune.
#   .\Release.ps1            зібрати dist\ApexTune.zip і записати його SHA-256 та тег у get.ps1
#   .\Release.ps1 -Publish   те саме на GitHub: перевірити код, оновити main і створити реліз
# Другий варіант запускає .github\workflows\release.yml, вручну він не потрібен.
param([string]$OutDir, [switch]$Publish, [string]$Smoke, [string]$Shots, [string]$SelfTest, [string]$Zip)
$ErrorActionPreference = 'Stop'
$repo = Split-Path -Parent $MyInvocation.MyCommand.Path
if (-not $OutDir) { $OutDir = Join-Path $repo 'dist' }
$parts = 'ApexTune.ps1', 'Start.bat', 'App'

function Get-Tag([string]$Dir) {
    $code = [IO.File]::ReadAllText((Join-Path $Dir 'ApexTune.ps1'))
    if ($code -notmatch "AppVersion = '([\d.]+)'") { throw 'Не знайдено $AppVersion в ApexTune.ps1.' }
    return "v$($Matches[1])"
}

function New-Archive([string]$Dir, [string]$Zip) {
    $stage = Join-Path ([IO.Path]::GetTempPath()) ('ApexTune_release_' + [guid]::NewGuid().ToString('N'))
    try {
        $target = Join-Path $stage 'ApexTune'
        $null = New-Item -ItemType Directory -Path $target, (Split-Path $Zip) -Force
        foreach ($p in $parts) { Copy-Item -LiteralPath (Join-Path $Dir $p) -Destination $target -Recurse }
        Compress-Archive -Path $target -DestinationPath $Zip -Force
    } finally { Remove-Item -LiteralPath $stage -Recurse -Force -ErrorAction SilentlyContinue }
}

function Set-GetScript([string]$Tag, [string]$Hash) {
    $path = Join-Path $repo 'get.ps1'
    $get = [IO.File]::ReadAllText($path)
    $get = $get -replace "(?m)^(\`$Tag\s*=\s*)'[^']*'", "`$1'$Tag'"
    $get = $get -replace "(?m)^(\`$ExpectedSha256\s*=\s*)'[^']*'", "`$1'$Hash'"
    if ($get -notlike "*'$Tag'*" -or $get -notlike "*'$Hash'*") { throw 'Не вдалося записати тег і суму в get.ps1.' }
    # без BOM: get.ps1 виконується через irm | iex
    [IO.File]::WriteAllText($path, $get, (New-Object Text.UTF8Encoding($false)))
}

# Помилки синтаксису та файли, які Windows PowerShell 5.1 прочитає з неправильним кодуванням
function Test-Code([string]$Dir) {
    $bad = @()
    foreach ($f in Get-ChildItem -LiteralPath $Dir -Filter *.ps1 -File -Recurse | Where-Object { $_.FullName -notmatch '\\(dist|\.git)\\' }) {
        $tokens = $null; $errors = $null
        # читаємо самі як UTF-8: get.ps1 навмисно без BOM, а ParseFile у PowerShell 5.1 псує в ньому українські літери
        $null = [Management.Automation.Language.Parser]::ParseInput([IO.File]::ReadAllText($f.FullName, [Text.Encoding]::UTF8), [ref]$tokens, [ref]$errors)
        foreach ($e in $errors) { $bad += "$($f.Name):$($e.Extent.StartLineNumber) $($e.Message)" }
        $bytes = [IO.File]::ReadAllBytes($f.FullName)
        $bom = $bytes.Length -gt 2 -and $bytes[0] -eq 0xEF -and $bytes[1] -eq 0xBB -and $bytes[2] -eq 0xBF
        if ($f.Name -eq 'get.ps1') { if ($bom) { $bad += 'get.ps1: зайвий BOM, команда irm | iex не спрацює' } }
        elseif (-not $bom -and @($bytes | Where-Object { $_ -gt 127 } | Select-Object -First 1).Count) { $bad += "$($f.Name): немає BOM, українські літери зіпсуються" }
    }
    if ($bad.Count) { throw "Код не пройшов перевірку:`n$($bad -join "`n")" }
}

# Файл, завантажений окремо, інколи отримує зайвий невидимий символ на початку
function Repair-GetScript {
    $path = Join-Path $repo 'get.ps1'
    $text = [IO.File]::ReadAllText($path, [Text.Encoding]::UTF8)
    [IO.File]::WriteAllText($path, $text.TrimStart([char]0xFEFF), (New-Object Text.UTF8Encoding($false)))
}

function Get-Sha256([string]$Path) {
    $sha = [Security.Cryptography.SHA256]::Create()
    $stream = [IO.File]::OpenRead($Path)
    try { return ([BitConverter]::ToString($sha.ComputeHash($stream)) -replace '-', '') } finally { $stream.Close() }
}

function Invoke-Tool([string]$Exe, [string[]]$Arguments) {
    # git пише в stderr і звичайні повідомлення: помилкою вважаємо лише код завершення
    $ErrorActionPreference = 'Continue'
    & $Exe @Arguments
    if ($LASTEXITCODE -ne 0) { throw "$Exe $($Arguments[0]) завершився з кодом $LASTEXITCODE." }
}

# --- пробний запуск: відкрити справжнє вікно, пройти розділами, зберегти знімки ---
if ($Smoke) {
    Add-Type -AssemblyName PresentationFramework, PresentationCore, WindowsBase
    $null = New-Item -ItemType Directory -Path $Shots -Force
    $global:SmokeStep = 0; $global:SmokeShots = $Shots
    $global:SmokeTimer = New-Object Windows.Threading.DispatcherTimer
    $global:SmokeTimer.Interval = [TimeSpan]::FromSeconds(2)
    $global:SmokeTimer.Add_Tick({
        $w = $global:ApexTuneMainWindow
        if (-not $w -or -not $w.IsLoaded -or -not $w.FindName('Hub').IsEnabled) { return }
        $pages = @($w.FindName('Nav').Children | Where-Object { $_ -is [Windows.Controls.RadioButton] })
        if ($global:SmokeStep -gt 0) {
            $image = New-Object Windows.Media.Imaging.RenderTargetBitmap ([int]$w.ActualWidth), ([int]$w.ActualHeight), 96, 96, ([Windows.Media.PixelFormats]::Pbgra32)
            $image.Render($w)
            $png = New-Object Windows.Media.Imaging.PngBitmapEncoder
            $png.Frames.Add([Windows.Media.Imaging.BitmapFrame]::Create($image))
            $file = [IO.File]::Create((Join-Path $global:SmokeShots "$($global:SmokeStep).png"))
            try { $png.Save($file) } finally { $file.Close() }
        }
        if ($global:SmokeStep -ge $pages.Count) { $global:SmokeTimer.Stop(); $w.Close(); return }
        $pages[$global:SmokeStep].IsChecked = $true
        $global:SmokeStep++
    })
    $global:SmokeTimer.Start()
    $ErrorActionPreference = 'Continue'
    . (Join-Path $Smoke 'ApexTune.ps1')
    exit 0
}

Repair-GetScript
# --- перевірка на справжній Windows: ті самі завдання, які запускає вікно програми ---
if ($SelfTest) {
    $ErrorActionPreference = 'Continue'
    $Root = $SelfTest
    $main = [IO.File]::ReadAllText((Join-Path $Root 'ApexTune.ps1'))
    $AppVersion = (Get-Tag $Root).TrimStart('v')
    $DataDir = Join-Path $env:ProgramData 'ApexTune'; $OldDirs = @()
    $BackupRoot = Join-Path $Root 'Data\Backups'; $LogDir = Join-Path $Root 'Data\Logs'; $ReportDir = Join-Path $Root 'Data\Reports'
    $null = New-Item -ItemType Directory -Path $BackupRoot, $LogDir, $ReportDir -Force
    $SearchDirs = @($BackupRoot); $script:Scan = $false; $script:Pending = 0; $script:Skipped = 0; $script:RunDone = $false; $script:RecallOn = $false; $script:AutoResumeSetup = $false
    foreach ($m in [regex]::Matches($main, "(?m)^\. \(Join-Path \`$(?:Root|PSScriptRoot) '([^']+)'\)")) { . (Join-Path $Root $m.Groups[1].Value) }
    $lab = Join-Path ([IO.Path]::GetTempPath()) ('ApexTune_lab_' + [guid]::NewGuid().ToString('N'))
    $null = New-Item -ItemType Directory -Path $lab -Force

    function Assert([bool]$Ok, [string]$Text) { if (-not $Ok) { throw $Text } }

    # завдання в окремому прихованому процесі, як у програмі; на запитання відповідаємо «Так»
    function Invoke-TestJob([hashtable]$Job, [int]$Seconds = 240) {
        $file = Join-Path $lab ([guid]::NewGuid().ToString('N') + '.xml'); $out = "$file.log"
        $Job.GuiPid = $PID
        $Job | Export-Clixml -LiteralPath $file
        $p = Start-Process powershell.exe -PassThru -WindowStyle Hidden -RedirectStandardOutput $out -RedirectStandardError "$file.err" -ArgumentList "-NoProfile -ExecutionPolicy Bypass -File `"$(Join-Path $Root 'ApexTune.ps1')`" -JobFile `"$file`""
        $null = $p.Handle; $end = (Get-Date).AddSeconds($Seconds); $asked = @{}; $text = ''
        do {
            $over = $p.HasExited
            if (Test-Path -LiteralPath $out) {
                $fs = [IO.File]::Open($out, 'Open', 'Read', 'ReadWrite')
                try { $text = (New-Object IO.StreamReader($fs, [Text.Encoding]::UTF8)).ReadToEnd() } finally { $fs.Close() }
            }
            foreach ($q in [regex]::Matches($text, '##Q\|ASK\|([0-9a-f]{32})\|')) {
                $id = $q.Groups[1].Value
                if (-not $asked[$id]) { $asked[$id] = $true; [IO.File]::WriteAllText("$file.$id.response", 'Yes') }
            }
            if (-not $over -and (Get-Date) -gt $end) { $p.Kill(); throw "Завдання «$($Job.Action)» не завершилося за $Seconds с.`n$text" }
            if (-not $over) { Start-Sleep -Milliseconds 300 }
        } until ($over)
        $errors = @([regex]::Matches($text, '(?m)^##L\|error\|(.*)$') | ForEach-Object { $_.Groups[1].Value.Trim() })
        if ($p.ExitCode -ne 0) { throw "Завдання «$($Job.Action)» завершилося з кодом $($p.ExitCode). $(Get-Content -LiteralPath "$file.err" -Raw -ErrorAction SilentlyContinue)" }
        if ($errors.Count) { throw "Завдання «$($Job.Action)»: $($errors -join '; ')" }
        return $text
    }

    $tests = [ordered]@{
        'Твіки: застосувати, відкотити вибрані, відкотити все' = {
            $keys = @('EX_EXT', 'EX_HIDDEN', 'EX_THISPC', 'XT_STICKY', 'XT_HOVER', 'PR_ADID', 'MOUSEACCEL' | Where-Object { $Blocks.Contains($_) -and -not (Test-Applied $_) })
            # Retry: без точки відновлення, бо у Windows Server їх немає
            Assert ($keys.Count -ge 3) "Замало пунктів для перевірки: $($keys -join ', ')"
            $null = Invoke-TestJob @{ Action = 'apply'; Sel = $keys; Revert = @(); Apps = @(); Retry = $true }
            $bad = @($keys | Where-Object { -not (Test-Applied $_) }); Assert (-not $bad.Count) "Не застосувалося: $($bad -join ', ')"
            $can = @(Get-RevertableKeys); $bad = @($keys | Where-Object { $_ -notin $can }); Assert (-not $bad.Count) "Немає запису для відкату: $($bad -join ', ')"
            $null = Invoke-TestJob @{ Action = 'revert'; Revert = $keys }
            $bad = @($keys | Where-Object { Test-Applied $_ }); Assert (-not $bad.Count) "Не відкотилося: $($bad -join ', ')"
            Start-Sleep -Seconds 2
            $null = Invoke-TestJob @{ Action = 'apply'; Sel = $keys; Revert = @(); Apps = @(); Retry = $true }
            $last = Get-ChildItem -LiteralPath $BackupRoot -Directory -Filter 'Backup_*' | Where-Object { Test-Path -LiteralPath (Join-Path $_.FullName 'undo.csv') } | Sort-Object Name -Descending | Select-Object -First 1
            Assert ([bool]$last) 'Копію для відкату не створено.'
            $null = Invoke-TestJob @{ Action = 'restore'; Backup = $last.FullName }
            $bad = @($keys | Where-Object { Test-Applied $_ }); Assert (-not $bad.Count) "Повний відкат не повернув: $($bad -join ', ')"
            "пунктів: $($keys.Count)"
        }
        'Видалення програми та її залишків' = {
            $name = 'ApexTune Probe'; $key = "HKCU:\Software\Microsoft\Windows\CurrentVersion\Uninstall\$name"
            $dir = Join-Path $env:ProgramFiles $name; $config = Join-Path $env:APPDATA $name
            foreach ($d in $dir, $config) { $null = New-Item -ItemType Directory -Path $d -Force; [IO.File]::WriteAllText((Join-Path $d 'a.txt'), 'x') }
            $null = New-Item -Path $key -Force
            foreach ($v in @{ DisplayName = $name; Publisher = 'ApexTune Lab'; InstallLocation = $dir; UninstallString = "cmd.exe /c reg delete `"HKCU\Software\Microsoft\Windows\CurrentVersion\Uninstall\$name`" /f" }.GetEnumerator()) { $null = New-ItemProperty -Path $key -Name $v.Key -Value $v.Value }
            $app = Get-InstalledApps | Where-Object { $_.DisplayName -eq $name } | Select-Object -First 1
            Assert ([bool]$app) 'Програми немає у списку встановлених.'
            $text = Invoke-TestJob @{ Action = 'uninstall'; Uninstall = @(ConvertTo-UninstallJob $app) }
            Assert ($text -match '##U\|([A-Za-z0-9+/=]+)') 'Немає результату видалення.'
            $result = [Text.Encoding]::UTF8.GetString([Convert]::FromBase64String($Matches[1])) | ConvertFrom-Json
            Assert ([bool]$result.Removed) "Програму не видалено: $($result.Note)"
            $found = @($result.Items | ForEach-Object { $_.Path }); Assert ($dir -in $found -and $config -in $found) "Знайдено не всі залишки: $($found -join '; ')"
            $null = Invoke-TestJob @{ Action = 'cleanup'; Batch = @(@{ App = $result.App; Items = @($result.Items) }) }
            Assert (-not (Test-Path -LiteralPath $dir) -and -not (Test-Path -LiteralPath $config)) 'Залишки не прибрано.'
            "залишків прибрано: $($found.Count)"
        }
        'Мертвий запис автозавантаження' = {
            $run = 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Run'
            if (-not (Test-Path -LiteralPath $run)) { $null = New-Item -Path $run -Force }
            $null = New-ItemProperty -Path $run -Name 'Apex Dead [1]' -Value "`"$env:SystemDrive\ApexTune_gone\x.exe`"" -Force
            $null = New-ItemProperty -Path $run -Name 'Apex Live' -Value "$env:SystemRoot\System32\notepad.exe" -Force
            $list = @(Get-StartupEntries); $dead = $list | Where-Object { $_.Value -eq 'Apex Dead [1]' } | Select-Object -First 1; $live = $list | Where-Object { $_.Value -eq 'Apex Live' } | Select-Object -First 1
            Assert ($dead -and (Test-DeadEntry $dead)) 'Мертвий запис не розпізнано.'
            Assert ($live -and -not (Test-DeadEntry $live)) 'Робочий запис позначено мертвим.'
            Remove-StartupEntry $dead
            $names = (Get-Item -LiteralPath $run).GetValueNames()
            Remove-ItemProperty -LiteralPath $run -Name 'Apex Live' -ErrorAction SilentlyContinue
            Assert ('Apex Dead [1]' -notin $names -and 'Apex Live' -in $names) 'Прибрано не той запис.'
            'копію запису збережено'
        }
        'Диски, папки, звіт про помилку' = {
            $dir = Join-Path $lab 'space'; $null = New-Item -ItemType Directory -Path "$dir\a\b", "$dir\c" -Force
            [IO.File]::WriteAllBytes("$dir\a\b\1.bin", (New-Object byte[] 12MB)); [IO.File]::WriteAllBytes("$dir\c\2.bin", (New-Object byte[] 3MB))
            Add-Type -TypeDefinition $SpaceSource -IgnoreWarnings; $scan = New-Object ApexTune.Space; $scan.Scan($dir)
            Assert ($scan.Root.Size -eq 15MB -and $scan.Root.Items[0].Name -eq 'a' -and $scan.Big.Count -eq 1) "Неправильний розмір: $($scan.Root.Size)"
            Initialize-SetupFolder
            Assert (@(Get-ChildItem -Path (Join-Path $SetupDir '1_Reg\*.reg')).Count -eq 1 -and (Test-Path -LiteralPath (Join-Path $SetupDir '4_GPU'))) 'Папки Setup не створено.'
            [IO.File]::WriteAllText((Join-Path $LogDir 'ApexTune_probe.txt'), "C:\Users\$env:USERNAME\x $env:USERNAME $env:COMPUTERNAME")
            $x = Join-Path $lab 'report'; Expand-Archive -LiteralPath (New-ProblemReport @('EX_EXT') '') -DestinationPath $x
            $all = @(Get-ChildItem -LiteralPath $x -File | ForEach-Object { [IO.File]::ReadAllText($_.FullName) }) -join "`n"
            Assert ($all -match 'ApexTune' -and $all -notmatch [regex]::Escape($env:COMPUTERNAME) -and $all -notmatch "\b$([regex]::Escape($env:USERNAME))\b") 'У звіті лишилися особисті дані.'
            'гаразд'
        }
        'Копія драйверів' = {
            $list = @(Get-WindowsDriver -Online -ErrorAction Stop | Where-Object { $_.Driver -like 'oem*.inf' })
            if (-not $list.Count) { return 'пропущено: на сервері немає драйверів виробників' }
            $null = Invoke-TestJob @{ Action = 'driversave'; Folder = $lab } 420
            $copy = Get-DriverCopy $lab
            Assert ($copy -and $copy.Count -gt 0 -and (Test-Path -LiteralPath (Join-Path $lab 'ApexTune\Start.bat'))) 'Копії немає.'
            "драйверів: $($copy.Count) з $($list.Count)"
        }
        'Оновлення зі старої версії та запуск вікна' = {
            $old = Join-Path $lab 'old\ApexTune'; $null = New-Item -ItemType Directory -Path $old -Force
            # $parts тут уже зайнята однойменною змінною самої програми
            foreach ($p in 'ApexTune.ps1', 'Start.bat', 'App') { Copy-Item -LiteralPath (Join-Path $Root $p) -Destination $old -Recurse }
            [IO.File]::WriteAllText((Join-Path $old 'ApexTune.ps1'), $main.Replace("AppVersion = '$AppVersion'", "AppVersion = '2000.1.1'"), (New-Object Text.UTF8Encoding($true)))
            [IO.File]::WriteAllText((Join-Path $old 'App\stale.txt'), 'x')
            $null = New-Item -ItemType Directory -Path (Join-Path $old 'Setup'), (Join-Path $old 'Data') -Force; [IO.File]::WriteAllText((Join-Path $old 'Setup\mine.txt'), 'x')
            $http = New-Object Net.HttpListener; $port = Get-Random -Minimum 20000 -Maximum 40000
            $http.Prefixes.Add("http://localhost:$port/"); $http.Start()
            $server = [PowerShell]::Create().AddScript({ param($Http, $File) $c = $Http.GetContext(); $b = [IO.File]::ReadAllBytes($File); $c.Response.ContentLength64 = $b.Length; $c.Response.OutputStream.Write($b, 0, $b.Length); $c.Response.Close() }).AddArgument($http).AddArgument($Zip)
            $wait = $server.BeginInvoke()
            try { $got = & $UpdateDownload "http://localhost:$port/ApexTune.zip" (Get-Sha256 $Zip) $AppVersion (Join-Path $old 'Data\Update') } finally { $http.Stop(); $server.Dispose() }
            Assert ([bool]$got.Ok) "Завантаження: $($got.Text)"
            $helper = Join-Path $lab 'install.ps1'; [IO.File]::WriteAllText($helper, $UpdateHelper.ToString(), (New-Object Text.UTF8Encoding($true)))
            $done = Start-Process cmd.exe -ArgumentList '/c exit' -PassThru -WindowStyle Hidden; $done.WaitForExit()
            $p = Start-Process powershell.exe -PassThru -WindowStyle Hidden -ArgumentList "-NoProfile -ExecutionPolicy Bypass -File `"$helper`" -Wait $($done.Id) -Root `"$old\.`""
            $null = $p.Handle; Assert ($p.WaitForExit(120000)) 'Заміна файлів зависла.'
            $note = Join-Path $old 'Data\update.txt'; $why = if (Test-Path -LiteralPath $note) { (Get-Content -LiteralPath $note -Raw).Trim() } else { 'ok' }
            $window = $null; $end = (Get-Date).AddSeconds(90)
            while (-not $window -and (Get-Date) -lt $end) { Start-Sleep -Seconds 1; $window = Get-Process powershell -ErrorAction SilentlyContinue | Where-Object { $_.MainWindowTitle -eq "ApexTune $AppVersion" } | Select-Object -First 1 }
            foreach ($q in @(Get-CimInstance Win32_Process -Filter "Name='powershell.exe'" | Where-Object { $_.CommandLine -like "*$old*" })) { Stop-Process -Id $q.ProcessId -Force -ErrorAction SilentlyContinue }
            Assert ($why -eq 'ok') "Заміна файлів: $why"
            Assert ((Get-Tag $old) -eq "v$AppVersion" -and -not (Test-Path -LiteralPath (Join-Path $old 'App\stale.txt'))) 'Файли не замінено.'
            Assert (Test-Path -LiteralPath (Join-Path $old 'Setup\mine.txt')) 'Папка Setup не вціліла.'
            Assert ([bool]$window) 'Після оновлення вікно не відкрилося.'
            "2000.1.1 → $AppVersion"
        }
    }
    $failed = 0; $table = @('| Перевірка | Результат |', '|---|---|')
    foreach ($name in $tests.Keys) {
        $watch = [Diagnostics.Stopwatch]::StartNew()
        try { $note = "✅ $(& $tests[$name] | Select-Object -Last 1)"; Write-Host "OK    $name  $note" }
        catch { $failed++; $note = "❌ $($_.Exception.Message)"; Write-Host "::error title=$name::$($_.Exception.Message -replace '\r?\n', '%0A')" }
        $table += "| $name | $($note -replace '\r?\n', ' ' -replace '\|', '/') ($([int]$watch.Elapsed.TotalSeconds) с) |"
    }
    if ($env:GITHUB_STEP_SUMMARY) { [IO.File]::AppendAllText($env:GITHUB_STEP_SUMMARY, "## Перевірка ApexTune $AppVersion`n`n$($table -join "`n")`n", (New-Object Text.UTF8Encoding($false))) }
    Remove-Item -LiteralPath $lab -Recurse -Force -ErrorAction SilentlyContinue
    exit $failed
}

if (-not $Publish) {
    $tag = Get-Tag $repo
    Test-Code $repo
    $zip = Join-Path $OutDir 'ApexTune.zip'
    New-Archive $repo $zip
    $hash = Get-Sha256 $zip
    Set-GetScript $tag $hash
    Write-Host "Тег:     $tag"
    Write-Host "Архів:   $zip"
    Write-Host "SHA-256: $hash (записано в get.ps1)"
    return
}

# --- публікація на GitHub ---
Set-Location -LiteralPath $repo
$work = Join-Path ([IO.Path]::GetTempPath()) ('ApexTune_publish_' + [guid]::NewGuid().ToString('N'))
$null = New-Item -ItemType Directory -Path $work -Force
$zip = Join-Path $work 'ApexTune.zip'
$sent = Join-Path $repo 'ApexTune.zip'
$uploaded = Test-Path -LiteralPath $sent
if ($uploaded) {
    # у main поклали готовий архів: код беремо з нього, а сам архів стає файлом релізу
    Move-Item -LiteralPath $sent -Destination $zip
    Expand-Archive -LiteralPath $zip -DestinationPath (Join-Path $work 'x') -Force
    $source = Join-Path $work 'x\ApexTune'
    foreach ($p in $parts) { if (-not (Test-Path -LiteralPath (Join-Path $source $p))) { throw "В ApexTune.zip немає ApexTune\$p. Завантажте архів, не перепаковуючи його." } }
    Test-Code $source
    foreach ($p in $parts) {
        $old = Join-Path $repo $p
        if (Test-Path -LiteralPath $old) { Remove-Item -LiteralPath $old -Recurse -Force }
        Copy-Item -LiteralPath (Join-Path $source $p) -Destination $repo -Recurse
    }
    # до 2026.12.6 папка Setup лежала в репозиторії; тепер її створює сама програма
    $oldSetup = Join-Path $repo 'Setup'
    $changedParts = $parts + 'ApexTune.zip'
    if (Test-Path -LiteralPath $oldSetup) { Remove-Item -LiteralPath $oldSetup -Recurse -Force; $changedParts += 'Setup' }
}
Test-Code $repo
$tag = Get-Tag $repo
$tags = @(& gh release list --limit 200 --json tagName --jq '.[].tagName')
if ($LASTEXITCODE -ne 0) { throw 'Не вдалося отримати список релізів.' }
$exists = $tag -in $tags
if ($exists -and -not $uploaded) {
    Write-Host "::notice::Реліз $tag уже є. Щоб випустити новий, змініть версію в ApexTune.ps1."
    return
}
if (-not $uploaded) { New-Archive $repo $zip }

# Перевірка на цьому Windows-комп'ютері. Якщо щось не працює, реліз не виходить.
# Обійти її один раз можна порожнім файлом skip-tests.txt у main: після випуску він видаляється.
$skipFile = Join-Path $repo 'skip-tests.txt'
$skipped = Test-Path -LiteralPath $skipFile
if ($skipped) { Remove-Item -LiteralPath $skipFile -Force; Write-Host '::warning::Є файл skip-tests.txt, тому реліз виходить без перевірки.' }
else {
    $shotDir = Join-Path $repo 'shots'
    $problems = @()
    foreach ($mode in 'Smoke', 'SelfTest') {
        # окрема чиста копія для кожної перевірки: сам архів для релізу не змінюється
        $run = Join-Path $work $mode
        $null = New-Item -ItemType Directory -Path $run -Force
        Expand-Archive -LiteralPath $zip -DestinationPath $run -Force
        $more = if ($mode -eq 'Smoke') { "-Shots `"$shotDir`"" } else { "-Zip `"$zip`"" }
        $p = Start-Process powershell.exe -PassThru -NoNewWindow -ArgumentList "-NoProfile -ExecutionPolicy Bypass -File `"$(Join-Path $repo 'Release.ps1')`" -$mode `"$run\ApexTune`" $more"
        $null = $p.Handle
        if (-not $p.WaitForExit($(if ($mode -eq 'Smoke') { 240000 } else { 720000 }))) { $p.Kill(); $problems += if ($mode -eq 'Smoke') { 'вікно не закрилося за 4 хвилини' } else { 'перевірки не завершилися за 12 хвилин' } }
        elseif ($mode -eq 'Smoke' -and ($p.ExitCode -ne 0 -or -not (Test-Path -Path "$shotDir\*.png"))) { $problems += 'вікно ApexTune не відкрилося' }
        elseif ($p.ExitCode -ne 0) { $problems += "не пройдено перевірок: $($p.ExitCode)" }
    }
    if ($problems.Count) { throw "Реліз не випущено: $($problems -join '; '). Причини вказано вище." }
    Write-Host 'Усі перевірки пройдено у Windows PowerShell 5.1.'
}

$hash = Get-Sha256 $zip
Invoke-Tool git @('config', 'user.name', 'github-actions[bot]')
Invoke-Tool git @('config', 'user.email', '41898282+github-actions[bot]@users.noreply.github.com')

# 1. код із архіву, 2. реліз, 3. get.ps1: команда швидкого запуску ніколи не веде до релізу, якого ще немає
function Save-Main([string[]]$Paths, [string]$Message) {
    Invoke-Tool git (@('add', '-A', '--') + $Paths)
    $changed = @(& git diff --cached --name-only)
    if (-not $changed.Count) { return }
    Invoke-Tool git @('commit', '-m', $Message)
    Invoke-Tool git @('pull', '--rebase', '--autostash', 'origin', 'main')
    Invoke-Tool git @('push', 'origin', 'HEAD:main')
}
if ($uploaded) { Save-Main $changedParts "ApexTune $tag" }

if ($exists) { Invoke-Tool gh @('release', 'upload', $tag, $zip, '--clobber') }
else {
    $about = Join-Path $repo 'RELEASE.md'
    $release = @('release', 'create', $tag, $zip, '--title', "ApexTune $($tag.TrimStart('v'))")
    # опис беремо з RELEASE.md, якщо він саме про цю версію
    if ((Test-Path -LiteralPath $about) -and [IO.File]::ReadAllText($about).Contains($tag.TrimStart('v'))) { $release += '--notes-file', $about } else { $release += '--generate-notes' }
    Invoke-Tool gh $release
}

Set-GetScript $tag $hash
$last = @('get.ps1'); if ($skipped) { $last += 'skip-tests.txt' }
Save-Main $last "get.ps1 для $tag"
Write-Host "::notice::Реліз $tag опубліковано. SHA-256: $hash"
