@echo off
echo ========================================
echo Fix SSH Server Installation
echo ========================================
echo.
echo This will fix the SSH Server installation
echo and start the service properly.
echo.
pause
powershell -NoExit -ExecutionPolicy Bypass -File "%~dp0fix-ssh-install.ps1"

