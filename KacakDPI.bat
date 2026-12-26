@echo off
chcp 65001 >nul
cd /d "%~dp0"
if exist "%~dp0KacakDPI.vbs" (
    wscript.exe "%~dp0KacakDPI.vbs"
    exit /b 0
)
powershell -NoProfile -Command "Start-Process powershell.exe -ArgumentList '-NoProfile -ExecutionPolicy Bypass -WindowStyle Hidden -File \"%~dp0KacakDPI_GUI.ps1\"' -Verb RunAs"
exit /b 0
