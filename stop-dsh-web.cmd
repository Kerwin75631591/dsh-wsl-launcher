@echo off
setlocal EnableExtensions
title DSH Web (WSL stop)
cd /d "%~dp0"

rem ============================================================
rem  Double-click me (or the "DSH Web Stop" desktop shortcut) to
rem  fully stop the dsh web backend running inside WSL.
rem ============================================================
set "DISTRO=Ubuntu-24.04"
set "WSL_USER=kerwin"
set "URL=http://127.0.0.1:3080"

echo Stopping dsh web in %DISTRO% ...
wsl.exe -d %DISTRO% -u %WSL_USER% --cd "%cd%" bash ./stop-dsh-web.sh "%URL%"
echo.
pause
endlocal
