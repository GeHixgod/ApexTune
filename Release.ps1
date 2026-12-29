# Підготовка релізу: збирає ApexTune.zip і записує його SHA-256 та тег у get.ps1.
#   .\Release.ps1
# Потім створіть на GitHub реліз із тегом, який покаже скрипт, додайте до нього ApexTune.zip
# і лише після цього оновіть get.ps1 у гілці main.
param([string]$OutDir = (Join-Path $PSScriptRoot 'dist'))
$ErrorActionPreference = 'Stop'

$code = [IO.File]::ReadAllText((Join-Path $PSScriptRoot 'ApexTune.ps1'))
if ($code -notmatch "AppVersion = '([\d.]+)'") { throw 'Не знайдено $AppVersion в ApexTune.ps1.' }
$tag = "v$($Matches[1])"

$stage = Join-Path ([IO.Path]::GetTempPath()) ('ApexTune_release_' + [guid]::NewGuid().ToString('N'))
$zip = Join-Path $OutDir 'ApexTune.zip'
try {
    $target = Join-Path $stage 'ApexTune'
    $null = New-Item -ItemType Directory -Path $target, $OutDir -Force
    # get.ps1 містить суму архіву, тому не може лежати в ньому; решта це локальні дані
    Get-ChildItem -LiteralPath $PSScriptRoot |
        Where-Object { $_.Name -notin 'get.ps1', 'Data', 'dist', '.git' } |
        Copy-Item -Destination $target -Recurse
    $cache = Join-Path (Join-Path $target 'Setup') 'Downloads'
    if (Test-Path -LiteralPath $cache) { Remove-Item -LiteralPath $cache -Recurse -Force }
    Compress-Archive -Path $target -DestinationPath $zip -Force
} finally { Remove-Item -LiteralPath $stage -Recurse -Force -ErrorAction SilentlyContinue }

$hash = (Get-FileHash -LiteralPath $zip -Algorithm SHA256).Hash
$getPath = Join-Path $PSScriptRoot 'get.ps1'
$get = [IO.File]::ReadAllText($getPath)
$get = $get -replace "(?m)^(\`$Tag\s*=\s*)'[^']*'", "`$1'$tag'"
$get = $get -replace "(?m)^(\`$ExpectedSha256\s*=\s*)'[^']*'", "`$1'$hash'"
# без BOM: get.ps1 виконується через irm | iex
[IO.File]::WriteAllText($getPath, $get, (New-Object Text.UTF8Encoding($false)))
Write-Host "Тег:     $tag"
Write-Host "Архів:   $zip"
Write-Host "SHA-256: $hash (записано в get.ps1)"
