@echo off
rem Starts a solo run straight at the megaboss (round 25, no upgrades) - for a look at ABADDON.
cd /d "%~dp0"
if not exist "exports\v1.6.0\windows\REDLINE.exe" powershell -NoProfile -Command "Expand-Archive -Force exports\v1.6.0\REDLINE_Windows.zip exports\v1.6.0\windows"
start "" "exports\v1.6.0\windows\REDLINE.exe" -- --megaboss
