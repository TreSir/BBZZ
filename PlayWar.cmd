@echo off
setlocal
cd /d "%~dp0"
set "RUNNER=godot.exe"
set "STEAM_ROOT="
for /f "tokens=2,*" %%A in ('reg query "HKCU\Software\Valve\Steam" /v SteamPath 2^>nul') do if /i "%%A"=="REG_SZ" set "STEAM_ROOT=%%B"
set "STEAM_GODOT=%STEAM_ROOT:/=\%\steamapps\common\Godot Engine\godot.windows.opt.tools.64.exe"
if defined STEAM_ROOT if exist "%STEAM_GODOT%" set "RUNNER=%STEAM_GODOT%"
if not exist "War\.godot\imported" "%RUNNER%" --headless --path War --import
start "" "%RUNNER%" --path War --maximized
