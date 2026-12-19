@echo off
rem Starts a solo run straight at a megaboss (no upgrades) - for a look at them.
cd /d "%~dp0"
if not exist "exports\v1.7.0\windows\REDLINE.exe" powershell -NoProfile -Command "Expand-Archive -Force exports\v1.7.0\REDLINE_Windows.zip exports\v1.7.0\windows"
echo   1  Abaddon, the Hollow Titan      (round 25)
echo   2  Seraph-9, the Iron Angel       (round 50)
echo   3  Xal'Thuun, the Serpent God     (round 75)
echo   4  The Maw, That Which Swallows   (round 100)
choice /c 1234 /n /m "Which megaboss? [1-4] "
start "" "exports\v1.7.0\windows\REDLINE.exe" -- --megaboss=%errorlevel%
