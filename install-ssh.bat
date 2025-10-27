@echo off
echo ========================================
echo Install SSH Server (Auto-Elevate)
echo ========================================
echo.
echo This will automatically request admin privileges
echo and install/configure SSH Server.
echo.
powershell -ExecutionPolicy Bypass -File "%~dp0INSTALL_SSH_AS_ADMIN.ps1"
pause

