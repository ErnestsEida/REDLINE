@echo off
cd /d "%~dp0"
if not exist "exports\v1.6.0\windows\REDLINE.exe" powershell -NoProfile -Command "Expand-Archive -Force exports\v1.6.0\REDLINE_Windows.zip exports\v1.6.0\windows"
start "" "exports\v1.6.0\windows\REDLINE.exe"
