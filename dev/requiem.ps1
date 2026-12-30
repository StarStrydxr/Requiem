# What the .bat files here do:
#
#   requiem.ps1 install [m28]                   copies the mod and its maps to where the game looks for them,
#                                               with debugging on, and with M28AI as the enemy's commander
#   requiem.ps1 play [map] [faction] [mode] [options]
#                                               does that, then starts a map on your own engine: an act of
#                                               the first series, or one of data/maps.lua's names
#   requiem.ps1 release <version>               gets the repository ready for a release: the version in the
#                                               changelog, and the mod's own version and uid
#
# It copies instead of linking, because the FAF client can delete a mod folder it replaces, and
# through a link that would be this repository.

$ErrorActionPreference = 'Stop'
$repo = Split-Path $PSScriptRoot -Parent
$engineFile = Join-Path $PSScriptRoot 'engine-path.txt'
$log = Join-Path $repo 'game.log'
$factions = 'uef', 'aeon', 'cybran', 'seraphim'
# In the order the lobby has them.
$modes = 'roguelike', 'expedition', 'campaign'

# The folder with the player's mods and maps: the FAF client's, if it's set to another one.
function Get-Vault {
    $setting = Join-Path $env:ProgramData 'FAForever\fa_path.lua'
    if (Test-Path -LiteralPath $setting) {
        $found = [regex]::Match([IO.File]::ReadAllText($setting), '(?m)^\s*custom_vault_path\s*=\s*"([^"]+)"')
        if ($found.Success) { return $found.Groups[1].Value.Replace('\\', '\') }
    }
    return Join-Path ([Environment]::GetFolderPath('MyDocuments')) 'My Games\Gas Powered Games\Supreme Commander Forged Alliance'
}

# Whether a folder is a copy of ours: a file in it says so.
function Test-Ours($folder, $marker, $text) {
    foreach ($file in @(Get-ChildItem -Path (Join-Path $folder $marker) -ErrorAction SilentlyContinue)) {
        if ([IO.File]::ReadAllText($file.FullName).Contains($text)) { return $true }
    }
    return $false
}

# Replaces an earlier copy of a folder. Anything there that isn't one is left alone.
function Copy-ToVault($vault, $folder, $marker, $text) {
    $from = Join-Path $repo $folder
    $to = Join-Path $vault $folder
    if (Test-Path -LiteralPath $to) {
        if ((Get-Item -LiteralPath $to -Force).Attributes -band [IO.FileAttributes]::ReparsePoint) {
            throw "$to is a link to another folder. Remove the link, then run this again."
        }
        if (-not (Test-Ours $to $marker $text)) {
            throw "$to is there already, and it isn't Requiem. Move it away, then run this again."
        }
        Remove-Item -LiteralPath $to -Recurse -Force
    }
    New-Item -ItemType Directory -Force -Path (Split-Path $to -Parent) | Out-Null
    Copy-Item -LiteralPath $from -Destination $to -Recurse
    Write-Host "  $to"
}

function Install-Requiem($commander) {
    $vault = Get-Vault
    Write-Host 'Copying Requiem to your mods and maps:'
    Copy-ToVault $vault (Join-Path 'mods' 'requiem') 'mod_info.lua' 'github.com/StarStrydxr/Requiem'
    $maps = @(Get-ChildItem -LiteralPath (Join-Path $repo 'maps') -Directory | ForEach-Object { $_.Name })
    foreach ($map in $maps) {
        Copy-ToVault $vault (Join-Path 'maps' $map) '*_scenario.lua' 'requiem = {'
    }
    # Maps of older versions, which this one doesn't have.
    foreach ($old in @(Get-ChildItem -Path (Join-Path $vault 'maps/requiem_*') -Directory -ErrorAction SilentlyContinue)) {
        if ($maps -notcontains $old.Name -and (Test-Ours $old.FullName '*_scenario.lua' 'requiem = {')) {
            Remove-Item -LiteralPath $old.FullName -Recurse -Force
            Write-Host "  removed $($old.FullName), from an older version"
        }
    }
    # Players get debugging off. Whoever installs from the repository is working on it.
    Set-Default 'default = 1, -- debugging' 'default = 2, -- debugging'
    Write-Host 'Debugging is on in this copy. Released copies have it off.'
    if ($commander -eq 'm28') {
        Set-Default 'default = 1, -- commander' 'default = 2, -- commander'
        Write-Host 'M28AI commands the enemy in this copy, if it is one of your mods.'
    }
}

# Changes what an option of the installed copy is unless the lobby says otherwise.
function Set-Default($line, $new) {
    $file = Join-Path (Get-Vault) 'mods/requiem/lua/AI/LobbyOptions/lobbyoptions.lua'
    [IO.File]::WriteAllText($file, [IO.File]::ReadAllText($file).Replace($line, $new))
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

function Start-Act($options) {
    $key = 'act1'
    if ($options.Count -gt 0 -and $options[0] -match '^(act|red|quiet)?([1-5])$') {
        $key = "$(if ($Matches[1]) { $Matches[1].ToLower() } else { 'act' })$($Matches[2])"
        $options = @($options | Select-Object -Skip 1)
    }
    $faction = 'uef'
    if ($options.Count -gt 0 -and $factions -contains $options[0]) {
        $faction = $options[0]
        $options = @($options | Select-Object -Skip 1)
    }
    if ($options.Count -gt 0 -and $modes -contains $options[0]) {
        # The engine has no option for it, so the lobby's setting changes in the installed copy.
        Set-Default 'default = 1, -- mode' "default = $([array]::IndexOf($modes, $options[0].ToLower()) + 1), -- mode"
        $options = @($options | Select-Object -Skip 1)
    }
    $uid = [regex]::Match([IO.File]::ReadAllText((Join-Path $repo 'mods/requiem/mod_info.lua')), 'uid = "([^"]+)"').Groups[1].Value
    $map = (Get-ChildItem -Path (Join-Path $repo "maps/requiem_$key.v*") -Directory | Select-Object -Last 1).Name
    $engine = Get-Engine
    $arguments = @('--mod', $uid, '--map', "/maps/$map/requiem_${key}_scenario.lua", '--player', '1', '--armies', '1',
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

# Everything a release needs changed. .github/workflows/release.yml publishes it once it's pushed.
function Set-Release($version) {
    while (-not $version) { $version = (Read-Host 'Which version, for example v0.3.0?').Trim() }
    if ($version -notmatch '^v') { $version = "v$version" }
    if ($version -notmatch '^v\d+\.\d+\.\d+$') { throw "'$version' isn't a version. It looks like v0.3.0." }

    $changelog = Join-Path $repo 'CHANGELOG.md'
    $text = [IO.File]::ReadAllText($changelog)
    if ($text -match "(?m)^## $([regex]::Escape($version))\r?$") { throw "$version is in CHANGELOG.md already." }
    $new = [regex]::Match($text, '(?ms)^## Unreleased\r?\n(.*?)(?=^## |\z)')
    if (-not $new.Success -or -not $new.Groups[1].Value.Trim()) {
        throw 'CHANGELOG.md has nothing under "## Unreleased". Write there what is new for players, then run this again.'
    }
    [IO.File]::WriteAllText($changelog, $text.Remove($new.Index, '## Unreleased'.Length).Insert($new.Index, "## $version"))

    $info = Join-Path $repo 'mods/requiem/mod_info.lua'
    $text = [IO.File]::ReadAllText($info)
    $number = 1 + [int][regex]::Match($text, '(?m)^version = (\d+)').Groups[1].Value
    # A new uid, or the game would take the new version and an old one for the same mod.
    $text = [regex]::Replace($text, '(?m)^version = \d+', "version = $number")
    $text = [regex]::Replace($text, '(?m)^uid = "[^"]+"', "uid = `"$([guid]::NewGuid())`"")
    [IO.File]::WriteAllText($info, $text)

    Write-Host "$version is ready: the mod is now version $number, with a new uid."
    Write-Host 'Commit CHANGELOG.md and mod_info.lua and push them. GitHub then tests and publishes it by itself:'
    Write-Host '  https://github.com/StarStrydxr/Requiem/actions'
}

try {
    if ($args[0] -eq 'release') {
        Set-Release $args[1]
        exit 0
    }
    Install-Requiem $(if ($args[0] -eq 'install') { $args[1] })
    if ($args[0] -eq 'play') {
        Start-Act @($args | Select-Object -Skip 1)
    } else {
        Write-Host ''
        Write-Host 'To play: start your engine, turn on Requiem in the Mods Manager, then choose Skirmish,'
        Write-Host 'pick one of the maps called "Requiem act 1" and launch.'
    }
} catch {
    Write-Host ''
    Write-Host "Stopped: $($_.Exception.Message)"
    exit 1
}
