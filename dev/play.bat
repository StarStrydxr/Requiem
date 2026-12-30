@echo off
rem Installs Requiem like install.bat does, then starts an act on your own RTS Core Engine, without
rem going through the lobby. It asks where the engine is the first time.
rem
rem   dev\play.bat                       act 1, as UEF
rem   dev\play.bat 2 cybran              another act, and another faction (uef, aeon, cybran, seraphim)
rem   dev\play.bat red2                  a map of another series (red, quiet)
rem   dev\play.bat 1 uef campaign        another mode (expedition, campaign). The installed copy keeps it
rem                                      until the next install
rem   dev\play.bat 1 uef --lua-debug     any of the engine's own options can follow
powershell -NoProfile -ExecutionPolicy Bypass -File "%~dp0requiem.ps1" play %*
echo.
pause
