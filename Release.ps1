# Builds an ApexTune release.
#   .\Release.ps1            build dist\ApexTune.zip and write its SHA-256 and tag to get.ps1
#   .\Release.ps1 -Publish   the same on GitHub: check the code, update main and create the release
# The second form is started by .github\workflows\release.yml, you do not need to run it by hand.
#
# Збирання релізу ApexTune.
#   .\Release.ps1            зібрати dist\ApexTune.zip і записати його SHA-256 та тег у get.ps1
#   .\Release.ps1 -Publish   те саме на GitHub: перевірити код, оновити main і створити реліз
# Другий варіант запускає .github\workflows\release.yml, вручну він не потрібен.
param([string]$OutDir, [switch]$Publish, [string]$Smoke, [string]$Shots, [string]$SelfTest, [string]$Timing, [string]$Zip)
$ErrorActionPreference = 'Stop'
$repo = Split-Path -Parent $MyInvocation.MyCommand.Path
if (-not $OutDir) { $OutDir = Join-Path $repo 'dist' }
$parts = 'ApexTune.ps1', 'Start.bat', 'App'

function Get-Tag([string]$Dir) {
    $code = [IO.File]::ReadAllText((Join-Path $Dir 'ApexTune.ps1'))
    if ($code -notmatch "AppVersion = '([\d.]+)'") { throw '$AppVersion was not found in ApexTune.ps1. / Не знайдено $AppVersion в ApexTune.ps1.' }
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
    if ($get -notlike "*'$Tag'*" -or $get -notlike "*'$Hash'*") { throw 'Could not write the tag and the hash to get.ps1. / Не вдалося записати тег і суму в get.ps1.' }
    # no BOM: get.ps1 runs through irm | iex
    # без BOM: get.ps1 виконується через irm | iex
    [IO.File]::WriteAllText($path, $get, (New-Object Text.UTF8Encoding($false)))
}

