@echo off
cd /d "%~dp0"
where godot >nul 2>nul
if %errorlevel%==0 (
  godot --path .
  goto :eof
)
for /r "%LOCALAPPDATA%\Microsoft\WinGet\Packages" %%f in (Godot_v*_win64.exe) do (
  "%%f" --path .
  goto :eof
)
echo Godot 4 not found. Install it with: winget install GodotEngine.GodotEngine
pause
