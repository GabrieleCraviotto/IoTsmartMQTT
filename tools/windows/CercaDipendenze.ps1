# SCRIPT TEMPORANEO!

Write-Host "`n=== RICERCA INCLUDE ===" -ForegroundColor Cyan
Write-Host "1 - Usa la cartella dello script"
Write-Host "2 - Inserisci un percorso relativo rispetto alla posizione dello script"

$Scelta = Read-Host "`nScelta"

switch ($Scelta) {
    "1" {
        $Cartella = $PSScriptRoot
    }
    "2" {
        $PercorsoRelativo = Read-Host "Inserisci il percorso relativo"
        $Cartella = Join-Path $PSScriptRoot $PercorsoRelativo
    }
    default {
        Write-Host "Scelta non valida!" -ForegroundColor Red
        Read-Host "Premi INVIO per uscire"
        exit
    }
}

# Converte in percorso assoluto
$Cartella = [System.IO.Path]::GetFullPath($Cartella)

if (-not (Test-Path -LiteralPath $Cartella -PathType Container)) {
    Write-Host "Cartella non trovata: $Cartella" -ForegroundColor Red
    Read-Host "Premi INVIO per uscire"
    exit
}

Write-Host "`nCartella analizzata: $Cartella" -ForegroundColor Cyan

Get-ChildItem -LiteralPath $Cartella -Recurse -File -ErrorAction SilentlyContinue |
ForEach-Object {

    $File = $_.FullName

    try {
        $NumeroRiga = 0

        Get-Content -LiteralPath $File -ErrorAction Stop |
        ForEach-Object {
            $NumeroRiga++

            if ($_ -match '^\s*#include\b') {
                Write-Host "`nFile: $File" -ForegroundColor Yellow
                Write-Host "Riga $NumeroRiga : $_" -ForegroundColor Green
            }
        }
    }
    catch {
        # Ignora file non leggibili
    }
}

Write-Host "`n=== RICERCA COMPLETATA ===" -ForegroundColor Cyan
Read-Host "Premi INVIO per uscire"