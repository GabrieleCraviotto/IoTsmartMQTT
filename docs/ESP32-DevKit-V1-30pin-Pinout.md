# ESP32 DevKit V1 (30 pin) — Pinout e guida GPIO

> **Scheda di riferimento:** ESP32 DevKit V1 a 30 pin mostrata nella foto del progetto (USB-C in basso, serigrafie `VP`, `VN`, `D34`… sul lato sinistro e `D23`, `D22`, `TXD0`… sul lato destro).
>
> **Scopo:** avere un riferimento pratico per scegliere i pin senza interferire con l'avvio, la programmazione USB-seriale, la memoria Flash o le periferiche.

## Indice

- [Come leggere le sigle](#come-leggere-le-sigle)
- [Legenda](#legenda)
- [Pin fisici della scheda](#pin-fisici-della-scheda)
  - [Lato sinistro](#lato-sinistro-dallalto-verso-il-basso)
  - [Lato destro](#lato-destro-dallalto-verso-il-basso)
- [Pin speciali non presenti come normali contatti](#pin-speciali-non-presenti-come-normali-contatti)
- [Pin da evitare o usare con attenzione](#pin-da-evitare-o-usare-con-attenzione)
- [ADC, Wi-Fi e funzioni alternative](#adc-wi-fi-e-funzioni-alternative)
- [Configurazione consigliata per questo progetto](#configurazione-consigliata-per-questo-progetto)
- [Regole elettriche importanti](#regole-elettriche-importanti)
- [Riferimenti](#riferimenti)

---

## Come leggere le sigle

Le sigle stampate sulla scheda sono etichette del produttore. Nei programmi Arduino si usa normalmente il **numero GPIO**, senza la lettera `D`.

| Serigrafia sulla scheda | Nome da usare nel codice |
|---|---:|
| `D4` | `4` (GPIO4) |
| `D21` | `21` (GPIO21) |
| `TXD0` | `1` (GPIO1) |
| `RXD0` | `3` (GPIO3) |
| `TX2` | `17` (GPIO17) |
| `RX2` | `16` (GPIO16) |
| `VP` | `36` (GPIO36) |
| `VN` | `39` (GPIO39) |

**Orientamento delle tabelle:** scheda vista come nella foto, con il connettore USB in basso. Le righe di ciascun lato sono riportate dall'alto verso il basso.

## Legenda

| Stato | Significato |
|---|---|
| 🟢 **Consigliato** | Utilizzabile normalmente come GPIO, rispettando le normali regole elettriche. |
| 🟡 **Con attenzione** | Utilizzabile, ma può interferire con boot, USB-seriale, JTAG o dipendere dal modulo montato. |
| 🔴 **Non usare come normale GPIO** | Pin riservato a Flash/PSRAM o pin solo ingresso quando serve un'uscita. Per i pin solo ingresso è indicato chiaramente il loro uso possibile. |
| 🔵 **Alimentazione / controllo** | Non è un GPIO per segnali generici. |

> “Consigliato” non significa che il pin sia dedicato a una sola funzione: l'ESP32 permette di assegnare molte periferiche a GPIO alternativi. Significa che il pin non presenta una delle limitazioni principali descritte in questa guida.

## Pin fisici della scheda

### Lato sinistro (dall'alto verso il basso)

| Posizione | Serigrafia | GPIO | Tipo / funzioni note | Stato | Note pratiche |
|---:|---|---:|---|---|---|
| 1 | `EN` | — | Enable / reset | 🔵 | Non è un GPIO. Alto = chip abilitato; portarlo basso resetta/spegne il chip. Non usarlo per sensori. |
| 2 | `VP` | 36 | ADC1_CH0, ingresso digitale | 🟡 | **Solo ingresso**. Utile per leggere segnali analogici/digitali; niente uscita e niente pull-up/pull-down interni. |
| 3 | `VN` | 39 | ADC1_CH3, ingresso digitale | 🟡 | **Solo ingresso**. Stesse limitazioni di GPIO36. |
| 4 | `D34` | 34 | ADC1_CH6, ingresso digitale | 🟡 | **Solo ingresso**. Non adatto a I2C o OneWire perché non può pilotare la linea. |
| 5 | `D35` | 35 | ADC1_CH7, ingresso digitale | 🟡 | **Solo ingresso**. Non adatto a I2C o OneWire perché non può pilotare la linea. |
| 6 | `D32` | 32 | GPIO, ADC1_CH4, touch T9 | 🟢 | GPIO bidirezionale. Buono per segnali digitali e I2C; ADC1 utilizzabile anche con Wi-Fi attivo. |
| 7 | `D33` | 33 | GPIO, ADC1_CH5, touch T8 | 🟢 | GPIO bidirezionale. Buono per segnali digitali e I2C; ADC1 utilizzabile anche con Wi-Fi attivo. |
| 8 | `D25` | 25 | GPIO, ADC2_CH8, DAC | 🟢 | GPIO bidirezionale; uno dei due canali DAC. Le letture analogiche ADC2 hanno la limitazione Wi-Fi descritta più avanti. |
| 9 | `D26` | 26 | GPIO, ADC2_CH9, DAC | 🟢 | GPIO bidirezionale; secondo canale DAC. Le letture analogiche ADC2 hanno la limitazione Wi-Fi descritta più avanti. |
| 10 | `D27` | 27 | GPIO, ADC2_CH7, touch T7 | 🟢 | GPIO bidirezionale, utilizzabile normalmente per segnali digitali. |
| 11 | `D14` | 14 | GPIO, ADC2_CH6, touch T6, JTAG MTMS | 🟢 | Utilizzabile come GPIO se non si usa il debug JTAG su questo pin. ADC2 limitato con Wi-Fi attivo. |
| 12 | `D12` | 12 | GPIO, ADC2_CH5, touch T5, JTAG MTDI | 🟡 | **Strapping pin**. Da evitare soprattutto perché un livello alto durante il reset può selezionare 1,8 V per VDD_SDIO su configurazioni tipiche, causando problemi con Flash a 3,3 V. |
| 13 | `D13` | 13 | GPIO, ADC2_CH4, touch T4, JTAG MTCK | 🟢 | Utilizzabile come GPIO se non si usa JTAG. ADC2 limitato con Wi-Fi attivo. |
| 14 | `GND` | — | Massa | 🔵 | Riferimento comune di massa. |
| 15 | `VIN` | — | Linea di alimentazione della scheda (tipicamente 5 V) | 🔵 | Non è un GPIO. Sulle DevKit V1 è normalmente collegata alla linea 5 V; verificare la propria revisione prima di alimentare la scheda da questo pin. |

### Lato destro (dall'alto verso il basso)

| Posizione | Serigrafia | GPIO | Tipo / funzioni note | Stato | Note pratiche |
|---:|---|---:|---|---|---|
| 1 | `D23` | 23 | GPIO, SPI MOSI (VSPI) | 🟢 | GPIO bidirezionale, normalmente usato come MOSI nella configurazione VSPI predefinita. |
| 2 | `D22` | 22 | GPIO, I2C SCL predefinito | 🟢 | GPIO bidirezionale. Pin SCL predefinito per I2C sul Generic ESP32. |
| 3 | `TXD0` | 1 | UART0 TX | 🟡 | Usato normalmente dal convertitore USB-seriale per log e caricamento. Lasciarlo libero se si usa il Monitor Seriale/programmazione standard. |
| 4 | `RXD0` | 3 | UART0 RX | 🟡 | Usato normalmente dal convertitore USB-seriale per programmazione e comunicazione seriale. Lasciarlo libero se si usa la seriale USB. |
| 5 | `D21` | 21 | GPIO, I2C SDA predefinito | 🟢 | GPIO bidirezionale. Pin SDA predefinito per I2C sul Generic ESP32. |
| 6 | `D19` | 19 | GPIO, SPI MISO (VSPI) | 🟢 | GPIO bidirezionale, normalmente usato come MISO nella configurazione VSPI predefinita. |
| 7 | `D18` | 18 | GPIO, SPI SCK (VSPI) | 🟢 | GPIO bidirezionale, normalmente usato come SCK nella configurazione VSPI predefinita. |
| 8 | `D5` | 5 | GPIO, SPI CS (VSPI) | 🟡 | **Strapping pin**. Utilizzabile dopo l'avvio, ma evitare circuiti esterni che forzino un livello indesiderato durante il reset. |
| 9 | `TX2` | 17 | GPIO17, UART2 TX | 🟡 | Disponibilità dipendente dal modulo: normalmente disponibile su ESP32-WROOM-32 senza PSRAM; può essere occupato su moduli con PSRAM. Verificare la sigla del modulo. |
| 10 | `RX2` | 16 | GPIO16, UART2 RX | 🟡 | Disponibilità dipendente dal modulo: normalmente disponibile su ESP32-WROOM-32 senza PSRAM; può essere occupato su moduli con PSRAM. Verificare la sigla del modulo. |
| 11 | `D4` | 4 | GPIO, ADC2_CH0, touch T0 | 🟢 | GPIO bidirezionale normale; adatto a OneWire. Non è uno strapping pin. ADC2 è un problema solo per letture analogiche con Wi-Fi attivo, non per l'uso digitale OneWire. |
| 12 | `D2` | 2 | GPIO, ADC2_CH2, touch T2 | 🟡 | **Strapping pin** legato alla modalità di boot. Un circuito esterno, per esempio una pull-up I2C, può alterare il livello letto durante il reset/download. Evitarlo per bus esterni se si vuole la massima semplicità. |
| 13 | `D15` | 15 | GPIO, ADC2_CH3, touch T3, JTAG MTDO | 🟡 | **Strapping pin** e funzione JTAG. Utilizzabile dopo il boot, ma evitare carichi che modifichino il livello durante il reset. |
| 14 | `GND` | — | Massa | 🔵 | Riferimento comune di massa. |
| 15 | `3V3` | — | Alimentazione 3,3 V | 🔵 | Non è un GPIO. Rail a 3,3 V per piccoli moduli compatibili; rispettare il limite di corrente del regolatore della scheda. |

## Pin speciali non presenti come normali contatti

Questi GPIO non compaiono tra i 30 contatti della scheda, ma è utile conoscerli.

| GPIO | Dove si trova / funzione | Indicazione |
|---:|---|---|
| 0 | Collegato normalmente al pulsante `BOOT` | Strapping pin che seleziona la modalità di boot. Tenerlo libero da circuiti esterni che ne alterino il livello durante reset/programmazione. |
| 6–11 | Linee SPI0/1 della memoria Flash del modulo | Non usarli come GPIO: sono riservati alla Flash interna. |
| 37–38 | GPIO presenti in alcune varianti del chip, ma non esposti su questa scheda | Non sono disponibili sui 30 pin mostrati. |

Il pulsante `BOOT` della scheda agisce su GPIO0; il pulsante `EN` agisce sul reset/enable. Non confondere i due.

## Pin da evitare o usare con attenzione

### 1. Strapping pins: GPIO0, GPIO2, GPIO5, GPIO12 e GPIO15

L'ESP32 legge questi pin durante l'accensione o il reset per determinare alcuni parametri di avvio. Dopo il campionamento, i pin tornano disponibili come normali GPIO. Il problema nasce quando un dispositivo esterno forza un livello elettrico incompatibile **proprio durante il reset**.

| GPIO | Presente sulla scheda? | Motivo della cautela |
|---:|---|---|
| 0 | Pulsante `BOOT`, non tra i 30 header | Seleziona la modalità di boot; è usato per entrare nel bootloader seriale. |
| 2 | `D2` | Coinvolto nella selezione della modalità di boot; una pull-up esterna può complicare l'ingresso nel bootloader seriale. |
| 5 | `D5` | Strapping relativo alla configurazione/timing SDIO; evitare di forzarlo durante il reset. |
| 12 | `D12` | Strapping MTDI che controlla VDD_SDIO; su configurazioni tipiche deve rimanere basso per la Flash a 3,3 V. È il pin da trattare con maggiore cautela. |
| 15 | `D15` | Strapping MTDO: influenza il comportamento dei messaggi ROM e parametri SDIO. |

**Nota su D2 e D4:** D2 è GPIO2 ed è uno strapping pin; D4 è GPIO4 e **non** è uno strapping pin. D4 è quindi una scelta normale per OneWire. D2 non è vietato, ma è meno adatto a un collegamento esterno che potrebbe modificarne il livello all'accensione.

### 2. GPIO34, GPIO35, GPIO36 e GPIO39: solo ingresso

Questi GPIO possono leggere un livello digitale o analogico, ma non possono generare un'uscita. Inoltre non dispongono di pull-up/pull-down interni configurabili.

- Adatti a: sensori analogici, pulsanti o segnali che entrano nell'ESP32.
- Non adatti a: pilotare LED direttamente, I2C, OneWire o altre linee che richiedono anche un'uscita.

### 3. GPIO1 e GPIO3: seriale USB

`TXD0` (GPIO1) e `RXD0` (GPIO3) sono normalmente collegati al convertitore USB-seriale della DevKit. Lasciarli liberi evita conflitti con caricamento degli sketch, log e Monitor Seriale.

### 4. GPIO6–GPIO11: memoria Flash

Sono collegati alla memoria Flash SPI del modulo. Non usarli come normali GPIO. Non sono presenti nei 30 contatti della scheda mostrata.

### 5. GPIO16 e GPIO17: verificare il modulo

La scheda espone `RX2` (GPIO16) e `TX2` (GPIO17). Su un modulo ESP32-WROOM-32 senza PSRAM sono normalmente disponibili. Su moduli ESP32 con PSRAM, questi pin possono essere riservati alla memoria. La foto mostra la scheda e le serigrafie, ma non consente di leggere con certezza il codice completo del modulo: prima di assegnarli a periferiche permanenti, controllare la sigla stampata sul modulo.

### 6. GPIO12–GPIO15: JTAG

Questi pin hanno anche funzioni JTAG:

| GPIO | Segnale JTAG |
|---:|---|
| 12 | MTDI |
| 13 | MTCK |
| 14 | MTMS |
| 15 | MTDO |

Se non si usa il debug JTAG, GPIO13 e GPIO14 sono normalmente utilizzabili come GPIO. GPIO12 e GPIO15 restano comunque soggetti alle precauzioni di strapping descritte sopra.

## ADC, Wi-Fi e funzioni alternative

### ADC1 e ADC2

Sul classico ESP32, le letture analogiche sui pin ADC2 non sono normalmente disponibili mentre il Wi-Fi è in uso. Questo limite riguarda **l'uso analogico ADC2**: non impedisce di usare gli stessi pin come normali ingressi/uscite digitali per protocolli come I2C o OneWire.

| Gruppo | GPIO esposti su questa scheda | Nota |
|---|---|---|
| ADC1 | 32, 33, 34, 35, 36, 39 | Preferibili per ingressi analogici quando si usa anche il Wi-Fi. 34, 35, 36 e 39 sono solo ingresso. |
| ADC2 | 2, 4, 12, 13, 14, 15, 25, 26, 27 | Le letture analogiche possono entrare in conflitto con il Wi-Fi. L'uso digitale resta possibile. |

### Altre funzioni utili

- DAC integrato: GPIO25 e GPIO26.
- Touch capacitivo: GPIO4, GPIO2, GPIO15, GPIO13, GPIO12, GPIO14, GPIO27, GPIO33 e GPIO32 (con la numerazione touch del chip).
- SPI VSPI comunemente usato: SCK = GPIO18, MISO = GPIO19, MOSI = GPIO23, CS = GPIO5. GPIO5 resta un pin di strapping, quindi va valutato con attenzione durante il reset.
- I2C predefinito sul Generic ESP32: SDA = GPIO21, SCL = GPIO22. I pin possono essere rimappati.

## Configurazione consigliata per questo progetto

Per iniziare con I2C e OneWire, una configurazione semplice e senza pin di strapping è:

| Protocollo | Segnale | Serigrafia | GPIO |
|---|---|---|---:|
| I2C | SDA | `D32` | 32 |
| I2C | SCL | `D33` | 33 |
| OneWire | DATA | `D4` | 4 |

Motivi:

- GPIO32 e GPIO33 sono GPIO bidirezionali e appartengono ad ADC1, utile se in futuro si leggono anche segnali analogici con Wi-Fi attivo.
- GPIO4 è un GPIO bidirezionale normale e non è uno strapping pin.
- Si evitano D2, D5, D12 e D15, più delicati durante l'avvio.

### Esempio Arduino IDE

```cpp
#include <Wire.h>
#include <OneWire.h>

constexpr uint8_t I2C_SDA_PIN = 32;
constexpr uint8_t I2C_SCL_PIN = 33;
constexpr uint8_t ONEWIRE_DATA_PIN = 4;

OneWire oneWire(ONEWIRE_DATA_PIN);

void setup() {
  Serial.begin(115200);

  // Wire.begin(SDA, SCL)
  Wire.begin(I2C_SDA_PIN, I2C_SCL_PIN);
}

void loop() {
}
```

Per usare un sensore DS18B20, si può aggiungere anche la libreria `DallasTemperature` e creare l'oggetto `DallasTemperature` associato a `oneWire`.

### Collegamenti elettrici

**I2C:**

- SDA del modulo → D32 / GPIO32
- SCL del modulo → D33 / GPIO33
- GND del modulo → GND ESP32
- Pull-up di SDA e SCL verso **3,3 V**. Molti moduli I2C le integrano già: controllare la scheda del sensore/display prima di aggiungerne altre.

**OneWire con DS18B20 alimentato normalmente:**

- DATA → D4 / GPIO4
- VDD → 3V3
- GND → GND
- Resistenza pull-up tipica da **4,7 kΩ** tra DATA e 3V3, salvo che sia già presente sul modulo.

`Wire.begin(SDA, SCL)` imposta i pin I2C personalizzati nell'Arduino-ESP32. L'ordine degli argomenti è **SDA prima, SCL dopo**.

## Regole elettriche importanti

1. I GPIO dell'ESP32 lavorano a logica **3,3 V**. Non collegare direttamente segnali a 5 V: usare un level shifter o un circuito di adattamento quando necessario.
2. La massa (GND) dell'ESP32 e quella dei moduli collegati devono essere in comune.
3. Non confondere `VIN`, `3V3` e GPIO: sono collegamenti di alimentazione, non pin per segnali digitali.
4. Non sovraccaricare il pin 3V3: la corrente disponibile dipende dal regolatore e dall'alimentazione della scheda.
5. Quando un circuito è collegato a un pin di strapping, verificare sempre il livello del pin durante accensione e reset, non soltanto durante il normale funzionamento.
6. Se un sensore o un display I2C ha pull-up verso 5 V, non collegarlo direttamente alle linee SDA/SCL dell'ESP32.

## Riferimenti

Le caratteristiche del chip sono state confrontate con la documentazione Espressif. Le serigrafie e l'ordine fisico dei contatti sono stati ricavati dalla foto della scheda allegata al progetto.

- [Espressif — ESP32 GPIO & RTC GPIO](https://docs.espressif.com/projects/esp-idf/en/stable/esp32/api-reference/peripherals/gpio.html) — tabella GPIO, pin di strapping, pin solo ingresso, JTAG, ADC2 e Wi-Fi.
- [Espressif — ESP32 Series Datasheet (PDF)](https://documentation.espressif.com/ESP32_datasheet_en.pdf) — funzioni dei pin, configurazione di boot, GPIO e caratteristiche elettriche.
- [Espressif — ESP32-WROOM-32 Datasheet (PDF)](https://www.espressif.com/sites/default/files/documentation/esp32-wroom-32_datasheet_en.pdf) — pinout del modulo WROOM-32 e segnali GPIO16/GPIO17.
- [Arduino-ESP32 — I2C API](https://docs.espressif.com/projects/arduino-esp32/en/latest/libraries/i2c.html) — `Wire`, pin I2C predefiniti e configurazione dei pin SDA/SCL.
- [Espressif — GPIO Matrix and Pin Mux](https://docs.espressif.com/projects/arduino-esp32/en/latest/tutorials/io_mux.html) — possibilità di assegnare le periferiche a GPIO alternativi.
- [Espressif Component Registry — OneWire example](https://components.espressif.com/components/esp-idf-lib/onewire/examples/default) — esempio OneWire/DS18B20 e pull-up sul bus.

---

**Nota sulla revisione hardware:** le DevKit V1 compatibili possono avere differenze nel regolatore, nel convertitore USB-seriale e nel modulo ESP32 montato. Le tabelle descrivono i segnali chiaramente leggibili nella foto e le funzioni del classico ESP32. Per GPIO16/GPIO17 e per la linea VIN, verificare sempre il codice del modulo e la revisione concreta della scheda.
