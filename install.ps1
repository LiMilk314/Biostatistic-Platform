$ErrorActionPreference = 'Stop'
Set-Location $PSScriptRoot
$env:LC_ALL='English_United States.utf8'
$pythonPath = $null
$pythonVersion = $null
$candidates = @($env:PYTHON_PATH)
$candidates += @(Get-Command python -All -CommandType Application -ErrorAction SilentlyContinue |
  Select-Object -ExpandProperty Source -Unique)
foreach ($candidate in $candidates) {
  try {
    $version = & $candidate -c 'import sys, venv, ensurepip; print(sys.version.split()[0])' 2>$null
    if ($LASTEXITCODE -eq 0) {
      $pythonPath = $candidate
      $pythonVersion = $version
      break
    }
  } catch {
    continue
  }
}
if (-not $pythonPath) { throw 'No complete Python was found on PATH. Install Python with venv and ensurepip, then retry.' }
Write-Host "Using Python $pythonVersion from $pythonPath"
$rscript = $env:RSCRIPT_PATH
if (-not $rscript) {
  $rscript = (Get-Command Rscript -All -CommandType Application -ErrorAction SilentlyContinue |
    Select-Object -First 1 -ExpandProperty Source)
}
if (-not $rscript) {
  $rRoots = @((Join-Path $env:ProgramFiles 'R'), (Join-Path $env:LOCALAPPDATA 'Programs\R'))
  foreach ($rRoot in $rRoots) {
    if (Test-Path -LiteralPath $rRoot) {
      $rscript = (Get-ChildItem -LiteralPath $rRoot -Filter Rscript.exe -File -Recurse -ErrorAction SilentlyContinue |
        Sort-Object FullName -Descending | Select-Object -First 1 -ExpandProperty FullName)
      if ($rscript) { break }
    }
  }
}
if (-not $rscript -or -not (Test-Path -LiteralPath $rscript)) { throw 'Rscript.exe was not found. Install R, or set RSCRIPT_PATH to its full path.' }
$env:RSCRIPT_PATH = $rscript
Write-Host "Using Rscript from $rscript"
if (-not (Test-Path -LiteralPath '.\.venv\Scripts\python.exe')) {
  & $pythonPath -m venv .venv
  if ($LASTEXITCODE -ne 0) { throw 'Could not create .venv. Install the full Python distribution with venv and pip, then retry.' }
}
& .\.venv\Scripts\python.exe -m pip --version *> $null
if ($LASTEXITCODE -ne 0) {
  & .\.venv\Scripts\python.exe -m ensurepip --upgrade
  if ($LASTEXITCODE -ne 0) { throw 'pip is missing from .venv. Install the full Python distribution with ensurepip, then retry.' }
}
& .\.venv\Scripts\python.exe -m pip install -r requirements.txt
if ($LASTEXITCODE -ne 0) { throw 'Python dependency installation failed.' }
New-Item -ItemType Directory -Force .r-library | Out-Null
& $rscript -e "install.packages(c('plumber','jsonlite','processx','digest','haven','flextable','officer'),lib='.r-library',repos='https://cloud.r-project.org')"
if ($LASTEXITCODE -ne 0) { throw 'R dependency installation failed.' }
