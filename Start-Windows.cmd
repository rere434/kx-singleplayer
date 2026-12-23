@echo off
rem Optional: Start-Windows.cmd -Slot 2  (1-6; default 1)
setlocal EnableExtensions DisableDelayedExpansion
powershell.exe -NoProfile -ExecutionPolicy RemoteSigned -File "%~dp0tools\launch_windows.ps1" %*
set "KXRC=%errorlevel%"
if not "%KXRC%"=="0" if "%~1"=="" pause
exit /b %KXRC%
