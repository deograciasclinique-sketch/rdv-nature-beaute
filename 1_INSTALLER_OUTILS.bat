@echo off
chcp 65001 >nul
echo RDV NATURE ET BEAUTE - installation des outils
powershell -NoProfile -ExecutionPolicy Bypass -File "%~dp01_installer_outils.ps1"
echo.
pause
