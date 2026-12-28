# Online launcher: irm https://raw.githubusercontent.com/GeHixgod/WinGeHi/main/get.ps1 | iex
$Repo = 'GeHixgod/WinGeHi'
$ErrorActionPreference = 'Stop'
[Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12
$dir = 'C:\WinGeHi'
$zip = Join-Path $env:TEMP 'WinGeHi.zip'
$tmp = Join-Path $env:TEMP 'WinGeHi_unzip'
Invoke-WebRequest "https://github.com/$Repo/archive/refs/heads/main.zip" -OutFile $zip -UseBasicParsing
if (Test-Path $tmp) { Remove-Item $tmp -Recurse -Force }
Expand-Archive $zip -DestinationPath $tmp -Force
New-Item -ItemType Directory $dir -Force | Out-Null
$src = (Get-ChildItem $tmp -Directory | Select-Object -First 1).FullName
Copy-Item "$src\*" $dir -Recurse -Force
Start-Process (Join-Path $dir 'Start.bat') -Verb RunAs
