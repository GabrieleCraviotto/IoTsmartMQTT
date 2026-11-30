# ESP32 MQTT Broker & Web Monitor (con NAT Router)

Un progetto IoT basato su **ESP32** che integra un **Broker MQTT locale**, una **Dashboard Web in tempo reale** per il monitoraggio e la funzionalità di **Access Point con NAT (Network Address Translation)** per condividere la connessione Internet ai dispositivi connessi.

Il sistema permette di controllare tre LED (Rosso, Verde, Blu) e un Buzzer attivo/passivo tramite messaggi MQTT, visualizzando istantaneamente il loro stato tramite un'interfaccia web ospitata direttamente sul microcontrollore.

---

## Funzionalità Principali

* **Modalità Wi-Fi Doppia (`WIFI_AP_STA`):** L'ESP32 si connette a un hotspot/router esistente per l'accesso a Internet e contemporaneamente genera una propria rete Wi-Fi (`ESP32_MQTT`).
* **Routing NAT Abilitato:** I client connessi all'Access Point dell'ESP32 possono navigare su Internet sfruttando la connessione dell'ESP32 stesso.
* **Broker MQTT Integrato:** Utilizza la libreria `PicoMQTT` per gestire le comunicazioni IoT localmente senza bisogno di server esterni (porta `1883`).
* **Dashboard Web Responsive:** Interfaccia grafica moderna (Dark Mode) accessibile all'indirizzo `http://192.168.4.1` con aggiornamento automatico ogni secondo tramite chiamate API JSON (`/stato`).
* **Controllo Temporizzato del Buzzer:** Gestione non bloccante (`millis()`) del suono del buzzer con durata configurabile via MQTT.

---

## Componenti Hardware Necessari

* **1x** Scheda di sviluppo **ESP32** (es. ESP32 DevKit V1 - 30 pin)
* **1x** LED Rosso (5mm)
* **1x** LED Verde (5mm)
* **1x** LED Blu (5mm)
* **3x** Resistenze da **$220\ \Omega$** (Rosso-Rosso-Marrone-Oro, come visibile su breadboard)
* **1x** Modulo Buzzer (3 pin: Segnale, VCC, GND)
* **1x** Breadboard e cavetti jumper

---

## Collegamenti e Pinout

In base al codice sorgente e al prototipo su breadboard, i collegamenti sono i seguenti:

| Componente | Pin ESP32 | Note |
| :--- | :--- | :--- |
| **LED Rosso (Anodo +)** | `GPIO 15` (`D15`) | Catodo (-) a `GND` tramite resistenza da $220\ \Omega$ |
| **LED Verde (Anodo +)** | `GPIO 2` (`D2`) | Catodo (-) a `GND` tramite resistenza da $220\ \Omega$ |
| **LED Blu (Anodo +)** | `GPIO 4` (`D4`) | Catodo (-) a `GND` tramite resistenza da $220\ \Omega$ |
| **Buzzer (Segnale / S)** | `GPIO 13` (`D13`) | Pilotato tramite segnale PWM (`tone()`) |
| **Buzzer (VCC / +)** | `3V3` / `VIN` | Alimentazione modulo buzzer *(Nota: verificare cablaggio su breadboard)* |
| **Linea Comune GND** | `GND` | Collegata al bus negativo/comune delle resistenze e al `-` del buzzer |

> **Nota sul prototipo in foto:** Assicurati che il pin di alimentazione (`+`) del modulo buzzer sia collegato a `3V3` (o `VIN` se a 5V) e non a `GND`, e che il filo del segnale sia inserito saldamente nella riga del pin `D13`.

---

## Schema Elettrico

```text
                        +-----------------------+
                        |         ESP32         |
                        |                       |
   [Buzzer Module]      |                       |
   +-------------+      |                       |
   | S (Segnale) |------+ GPIO 13 (D13)         |
   | + (VCC)     |------+ 3V3                   |
   | - (GND)     |--+---+ GND                   |
   +-------------+  |   |                       |
                    |   |                       |
                    |   |         GPIO 15 (D15) +-------[|>|]-------[ 220 Ω ]---+
                    |   |                       |     LED Rosso                 |
                    |   |                       |                               |
                    |   |          GPIO 2 (D2)  +-------[|>|]-------[ 220 Ω ]---+
                    |   |                       |     LED Verde                 |
                    |   |                       |                               |
                    |   |          GPIO 4 (D4)  +-------[|>|]-------[ 220 Ω ]---+
                    |   |                       |     LED Blu                   |
                    |   +-----------------------+                               |
                    |                                                           |
                    +-----------------------------------------------------------+
                                          Linea Comune GND
```

---

## Dipendenze Software

Per compilare e caricare il firmware tramite **Arduino IDE** o **PlatformIO**, installa le seguenti librerie:

1. **ESP32 Board Core** (versione 3.x o superiore consigliata per il supporto nativo a `WiFi.AP.enableNAPT()`).
2. **PicoMQTT** (installabile dal Library Manager di Arduino).
3. `WiFi.h` e `WebServer.h` (incluse nel core ESP32).

---

## Configurazione e Utilizzo

### 1. Credenziali Wi-Fi
Prima di caricare il codice sull'ESP32, modifica le credenziali all'inizio dello sketch:

```cpp
// Credenziali dell'Hotspot/Router per l'accesso a Internet
const char* wifiSSID = "IL_TUO_SSID";
const char* wifiPassword = "LA_TUA_PASSWORD";

// Credenziali della rete Wi-Fi generata dall'ESP32
const char* apSSID = "ESP32_MQTT";
const char* apPassword = "12345678";
```

### 2. Connessione e Monitoraggio Web
1. Alimenta l'ESP32.
2. Connetti il tuo smartphone o PC alla rete Wi-Fi **`ESP32_MQTT`** (Password: `12345678`).
3. Apri un browser e vai all'indirizzo: **`http://192.168.4.1`**.
4. Visualizzerai la dashboard con lo stato in tempo reale dei 3 LED e del Buzzer.

### 3. Comandi MQTT
Usa un qualsiasi client MQTT (es. *MQTT Explorer*, *MQTTX* o *IoT MQTT Panel* su smartphone) connesso alla rete `ESP32_MQTT`:

* **Indirizzo Broker:** `192.168.4.1`
* **Porta:** `1883`
* **Autenticazione:** Nessuna

#### Topic `led`
Permette di accendere un LED alla volta (spegne automaticamente gli altri).
* Payload `rosso` $\rightarrow$ Accende il LED Rosso
* Payload `verde` $\rightarrow$ Accende il LED Verde
* Payload `blu` $\rightarrow$ Accende il LED Blu
* Qualsiasi altro testo (es. `off`) $\rightarrow$ Spegne tutti i LED

#### Topic `buzzer`
Attiva il buzzer a una frequenza di $2000\ \text{Hz}$ per un numero specifico di secondi (massimo $3600\ \text{s}$).
* Payload `5` $\rightarrow$ Suona per 5 secondi e poi si spegne automaticamente
* Payload `0` $\rightarrow$ Spegne immediatamente il buzzer se attivo

---

## Endpoint API Rest

Il server web interno espone un endpoint per l'integrazione con altri sistemi:

* **`GET /stato`**: Restituisce un oggetto JSON con lo stato attuale dei dispositivi.
  ```json
  {
    "rosso": true,
    "verde": false,
    "blu": false,
    "buzzer": true
  }
  ```