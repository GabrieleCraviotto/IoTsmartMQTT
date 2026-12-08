#requires -Version 5.1
<#
.SYNOPSIS
    Menu interattivo per compilare, caricare e monitorare sketch ESP32 tramite Arduino CLI.

.DESCRIPTION
    Esegue i comandi Arduino CLI per il target esp32:esp32:esp32.
    Le operazioni disponibili sono: compilazione, upload, compilazione + upload,
    monitor seriale e installazione/aggiornamento del core ESP32.

.NOTES
    Compatibile con Windows PowerShell 5.1 e PowerShell 7+.
    Richiede arduino-cli installato e disponibile nel PATH.
#>

Set-StrictMode -Version 2.0

$script:AppName = 'Arduino ESP32 Manager'
$script:Fqbn = 'esp32:esp32:esp32'
$script:ArduinoCliExecutable = 'arduino-cli'
$script:LogFile = $null
$script:LastCommandSucceeded = $false

function Write-Rule {
    param([ConsoleColor]$Color = [ConsoleColor]::DarkGray)
    Write-Host ('-' * 78) -ForegroundColor $Color
}

function Write-Header {
    Clear-Host
    Write-Host ''
    Write-Host '  ___         _       _              _____ ____  ____ ___ ____  ' -ForegroundColor Cyan
    Write-Host ' / _ \ _ __ __| |_   _(_)_ __   ___  | ____/ ___||  _ \_ _|___ \ ' -ForegroundColor Cyan
    Write-Host '| | | | ''__/ _` | | | | | ''_ \ / _ \ |  _| \___ \| |_) | |  __) |' -ForegroundColor Cyan
    Write-Host '| |_| | | | (_| | |_| | | | | |  __/ | |___ ___) |  __/| | / __/ ' -ForegroundColor Cyan
    Write-Host ' \___/|_|  \__,_|\__,_|_|_| |_|\___| |_____|____/|_|  |___|_____|' -ForegroundColor Cyan
    Write-Host ''
    Write-Host ('  {0}' -f $script:AppName) -ForegroundColor White
    Write-Host '  Utility interattiva per Arduino CLI + ESP32' -ForegroundColor Gray
    Write-Host ('  Scheda / FQBN: {0}' -f $script:Fqbn) -ForegroundColor Gray
    Write-Host ('  Data/ora:      {0}' -f (Get-Date -Format 'dd/MM/yyyy HH:mm:ss')) -ForegroundColor Gray
    Write-Rule -Color DarkCyan
}

function Write-Section {
    param([Parameter(Mandatory)][string]$Title)
    Write-Host ''
    Write-Rule -Color DarkCyan
    Write-Host ('  {0}' -f $Title) -ForegroundColor Cyan
    Write-Rule -Color DarkCyan
}

function Write-Info {
    param([string]$Message)
    Write-Host ('[INFO]  {0}' -f $Message) -ForegroundColor Gray
}

function Write-Success {
    param([string]$Message)
    Write-Host ('[OK]    {0}' -f $Message) -ForegroundColor Green
}

function Write-WarningMessage {
    param([string]$Message)
    Write-Host ('[ATTENZIONE] {0}' -f $Message) -ForegroundColor Yellow
}

function Write-ErrorMessage {
    param([string]$Message)
    Write-Host ('[ERRORE] {0}' -f $Message) -ForegroundColor Red
}

function Start-SessionLog {
    try {
        $logDirectory = Join-Path $env:LOCALAPPDATA 'ArduinoESP32Manager\Logs'
        if (-not (Test-Path -LiteralPath $logDirectory -PathType Container)) {
            New-Item -Path $logDirectory -ItemType Directory -Force -ErrorAction Stop | Out-Null
        }

        $timestamp = Get-Date -Format 'yyyyMMdd-HHmmss'
        $script:LogFile = Join-Path $logDirectory ("ArduinoESP32Manager-{0}.log" -f $timestamp)
        Start-Transcript -Path $script:LogFile -Force -ErrorAction Stop | Out-Null
        Write-Info ("Log della sessione: {0}" -f $script:LogFile)
    }
    catch {
        $script:LogFile = $null
        Write-WarningMessage 'Non è stato possibile avviare il file di log. Il programma continuerà normalmente.'
        Write-Host ('  Dettaglio: {0}' -f $_.Exception.Message) -ForegroundColor DarkYellow
    }
}

