# Tabella di marcia IoTsmartMQTT

## Legenda

- [ ]Da svolgere
- [ ]In corso (indicare `IN CORSO`)
- [x]Completato

---

# 1\. Versione iniziale — ALL IN ONE

> **Branch:** `main`\
> **Obiettivo:** Prototipo personale

Versione iniziale del progetto, sviluppata utilizzando un singolo ESP32 e una breadboard.

- [x]Realizzazione del prototipo su breadboard.
- [x]Implementazione della comunicazione tra i componenti.
- [x]Sviluppo della prima versione del sistema MQTT.
- [x]Verifica del funzionamento generale del prototipo.

---

# 2\. Versione distribuita — 5 ESP32

> **Branch:** `5esp32`\
> **Obiettivo:** distribuire le funzionalità del progetto su cinque ESP32 indipendenti

## 2.1. Infrastruttura MQTT

- [ ]Configurare il primo ESP32 come broker MQTT.
- [ ]Verificare la comunicazione tra tutti e cinque gli ESP32.
- [ ]Definire uno standard comune per la nomenclatura dei topic.
- [ ]Uniformare i formati dei payload trasmessi.
- [ ]Definire la gestione dei messaggi pubblicati e sottoscritti.
- [ ]Verificare il funzionamento dei diversi livelli QoS.
- [ ]Gestire le disconnessioni e le riconnessioni automatiche.
- [ ]Implementare la gestione della disponibilità dei dispositivi (online/offline).

## 2.2. ESP32 #1 — MQTT Broker

- [ ]Completare la configurazione del broker.
- [ ]Verificare la gestione delle connessioni multiple.
- [ ]Verificare la ricezione e la distribuzione dei messaggi.
- [ ]Gestire eventuali errori e disconnessioni.
- [ ]Verificare la stabilità del broker durante il funzionamento prolungato.

## 2.3. ESP32 #2 — LED RGB

- [ ]Completare il controllo del LED RGB tramite MQTT.
- [ ]Implementare la gestione del colore.
- [ ]Implementare la gestione della luminosità.
- [ ]Gestire i comandi ricevuti attraverso i topic dedicati.
- [ ]Pubblicare lo stato aggiornato del LED.
- [ ]Verificare la corretta risposta ai comandi.

## 2.4. ESP32 #3 — Buzzer

- [ ]Completare il controllo del buzzer tramite MQTT.
- [ ]Implementare l'attivazione e la disattivazione.
- [ ]Implementare il controllo delle funzionalità previste per il buzzer.
- [ ]Gestire i comandi ricevuti attraverso i topic dedicati.
- [ ]Pubblicare lo stato del dispositivo.
- [ ]Verificare la corretta risposta ai comandi.

## 2.5. ESP32 #4 — LCD

- [ ]Completare la gestione del display LCD tramite MQTT.
- [ ]Implementare la visualizzazione dei messaggi ricevuti.
- [ ]Gestire l'aggiornamento del contenuto del display.
- [ ]Gestire i comandi ricevuti attraverso i topic dedicati.
- [ ]Verificare la corretta visualizzazione dei dati.
- [ ]Gestire eventuali errori di comunicazione.

## 2.6. ESP32 #5 — Universal Subscriber

- [ ]Implementare la sottoscrizione ai topic MQTT necessari.
- [ ]Implementare la ricezione e l'interpretazione dei messaggi.
- [ ]Gestire topic e payload differenti.
- [ ]Implementare un sistema di identificazione dei dispositivi.
- [ ]Organizzare i dati ricevuti in modo strutturato.
- [ ]Implementare un sistema di monitoraggio degli stati.
- [ ]Preparare la struttura per una futura interfaccia web.

## 2.7. Integrazione e collaudo

- [ ]Assemblare il sistema completo sulle cinque breadboard.
- [ ]Verificare il funzionamento indipendente di ogni ESP32.
- [ ]Verificare la comunicazione simultanea tra tutti i dispositivi.
- [ ]Testare l'invio di comandi da più dispositivi.
- [ ]Verificare la gestione di messaggi non validi.
- [ ]Testare le riconnessioni dopo un'interruzione di alimentazione o rete.
- [ ]Verificare la stabilità del sistema durante il funzionamento prolungato.
- [ ]Aggiornare la documentazione tecnica.
- [ ]Considerare completata e stabile la versione distribuita.

**Criterio di completamento:** tutti e cinque gli ESP32 devono funzionare correttamente e comunicare attraverso MQTT senza richiedere interventi manuali durante il normale funzionamento.

---

# 3\. Miglioramenti e ottimizzazioni

> **Branch:** `5esp32`

Attività di miglioramento da affrontare dopo aver stabilizzato la versione distribuita.

## 3.1. Affidabilità

