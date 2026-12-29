content = """$ErrorActionPreference = 'Stop'
[Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12

# Закріплено на реліз замість рухомої main. Змініть на свій тег.
$Repo = 'GeHixgod/ApexTune'
$Tag  = 'v2026.12.2'
# SHA-256 збірки (опублікуйте .sha256 разом з тегом); порожньо = пропустити.
$ExpectedSha256 = ''

$dir  = 'C:\\ApexTune'
$guid = [guid]::NewGuid().ToString('N')
$zip  = Join-Path $env:TEMP "ApexTune_$guid.zip"
$tmp  = Join-Path $env:TEMP "ApexTune_unzip_$guid"

try {
    $url = "https://github.com/$Repo/archive/refs/tags/$Tag.zip"
    Write-Host "Завантаження $url ..."
    Invoke-WebRequest -Uri $url -OutFile $zip -UseBasicParsing -TimeoutSec 120

    if ($ExpectedSha256) {
        $actual = (Get-FileHash -LiteralPath $zip -Algorithm SHA256).Hash
        if ($actual -ne $ExpectedSha256.Trim()) {
            throw "Контрольна сума не збігається (очікувано $ExpectedSha256, отримано $actual). Скасовано."
        }
        Write-Host 'Контрольна сума: ОК.'
    }

    if (Test-Path -LiteralPath $tmp) { Remove-Item -LiteralPath $tmp -Recurse -Force }
    Expand-Archive -LiteralPath $zip -DestinationPath $tmp -Force

    # Теку не видаляємо: у ній лежать резервні копії, журнали та ваші інсталятори.
    New-Item -ItemType Directory -Path $dir -Force | Out-Null
    $src = (Get-ChildItem -LiteralPath $tmp -Directory | Select-Object -First 1).FullName
    Copy-Item -Path (Join-Path $src '*') -Destination $dir -Recurse -Force

    $startBat = Join-Path $dir 'Start.bat'
    if (-not (Test-Path -LiteralPath $startBat)) {
        throw "Не знайдено $startBat після розпакування."
    }
    Start-Process -FilePath $startBat -Verb RunAs
}
finally {
    if (Test-Path -LiteralPath $zip) { Remove-Item -LiteralPath $zip -Force -ErrorAction SilentlyContinue }
    if (Test-Path -LiteralPath $tmp) { Remove-Item -LiteralPath $tmp -Recurse -Force -ErrorAction SilentlyContinue }
}
"""

# Write as UTF-8 WITHOUT BOM (no EF BB BF bytes) and CRLF line endings
data = content.replace('\r\n', '\n').replace('\n', '\r\n').encode('utf-8')
assert not data.startswith(b'\xef\xbb\xbf'), "BOM detected!"

with open('get.ps1', 'wb') as f:
    f.write(data)

print("Saved get.ps1 successfully.")
print("First 10 bytes:", list(data[:10]))
print("Has BOM:", data.startswith(b'\xef\xbb\xbf'))
print("Size:", len(data), "bytes")

