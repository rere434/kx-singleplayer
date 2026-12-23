@echo off
setlocal
powershell.exe -NoProfile -ExecutionPolicy RemoteSigned -File "%~dp0tools\launch_windows.ps1" %*
if errorlevel 1 pause