# Syntax errors and files that Windows PowerShell 5.1 would read with a wrong encoding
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
        if ($f.Name -eq 'get.ps1') { if ($bom) { $bad += 'get.ps1: extra BOM, the irm | iex command will not work / get.ps1: зайвий BOM, команда irm | iex не спрацює' } }
        elseif (-not $bom -and @($bytes | Where-Object { $_ -gt 127 } | Select-Object -First 1).Count) { $bad += "$($f.Name): no BOM, Ukrainian letters will break / $($f.Name): немає BOM, українські літери зіпсуються" }
    }
    if ($bad.Count) { throw "The code did not pass the check / Код не пройшов перевірку:`n$($bad -join "`n")" }
}

# A file downloaded on its own sometimes gets an extra invisible character at the start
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
    # git writes ordinary messages to stderr too: only the exit code counts as an error
    # git пише в stderr і звичайні повідомлення: помилкою вважаємо лише код завершення
    $ErrorActionPreference = 'Continue'
    & $Exe @Arguments
    if ($LASTEXITCODE -ne 0) { throw "$Exe $($Arguments[0]) exited with code $LASTEXITCODE. / $Exe $($Arguments[0]) завершився з кодом $LASTEXITCODE." }
}

# --- trial run: open the real window in English, go through the sections, switch to Ukrainian, repeat, save pictures ---
# --- пробний запуск: відкрити справжнє вікно англійською, пройти розділами, перемкнути на українську, повторити, зберегти знімки ---
if ($Smoke) {
    # the window libraries are NOT loaded here: ApexTune must do it itself, as on a user's PC.
    # The timer starts when the program creates its window.
    # бібліотеки вікна тут НЕ завантажуємо: ApexTune має зробити це сам, як на ПК користувача.
    # Таймер починає працювати, коли програма створює вікно.
    $null = New-Item -ItemType Directory -Path $Shots, (Join-Path $Smoke 'Data') -Force
    [IO.File]::WriteAllText((Join-Path $Smoke 'Data\Language.txt'), 'en')
    $global:SmokeStep = 0; $global:SmokeShots = $Shots; $global:SmokeLang = 'en'; $global:SmokeWindow = $null
    $null = Set-PSBreakpoint -Variable ApexTuneMainWindow -Mode Write -Action {
    if ($global:SmokeTimer) { return }
    $global:SmokeTimer = New-Object Windows.Threading.DispatcherTimer
    $global:SmokeTimer.Interval = [TimeSpan]::FromSeconds(2)
    $global:SmokeTimer.Add_Tick({
        $w = $global:ApexTuneMainWindow
        if (-not $w -or -not $w.IsLoaded -or -not $w.FindName('Hub').IsEnabled -or $w -eq $global:SmokeWindow) { return }
        $pages = @(@($w.FindName('Nav').Children) + @($w.FindName('GearHost').Content) | Where-Object { $_ -is [Windows.Controls.RadioButton] })
        if ($global:SmokeStep -gt 0) {
            $image = New-Object Windows.Media.Imaging.RenderTargetBitmap ([int]$w.ActualWidth), ([int]$w.ActualHeight), 96, 96, ([Windows.Media.PixelFormats]::Pbgra32)
            $image.Render($w)
            $png = New-Object Windows.Media.Imaging.PngBitmapEncoder
            $png.Frames.Add([Windows.Media.Imaging.BitmapFrame]::Create($image))
            $file = [IO.File]::Create((Join-Path $global:SmokeShots "$($global:SmokeLang)_$($global:SmokeStep).png"))
            try { $png.Save($file) } finally { $file.Close() }
        }
        if ($global:SmokeStep -ge $pages.Count) {
            if ($global:SmokeLang -eq 'uk') { $global:SmokeTimer.Stop(); $w.Close(); return }
            $global:SmokeLang = 'uk'; $global:SmokeStep = 0; $global:SmokeWindow = $w
            $button = $w.FindName('LangList').Children | Where-Object { $_.Tag -eq 'uk' }
            $button.RaiseEvent((New-Object Windows.RoutedEventArgs ([Windows.Controls.Primitives.ButtonBase]::ClickEvent)))
            return
        }
        $pages[$global:SmokeStep].IsChecked = $true
        $global:SmokeStep++
    })
    $global:SmokeTimer.Start()
    }
    $ErrorActionPreference = 'Continue'
    . (Join-Path $Smoke 'ApexTune.ps1')
    exit 0
}

# --- start time: open the window, wait until it can be used, close it ---
# --- час запуску: відкрити вікно, дочекатися, коли ним можна користуватися, і закрити ---
if ($Timing) {
    # as in -Smoke, the program loads the window libraries itself / як і в -Smoke, бібліотеки вікна завантажує сама програма
    $null = New-Item -ItemType Directory -Path (Join-Path $Timing 'Data') -Force
    [IO.File]::WriteAllText((Join-Path $Timing 'Data\Language.txt'), 'en')
    $global:TimeFile = Join-Path $Timing 'time.txt'; $global:TimeShown = 0; $global:TimeWatch = [Diagnostics.Stopwatch]::StartNew()
    Remove-Item -LiteralPath $global:TimeFile -Force -ErrorAction SilentlyContinue
    $null = Set-PSBreakpoint -Variable ApexTuneMainWindow -Mode Write -Action {
    if ($global:TimeTimer) { return }
    $global:TimeTimer = New-Object Windows.Threading.DispatcherTimer
    $global:TimeTimer.Interval = [TimeSpan]::FromMilliseconds(50)
    $global:TimeTimer.Add_Tick({
        $w = $global:ApexTuneMainWindow
        if (-not $w -or -not $w.IsLoaded) { return }
        if (-not $global:TimeShown) { $global:TimeShown = $global:TimeWatch.ElapsedMilliseconds }
        if (-not $w.FindName('Hub').IsEnabled) { return }
        [IO.File]::WriteAllText($global:TimeFile, "$($global:TimeShown) $($global:TimeWatch.ElapsedMilliseconds)")
        $global:TimeTimer.Stop(); $w.Close()
    })
    $global:TimeTimer.Start()
    }
    $ErrorActionPreference = 'Continue'
    . (Join-Path $Timing 'ApexTune.ps1')
    exit 0
}

Repair-GetScript
# --- tests on real Windows: the same tasks that the program window starts ---
# --- перевірка на справжній Windows: ті самі завдання, які запускає вікно програми ---
if ($SelfTest) {
    $ErrorActionPreference = 'Continue'
    $Root = $SelfTest
    $main = [IO.File]::ReadAllText((Join-Path $Root 'ApexTune.ps1'))
    $AppVersion = (Get-Tag $Root).TrimStart('v')
    $DataDir = Join-Path $env:ProgramData 'ApexTune'; $OldDirs = @()
    $BackupRoot = Join-Path $Root 'Data\Backups'; $LogDir = Join-Path $Root 'Data\Logs'; $ReportDir = Join-Path $Root 'Data\Reports'
    $null = New-Item -ItemType Directory -Path $BackupRoot, $LogDir, $ReportDir -Force
    $SearchDirs = @($BackupRoot); $script:Scan = $false; $script:Pending = 0; $script:Skipped = 0; $script:RunDone = $false; $script:AutoResumeSetup = $false
    # the tests run in English: this checks the translated code too / перевіряємо англійською: так працює і перекладений код
    . (Join-Path $Root 'App\Core\Lang.ps1')
    Save-AppLanguage $Root 'en'; Set-AppLanguage $Root 'en'
    foreach ($m in [regex]::Matches($main, "'(App\\[^']+\.ps1)'")) { if ($m.Groups[1].Value -ne 'App\Core\Lang.ps1') { . (Import-AppFile (Join-Path $Root $m.Groups[1].Value)) } }
    $lab = Join-Path ([IO.Path]::GetTempPath()) ('ApexTune_lab_' + [guid]::NewGuid().ToString('N'))
    $null = New-Item -ItemType Directory -Path $lab -Force

    function Assert([bool]$Ok, [string]$Text) { if (-not $Ok) { throw $Text } }

    # a task in a separate hidden process, as in the program; questions are answered with Yes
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
            if (-not $over -and (Get-Date) -gt $end) { $p.Kill(); throw "Task '$($Job.Action)' did not finish in $Seconds s / Завдання не завершилося.`n$text" }
            if (-not $over) { Start-Sleep -Milliseconds 300 }
        } until ($over)
        $errors = @([regex]::Matches($text, '(?m)^##L\|error\|(.*)$') | ForEach-Object { $_.Groups[1].Value.Trim() })
        if ($p.ExitCode -ne 0) { throw "Task '$($Job.Action)' exited with code $($p.ExitCode) / Завдання завершилося з помилкою. $(Get-Content -LiteralPath "$file.err" -Raw -ErrorAction SilentlyContinue)" }
        if ($errors.Count) { throw "Task '$($Job.Action)' / Завдання: $($errors -join '; ')" }
        return $text
    }

    # a task that is stopped halfway: 'kill' is a power cut, 'cancel' is the Cancel button. Returns $false if it was too fast to stop
    # завдання, яке зупиняють на півдорозі: kill це вимкнення живлення, cancel це кнопка «Скасувати». $false: воно встигло завершитися
    function Stop-TestJob([hashtable]$Job, [string]$How) {
        $file = Join-Path $lab ([guid]::NewGuid().ToString('N') + '.xml'); $out = "$file.log"
        $Job.GuiPid = $PID; $Job | Export-Clixml -LiteralPath $file
        $p = Start-Process powershell.exe -PassThru -WindowStyle Hidden -RedirectStandardOutput $out -RedirectStandardError "$file.err" -ArgumentList "-NoProfile -ExecutionPolicy Bypass -File `"$(Join-Path $Root 'ApexTune.ps1')`" -JobFile `"$file`""
        $null = $p.Handle; $end = (Get-Date).AddSeconds(120); $text = ''
        while (-not $p.HasExited -and $text -notmatch '##P\|([2-9]|\d\d)\|\d+\|DONE' -and (Get-Date) -lt $end) {
            Start-Sleep -Milliseconds 20
            if (Test-Path -LiteralPath $out) {
                $fs = [IO.File]::Open($out, 'Open', 'Read', 'ReadWrite')
                try { $text = (New-Object IO.StreamReader($fs, [Text.Encoding]::UTF8)).ReadToEnd() } finally { $fs.Close() }
            }
        }
        if ($p.HasExited) { return $false }
        if ($How -eq 'kill') { $p.Kill(); $null = $p.WaitForExit(20000); return $true }
        [IO.File]::WriteAllText("$file.cancel", '')
        if (-not $p.WaitForExit(60000)) { $p.Kill(); throw 'The cancelled task did not stop. / Скасоване завдання не зупинилося.' }
        return $true
    }
    # every registry value that the safe tweaks touch, as it is now
    # усі значення реєстру, яких торкаються безпечні твіки, такими, як вони є зараз
    $touches = @{}
    $safe = @(foreach ($k in $Items.K) {
        # no such app on this computer / такої програми на цьому комп'ютері немає
        if ($k -in $HereOnly -or $k -eq 'AP_PHOTO') { continue }
        if ($k -in $TraceNone -or $k -in 'HD_RDP', 'HD_ASSIST', 'NOUPDATE' -or -not $Blocks.Contains($k)) { continue }
        $rows = @(Get-TweakDetails $k @())
        if ($rows.Count -and -not @($rows | Where-Object { $_.Data.Type -notin 'reg', 'regkey' }).Count) { $touches[$k] = @($rows | ForEach-Object { $_.Data }); $k }
    })
    function Get-Snapshot { @{ Values = @(foreach ($k in $safe) { foreach ($d in $touches[$k]) { "$($d.Target)\$($d.Name) = $(Get-UndoNow $d)" } }) } }
    function Compare-Snapshot($Before, [string]$What) {
        $now = (Get-Snapshot).Values
        $bad = @(for ($i = 0; $i -lt $now.Count; $i++) { if ($now[$i] -cne $Before.Values[$i]) { "$($Before.Values[$i]) → $($now[$i])" } })
        Assert (-not $bad.Count) "$What Differs from the start / Відрізняється від початку: $(@($bad | Select-Object -First 8) -join '; ')"
    }
    function Undo-LastRun {
        $run = @(Get-UndoRuns | Where-Object { $_.Left -gt 0 })[0]
        $null = Invoke-TestJob @{ Action = 'undo'; Undo = @($run.Rows | ForEach-Object { $_.Key } | Select-Object -Unique | ForEach-Object { @{ Folder = $run.Folder; Key = $_; Force = $false } }) }
    }

    $tests = [ordered]@{
        'English translation / Переклад англійською' = {
            Assert ($script:Language -eq 'en') 'The dictionary was not loaded / Словник не завантажено.'
            $left = @($Items | Where-Object { "$($_.Q) $($_.Desc) $($_.Rec)" -match '[\u0400-\u04FF]' } | ForEach-Object { $_.K })
            Assert (-not $left.Count) "Not translated / Без перекладу: $($left -join ', ')"
            "items / пунктів: $($Items.Count)"
        }
        'Tweaks: apply, undo selected, undo all / Твіки: застосувати, відкотити вибрані, відкотити все' = {
            $keys = @('EX_EXT', 'EX_HIDDEN', 'EX_THISPC', 'XT_STICKY', 'XT_HOVER', 'PR_ADID', 'MOUSEACCEL', 'VS_GLASS', 'PR_SPEECH' | Where-Object { $Blocks.Contains($_) -and -not (Test-Applied $_) })
            # Retry: no restore point, because Windows Server has none
            # Retry: без точки відновлення, бо у Windows Server їх немає
            Assert ($keys.Count -ge 3) "Too few items to test / Замало пунктів для перевірки: $($keys -join ', ')"
            $null = Invoke-TestJob @{ Action = 'apply'; Sel = $keys; Revert = @(); Apps = @(); Retry = $true }
            $bad = @($keys | Where-Object { -not (Test-Applied $_) }); Assert (-not $bad.Count) "Not applied / Не застосувалося: $($bad -join ', ')"
            $can = @(Get-RevertableKeys); $bad = @($keys | Where-Object { $_ -notin $can }); Assert (-not $bad.Count) "No undo entry / Немає запису для відкату: $($bad -join ', ')"
            $null = Invoke-TestJob @{ Action = 'revert'; Revert = $keys }
            $bad = @($keys | Where-Object { Test-Applied $_ }); Assert (-not $bad.Count) "Not undone / Не відкотилося: $($bad -join ', ')"
            Start-Sleep -Seconds 2
            # the window passes the state of all items: selected ones are read again, the others are taken as they are / вікно передає стан усіх пунктів: вибрані перечитуються, решту беремо як є
            $other = @($Items | Where-Object { $_.K -notin $keys })[0].K; $told = @{ $other = 'on' }; foreach ($k in $keys) { $told[$k] = 'on' }
            $null = Invoke-TestJob @{ Action = 'apply'; Sel = $keys; Revert = @(); Apps = @(); Retry = $true; Known = $told }
            $bad = @($keys | Where-Object { -not (Test-Applied $_) }); Assert (-not $bad.Count) "The state from the window was trusted for selected items / Вибрані пункти не перечитано: $($bad -join ', ')"
            $saved = Get-ChildItem -LiteralPath $BackupRoot -Filter 'Settings_auto_*.json' | Sort-Object LastWriteTime | Select-Object -Last 1
            Assert ($other -in @((Get-Content -LiteralPath $saved.FullName -Raw -Encoding UTF8 | ConvertFrom-Json).Applied)) 'The other items were read again. / Решту пунктів перечитано.'
            # a value changed by hand after ApexTune must survive the undo / значення, змінене вручну після ApexTune, має пережити відкат
            $all = @(Get-UndoRuns); $last = $all[0]
            Assert ([bool]$last -and $last.Finished -and $last.Left -gt 0) 'The run is not in the history. / Запуску немає в історії.'
            $hash = { @(Get-ChildItem -LiteralPath $BackupRoot -Recurse -File | Get-FileHash | ForEach-Object { $_.Hash }) -join '' }
            $before = & $hash; $plan = @(Get-UndoPlan @($last) $all)
            Assert ($plan.Count -eq $keys.Count -and -not @($plan | Where-Object { $_.State -ne 'back' }).Count) "Wrong preview / Неправильний перегляд: $(@($plan | ForEach-Object { "$($_.Key)=$($_.State)" }) -join ', ')"
            Assert ($before -eq (& $hash) -and -not @($keys | Where-Object { -not (Test-Applied $_) }).Count) 'The preview changed something. / Перегляд щось змінив.'
            $row = $last.Rows[0]; $mine = [int]7; Set-ItemProperty -LiteralPath $row.Data.Target -Name $row.Data.Name -Value $(if ($row.Data.Kind -eq 'String') { '7' } else { $mine }) -Type $row.Data.Kind
            $null = Invoke-TestJob @{ Action = 'undo'; Undo = @($keys | ForEach-Object { @{ Folder = $last.Folder; Key = $_; Force = $false } }) }
            Assert ((Read-RegText $row.Data.Target $row.Data.Name).Text -eq '7') 'The undo overwrote a value changed by hand. / Відкат перезаписав значення, змінене вручну.'
            $null = Invoke-TestJob @{ Action = 'undo'; Undo = @(@{ Folder = $last.Folder; Key = $row.Key; Force = $true }) }
            $bad = @($last.Rows | Where-Object { (Get-UndoNow $_.Data) -ne $_.Data.Old } | ForEach-Object { "$($_.Key) $($_.Data.Name)" }); Assert (-not $bad.Count) "The run was not undone / Запуск не скасовано: $($bad -join ', ')"
            $last = @(Get-UndoRuns)[0]; Assert ($last.Left -eq 0) 'The run is not marked as undone. / Запуск не позначено скасованим.'
            "items / пунктів: $($keys.Count)"
        }
        'All safe tweaks: apply twice, then full return / Усі безпечні твіки: двічі застосувати й повністю повернути' = {
            Assert ($safe.Count -ge 40) "Too few items / Замало пунктів: $($safe.Count)"
            $before = Get-Snapshot; $todo = @($safe | Where-Object { -not (Test-Applied $_) })
            Start-Sleep -Seconds 1
            $null = Invoke-TestJob @{ Action = 'apply'; Sel = $todo; Revert = @(); Apps = @(); Retry = $true }
            $bad = @($todo | Where-Object { -not (Test-Applied $_) }); Assert (-not $bad.Count) "Not applied / Не застосувалося: $($bad -join ', ')"
            $first = @(Get-UndoRuns)[0]; Start-Sleep -Seconds 2
            # the second time there is nothing to change, so the history must not get new values
            # удруге змінювати нічого, тому в історії не має з'явитися нових значень
            $null = Invoke-TestJob @{ Action = 'apply'; Sel = $todo; Revert = @(); Apps = @(); Retry = $true }
            $extra = @(Get-UndoRuns | Where-Object { $_.Time -gt $first.Time } | ForEach-Object { $_.Rows } | Where-Object { $_ })
            Assert (-not $extra.Count) "Repeated apply changed something / Повторне застосування щось змінило: $(@($extra | ForEach-Object { "$($_.Key) $($_.Data.Name)" }) -join ', ')"
            $null = Invoke-TestJob @{ Action = 'undo'; Undo = @($todo | ForEach-Object { @{ Folder = $first.Folder; Key = $_; Force = $false } }) }
            Compare-Snapshot $before 'After undo / Після відкату.'
            "items / пунктів: $($todo.Count), values / значень: $($before.Values.Count)"
        }
        'Power cut halfway / Вимкнення живлення на півдорозі' = {
            $before = Get-Snapshot; $todo = @($safe | Where-Object { -not (Test-Applied $_) }); Start-Sleep -Seconds 1
            if (-not (Stop-TestJob @{ Action = 'apply'; Sel = $todo; Revert = @(); Apps = @(); Retry = $true } 'kill')) { Undo-LastRun; Compare-Snapshot $before ''; return 'the task finished before it could be stopped / завдання встигло завершитися' }
            $run = Get-BrokenRun @(Get-UndoRuns)
            Assert ([bool]$run -and $run.Rows.Count -gt 0) 'The interrupted run was not noticed. / Перерваний запуск не помічено.'
            Undo-LastRun
            Compare-Snapshot $before 'After a power cut and undo / Після вимкнення й відкату.'
            Assert (-not (Get-BrokenRun @(Get-UndoRuns))) 'The interrupted run is still reported after undo. / Після відкату про перерваний запуск і далі нагадують.'
            "values undone / повернуто значень: $($run.Rows.Count)"
        }
        'Cancel halfway / Скасування на півдорозі' = {
            $before = Get-Snapshot; $todo = @($safe | Where-Object { -not (Test-Applied $_) }); Start-Sleep -Seconds 1
            $stopped = Stop-TestJob @{ Action = 'apply'; Sel = $todo; Revert = @(); Apps = @(); Retry = $true } 'cancel'
            Assert (-not (Get-BrokenRun @(Get-UndoRuns))) 'A cancelled run is shown as interrupted. / Скасований запуск показано як перерваний.'
            Undo-LastRun; Compare-Snapshot $before 'After cancel and undo / Після скасування й відкату.'
            if ($stopped) { 'fine / гаразд' } else { 'the task finished before it could be stopped / завдання встигло завершитися' }
        }
        'Tweak details and problem finder / Подробиці твіків і пошук причини' = {
            # the power plan is absent on some servers / схеми живлення на деяких серверах немає
            $none = @($Items.K | Where-Object { $_ -notin $TraceNone -and $_ -ne 'POWERPLAN' -and -not @(Get-TweakDetails $_ @()).Count })
            Assert (-not $none.Count) "No details / Немає подробиць: $($none -join ', ')"
            Assert (-not $script:Tracing) 'Details left the trace mode on. / Подробиці не вимкнули режим перегляду.'
            $bad = @($ProblemList | ForEach-Object { $_.Keys } | Where-Object { $_ -notin $Items.K }); Assert (-not $bad.Count) "Unknown items / Невідомі пункти: $($bad -join ', ')"
            $health = Get-UpdateHealth; Assert ($health.Notes.Count -ge 2) 'Windows Update state is empty. / Стан Windows Update порожній.'
            "problems / проблем: $($ProblemList.Count)"
        }
        'Tweaks with several options / Твіки з кількома варіантами' = {
            $key = 'EX_THISPC'; $what = $Choices[$key]; $read = { (Read-RegText $what.Path $what.Name).Text }; $was = & $read
            $bad = @($Choices.Keys | Where-Object { $_ -notin $Items.K -or -not $ForWhom.ContainsKey($_) }); Assert (-not $bad.Count) "Unknown items / Невідомі пункти: $($bad -join ', ')"
            foreach ($v in 3, 2) {
                Start-Sleep -Seconds 1
                $null = Invoke-TestJob @{ Action = 'apply'; Sel = @($key); Revert = @(); Apps = @(); Picks = @{ $key = $v }; Retry = $true }
                Assert ((& $read) -eq "$v") "Option $v was not set: $(& $read) / Варіант $v не встановлено."
            }
            # a value that is not in the list must be ignored / значення, якого немає у списку, треба відкинути
            Assert (-not (Read-Picks ([pscustomobject]@{ EX_THISPC = 99; NOUPDATE = 'x' })).Count) 'A wrong option was accepted. / Прийнято неправильний варіант.'
            Undo-LastRun; Assert ((& $read) -eq '3') "The first undo gave $(& $read) / Перший відкат дав інше значення."
            Undo-LastRun; Assert ((& $read) -eq $was) "The second undo gave $(& $read) / Другий відкат дав інше значення."
            $lost = @($Items.K | Where-Object { -not $ForWhom.ContainsKey($_) }); Assert (-not $lost.Count) "No 'who needs it' line / Немає рядка «Кому це потрібно»: $($lost -join ', ')"
            "options / варіантів: $($Choices.Count)"
        }
        'Disk cleanup / Очищення диска' = {
            # only folders of the test: the real Temp and the Recycle Bin are not touched
            # лише папки тесту: справжніх Temp і Кошика не чіпаємо
            $here = Join-Path $lab 'clean'; $old = (Get-Date).AddDays(-3)
            foreach ($p in 'Temp\old\sub\a.txt', 'Temp\mixed\new.txt', 'Temp\ApexTune_job\a.txt', 'Local\D3DSCache\x.bin', 'Win\MEMORY.DMP', 'Win\notepad.exe') {
                $f = Join-Path $here $p; $null = New-Item -ItemType Directory -Path (Split-Path $f) -Force; [IO.File]::WriteAllText($f, 'x' * 5000)
            }
            foreach ($e in Get-ChildItem -LiteralPath $here -Recurse -Force | Sort-Object { $_.FullName.Length } -Descending) { if ($e.Name -ne 'new.txt') { $e.CreationTime = $old; $e.LastWriteTime = $old } }
            function Get-CleanDirs { @{ Temp = "$here\Temp"; Local = "$here\Local"; Low = ''; Data = ''; Win = "$here\Win" } }
            $sum = @(& $CleanMeasure $CleanScan.ToString() $FolderSize.ToString() $BinSize.ToString() (Get-BinApi) (Get-CleanDirs) @('temp', 'shaders', 'dumps', 'bin'))
            Assert ($sum.Count -eq 4 -and $sum[0].Size -eq 5000 -and $sum[1].Size -eq 5000 -and $sum[2].Size -eq 5000 -and $sum[3].Size -ge 0) "Wrong sizes / Неправильні розміри: $(@($sum | ForEach-Object { "$($_.Key)=$($_.Size)" }) -join ', ')"
            foreach ($k in 'temp', 'shaders', 'dumps') { Remove-CleanFiles $k }
            $left = @(Get-ChildItem -LiteralPath $here -Recurse -File -Force | ForEach-Object { $_.Name } | Sort-Object)
            Assert (($left -join ',') -eq 'a.txt,new.txt,notepad.exe') "Wrong files are left / Лишилися не ті файли: $($left -join ', ')"
            $empty = @{ Temp = ''; Local = ''; Low = ''; Data = ''; Win = '' }
            $any = @($CleanList | ForEach-Object { & $CleanScan $empty $_.K }); Assert (-not $any.Count) "Empty folders gave files / Порожні шляхи дали файли: $($any -join ', ')"
            # more than 2 GB freed: a plain 0 in [Math]::Max breaks on such numbers in PowerShell 5.1
            # звільнено понад 2 ГБ: на таких числах [Math]::Max із простим 0 у PowerShell 5.1 падає
            [IO.File]::WriteAllText("$here\Win\MEMORY.DMP", 'x'); $script:StepInfo = ''
            & { $sizes = New-Object Collections.Queue; $sizes.Enqueue([long]3221225472); $sizes.Enqueue([long]0); function Get-FolderSize { $sizes.Dequeue() }; Remove-CleanFiles 'dumps' }
            Assert ($script:StepInfo -match '3') "Wrong text for large files / Неправильний текст для великих файлів: $($script:StepInfo)"
            "categories / категорій: $($CleanList.Count)"
        }
        'Edge removal on a copy / Видалення Edge на копії' = {
            # only folders of the test: the real Edge is not touched / лише папки тесту: справжнього Edge не чіпаємо
            $here = Join-Path $lab 'edge'; $edge = "$here\PF\Microsoft\Edge\Application"; $view = "$here\PF\Microsoft\EdgeWebView\Application\120.0.1.1\msedgewebview2.exe"; $data = "$here\User Data"
            function Get-EdgeRoots { "$here\PF" }
            function Get-EdgeDataDir { $data }
            function Stop-Process { }
            $refuse = $false
            function Start-EdgeSetup([string]$File) { $script:LabSetup = $File; if (-not $refuse) { Remove-Item -LiteralPath $edge -Recurse -Force }; return -not $refuse }
            $make = { foreach ($f in "$edge\msedge.exe", "$edge\99.0.1.1\Installer\setup.exe", "$edge\120.0.1.1\Installer\setup.exe", $view, "$data\Default\Bookmarks") { $null = New-Item -ItemType Directory -Path (Split-Path $f) -Force; [IO.File]::WriteAllText($f, 'x') } }
            function Get-OldEdgeDir { "$here\SystemApps\Old" }
            $keep = $script:Results; $script:Results = @(); $script:UndoPath = Join-Path $lab 'edge.csv'
            $null = New-Item -ItemType Directory -Path "$here\SystemApps" -Force
            try {
                & $make; Remove-Edge $false
                Assert ($script:LabSetup -like '*\120.0.1.1\*') "Wrong uninstaller / Не той деінсталятор: $($script:LabSetup)"
                Assert (-not (Test-EdgeInstalled) -and (Test-Path -LiteralPath "$data\Default\Bookmarks")) 'Edge data was deleted without consent. / Дані Edge видалено без згоди.'
                & $make; $refuse = $true; Remove-Edge $true
                Assert ((Test-EdgeInstalled) -and (Test-Path -LiteralPath "$data\Default\Bookmarks")) 'Edge stayed, but its data was deleted. / Edge лишився, а його дані видалено.'
                $refuse = $false
                Remove-Edge $true
                Assert (-not (Test-EdgeInstalled) -and -not (Test-Path -LiteralPath $data)) 'Edge data was not deleted. / Дані Edge не видалено.'
                Assert (Test-Path -LiteralPath $view) 'WebView2 was touched. / Зачеплено WebView2.'
                Assert (-not @(Get-ChildItem -LiteralPath "$here\SystemApps" -Force).Count) 'The temporary folder was left behind. / Лишилася тимчасова папка.'
            } finally { $script:Results = $keep }
            'fine / гаразд'
        }
        'AI page and Defender / Сторінка ШІ та Defender' = {
            $bad = @(foreach ($c in @('', 'hide:aicomponents'), @('hide:about', 'hide:about;aicomponents'), @('hide:aicomponents;about', 'hide:aicomponents;about'), @('showonly:about;aicomponents', 'showonly:about'), @('showonly:about', 'showonly:about')) { $got = Get-AIPageRule $c[0]; if ($got -cne $c[1]) { "$($c[0]) → $got" } })
            Assert (-not $bad.Count) "Wrong rule / Неправильне правило: $($bad -join ', ')"
            # an imitation of Defender: the settings of the real one are not touched / імітація Defender: налаштувань справжнього не чіпаємо
            $script:LabMp = @{ mp_samples = '1'; mp_cloud = '2' }; $script:LabGuard = $false
            function Get-DefenderValue([string]$Id) { $script:LabMp[$Id] }
            function Set-DefenderValue([string]$Id, [int]$Value) { if (-not $script:LabGuard) { $script:LabMp[$Id] = "$Value" } }
            function Get-MpComputerStatus { [pscustomobject]@{ IsTamperProtected = $true } }
            $dir = Join-Path $BackupRoot "Backup_$((Get-Date).AddSeconds(9).ToString('yyyyMMdd_HHmmss'))"; $null = New-Item -ItemType Directory -Path $dir -Force
            $script:UndoPath = Join-Path $dir 'undo.csv'; $script:Results = @(); Save-UndoRun $dir $false
            $script:CurrentItem = 'DF_SAMPLES'; Set-DefenderOff 'mp_samples'
            $script:LabGuard = $true; $script:CurrentItem = 'DF_CLOUD'; Set-DefenderOff 'mp_cloud'; $script:CurrentItem = ''; $script:LabGuard = $false
            Assert ($script:LabMp.mp_samples -eq '2' -and $script:LabMp.mp_cloud -eq '2') 'Wrong values. / Неправильні значення.'
            $script:Results = @([pscustomobject]@{ Id = 'DF_SAMPLES'; State = 'ok' }); Save-UndoRun $dir $true
            $run = @(Get-UndoRuns | Where-Object { $_.Folder -eq $dir -or $dir -like "*$($_.Folder)" })[0]
            $rows = @($run.Rows | Where-Object { -not $_.Data.Undone } | ForEach-Object { $_.Key }) -join ','
            Assert ($rows -eq 'DF_SAMPLES') "A refused change is offered for undo / Відхилену зміну пропонують повернути: $rows"
            $script:Results = @(); Invoke-Undo @(@{ Folder = $run.Folder; Key = 'DF_SAMPLES'; Force = $false })
            Assert ($script:LabMp.mp_samples -eq '1') 'The Defender setting was not restored. / Налаштування Defender не повернуто.'
            'fine / гаразд'
        }
        'Preview of .reg files / Перегляд файлів .reg' = {
            $k = 'HKCU:\Software\ApexTuneLab'; $full = 'HKEY_CURRENT_USER\Software\ApexTuneLab'
            if (Test-Path -LiteralPath $k) { Remove-Item -LiteralPath $k -Recurse -Force }
            $null = New-Item -Path "$k\Gone\Deep", "$k\Keep" -Force
            Set-ItemProperty -LiteralPath $k -Name 'Num' -Value 1 -Type DWord; Set-ItemProperty -LiteralPath $k -Name 'Same' -Value 'a\b "c"' -Type String; Set-ItemProperty -LiteralPath $k -Name 'Drop' -Value 'x' -Type String
            $file = Join-Path $lab 'sample.reg'
            [IO.File]::WriteAllText($file, (@('Windows Registry Editor Version 5.00', '', "[$full]", '"Num"=dword:fffffffe', '"Same"="a\\b \"c\""', '"Drop"=-', '"New"="text"', '"Bin"=hex:01,02,\', '  0a,ff', '"Exp"=hex(2):25,00,54,00,45,00,4d,00,50,00,25,00,00,00', '"Many"=hex(7):61,00,00,00,62,00,00,00,00,00', '"Big"=hex(b):01,00,00,00,00,00,00,00', '@="default"', '', "[-$full\Gone]", '', "[$full\Empty]", '') -join "`r`n"), [Text.Encoding]::Unicode)
            $look = @(Get-RegPreview @($file))[0]
            $got = @($look.Rows | ForEach-Object { "$($_.What):$($_.Name)" }) -join ' '
            $want = 'change:Num same:Same del:Drop add:New add:Bin add:Exp add:Many add:Big add: delkey: newkey:'
            Assert ($got -eq $want -and -not $look.Bad -and -not $look.Unread) "Wrong preview / Неправильний перегляд: $got ($($look.Unread))"
            Assert ((Read-RegText $k 'Num').Text -eq '1' -and (Test-Path -LiteralPath "$k\Gone")) 'The preview changed the registry. / Перегляд змінив реєстр.'
            $p = Start-Process reg.exe -PassThru -WindowStyle Hidden -ArgumentList "import `"$file`""; $null = $p.Handle; $null = $p.WaitForExit(30000)
            # after a real import everything must match the preview / після справжнього імпорту все має збігтися з переглядом
            $bad = @($look.Rows | Where-Object { $_.What -in 'change', 'add', 'same', 'del' } | Where-Object { (Read-RegText $k $_.Name).Text -cne $_.New } | ForEach-Object { "$($_.Name): $($_.New) / $((Read-RegText $k $_.Name).Text)" })
            Assert (-not $bad.Count -and -not (Test-Path -LiteralPath "$k\Gone") -and (Test-Path -LiteralPath "$k\Empty")) "The import differs from the preview / Імпорт відрізняється від перегляду: $($bad -join '; ')"
            $again = @(@(Get-RegPreview @($file))[0].Rows | Where-Object { $_.What -ne 'same' }); Assert (-not $again.Count) 'After the import the preview still shows changes. / Після імпорту перегляд і далі показує зміни.'
            [IO.File]::WriteAllText($file, 'hello'); Assert (@(Get-RegPreview @($file))[0].Bad) 'A text file was taken for .reg. / Текстовий файл прийнято за .reg.'
            Remove-Item -LiteralPath $k -Recurse -Force
            "rows / рядків: $($look.Rows.Count)"
        }
        'Update cache and returned apps / Кеш оновлень і повернуті програми' = {
            $a = Join-Path $lab 'cache\DataStore'; $b = Join-Path $lab 'cache\Busy'
            foreach ($d in $a, "$a.ApexTune.bak", $b, "$b.ApexTune.bak") { $null = New-Item -ItemType Directory -Path $d -Force; [IO.File]::WriteAllText((Join-Path $d 'f.txt'), (Split-Path $d -Leaf)) }
            $hold = [IO.File]::Open("$b.ApexTune.bak\f.txt", 'Open', 'Read', 'None')
            try { $stuck = @(Move-UpdateCache @($a, $b, (Join-Path $lab 'cache\Nothing')) $null 1) } finally { $hold.Close() }
            Assert (-not (Test-Path -LiteralPath $a) -and [IO.File]::ReadAllText("$a.ApexTune.bak\f.txt") -eq 'DataStore') 'The cache was not moved aside. / Кеш не відсунуто.'
            Assert ($stuck.Count -eq 1 -and $stuck[0] -eq $b -and (Test-Path -LiteralPath "$b\f.txt")) "A busy folder was handled wrongly / Зайняту папку оброблено неправильно: $($stuck -join ', ')"
            $here = @($BundledApps.Keys | Select-Object -First 1)
            function Get-BundledApps { $here }
            $gone = @($BundledApps.Keys)[1]
            Add-RemovedApps @($here[0], $gone); Assert ((@((Read-RemovedApps).Apps) -join ',') -eq $gone) 'The list of removed apps is wrong. / Список видалених програм неправильний.'
            Assert (-not @((Get-ReturnedApps @()).Apps).Count) 'An app was reported as returned too early. / Програму зарано названо повернутою.'
            $here = @($gone); $back = Get-ReturnedApps @()
            Assert ((@($back.Apps) -join ',') -eq $gone -and -not $back.Updated) 'The returned app was not noticed. / Повернуту програму не помічено.'
            Remove-Item -LiteralPath (Join-Path $Root 'Data\RemovedApps.json') -Force -ErrorAction SilentlyContinue
            'fine / гаразд'
        }
        'New windows open / Нові вікна відкриваються' = {
            Add-Type -AssemblyName PresentationFramework, PresentationCore, WindowsBase
            $file = Join-Path $lab 'view.reg'; [IO.File]::WriteAllText($file, "Windows Registry Editor Version 5.00`r`n`r`n[HKEY_CURRENT_USER\Software\ApexTuneLab]`r`n`"a`"=dword:1`r`n", [Text.Encoding]::Unicode)
            $global:LabTitles = New-Object Collections.ArrayList
            # closes every window that opens / закриває кожне вікно, що відкрилося
            $timer = New-Object Windows.Threading.DispatcherTimer; $timer.Interval = [TimeSpan]::FromMilliseconds(300)
            $timer.Add_Tick({ foreach ($s in @([Windows.Interop.HwndSource]::CurrentSources)) { $w = $s.RootVisual; if ($w -is [Windows.Window] -and $w.IsLoaded) { [void]$global:LabTitles.Add([string]$w.Title); $w.Close() } } })
            $timer.Start()
            try {
                Show-TweakDetails @{ Title = 'Details'; About = 'x'; Applied = $false; Boot = $true; Undo = 'x'; Risks = @('x') } @(Get-TweakDetails 'VISUAL' @())
                $reply = Show-RegPreview @($file); $point = Show-RestoreQuestion; $repair = Show-UpdateRepair (Get-UpdateHealth); $edge = Show-EdgeDialog
                $again = Show-Comparison @{ Base = @{ Time = (Get-Date).AddHours(-2); Ram = [long]6442450944; Procs = 231; Up = 600 }; Now = @{ Ram = [long]3221225472; Procs = 180; Up = 700 }; Changed = Get-Date; Logged = $true; BootWas = 39000.0; BootWasN = 3; BootNow = 29000.0; BootNowN = 2 } $false
                $set = Show-SetPicker @(@{ Id = 'x'; T = 'Set'; I = 0xE7FC; For = 'x'; All = 3; On = 1; New = 1; Add = 1; Left = 1 })
                $one = [pscustomobject]@{ Key = 'x'; Title = 'x'; Text = 'x'; Place = 'x'; Own = 'x'; Risks = @('x'); Final = 'x'; Boot = $true; Undo = $false }
                $look = Show-TweakView 'View' 'x' @(foreach ($kind in $ViewKinds.Keys) { [pscustomobject]@{ Item = $one; Kind = $kind; Tab = 'A'; Section = 'B'; Lock = $false; On = $true; Care = $true; Why = 'x' } }) @('A', 'C') 'x'
                $ask = Show-QuickAsk 'Ask' 'x' @('x', @{ T = 'x'; C = $Theme.Warn }) @(@{ T = 'No' }, @{ T = 'Yes'; V = 'go'; Main = $true })
                $null = New-SpaceRow 'x' '' 3221225472 6442450944 $null 'C:\x'
            } finally { $timer.Stop() }
            Assert ($global:LabTitles.Count -eq 9) "Windows opened / Відкрито вікон: $($global:LabTitles.Count)"
            Assert ($reply -eq 'No' -and -not $point -and -not $repair -and $null -eq $edge -and -not $again -and -not $set -and -not $look -and -not $ask) 'A closed window counts as consent. / Закрите вікно вважається згодою.'
            'windows / вікон: 9'
        }
        'Quiet Visual C++ install / Тихе встановлення Visual C++' = {
            # nothing is downloaded or started / нічого не завантажується й не запускається
            $script:LabVc = @()
            function Test-VCRuntimeInstalled { $false }
            function Get-OfficialSetupFile([string]$Name) { $Name }
            function Start-Installer([string]$Path, [string[]]$Keys) { $script:LabVc += "$Path $Keys".Trim() }
            $null = Install-VisualCRuntimes @()
            Assert ($script:LabVc.Count -ge 11) "Too few packages / Замало пакетів: $($script:LabVc.Count)"
            $bad = @($script:LabVc | Where-Object { $_ -notmatch ' /(q|Q|quiet|passive)' }); Assert (-not $bad.Count) "These would open their own windows / Ці відкрили б свої вікна: $($bad -join ', ')"
            "packages / пакетів: $($script:LabVc.Count)"
        }
        'Result check and unknown state / Перевірка результату й невідомий стан' = {
            $keep = $script:Results; $script:Results = @(); $keepLog = $script:LogPath; $script:LogPath = ''; $script:Ctl = Join-Path $lab 'none.xml'; $script:T = @{}; $script:Num = 0; $script:Total = 1
            $k = 'HKCU:\Software\ApexTuneLab'; $out = [Console]::Out; [Console]::SetOut((New-Object IO.StringWriter))
            $was = @{}; foreach ($n in 'EX_EXT', 'HIBER', 'UI_ADS', 'FS') { $was[$n] = $Blocks[$n]; $script:T[$n] = 1 }
            try {
                # Windows answers nothing / Windows не відповідає
                function Get-NetFirewallProfile { }
                function Get-MMAgent { }
                function Get-ComputerSystemCached { [pscustomobject]@{ TotalPhysicalMemory = 32GB } }
                function Get-FeatureState { 'Unknown' }
                $unknown = @('HD_FIREWALL', 'ES_MEMCOMP', 'HD_SMB1', 'PR_RECALL' | ForEach-Object { (Read-Tweak $_).State }) -join ','
                function Get-ComputerSystemCached { [pscustomobject]@{ TotalPhysicalMemory = 8GB } }
                $small = Read-Tweak 'ES_MEMCOMP'
                # a silent failure, an honest change, a change after a restart, an error code
                # мовчазна невдача, справжня зміна, зміна після перезавантаження, код помилки
                $Blocks['EX_EXT'] = { Act $true { } }
                $Blocks['UI_ADS'] = { Act (-not (Test-Path -LiteralPath $k)) { $null = New-Item -Path $k -Force } }
                $Blocks['FS'] = { Act $false { } }
                $Blocks['HIBER'] = { Act $true { cmd.exe /c exit 5; if ($LASTEXITCODE -ne 0) { throw "code $LASTEXITCODE" } } }
                foreach ($n in 'EX_EXT', 'UI_ADS', 'FS', 'HIBER') { Do-Step $n }
                $got = @($script:Results | ForEach-Object { "$($_.Id)=$($_.State)" }) -join ' '
            } finally {
                [Console]::SetOut($out); foreach ($n in $was.Keys) { $Blocks[$n] = $was[$n] }
                Remove-Item -LiteralPath $k -Recurse -Force -ErrorAction SilentlyContinue
                $script:Results = $keep; $script:LogPath = $keepLog; $script:Ctl = $null
            }
            Assert ($unknown -eq 'unknown,unknown,unknown,unknown') "No answer was taken for an answer / Мовчання прийнято за відповідь: $unknown"
            Assert ($small.State -eq 'none' -and $small.Why) "Wrong state with 8 GB / Неправильний стан з 8 ГБ: $($small.State)"
            Assert ($got -eq 'EX_EXT=warn UI_ADS=ok FS=boot HIBER=fail') "Wrong results / Неправильні результати: $got"
            'fine / гаразд'
        }
        'Restore point and safety copies / Точка відновлення й запасні копії' = {
            # an imitation: no real point is created / імітація: справжня точка не створюється
            $keepKey = $RestoreKey; $RestoreKey = 'HKCU:\Software\ApexTuneLab\Restore'; $name = 'SystemRestorePointCreationFrequency'
            $keep = $script:Results; $script:Results = @(); $script:LabPoints = 1; $script:LabMode = 'ok'; $script:LabSeen = @()
            function Enable-ComputerRestore { }
            function Get-ComputerRestorePoint { 1..$script:LabPoints | ForEach-Object { [pscustomobject]@{ SequenceNumber = $_ } } }
            function Test-OldFrequency { $false }
            function Checkpoint-Computer {
                [CmdletBinding()]param($Description, $RestorePointType)
                $script:LabSeen += Get-RegValue $RestoreKey $name
                if ($script:LabMode -eq 'error') { throw 'refused' }
                if ($script:LabMode -eq 'warn') { Write-Warning 'too often'; return }
                if ($script:LabMode -eq 'ok') { $script:LabPoints++ }
            }
            function Try-Point([string]$Mode, $Before) {
                $script:LabMode = $Mode; Start-Step
                $null = New-Item -Path $RestoreKey -Force
                if ($null -ne $Before) { Set-ItemProperty -LiteralPath $RestoreKey -Name $name -Value $Before -Type DWord }
                $ok = try { $null = New-RestorePoint; 'made' } catch { 'failed' }
                "$ok/$(Get-RegValue $RestoreKey $name)"
            }
            try {
                $got = @((Try-Point 'ok' $null), (Try-Point 'ok' 1440), (Try-Point 'warn' 1440), (Try-Point 'error' $null), (Try-Point 'silent' 30)) -join ' '
                Assert ($got -eq 'made/ made/1440 failed/1440 failed/ failed/30') "Wrong result or the limit was not restored / Неправильний результат або обмеження не повернуто: $got"
                Assert (-not @($script:LabSeen | Where-Object { $_ -ne 0 }).Count) 'The limit was not lifted while the point was created. / Обмеження не знято на час створення точки.'
                Assert ('RP' -notin $Items.K -and -not $Blocks.Contains('RP')) 'The restore point is still among the tweaks. / Точка відновлення досі серед твіків.'
                $dir = Join-Path $lab 'copies'; $null = New-Item -ItemType Directory -Path $dir -Force
                Save-SafetyCopies $dir @(@{ Key = 'HKCU\Control Panel\Mouse'; File = 'a.reg'; T = 'a' }, @{ Key = 'HKCU\Software\ApexTuneNoSuchKey'; File = 'b.reg'; T = 'b' })
                Assert ((Test-Path -LiteralPath "$dir\a.reg") -and -not @($script:Results | Where-Object { $_.Id -eq 'COPY' }).Count) 'A good copy was reported as failed. / Справну копію названо невдалою.'
                Save-SafetyCopies $dir @(@{ Key = 'HKCU\Control Panel\Mouse'; File = 'no\such\a.reg'; T = 'broken' })
                Assert (@($script:Results | Where-Object { $_.Id -eq 'COPY' -and $_.State -eq 'warn' -and $_.Note -match 'broken' }).Count -eq 1) 'A missing copy was not reported. / Про відсутню копію не повідомлено.'
            } finally { $RestoreKey = $keepKey; $script:Results = $keep; Remove-Item -LiteralPath 'HKCU:\Software\ApexTuneLab' -Recurse -Force -ErrorAction SilentlyContinue }
            'fine / гаразд'
        }
        'Slow checks in the background / Повільні перевірки у фоні' = {
            Add-Type -AssemblyName PresentationFramework, PresentationCore, WindowsBase
            $global:LabBack = @{}; $frame = New-Object Windows.Threading.DispatcherFrame; $global:LabFrame = $frame
            $done = { if ($global:LabBack.Count -eq 4) { $global:LabFrame.Continue = $false } }
            Start-Background { Get-UpdateHealth } @() { param($r, $why) $global:LabBack.update = @{ R = $r; Why = $why }; & $done } @('Get-UpdateHealth', 'Test-RestartPending', 'Get-RegValue', 'Format-Size', 'Get-ComputerSystemCached') @{ UpdateServices = $UpdateServices; UpdatePolicies = $UpdatePolicies; UpdatePolicyKey = $UpdatePolicyKey } 60
            Start-Background { Get-StartupEntries } @() { param($r, $why) $global:LabBack.start = @{ R = $r; Why = $why }; & $done } @('Get-StartupEntries', 'Get-StartupTarget', 'New-StartupEntry', 'Get-StoreStartup') @{ PackageInfo = $PackageInfo } 60
            Start-Background { throw 'lab' } @() { param($r, $why) $global:LabBack.bad = @{ R = $r; Why = $why }; & $done }
            Start-Background { Start-Sleep -Seconds 30 } @() { param($r, $why) $global:LabBack.slow = @{ R = $r; Why = $why }; & $done } $null $null 1
            $stop = New-Object Windows.Threading.DispatcherTimer; $stop.Interval = [TimeSpan]::FromSeconds(90); $stop.Add_Tick({ $global:LabFrame.Continue = $false }); $stop.Start()
            [Windows.Threading.Dispatcher]::PushFrame($frame); $stop.Stop()
            $b = $global:LabBack
            Assert ($b.Count -eq 4) "Only these answered / Відповіли лише: $($b.Keys -join ', ')"
            Assert ($b.update.R.Count -eq 1 -and $b.update.R[0].Notes.Count -ge 2) "Windows Update: $($b.update.Why)"
            Assert (-not $b.start.Why -and $b.start.R.Count -eq @(Get-StartupEntries).Count) "Startup / Автозавантаження: $($b.start.Why) $($b.start.R.Count)"
            Assert ($b.bad.Why -match 'lab' -and $b.slow.Why) 'A failure or silence was not reported. / Про невдачу або мовчання не повідомлено.'
            'fine / гаразд'
        }
        'Undo of services and scheduled tasks / Відкат служб і завдань Планувальника' = {
            $names = 'MapsBroker', 'Fax', 'RetailDemo', 'RemoteRegistry', 'WMPNetworkSvc', 'wisvc', 'WpcMonSvc', 'TrkWks', 'WalletService', 'SEMgrSvc', 'SmsRouter'
            $look = { @($names | ForEach-Object { "$_=$(Get-UndoNow ([pscustomobject]@{ Type = 'service'; Target = $_; Name = '' }))" }) -join ', ' }
            $before = & $look
            if (-not (Test-Applied 'SERV')) {
                $null = Invoke-TestJob @{ Action = 'apply'; Sel = @('SERV'); Revert = @(); Apps = @(); Retry = $true }
                Assert ((& $look) -ne $before) 'The services were not turned off. / Служби не вимкнено.'
                $null = Invoke-TestJob @{ Action = 'revert'; Revert = @('SERV') }
                Assert ((& $look) -eq $before) "Services differ / Служби відрізняються: $before → $(& $look)"
            }
            # Windows Update off and back / вимкнути оновлення Windows і повернути
            $names = 'wuauserv', 'UsoSvc'; $rule = { (Read-RegText 'HKLM:\SOFTWARE\Policies\Microsoft\Windows\WindowsUpdate\AU' 'NoAutoUpdate').Text }
            if (-not (Test-Applied 'UPDATEOFF')) {
                $before = "$(& $look); $(& $rule)"
                Start-Sleep -Seconds 1
                $null = Invoke-TestJob @{ Action = 'apply'; Sel = @('UPDATEOFF'); Revert = @(); Apps = @(); Retry = $true }
                Assert (Test-Applied 'UPDATEOFF') "Updates were not turned off / Оновлення не вимкнено: $(& $look); $(& $rule)"
                $null = Invoke-TestJob @{ Action = 'revert'; Revert = @('UPDATEOFF') }
                Assert ("$(& $look); $(& $rule)" -eq $before) "Updates differ / Оновлення відрізняються: $before → $(& $look); $(& $rule)"
            }
            $task = 'ApexTune Lab'
            $null = Register-ScheduledTask -TaskName $task -TaskPath '\' -Action (New-ScheduledTaskAction -Execute 'cmd.exe' -Argument '/c exit') -Force
            try {
                $dir = Join-Path $BackupRoot "Backup_$((Get-Date).AddSeconds(5).ToString('yyyyMMdd_HHmmss'))"; $null = New-Item -ItemType Directory -Path $dir -Force
                $script:UndoPath = Join-Path $dir 'undo.csv'; $script:CurrentItem = 'PR_CEIP'; $script:Results = @(); Save-UndoRun $dir $false
                Disable-Task '\' $task; $script:CurrentItem = ''
                Assert ([string](Get-ScheduledTask -TaskName $task).State -eq 'Disabled') 'The task was not turned off. / Завдання не вимкнено.'
                $null = Invoke-TestJob @{ Action = 'undo'; Undo = @(@{ Folder = $dir; Key = 'PR_CEIP'; Force = $false }) }
                Assert ([string](Get-ScheduledTask -TaskName $task).State -ne 'Disabled') 'The task was not turned back on. / Завдання не ввімкнено.'
            } finally { Unregister-ScheduledTask -TaskName $task -Confirm:$false -ErrorAction SilentlyContinue }
            'services and a task / служби й завдання'
        }
        'Uninstalling a program and its leftovers / Видалення програми та її залишків' = {
            $name = 'ApexTune Probe'; $key = "HKCU:\Software\Microsoft\Windows\CurrentVersion\Uninstall\$name"
            $dir = Join-Path $env:ProgramFiles $name; $config = Join-Path $env:APPDATA $name
            foreach ($d in $dir, $config) { $null = New-Item -ItemType Directory -Path $d -Force; [IO.File]::WriteAllText((Join-Path $d 'a.txt'), 'x') }
            $null = New-Item -Path $key -Force
            foreach ($v in @{ DisplayName = $name; Publisher = 'ApexTune Lab'; InstallLocation = $dir; UninstallString = "cmd.exe /c reg delete `"HKCU\Software\Microsoft\Windows\CurrentVersion\Uninstall\$name`" /f" }.GetEnumerator()) { $null = New-ItemProperty -Path $key -Name $v.Key -Value $v.Value }
            $app = Get-InstalledApps | Where-Object { $_.DisplayName -eq $name } | Select-Object -First 1
            Assert ([bool]$app) 'The program is not in the list of installed ones. / Програми немає у списку встановлених.'
            $text = Invoke-TestJob @{ Action = 'uninstall'; Uninstall = @(ConvertTo-UninstallJob $app) }
            Assert ($text -match '##U\|([A-Za-z0-9+/=]+)') 'No uninstall result. / Немає результату видалення.'
            $result = [Text.Encoding]::UTF8.GetString([Convert]::FromBase64String($Matches[1])) | ConvertFrom-Json
            Assert ([bool]$result.Removed) "The program was not removed / Програму не видалено: $($result.Note)"
            $found = @($result.Items | ForEach-Object { $_.Path }); Assert ($dir -in $found -and $config -in $found) "Not all leftovers were found / Знайдено не всі залишки: $($found -join '; ')"
            $null = Invoke-TestJob @{ Action = 'cleanup'; Batch = @(@{ App = $result.App; Items = @($result.Items) }) }
            Assert (-not (Test-Path -LiteralPath $dir) -and -not (Test-Path -LiteralPath $config)) 'The leftovers were not removed. / Залишки не прибрано.'
            # a game of Steam and the like: the command only opens the launcher, the entry goes away later
            # гра зі Steam чи подібного лаунчера: команда лише відкриває лаунчер, а запис зникає пізніше
            $name = 'ApexTune Probe Game'; $key = "HKCU:\Software\Microsoft\Windows\CurrentVersion\Uninstall\$name"
            $dir = Join-Path $env:ProgramFiles $name; $launcher = Join-Path $env:ProgramFiles 'Apex Probe Launcher\games'
            foreach ($d in $dir, $launcher) { $null = New-Item -ItemType Directory -Path $d -Force; [IO.File]::WriteAllText((Join-Path $d 'a.ico'), 'x') }
            $null = New-Item -Path $key -Force
            foreach ($v in @{ DisplayName = $name; InstallLocation = $dir; DisplayIcon = "$launcher\a.ico"; UninstallString = "powershell.exe -NoProfile -Command `"Start-Sleep 4; Remove-Item -LiteralPath 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Uninstall\$name'; ' steam://uninstall/1'`"" }.GetEnumerator()) { $null = New-ItemProperty -Path $key -Name $v.Key -Value $v.Value -Force }
            $app = Get-InstalledApps | Where-Object { $_.DisplayName -eq $name } | Select-Object -First 1
            $text = Invoke-TestJob @{ Action = 'uninstall'; Uninstall = @(ConvertTo-UninstallJob $app) }
            Assert ($text -match '##U\|([A-Za-z0-9+/=]+)') 'No result for the game. / Немає результату для гри.'
            $result = [Text.Encoding]::UTF8.GetString([Convert]::FromBase64String($Matches[1])) | ConvertFrom-Json; $paths = @($result.Items | ForEach-Object { $_.Path })
            Remove-Item -LiteralPath $dir, (Split-Path $launcher) -Recurse -Force -ErrorAction SilentlyContinue
            Assert ([bool]$result.Removed) "The game was removed, but this was not noticed / Гру видалено, але цього не помічено: $($result.Note)"
            Assert ($dir -in $paths -and -not @($paths | Where-Object { $_ -like '*Probe Launcher*' }).Count) "Wrong leftovers of the game / Неправильні залишки гри: $($paths -join '; ')"
            "leftovers removed / залишків прибрано: $($found.Count)"
        }
        'Dead startup entry / Мертвий запис автозавантаження' = {
            $run = 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Run'
            if (-not (Test-Path -LiteralPath $run)) { $null = New-Item -Path $run -Force }
            $null = New-ItemProperty -Path $run -Name 'Apex Dead [1]' -Value "`"$env:SystemDrive\ApexTune_gone\x.exe`"" -Force
            $null = New-ItemProperty -Path $run -Name 'Apex Live' -Value "$env:SystemRoot\System32\notepad.exe" -Force
            $list = @(Get-StartupEntries); $dead = $list | Where-Object { $_.Value -eq 'Apex Dead [1]' } | Select-Object -First 1; $live = $list | Where-Object { $_.Value -eq 'Apex Live' } | Select-Object -First 1
            Assert ($dead -and (Test-DeadEntry $dead)) 'The dead entry was not recognized. / Мертвий запис не розпізнано.'
            Assert ($live -and -not (Test-DeadEntry $live)) 'A working entry was marked as dead. / Робочий запис позначено мертвим.'
            Remove-StartupEntry $dead
            $names = (Get-Item -LiteralPath $run).GetValueNames()
            Remove-ItemProperty -LiteralPath $run -Name 'Apex Live' -ErrorAction SilentlyContinue
            Assert ('Apex Dead [1]' -notin $names -and 'Apex Live' -in $names) 'The wrong entry was removed. / Прибрано не той запис.'
            'a copy of the entry is kept / копію запису збережено'
        }
        'Drives, folders, problem report / Диски, папки, звіт про помилку' = {
            $dir = Join-Path $lab 'space'; $null = New-Item -ItemType Directory -Path "$dir\a\b", "$dir\c" -Force
            [IO.File]::WriteAllBytes("$dir\a\b\1.bin", (New-Object byte[] 12MB)); [IO.File]::WriteAllBytes("$dir\c\2.bin", (New-Object byte[] 3MB))
            Add-Type -TypeDefinition $SpaceSource -IgnoreWarnings; $scan = New-Object ApexTune.Space; $scan.Scan($dir)
            Assert ($scan.Root.Size -eq 15MB -and $scan.Root.Items[0].Name -eq 'a' -and $scan.Big.Count -eq 1) "Wrong size / Неправильний розмір: $($scan.Root.Size)"
            Initialize-SetupFolder
            Assert (@(Get-ChildItem -Path (Join-Path $SetupDir '1_Reg\*.reg')).Count -eq 1 -and (Test-Path -LiteralPath (Join-Path $SetupDir '4_GPU'))) 'The Setup folders were not created. / Папки Setup не створено.'
            [IO.File]::WriteAllText((Join-Path $LogDir 'ApexTune_probe.txt'), "C:\Users\$env:USERNAME\x $env:USERNAME $env:COMPUTERNAME")
            $x = Join-Path $lab 'report'; Expand-Archive -LiteralPath (New-ProblemReport @('EX_EXT') '') -DestinationPath $x
            $all = @(Get-ChildItem -LiteralPath $x -File | ForEach-Object { [IO.File]::ReadAllText($_.FullName) }) -join "`n"
            Assert ($all -match 'ApexTune' -and $all -notmatch [regex]::Escape($env:COMPUTERNAME) -and $all -notmatch "\b$([regex]::Escape($env:USERNAME))\b") 'Personal data is left in the report. / У звіті лишилися особисті дані.'
            'fine / гаразд'
        }
        'Program icons / Іконки програм' = {
            Add-Type -AssemblyName PresentationCore, PresentationFramework, WindowsBase
            $none = @($script:AppList | Where-Object { -not (Get-CatalogIcon $_) } | ForEach-Object { $_.Name })
            Assert (-not $none.Count) "No icon / Немає іконки: $($none -join ', ')"
            $look = @{}; foreach ($a in $script:AppList) { $look[$a.Name] = Test-DarkIcon (Get-CatalogIcon $a) }
            Assert ($look.Zed -and -not $look.Firefox) 'Dark icons are recognized wrongly. / Темні іконки визначено неправильно.'
            "icons / іконок: $($look.Count)"
        }
        'Driver backup / Копія драйверів' = {
            $list = @(Get-WindowsDriver -Online -ErrorAction Stop | Where-Object { $_.Driver -like 'oem*.inf' })
            if (-not $list.Count) { return 'skipped: the server has no vendor drivers / пропущено: на сервері немає драйверів виробників' }
            $null = Invoke-TestJob @{ Action = 'driversave'; Folder = $lab } 420
            $copy = Get-DriverCopy $lab
            Assert ($copy -and $copy.Count -gt 0 -and (Test-Path -LiteralPath (Join-Path $lab 'ApexTune\Start.bat'))) 'There is no backup. / Копії немає.'
            "drivers / драйверів: $($copy.Count) / $($list.Count)"
        }
        'Undo of imported .reg files / Відкат імпортованих .reg' = {
            $k = 'HKCU:\Software\ApexTuneLab'; $full = 'HKEY_CURRENT_USER\Software\ApexTuneLab'
            if (Test-Path -LiteralPath $k) { Remove-Item -LiteralPath $k -Recurse -Force }
            $mark = { param($Path, $Name, $Value) Write-RegMark "$k$Path" $Name $Value }
            & $mark '' 'Num' 'DWord|1'; & $mark '' 'High' 'DWord|-2'; & $mark '' 'Txt' 'String|1'; & $mark '' '' 'String|default'; & $mark '\Gone\Deep' 'Bin' 'Binary|1,0,255'; & $mark '\Gone\Deep' 'Big' 'QWord|5000000000'
            & $mark '\Gone' 'Many' "MultiString|a`nb"; & $mark '\text/html*' 'V' 'ExpandString|%TEMP%\x'; (Open-RegKey "$k\Gone\Empty" -Create).Close()
            $dump = {
                $todo = New-Object 'Collections.Generic.Stack[string]'; $todo.Push($k)
                @(while ($todo.Count) { $p = $todo.Pop(); $q = Open-RegKey $p; if (-not $q) { continue }; $p; foreach ($n in $q.GetValueNames()) { "$p|$n=$(Get-KeyMark $q $n)" }; foreach ($n in $q.GetSubKeyNames()) { $todo.Push("$p\$n") }; $q.Close() }) | Sort-Object
            }
            $before = (& $dump) -join "`n"; $regDir = Join-Path $SetupDir '1_Reg'; $null = New-Item -ItemType Directory -Path $regDir -Force
            Get-ChildItem -LiteralPath $regDir -Filter *.reg | Remove-Item -Force
            $file = { param($Name, $Lines) [IO.File]::WriteAllText((Join-Path $regDir $Name), ((@('Windows Registry Editor Version 5.00', '') + $Lines + '') -join "`r`n"), [Text.Encoding]::Unicode) }
            & $file 'a.reg' @("[$full]", '"Num"=dword:00000002', '"Num"=dword:00000003', '"Txt"=dword:00000001', '@=-', '"New"="n"', '"High"=dword:ffffffff', "[-$full\Gone]", "[$full\Gone]", '"Many"="other"', "[$full\One\Two]", '"v"=hex:01', "[$full\text/html*]", '"V"="changed"', "[$full\Bare]")
            & $file 'b.reg' @("[$full]", '"Num"=dword:00000009', 'a broken line')
            $null = Invoke-TestJob @{ Action = 'setup'; Setup = @('REG') }
            $after = (& $dump) -join "`n"; $run = @(Get-UndoRuns)[0]
            Assert ($after -match 'Num=DWord\|9' -and $after -match 'New=String\|n' -and $after -notmatch 'Deep') 'The files were not imported. / Файли не імпортовано.'
            Assert ($run.Finished -and @($run.Rows | Where-Object { $_.Key -notin 'REG:a.reg', 'REG:b.reg' }).Count -eq 0 -and @($run.Lost).Count -eq 1) 'The import is not in the history. / Імпорту немає в історії.'
            $undo = { param($Force) $null = Invoke-TestJob @{ Action = 'undo'; Undo = @('REG:a.reg', 'REG:b.reg' | ForEach-Object { @{ Folder = $run.Folder; Key = $_; Force = $Force } }) } }
            # a key that got other data stays / розділ, у якому з'явилися інші дані, лишається
            & $mark '\One' 'mine' 'String|x'; & $undo $false
            Assert ((Read-RegMark "$k\One" 'mine') -eq 'String|x' -and -not (Open-RegKey "$k\One\Two")) 'The undo removed data of other programs. / Відкат прибрав чужі дані.'
            Remove-Item -LiteralPath "$k\One" -Recurse -Force
            $now = (& $dump) -join "`n"; Assert ($now -ceq $before) "The registry is not as before / Реєстр не такий, як був: $(@(Compare-Object ($before -split "`n") ($now -split "`n") | ForEach-Object { "$($_.SideIndicator) $($_.InputObject)" }) -join '; ')"
            Assert (@(Get-UndoRuns)[0].Left -eq 0) 'The run is not marked as undone. / Запуск не позначено скасованим.'
            Remove-Item -LiteralPath $k -Recurse -Force; Remove-Item -LiteralPath $regDir -Recurse -Force
            "changes / змін: $($run.Rows.Count)"
        }
        'Only one task at a time / Лише одне завдання одночасно' = {
            Assert (-not (Get-ActiveJob)) 'A finished task is shown as running. / Завершене завдання показано як активне.'
            $file = Join-Path $lab 'held.xml'; @{ Action = 'x' } | Export-Clixml -LiteralPath $file
            Assert (Enter-Job $file 'apply') 'The lock was not taken. / Замок не взято.'
            try {
                $live = Get-ActiveJob; Assert ($live -and $live.Process.Id -eq $PID -and $live.Action -eq 'apply') 'The running task was not found. / Активне завдання не знайдено.'
                # another thread is like another process for the lock / інший потік для замка те саме, що інший процес
                $other = [PowerShell]::Create().AddScript({ $m = New-Object Threading.Mutex($false, 'Global\ApexTune_Job'); try { $m.WaitOne(200) } finally { $m.Dispose() } })
                try { Assert (-not @($other.Invoke())[0]) 'A second task could start. / Друге завдання могло початися.' } finally { $other.Dispose() }
            } finally { Exit-Job }
            Assert (-not (Get-ActiveJob)) 'The lock was not released. / Замок не звільнено.'
            Set-FileSafely $ActiveFile (@{ Pid = $PID; Since = '1'; File = $file; Action = 'apply' } | ConvertTo-Json)
            Assert (-not (Get-ActiveJob)) 'An old mark blocks the work. / Стара позначка блокує роботу.'
            [IO.File]::Delete($ActiveFile); 'fine / гаразд'
        }
        'Before and after, notes for this PC / Було і стало, попередження для ПК' = {
            $n = Get-LoadNow; Assert ($n.Ram -gt 0 -and $n.Procs -gt 1) "Wrong numbers / Неправильні числа: $($n.Ram), $($n.Procs)"
            $t = Get-Date; $boots = @(foreach ($p in @(-9, 90000), @(-8, 30000), @(-7, 34000), @(-6, 33000), @(-5, 35000), @(-4, 31000), @(-1.5, 99000), @(-0.5, 21000), @(-0.4, 23000)) { [pscustomobject]@{ Time = $t.AddDays($p[0]); Ms = $p[1] } })
            $runs = @(foreach ($d in -2, -1) { [pscustomobject]@{ Time = $t.AddDays($d); Rows = @(); Foreign = $false } })
            Remove-Item -LiteralPath $CompareFile -Force -ErrorAction SilentlyContinue
            $c = Get-Comparison $runs $boots $n; Assert ($c.BootWas -eq 33000 -and $c.BootNow -eq 22000) "Wrong start time / Неправильний час запуску: $($c.BootWas), $($c.BootNow)"
            $c = Get-Comparison @() @() $n; Assert ($null -eq $c.BootWas -and $null -eq $c.BootNow -and -not $c.Base) 'Numbers appeared from nowhere. / Числа взялися нізвідки.'
            Save-Baseline; $first = Read-Baseline; Assert ([bool]$first) 'The first state was not saved. / Перший стан не збережено.'; Remove-Item -LiteralPath $CompareFile -Force
            foreach ($b in @(& $BootCheck 3)) { Assert ($b.Ms -gt 0) 'A wrong record from the Windows log. / Неправильний запис із журналу Windows.' }
            $two = Get-PcNotes 'AMD Ryzen 9 9950X3D 16-Core Processor'; $one = Get-PcNotes 'AMD Ryzen 7 9800X3D 8-Core Processor'
            Assert ($two.GAMEBAR -and $two.POWERPLAN -and -not $one.GAMEBAR -and -not $one.POWERPLAN) 'The processor was recognized wrongly. / Процесор визначено неправильно.'
            $bad = @($two.Keys | Where-Object { $_ -notin $Items.K }); Assert (-not $bad.Count) "Unknown items / Невідомі пункти: $($bad -join ', ')"
            "processes / процесів: $($n.Procs)"
        }
        'Interrupted update / Обірване оновлення' = {
            $calls = New-Object Collections.ArrayList
            function Start-Process { [void]$calls.Add("$args"); $LabStarted }
            $LabStarted = [Diagnostics.Process]::GetCurrentProcess()
            $files = 'ApexTune.ps1', 'Start.bat', 'App\UI\Gui.ps1', 'App\a.txt'
            $make = { param($To, $Text) foreach ($f in $files) { $p = Join-Path $To $f; $null = [IO.Directory]::CreateDirectory((Split-Path $p)); [IO.File]::WriteAllText($p, "$Text $f") } }
            $is = { param($Home_, $Text) -not @($files | Where-Object { $p = Join-Path $Home_ $_; -not [IO.File]::Exists($p) -or [IO.File]::ReadAllText($p) -ne "$Text $_" }).Count }
            $fresh = { param($Name) $h = Join-Path $lab "cut\$Name"; & $make $h 'old'; & $make "$h\Data\Update\files\ApexTune" 'new'; $null = [IO.Directory]::CreateDirectory("$h\Setup"); [IO.File]::WriteAllText("$h\Setup\mine.txt", 'x'); Save-UpdateScripts "$h\Data\Update"; $h }
            # the power goes off after each step of the replacement / світло зникає після кожного кроку заміни
            foreach ($cut in 0..4) {
                $h = & $fresh "c$cut"; $d = "$h\Data\Update"; $n = "$d\files\ApexTune"; $null = [IO.Directory]::CreateDirectory("$d\previous"); [IO.File]::Move("$d\restore.new", "$d\restore.ps1")
                $steps = { [IO.Directory]::Move("$h\App", "$d\previous\App") }, { [IO.Directory]::Move("$n\App", "$h\App") }, { [IO.File]::Replace("$n\ApexTune.ps1", "$h\ApexTune.ps1", "$d\previous\ApexTune.ps1") }, { [IO.File]::Replace("$n\Start.bat", "$h\Start.bat", "$d\previous\Start.bat") }
                for ($i = 0; $i -lt $cut; $i++) { & $steps[$i] }
                Assert ([IO.File]::Exists("$h\Start.bat")) "There is no Start.bat after step $cut / Немає Start.bat після кроку $cut."
                $calls.Clear(); & "$d\restore.ps1"
                Assert (& $is $h 'old') "The old version did not come back after step $cut / Попередня версія не повернулася після кроку $cut."
                Assert (-not [IO.File]::Exists("$d\restore.ps1") -and $calls.Count -eq 1 -and [IO.File]::Exists("$h\Data\update.txt") -and [IO.File]::Exists("$h\Setup\mine.txt")) "The return did not finish after step $cut / Повернення не завершилося після кроку $cut."
            }
            $over = { param($Home_) & "$Home_\Data\Update\install.ps1" -Wait 2147483000 -Root "$Home_\." }
            # a new version that is still opening is left alone, one that never opened is taken back
            # нову версію, яка ще відкривається, не чіпаємо, а ту, що так і не відкрилася, замінюємо попередньою
            $h = & $fresh 'whole'; & $over $h
            Assert ((& $is $h 'new') -and [IO.File]::ReadAllText("$h\Data\update.txt") -eq 'ok') "The files were not replaced. / Файли не замінено. $([IO.File]::ReadAllText("$h\Data\update.txt"))"
            & "$h\Data\Update\restore.ps1"; Assert (& $is $h 'new') 'A working new version was removed. / Справну нову версію прибрано.'
            [IO.File]::WriteAllText("$h\Data\Update\started.txt", '2147483000|1'); & "$h\Data\Update\restore.ps1"
            Assert (& $is $h 'old') 'A version that does not open was kept. / Версію, яка не відкривається, лишено.'
            # a busy file: everything goes back at once / зайнятий файл: усе одразу повертається
            $h = & $fresh 'busy'; $hold = [IO.File]::Open("$h\ApexTune.ps1", 'Open', 'Read', 'None')
            try { & $over $h } finally { $hold.Close() }
            Assert ((& $is $h 'old') -and [IO.File]::ReadAllText("$h\Data\update.txt") -ne 'ok' -and -not [IO.File]::Exists("$h\Data\Update\restore.ps1")) 'A failed replacement was not undone. / Невдалу заміну не скасовано.'
            Assert ([IO.File]::ReadAllText((Join-Path $Root 'Start.bat')).Contains('Data\Update\restore.ps1')) 'Start.bat does not look for an interrupted update. / Start.bat не шукає обірваного оновлення.'
            'fine / гаразд'
        }
        'Update from an old version and window start / Оновлення зі старої версії та запуск вікна' = {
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
            Assert ([bool]$got.Ok) "Download / Завантаження: $($got.Text)"
            Save-UpdateScripts (Join-Path $old 'Data\Update'); $helper = Join-Path $old 'Data\Update\install.ps1'
            $done = Start-Process cmd.exe -ArgumentList '/c exit' -PassThru -WindowStyle Hidden; $done.WaitForExit()
            $p = Start-Process powershell.exe -PassThru -WindowStyle Hidden -ArgumentList "-NoProfile -ExecutionPolicy Bypass -File `"$helper`" -Wait $($done.Id) -Root `"$old\.`""
            $null = $p.Handle; Assert ($p.WaitForExit(120000)) 'Replacing the files hung. / Заміна файлів зависла.'
            $note = Join-Path $old 'Data\update.txt'; $why = if (Test-Path -LiteralPath $note) { (Get-Content -LiteralPath $note -Raw).Trim() } else { 'ok' }
            $window = $null; $end = (Get-Date).AddSeconds(90)
            while (-not $window -and (Get-Date) -lt $end) { Start-Sleep -Seconds 1; $window = Get-Process powershell -ErrorAction SilentlyContinue | Where-Object { $_.MainWindowTitle -eq "ApexTune $(Get-ShownVersion $AppVersion)" } | Select-Object -First 1 }
            foreach ($q in @(Get-CimInstance Win32_Process -Filter "Name='powershell.exe'" | Where-Object { $_.CommandLine -like "*$old*" })) { Stop-Process -Id $q.ProcessId -Force -ErrorAction SilentlyContinue }
            Assert ($why -eq 'ok') "Replacing files / Заміна файлів: $why"
            Assert ((Get-Tag $old) -eq "v$AppVersion" -and -not (Test-Path -LiteralPath (Join-Path $old 'App\stale.txt'))) 'The files were not replaced. / Файли не замінено.'
            Assert (Test-Path -LiteralPath (Join-Path $old 'Setup\mine.txt')) 'The Setup folder did not survive. / Папка Setup не вціліла.'
            Assert ([bool]$window) 'The window did not open after the update. / Після оновлення вікно не відкрилося.'
            "2000.1.1 → $AppVersion"
        }
        'Program downloads / Завантаження програм' = {
            # the real archive of Microsoft on GitHub: only one small file is taken out of it
            # справжній архів Microsoft на GitHub: з нього береться лише один малий файл
            $dir = Join-Path $lab 'winget'; $null = New-Item -ItemType Directory -Path $dir -Force
            $url = 'https://github.com/microsoft/winget-cli/releases/latest/download/DesktopAppInstaller_Dependencies.zip'
            $got = @(); $why = ''
            foreach ($try in 1..3) {
                try { $got = @(Receive-ZipEntries $url { param($n) $n -like 'x64/Microsoft.VCLibs.140.00_*' } $dir { param($Name, $Got, $All) }); break } catch { $why = "$($_.Exception.GetBaseException().Message)"; Start-Sleep -Seconds 5 }
            }
            Assert ($got.Count -eq 1 -and (Get-Item -LiteralPath $got[0]).Length -gt 500KB) "The file was not taken out of the archive / Файл не вийнято з архіву: $why"
            Add-Type -AssemblyName System.IO.Compression.FileSystem
            $zip = [IO.Compression.ZipFile]::OpenRead($got[0])
            try { Assert ([bool]($zip.Entries | Where-Object { $_.FullName -eq 'AppxSignature.p7x' })) 'The package is damaged. / Пакет пошкоджено.' } finally { $zip.Dispose() }
            foreach ($id in $DirectSetup.Keys) { Assert (@($script:AppList | Where-Object { $_.Id -eq $id -and $_.Repo -like 'https://github.com/*' }).Count -eq 1) "No official page for / Немає офіційної сторінки для $id" }
            'part of the archive / частина архіву'
        }
        'Time left and last state / Час до кінця та минулий стан' = {
            $TimesFile = Join-Path $lab 'Times.json'; $SeenFile = Join-Path $lab 'Seen.json'
            Save-StepTimes @{} @(@{ K = 'install|a'; S = 30; B = 0 }, @{ K = 'install|a'; S = 50; B = 0 }, @{ K = 'clean|temp'; S = 20; B = 1GB })
            $times = Read-StepTimes; $own = Get-StepGuess $times 'install|a'; $clean = Get-StepGuess $times 'clean|temp' 3GB
            Assert ($own.Known -and $own.Sec -eq 40) "Usual time / Звичний час: $($own.Sec)"
            Assert ($clean.Known -and [Math]::Abs($clean.Sec - 60) -lt 0.5) "Cleanup by size / Очищення за розміром: $($clean.Sec)"
            # one long item among quick ones: the bar must neither stop nor go back nor jump
            # один довгий пункт серед швидких: шкала не стоїть, не йде назад і не стрибає
            $rows = @(foreach ($n in 1..6) { @{ Over = $false; Now = $false; Guess = 1.0; Took = 0.0; Known = $false } }); $rows[0].Over = $true; $rows[0].Took = 1.0; $rows[1].Now = $true
            $last = Get-RunShare $rows 0 0 0 5
            foreach ($sec in 1..90) { $now = Get-RunShare $rows $sec 0 0 5; Assert ($now -gt $last -and $now - $last -lt 0.05) "The bar at $sec s / Шкала на $sec с: $last, $now"; $last = $now }
            $left = Get-TimeLeft @(@{ Over = $false; Now = $true; Guess = 40.0; Known = $true }, @{ Over = $false; Now = $false; Guess = 90.0; Known = $true }) 10 0
            Assert ($left -eq 120) "Time left / Залишилося: $left"
            $key = [string]@($Items)[0].K
            Save-LastState @{ At = Get-Date; Applied = @($key); Unsure = @{}; Useless = @{} }
            $seen = Read-LastState @($Items | ForEach-Object { $_.K })
            Assert ($seen -and $key -in $seen.Applied) 'The last state was not read back. / Минулий стан не прочитано.'
            [IO.File]::WriteAllText($SeenFile, '{bro')
            Assert ($null -eq (Read-LastState @($key))) 'A damaged file was accepted. / Пошкоджений файл прийнято.'
            Format-TimeLeft $left
        }
        'Ready-made sets, wake timers / Готові набори, таймери пробудження' = {
            $sets = @(Get-TweakSets); Assert ($sets.Count -ge 4) 'Too few sets / Замало наборів.'
            foreach ($s in $sets) {
                $bad = @($s.K | Where-Object { $_ -notin $Items.K }); Assert (-not $bad.Count) "Set $($s.T): unknown items / невідомі пункти: $($bad -join ', ')"
                Assert (@($s.K | Select-Object -Unique).Count -eq @($s.K).Count) "Set $($s.T): repeated items / повтори."
                # the author's own set may hold anything: the window leaves the risky items unticked / у власному наборі автора може бути будь-що: ризиковане вікно не позначає
                if ($s.Id -eq 'gehi') { continue }
                $bad = @($Items | Where-Object { $_.K -in $s.K -and ($_.RecType -eq 'no' -or $OneWayItems[$_.K]) } | ForEach-Object { $_.K })
                Assert (-not $bad.Count) "Set $($s.T): risky items / ризиковані пункти: $($bad -join ', ')"
            }
            # two groups of Windows functions under one name must not replace each other / дві групи функцій з однією назвою не підміняють одна одну
            $null = New-NativeType 'Lab' @(, @('kernel32.dll', 'GetTickCount', [int], @())); $type = New-NativeType 'Lab' @(, @('kernel32.dll', 'GetCurrentProcessId', [int], @()))
            Assert ([bool]$type.GetMethod('GetCurrentProcessId')) 'Windows functions were mixed up. / Функції Windows переплуталися.'
            $plans = @(Get-PlanIds); $look = { @($plans | ForEach-Object { "$_=$(Get-WakeTimers $_)" }) -join '; ' }
            $before = & $look
            if ((Get-WakeTimers (Get-ActivePlan)) -notmatch '^[12],|,[12]$') { return "sets / наборів: $($sets.Count); wake timers / таймери: $before" }
            $null = Invoke-TestJob @{ Action = 'apply'; Sel = @('PW_WAKE'); Revert = @(); Apps = @(); Retry = $true }
            # Windows may refuse to change a plan that is not in use / план, який не діє, Windows може й не дати змінити
            Assert ((Get-WakeTimers (Get-ActivePlan)) -eq '0,0') "Timers still allowed / Таймери досі дозволено: $(& $look)"
            $null = Invoke-TestJob @{ Action = 'revert'; Revert = @('PW_WAKE') }
            Assert ((& $look) -eq $before) "Undo: was / було $before, now / стало $(& $look)"
            "sets / наборів: $($sets.Count); plans / планів: $($plans.Count)"
        }
        'App telemetry and blue screen / Телеметрія програм і синій екран' = {
            $key = 'TM_VSCODE'; $exe = Join-Path $lab 'Code.exe'; $class = 'HKCU:\SOFTWARE\Classes\Applications\Code.exe'; $open = "$class\shell\open\command"
            $rule = $AppDataList[$key].Reg[0]; $read = { (Read-RegText $rule[0] $rule[1]).Text }; $was = & $read; $had = Test-Path -LiteralPath $class
            if (-not $had -and -not (Test-AppHere $key)) { Assert ((Read-Tweak $key).State -eq 'none') 'An absent app is offered. / Пропонується програма, якої немає.' }
            try {
                if (-not $had) { [IO.File]::WriteAllText($exe, 'x'); $null = New-Item -Path $open -Force; Set-Item -LiteralPath $open -Value "`"$exe`" `"%1`"" }
                Assert (Test-AppHere $key) 'The app was not found. / Програму не знайдено.'
                if ($was -ne $rule[2]) {
                    Start-Sleep -Seconds 1
                    $null = Invoke-TestJob @{ Action = 'apply'; Sel = @($key); Revert = @(); Apps = @(); Retry = $true }
                    Assert ((& $read) -eq $rule[2]) "Telemetry / Телеметрія: $(& $read)"
                    Undo-LastRun; Assert ((& $read) -eq $was) "Undo / Відкат: $(& $read)"
                }
            } finally { if (-not $had) { Remove-Item -LiteralPath $class -Recurse -Force } }
            # the real log must be readable, its contents do not matter / справжній журнал має читатися, а що в ньому, не важливо
            $real = @(& $CrashCheck (Get-Date).AddDays(-30)); $bad = @($real | Where-Object { $_.Time -isnot [datetime] -or $_.Code -le 0 }); Assert (-not $bad.Count) 'Wrong log entries. / Неправильні записи журналу.'
            $at = (Get-Date).AddDays(-1); $run = [pscustomobject]@{ Folder = 'x'; Time = $at; Left = 1; Foreign = $false; Rows = @(@{ Key = 'GM_HAGS'; Data = @{ Undone = '' } }, @{ Key = 'EX_EXT'; Data = @{ Undone = '' } }) }
            $crash = { param([double]$Hours, [long]$Code) [pscustomobject]@{ Time = $at.AddHours($Hours); Code = $Code } }
            $file = $CrashFile; $CrashFile = Join-Path $lab 'crash.json'
            try {
                $hit = Find-TweakCrash @((& $crash 2 159), (& $crash 2.02 159), (& $crash -50 292)) @($run)
                Assert ($hit -and $hit.Before -eq 1 -and ($hit.Likely -join ',') -eq 'GM_HAGS' -and (Get-CrashText $hit @{ GM_HAGS = 'HAGS' }) -match '0x9F') 'The crash was not linked to the changes. / Збій не пов''язано зі змінами.'
                Assert (-not (Find-TweakCrash @((& $crash -2 159)) @($run)) -and -not (Find-TweakCrash @((& $crash 2 0x1C8)) @($run))) 'A false alarm. / Хибна тривога.'
                Save-CrashSeen $hit; Assert (-not (Find-TweakCrash @((& $crash 2 159)) @($run))) 'The reminder came back. / Нагадування повернулося.'
            } finally { $CrashFile = $file }
            "apps here / програм є: $($HereOnly.Count - @(Get-AbsentApps).Count); blue screens / синіх екранів: $($real.Count)"
        }
        'Mouse software and photo viewer / Програми для мишок і старий переглядач фото' = {
            $keys = @('DV_VENDOR', 'AP_PHOTO', 'UI_LOCK' | Where-Object { (Read-Tweak $_).State -eq 'off' }); Assert ('DV_VENDOR' -in $keys) "DV_VENDOR: $((Read-Tweak 'DV_VENDOR').State)"
            $folders = @(Get-VendorFolders | Where-Object { -not $_.Used } | ForEach-Object { $_.Path }); $had = @($folders | Where-Object { [IO.Directory]::Exists($_) })
            # what was there must survive both apply and undo / те, що там було, має пережити і застосування, і відкат
            $own = $folders[-1]; $null = [IO.Directory]::CreateDirectory($own); $file = Join-Path $own 'apextune-test.txt'; [IO.File]::WriteAllText($file, 'x')
            try {
                $null = Invoke-TestJob @{ Action = 'apply'; Sel = $keys; Revert = @(); Apps = @(); Retry = $true }
                $bad = @($keys | Where-Object { -not (Test-Applied $_) }); Assert (-not $bad.Count) "Not applied / Не застосувалося: $($bad -join ', ')"
                foreach ($f in $folders) {
                    $wrote = try { [IO.File]::WriteAllText((Join-Path $f 'setup.exe'), 'x'); $true } catch { $false }
                    Assert (-not $wrote) "The folder is still open / Папка досі відкрита: $f"
                }
                Assert ([IO.File]::ReadAllText($file) -eq 'x') 'The file was lost. / Файл зник.'
                $null = Invoke-TestJob @{ Action = 'revert'; Revert = $keys }
                $bad = @($keys | Where-Object { Test-Applied $_ }); Assert (-not $bad.Count) "Not undone / Не відкотилося: $($bad -join ', ')"
                Assert ([IO.File]::ReadAllText($file) -eq 'x') 'Undo removed a file. / Відкат видалив файл.'
                [IO.File]::WriteAllText($file, 'y')
                $left = @($folders | Where-Object { $_ -ne $own -and $_ -notin $had -and [IO.Directory]::Exists($_) }); Assert (-not $left.Count) "Empty folders left / Лишилися порожні папки: $($left -join ', ')"
            } finally {
                foreach ($f in $folders) { if (Test-FolderLocked $f) { Unlock-Folder $f } }
                Remove-Item -LiteralPath $file -Force -ErrorAction SilentlyContinue
                if ($own -notin $had -and [IO.Directory]::Exists($own) -and -not [IO.Directory]::GetFileSystemEntries($own).Count) { [IO.Directory]::Delete($own) }
            }
            "tweaks / твіків: $($keys -join ', ')"
        }
        'Recycle Bin, square brackets, quick start / Кошик, квадратні дужки, швидкий запуск' = {
            # sizes and removal work in one process, in any order / розмір і видалення працюють в одному процесі, у будь-якому порядку
            foreach ($n in 1, 2) {
                $was = @(& $BinSize (Get-BinApi)); Assert ($was.Count -eq 2) 'No Recycle Bin size. / Немає розміру Кошика.'
                $file = Join-Path $lab "bin$n.txt"; [IO.File]::WriteAllText($file, 'x' * 5000)
                Move-ToRecycleBin $file; Assert (-not (Test-Path -LiteralPath $file)) 'The file was not moved. / Файл не переміщено.'
            }
            $now = @(& $BinSize (Get-BinApi)); Assert ($now[1] -ge $was[1]) "Wrong Recycle Bin size / Неправильний розмір Кошика: $($was -join '/') → $($now -join '/')"
            $keep = $SearchDirs, $script:LogPath, $script:RunCache; $odd = Join-Path $lab 'Tools [x]'; $folder = "$odd\Backup_20260101_120000"
            $null = [IO.Directory]::CreateDirectory($folder)
            try {
                $SearchDirs = @($odd); $script:RunCache = $null; $script:LogPath = "$odd\log.txt"
                [IO.File]::WriteAllText("$folder\undo.csv", '"Type","Target","Name","Kind","Old","Item"' + "`r`n" + '"reg","HKCU:\Software\ApexTuneLab","A","DWord","1","EX_EXT"' + "`r`n")
                $runs = @(Get-UndoRuns); Log 'probe'
                Assert ($runs.Count -eq 1 -and $runs[0].Left -eq 1 -and $runs[0].Count -eq 1 -and (@(Get-RevertableKeys) -join ',') -eq 'EX_EXT') "The history is not visible: $($runs.Count) / Історії не видно."
                Assert ([IO.File]::Exists("$odd\log.txt")) 'The log was not written. / Журнал не записано.'
            } finally { $SearchDirs, $script:LogPath, $script:RunCache = $keep }
            # quick start after an interrupted update: the old version must not come back / швидкий запуск після обірваного оновлення: стара версія не має повернутися
            $home1 = Join-Path $lab 'quick'; $mark = "$home1\Data\Update\restore.ps1"; $null = [IO.Directory]::CreateDirectory((Split-Path $mark)); [IO.File]::WriteAllText($mark, 'x')
            $text = [IO.File]::ReadAllText((Join-Path $repo 'get.ps1'), [Text.Encoding]::UTF8)
            $text = [regex]::Replace($text, "(?m)^(\`$ExpectedSha256\s*=\s*)'[^']*'", "`$1'$(Get-Sha256 $Zip)'").Replace("'C:\ApexTune'", "'$home1'")
            # get.ps1 has its own $zip / у get.ps1 є власна $zip
            $script:QuickStart = 0; $pack = $Zip
            & { function Invoke-WebRequest { param($Uri, $OutFile, [switch]$UseBasicParsing, $TimeoutSec) [IO.File]::Copy($pack, $OutFile) }; function Start-Process { param($FilePath, $Verb) if (-not (Test-Path -LiteralPath $mark)) { $script:QuickStart++ } }; . ([scriptblock]::Create($text)) } | Out-Null
            Assert ($script:QuickStart -eq 1 -and (Test-Path -LiteralPath "$home1\App")) 'Quick start left restore.ps1 in place. / Швидкий запуск лишив restore.ps1.'
            'fine / гаразд'
        }
    }
    $failed = 0; $table = @('| Test / Перевірка | Result / Результат |', '|---|---|')
    foreach ($name in $tests.Keys) {
        $watch = [Diagnostics.Stopwatch]::StartNew()
        try { $note = "✅ $(& $tests[$name] | Select-Object -Last 1)"; Write-Host "OK    $name  $note" }
        catch { $failed++; $note = "❌ $($_.Exception.Message)"; Write-Host "::error title=$name::$($_.Exception.Message -replace '\r?\n', '%0A')" }
        $table += "| $name | $($note -replace '\r?\n', ' ' -replace '\|', '/') ($([int]$watch.Elapsed.TotalSeconds) s) |"
    }
    if ($env:GITHUB_STEP_SUMMARY) { [IO.File]::AppendAllText($env:GITHUB_STEP_SUMMARY, "## ApexTune ${AppVersion}: tests / перевірка`n`n$($table -join "`n")`n", (New-Object Text.UTF8Encoding($false))) }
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
    Write-Host "Tag:     $tag"
    Write-Host "Archive: $zip"
    Write-Host "SHA-256: $hash (written to get.ps1 / записано в get.ps1)"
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
    # a ready archive was put into main: the code comes from it, and the archive itself becomes the release file
    # у main поклали готовий архів: код беремо з нього, а сам архів стає файлом релізу
    Move-Item -LiteralPath $sent -Destination $zip
    Expand-Archive -LiteralPath $zip -DestinationPath (Join-Path $work 'x') -Force
    $source = Join-Path $work 'x\ApexTune'
    foreach ($p in $parts) { if (-not (Test-Path -LiteralPath (Join-Path $source $p))) { throw "ApexTune.zip has no ApexTune\$p. Upload the archive without repacking it. / В ApexTune.zip немає ApexTune\$p. Завантажте архів, не перепаковуючи його." } }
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
if ($LASTEXITCODE -ne 0) { throw 'Could not get the list of releases. / Не вдалося отримати список релізів.' }
$exists = $tag -in $tags
if ($exists -and -not $uploaded) {
    Write-Host "::notice::Release $tag already exists. To make a new one, change the version in ApexTune.ps1. / Реліз $tag уже є. Щоб випустити новий, змініть версію в ApexTune.ps1."
    return
}
if (-not $uploaded) { New-Archive $repo $zip }

# Tests on this Windows machine. If something fails, there is no release. An empty skip-tests.txt in main skips them once.
# Перевірка на цьому Windows-комп'ютері. Якщо щось не працює, реліз не виходить.
# Обійти її один раз можна порожнім файлом skip-tests.txt у main: після випуску він видаляється.
$skipFile = Join-Path $repo 'skip-tests.txt'
$skipped = Test-Path -LiteralPath $skipFile
if ($skipped) { Remove-Item -LiteralPath $skipFile -Force; Write-Host '::warning::skip-tests.txt is present, so the release goes out without tests. / Є файл skip-tests.txt, тому реліз виходить без перевірки.' }
else {
    $shotDir = Join-Path $repo 'shots'
    $problems = @()
    foreach ($mode in 'Smoke', 'SelfTest') {
        # a clean copy for each check: the release archive itself is not touched
        # окрема чиста копія для кожної перевірки: сам архів для релізу не змінюється
        $run = Join-Path $work $mode
        $null = New-Item -ItemType Directory -Path $run -Force
        Expand-Archive -LiteralPath $zip -DestinationPath $run -Force
        $more = if ($mode -eq 'Smoke') { "-Shots `"$shotDir`"" } else { "-Zip `"$zip`"" }
        $p = Start-Process powershell.exe -PassThru -NoNewWindow -ArgumentList "-NoProfile -ExecutionPolicy Bypass -File `"$(Join-Path $repo 'Release.ps1')`" -$mode `"$run\ApexTune`" $more"
        $null = $p.Handle
        if (-not $p.WaitForExit($(if ($mode -eq 'Smoke') { 300000 } else { 720000 }))) { $p.Kill(); $problems += if ($mode -eq 'Smoke') { 'the window did not close in 5 minutes / вікно не закрилося за 5 хвилин' } else { 'the tests did not finish in 12 minutes / перевірки не завершилися за 12 хвилин' } }
        elseif ($mode -eq 'Smoke' -and ($p.ExitCode -ne 0 -or -not (Test-Path -Path "$shotDir\uk_*.png"))) { $problems += 'the ApexTune window did not open or did not switch the language / вікно ApexTune не відкрилося або не змінило мову' }
        elseif ($p.ExitCode -ne 0) { $problems += "failed tests / не пройдено перевірок: $($p.ExitCode)" }
    }
    if ($problems.Count) { throw "The release was not published / Реліз не випущено: $($problems -join '; '). See the reasons above / Причини вказано вище." }
    Write-Host 'All tests passed in Windows PowerShell 5.1. / Усі перевірки пройдено у Windows PowerShell 5.1.'

    # Start time next to the previous release. It only informs: a slow start or a failed measurement never stops the release.
    # Час запуску поруч із попереднім релізом. Це лише довідка: повільний старт чи невдале вимірювання релізу не зупиняє.
    try {
        $sets = [ordered]@{ $tag = $zip }
        $prior = @($tags | Where-Object { $_ -ne $tag }) | Select-Object -First 1
        if ($prior) {
            $null = & gh release download $prior --pattern ApexTune.zip --dir (Join-Path $work 'prior') --clobber
            $priorZip = Join-Path $work 'prior\ApexTune.zip'
            if (Test-Path -LiteralPath $priorZip) { $sets[$prior] = $priorZip }
        }
        $times = @{}
        foreach ($name in $sets.Keys) { $times[$name] = @(); Expand-Archive -LiteralPath $sets[$name] -DestinationPath (Join-Path $work "time_$name") -Force }
        # three starts each, in turn, and the middle result / по три запуски по черзі, береться середній результат
        foreach ($round in 1..3) {
            foreach ($name in $sets.Keys) {
                $run = Join-Path $work "time_$name\ApexTune"; $file = Join-Path $run 'time.txt'
                Remove-Item -LiteralPath $file -Force -ErrorAction SilentlyContinue
                $p = Start-Process powershell.exe -PassThru -NoNewWindow -ArgumentList "-NoProfile -ExecutionPolicy Bypass -File `"$(Join-Path $repo 'Release.ps1')`" -Timing `"$run`""
                $null = $p.Handle
                if (-not $p.WaitForExit(90000)) { $p.Kill(); throw "$name did not open in 90 s / не відкрився за 90 с" }
                if (Test-Path -LiteralPath $file) { $n = [IO.File]::ReadAllText($file).Trim() -split ' '; $times[$name] += [pscustomobject]@{ Shown = [int]$n[0]; Ready = [int]$n[1] } }
            }
        }
        $middle = { param($List, [string]$Field) $v = @($List | ForEach-Object { $_.$Field } | Sort-Object); $v[[int][Math]::Floor(($v.Count - 1) / 2)] / 1000 }
        $rows = @('| Version / Версія | Window, s / Вікно, с | Ready, s / Готове, с | Starts / Запусків |', '|---|---|---|---|'); $ready = @{}
        foreach ($name in $sets.Keys) {
            if (-not $times[$name].Count) { $rows += "| $name | — | — | 0 |"; continue }
            $ready[$name] = & $middle $times[$name] 'Ready'
            $rows += [string]::Format([Globalization.CultureInfo]::InvariantCulture, '| {0} | {1:0.0} | {2:0.0} | {3} |', $name, (& $middle $times[$name] 'Shown'), $ready[$name], $times[$name].Count)
        }
        $rows | ForEach-Object { Write-Host $_ }
        if ($env:GITHUB_STEP_SUMMARY) { [IO.File]::AppendAllText($env:GITHUB_STEP_SUMMARY, "## Start time / Час запуску`n`n$($rows -join "`n")`n", (New-Object Text.UTF8Encoding($false))) }
        if ($prior -and $ready[$tag] -and $ready[$prior] -and $ready[$tag] -gt $ready[$prior] * 1.25 + 0.5) { Write-Host "::warning::$tag starts slower than $prior. / $tag запускається повільніше, ніж $prior." }
        elseif (-not $ready[$tag]) { Write-Host '::warning::The start time was not measured. / Час запуску не виміряно.' }
    } catch { Write-Host "::warning::The start time was not measured / Час запуску не виміряно: $($_.Exception.Message -replace '\r?\n', ' ')" }
}

$hash = Get-Sha256 $zip
Invoke-Tool git @('config', 'user.name', 'github-actions[bot]')
Invoke-Tool git @('config', 'user.email', '41898282+github-actions[bot]@users.noreply.github.com')

# 1. code from the archive, 2. release, 3. get.ps1: the quick start command never points to a release that does not exist yet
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
    # a fourth number is a fix of the same version: v2027.1.1.1 is titled 2027.1.1 (fix)
    # четверте число означає виправлення тієї самої версії: v2027.1.1.1 має назву 2027.1.1 (fix)
    $named = $tag.TrimStart('v') -replace '^(\d+\.\d+\.\d+)\.1$', '$1 (fix)' -replace '^(\d+\.\d+\.\d+)\.(\d+)$', '$1 (fix $2)'
    $release = @('release', 'create', $tag, $zip, '--title', "ApexTune $named")
    # the description comes from RELEASE.md if it is about this very version
    # опис беремо з RELEASE.md, якщо він саме про цю версію
    if ((Test-Path -LiteralPath $about) -and [IO.File]::ReadAllText($about).Contains($named)) { $release += '--notes-file', $about } else { $release += '--generate-notes' }
    Invoke-Tool gh $release
}

Set-GetScript $tag $hash
$last = @('get.ps1'); if ($skipped) { $last += 'skip-tests.txt' }
Save-Main $last "get.ps1 for $tag"
Write-Host "::notice::Release $tag is published / Реліз $tag опубліковано. SHA-256: $hash"
