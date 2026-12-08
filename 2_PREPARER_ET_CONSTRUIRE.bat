@echo off
chcp 65001 >nul
echo RDV NATURE ET BEAUTE - preparation et construction de l APK
powershell -NoProfile -ExecutionPolicy Bypass -File "%~dp02_preparer_et_construire.ps1"
echo.
pause
