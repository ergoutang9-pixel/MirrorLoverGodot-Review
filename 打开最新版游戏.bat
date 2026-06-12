@echo off
cd /d "%~dp0"
set "GODOT_EXE=%USERPROFILE%\Documents\Godot_4.6.3\Godot_v4.6.3-stable_win64.exe"
if not exist "%GODOT_EXE%" set "GODOT_EXE=%~dp0..\..\Godot_4.6.3\Godot_v4.6.3-stable_win64.exe"
if not exist "%GODOT_EXE%" set "GODOT_EXE=C:\Users\Administrator\Desktop\snowy 25\Godot_v4.6.3-stable_win64.exe"

if not exist "%GODOT_EXE%" (
  echo Godot Standard 4.6.3 was not found.
  echo Expected: %USERPROFILE%\Documents\Godot_4.6.3\Godot_v4.6.3-stable_win64.exe
  pause
  exit /b 1
)

start "Mirror Lover Prototype" "%GODOT_EXE%" --path "%~dp0" --scene "res://scenes/diorama_stage.tscn"
