#include <WiFi.h>
#include <PicoMQTT.h>
#include <WebServer.h>

// PIN LED
const int ledRosso = 15;
const int ledVerde = 2;
const int ledBlu = 4;

// PIN BUZZER
const int pinBuzzer = 13;

// HOTSPOT INTERNET
const char* wifiSSID = "Gabriele Craviotto";
const char* wifiPassword = "12345678";

// RETE WIFI ESP32
const char* apSSID = "ESP32_MQTT";
const char* apPassword = "12345678";

// Broker MQTT
PicoMQTT::Server mqtt;

// Server Web
WebServer server(80);

// Stato LED
bool statoRosso = false;
bool statoVerde = false;
bool statoBlu = false;

// Stato buzzer
bool buzzerAttivo = false;
unsigned long fineBuzzer = 0;
unsigned long durataBuzzer = 0;


// PAGINA HTML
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


void setup() {

  Serial.begin(115200);

  // Configurazione LED
  pinMode(ledRosso, OUTPUT);
  pinMode(ledVerde, OUTPUT);
  pinMode(ledBlu, OUTPUT);

  // Configurazione buzzer
  pinMode(pinBuzzer, OUTPUT);
  noTone(pinBuzzer);

  digitalWrite(ledRosso, LOW);
  digitalWrite(ledVerde, LOW);
  digitalWrite(ledBlu, LOW);

  // Modalità Access Point + Station
  WiFi.mode(WIFI_AP_STA);

  // Connessione hotspot
  Serial.println();
  Serial.println("Connessione all'hotspot...");

  WiFi.begin(wifiSSID, wifiPassword);

  int tentativi = 0;

  while (WiFi.status() != WL_CONNECTED && tentativi < 40) {
    delay(500);
    Serial.print(".");
    tentativi++;
  }

  if (WiFi.status() == WL_CONNECTED) {

    Serial.println();
    Serial.println("Connesso a Internet!");

    Serial.print("IP DHCP: ");
    Serial.println(WiFi.localIP());

    Serial.print("Gateway: ");
    Serial.println(WiFi.gatewayIP());

  } else {

    Serial.println();
    Serial.println("Hotspot non raggiungibile!");

  }

  // Configurazione Access Point
  IPAddress apIP(192, 168, 4, 1);
  IPAddress gateway(192, 168, 4, 1);
  IPAddress subnet(255, 255, 255, 0);
  IPAddress leaseStart(192, 168, 4, 2);
  IPAddress dns(8, 8, 8, 8);

  WiFi.AP.config(apIP, gateway, subnet, leaseStart, dns);

  int canale = WiFi.status() == WL_CONNECTED ? WiFi.channel() : 1;

  if (WiFi.softAP(apSSID, apPassword, canale, 0, 8)) {

    Serial.println("Access Point avviato!");
    Serial.println(WiFi.softAPIP());

  }

  // Abilitazione NAT
  Serial.println("Attivazione NAT...");

  bool natAttivo = WiFi.AP.enableNAPT(true);

  Serial.println(natAttivo ? "NAT ATTIVO" : "NAT DISABILITATO");


  // ==========================
  // MQTT LED
  // ==========================

  mqtt.subscribe("led", [](const char* topic, const char* payload) {

    Serial.print("LED: ");
    Serial.println(payload);

    statoRosso = false;
    statoVerde = false;
    statoBlu = false;

    digitalWrite(ledRosso, LOW);
    digitalWrite(ledVerde, LOW);
    digitalWrite(ledBlu, LOW);

    if (strcmp(payload, "rosso") == 0) {

      statoRosso = true;
      digitalWrite(ledRosso, HIGH);

    }

    else if (strcmp(payload, "verde") == 0) {

      statoVerde = true;
      digitalWrite(ledVerde, HIGH);

    }

    else if (strcmp(payload, "blu") == 0) {

      statoBlu = true;
      digitalWrite(ledBlu, HIGH);

    }

    else {

      Serial.println("Colore non riconosciuto");

    }

  });


  // ==========================
  // MQTT BUZZER
  // ==========================

  mqtt.subscribe("buzzer", [](const char* topic, const char* payload) {

    // Converte il messaggio in numero
    char* fine;
    long secondi = strtol(payload, &fine, 10);

    // Verifica che sia un numero valido
    if (fine == payload || *fine != '\0' || secondi < 0 || secondi > 3600) {

      Serial.println("Durata buzzer non valida!");
      return;

    }

    // Messaggio 0 = spegnimento immediato
    if (secondi == 0) {

      buzzerAttivo = false;
      noTone(pinBuzzer);

      Serial.println("BUZZER SPENTO");

      return;

    }

    // Avvio buzzer
    durataBuzzer = (unsigned long)secondi * 1000UL;

    fineBuzzer = millis() + durataBuzzer;

    buzzerAttivo = true;

    tone(pinBuzzer, 2000);

    Serial.print("BUZZER ATTIVO PER ");
    Serial.print(secondi);
    Serial.println(" SECONDI");

  });


  // Avvio broker MQTT
  mqtt.begin();

  Serial.println("Broker MQTT avviato!");
  Serial.println("Porta: 1883");


  // ==========================
  // SERVER WEB
  // ==========================

  server.on("/", HTTP_GET, []() {

    server.send_P(200, "text/html", paginaHTML);

  });


  // API stato LED e buzzer
  server.on("/stato", HTTP_GET, []() {

    String json = "{";

    json += "\"rosso\":";
    json += statoRosso ? "true" : "false";

    json += ",\"verde\":";
    json += statoVerde ? "true" : "false";

    json += ",\"blu\":";
    json += statoBlu ? "true" : "false";

    json += ",\"buzzer\":";
    json += buzzerAttivo ? "true" : "false";

    json += "}";

    server.send(200, "application/json", json);

  });


  server.begin();

  Serial.println("==========================");
  Serial.println("SERVER WEB AVVIATO!");
  Serial.println("http://192.168.4.1");
  Serial.println("==========================");

}


void loop() {

  // Gestione MQTT
  mqtt.loop();

  // Gestione richieste Web
  server.handleClient();

  // Spegnimento automatico buzzer
  if (buzzerAttivo && (long)(millis() - fineBuzzer) >= 0) {

    buzzerAttivo = false;

    noTone(pinBuzzer);

    Serial.println("Tempo terminato: BUZZER SPENTO");

  }

}