@echo off
rem Starter Emperor. Argumenter sendes videre til Godot, for eksempel: start.cmd --headless res://test/regler.tscn
setlocal
set "G="
for /d %%D in ("%LOCALAPPDATA%\Microsoft\WinGet\Packages\GodotEngine.GodotEngine_*") do for %%F in ("%%D\Godot_v4*_console.exe") do set "G=%%F"
if not defined G for %%F in (godot.exe) do set "G=%%~$PATH:F"
if not defined G (
  echo Fant ikke Godot. Installer med: winget install GodotEngine.GodotEngine
  pause
  exit /b 1
)
set "I="
if not exist "%~dp0.godot\imported\fjell.webp-*.ctex" set "I=1"
if not exist "%~dp0.godot\imported\krigsmarsj.mp3-*.mp3str" set "I=1"
if defined I "%G%" --headless --path "%~dp0." --import
if "%~1"=="" ( start "" "%G:_console=%" --path "%~dp0." ) else ( "%G%" --path "%~dp0." %* )
