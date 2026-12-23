@echo off
setlocal EnableExtensions DisableDelayedExpansion
set "KXPY="
where py.exe >nul 2>nul
if not errorlevel 1 (
  py -3 -c "import sys;sys.exit(sys.version_info[:2] < (3,10))" >nul 2>nul
  if not errorlevel 1 set "KXPY=py -3"
)
if defined KXPY goto ready
where python.exe >nul 2>nul
if not errorlevel 1 (
  python -c "import sys;sys.exit(sys.version_info[:2] < (3,10))" >nul 2>nul
  if not errorlevel 1 set "KXPY=python"
)
if defined KXPY goto ready
echo Preparing new FX caches needs Python 3.10+ with numpy and Pillow.
echo Playing KXOffline.exe or using an existing cache does NOT need Python.
echo See docs\local-setup.md. Nothing has been installed or downloaded.
if "%~1"=="" pause
exit /b 3
:ready
if "%~1"=="" goto pick
%KXPY% -B "%~dp0tools\prepare_local.py" %*
exit /b %errorlevel%
:pick
%KXPY% -B "%~dp0tools\prepare_local.py" --pick
set "KXRC=%errorlevel%"
pause
exit /b %KXRC%
