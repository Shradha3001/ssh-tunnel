@echo off
echo ========================================
echo Windows SSH Tunnel Setup
echo ========================================
echo.
echo This will open PowerShell as Administrator
echo to install and configure SSH Server.
echo.
pause
powershell -NoExit -ExecutionPolicy Bypass -File "%~dp0windows-setup.ps1"

