# Stage the mod changes first. Build the installer from the Git index.
$ErrorActionPreference = 'Stop'
Push-Location $PSScriptRoot
try {
    $tree = git write-tree
    if ($LASTEXITCODE -ne 0) { throw 'Cannot read the staged files.' }
    $files = @(git ls-files -- '*.gd' '*.cmd' 'SyncGame.ps1' 'override.cfg' 'LICENSE' 'Standard-Procedures-VR.ico')
    if ($files -notcontains 'Standard-Procedures-VR.ico' -or $files -notcontains 'StartVR.cmd' -or $files -notcontains 'quest.gd' -or $files -notcontains 'override.cfg' -or ($files -match '/')) {
        throw 'Check the mod file layout.'
    }
    git archive --format=zip --output=Standard-Procedures-VR.zip $tree -- @files
    if ($LASTEXITCODE -ne 0) { throw 'Archive creation failed.' }
    Write-Output "Built Standard-Procedures-VR.zip with $($files.Count) files. Stage the ZIP before committing."
} finally {
    Pop-Location
}
