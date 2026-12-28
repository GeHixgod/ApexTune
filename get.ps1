# Онлайн-запуск WinGeHi
# irm https://raw.githubusercontent.com/GeHixgod/WinGeHi/main/get.ps1 | iex
$ErrorActionPreference = 'Stop'
[Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12

# Закріплено на реліз замість рухомої main. Змініть на свій тег.
$Repo = 'GeHixgod/WinGeHi'
$Tag  = 'v0.7'
# SHA-256 збірки (опублікуйте .sha256 разом з тегом); порожньо = пропустити.
$ExpectedSha256 = ''

$dir = 'C:\WinGeHi'
$guid = [guid]::NewGuid().ToString('N')
$zip = Join-Path $env:TEMP "WinGeHi_$guid.zip"
$tmp = Join-Path $env:TEMP "WinGeHi_unzip_$guid"
try {
    $url = "https://github.com/$Repo/archive/refs/tags/$Tag.zip"
    Write-Host "Завантаження $url ..."
    Invoke-WebRequest $url -OutFile $zip -UseBasicParsing -TimeoutSec 120

    if ($ExpectedSha256) {
        $actual = (Get-FileHash -LiteralPath $zip -Algorithm SHA256).Hash
        if ($actual -ne $ExpectedSha256) {
            throw "Контрольна сума не збігається (очікувано $ExpectedSha256, отримано $actual). Скасовано."
        }
        Write-Host 'Контрольна сума: ОК.'
    }

    if (Test-Path -LiteralPath $tmp) { Remove-Item -LiteralPath $tmp -Recurse -Force }
    Expand-Archive -LiteralPath $zip -DestinationPath $tmp -Force
    if (Test-Path -LiteralPath $dir) { Remove-Item -LiteralPath $dir -Recurse -Force }
    New-Item -ItemType Directory -Path $dir -Force | Out-Null
    $src = (Get-ChildItem -LiteralPath $tmp -Directory | Select-Object -First 1).FullName
    Copy-Item -Path (Join-Path $src '*') -Destination $dir -Recurse -Force
    Start-Process -FilePath (Join-Path $dir 'Start.bat') -Verb RunAs
}
finally {
    if (Test-Path -LiteralPath $zip) { Remove-Item -LiteralPath $zip -Force }
    if (Test-Path -LiteralPath $tmp) { Remove-Item -LiteralPath $tmp -Recurse -Force }
}