@echo off
chcp 65001 >nul
echo RDV NATURE ET BEAUTE - construction de la version web (iPhone)
powershell -NoProfile -ExecutionPolicy Bypass -File "%~dp03_construire_web.ps1"
echo.
pause
