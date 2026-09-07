@echo off
setlocal EnableExtensions
title DSH Web (WSL launcher)
cd /d "%~dp0"

rem ============================================================
rem  Double-click me (or the "DSH Web" desktop shortcut) to:
rem    1. make sure dsh web is running inside WSL
rem    2. open http://127.0.0.1:3080 in the default browser
rem  Edit the three values below if your machine differs.
rem ============================================================
set "DISTRO=Ubuntu-24.04"
set "WSL_USER=kerwin"
set "URL=http://127.0.0.1:3080"

echo [1/2] Starting dsh web in %DISTRO% ...
wsl.exe -d %DISTRO% -u %WSL_USER% --cd "%cd%" bash ./dsh-web.sh "%URL%"
if errorlevel 1 goto :fail

echo [2/2] dsh web is up. Opening %URL% in your browser ...
start "" "%URL%"
exit /b 0

:fail
echo.
echo [ERROR] dsh web did not become ready.
echo         WSL-side log:  ~/.dsh/logs/dsh-web.log   (run: tail -n 50 ...)
echo         Common fixes:  wsl --install -d Ubuntu-24.04
echo                        wsl -d Ubuntu-24.04 -u kerwin -- true   (user exists?)
pause
exit /b 1
