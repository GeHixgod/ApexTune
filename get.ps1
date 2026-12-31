# irm https://apex.hyteplay.workers.dev | iex
# Downloads the ApexTune release, checks its SHA-256, unpacks it to C:\ApexTune and starts it.
# Завантажує реліз ApexTune, звіряє його SHA-256, розпаковує в C:\ApexTune і запускає.
$ErrorActionPreference = 'Stop'
[Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12

# Pinned to a release instead of the moving main branch. Change it to your own tag.
# Закріплено на реліз замість рухомої main. Змініть на свій тег.
$Repo = 'GeHixgod/ApexTune'
$Tag  = 'v2026.12.18'
# SHA-256 of ApexTune.zip from this release. Release.ps1 writes the tag and the hash.
# SHA-256 файлу ApexTune.zip з цього релізу. Тег і суму записує Release.ps1.
$ExpectedSha256 = '0B572D8E5EC04F6575B46E66B441F1112B5EC1B8D4E9DB727894D5600F38AECB'

# Messages: Ukrainian on Ukrainian Windows, otherwise English / Повідомлення: українською в українській Windows, інакше англійською
$ua = (Get-UICulture).TwoLetterISOLanguageName -eq 'uk'

$dir = 'C:\ApexTune'
$guid = [guid]::NewGuid().ToString('N')
$zip = Join-Path $env:TEMP "ApexTune_$guid.zip"
$tmp = Join-Path $env:TEMP "ApexTune_unzip_$guid"
try {
    if (-not $ExpectedSha256) { throw $(if ($ua) { 'У get.ps1 не вказано контрольну суму архіву. Скасовано.' } else { 'get.ps1 has no checksum for the archive. Cancelled.' }) }
    $url = "https://github.com/$Repo/releases/download/$Tag/ApexTune.zip"
    Write-Host $(if ($ua) { "Завантаження $url ..." } else { "Downloading $url ..." })
    Invoke-WebRequest $url -OutFile $zip -UseBasicParsing -TimeoutSec 120

    $actual = (Get-FileHash -LiteralPath $zip -Algorithm SHA256).Hash
    if ($actual -ne $ExpectedSha256) {
        throw $(if ($ua) { "Контрольна сума не збігається (очікувано $ExpectedSha256, отримано $actual). Скасовано." } else { "The checksum does not match (expected $ExpectedSha256, got $actual). Cancelled." })
    }
    Write-Host $(if ($ua) { 'Контрольна сума: ОК.' } else { 'Checksum: OK.' })

    if (Test-Path -LiteralPath $tmp) { Remove-Item -LiteralPath $tmp -Recurse -Force }
    Expand-Archive -LiteralPath $zip -DestinationPath $tmp -Force
    # the folder is not deleted: it holds your backups, logs and installers
    # теку не видаляємо: у ній лежать резервні копії, журнали та ваші інсталятори
    New-Item -ItemType Directory -Path $dir -Force | Out-Null
    $src = (Get-ChildItem -LiteralPath $tmp -Directory | Select-Object -First 1).FullName
    Copy-Item -Path (Join-Path $src '*') -Destination $dir -Recurse -Force
    # a fresh copy is in place: an interrupted update must not bring the older version back
    # нова копія на місці: обірване оновлення не має повернути старішу версію
    Remove-Item -LiteralPath (Join-Path $dir 'Data\Update\restore.ps1') -Force -ErrorAction SilentlyContinue
    Start-Process -FilePath (Join-Path $dir 'Start.bat') -Verb RunAs
}
finally {
    if (Test-Path -LiteralPath $zip) { Remove-Item -LiteralPath $zip -Force }
    if (Test-Path -LiteralPath $tmp) { Remove-Item -LiteralPath $tmp -Recurse -Force }
}
