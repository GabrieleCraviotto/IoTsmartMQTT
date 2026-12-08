#requires -Version 5.1
<#
.SYNOPSIS
    Scarica e installa il driver Silicon Labs CP210x Universal Windows Driver.
.DESCRIPTION
    - Usa esclusivamente il pacchetto ZIP ufficiale Silicon Labs.
    - Richiede automaticamente i privilegi di amministratore (UAC).
    - Verifica Windows, rete, download, integrita' ZIP e presenza di silabser.inf.
    - Installa il pacchetto con PnPUtil e verifica il risultato nel Driver Store.
    - Registra tutte le operazioni in un file di log.
.NOTES
    STATUS: PENDING VALIDATION
    Lo script di installazione non e' ancora stato testato.
    Rimuovere questo avviso dopo aver verificato e confermato
    il corretto funzionamento dell'installazione.
.PARAMETER Force
    Esegue comunque download e tentativo di aggiunta/associazione anche se silabser.inf risulta gia' presente.
.EXAMPLE
    powershell.exe -ExecutionPolicy Bypass -File .\Install-Silabs-CP210x.ps1
.EXAMPLE
    powershell.exe -ExecutionPolicy Bypass -File .\Install-Silabs-CP210x.ps1 -Force
#>

[CmdletBinding()]
param(
    [switch]$Force,
    [switch]$Elevated
)

Set-StrictMode -Version 2.0
$ErrorActionPreference = 'Stop'
$ProgressPreference = 'Continue'

$script:ToolName       = 'Silicon Labs CP210x Driver Installer'
$script:ToolVersion    = '1.0.0'
$script:DownloadUrl    = 'https://www.silabs.com/documents/public/software/CP210x_Universal_Windows_Driver.zip'
$script:PnPUtilPath    = $null
$script:LogFile        = $null
$script:WorkRoot       = $null
$script:Status         = 'NON AVVIATO'
$script:FailureMessage = $null
$script:PauseAtEnd    = $true

function Write-Banner {
    Clear-Host
    Write-Host ''
    Write-Host '  ================================================================' -ForegroundColor Cyan
    Write-Host '       SILICON LABS - CP210x UNIVERSAL WINDOWS DRIVER' -ForegroundColor Cyan
    Write-Host '                    INSTALLER AUTOMATICO' -ForegroundColor White
    Write-Host '  ================================================================' -ForegroundColor Cyan
    Write-Host ("  Versione tool : {0}" -f $script:ToolVersion) -ForegroundColor Gray
    Write-Host ("  Data/Ora      : {0}" -f (Get-Date -Format 'dd/MM/yyyy HH:mm:ss')) -ForegroundColor Gray
    Write-Host ("  Computer      : {0}" -f $env:COMPUTERNAME) -ForegroundColor Gray
    Write-Host ''
}

function Write-Log {
    param(
        [Parameter(Mandatory = $true)][string]$Message,
        [ValidateSet('INFO', 'OK', 'WARN', 'ERROR', 'STEP', 'DEBUG')][string]$Level = 'INFO'
    )

    $stamp = Get-Date -Format 'yyyy-MM-dd HH:mm:ss'
    $line = '[{0}] [{1}] {2}' -f $stamp, $Level, $Message

    $color = switch ($Level) {
        'OK'    { 'Green' }
        'WARN'  { 'Yellow' }
        'ERROR' { 'Red' }
        'STEP'  { 'Cyan' }
        'DEBUG' { 'DarkGray' }
        default { 'Gray' }
    }

    Write-Host $line -ForegroundColor $color

    if ($script:LogFile) {
        try {
            Add-Content -LiteralPath $script:LogFile -Value $line -Encoding UTF8
        }
        catch {
            Write-Host '[WARN] Impossibile scrivere una riga nel file di log.' -ForegroundColor Yellow
        }
    }
}

function Write-Section {
    param([Parameter(Mandatory = $true)][string]$Title)
    Write-Host ''
    Write-Host ('  >>> ' + $Title) -ForegroundColor Cyan
    Write-Host ('  ' + ('-' * ([Math]::Min(68, $Title.Length + 6)))) -ForegroundColor DarkCyan
}

function Test-IsAdministrator {
    try {
        $identity = [Security.Principal.WindowsIdentity]::GetCurrent()
        $principal = New-Object Security.Principal.WindowsPrincipal($identity)
        return $principal.IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)
    }
    catch {
        return $false
    }
}

