$ErrorActionPreference = 'Stop'

if (-not (Get-Command git -ErrorAction SilentlyContinue)) {
    Write-Error 'Git non è installato o non è disponibile nel PATH.'
    exit 1
}

$gitName = Read-Host 'Nome da usare per Git (user.name)'
$gitEmail = Read-Host 'Email da usare per Git (user.email)'
$directory = Read-Host 'Directory in cui scaricare il repository'

if ([string]::IsNullOrWhiteSpace($gitName) -or
    [string]::IsNullOrWhiteSpace($gitEmail) -or
    [string]::IsNullOrWhiteSpace($directory)) {
    Write-Error 'Tutti i campi sono obbligatori.'
    exit 1
}

git config --global user.name "$gitName"
if ($LASTEXITCODE -ne 0) { throw 'Impossibile configurare git user.name.' }

git config --global user.email "$gitEmail"
if ($LASTEXITCODE -ne 0) { throw 'Impossibile configurare git user.email.' }

if (-not (Test-Path -LiteralPath $directory)) {
    New-Item -ItemType Directory -Path $directory -Force | Out-Null
}

Set-Location -LiteralPath $directory

git clone 'https://github.com/GabrieleCraviotto/IoTsmartMQTT.git'
if ($LASTEXITCODE -ne 0) { throw 'Clonazione del repository non riuscita.' }

Write-Host "`nConfigurazione completata. Repository disponibile in: $directory\IoTsmartMQTT" -ForegroundColor Green