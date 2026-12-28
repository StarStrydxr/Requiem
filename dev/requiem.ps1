# What install.bat and play.bat do:
#
#   requiem.ps1 install                         copies the mod and its map to where the game looks for them,
#                                               with debugging on
#   requiem.ps1 play [faction] [options]        does that, then starts the prototype on your own engine
#
# It copies instead of linking, because the FAF client can delete a mod folder it replaces, and
# through a link that would be this repository.

$ErrorActionPreference = 'Stop'
$repo = Split-Path $PSScriptRoot -Parent
$engineFile = Join-Path $PSScriptRoot 'engine-path.txt'
$log = Join-Path $repo 'game.log'
$factions = 'uef', 'aeon', 'cybran', 'seraphim'

# The folder with the player's mods and maps: the FAF client's, if it's set to another one.
function Get-Vault {
    $setting = Join-Path $env:ProgramData 'FAForever\fa_path.lua'
    if (Test-Path -LiteralPath $setting) {
        $found = [regex]::Match([IO.File]::ReadAllText($setting), '(?m)^\s*custom_vault_path\s*=\s*"([^"]+)"')
        if ($found.Success) { return $found.Groups[1].Value.Replace('\\', '\') }
    }
    return Join-Path ([Environment]::GetFolderPath('MyDocuments')) 'My Games\Gas Powered Games\Supreme Commander Forged Alliance'
}

# Replaces an earlier copy of a folder. Anything there that isn't one is left alone.
function Copy-ToVault($vault, $folder, $marker, $text) {
    $from = Join-Path $repo $folder
    $to = Join-Path $vault $folder
    if (Test-Path -LiteralPath $to) {
        if ((Get-Item -LiteralPath $to -Force).Attributes -band [IO.FileAttributes]::ReparsePoint) {
            throw "$to is a link to another folder. Remove the link, then run this again."
        }
        $file = Join-Path $to $marker
        if (-not (Test-Path -LiteralPath $file) -or -not [IO.File]::ReadAllText($file).Contains($text)) {
            throw "$to is there already, and it isn't Requiem. Move it away, then run this again."
        }
        Remove-Item -LiteralPath $to -Recurse -Force
    }
    New-Item -ItemType Directory -Force -Path (Split-Path $to -Parent) | Out-Null
    Copy-Item -LiteralPath $from -Destination $to -Recurse
    Write-Host "  $to"
}

function Install-Requiem {
    $vault = Get-Vault
    Write-Host 'Copying Requiem to your mods and maps:'
    Copy-ToVault $vault (Join-Path 'mods' 'requiem') 'mod_info.lua' 'github.com/StarStrydxr/Requiem'
    Copy-ToVault $vault (Join-Path 'maps' 'requiem_proto') 'requiem_proto_scenario.lua' 'requiem = {'
    # Players get debugging off. Whoever installs from the repository is working on it.
    $options = Join-Path $vault 'mods/requiem/lua/AI/LobbyOptions/lobbyoptions.lua'
    [IO.File]::WriteAllText($options, [IO.File]::ReadAllText($options).Replace('default = 1,', 'default = 2,'))
    Write-Host 'Debugging is on in this copy. Released copies have it off.'
}

# The engine to play on: the one named before, or one that's already on this computer.
function Get-Engine {
    $places = @($env:RTS_ENGINE)
    if (Test-Path -LiteralPath $engineFile) { $places += [IO.File]::ReadAllText($engineFile).Trim() }
    $places += Join-Path (Split-Path $repo -Parent) 'rts-core-engine\target\release\rts-core-engine.exe'
    # Where play.bat put one before it used yours.
    $places += Get-ChildItem -Path (Join-Path $repo 'engine\*\rts-core-engine.exe') -ErrorAction SilentlyContinue | ForEach-Object { $_.FullName }
    foreach ($place in $places) {
        if ($place -and (Test-Path -LiteralPath $place -PathType Leaf)) { return $place }
    }
    Write-Host ''
    Write-Host 'Where is your RTS Core Engine? Drag rts-core-engine.exe onto this window and press Enter.'
    Write-Host 'This is only asked once.'
    $answer = (Read-Host 'Engine').Trim().Trim('"')
    if (-not $answer -or -not (Test-Path -LiteralPath $answer -PathType Leaf)) { throw "There is no engine at '$answer'." }
    [IO.File]::WriteAllText($engineFile, $answer)
    return $answer
}

function Start-Prototype($options) {
    $faction = 'uef'
    if ($options.Count -gt 0 -and $factions -contains $options[0]) {
        $faction = $options[0]
        $options = @($options | Select-Object -Skip 1)
    }
    $uid = [regex]::Match([IO.File]::ReadAllText((Join-Path $repo 'mods/requiem/mod_info.lua')), 'uid = "([^"]+)"').Groups[1].Value
    $engine = Get-Engine
    $arguments = @('--mod', $uid, '--map', '/maps/requiem_proto/requiem_proto_scenario.lua', '--player', '1', '--armies', '1',
        '--faction', $faction, '--victory', 'sandbox', '--log', "`"$log`"") + $options
    Write-Host ''
    Write-Host "Starting $engine"
    $game = Start-Process -FilePath $engine -ArgumentList $arguments -WorkingDirectory (Split-Path $engine -Parent) -Wait -PassThru
    Write-Host ''
    if ($game.ExitCode -ne 0) { Write-Host "The game stopped with error $($game.ExitCode)." }
    $errors = @()
    if (Test-Path -LiteralPath $log) { $errors = @(Select-String -LiteralPath $log -Pattern 'Requiem error', ' ERROR ') }
    if ($errors.Count -eq 0) {
        Write-Host "No errors in the log: $log"
    } else {
        Write-Host "$($errors.Count) error(s) in the log. The first ones:"
        $errors | Select-Object -First 5 | ForEach-Object { Write-Host "  $($_.Line)" }
        Write-Host "All of it: $log"
    }
}

try {
    Install-Requiem
    if ($args[0] -eq 'play') {
        Start-Prototype @($args | Select-Object -Skip 1)
    } else {
        Write-Host ''
        Write-Host 'To play: start your engine, turn on Requiem in the Mods Manager, then choose Skirmish,'
        Write-Host 'pick the map "Requiem prototype" and launch.'
    }
} catch {
    Write-Host ''
    Write-Host "Stopped: $($_.Exception.Message)"
    exit 1
}
