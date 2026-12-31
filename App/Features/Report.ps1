# «Повідомити про помилку»: журнали й версії в одному архіві без особистих даних.
# Програма нічого не надсилає сама: файл лишається на ПК, доки людина його не передасть.

function Hide-PrivateData([string]$Text, [string[]]$Names) {
    $Text = $Text -replace '(?i)([a-z]:(?:\\|/|\\\\)Users(?:\\\\|\\|/))(?!Public\b|Default\b)[^\\/"''<>|\r\n]+', '${1}<користувач>'
    foreach ($n in $Names | Where-Object { $_ -and $_.Length -ge 3 } | Sort-Object Length -Descending) {
        $Text = $Text -replace "(?i)(?<![\p{L}\p{Nd}])$([regex]::Escape($n))(?![\p{L}\p{Nd}])", '<прибрано>'
    }
    $Text = $Text -replace 'S-1-5-21(-\d+)+', '<SID>'
    $Text = $Text -replace '[\w.+-]+@[\w-]+\.[\w.-]+', '<пошта>'
    $Text = $Text -replace '(?i)\b(?:[0-9a-f]{2}[:-]){5}[0-9a-f]{2}\b', '<MAC>'
    # номери збірок і драйверів зазвичай мають частину, більшу за 255, тому лишаються
    $octet = '(?:25[0-5]|2[0-4]\d|1?\d?\d)'
    return $Text -replace "(?<![\d.])(?!127\.0\.0\.1)$octet(?:\.$octet){3}(?![\d.])", '<IP>'
}

function Get-PrivateNames {
    $env:USERNAME; $env:COMPUTERNAME
    if ($env:USERDOMAIN -notin 'WORKGROUP', 'NT AUTHORITY') { $env:USERDOMAIN }
    foreach ($d in @(Get-ChildItem -LiteralPath (Join-Path $env:SystemDrive 'Users') -Directory -ErrorAction SilentlyContinue)) { if ($d.Name -notin 'Public', 'Default', 'All Users', 'Default User') { $d.Name } }
    try { foreach ($u in @(Get-CimInstance Win32_UserAccount -Filter 'LocalAccount=True' -ErrorAction Stop)) { if ($u.Name -notin 'Administrator', 'Guest', 'DefaultAccount') { $u.Name; $u.FullName } } } catch { }
}

# Повертає шлях до готового архіву
function New-ProblemReport([string[]]$Applied, [string]$Note, [string[]]$Unknown) {
    $names = @(Get-PrivateNames | Where-Object { $_ } | Select-Object -Unique)
    $stage = Join-Path $env:TEMP ('ApexTune_report_' + [guid]::NewGuid().ToString('N'))
    $null = New-Item -ItemType Directory -Path $stage, $ReportDir -Force -ErrorAction Stop
    try {
        $utf = New-Object Text.UTF8Encoding($true)
        $lines = @("ApexTune $AppVersion", "Створено: $(Get-Date -Format 'yyyy-MM-dd HH:mm')", "PowerShell: $($PSVersionTable.PSVersion)", "Windows: $(try { Get-HeaderInfo } catch { [Environment]::OSVersion.VersionString })")
        foreach ($part in @{ N = 'Процесор'; C = 'Win32_Processor'; P = 'Name' }, @{ N = 'Відеокарта'; C = 'Win32_VideoController'; P = 'Name' }, @{ N = 'Материнська плата'; C = 'Win32_BaseBoard'; P = 'Product' }) {
            try { $lines += "$($part.N): $(@(Get-CimInstance $part.C -ErrorAction Stop | ForEach-Object { ([string]$_.($part.P)).Trim() }) -join '; ')" } catch { }
        }
        if ($Note) { $lines += "Останнє завдання: $Note" }
        $lines += '', 'Застосовані пункти:', $(if ($Applied) { ($Applied | Sort-Object) -join ', ' } else { 'немає' })
        if ($Unknown) { $lines += '', 'Не вдалося перевірити:', (($Unknown | Sort-Object) -join ', ') }
        [IO.File]::WriteAllText((Join-Path $stage 'info.txt'), (Hide-PrivateData ($lines -join "`r`n") $names), $utf)
        $logs = @(Get-ChildItem -LiteralPath $LogDir -File -ErrorAction SilentlyContinue | Where-Object { $_.Name -match '^ApexTune_.*\.(txt|json)$' } | Sort-Object LastWriteTime -Descending | Select-Object -First 10)
        foreach ($n in 'startup.txt', 'errors.txt') { $logs += @(Get-ChildItem -LiteralPath $LogDir -Filter $n -File -ErrorAction SilentlyContinue) }
        foreach ($f in $logs) {
            $all = @(Get-Content -LiteralPath $f.FullName -Encoding UTF8 -ErrorAction SilentlyContinue | Select-Object -Last 2000)
            [IO.File]::WriteAllText((Join-Path $stage $f.Name), (Hide-PrivateData ($all -join "`r`n") $names), $utf)
        }
        $zip = Join-Path $ReportDir "ApexTune_problem_$(Get-Date -Format 'yyyyMMdd_HHmmss').zip"
        Add-Type -AssemblyName System.IO.Compression.FileSystem
        [IO.Compression.ZipFile]::CreateFromDirectory($stage, $zip)
        return $zip
    } finally { Remove-Item -LiteralPath $stage -Recurse -Force -ErrorAction SilentlyContinue }
}

function Show-ProblemReport([string[]]$Applied, [string]$Note, [string[]]$Unknown) {
    try { $zip = New-ProblemReport $Applied $Note $Unknown } catch { (Show-Msg "Не вдалося зібрати файл: $($_.Exception.Message)" 'ApexTune' 'OK' 'Error') | Out-Null; return }
    $answer = Show-Msg "Файл готовий:`n$zip`n`nУ ньому останні журнали, версії ApexTune і Windows, назви процесора й відеокарти та список застосованих пунктів. Імена користувачів, назву ПК, пошту й мережеві адреси прибрано. Перегляньте вміст, перш ніж викладати його публічно.`n`nApexTune нічого не надсилає сам. Додайте файл до звернення на GitHub і опишіть, що сталося." 'Повідомити про помилку' 'Choice:Показати файл|Відкрити GitHub!Закрити' 'Information'
    if ($answer -eq 'Відкрити GitHub') { Start-Process explorer.exe 'https://github.com/GeHixgod/ApexTune/issues/new' }
    if ($answer -like '*файл*' -or $answer -like '*GitHub*') { Start-Process explorer.exe "/select,`"$zip`"" }
}
