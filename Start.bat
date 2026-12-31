@echo off
set "APEX_RUN=%~dp0ApexTune.ps1"
rem An interrupted update leaves restore.ps1: it brings the previous version back and starts it
if exist "%~dp0Data\Update\restore.ps1" set "APEX_RUN=%~dp0Data\Update\restore.ps1"
powershell -NoProfile -WindowStyle Hidden -Command "Start-Process powershell.exe -Verb RunAs -WindowStyle Hidden -ArgumentList ('-NoProfile -ExecutionPolicy Bypass -WindowStyle Hidden -File ' + [char]34 + $env:APEX_RUN + [char]34)"
exit /b
