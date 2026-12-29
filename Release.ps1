# Збирання релізу ApexTune.
#   .\Release.ps1            зібрати dist\ApexTune.zip і записати його SHA-256 та тег у get.ps1
#   .\Release.ps1 -Publish   те саме на GitHub: перевірити код, оновити main і створити реліз
# Другий варіант запускає .github\workflows\release.yml, вручну він не потрібен.
param([string]$OutDir, [switch]$Publish, [string]$Smoke, [string]$Shots)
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
        $pages = @($w.FindName('Nav').Children)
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

# пробний запуск не блокує реліз: на сервері GitHub немає відеокарти, дисків і програм звичайного ПК
$shotDir = Join-Path $repo 'shots'
$run = Join-Path $work 'run'
$null = New-Item -ItemType Directory -Path $run -Force
Expand-Archive -LiteralPath $zip -DestinationPath $run -Force
$smokeRun = Start-Process powershell.exe -PassThru -ArgumentList "-NoProfile -ExecutionPolicy Bypass -File `"$(Join-Path $repo 'Release.ps1')`" -Smoke `"$run\ApexTune`" -Shots `"$shotDir`""
$null = $smokeRun.Handle
if (-not $smokeRun.WaitForExit(240000)) { $smokeRun.Kill(); Write-Host '::warning::Вікно ApexTune не закрилося за 4 хвилини. Перегляньте знімки.' }
elseif ($smokeRun.ExitCode -ne 0 -or -not (Test-Path -Path "$shotDir\*.png")) { Write-Host '::warning::Вікно ApexTune не вдалося відкрити на сервері GitHub.' }
else { Write-Host 'Вікно ApexTune відкрилося у Windows PowerShell 5.1.' }

$hash = Get-Sha256 $zip
Invoke-Tool git @('config', 'user.name', 'github-actions[bot]')
Invoke-Tool git @('config', 'user.email', '41898282+github-actions[bot]@users.noreply.github.com')

# 1. код із архіву, 2. реліз, 3. get.ps1: команда швидкого запуску ніколи не веде до релізу, якого ще немає
function Save-Main([string[]]$Paths, [string]$Message) {
    Invoke-Tool git (@('add', '-A', '--') + $Paths)
    $changed = @(& git diff --cached --name-only)
    if (-not $changed.Count) { return }
    Invoke-Tool git @('commit', '-m', $Message)
    Invoke-Tool git @('pull', '--rebase', 'origin', 'main')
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
Save-Main @('get.ps1') "get.ps1 для $tag"
Write-Host "::notice::Реліз $tag опубліковано. SHA-256: $hash"