function Start-ElevatedCopy {
    Write-Host ''
    Write-Host '[INFO] Sono necessari i privilegi di amministratore per installare un driver.' -ForegroundColor Yellow
    Write-Host '[INFO] Apro nuovamente lo script tramite il controllo UAC di Windows...' -ForegroundColor Yellow

    $powerShellExe = Join-Path $env:WINDIR 'System32\WindowsPowerShell\v1.0\powershell.exe'
    if ([Environment]::Is64BitOperatingSystem -and -not [Environment]::Is64BitProcess) {
        $powerShellExe = Join-Path $env:WINDIR 'Sysnative\WindowsPowerShell\v1.0\powershell.exe'
    }

    if (-not (Test-Path -LiteralPath $powerShellExe -PathType Leaf)) {
        throw "Windows PowerShell non trovato: $powerShellExe"
    }
    if (-not $PSCommandPath -or -not (Test-Path -LiteralPath $PSCommandPath -PathType Leaf)) {
        throw 'Salva prima questo codice in un file .ps1 e poi eseguilo nuovamente.'
    }

    $argumentLine = '-NoLogo -NoProfile -ExecutionPolicy Bypass -File "{0}" -Elevated' -f $PSCommandPath
    if ($Force) { $argumentLine += ' -Force' }

    try {
        $childProcess = Start-Process -FilePath $powerShellExe -ArgumentList $argumentLine -Verb RunAs -Wait -PassThru
    }
    catch {
        throw 'Richiesta UAC annullata o non riuscita. Avvia PowerShell con "Esegui come amministratore" e riprova.'
    }

    $script:PauseAtEnd = $false
    if ($childProcess.ExitCode -ne 0) {
        throw ("La sessione PowerShell elevata e' terminata con codice {0}." -f $childProcess.ExitCode)
    }
    Write-Host '[OK] La sessione elevata ha terminato correttamente.' -ForegroundColor Green
}

function Initialize-Environment {
    Write-Section '1/8 - Controllo privilegi e ambiente'

    if (-not (Test-IsAdministrator)) {
        Write-Log 'Privilegi amministrativi non rilevati. Richiedo l''elevazione UAC.' 'WARN'
        Start-ElevatedCopy
        return $false
    }
    Write-Log 'Privilegi di amministratore: OK.' 'OK'

    if (-not $env:WINDIR -or -not (Test-Path -LiteralPath $env:WINDIR)) {
        throw 'Impossibile identificare la cartella di Windows.'
    }

    $os = Get-CimInstance -ClassName Win32_OperatingSystem -ErrorAction Stop
    Write-Log ("Sistema operativo rilevato: {0} ({1})" -f $os.Caption, $os.OSArchitecture) 'INFO'
    Write-Log ("Versione/build Windows: {0} / {1}" -f $os.Version, $os.BuildNumber) 'INFO'

    $versionParts = $os.Version.Split('.')
    if ([int]$versionParts[0] -lt 10) {
        throw 'Questo pacchetto Universal Windows Driver richiede Windows 10 o successivo. Sistema operativo non supportato.'
    }
    if ([int]$os.BuildNumber -lt 14393) {
        throw 'La versione di Windows e'' troppo vecchia. Serve almeno Windows 10 versione 1607 (build 14393).'
    }

    $script:PnPUtilPath = Join-Path $env:WINDIR 'System32\pnputil.exe'
    if ([Environment]::Is64BitOperatingSystem -and -not [Environment]::Is64BitProcess) {
        $script:PnPUtilPath = Join-Path $env:WINDIR 'Sysnative\pnputil.exe'
    }
    if (-not (Test-Path -LiteralPath $script:PnPUtilPath -PathType Leaf)) {
        throw "PnPUtil non trovato nel percorso previsto: $script:PnPUtilPath"
    }
    Write-Log ("PnPUtil rilevato: {0}" -f $script:PnPUtilPath) 'OK'

    $logRoot = Join-Path $env:ProgramData 'SiliconLabs\CP210x\Logs'
    try {
        New-Item -Path $logRoot -ItemType Directory -Force -ErrorAction Stop | Out-Null
    }
    catch {
        $logRoot = Join-Path $env:TEMP 'SiliconLabs_CP210x_Logs'
        New-Item -Path $logRoot -ItemType Directory -Force -ErrorAction Stop | Out-Null
        Write-Log 'Cartella log ProgramData non disponibile: uso la cartella TEMP.' 'WARN'
    }
    $script:LogFile = Join-Path $logRoot ('CP210x_Install_{0}.log' -f (Get-Date -Format 'yyyyMMdd_HHmmss'))
    New-Item -Path $script:LogFile -ItemType File -Force -ErrorAction Stop | Out-Null
    Write-Log ("File di log: {0}" -f $script:LogFile) 'OK'

    return $true
}

