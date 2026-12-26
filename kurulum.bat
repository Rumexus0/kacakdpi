@echo off
chcp 65001 >nul
title KacakDPI - Kurulum Sihirbazi
color 0A

net session >nul 2>&1
if errorlevel 1 (
    echo.
    echo Yonetici izni isteniyor...
    powershell -NoProfile -Command "Start-Process -FilePath '%~f0' -Verb RunAs" >nul 2>&1
    exit /b
)

cd /d "%~dp0"
powershell -NoProfile -ExecutionPolicy Bypass -File "%~dp0kurulum_sihirbazi.ps1" -Lang TR
pause
