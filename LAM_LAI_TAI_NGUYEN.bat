@echo off
rem  Dung lai TOAN BO tai nguyen tu Blender roi nap vao Godot:
rem    duong deo + dia hinh + cay  ->  godot\assets\ban_do.glb, cay.glb, *.json
rem    nhan vat + van + tu the     ->  godot\assets\nhan_vat.glb
rem    am thanh                    ->  godot\assets\am_thanh\*.wav
rem  Dung khi ban da sua cac file .py trong thu muc blender.
set "B=C:\Program Files\Blender Foundation\Blender 5.3\blender.exe"
set "P=C:\Program Files\Blender Foundation\Blender 5.3\5.3\python\bin\python.exe"
set "G=%LOCALAPPDATA%\Microsoft\WinGet\Packages\GodotEngine.GodotEngine_Microsoft.Winget.Source_8wekyb3d8bbwe\Godot_v4.7.2-stable_win64_console.exe"
cd /d "%~dp0blender"
echo === Ban do ===
"%B%" --background --factory-startup --python xay_ban_do.py
echo === Nhan vat ===
"%B%" --background --factory-startup --python nhan_vat.py
echo === Am thanh ===
"%P%" -I tao_am_thanh.py
echo === Nap vao Godot ===
cd /d "%~dp0godot"
"%G%" --headless --path . --import
echo.
echo XONG. Bam dup CHOI_GAME.bat de choi.
if "%1"=="" pause
