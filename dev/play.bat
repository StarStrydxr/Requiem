@echo off
rem Installs Requiem like install.bat does, then starts the prototype on your own RTS Core Engine,
rem without going through the lobby. It asks where the engine is the first time.
rem
rem   dev\play.bat cybran                 play as another faction (uef, aeon, cybran, seraphim)
rem   dev\play.bat uef --lua-debug        any of the engine's own options can follow
powershell -NoProfile -ExecutionPolicy Bypass -File "%~dp0requiem.ps1" play %*
echo.
pause
