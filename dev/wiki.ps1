# Puts the pages in docs/wiki on GitHub's wiki, which is a git repository of its own. dev\wiki.bat runs it.
#
# It takes them as they are in your folder, committed or not. What was changed on the wiki itself is
# replaced, and a page that's only there stays.
param([string]$name = 'StarStrydxr/Requiem', [string]$wiki = "https://github.com/$name.wiki.git")

$ErrorActionPreference = 'Stop'
$repo = Split-Path $PSScriptRoot -Parent
$pages = Join-Path (Join-Path $repo 'docs') 'wiki'
$site = "https://github.com/$name/wiki"

function Find-Git {
    $found = Get-Command git -CommandType Application -ErrorAction SilentlyContinue | Select-Object -First 1
    if ($found) { return $found.Source }
    # GitHub Desktop has one of its own.
    $found = Get-ChildItem "$env:LOCALAPPDATA\GitHubDesktop\app-*\resources\app\git\cmd\git.exe" -ErrorAction SilentlyContinue |
        Sort-Object LastWriteTime | Select-Object -Last 1
    if ($found) { return $found.FullName }
    throw 'This needs git. Get it from https://git-scm.com, then run this again.'
}

function Invoke-Git {
    & $git @args
    if ($LASTEXITCODE -ne 0) { throw "That didn't work. Nothing on the wiki has changed." }
}

$folder = Join-Path ([IO.Path]::GetTempPath()) ('requiem-wiki-' + [guid]::NewGuid().ToString('N'))
try {
    $git = Find-Git
    & $git clone --quiet --depth 1 $wiki $folder
    if ($LASTEXITCODE -ne 0) {
        throw "There's no wiki to put them on yet. Make its first page at $site/_new with anything on it, then run this again."
    }

    Copy-Item -Path (Join-Path $pages '*') -Destination $folder -Recurse -Force
    # A wiki's home page has two addresses, so the pictures need whole ones.
    foreach ($page in Get-ChildItem -Path $pages -Filter '*.md') {
        $copy = Join-Path $folder $page.Name
        $text = [IO.File]::ReadAllText($copy) -replace '(?<=["(])images/', "https://raw.githubusercontent.com/wiki/$name/images/"
        [IO.File]::WriteAllText($copy, $text)
    }

    Invoke-Git -C $folder add --all
    & $git -C $folder diff --cached --quiet
    if ($LASTEXITCODE -eq 0) {
        Write-Host "The wiki has all of it already: $site"
        return
    }
    foreach ($setting in 'user.name', 'user.email') {
        $value = & $git -C $repo config $setting
        if ($value) { Invoke-Git -C $folder config $setting $value }
    }
    Invoke-Git -C $folder commit --quiet --message 'docs: the pages from docs/wiki'
    Invoke-Git -C $folder push --quiet
    Write-Host "Done: $site"
}
catch {
    Write-Host $_ -ForegroundColor Red
    exit 1
}
finally {
    if (Test-Path -LiteralPath $folder) { Remove-Item -LiteralPath $folder -Recurse -Force }
}
