# Schema elettrico

Gli ESP32 #1 (broker) e #5 (universal subscriber) non hanno componenti esterni: servono solo l'alimentazione USB e il Wi-Fi. Le schede #2, #3 e #4 comunicano tra loro solo via MQTT, quindi non serve alcun collegamento elettrico tra una breadboard e l'altra. Il GND comune va fatto solo tra la scheda e i componenti della propria breadboard.

NOTA: i pin GPIO sono quelli di riferimento del progetto e devono coincidere con le costanti definite nei firmware in `src/`.

| Scheda | Componente | Segnale | Pin ESP32 |
| --- | --- | --- | --- |
| #2 | Striscia WS2812B | DIN (tramite R1) | GPIO18 |
| #3 | Buzzer passivo | (+) (tramite R2) | GPIO25 |
| #4 | LCD I2C | SDA | GPIO21 |
| #4 | LCD I2C | SCL | GPIO22 |

Legenda: `+` = nodo (collegamento), `|` che attraversa una linea = nessun contatto.

## ESP32 #2 - Striscia LED ARGB (WS2812B)

```text
 ESP32 #2                                            Striscia WS2812B
+------------+                                       +--------------+
| GPIO18     |-----------[ R1 330 ohm ]------------->| DIN          |
|            |                                       |              |
| VIN (5V)   |---------------------+-----------------| +5V          |
|            |                     |                 |              |
| GND        |-------------+-------|-----------------| GND          |
+------------+             |       |                 +--------------+
                           |      ---  C1 1000 uF / 10 V
                           |      ---  (+ in alto, verso +5V)
                           |       |
                           +-------+
```

## ESP32 #3 - Buzzer passivo

```text
 ESP32 #3                                            Buzzer passivo
+------------+                                       +--------------+
| GPIO25     |-----------[ R2 100 ohm ]------------->| (+)          |
|            |                                       |              |
| GND        |---------------------------------------| (-)          |
+------------+                                       +--------------+
```

## ESP32 #4 - Display LCD 16x2 con modulo I2C

```text
 ESP32 #4                                            LCD + modulo I2C
+------------+                                       +--------------+
| GPIO21 SDA |-------------------------------------->| SDA          |
| GPIO22 SCL |-------------------------------------->| SCL          |
| VIN (5V)   |-------------------------------------->| VCC          |
| GND        |---------------------------------------| GND          |
+------------+                                       +--------------+
```

Indirizzo I2C tipico del modulo: `0x27` (in alcuni casi `0x3F`).

## Note sul circuito

- **Buzzer:** deve essere passivo, perché il progetto prevede la frequenza variabile (topic `frequenza`). Un buzzer attivo emette una sola nota fissa. R2 limita la corrente: per buzzer magnetici o con assorbimento superiore a circa 12 mA va usato un transistor NPN come driver.
- **Striscia LED:** con più di pochi LED non alimentarla dal pin VIN dell'ESP32 (ogni LED a piena luce assorbe fino a circa 60 mA). Usare un alimentatore 5 V esterno, collegando il suo GND al GND dell'ESP32. C1 va montato il più vicino possibile all'ingresso della striscia.
- **Livelli logici:** il segnale dati dell'ESP32 è a 3.3 V, mentre la WS2812B alimentata a 5 V richiede formalmente almeno circa 3.5 V. Spesso funziona lo stesso con cavi corti, ma per un risultato affidabile è consigliato un level shifter (74HCT125) tra GPIO18 e DIN.
- **LCD:** il modulo I2C è alimentato a 5 V e di norma ha le resistenze di pull-up verso 5 V, quindi SDA e SCL possono arrivare a 5 V su pin che non lo tollerano. Funziona nella maggior parte dei casi, ma per un montaggio sicuro usare un level shifter I2C bidirezionale.

## Componenti aggiuntivi

- 1 x resistenza da 330 ohm (R1, linea dati LED)
- 1 x resistenza da 100 ohm (R2, buzzer)
- 1 x condensatore elettrolitico da 1000 uF / 10 V (C1, alimentazione LED)
- Level shifter 3.3 V -> 5 V, ad esempio 74HCT125 (consigliato, vedi note)
- Buzzer passivo, striscia WS2812B, LCD 16x2 con modulo I2C (PCF8574)
