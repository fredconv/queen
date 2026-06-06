# Arrete tous les processus qui occupent le port bridge Godot (8765 par defaut).
param(
    [int]$Port = 8765,
    [int]$WaitMs = 1500
)

$ErrorActionPreference = "SilentlyContinue"

# Etats de teardown transitoire: ces sockets se liberent seuls (~30s) et
# n'empechent pas le re-bind du listener (le bridge utilise SO_REUSEADDR).
# On ne doit donc jamais les traiter comme un occupant bloquant.
$TransientStates = @("TimeWait", "CloseWait", "FinWait1", "FinWait2", "Closing", "LastAck")

function Get-BlockingPidsOnPort {
    # Retourne uniquement les PID reels qui bloquent vraiment le port:
    # un socket LISTEN, ou un socket ESTABLISHED appartenant a un process encore vivant.
    # Les sockets transitoires (TIME_WAIT, etc.) et sans owner (PID 0) sont ignores.
    param([int]$TargetPort)

    $pids = [System.Collections.Generic.HashSet[int]]::new()

    foreach ($state in @("Listen", "Established", "Bound")) {
        $rows = Get-NetTCPConnection -LocalPort $TargetPort -State $state -ErrorAction SilentlyContinue
        foreach ($row in $rows) {
            $connPid = [int]$row.OwningProcess
            if ($connPid -le 0) {
                continue
            }
            # Ne garder que les PID encore vivants (process reel).
            if (-not (Get-Process -Id $connPid -ErrorAction SilentlyContinue)) {
                continue
            }
            [void]$pids.Add($connPid)
        }
    }

    # Filet de securite: process python du bridge encore vivants.
    foreach ($proc in Get-CimInstance Win32_Process -Filter "Name='python.exe' OR Name='py.exe'" -ErrorAction SilentlyContinue) {
        $cmd = $proc.CommandLine
        if ($null -eq $cmd) {
            continue
        }
        if ($cmd -like '*godot_bridge_tcp*' -or $cmd -like '*interfaces.godot_bridge*') {
            [void]$pids.Add([int]$proc.ProcessId)
        }
    }

    return @($pids)
}

function Test-TransientOnPort {
    # Vrai s'il reste seulement des sockets en teardown / sans owner sur le port.
    param([int]$TargetPort)

    foreach ($state in $TransientStates) {
        $rows = Get-NetTCPConnection -LocalPort $TargetPort -State $state -ErrorAction SilentlyContinue
        if ($rows) {
            return $true
        }
    }
    return $false
}

$pids = Get-BlockingPidsOnPort -TargetPort $Port
if ($pids.Count -eq 0) {
    # Aucun owner reel: port libre, ou seulement des sockets en TIME_WAIT.
    if (Test-TransientOnPort -TargetPort $Port) {
        Write-Warning "Port $Port en TIME_WAIT, se liberera tout seul. Lancement OK."
    }
    exit 0
}

foreach ($procId in $pids) {
    Write-Host "Arret bridge (PID $procId, port $Port)..."
    Stop-Process -Id $procId -Force -ErrorAction SilentlyContinue
}

# Attend que les owners reels disparaissent (cap a $WaitMs).
$deadline = [datetime]::UtcNow.AddMilliseconds($WaitMs)
$remaining = Get-BlockingPidsOnPort -TargetPort $Port
while ($remaining.Count -gt 0 -and [datetime]::UtcNow -lt $deadline) {
    Start-Sleep -Milliseconds 100
    $remaining = Get-BlockingPidsOnPort -TargetPort $Port
}

if ($remaining.Count -eq 0) {
    # Plus aucun listener/owner reel: les sockets transitoires restants se liberent seuls.
    if (Test-TransientOnPort -TargetPort $Port) {
        Write-Warning "Port $Port en TIME_WAIT, se liberera tout seul. Lancement OK."
    }
    exit 0
}

Write-Warning "Port $Port encore occupe par un listener actif (PIDs: $($remaining -join ', '))."
exit 1
