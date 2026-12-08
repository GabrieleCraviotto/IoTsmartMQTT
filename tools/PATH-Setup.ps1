$pathToAdd = Join-Path $env:LOCALAPPDATA "Programs\arduino-ide\resources\app\lib\backend\resources"
# Non sono sicuro che tutti usino questo path... Da revisionare!

Write-Host ""
Write-Host "======================================"
Write-Host "       CONFIGURAZIONE PATH"
Write-Host "======================================"
Write-Host ""
Write-Host "1. Aggiungi la variabile PATH per l'utente corrente"
Write-Host "2. Aggiungi la variabile PATH per l'intera macchina (richiede amministratore)"
Write-Host "3. Non fare nulla"
Write-Host ""

$choice = Read-Host "Seleziona un'opzione (1-3)"

switch ($choice) {

    "1" {
        $currentPath = [Environment]::GetEnvironmentVariable("Path", "User")

        if ($currentPath -like "*$pathToAdd*") {
            Write-Host "`nIl percorso è già presente nel PATH di sistema." -ForegroundColor Yellow
            break
        }

        $newPath = if ([string]::IsNullOrEmpty($currentPath)) {
            $pathToAdd
        } else {
            "$currentPath;$pathToAdd"
        }

        [Environment]::SetEnvironmentVariable("Path", $newPath, "User")

        Write-Host "`nPATH utente aggiornato correttamente!" -ForegroundColor Green
    }

    "2" {
        $currentPath = [Environment]::GetEnvironmentVariable("Path", "Machine")

        if ($currentPath -like "*$pathToAdd*") {
            Write-Host "`nIl percorso è già presente nel PATH di sistema." -ForegroundColor Yellow
            break
        }

        $isAdmin = ([Security.Principal.WindowsPrincipal] `
            [Security.Principal.WindowsIdentity]::GetCurrent()
        ).IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)

        if (-not $isAdmin) {
            Write-Host "`nERRORE: devi eseguire PowerShell come amministratore!" -ForegroundColor Red
            break
        }

        $newPath = if ([string]::IsNullOrEmpty($currentPath)) {
            $pathToAdd
        } else {
            "$currentPath;$pathToAdd"
        }

        [Environment]::SetEnvironmentVariable("Path", $newPath, "Machine")

        Write-Host "`nPATH di sistema aggiornato correttamente!" -ForegroundColor Green
    }

    "3" {
        Write-Host "`nNessuna modifica effettuata." -ForegroundColor Cyan
    }

    default {
        Write-Host "`nOpzione non valida!" -ForegroundColor Red
    }
}

Write-Host ""
Read-Host "Premi INVIO per uscire"