@echo off
REM Read-only original bulk task source/terrain report; no participant state writes.
setlocal
if "%~1"=="" goto :usage
if "%~2"=="" goto :usage
if not exist "%~1" goto :usage
if "%~4"=="" (
    if "%~3"=="" (
        "%~1" --headless --path "%~dp0." --script res://tools/bulk_native_quest_report.gd -- "--asset-root=%~2"
    ) else (
        "%~1" --headless --path "%~dp0." --script res://tools/bulk_native_quest_report.gd -- "--asset-root=%~2" "--slot=%~3"
    )
) else (
    if "%~3"=="" (
        "%~1" --headless --path "%~dp0." --script res://tools/bulk_native_quest_report.gd -- "--asset-root=%~2" "--supplement=%~4"
    ) else (
        "%~1" --headless --path "%~dp0." --script res://tools/bulk_native_quest_report.gd -- "--asset-root=%~2" "--slot=%~3" "--supplement=%~4"
    )
)
exit /b %errorlevel%
:usage
echo Usage: Check-Native-Quests.cmd "Godot4.6-console.exe" "local-asset-root" ["existing-slot-01.json"] ["local-supplement"]
exit /b 2