function Stop-SessionLog {
    if ($script:LogFile) {
        try {
            Stop-Transcript | Out-Null
        }
        catch {
            # La chiusura del log non deve impedire l'uscita dal programma.
        }
    }
}

function Show-Menu {
    Write-Header
    Write-Host '  SCEGLI L''OPERAZIONE' -ForegroundColor White
    Write-Host ''
    Write-Host '  [1]  Compila sketch' -ForegroundColor Yellow
    Write-Host '       Arduino CLI compile -> cartella build' -ForegroundColor DarkGray
    Write-Host ''
    Write-Host '  [2]  Carica su ESP32' -ForegroundColor Yellow
    Write-Host '       Arduino CLI upload -> porta COM selezionata' -ForegroundColor DarkGray
    Write-Host ''
    Write-Host '  [3]  Compila e carica' -ForegroundColor Yellow
    Write-Host '       Compilazione; upload solo se la compilazione riesce' -ForegroundColor DarkGray
    Write-Host ''
    Write-Host '  [4]  Apri monitor seriale' -ForegroundColor Yellow
    Write-Host '       Monitor seriale con baudrate personalizzabile' -ForegroundColor DarkGray
    Write-Host ''
    Write-Host '  [5]  Installa / aggiorna supporto ESP32' -ForegroundColor Yellow
    Write-Host '       Aggiorna indice e installa il core esp32:esp32' -ForegroundColor DarkGray
    Write-Host ''
    Write-Host '  [6]  Esci' -ForegroundColor Yellow
    Write-Host ''
    Write-Rule
}

function Test-ArduinoCli {
    # Verifica richiesta: eseguita dopo la selezione dell'operazione, non all'avvio.
    $command = Get-Command "arduino-cli" -ErrorAction SilentlyContinue

    if ($null -eq $command) {
        Write-ErrorMessage 'arduino-cli non è stato trovato nel PATH.'
        Write-Host ''
        Write-Host '  Il comando richiesto è:' -ForegroundColor White
        Write-Host '    Get-Command "arduino-cli"' -ForegroundColor Cyan
        Write-Host ''
        Write-Host '  Controlla che Arduino CLI sia installato e che la cartella contenente' -ForegroundColor Gray
        Write-Host '  arduino-cli.exe sia stata aggiunta alla variabile di ambiente PATH.' -ForegroundColor Gray
        Write-Host '  Dopo aver modificato il PATH, apri una nuova finestra PowerShell.' -ForegroundColor Gray
        return $false
    }

    if ($command.Source) {
        $script:ArduinoCliExecutable = $command.Source
    }
    elseif ($command.Path) {
        $script:ArduinoCliExecutable = $command.Path
    }
    else {
        $script:ArduinoCliExecutable = 'arduino-cli'
    }

    Write-Success ("Arduino CLI trovato: {0}" -f $script:ArduinoCliExecutable)
    return $true
}

function Format-CommandLine {
    param([Parameter(Mandatory)][string[]]$Arguments)

    $formattedArguments = foreach ($argument in $Arguments) {
        $value = [string]$argument
        if ($value -match '[\s"]') {
            '"' + $value.Replace('"', '\"') + '"'
        }
        else {
            $value
        }
    }

    return ('arduino-cli ' + ($formattedArguments -join ' '))
}

