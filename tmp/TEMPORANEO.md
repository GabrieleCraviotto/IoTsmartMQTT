# Documento temporaneo generale

> Appena si ha finito con una cosa, eliminarla!

## Ragionamento sui [shift register](https://it.wikipedia.org/wiki/Registro_a_scorrimento)

Devo ancora valutare se i collaboratori gli potranno usare.

Bisogna ragionare anche pensando a quali modelli abbiamo perché ad esempio i led argb richedono PWM.

## Implementare [mDNS](https://en.wikipedia.org/wiki/Multicast_DNS)?

Possibilmente sì, peró va inserito nello standard IoTsmartMQTT.

## Da aggiungere nella sezione adeguata:

Tutte le schede indipendentemente dal loro ruolo dovranno avere:

- 1 esp32: Componente principale di ogni scheda;
- 1 pulsante tattile: Alternanza ciclica attivo/disattivo della logica `loop()`;
- 1 led rgb: `Verde` se la logica `loop()` é attiva, `Giallo` se disattiva, `Rosso` se disattiva per errore interno nel firmware.

## Link per Samuele Ciolini

- https://github.com/thomasnordquist/MQTT-Explorer
- https://mqtt-explorer.com/