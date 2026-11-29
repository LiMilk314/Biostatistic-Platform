$ErrorActionPreference = 'Stop'
Set-Location $PSScriptRoot
$env:LC_ALL='English_United States.utf8'
$python = Get-Command python -ErrorAction SilentlyContinue
if (-not $python) { throw 'Python was not found. Install a full Python distribution and add it to PATH, then retry.' }
try {
  $pythonVersion = & $python.Source -c 'import sys, venv, ensurepip; print(sys.version.split()[0])' 2>&1
} catch {
  throw 'Python could not start or lacks venv/ensurepip. Install a full Python distribution, then retry.'
}
if ($LASTEXITCODE -ne 0) { throw 'Python could not start or lacks venv/ensurepip. Install a full Python distribution, then retry.' }
Write-Host "Python $pythonVersion is ready; creating the local environment if needed."
$rscript = $env:RSCRIPT_PATH
if (-not $rscript) {
  $rscript = (Get-ChildItem 'C:\Program Files\R\*\bin\Rscript.exe' -ErrorAction SilentlyContinue | Sort-Object FullName -Descending | Select-Object -First 1).FullName
}
if (-not $rscript -or -not (Test-Path -LiteralPath $rscript)) { throw 'Rscript.exe was not found. Install R, or set RSCRIPT_PATH to its full path.' }
if (-not (Test-Path -LiteralPath '.\.venv\Scripts\python.exe')) {
  & $python.Source -m venv .venv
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
