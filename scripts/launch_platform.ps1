$ErrorActionPreference = 'Stop'
$projectRoot = Split-Path -Parent $PSScriptRoot
$startScript = Join-Path $projectRoot 'start.ps1'
$url = 'http://127.0.0.1:8050'

if (-not (Test-Path -LiteralPath $startScript)) {
    throw "Cannot find $startScript"
}

$settingsDir = Join-Path $projectRoot 'runtime'
$settingsPath = Join-Path $settingsDir 'launcher-paths.json'
$saved = $null
if (Test-Path -LiteralPath $settingsPath) {
    try { $saved = Get-Content -LiteralPath $settingsPath -Raw | ConvertFrom-Json } catch { $saved = $null }
}

function Test-Python([string]$path) {
    if (-not $path -or -not (Test-Path -LiteralPath $path -PathType Leaf)) { return $false }
    try {
        & $path -c 'import venv, ensurepip' *> $null
        return $LASTEXITCODE -eq 0
    } catch { return $false }
}

function Test-Rscript([string]$path) {
    if (-not $path -or -not (Test-Path -LiteralPath $path -PathType Leaf) -or
        [IO.Path]::GetFileName($path) -ine 'Rscript.exe') { return $false }
    try {
        & $path --version *> $null
        return $LASTEXITCODE -eq 0
    } catch { return $false }
}

$pythonCandidates = @($env:PYTHON_PATH, $saved.python)
$pythonCandidates += @(Get-Command python -All -CommandType Application -ErrorAction SilentlyContinue | Select-Object -ExpandProperty Source)
foreach ($root in @((Join-Path $env:LOCALAPPDATA 'Programs\Python'), (Join-Path $env:ProgramFiles 'Python'))) {
    if (Test-Path -LiteralPath $root) {
        $pythonCandidates += @(Get-ChildItem -LiteralPath $root -Filter python.exe -File -Recurse -ErrorAction SilentlyContinue |
            Select-Object -ExpandProperty FullName)
    }
}
$pythonPath = $null
foreach ($candidate in ($pythonCandidates | Select-Object -Unique)) {
    if (Test-Python $candidate) { $pythonPath = $candidate; break }
}
while (-not $pythonPath) {
    $candidate = (Read-Host 'Python not found. Enter the full path to python.exe (blank to cancel)').Trim(' ', '"', "'")
    if (-not $candidate) { throw 'Python path was not provided.' }
    if (Test-Python $candidate) { $pythonPath = $candidate }
    else { Write-Host 'That Python is unavailable or lacks venv/ensurepip. Try another python.exe.' -ForegroundColor Yellow }
}
$env:PYTHON_PATH = $pythonPath
Write-Host "Using Python: $pythonPath"

$rCandidates = @($env:RSCRIPT_PATH, $saved.rscript)
$rCandidates += @(Get-Command Rscript -All -CommandType Application -ErrorAction SilentlyContinue | Select-Object -ExpandProperty Source)
foreach ($root in @((Join-Path $env:ProgramFiles 'R'), (Join-Path $env:LOCALAPPDATA 'Programs\R'))) {
    if (Test-Path -LiteralPath $root) {
        $rCandidates += @(Get-ChildItem -LiteralPath $root -Filter Rscript.exe -File -Recurse -ErrorAction SilentlyContinue |
            Sort-Object FullName -Descending | Select-Object -ExpandProperty FullName)
    }
}
$rscriptPath = $null
foreach ($candidate in ($rCandidates | Select-Object -Unique)) {
    if (Test-Rscript $candidate) { $rscriptPath = $candidate; break }
}
while (-not $rscriptPath) {
    $candidate = (Read-Host 'R not found. Enter the full path to Rscript.exe (blank to cancel)').Trim(' ', '"', "'")
    if (-not $candidate) { throw 'Rscript path was not provided.' }
    if (Test-Rscript $candidate) { $rscriptPath = $candidate }
    else { Write-Host 'That Rscript.exe is unavailable. Check the file path and try again.' -ForegroundColor Yellow }
}
$env:RSCRIPT_PATH = $rscriptPath
Write-Host "Using Rscript: $rscriptPath"
New-Item -ItemType Directory -Path $settingsDir -Force | Out-Null
@{ python = $pythonPath; rscript = $rscriptPath } | ConvertTo-Json | Set-Content -LiteralPath $settingsPath -Encoding UTF8

# Keep the service in its own visible window so it stays available after this launcher exits.
$service = Start-Process -FilePath 'powershell.exe' `
    -ArgumentList @('-NoProfile', '-ExecutionPolicy', 'Bypass', '-File', ('"' + $startScript + '"')) `
    -WorkingDirectory $projectRoot -WindowStyle Normal -PassThru

for ($attempt = 0; $attempt -lt 2400; $attempt++) {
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

throw 'The service did not become ready. Check the service window and runtime logs.'
