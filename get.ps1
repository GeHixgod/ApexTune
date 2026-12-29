# irm https://apex.hyteplay.workers.dev | iex
$ErrorActionPreference = 'Stop'
[Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12

# Закріплено на реліз замість рухомої main. Змініть на свій тег.
$Repo = 'GeHixgod/ApexTune'
$Tag  = 'v2026.12.7'
# SHA-256 файлу ApexTune.zip з цього релізу. Тег і суму записує Release.ps1.
$ExpectedSha256 = 'C50F2881DA8777F25EE7B41CDABE8A786ED79E69AEAB3DFC8C36F61512A7E5BB'

$dir = 'C:\ApexTune'
$guid = [guid]::NewGuid().ToString('N')
$zip = Join-Path $env:TEMP "ApexTune_$guid.zip"
$tmp = Join-Path $env:TEMP "ApexTune_unzip_$guid"
try {
    if (-not $ExpectedSha256) { throw 'У get.ps1 не вказано контрольну суму архіву. Скасовано.' }
    $url = "https://github.com/$Repo/releases/download/$Tag/ApexTune.zip"
    Write-Host "Завантаження $url ..."
    Invoke-WebRequest $url -OutFile $zip -UseBasicParsing -TimeoutSec 120

    $actual = (Get-FileHash -LiteralPath $zip -Algorithm SHA256).Hash
    if ($actual -ne $ExpectedSha256) {
        throw "Контрольна сума не збігається (очікувано $ExpectedSha256, отримано $actual). Скасовано."
    }
    Write-Host 'Контрольна сума: ОК.'

    if (Test-Path -LiteralPath $tmp) { Remove-Item -LiteralPath $tmp -Recurse -Force }
    Expand-Archive -LiteralPath $zip -DestinationPath $tmp -Force
    # теку не видаляємо: у ній лежать резервні копії, журнали та ваші інсталятори
    New-Item -ItemType Directory -Path $dir -Force | Out-Null
    $src = (Get-ChildItem -LiteralPath $tmp -Directory | Select-Object -First 1).FullName
    Copy-Item -Path (Join-Path $src '*') -Destination $dir -Recurse -Force
    Start-Process -FilePath (Join-Path $dir 'Start.bat') -Verb RunAs
}
finally {
    if (Test-Path -LiteralPath $zip) { Remove-Item -LiteralPath $zip -Force }
    if (Test-Path -LiteralPath $tmp) { Remove-Item -LiteralPath $tmp -Recurse -Force }
}