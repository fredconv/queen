@echo off

setlocal

"%SystemRoot%\System32\WindowsPowerShell\v1.0\powershell.exe" -NoProfile -ExecutionPolicy Bypass -File "%~dp0kill_bridge_port.ps1" -Port 8765 -WaitMs 2000

if errorlevel 1 (

    echo Impossible de liberer le port 8765. Ferme les terminaux bridge Python puis relance.

    exit /b 1

)

cd /d "%~dp0..\src"

python -m interfaces.godot_bridge_tcp

