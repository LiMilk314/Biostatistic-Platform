$ErrorActionPreference = 'Stop'
$projectRoot = Split-Path -Parent $PSScriptRoot
$startScript = Join-Path $projectRoot 'start.ps1'
$url = 'http://127.0.0.1:8050'

if (-not (Test-Path -LiteralPath $startScript)) {
    throw "Cannot find $startScript"
}

# Keep the service in its own visible window so it stays available after this launcher exits.
$service = Start-Process -FilePath 'powershell.exe' `
    -ArgumentList @('-NoProfile', '-ExecutionPolicy', 'Bypass', '-File', ('"' + $startScript + '"')) `
    -WorkingDirectory $projectRoot -WindowStyle Normal -PassThru

for ($attempt = 0; $attempt -lt 120; $attempt++) {
    try {
        $response = Invoke-RestMethod -Uri "$url/local/ready" -TimeoutSec 2
        if ($response.ready) {
            Start-Process -FilePath $url
            exit 0
        }
    } catch {
        # The service may still be starting.
    }
    if ($service.HasExited -and $service.ExitCode -ne 0) {
        throw "start.ps1 exited with code $($service.ExitCode). Check the service window."
    }
    Start-Sleep -Milliseconds 500
}

throw 'The service did not become ready within 60 seconds. Check the service window and runtime logs.'
