$ErrorActionPreference = 'Stop'
Set-Location $PSScriptRoot
$env:LC_ALL = 'English_United States.utf8'
$env:PYTHONIOENCODING = 'utf-8'
try {
    $rPackages = @('plumber', 'jsonlite', 'processx', 'digest', 'haven', 'flextable', 'officer')
    $missingRPackages = @($rPackages | Where-Object {
        -not (Test-Path -LiteralPath (Join-Path '.r-library' $_) -PathType Container)
    })
    if (-not (Test-Path -LiteralPath '.\.venv\Scripts\python.exe') -or
        $missingRPackages.Count -gt 0) {
        if ($missingRPackages.Count -gt 0) {
            Write-Host "Missing R packages: $($missingRPackages -join ', ')"
        }
        Write-Host 'First run: installing Python and R dependencies. This may take several minutes.'
        & .\install.ps1
        if ($LASTEXITCODE -ne 0) { throw 'Dependency installation failed. Review the error above.' }
    }
    & .\.venv\Scripts\python.exe scripts/service_manager.py
    if ($LASTEXITCODE -ne 0) {
        Read-Host 'Startup failed. Read the error above. Press Enter to close'
        exit 1
    }
} catch {
    Write-Host $_ -ForegroundColor Red
    Read-Host 'Press Enter to close'
    exit 1
}
