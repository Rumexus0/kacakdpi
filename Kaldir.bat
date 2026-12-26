@echo off
cd /d "%~dp0"
powershell -NoProfile -Command "Start-Process powershell.exe -ArgumentList '-NoProfile -ExecutionPolicy Bypass -File \"%~dp0kaldir.ps1\"' -Verb RunAs"
exit /b 0
