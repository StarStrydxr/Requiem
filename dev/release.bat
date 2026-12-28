@echo off
rem Gets the repository ready for a release. Then commit and push, and GitHub tests and publishes it.
rem
rem   dev\release.bat v0.3.0
powershell -NoProfile -ExecutionPolicy Bypass -File "%~dp0requiem.ps1" release %1
echo.
pause
