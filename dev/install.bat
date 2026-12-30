@echo off
rem Copies Requiem and its maps to your game's mods and maps folders. Run it again after any change.
rem With "m28" behind it, M28AI commands the enemy in this copy unless the lobby says otherwise.
rem Then start your own engine or the FAF client as usual, and turn Requiem on in the lobby.
powershell -NoProfile -ExecutionPolicy Bypass -File "%~dp0requiem.ps1" install %*
echo.
pause