function Invoke-ArduinoCli {
    param(
        [Parameter(Mandatory)][string]$StepName,
        [Parameter(Mandatory)][string[]]$Arguments
    )

    Write-Section $StepName
    Write-Info 'Comando in esecuzione:'
    Write-Host ('  {0}' -f (Format-CommandLine -Arguments $Arguments)) -ForegroundColor Cyan
    Write-Info 'Output di Arduino CLI:'
    Write-Host ''

    $script:LastCommandSucceeded = $false
    $stopwatch = [System.Diagnostics.Stopwatch]::StartNew()
    $exitCode = 0

    try {
        # Nessuna pipeline/redirezione: l'output è mostrato durante l'esecuzione
        # e il monitor seriale mantiene l'interazione diretta con la console.
        $global:LASTEXITCODE = 0
        & $script:ArduinoCliExecutable @Arguments
        $exitCode = $LASTEXITCODE
    }
    catch {
        $stopwatch.Stop()
        Write-ErrorMessage 'PowerShell ha intercettato un errore durante l''avvio del comando.'
        Write-Host ('  Messaggio: {0}' -f $_.Exception.Message) -ForegroundColor Red
        if ($_.InvocationInfo -and $_.InvocationInfo.PositionMessage) {
            Write-Host ('  Posizione: {0}' -f $_.InvocationInfo.PositionMessage) -ForegroundColor DarkRed
        }
        Write-Host ('  Durata:   {0}' -f $stopwatch.Elapsed.ToString()) -ForegroundColor Gray
        return
    }

    $stopwatch.Stop()
    Write-Host ''
    Write-Info ('Codice di uscita: {0}' -f $exitCode)
    Write-Info ('Durata comando:  {0}' -f $stopwatch.Elapsed.ToString())

    if ($exitCode -eq 0) {
        Write-Success ("{0}: operazione completata correttamente." -f $StepName)
        $script:LastCommandSucceeded = $true
        return
    }

    # Ctrl+C durante il monitor seriale è un'uscita volontaria, non un errore.
    # Il flag viene impostato dal gestore .NET, eseguito su un thread separato.
    $monitorHandlerType = 'ArduinoEsp32ManagerConsoleHandler' -as [type]
    $monitorInterrupted = $false
    if ($null -ne $monitorHandlerType) {
        $interruptField = $monitorHandlerType.GetField('CtrlCPressed')
        if ($null -ne $interruptField) {
            $monitorInterrupted = [bool]$interruptField.GetValue($null)
        }
    }
    if ($monitorInterrupted) {
        Write-Info 'Interruzione del monitor seriale richiesta dall''utente (CTRL+C).'
        $script:LastCommandSucceeded = $true
        return
    }

    Write-ErrorMessage ("{0}: Arduino CLI ha restituito il codice {1}." -f $StepName, $exitCode)
    Write-Host '  I dettagli dell''errore sono riportati nell''output qui sopra.' -ForegroundColor Red
    Write-Host '  Controlla anche il log della sessione, se è stato creato.' -ForegroundColor Gray
    $script:LastCommandSucceeded = $false
    return
}

function Read-ProjectDirectory {
    while ($true) {
        Write-Host ''
        Write-Info 'Indica la cartella principale dello sketch Arduino.'
        Write-Host '  Esempio: C:\Progetti\MioControllore' -ForegroundColor DarkGray
        $rawPath = Read-Host '  Percorso (INVIO per annullare)'

        if ([string]::IsNullOrWhiteSpace($rawPath)) {
            Write-WarningMessage 'Operazione annullata dall''utente.'
            return $null
        }

        $cleanPath = $rawPath.Trim().Trim([char[]]@('"', "'"))
        try {
            $resolved = Resolve-Path -LiteralPath $cleanPath -ErrorAction Stop
            if ($resolved.Provider.Name -ne 'FileSystem' -or -not (Test-Path -LiteralPath $resolved.ProviderPath -PathType Container)) {
                Write-ErrorMessage 'Il percorso indicato non è una cartella valida del file system.'
                continue
            }

            $projectDirectory = (Get-Item -LiteralPath $resolved.ProviderPath -ErrorAction Stop).FullName
            Write-Success ("Cartella progetto: {0}" -f $projectDirectory)

            $expectedIno = Join-Path $projectDirectory ((Split-Path -Path $projectDirectory -Leaf) + '.ino')
            if (-not (Test-Path -LiteralPath $expectedIno -PathType Leaf)) {
                Write-WarningMessage 'Non trovo un file .ino con lo stesso nome della cartella. Arduino CLI potrebbe segnalare un errore di struttura dello sketch.'
            }

            return $projectDirectory
        }
        catch {
            Write-ErrorMessage ("Cartella non accessibile o inesistente: {0}" -f $_.Exception.Message)
            Write-Host '  Riprova con un percorso valido oppure premi INVIO per annullare.' -ForegroundColor Gray
        }
    }
}

