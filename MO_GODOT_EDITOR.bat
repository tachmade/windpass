@echo off
rem  Mo project trong trinh soan thao Godot (de xem / sua code, bam F5 de choi).
set "G=%LOCALAPPDATA%\Microsoft\WinGet\Packages\GodotEngine.GodotEngine_Microsoft.Winget.Source_8wekyb3d8bbwe\Godot_v4.7.2-stable_win64.exe"
if not exist "%G%" set "G=godot"
cd /d "%~dp0godot"
start "" "%G%" --path . -e
