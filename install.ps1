$ErrorActionPreference = 'Stop'
Set-Location $PSScriptRoot
$env:LC_ALL='English_United States.utf8'
$python = Get-Command python -ErrorAction SilentlyContinue
if (-not $python) { throw 'Python is not installed or is not on PATH. Install Python with pip, then run start-platform.cmd again.' }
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
$rscript = $env:RSCRIPT_PATH
if (-not $rscript) {
  $rscript = (Get-ChildItem 'C:\Program Files\R\*\bin\Rscript.exe' -ErrorAction SilentlyContinue | Sort-Object FullName -Descending | Select-Object -First 1).FullName
}
if (-not $rscript -or -not (Test-Path -LiteralPath $rscript)) { throw 'Rscript.exe was not found. Install R, or set RSCRIPT_PATH to its full path.' }
& $rscript -e "install.packages(c('plumber','jsonlite','processx','digest','haven','flextable','officer'),lib='.r-library',repos='https://cloud.r-project.org')"
if ($LASTEXITCODE -ne 0) { throw 'R dependency installation failed.' }
