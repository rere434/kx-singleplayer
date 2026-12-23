@echo off
rem Direct local play. Choose your resource directory first time; no login or network.
setlocal EnableExtensions DisableDelayedExpansion
call "%~dp0Start-Windows.cmd" -Play %*
set "KXRC=%errorlevel%"
if not "%KXRC%"=="0" if "%~1"=="" pause
exit /b %KXRC%
