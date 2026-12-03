@echo off
rem  Bam dup file nay de choi game "Deo Gio".
set "G=%LOCALAPPDATA%\Microsoft\WinGet\Packages\GodotEngine.GodotEngine_Microsoft.Winget.Source_8wekyb3d8bbwe\Godot_v4.7.2-stable_win64.exe"
if not exist "%G%" set "G=godot"
cd /d "%~dp0godot"
if not exist ".godot\imported" "%G%" --headless --path . --import
start "" "%G%" --path .
