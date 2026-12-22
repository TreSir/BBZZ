@echo off
setlocal
cd /d "%~dp0"
set "RUNNER=%~dp0.tools\g2\Godot_v4.5.1-stable_win64.exe"
if not exist "%RUNNER%" set "RUNNER=godot.exe"
if not exist "War\.godot\imported" "%RUNNER%" --headless --path War --import
start "" "%RUNNER%" --path War --maximized
