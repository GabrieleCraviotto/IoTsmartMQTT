#pragma once

// PAGINA HTML (dashboard di monitoraggio)
// Qui dentro si modifica solo l'interfaccia web: HTML, CSS e JavaScript.
//
// Endpoint che il firmware deve fornire:
//   GET /stato    -> JSON con gli stati ricevuti via MQTT, ad esempio:
//                    [{"componente":"led","id":"1","dato":"color","valore":"#FF0000","eta":3}]
//                    "eta" = secondi dall'ultimo aggiornamento (facoltativo)
//   GET /refresh?componente=led&id=1&dato=color
//                 -> il firmware pubblica la richiesta sul topic <componente>/<id>/state/<dato>
const char paginaHTML[] PROGMEM = R"rawliteral(
<!DOCTYPE html>
<html lang="it">
<head>
<meta charset="UTF-8">
<meta name="viewport" content="width=device-width, initial-scale=1.0">
<title>ESP32 - Monitoraggio</title>

<style>
    body {
        font-family: Arial, sans-serif;
        background: #101827;
        color: white;
        text-align: center;
        margin: 0;
        padding: 25px;
    }

    .container {
        max-width: 800px;
        margin: 30px auto;
        background: #1e293b;
        padding: 25px;
        border-radius: 20px;
    }

    h1 { margin-bottom: 8px; }

    .subtitle {
        color: #94a3b8;
        margin-bottom: 25px;
    }

    .tabella {
        overflow-x: auto;
    }

    table {
        width: 100%;
        border-collapse: collapse;
        text-align: left;
    }

    th {
        color: #94a3b8;
        font-weight: normal;
        padding: 10px 12px;
    }

    td {
        background: #334155;
        padding: 12px;
        border-top: 4px solid #1e293b;
        word-break: break-word;
    }

    td:first-child { border-radius: 10px 0 0 10px; }
    td:last-child  { border-radius: 0 10px 10px 0; }

    .pallino {
        display: inline-block;
        width: 14px;
        height: 14px;
        border-radius: 50%;
        margin-right: 8px;
        vertical-align: middle;
    }

    .online  { color: #22c55e; font-weight: bold; }
    .offline { color: #ef4444; font-weight: bold; }

    button {
        background: #3b82f6;
        color: white;
        border: none;
        border-radius: 8px;
        padding: 8px 14px;
        cursor: pointer;
    }

    button:disabled {
        background: #64748b;
        cursor: default;
    }

    .messaggio {
        color: #94a3b8;
        margin: 20px 0;
    }

    .footer {
        color: #94a3b8;
        font-size: 13px;
        margin-top: 25px;
    }
</style>
</head>

<body>

<div class="container">

    <h1>ESP32 MQTT</h1>
    <div class="subtitle">Stato dei componenti in tempo reale</div>

    <div class="tabella">
        <table>
            <thead>
                <tr>
                    <th>Componente</th>
                    <th>ID</th>
                    <th>Dato</th>
                    <th>Valore</th>
                    <th>Aggiornato</th>
                    <th>Azione</th>
                </tr>
            </thead>
            <tbody id="corpo"></tbody>
        </table>
    </div>

    <div id="vuoto" class="messaggio">Nessun dato ricevuto dal broker.</div>

    <div class="footer">
        <span id="connessione">Connessione in corso...</span><br>
        Aggiornamento automatico ogni secondo<br>
        Broker MQTT: 192.168.4.1:1883
    </div>

</div>

<script>

// Una riga della tabella per ogni stato: chiave "componente/id/dato".
// Le righe esistenti vengono aggiornate sul posto, non ricreate,
// cosi' il click sul tasto non va perso durante l'aggiornamento.
const righe = {};

function chiave(e) {
    return e.componente + '/' + e.id + '/' + e.dato;
}

function creaRiga(e) {
    const tr = document.createElement('tr');
    const celle = {};

    for (const nome of ['componente', 'id', 'dato', 'valore', 'eta']) {
        celle[nome] = document.createElement('td');
        tr.appendChild(celle[nome]);
    }

    const tdAzione = document.createElement('td');
    const bottone = document.createElement('button');
    bottone.textContent = 'Aggiorna';
    bottone.addEventListener('click', () => richiediAggiornamento(e, bottone));
    tdAzione.appendChild(bottone);
    tr.appendChild(tdAzione);

    document.getElementById('corpo').appendChild(tr);
    return { tr: tr, celle: celle };
}

// Il valore arriva da MQTT e puo' contenere qualsiasi testo:
// si usa sempre textContent, mai innerHTML.
function mostraValore(cella, e) {
    const valore = String(e.valore);
    cella.textContent = '';

    if (/^#[0-9a-fA-F]{6}$/.test(valore)) {
        const pallino = document.createElement('span');
        pallino.className = 'pallino';
        pallino.style.background = valore;
        cella.appendChild(pallino);
    }

    const testo = document.createElement('span');
    testo.textContent = valore;

    if (e.dato === 'status') {
        const online = ['online', '1', 'connesso'].includes(valore.toLowerCase());
        testo.className = online ? 'online' : 'offline';
    }

    cella.appendChild(testo);
}

function aggiornaRiga(riga, e) {
    riga.celle.componente.textContent = e.componente;
    riga.celle.id.textContent = e.id;
    riga.celle.dato.textContent = e.dato;
    mostraValore(riga.celle.valore, e);
    riga.celle.eta.textContent = (e.eta === undefined) ? '-' : e.eta + ' s fa';
}

function segnalaConnessione(ok) {
    const testo = document.getElementById('connessione');
    testo.textContent = ok ? 'Connesso' : 'Connessione persa, nuovo tentativo...';
    testo.className = ok ? 'online' : 'offline';
}

async function aggiornaStato() {
    try {
        const risposta = await fetch('/stato');
        if (!risposta.ok) throw new Error('Risposta non valida');
        const lista = await risposta.json();
        const viste = new Set();

        for (const e of lista) {
            const k = chiave(e);
            viste.add(k);
            if (!righe[k]) righe[k] = creaRiga(e);
            aggiornaRiga(righe[k], e);
        }

        for (const k in righe) {
            if (!viste.has(k)) {
                righe[k].tr.remove();
                delete righe[k];
            }
        }

        document.getElementById('vuoto').style.display = lista.length ? 'none' : 'block';
        segnalaConnessione(true);
    } catch (errore) {
        segnalaConnessione(false);
    }
}

async function richiediAggiornamento(e, bottone) {
    bottone.disabled = true;

    try {
        await fetch('/refresh'
            + '?componente=' + encodeURIComponent(e.componente)
            + '&id=' + encodeURIComponent(e.id)
            + '&dato=' + encodeURIComponent(e.dato));
    } catch (errore) {
        console.log('Richiesta di aggiornamento non inviata');
    }

    setTimeout(() => {
        bottone.disabled = false;
        aggiornaStato();
    }, 1000);
}

async function ciclo() {
    await aggiornaStato();
    setTimeout(ciclo, 1000);
}

ciclo();

</script>

</body>
</html>
)rawliteral";
