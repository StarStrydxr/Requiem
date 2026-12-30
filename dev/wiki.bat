@echo off
rem Puts the pages in docs\wiki on GitHub. Run it after changing one.
rem
rem It needs a wiki to put them on. The first time, make any page there by hand:
rem   https://github.com/StarStrydxr/Requiem/wiki/_new
powershell -NoProfile -ExecutionPolicy Bypass -File "%~dp0wiki.ps1"
echo.
pause