function Read-ComPort {
    while ($true) {
        $rawPort = Read-Host '  Porta seriale (es. COM3; INVIO per annullare)'
        if ([string]::IsNullOrWhiteSpace($rawPort)) {
            Write-WarningMessage 'Operazione annullata dall''utente.'
            return $null
        }

        $port = $rawPort.Trim().ToUpperInvariant()
        if ($port -match '^COM[0-9]+$') {
            try {
                $availablePorts = [System.IO.Ports.SerialPort]::GetPortNames()
                if ($availablePorts -notcontains $port) {
                    Write-WarningMessage ("{0} non compare tra le porte seriali attualmente rilevate. Puoi comunque tentare l'operazione." -f $port)
                    $continueAnyway = Read-Host '  Vuoi continuare comunque? [s/N]'
                    if ($continueAnyway -notmatch '^(?i:s|si|sì)$') {
                        continue
                    }
                }
            }
            catch {
                Write-WarningMessage 'Non è stato possibile elencare le porte seriali. Procedo con la porta indicata.'
            }

            Write-Success ("Porta selezionata: {0}" -f $port)
            return $port
        }

        Write-ErrorMessage 'Formato non valido. Inserisci una porta Windows nel formato COM seguito da un numero, ad esempio COM3.'
    }
}

function Read-BaudRate {
    while ($true) {
        $rawBaud = Read-Host '  Baudrate [default 115200] (INVIO per usare il default)'
        if ([string]::IsNullOrWhiteSpace($rawBaud)) {
            Write-Success 'Baudrate selezionato: 115200'
            return '115200'
        }

        $baud = 0
        if ([int]::TryParse($rawBaud.Trim(), [ref]$baud) -and $baud -gt 0 -and $baud -le 4000000) {
            Write-Success ("Baudrate selezionato: {0}" -f $baud)
            return [string]$baud
        }

        Write-ErrorMessage 'Baudrate non valido. Inserisci un numero intero compreso tra 1 e 4000000.'
    }
}

function Invoke-Compile {
    param([Parameter(Mandatory)][string]$ProjectDirectory)

    $buildDirectory = Join-Path $ProjectDirectory 'build'
    try {
        if (-not (Test-Path -LiteralPath $buildDirectory -PathType Container)) {
            New-Item -Path $buildDirectory -ItemType Directory -Force -ErrorAction Stop | Out-Null
            Write-Info ("Creata la cartella di output: {0}" -f $buildDirectory)
        }
        else {
            Write-Info ("La cartella di output esiste già: {0}" -f $buildDirectory)
        }
    }
    catch {
        Write-ErrorMessage ("Impossibile creare o accedere alla cartella build: {0}" -f $_.Exception.Message)
        $script:LastCommandSucceeded = $false
        return
    }

    $arguments = @(
        'compile',
        '--fqbn', $script:Fqbn,
        '--output-dir', $buildDirectory,
        $ProjectDirectory
    )

    Invoke-ArduinoCli -StepName 'COMPILAZIONE DELLO SKETCH' -Arguments $arguments
}

function Invoke-Upload {
    param(
        [Parameter(Mandatory)][string]$ProjectDirectory,
        [Parameter(Mandatory)][string]$ComPort
    )

    $buildDirectory = Join-Path $ProjectDirectory 'build'
    if (-not (Test-Path -LiteralPath $buildDirectory -PathType Container)) {
        Write-ErrorMessage ("La cartella build non esiste: {0}" -f $buildDirectory)
        Write-Host '  Esegui prima l''opzione 1 (Compila) oppure l''opzione 3 (Compila e carica).' -ForegroundColor Gray
        $script:LastCommandSucceeded = $false
        return
    }

    $buildItems = @(Get-ChildItem -LiteralPath $buildDirectory -Force -ErrorAction SilentlyContinue)
    if ($buildItems.Count -eq 0) {
        Write-ErrorMessage 'La cartella build è vuota: non ci sono file compilati da caricare.'
        Write-Host '  Esegui prima una compilazione completata con successo.' -ForegroundColor Gray
        $script:LastCommandSucceeded = $false
        return
    }

    Write-Info ("Cartella dei file compilati: {0}" -f $buildDirectory)
    Write-Info ("Porta di destinazione:       {0}" -f $ComPort)

    $arguments = @(
        'upload',
        '-p', $ComPort,
        '--fqbn', $script:Fqbn,
        '--input-dir', $buildDirectory
    )

    Invoke-ArduinoCli -StepName 'UPLOAD SULLA SCHEDA ESP32' -Arguments $arguments
}

