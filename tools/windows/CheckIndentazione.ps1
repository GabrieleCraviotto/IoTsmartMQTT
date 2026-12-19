# SCRIPT MOLTO TEMPORANEO -> Lo integreró nelle CI/CD

$ErrorActionPreference = 'Stop'

# Il launcher BAT gestisce la pausa finale; se lo script viene avviato direttamente, attende qui.
$avviatoDaBat = ($env:CHECK_INDENTAZIONE_FROM_BAT -eq '1')

try {
# Forza UTF-8 nella console, così i caratteri dell'albero vengono mostrati correttamente.
try {
    [Console]::OutputEncoding = [System.Text.Encoding]::UTF8
} catch { }

Write-Host '=== Controllo indentazione ricorsivo ===' -ForegroundColor Cyan
Write-Host ''
Write-Host 'Scegli la modalita di analisi:' -ForegroundColor Cyan
Write-Host '  1) Controlla tutto il tree'
Write-Host '  2) Controlla tutto il tree, escludendo le cartelle chiamate esattamente .git'
Write-Host '  3) Controlla solo i file con una determinata estensione'
Write-Host ''

$modalita = ''
while ($modalita -notin @('1', '2', '3')) {
    $modalita = (Read-Host 'Seleziona 1, 2 oppure 3').Trim()
    if ($modalita -notin @('1', '2', '3')) {
        Write-Host 'Scelta non valida. Inserisci 1, 2 oppure 3.' -ForegroundColor Yellow
    }
}

$estensione = $null
if ($modalita -eq '3') {
    while ([string]::IsNullOrWhiteSpace($estensione)) {
        $estensione = (Read-Host "Inserisci l'estensione da controllare (es. .cs oppure cs)").Trim()
        if ([string]::IsNullOrWhiteSpace($estensione)) {
            Write-Host 'Devi indicare un estensione.' -ForegroundColor Yellow
            continue
        }

        # Accetta anche la forma *.cs e normalizza l'estensione in .cs.
        if ($estensione.StartsWith('*.')) {
            $estensione = $estensione.Substring(1)
        }
        elseif (-not $estensione.StartsWith('.')) {
            $estensione = '.' + $estensione
        }

        # Consente anche estensioni composte, ad esempio .tar.gz.
        if ($estensione -notmatch '^\.[^\\/:*?"<>|]+$') {
            Write-Host 'Estensione non valida. Esempi: .cs, cs, .tar.gz' -ForegroundColor Yellow
            $estensione = $null
        }
    }
}

$directory = (Read-Host 'Inserisci il percorso della directory da controllare').Trim().Trim('"')

if (-not (Test-Path -LiteralPath $directory -PathType Container)) {
    throw "Directory non trovata: $directory"
}

# Contatori condivisi dalle funzioni.
$script:filesTrovati = 0
$script:filesControllati = 0
$script:filesSaltati = 0
$script:filesNonLeggibili = 0
$script:directoryNonAccessibili = 0
$script:righeErrate = 0
$script:modalitaAnalisi = $modalita
$script:estensioneAnalisi = $estensione

function Test-FileIndentation {
    param(
        [Parameter(Mandatory = $true)]
        [System.IO.FileInfo]$File,
        [Parameter(Mandatory = $true)]
        [string]$Prefix,
        [Parameter(Mandatory = $true)]
        [string]$Branch,
        [Parameter(Mandatory = $true)]
        [bool]$IsLast
    )

    $script:filesTrovati++

    try {
        # Riconosce automaticamente UTF-8/UTF-16 quando e presente il BOM.
        $reader = [System.IO.StreamReader]::new($File.FullName, [System.Text.Encoding]::UTF8, $true)
        try {
            $content = $reader.ReadToEnd()
        }
        finally {
            $reader.Dispose()
        }

        # Salta i file binari (rilevati dalla presenza di byte NUL).
        if ($content.IndexOf([char]0) -ge 0) {
            $script:filesSaltati++
            Write-Host ("{0}{1}{2} [SALTATO: probabile file binario]" -f $Prefix, $Branch, $File.Name) -ForegroundColor DarkYellow
            return
        }

        $script:filesControllati++
        $lines = [regex]::Split($content, "\r\n|\n|\r")
        $dettagli = [System.Collections.Generic.List[string]]::new()

        for ($i = 0; $i -lt $lines.Count; $i++) {
            $line = $lines[$i]
            $motivi = [System.Collections.Generic.List[string]]::new()

            # Ogni TAB e un errore, ovunque si trovi nella riga.
            $tabColumns = [System.Collections.Generic.List[int]]::new()
            $searchFrom = 0
            while ($true) {
                $tabPosition = $line.IndexOf([char]9, $searchFrom)
                if ($tabPosition -lt 0) { break }
                $tabColumns.Add($tabPosition + 1)
                $searchFrom = $tabPosition + 1
            }
            if ($tabColumns.Count -gt 0) {
                $motivi.Add("carattere TAB alle colonne $($tabColumns -join ', ')")
            }

            # L'indentazione e formata esclusivamente da spazi ASCII iniziali.
            # Sono validi 0, 4, 8, 12... spazi (qualsiasi multiplo di 4).
            $indentSpaces = ([regex]::Match($line, '^ *').Value).Length

            # Le righe vuote (anche se contengono spazi) non vengono considerate.
            if ($line.Trim().Length -gt 0 -and ($indentSpaces % 4) -ne 0) {
                $motivi.Add("indentazione di $indentSpaces spazi: il numero di spazi deve essere un multiplo di 4")
            }

            if ($motivi.Count -gt 0) {
                $script:righeErrate++
                $dettagli.Add(("riga {0}: {1}" -f ($i + 1), ($motivi -join '; ')))
            }
        }

        if ($dettagli.Count -eq 0) {
            Write-Host ("{0}{1}{2} [OK]" -f $Prefix, $Branch, $File.Name) -ForegroundColor Green
        }
        else {
            Write-Host ("{0}{1}{2} [ERRORI: {3} righe]" -f $Prefix, $Branch, $File.Name, $dettagli.Count) -ForegroundColor Red
            $detailPrefix = $Prefix + $(if ($IsLast) { '    ' } else { '│   ' })
            for ($j = 0; $j -lt $dettagli.Count; $j++) {
                $detailBranch = if ($j -eq ($dettagli.Count - 1)) { '└── ' } else { '├── ' }
                Write-Host ("{0}{1}{2}" -f $detailPrefix, $detailBranch, $dettagli[$j]) -ForegroundColor Red
            }
        }
    }
    catch {
        $script:filesNonLeggibili++
        Write-Host ("{0}{1}{2} [ERRORE LETTURA: {3}]" -f $Prefix, $Branch, $File.Name, $_.Exception.Message) -ForegroundColor Red
    }
}

function Build-DirectoryTree {
    param(
        [Parameter(Mandatory = $true)]
        [string]$Path
    )

    $nodes = [System.Collections.Generic.List[object]]::new()

    try {
        # Prima le sottodirectory, poi i file; entrambi in ordine alfabetico.
        $items = @(
            Get-ChildItem -LiteralPath $Path -Force -ErrorAction Stop |
                Sort-Object -Property @{
                    Expression = { if ($_.PSIsContainer) { 0 } else { 1 } }
                }, Name
        )
    }
    catch {
        $script:directoryNonAccessibili++
        $nodes.Add([pscustomobject]@{
            Kind = 'Error'
            Name = "[ERRORE ACCESSO DIRECTORY: $($_.Exception.Message)]"
        })
        return $nodes.ToArray()
    }

    foreach ($item in $items) {
        if ($item.PSIsContainer) {
            # Modalita 2: esclude ogni directory il cui nome e esattamente .git,
            # ovunque si trovi nell'albero, senza mostrarla e senza visitarne i figli.
            if ($script:modalitaAnalisi -eq '2' -and $item.Name -ceq '.git') {
                continue
            }

            $isLink = (($item.Attributes -band [System.IO.FileAttributes]::ReparsePoint) -ne 0)
            if ($isLink) {
                # I collegamenti a directory non vengono seguiti per evitare cicli.
                if ($script:modalitaAnalisi -ne '3') {
                    $nodes.Add([pscustomobject]@{
                        Kind = 'Directory'
                        Name = $item.Name
                        IsLink = $true
                        Children = @()
                    })
                }
                continue
            }

            $children = @(Build-DirectoryTree -Path $item.FullName)

            # Modalita 3: mostra una directory soltanto se contiene, direttamente
            # o nelle sottodirectory, almeno un file con l'estensione richiesta.
            if ($script:modalitaAnalisi -eq '3' -and $children.Count -eq 0) {
                continue
            }

            $nodes.Add([pscustomobject]@{
                Kind = 'Directory'
                Name = $item.Name
                IsLink = $false
                Children = $children
            })
        }
        else {
            # Modalita 3: per estensioni semplici (es. .cs) confronta
            # l'estensione effettiva; supporta anche estensioni composte (es. .tar.gz).
            if ($script:modalitaAnalisi -eq '3') {
                if ($script:estensioneAnalisi.Substring(1).Contains('.')) {
                    $matchesExtension = $item.Name.EndsWith(
                        $script:estensioneAnalisi,
                        [System.StringComparison]::OrdinalIgnoreCase
                    )
                }
                else {
                    $matchesExtension = [System.IO.Path]::GetExtension($item.Name).Equals(
                        $script:estensioneAnalisi,
                        [System.StringComparison]::OrdinalIgnoreCase
                    )
                }

                if (-not $matchesExtension) {
                    continue
                }
            }

            $nodes.Add([pscustomobject]@{
                Kind = 'File'
                File = $item
            })
        }
    }

    return $nodes.ToArray()
}

function Show-DirectoryTree {
    param(
        [Parameter(Mandatory = $true)]
        [object[]]$Nodes,
        [string]$Prefix = ''
    )

    for ($i = 0; $i -lt $Nodes.Count; $i++) {
        $node = $Nodes[$i]
        $isLast = ($i -eq ($Nodes.Count - 1))
        $branch = if ($isLast) { '└── ' } else { '├── ' }

        switch ($node.Kind) {
            'Directory' {
                if ($node.IsLink) {
                    Write-Host ("{0}{1}{2}\ [COLLEGAMENTO: non seguito]" -f $Prefix, $branch, $node.Name) -ForegroundColor DarkYellow
                }
                else {
                    Write-Host ("{0}{1}{2}\" -f $Prefix, $branch, $node.Name) -ForegroundColor Cyan
                    $nextPrefix = $Prefix + $(if ($isLast) { '    ' } else { '│   ' })
                    Show-DirectoryTree -Nodes $node.Children -Prefix $nextPrefix
                }
            }
            'File' {
                Test-FileIndentation -File $node.File -Prefix $Prefix -Branch $branch -IsLast $isLast
            }
            'Error' {
                Write-Host ("{0}{1}{2}" -f $Prefix, $branch, $node.Name) -ForegroundColor Red
            }
        }
    }
}

$rootLabel = Split-Path -Path $directory -Leaf
if ([string]::IsNullOrWhiteSpace($rootLabel)) {
    $rootLabel = $directory
}

Write-Host ''
switch ($modalita) {
    '1' { Write-Host 'Modalita: controllo completo' -ForegroundColor Cyan }
    '2' { Write-Host 'Modalita: controllo completo, escluse le cartelle .git' -ForegroundColor Cyan }
    '3' { Write-Host "Modalita: solo file con estensione $estensione" -ForegroundColor Cyan }
}
Write-Host ("{0}\" -f $rootLabel) -ForegroundColor Cyan

$tree = @(Build-DirectoryTree -Path $directory)
Show-DirectoryTree -Nodes $tree

Write-Host ''
Write-Host '=== Riepilogo ===' -ForegroundColor Cyan
Write-Host "File trovati (in base ai filtri): $script:filesTrovati"
Write-Host "File controllati: $script:filesControllati"
Write-Host "File saltati (probabilmente binari): $script:filesSaltati"
Write-Host "File non leggibili: $script:filesNonLeggibili"
Write-Host "Directory non accessibili: $script:directoryNonAccessibili"
Write-Host "Righe con errori di indentazione/TAB: $script:righeErrate"

if ($script:righeErrate -eq 0 -and $script:filesNonLeggibili -eq 0 -and $script:directoryNonAccessibili -eq 0) {
    Write-Host 'Controllo completato: nessun errore rilevato.' -ForegroundColor Green
}
else {
    Write-Host 'Controllo completato: verifica gli errori mostrati sopra.' -ForegroundColor Red
}

}
catch {
    Write-Host ''
    Write-Host 'ERRORE IMPREVISTO DURANTE IL CONTROLLO:' -ForegroundColor Red
    Write-Host $_.Exception.Message -ForegroundColor Red
}
finally {
    # Se avviato dal BAT, la pausa viene gestita dal launcher.
    if (-not $avviatoDaBat) {
        Write-Host ''
        [void](Read-Host 'Premi INVIO per uscire')
    }
}