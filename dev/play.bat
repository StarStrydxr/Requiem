@echo off
rem Plays the prototype on RTS Core Engine: you are army 1, with no enemies yet.
rem Needs rts-core-engine cloned beside this repository. The faction is UEF unless you name one:
rem   dev\play.bat cybran
setlocal
set "REPO=%~dp0.."
set "FACTION=%~1"
if "%FACTION%"=="" set "FACTION=uef"
if not exist "%REPO%\..\rts-core-engine\Cargo.toml" (
    echo rts-core-engine isn't beside this repository. Clone it there, or see "Running it" in MAINTAINING.md.
    exit /b 1
)
cd /d "%REPO%\..\rts-core-engine"
cargo run --release -- --vault "%REPO%" --mod f8dee63a-de0b-4c7b-b594-3b92c5b38b64 --map /maps/gatefall_proto/gatefall_proto_scenario.lua --player 1 --armies 1 --faction %FACTION% --victory sandbox --log "%REPO%\game.log"
