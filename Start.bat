@echo off
set "APEX=%~dp0"
powershell -NoProfile -WindowStyle Hidden -Command "Start-Process powershell.exe -Verb RunAs -WindowStyle Hidden -ArgumentList ('-NoProfile -ExecutionPolicy Bypass -WindowStyle Hidden -File ' + [char]34 + $env:APEX + 'ApexTune.ps1' + [char]34)"
exit /b
