# Lance le bridge TCP Python pour Godot (Phase A).
$ErrorActionPreference = "Stop"

$scriptDir = Split-Path -Parent $MyInvocation.MyCommand.Path
$srcDir = (Resolve-Path (Join-Path (Join-Path $scriptDir "..") "src")).Path
$killScript = Join-Path $scriptDir "kill_bridge_port.ps1"

Write-Host "Queen bridge TCP - dossier src: $srcDir"

& $killScript -Port 8765 -WaitMs 2000
if ($LASTEXITCODE -ne 0) {
    Write-Error "Impossible de liberer le port 8765. Ferme les terminaux bridge Python puis relance."
    exit 1
}

$python = Get-Command python -ErrorAction SilentlyContinue
$usePyLauncher = $false
if (-not $python) {
    $py = Get-Command py -ErrorAction SilentlyContinue
    if (-not $py) {
        Write-Error "Python introuvable. Installe Python 3 et ajoute-le au PATH, ou installe le Python Launcher (py)."
        exit 1
    }
    $usePyLauncher = $true
}

Set-Location $srcDir
if ($usePyLauncher) {
    py -3 -m interfaces.godot_bridge_tcp
} else {
    python -m interfaces.godot_bridge_tcp
}