function Get-InstalledSiLabsDriver {
    <#
      Prima scelta: DISM espone il nome INF originale senza dover interpretare
      le etichette localizzate di pnputil. Fallback: pnputil /enum-drivers.
    #>
    try {
        Import-Module Dism -ErrorAction Stop
        $allDrivers = @(Get-WindowsDriver -Online -All -ErrorAction Stop)
        $matchedDrivers = @(
            $allDrivers | Where-Object {
                $originalName = [string]$_.OriginalFileName
                if ([string]::IsNullOrWhiteSpace($originalName)) { return $false }
                [IO.Path]::GetFileName($originalName) -ieq 'silabser.inf'
            }
        )
        return $matchedDrivers
    }
    catch {
        Write-Log ("Verifica DISM non disponibile ({0}). Provo con PnPUtil." -f $_.Exception.Message) 'WARN'
        $enumOutput = @(& $script:PnPUtilPath /enum-drivers 2>&1)
        $enumExitCode = $LASTEXITCODE
        if ($enumExitCode -ne 0) {
            throw "Non riesco a verificare se il driver e' gia' installato. DISM e PnPUtil hanno restituito errori."
        }
        $combined = $enumOutput -join [Environment]::NewLine
        if ($combined -match '(?i)\bsilabser\.inf\b') {
            return @([pscustomobject]@{
                OriginalFileName = 'silabser.inf'
                PublishedName    = 'Rilevato da PnPUtil'
                ProviderName     = 'Silicon Labs (da verificare)'
                Version          = 'Non rilevata'
            })
        }
        return @()
    }
}

function Show-ExistingDriver {
    param([object[]]$Drivers)
    foreach ($driver in $Drivers) {
        $published = [string]$driver.PublishedName
        $version = [string]$driver.Version
        $provider = [string]$driver.ProviderName
        if ([string]::IsNullOrWhiteSpace($published)) { $published = 'non disponibile' }
        if ([string]::IsNullOrWhiteSpace($version)) { $version = 'non rilevata' }
        if ([string]::IsNullOrWhiteSpace($provider)) { $provider = 'non rilevato' }
        Write-Log ("Pacchetto trovato: INF silabser.inf | Pubblicato come: {0} | Versione: {1} | Provider: {2}" -f $published, $version, $provider) 'WARN'
    }
}