function Invoke-CompileAndUpload {
    param(
        [Parameter(Mandatory)][string]$ProjectDirectory,
        [Parameter(Mandatory)][string]$ComPort
    )

    Write-Section 'FASE 1 DI 2 - COMPILAZIONE'
    Invoke-Compile -ProjectDirectory $ProjectDirectory
    if (-not $script:LastCommandSucceeded) {
        Write-ErrorMessage 'Upload NON eseguito: la compilazione non è terminata correttamente.'
        return
    }

    Write-Section 'FASE 2 DI 2 - UPLOAD'
    Invoke-Upload -ProjectDirectory $ProjectDirectory -ComPort $ComPort
}

function Invoke-SerialMonitor {
    param(
        [Parameter(Mandatory)][string]$ComPort,
        [Parameter(Mandatory)][string]$BaudRate
    )

    Write-Info 'Il monitor seriale resterà attivo finché non lo interrompi.'
    Write-Info 'Per chiuderlo e tornare al menu principale, premi CTRL+C.'

    $arguments = @(
        'monitor',
        '-p', $ComPort,
        '-c', ("baudrate={0}" -f $BaudRate)
    )

    # L'evento CancelKeyPress viene eseguito da .NET su un thread del pool.
    # Un handler C# evita di eseguire codice PowerShell da quel thread e
    # permette di intercettare CTRL+C senza terminare lo script principale.
    try {
        if (-not ('ArduinoEsp32ManagerConsoleHandler' -as [type])) {
            Add-Type -TypeDefinition @'
using System;

public static class ArduinoEsp32ManagerConsoleHandler
{
    public static volatile bool CtrlCPressed;

    public static void Install()
    {
        Console.CancelKeyPress -= OnCancelKeyPress;
        Console.CancelKeyPress += OnCancelKeyPress;
    }

    public static void Uninstall()
    {
        Console.CancelKeyPress -= OnCancelKeyPress;
    }

    private static void OnCancelKeyPress(object sender, ConsoleCancelEventArgs args)
    {
        if (args.SpecialKey == ConsoleSpecialKey.ControlC)
        {
            CtrlCPressed = true;
            args.Cancel = true;
        }
    }
}
'@ -ErrorAction Stop | Out-Null
        }

        [ArduinoEsp32ManagerConsoleHandler]::CtrlCPressed = $false
        [ArduinoEsp32ManagerConsoleHandler]::Install()
        try {
            Invoke-ArduinoCli -StepName 'MONITOR SERIALE' -Arguments $arguments
        }
        finally {
            [ArduinoEsp32ManagerConsoleHandler]::Uninstall()
        }

        if ([ArduinoEsp32ManagerConsoleHandler]::CtrlCPressed) {
            Write-Host ''
            Write-Success 'Monitor seriale chiuso con CTRL+C. Ritorno al menu principale.'
        }
    }
    catch {
        try {
            if ('ArduinoEsp32ManagerConsoleHandler' -as [type]) {
                [ArduinoEsp32ManagerConsoleHandler]::Uninstall()
            }
        }
        catch { }
        Write-ErrorMessage 'Errore durante la gestione dell''interruzione del monitor seriale.'
        Write-Host ('  Dettaglio: {0}' -f $_.Exception.Message) -ForegroundColor Red
        $script:LastCommandSucceeded = $false
    }
}

