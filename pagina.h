#pragma once

// PAGINA HTML (dashboard di monitoraggio)
// Qui dentro si modifica solo l'interfaccia web: HTML, CSS e JavaScript.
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
  max-width: 450px;
  margin: 30px auto;
  background: #1e293b;
  padding: 25px;
  border-radius: 20px;
}

h1 { margin-bottom: 8px; }

.subtitle {
  color: #94a3b8;
  margin-bottom: 30px;
}

.led {
  display: flex;
  align-items: center;
  justify-content: space-between;
  background: #334155;
  padding: 18px;
  margin: 15px 0;
  border-radius: 12px;
}

.indicatore {
  width: 22px;
  height: 22px;
  border-radius: 50%;
  background: #64748b;
}

.rosso.acceso {
  background: #ef4444;
  box-shadow: 0 0 18px #ef4444;
}

.verde.acceso {
  background: #22c55e;
  box-shadow: 0 0 18px #22c55e;
}

.blu.acceso {
  background: #3b82f6;
  box-shadow: 0 0 18px #3b82f6;
}

.giallo.acceso {
  background: #eab308;
  box-shadow: 0 0 18px #eab308;
}

.stato {
  font-weight: bold;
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
<div class="subtitle">Monitoraggio in tempo reale</div>

<div class="led">
  <span>LED ROSSO</span>
  <span id="rosso" class="indicatore rosso"></span>
  <span id="testoRosso" class="stato">SPENTO</span>
</div>

<div class="led">
  <span>LED VERDE</span>
  <span id="verde" class="indicatore verde"></span>
  <span id="testoVerde" class="stato">SPENTO</span>
</div>

<div class="led">
  <span>LED BLU</span>
  <span id="blu" class="indicatore blu"></span>
  <span id="testoBlu" class="stato">SPENTO</span>
</div>

<div class="led">
  <span>BUZZER</span>
  <span id="buzzer" class="indicatore giallo"></span>
  <span id="testoBuzzer" class="stato">SPENTO</span>
</div>

<div class="footer">
Aggiornamento automatico ogni secondo<br>
Broker MQTT: 192.168.4.1:1883<br>
Topic LED: led<br>
Topic BUZZER: buzzer
</div>

</div>

<script>

async function aggiornaStato() {

  try {

    const risposta = await fetch('/stato');
    const dati = await risposta.json();

    aggiornaLED('rosso', dati.rosso);
    aggiornaLED('verde', dati.verde);
    aggiornaLED('blu', dati.blu);
    aggiornaLED('buzzer', dati.buzzer);

  } catch (errore) {
    console.log("Connessione in aggiornamento...");
  }

}

function aggiornaLED(colore, acceso) {

  const indicatore = document.getElementById(colore);

  const testo = document.getElementById(
    'testo' + colore.charAt(0).toUpperCase() + colore.slice(1)
  );

  if (acceso) {
    indicatore.classList.add('acceso');
    testo.textContent = 'ACCESO';
    testo.style.color = '#22c55e';
  } else {
    indicatore.classList.remove('acceso');
    testo.textContent = 'SPENTO';
    testo.style.color = '#94a3b8';
  }

}

aggiornaStato();
setInterval(aggiornaStato, 1000);

</script>

</body>
</html>
)rawliteral";
