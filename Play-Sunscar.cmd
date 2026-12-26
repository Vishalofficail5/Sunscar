@echo off
setlocal
cd /d "%~dp0"
set "ENGINE=%CD%\.tools\Godot_v4.5.1-stable_win64.exe"
set "APPDATA=%CD%\.tools\profile"
if not exist "%ENGINE%" (
  echo This local preview needs the portable engine in .tools.
  pause
  exit /b 1
)
if not exist "%APPDATA%" mkdir "%APPDATA%"
if /i "%~1"=="--smoke" (
  "%CD%\.tools\Godot_v4.5.1-stable_win64_console.exe" --headless --path "%CD%" --fixed-fps 60 --quit-after 120 -- --smoke
  exit /b
)
start "" "%ENGINE%" --path "%CD%"