function Invoke-Esp32CoreSetup {
    Write-Info 'Questa procedura aggiorna l''indice dei pacchetti e installa il core ESP32 ufficiale.'
    Write-Info 'È necessaria una connessione Internet; l''operazione può richiedere alcuni minuti.'

    Invoke-ArduinoCli -StepName 'AGGIORNAMENTO INDICE ARDUINO' -Arguments @('core', 'update-index')
    if (-not $script:LastCommandSucceeded) {
        Write-ErrorMessage 'Installazione interrotta: aggiornamento dell''indice non riuscito.'
        return
    }

    Invoke-ArduinoCli -StepName 'INSTALLAZIONE SUPPORTO ESP32' -Arguments @('core', 'install', 'esp32:esp32')
    if (-not $script:LastCommandSucceeded) {
        Write-ErrorMessage 'Installazione del core ESP32 non riuscita. Controlla i dettagli di Arduino CLI riportati sopra.'
        return
    }

    Write-Host ''
    Write-Info 'Il comando core upgrade esp32:esp32 è facoltativo ed è disponibile per aggiornare un core già installato.'
    $upgradeChoice = Read-Host '  Vuoi eseguire anche "arduino-cli core upgrade esp32:esp32"? [s/N]'
    if ($upgradeChoice -match '^(?i:s|si|sì)$') {
        Invoke-ArduinoCli -StepName 'AGGIORNAMENTO CORE ESP32' -Arguments @('core', 'upgrade', 'esp32:esp32')
        return
    }

    Write-Success 'Supporto ESP32 installato. Aggiornamento aggiuntivo non richiesto.'
    $script:LastCommandSucceeded = $true
    return
}

function Wait-ForUser {
    Write-Host ''
    [void](Read-Host 'Premi INVIO per tornare al menu principale')
}

# Avvio
Start-SessionLog
try {
    while ($true) {
        Show-Menu
        $choice = (Read-Host '  Seleziona un numero [1-6]').Trim()

        if ($choice -eq '6') {
            Write-Host ''
            Write-Success 'Chiusura di Arduino ESP32 Manager. A presto!'
            break
        }

        if ($choice -notin @('1', '2', '3', '4', '5')) {
            Write-ErrorMessage 'Scelta non valida. Inserisci un numero da 1 a 6.'
            Wait-ForUser
            continue
        }

        # Il controllo Get-Command viene eseguito dopo la scelta dell'utente,
        # come richiesto. L'opzione 6 esce senza richiedere Arduino CLI.
        if (-not (Test-ArduinoCli)) {
            Wait-ForUser
            continue
        }

        switch ($choice) {
            '1' {
                Write-Section 'PREPARAZIONE COMPILAZIONE'
                $projectDirectory = Read-ProjectDirectory
                if ($projectDirectory) {
                    Invoke-Compile -ProjectDirectory $projectDirectory
                }
            }
            '2' {
                Write-Section 'PREPARAZIONE UPLOAD'
                $projectDirectory = Read-ProjectDirectory
                if ($projectDirectory) {
                    $comPort = Read-ComPort
                    if ($comPort) {
                        Invoke-Upload -ProjectDirectory $projectDirectory -ComPort $comPort
                    }
                }
            }
            '3' {
                Write-Section 'PREPARAZIONE COMPILAZIONE + UPLOAD'
                $projectDirectory = Read-ProjectDirectory
                if ($projectDirectory) {
                    $comPort = Read-ComPort
                    if ($comPort) {
                        Invoke-CompileAndUpload -ProjectDirectory $projectDirectory -ComPort $comPort
                    }
                }
            }
            '4' {
                Write-Section 'PREPARAZIONE MONITOR SERIALE'
                $comPort = Read-ComPort
                if ($comPort) {
                    $baudRate = Read-BaudRate
                    if ($baudRate) {
                        Invoke-SerialMonitor -ComPort $comPort -BaudRate $baudRate
                    }
                }
            }
            '5' {
                Write-Section 'PREPARAZIONE SUPPORTO ESP32'
                Invoke-Esp32CoreSetup
            }
        }

        Wait-ForUser
    }
}
catch {
    Write-Host ''
    Write-ErrorMessage 'Si è verificato un errore non gestito dal programma.'
    Write-Host ('  Messaggio: {0}' -f $_.Exception.Message) -ForegroundColor Red
    if ($_.InvocationInfo -and $_.InvocationInfo.PositionMessage) {
        Write-Host ('  Posizione: {0}' -f $_.InvocationInfo.PositionMessage) -ForegroundColor DarkRed
    }
    if ($script:LogFile) {
        Write-Host ('  Log: {0}' -f $script:LogFile) -ForegroundColor Gray
    }
    [void](Read-Host 'Premi INVIO per chiudere')
}
finally {
    Stop-SessionLog
}