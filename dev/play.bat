@echo off
rem Plays the prototype on RTS Core Engine: you are army 1, with no enemies yet.
rem The faction is UEF unless you name one:  dev\play.bat cybran
rem
rem The first run downloads the engine to the engine folder, which git ignores.
rem To use an engine of your own, set RTS_ENGINE to its rts-core-engine.exe first.
setlocal
for %%I in ("%~dp0..") do set "REPO=%%~fI"
set "FACTION=%~1"
if "%FACTION%"=="" set "FACTION=uef"

rem The release everyone develops on. To move to a newer one, change all four lines:
rem the names and SHA-256s are on its page at github.com/ThomasMonkman/rts-core-engine/releases
set "VERSION=v0.5.8"
set "BUILD=rts-core-engine-0.5.8-0a05b33"
set "SHA_ARM64=a8e83fecec7ada869d4aa29a9a4dfac74b15acd19ca1e58d330c10f80e60000b"
set "SHA_X64=4e1a5fdd1f68d4ce4282c99e44be9625f654f9e8730e8497cd2690444ebef24c"

set "ENGINE=%RTS_ENGINE%"
if defined RTS_ENGINE goto run

set "NAME=%BUILD%-windows-x64"
set "SHA=%SHA_X64%"
if /i "%PROCESSOR_ARCHITECTURE%"=="ARM64" goto arm64
if /i "%PROCESSOR_ARCHITEW6432%"=="ARM64" goto arm64
goto find
:arm64
set "NAME=%BUILD%-windows-arm64"
set "SHA=%SHA_ARM64%"

:find
set "ENGINE=%REPO%\engine\%NAME%\rts-core-engine.exe"
if exist "%ENGINE%" goto run

echo Requiem needs RTS Core Engine, and it isn't here yet.
echo This downloads %VERSION% from its GitHub page, about 85 MB, to %REPO%\engine
echo It only happens once.
echo.
echo Press any key to download it, or close this window to stop.
pause >nul
if not exist "%REPO%\engine" mkdir "%REPO%\engine"
set "ZIP=%REPO%\engine\%NAME%.zip"
"%SystemRoot%\System32\curl.exe" -fL --retry 3 -o "%ZIP%" "https://github.com/ThomasMonkman/rts-core-engine/releases/download/%VERSION%/%NAME%.zip"
if not "%ERRORLEVEL%"=="0" (
    echo.
    echo The download failed. Check your connection and run this again.
    goto failed
)
"%SystemRoot%\System32\certutil.exe" -hashfile "%ZIP%" SHA256 | findstr /i "%SHA%" >nul
if not "%ERRORLEVEL%"=="0" (
    del "%ZIP%"
    echo.
    echo The download is not the file it should be, so it was deleted. Run this again.
    goto failed
)
echo Unpacking...
"%SystemRoot%\System32\tar.exe" -x -f "%ZIP%" -C "%REPO%\engine"
if not exist "%ENGINE%" (
    echo.
    echo Unpacking failed. Unzip this file into the engine folder yourself, then run this again:
    echo   "%ZIP%"
    goto failed
)
del "%ZIP%"

:run
if not exist "%ENGINE%" (
    echo There is no engine at "%ENGINE%"
    goto failed
)
cd /d "%REPO%"
"%ENGINE%" --vault "%REPO%" --mod f8dee63a-de0b-4c7b-b594-3b92c5b38b64 --map /maps/requiem_proto/requiem_proto_scenario.lua --player 1 --armies 1 --faction %FACTION% --victory sandbox --log "%REPO%\game.log"
if "%ERRORLEVEL%"=="0" exit /b 0
echo.
echo The game stopped with error %ERRORLEVEL%. The details are in %REPO%\game.log

:failed
echo.
echo Press any key to close this window.
pause >nul
exit /b 1
