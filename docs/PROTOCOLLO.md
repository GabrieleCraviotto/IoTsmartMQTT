# MQTT Protocol — IoTsmartMQTT

## 1. Introduzione

Questo documento definisce il protocollo di comunicazione MQTT utilizzato dal progetto IoTsmartMQTT.

Il sistema è composto da cinque ESP32:

| Dispositivo | Ruolo |
|---|---|
| ESP32 #1 | MQTT Broker |
| ESP32 #2 | LED Subscriber |
| ESP32 #3 | Buzzer Subscriber |
| ESP32 #4 | LCD Subscriber |
| ESP32 #5 | Universal Subscriber |

La comunicazione avviene attraverso il modello Publish/Subscribe di MQTT.

## 2. Convenzioni

- I topic utilizzano esclusivamente lettere minuscole, numeri e slash.
- Gli identificativi dei dispositivi sono numerici.
- I comandi utilizzano il suffisso `set`.
- Gli stati effettivi utilizzano il suffisso `state`.
- I payload devono essere validati prima di essere applicati.
- I dispositivi devono pubblicare il proprio stato di connessione.

## 3. Topic LED

| Topic | Direzione | Payload | Descrizione |
|---|---|---|---|
| `led/{id}/set/color` | Broker → LED | `#RRGGBB` | Imposta il colore |
| `led/{id}/set/brightness` | Broker → LED | 0–100 | Imposta la luminosità |
| `led/{id}/state/color` | LED → Broker | `#RRGGBB` | Colore effettivo |
| `led/{id}/state/brightness` | LED → Broker | 0–100 | Luminosità effettiva |
| `led/{id}/status` | LED → Broker | online/offline | Stato connessione |

## 4. Topic Buzzer

| Topic | Direzione | Payload | Descrizione |
|---|---|---|---|
| `buzzer/{id}/set/frequency` | Broker → Buzzer | Hz | Imposta la frequenza |
| `buzzer/{id}/set/duration` | Broker → Buzzer | ms | Imposta la durata |
| `buzzer/{id}/state/frequency` | Buzzer → Broker | Hz | Frequenza effettiva |
| `buzzer/{id}/state/duration` | Buzzer → Broker | ms | Durata impostata |
| `buzzer/{id}/status` | Buzzer → Broker | online/offline | Stato connessione |

## 5. Topic LCD

| Topic | Direzione | Payload | Descrizione |
|---|---|---|---|
| `lcd/{id}/set/text` | Broker → LCD | Testo | Visualizza un messaggio |
| `lcd/{id}/state/text` | LCD → Broker | Testo | Testo attualmente visualizzato |
| `lcd/{id}/status` | LCD → Broker | online/offline | Stato connessione |

## 6. Topic Universal Subscriber

L'ESP32 #5 si sottoscrive ai topic del sistema per monitorare i dispositivi.

| Topic | Direzione | Descrizione |
|---|---|---|
| `led/+/state/#` | Broker → Universal | Stati LED |
| `led/+/status` | Broker → Universal | Connessione LED |
| `buzzer/+/state/#` | Broker → Universal | Stati buzzer |
| `buzzer/+/status` | Broker → Universal | Connessione buzzer |
| `lcd/+/state/#` | Broker → Universal | Stati LCD |
| `lcd/+/status` | Broker → Universal | Connessione LCD |

L'Universal Subscriber può anche pubblicare comandi sui topic `set`.

## 7. QoS

| Tipo di messaggio | QoS |
|---|---|
| Comandi | 1 |
| Stati | 1 |
| Messaggi di monitoraggio | 0 |

## 8. Retained Messages

- I messaggi di stato possono essere retained.
- I comandi non devono essere retained, per evitare l'esecuzione accidentale di vecchi comandi dopo una riconnessione.
- Il messaggio di stato `offline` deve essere configurato come Last Will and Testament (LWT).

## 9. Gestione delle connessioni

Ogni subscriber deve:

1. Collegarsi alla rete Wi-Fi.
2. Collegarsi al broker MQTT.
3. Sottoscriversi ai topic necessari.
4. Pubblicare il proprio stato `online`.
5. Tentare la riconnessione in caso di disconnessione.
6. Ripristinare le sottoscrizioni dopo la riconnessione.

## 10. Validazione dei payload

Prima di applicare qualsiasi comando, il dispositivo deve verificare:

- Che il topic sia riconosciuto.
- Che il payload abbia un formato valido.
- Che il valore rientri nei limiti consentiti.
- Che la lunghezza del messaggio sia compatibile con il buffer disponibile.

I messaggi non validi devono essere ignorati e, quando possibile, registrati nei log.

## 11. Esempi

Impostazione del colore del LED:

Topic:
`led/1/set/color`

Payload:
`#FF0000`

Risposta di stato:

Topic:
`led/1/state/color`

Payload:
`#FF0000`

Impostazione della luminosità:

Topic:
`led/1/set/brightness`

Payload:
`75`

Risposta di stato:

Topic:
`led/1/state/brightness`

Payload:
`75`

## 12. Da aggiungere questi comportamenti

Anche questi payload letterali non case sensitive devono funzionare:

* `{component}/{id}/status`: `connesso` (`1`), `disconnesso` (`0`).

* `led/{id}/{mode}/color`: `rosso` (`#FF0000`), `verde` (`#00FF00`), `blu` (`#0000FF`), `viola` (`#800080`), ecc.
* `led/{id}/{mode}/brightness`: `acceso` (`100`), `spento` (`0`).

Anche in inglese:

* `{component}/{id}/status`: `online` (`1`), `offline` (`0`).

* `led/{id}/{mode}/color`: `red` (`#FF0000`), `green` (`#00FF00`), `blue` (`#0000FF`), `purple` (`#800080`), etc.
* `led/{id}/{mode}/brightness`: `on` (`100`), `off` (`0`).

Ho scritto solo i primi in italino e inglese, poi bisogna finirli!

## 13. Nota Bene

Questa per adesso é ancora una proposta di protocollo, bisogna ancora ultimarla e deciderla bene.
