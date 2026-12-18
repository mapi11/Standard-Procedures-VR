$ErrorActionPreference = 'Stop'
try {
    $steam = (Get-ItemProperty -Path 'HKCU:\Software\Valve\Steam' -ErrorAction SilentlyContinue).SteamPath
    if (!$steam) { $steam = Join-Path ${env:ProgramFiles(x86)} 'Steam' }
    $libraries = @($steam)
    $vdf = Join-Path $steam 'steamapps\libraryfolders.vdf'
    if (Test-Path -LiteralPath $vdf) {
        foreach ($line in Get-Content -LiteralPath $vdf -Encoding UTF8) {
            if ($line -match '^\s*"path"\s+"([^"]+)"') { $libraries += $Matches[1].Replace('\\','\') }
        }
    }
    $source = $null
    foreach ($root in $libraries) {
        $apps = Join-Path $root 'steamapps'
        $manifest = Join-Path $apps 'appmanifest_3585490.acf'
        if (!(Test-Path -LiteralPath $manifest)) { continue }
        $state = Get-Content -LiteralPath $manifest -Raw -Encoding UTF8
        if ($state -notmatch '"installdir"\s+"Standard Procedures"') { continue }
        $source = Join-Path $apps 'common\Standard Procedures'
        break
    }
    if (!$source) {
        Write-Warning 'Steam installation not found. Update the VR copy manually.'
        return
    }
    if ((Get-Item -LiteralPath $source).FullName -eq $PSScriptRoot) { return }
    if ($state -notmatch '"StateFlags"\s+"4"') { throw 'Finish the Steam update and close the game first.' }
    $files = 'Standard_Procedures.exe','Standard_Procedures.pck','steam_api64.dll','libdd3d.windows.template_release.x86_64.dll','libgodotsteam.windows.template_release.x86_64.dll'
    $changes = foreach ($name in $files) {
        $file = Get-Item -LiteralPath (Join-Path $source $name)
        $dest = Join-Path $PSScriptRoot $name
        if (!(Test-Path -LiteralPath $dest) -or (Get-FileHash -LiteralPath $file.FullName).Hash -ne (Get-FileHash -LiteralPath $dest).Hash) { $file }
    }
    foreach ($file in $changes) {
        Write-Host "Updating $($file.Name) from Steam..."
        Copy-Item -LiteralPath $file.FullName -Destination $PSScriptRoot
    }
    if ($state -ne (Get-Content -LiteralPath $manifest -Raw -Encoding UTF8)) { throw 'Steam changed during sync. Please retry.' }
} catch {
    Write-Host "VR sync failed: $_" -ForegroundColor Red
    exit 1
}