function Test-NetworkAndDownload {
    param([Parameter(Mandatory = $true)][string]$Destination)

    Write-Section '3/8 - Connessione e download del pacchetto ufficiale'
    Write-Log 'URL sorgente:' 'INFO'
    Write-Log $script:DownloadUrl 'DEBUG'
    Write-Log 'Verifico la disponibilita'' della connessione HTTPS verso Silicon Labs...' 'INFO'

    try {
        # Windows PowerShell 5.1: abilita TLS 1.2 per i server HTTPS moderni.
        [Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12
        [Net.ServicePointManager]::Expect100Continue = $false

        Invoke-WebRequest -Uri $script:DownloadUrl -OutFile $Destination -UseBasicParsing -TimeoutSec 120 -MaximumRedirection 5 -Headers @{
            'User-Agent' = 'Silabs-CP210x-Driver-Installer/1.0'
            'Accept'     = 'application/zip,application/octet-stream,*/*'
        } -ErrorAction Stop
    }
    catch {
        $webException = $null
        $currentException = $_.Exception
        while ($null -ne $currentException) {
            if ($currentException -is [System.Net.WebException]) {
                $webException = $currentException
                break
            }
            $currentException = $currentException.InnerException
        }

        if ($null -ne $webException) {
            $status = [string]$webException.Status
            $httpCode = $null
            if ($null -ne $webException.Response) {
                try { $httpCode = [int]$webException.Response.StatusCode } catch { }
            }

            if ($status -in @('NameResolutionFailure', 'ProxyNameResolutionFailure', 'ConnectFailure', 'Timeout', 'ReceiveFailure', 'SendFailure', 'RequestCanceled')) {
                throw ("CONNESSIONE INTERNET NON DISPONIBILE o server irraggiungibile ({0}). Controlla rete, DNS, proxy e firewall. Dettaglio: {1}" -f $status, $webException.Message)
            }
            if ($status -eq 'TrustFailure' -or $status -eq 'SecureChannelFailure') {
                throw ("ERRORE TLS/CERTIFICATO durante la connessione HTTPS. Controlla data/ora di Windows, certificati e ispezione HTTPS aziendale. Dettaglio: {0}" -f $webException.Message)
            }
            if ($null -ne $httpCode) {
                throw ("Silicon Labs ha risposto con HTTP {0}. Il download non e' riuscito. Dettaglio: {1}" -f $httpCode, $webException.Message)
            }
            throw ("Download non riuscito ({0}). Dettaglio: {1}" -f $status, $webException.Message)
        }

        throw ("DOWNLOAD NON RIUSCITO. Verifica la connessione Internet e riprova. Dettaglio: {0}" -f $_.Exception.Message)
    }

    if (-not (Test-Path -LiteralPath $Destination -PathType Leaf)) {
        throw 'Download terminato senza creare il file ZIP.'
    }

    $downloadedFile = Get-Item -LiteralPath $Destination -ErrorAction Stop
    if ($downloadedFile.Length -lt 4096) {
        throw ("Il file scaricato e' troppo piccolo ({0} byte): potrebbe essere una pagina di errore anziche'' lo ZIP." -f $downloadedFile.Length)
    }

    $hash = (Get-FileHash -LiteralPath $Destination -Algorithm SHA256 -ErrorAction Stop).Hash
    Write-Log ("Download completato. Dimensione: {0:N0} byte" -f $downloadedFile.Length) 'OK'
    Write-Log ("SHA-256 archivio: {0}" -f $hash) 'DEBUG'
}

function Expand-AndValidatePackage {
    param(
        [Parameter(Mandatory = $true)][string]$ArchivePath,
        [Parameter(Mandatory = $true)][string]$ExtractPath
    )

    Write-Section '4/8 - Verifica ZIP ed estrazione'

    $stream = $null
    $zip = $null
    try {
        $stream = [IO.File]::OpenRead($ArchivePath)
        $byte1 = $stream.ReadByte()
        $byte2 = $stream.ReadByte()
        if ($byte1 -ne 0x50 -or $byte2 -ne 0x4B) {
            throw 'Il file scaricato non presenta la firma ZIP attesa (PK).'
        }
        $stream.Dispose()
        $stream = $null

        Add-Type -AssemblyName System.IO.Compression -ErrorAction Stop
        Add-Type -AssemblyName System.IO.Compression.FileSystem -ErrorAction Stop
        $zip = [IO.Compression.ZipFile]::OpenRead($ArchivePath)

        if ($zip.Entries.Count -eq 0) {
            throw 'L''archivio ZIP e'' vuoto.'
        }
        if ($zip.Entries.Count -gt 10000) {
            throw 'Archivio rifiutato: contiene un numero anomalo di elementi.'
        }

        $uncompressedBytes = [int64]0
        $rootFull = [IO.Path]::GetFullPath($ExtractPath).TrimEnd('\') + '\'
        foreach ($entry in $zip.Entries) {
            $entryName = [string]$entry.FullName
            if ([string]::IsNullOrWhiteSpace($entryName)) { continue }
            if ([IO.Path]::IsPathRooted($entryName) -or $entryName -match '^[A-Za-z]:' -or (($entryName -split '[\\/]') -contains '..')) {
                throw ("Archivio rifiutato: percorso non sicuro rilevato nello ZIP ({0})." -f $entryName)
            }

            $relativeName = $entryName -replace '/', '\'
            $candidate = [IO.Path]::GetFullPath((Join-Path $ExtractPath $relativeName))
            if (-not $candidate.StartsWith($rootFull, [StringComparison]::OrdinalIgnoreCase)) {
                throw ("Archivio rifiutato: elemento esterno alla cartella di estrazione ({0})." -f $entryName)
            }
            $uncompressedBytes += [int64]$entry.Length
            if ($uncompressedBytes -gt 250MB) {
                throw 'Archivio rifiutato: dimensione estratta superiore al limite di sicurezza di 250 MB.'
            }
        }

        Write-Log ("Archivio ZIP valido. Elementi: {0} | Dimensione estratta: {1:N0} byte" -f $zip.Entries.Count, $uncompressedBytes) 'OK'
        $zip.Dispose()
        $zip = $null

        try {
            Expand-Archive -LiteralPath $ArchivePath -DestinationPath $ExtractPath -Force -ErrorAction Stop
        }
        catch {
            throw ("ESTRAZIONE ZIP NON RIUSCITA. Dettaglio: {0}" -f $_.Exception.Message)
        }

        if (-not (Test-Path -LiteralPath $ExtractPath -PathType Container)) {
            throw 'La cartella di estrazione non e'' stata creata.'
        }
        Write-Log ("Estrazione completata in: {0}" -f $ExtractPath) 'OK'
    }
    finally {
        if ($null -ne $zip) { $zip.Dispose() }
        if ($null -ne $stream) { $stream.Dispose() }
    }

    Write-Section '5/8 - Ricerca e controllo di silabser.inf'
    $infFiles = @(Get-ChildItem -LiteralPath $ExtractPath -Filter 'silabser.inf' -Recurse -File -ErrorAction Stop)
    if ($infFiles.Count -eq 0) {
        throw 'Il file richiesto silabser.inf NON e'' presente nell''archivio estratto.'
    }

    # Preferisce l'INF nella cartella principale. Se non esiste, accetta una sola occorrenza.
    $topLevelInf = @($infFiles | Where-Object { $_.DirectoryName.TrimEnd('\') -ieq $ExtractPath.TrimEnd('\') })
    if ($topLevelInf.Count -eq 1) {
        $selectedInf = $topLevelInf[0]
    }
    elseif ($topLevelInf.Count -gt 1) {
        throw 'Trovati più file silabser.inf nella cartella principale: scelta ambigua.'
    }
    elseif ($infFiles.Count -eq 1) {
        $selectedInf = $infFiles[0]
    }
    else {
        throw ("Trovate {0} copie di silabser.inf in sottocartelle diverse e nessuna nella radice: scelta ambigua." -f $infFiles.Count)
    }

    $infText = Get-Content -LiteralPath $selectedInf.FullName -Raw -ErrorAction Stop
    if ([string]::IsNullOrWhiteSpace($infText)) {
        throw 'Il file silabser.inf e'' vuoto o illeggibile.'
    }

    $catalogNames = @()
    foreach ($match in [regex]::Matches($infText, '(?im)^\s*CatalogFile(?:\.[^=\r\n]+)?\s*=\s*"?([^";\r\n]+)')) {
        $name = $match.Groups[1].Value.Trim()
        if ($name) { $catalogNames += $name }
    }
    $catalogExists = $false
    foreach ($catalogName in ($catalogNames | Select-Object -Unique)) {
        $catalogPath = Join-Path $selectedInf.DirectoryName $catalogName
        if (Test-Path -LiteralPath $catalogPath -PathType Leaf) {
            Write-Log ("Catalog di firma individuato: {0}" -f $catalogName) 'OK'
            $catalogExists = $true
            break
        }
    }
    if (-not $catalogExists) {
        $catalogFiles = @(Get-ChildItem -LiteralPath $selectedInf.DirectoryName -Filter '*.cat' -File -ErrorAction SilentlyContinue)
        if ($catalogFiles.Count -gt 0) {
            Write-Log ("Catalog presente nella cartella: {0}" -f $catalogFiles[0].Name) 'WARN'
            $catalogExists = $true
        }
    }
    if (-not $catalogExists) {
        throw 'Catalog di firma .cat non trovato accanto a silabser.inf. Pacchetto incompleto o estrazione non valida.'
    }

    $driverVersion = 'non rilevata'
    $driverVerMatch = [regex]::Match($infText, '(?im)^\s*DriverVer\s*=\s*([^,\r\n]+)\s*,\s*([0-9.]+)')
    if ($driverVerMatch.Success) {
        $driverVersion = $driverVerMatch.Groups[2].Value.Trim()
    }

    Write-Log ("INF individuato: {0}" -f $selectedInf.FullName) 'OK'
    Write-Log ("Dimensione INF: {0:N0} byte" -f $selectedInf.Length) 'INFO'
    Write-Log ("Versione indicata nell'INF: {0}" -f $driverVersion) 'INFO'

    return [pscustomobject]@{
        InfPath       = $selectedInf.FullName
        DriverVersion = $driverVersion
    }
}

function Install-DriverPackage {
    param([Parameter(Mandatory = $true)][string]$InfPath)

    Write-Section '6/8 - Installazione tramite Windows PnPUtil'
    Write-Log 'Comando previsto: pnputil /add-driver "silabser.inf" /install' 'INFO'
    Write-Log 'Windows verificherà la firma del pacchetto durante l''aggiunta al Driver Store.' 'INFO'
    Write-Log 'Avvio installazione: non chiudere questa finestra...' 'WARN'

    $pnpOutput = @(& $script:PnPUtilPath /add-driver $InfPath /install 2>&1)
    $pnpExitCode = $LASTEXITCODE
    foreach ($line in $pnpOutput) {
        $text = [string]$line
        if (-not [string]::IsNullOrWhiteSpace($text)) {
            Write-Log ("PnPUtil: {0}" -f $text.Trim()) 'INFO'
        }
    }

    if ($pnpExitCode -ne 0) {
        throw ("PNPUTIL HA SEGNALATO UN ERRORE. Codice di uscita: {0}. Controlla firma del driver, compatibilità, log e permessi." -f $pnpExitCode)
    }
    Write-Log 'PnPUtil ha terminato senza errori (exit code 0).' 'OK'

    if (($pnpOutput -join ' ') -match '(?i)reboot|restart|riavv') {
        Write-Log 'L''output di Windows segnala che potrebbe essere necessario un riavvio.' 'WARN'
    }
}

function Test-Verify-Installation {
    Write-Section '7/8 - Verifica nel Driver Store e ricerca del dispositivo'

    $installed = @(Get-InstalledSiLabsDriver)
    if ($installed.Count -eq 0) {
        throw 'PnPUtil ha terminato, ma non riesco a trovare silabser.inf nel Driver Store. Installazione non verificata.'
    }

    Show-ExistingDriver -Drivers $installed
    Write-Log 'Verifica del pacchetto nel Driver Store: SUPERATA.' 'OK'

    $foundDevice = $false
    try {
        if (Get-Command Get-PnpDevice -ErrorAction SilentlyContinue) {
            $devices = @(Get-PnpDevice -PresentOnly -ErrorAction Stop | Where-Object {
                ([string]$_.FriendlyName -match '(?i)CP210|Silicon Labs') -or
                ([string]$_.InstanceId -match '(?i)VID_10C4')
            })
            if ($devices.Count -gt 0) {
                $foundDevice = $true
                foreach ($device in $devices) {
                    Write-Log ("Dispositivo rilevato: {0} | Stato: {1} | ID: {2}" -f $device.FriendlyName, $device.Status, $device.InstanceId) 'OK'
                }
            }
        }
    }
    catch {
        Write-Log ("Non e' stato possibile interrogare l'elenco PnP dei dispositivi: {0}" -f $_.Exception.Message) 'WARN'
    }

    if (-not $foundDevice) {
        Write-Log 'Nessun CP210x collegato/rilevato in questo momento.' 'WARN'
        Write-Log 'Il pacchetto e'' comunque nel Driver Store: Windows potra'' associarlo quando collegherai il dispositivo.' 'INFO'
    }
}

function Show-FinalSummary {
    Write-Section '8/8 - Riepilogo finale'

    switch ($script:Status) {
        'SUCCESSO' {
            Write-Log 'INSTALLAZIONE COMPLETATA CON SUCCESSO.' 'OK'
            Write-Host ''
            Write-Host '  [OK] Il driver Silicon Labs CP210x e'' stato aggiunto al Driver Store.' -ForegroundColor Green
            Write-Host '  [OK] Windows ha completato il comando di installazione.' -ForegroundColor Green
        }
        'ELEVATIONE COMPLETATA' {
            Write-Log 'La procedura e'' stata eseguita nella sessione PowerShell elevata.' 'OK'
            Write-Host ''
            Write-Host '  [OK] Sessione elevata completata. Il risultato dettagliato e'' stato mostrato nella finestra UAC.' -ForegroundColor Green
        }
        'GIA PRESENTE' {
            Write-Log 'OPERAZIONE NON NECESSARIA: il driver silabser.inf risulta gia'' presente.' 'WARN'
            Write-Host ''
            Write-Host '  [INFO] Nessuna modifica effettuata. Usa -Force per riprovare il download e l''aggiunta.' -ForegroundColor Yellow
        }
        default {
            Write-Log 'INSTALLAZIONE NON COMPLETATA.' 'ERROR'
            if ($script:FailureMessage) {
                Write-Log $script:FailureMessage 'ERROR'
            }
            Write-Host ''
            Write-Host '  [ERRORE] Il driver non e'' stato installato correttamente.' -ForegroundColor Red
            if ($script:WorkRoot -and (Test-Path -LiteralPath $script:WorkRoot)) {
                Write-Host ("  [INFO] I file scaricati/estratti sono stati conservati qui: {0}" -f $script:WorkRoot) -ForegroundColor Yellow
            }
        }
    }

    if ($script:LogFile) {
        Write-Host ''
        Write-Host ("  LOG: {0}" -f $script:LogFile) -ForegroundColor Gray
    }
    Write-Host ''
}

# ------------------------------ AVVIO ---------------------------------------
Write-Banner

try {
    $continue = Initialize-Environment
    if (-not $continue) {
        # La sessione elevata e' stata avviata e completata in un'altra finestra.
        $script:Status = 'ELEVATIONE COMPLETATA'
    }
    else {
        Write-Section '2/8 - Controllo driver gia'' installato'
        $existingDrivers = @(Get-InstalledSiLabsDriver)
        if ($existingDrivers.Count -gt 0) {
            Show-ExistingDriver -Drivers $existingDrivers
            if (-not $Force) {
                Write-Log 'Il pacchetto silabser.inf risulta gia'' presente nel Driver Store.' 'WARN'
                Write-Log 'Per evitare una reinstallazione non necessaria interrompo qui la procedura.' 'WARN'
                Write-Log 'Per forzare un nuovo download e tentare una nuova associazione, avvia lo script con -Force.' 'INFO'
                $script:Status = 'GIA PRESENTE'
            }
            else {
                Write-Log 'Parametro -Force attivo: procedo nonostante il driver gia'' presente.' 'WARN'
            }
        }
        else {
            Write-Log 'Non e'' stata trovata alcuna copia installata di silabser.inf.' 'OK'
        }

        if ($script:Status -ne 'GIA PRESENTE') {
            $script:WorkRoot = Join-Path $env:TEMP ('Silabs_CP210x_{0}_{1}' -f (Get-Date -Format 'yyyyMMdd_HHmmss'), ([guid]::NewGuid().ToString('N').Substring(0, 6)))
            $downloadPath = Join-Path $script:WorkRoot 'CP210x_Universal_Windows_Driver.zip'
            $extractPath = Join-Path $script:WorkRoot 'Extracted'
            New-Item -Path $extractPath -ItemType Directory -Force -ErrorAction Stop | Out-Null
            Write-Log ("Area di lavoro temporanea: {0}" -f $script:WorkRoot) 'DEBUG'

            Test-NetworkAndDownload -Destination $downloadPath
            $package = Expand-AndValidatePackage -ArchivePath $downloadPath -ExtractPath $extractPath
            Install-DriverPackage -InfPath $package.InfPath
            Test-Verify-Installation

            $script:Status = 'SUCCESSO'
        }
    }
}
catch {
    $script:Status = 'ERRORE'
    $script:FailureMessage = $_.Exception.Message
    Write-Log ("ERRORE: {0}" -f $script:FailureMessage) 'ERROR'
    if ($_.ScriptStackTrace) {
        Write-Log ("Dettagli tecnici: {0}" -f $_.ScriptStackTrace) 'DEBUG'
    }
}
finally {
    if ($script:Status -eq 'SUCCESSO' -and $script:WorkRoot -and (Test-Path -LiteralPath $script:WorkRoot)) {
        try {
            Remove-Item -LiteralPath $script:WorkRoot -Recurse -Force -ErrorAction Stop
            Write-Log 'File temporanei rimossi dopo l''installazione.' 'OK'
        }
        catch {
            Write-Log ("Installazione completata, ma non sono riuscito a rimuovere i file temporanei: {0}" -f $_.Exception.Message) 'WARN'
        }
    }

    Show-FinalSummary
    if ($script:PauseAtEnd) {
        Write-Host 'Premi INVIO per chiudere questa finestra...' -ForegroundColor Gray
        try { [void](Read-Host) } catch { }
    }
}

if ($script:Status -eq 'SUCCESSO' -or $script:Status -eq 'GIA PRESENTE' -or $script:Status -eq 'ELEVATIONE COMPLETATA') {
    exit 0
}
exit 1