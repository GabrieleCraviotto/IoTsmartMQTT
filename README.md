# 🔥 MQTT LAB — ESP32 Distributed System

Un laboratorio MQTT basato su 5 ESP32, in cui ogni scheda svolge un compito specifico. La comunicazione avviene tramite un broker MQTT ospitato direttamente su un ESP32.

## 🧠 Architettura

| ESP32 | Ruolo | Funzione |
| --- | --- | --- |
| #1 | MQTT Broker | Gestisce e smista i messaggi MQTT |
| #2 | LED Subscriber | Controlla vari LED multicolore |
| #3 | Buzzer Subscriber | Controlla vari buzzer |
| #4 | LCD Subscriber | Controlla vari display LCD I2C |
| #5 | Universal Subscriber | Riceve tutti i messaggi MQTT |

Tutti gli ESP32 sono collegati alla stessa rete Wi-Fi.

## 📡 Struttura MQTT

Gli ID permettono di gestire più componenti dello stesso tipo.

Esempi di ID: `1`, `2`, `3`, `4`, ecc.

## 💡 LED

**Topics:**

```text
led/<ID_LED>/colore
led/<ID_LED>/luminositá
```

**Payload:**

- `colore`: codice HEX oppure nome comune (`#FF0000`, `rosso`, `blu`, `verde`).
- `luminositá`: percentuale da 0 a 100.
  - `0` = spento
  - `100` = luminosità massima

NOTA: `luminositá` è opzionale, se omessa si usa come default 100

**Esempio:**

```text
Topic: led/1/colore
Payload: #FF0000

Topic: led/1/luminositá
Payload: 75
```

## 🔊 BUZZER

**Topics:**

```text
buzzer/<ID_BUZZER>/tempo
buzzer/<ID_BUZZER>/frequenza
```

**Payload:**

- `tempo`: durata in secondi.
  - `0` = spegnimento immediato.
- `frequenza`: frequenza sonora in Hz.

NOTA: `frequenza` è opzionale, se omessa si usa come default 2 kHz

**Esempio:**

```text
Topic: buzzer/1/tempo
Payload: 5

Topic: buzzer/1/frequenza
Payload: 1000
```

## 🖥️ LCD

**Topic:**

```text
lcd/<ID_LCD>/testo
```

**Payload:**

Testo da visualizzare sul display LCD tramite I2C.

**Esempio:**

```text
Topic: lcd/1/testo
Payload: Ciao MQTT!
```

## 🌐 ESP32 #5 — Universal Subscriber

L'ultimo ESP32 è un subscriber universale.

Si iscrive al topic:

```text
#
```

Riceve tutti i messaggi pubblicati sul broker attraverso la wild card.

Ospiterà una web interattiva:
* Ci sará un database interno con tutti gli stati attuali dei componenti ricevuti tramite wildcard.
* Ci sará una tabella dinamica che visualizzerá i dati del database.
* L'ultima colonna della tabella avrá un tasto di refresh che fará una richiesta di aggiornamento al topic `<COMPONENTE>/<ID>/state/<DATO>`.

## 🔌 Hardware necessario

- 5 × ESP32 DevKit
- LED RGB oppure LED addressable WS2812B
- Buzzer compatibili con le uscite dell'ESP32
- Display LCD I2C
- Breadboard e cavetti Dupont
- Alimentazione adeguata ai componenti
- Rete Wi-Fi

## 🛠️ Software e librerie

- Arduino IDE
- ESP32 Arduino Core
- Libreria MQTT compatibile con il broker ESP32
- Libreria MQTT client per gli altri ESP32
- ArduinoJson (per eventuali messaggi JSON)
- LiquidCrystal\_I2C per il display LCD

## ⚙️ Configurazione

1. Configurare SSID e password Wi-Fi.
2. Configurare l'indirizzo IP del broker MQTT.
3. Caricare il firmware del broker su ESP32 #1.
4. Caricare i rispettivi firmware sugli ESP32 #2, #3, #4 e #5.
5. Collegare i componenti ai rispettivi pin GPIO.
6. Avviare il sistema e pubblicare messaggi MQTT.

## 🚀 Obiettivo del progetto

Realizzare un sistema distribuito, modulare ed espandibile, nel quale più ESP32 comunicano attraverso MQTT.

Ogni scheda è indipendente e si occupa esclusivamente del proprio compito, mentre il broker coordina l'intera comunicazione.

**MQTT LAB — 5 ESP32, un solo ecosistema. 😎**