- [ ]Migliorare la gestione delle riconnessioni.
- [ ]Implementare un sistema di gestione degli errori uniforme.
- [ ]Introdurre un sistema di logging dei messaggi.
- [ ]Gestire i messaggi duplicati quando necessario.
- [ ]Valutare l'utilizzo di MQTT Last Will and Testament (LWT).
- [ ]Ottimizzare l'utilizzo della memoria degli ESP32.

## 3.2. Protocollo e comunicazione

- [ ]Documentare ufficialmente tutti i topic MQTT.
- [ ]Definire convenzioni uniformi per i payload.
- [ ]Separare i topic relativi ai comandi da quelli relativi agli stati.
- [ ]Definire una gestione coerente dei messaggi retained.
- [ ]Prevedere un sistema di richiesta e aggiornamento degli stati.

## 3.3. Organizzazione del progetto

- [ ]Uniformare la struttura dei firmware.
- [ ]Centralizzare le configurazioni comuni.
- [ ]Separare configurazione hardware e logica applicativa.
- [ ]Migliorare i commenti e la documentazione del codice.
- [ ]Verificare la presenza di credenziali o configurazioni sensibili nei file pubblici.

---

# 4\. Espansione Cloud — Sesto ESP32

> **Branch:** `6esp32`

**Obiettivo:** aggiungere un sesto ESP32 dedicato all'integrazione con servizi cloud (es. Blynk come l'anno scorso) e piattaforme esterne, mantenendo invariata l'architettura dei primi cinque dispositivi.

Questa fase verrà avviata solamente dopo il completamento e la stabilizzazione della versione `5esp32`.

## 4.1. Integrazione hardware

- [ ]Progettare la nuova breadboard dedicata al sesto ESP32.
- [ ]Definire i collegamenti hardware.
- [ ]Configurare la connessione alla rete.
- [ ]Configurare la comunicazione con il sistema MQTT esistente.

## 4.2. Integrazione cloud

- [ ]Analizzare le possibilità di integrazione con servizi cloud.
- [ ]Valutare l'utilizzo di Blynk.
- [ ]Configurare la comunicazione con il servizio scelto.
- [ ]Implementare la sincronizzazione dei dati tra MQTT e cloud.
- [ ]Valutare l'invio di comandi dal cloud verso i dispositivi.
- [ ]Verificare la gestione delle disconnessioni dal servizio esterno.

## 4.3. Dashboard e controllo remoto

- [ ]Realizzare una prima interfaccia di monitoraggio.
- [ ]Visualizzare gli stati dei dispositivi.
- [ ]Implementare il controllo remoto delle funzionalità disponibili.
- [ ]Visualizzare i dati ricevuti dal sistema.
- [ ]Testare il funzionamento anche in assenza temporanea della connessione cloud.

## 4.4. Sicurezza

- [ ]Proteggere le credenziali di accesso ai servizi esterni.
- [ ]Valutare l'utilizzo di connessioni cifrate.
- [ ]Implementare un sistema di autenticazione.
- [ ]Evitare l'esposizione diretta del broker MQTT a Internet.
- [ ]Verificare la sicurezza delle comunicazioni tra dispositivi e servizi esterni.

---

# 5\. Funzionalità future — Idee e sviluppi

Le seguenti funzionalità non sono prioritarie e potranno essere valutate in base alle necessità del progetto.

- [ ]Implementare il riconoscimento automatico dei dispositivi (MQTT Discovery).
- [ ]Permettere l'aggiunta di nuovi ESP32 senza modificare manualmente il sistema centrale.
- [ ]Realizzare una dashboard web indipendente da servizi esterni.
- [ ]Implementare uno storico dei messaggi e degli stati.
- [ ]Introdurre un sistema di notifiche.
- [ ]Implementare la gestione di più dispositivi dello stesso tipo.
- [ ]Valutare l'integrazione con Home Assistant.
- [ ]Valutare un sistema di aggiornamento firmware OTA.
- [ ]Valutare l'espansione verso un'architettura IoT completamente modulare.

---

# 6\. Documentazione

La documentazione dovrà essere aggiornata parallelamente allo sviluppo.

- [ ]Aggiornare il README principale.
- [ ]Documentare l'architettura generale del sistema.
- [ ]Documentare la funzione di ciascun ESP32.
- [ ]Documentare il protocollo MQTT.
- [ ]Documentare topic e payload.
- [ ]Documentare i collegamenti hardware.
- [ ]Inserire schemi e diagrammi dell'architettura.
- [ ]Documentare le procedure di installazione e configurazione.
- [ ]Mantenere aggiornato questo TO-DO.

---

## 7\. Stato generale del progetto

| Versione | Descrizione | Stato |
| --- | --- | --- |
| `main` | Prototipo con un ESP32 | Completata |
| `5esp32` | Architettura distribuita | In sviluppo |
| `6esp32` | Integrazione cloud | Pianificata |

## 8\. TO-DO Temporanei 😅

- Finalizzare che topic mqtt voglio usare (con o senza set?) `⚠️ ALTA PRIORITÁ ⚠️`