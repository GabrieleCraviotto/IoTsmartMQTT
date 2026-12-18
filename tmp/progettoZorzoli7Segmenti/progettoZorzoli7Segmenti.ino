// Pin delle 4 cifre (da sinistra a destra: D1, D2, D3, D4)
const int PIN_CIFRE[4] = {13, 12, 11, 10};

// Pin dei 7 segmenti: {A, B, C, D, E, F, G}
const int PIN_SEGMENTI[7] = {2, 3, 4, 5, 6, 7, 8};
const int PIN_DP = 9; // Punto decimale

// Pin dei pulsanti (collegati tra il pin Arduino e GND)
const int BTN_MENO     = A0; // Sinistro: Meno (-)
const int BTN_PIU      = A1; // Destro: Più (+)
const int BTN_CENTRALE = A2; // Centrale: Conferma / Reset / Programmazione

// Imposta a true se il display è ad ANODO COMUNE, false se a CATODO COMUNE
const bool ANODO_COMUNE = false;

// Tabella cifre 0-9: {A, B, C, D, E, F, G}
const byte CIFRE[10][7] = {
  {1, 1, 1, 1, 1, 1, 0}, // 0
  {0, 1, 1, 0, 0, 0, 0}, // 1
  {1, 1, 0, 1, 1, 0, 1}, // 2
  {1, 1, 1, 1, 0, 0, 1}, // 3
  {0, 1, 1, 0, 0, 1, 1}, // 4
  {1, 0, 1, 1, 0, 1, 1}, // 5
  {1, 0, 1, 1, 1, 1, 1}, // 6
  {1, 1, 1, 0, 0, 0, 0}, // 7
  {1, 1, 1, 1, 1, 1, 1}, // 8
  {1, 1, 1, 1, 0, 1, 1}  // 9
};

// Scritte del menu iniziale a 4 lettere:
// 0 = "FILA" (Contafila)
// 1 = "Cron" (Cronometro)
// 2 = "dAtA" (Datario)
const byte VOCI_MENU[3][4][7] = {
  { // FILA
    {1, 0, 0, 0, 1, 1, 1}, // F
    {0, 1, 1, 0, 0, 0, 0}, // I
    {0, 0, 0, 1, 1, 1, 0}, // L
    {1, 1, 1, 0, 1, 1, 1}  // A
  },
  { // Cron
    {1, 0, 0, 1, 1, 1, 0}, // C
    {0, 0, 0, 0, 1, 0, 1}, // r
    {0, 0, 1, 1, 1, 0, 1}, // o
    {0, 0, 1, 0, 1, 0, 1}  // n
  },
  { // dAtA
    {0, 1, 1, 1, 1, 0, 1}, // d
    {1, 1, 1, 0, 1, 1, 1}, // A
    {0, 0, 0, 1, 1, 1, 1}, // t
    {1, 1, 1, 0, 1, 1, 1}  // A
  }
};

// Stato generale del sistema:
// 0 = Menu di scelta iniziale
// 1 = Contafila
// 2 = Cronometro
// 3 = Datario
int statoSistema = 0;
int voceMenu = 0; // 0 = FILA, 1 = Cron, 2 = dAtA

// --- Variabili CONTAFILA ---
int contatoreFila = 0;

// --- Variabili CRONOMETRO ---
// 60.000 decimi = 100 minuti (0.00.0 -> 9.59.9, poi 10.00 -> 99.59)
unsigned long decimiTotali = 0;
bool cronoAttivo = false;
unsigned long ultimoDecimoMs = 0;

// --- Variabili DATARIO ---
int giorno = 21;
int mese   = 11;
int modData = 0; // 0 = Normale, 1 = Imposta Giorno, 2 = Imposta Mese
unsigned long ultimoGiornoMs = 0;
const unsigned long MS_IN_UN_GIORNO = 86400000UL;

// Buffer delle 4 cifre numeriche da mostrare
int cifreDisplay[4] = {0, 0, 0, 0};

// Gestione pulsanti
int precMeno     = HIGH;
int precPiu      = HIGH;
int precCentrale = HIGH;
unsigned long ultimoClick = 0;
unsigned long inizioPressioneCentrale = 0;
bool azioneLungaEseguita = false;
bool comboMenuAttiva = false;
const unsigned long DEBOUNCE_MS = 50;

// Gestione multiplexing
int cifraCorrente = 0;
unsigned long ultimoRefresh = 0;
const unsigned long TEMPO_CIFRA_US = 2500;

void setup() {
  for (int i = 0; i < 4; i++) {
    pinMode(PIN_CIFRE[i], OUTPUT);
    digitalWrite(PIN_CIFRE[i], ANODO_COMUNE ? LOW : HIGH);
  }

  for (int s = 0; s < 7; s++) {
    pinMode(PIN_SEGMENTI[s], OUTPUT);
  }
  pinMode(PIN_DP, OUTPUT);
  digitalWrite(PIN_DP, ANODO_COMUNE ? HIGH : LOW);

  pinMode(BTN_MENO, INPUT_PULLUP);
  pinMode(BTN_PIU, INPUT_PULLUP);
  pinMode(BTN_CENTRALE, INPUT_PULLUP);
}

void loop() {
  // 1. Aggiorna sempre il display in multiplexing
  aggiornaMultiplexing();

  // 2. Logica temporale in background per Cronometro e Datario
  if (statoSistema == 2 && cronoAttivo) {
    if (millis() - ultimoDecimoMs >= 100) {
      ultimoDecimoMs += 100;
      decimiTotali = (decimiTotali + 1) % 60000UL;
      aggiornaBufferCrono();
    }
  } else if (statoSistema == 3 && modData == 0) {
    if (millis() - ultimoGiornoMs >= MS_IN_UN_GIORNO) {
      ultimoGiornoMs += MS_IN_UN_GIORNO;
      giorno++;
      if (giorno > giorniNelMese(mese)) {
        giorno = 1;
        mese = (mese % 12) + 1;
      }
      aggiornaBufferData();
    }
  }

  // 3. Lettura pulsanti
  int lettMeno     = digitalRead(BTN_MENO);
  int lettPiu      = digitalRead(BTN_PIU);
  int lettCentrale = digitalRead(BTN_CENTRALE);

  // --- Combinazione: tutti e 3 i pulsanti premuti insieme -> Torna al menu ---
  if (lettMeno == LOW && lettPiu == LOW && lettCentrale == LOW) {
    if (!comboMenuAttiva) {
      comboMenuAttiva = true;
      azioneLungaEseguita = true;
      cronoAttivo = false;
      modData = 0;
      statoSistema = 0;
    }
    precMeno = lettMeno;
    precPiu = lettPiu;
    precCentrale = lettCentrale;
    return;
  }

  // Attende il rilascio completo dei 3 pulsanti prima di accettare nuovi comandi
  if (comboMenuAttiva) {
    if (lettMeno == HIGH && lettPiu == HIGH && lettCentrale == HIGH) {
      comboMenuAttiva = false;
      ultimoClick = millis();
    }
    precMeno = lettMeno;
    precPiu = lettPiu;
    precCentrale = lettCentrale;
    return;
  }

  // --- Pulsante PIÙ (A1) ---
  if (lettPiu == LOW && precPiu == HIGH && (millis() - ultimoClick > DEBOUNCE_MS)) {
    ultimoClick = millis();
    if (statoSistema == 0) {
      voceMenu = (voceMenu + 1) % 3; // Scorre menu avanti
    } else if (statoSistema == 1) {
      contatoreFila = (contatoreFila + 1) % 10000;
      aggiornaBufferFila();
    } else if (statoSistema == 2) {
      if (!cronoAttivo) {
        cronoAttivo = true;
        ultimoDecimoMs = millis();
      }
    } else if (statoSistema == 3) {
      if (modData == 1) {
        int maxG = giorniNelMese(mese);
        giorno = (giorno % maxG) + 1;
        aggiornaBufferData();
      } else if (modData == 2) {
        mese = (mese % 12) + 1;
        int maxG = giorniNelMese(mese);
        if (giorno > maxG) giorno = maxG;
        aggiornaBufferData();
      }
    }
  }

  // --- Pulsante MENO (A0) ---
  if (lettMeno == LOW && precMeno == HIGH && (millis() - ultimoClick > DEBOUNCE_MS)) {
    ultimoClick = millis();
    if (statoSistema == 0) {
      voceMenu = (voceMenu + 2) % 3; // Scorre menu indietro
    } else if (statoSistema == 1) {
      contatoreFila = (contatoreFila - 1 + 10000) % 10000;
      aggiornaBufferFila();
    } else if (statoSistema == 2) {
      cronoAttivo = false; // Stop / Pausa
    } else if (statoSistema == 3) {
      if (modData == 1) {
        int maxG = giorniNelMese(mese);
        giorno = (giorno == 1) ? maxG : giorno - 1;
        aggiornaBufferData();
      } else if (modData == 2) {
        mese = (mese == 1) ? 12 : mese - 1;
        int maxG = giorniNelMese(mese);
        if (giorno > maxG) giorno = maxG;
        aggiornaBufferData();
      }
    }
  }

  // --- Pulsante CENTRALE (A2): click breve = azione | pressione 1,5s = torna al menu ---
  if (lettCentrale == LOW && precCentrale == HIGH) {
    inizioPressioneCentrale = millis();
    azioneLungaEseguita = false;
  }

  if (lettCentrale == LOW && statoSistema != 0 && !azioneLungaEseguita) {
    if (millis() - inizioPressioneCentrale >= 1500) {
      azioneLungaEseguita = true;
      cronoAttivo = false;
      modData = 0;
      statoSistema = 0; // Torna al menu di scelta
    }
  }

  if (lettCentrale == HIGH && precCentrale == LOW) {
    if (!azioneLungaEseguita && (millis() - inizioPressioneCentrale >= DEBOUNCE_MS)) {
      if (statoSistema == 0) {
        // Conferma scelta dal menu
        statoSistema = voceMenu + 1;
        if (statoSistema == 1) aggiornaBufferFila();
        if (statoSistema == 2) aggiornaBufferCrono();
        if (statoSistema == 3) {
          ultimoGiornoMs = millis();
          aggiornaBufferData();
        }
      } else if (statoSistema == 1) {
        contatoreFila = 0;
        aggiornaBufferFila();
      } else if (statoSistema == 2) {
        cronoAttivo = false;
        decimiTotali = 0;
        aggiornaBufferCrono();
      } else if (statoSistema == 3) {
        modData = (modData + 1) % 3;
        if (modData == 0) ultimoGiornoMs = millis();
      }
    }
  }

  precMeno     = lettMeno;
  precPiu      = lettPiu;
  precCentrale = lettCentrale;
}

int giorniNelMese(int m) {
  const int giorni[12] = {31, 28, 31, 30, 31, 30, 31, 31, 30, 31, 30, 31};
  return giorni[m - 1];
}

void aggiornaBufferFila() {
  cifreDisplay[0] = (contatoreFila / 1000) % 10;
  cifreDisplay[1] = (contatoreFila / 100) % 10;
  cifreDisplay[2] = (contatoreFila / 10) % 10;
  cifreDisplay[3] = contatoreFila % 10;
}

void aggiornaBufferCrono() {
  int secTot = decimiTotali / 10;
  int sec = secTot % 60;
  int min = secTot / 60;

  if (decimiTotali < 6000) {
    // Sotto i 10 minuti (0.00.0 -> 9.59.9): formato M.SS.d
    int d = decimiTotali % 10;
    cifreDisplay[0] = min;
    cifreDisplay[1] = sec / 10;
    cifreDisplay[2] = sec % 10;
    cifreDisplay[3] = d;
  } else {
    // Dai 10 minuti in poi (10.00 -> 99.59): formato MM.SS
    cifreDisplay[0] = min / 10;
    cifreDisplay[1] = min % 10;
    cifreDisplay[2] = sec / 10;
    cifreDisplay[3] = sec % 10;
  }
}

void aggiornaBufferData() {
  cifreDisplay[0] = giorno / 10;
  cifreDisplay[1] = giorno % 10;
  cifreDisplay[2] = mese / 10;
  cifreDisplay[3] = mese % 10;
}

void aggiornaMultiplexing() {
  if (micros() - ultimoRefresh >= TEMPO_CIFRA_US) {
    ultimoRefresh = micros();

    // Spegni tutte le cifre prima di aggiornare i segmenti
    for (int i = 0; i < 4; i++) {
      digitalWrite(PIN_CIFRE[i], ANODO_COMUNE ? LOW : HIGH);
    }

    // Lampeggio cifre in programmazione Datario
    if (statoSistema == 3 && ((millis() / 300) % 2 == 1)) {
      if ((modData == 1 && (cifraCorrente == 0 || cifraCorrente == 1)) ||
          (modData == 2 && (cifraCorrente == 2 || cifraCorrente == 3))) {
        cifraCorrente = (cifraCorrente + 1) % 4;
        return;
      }
    }

    // Imposta i 7 segmenti (lettere nel menu, numeri nelle 3 funzioni)
    for (int s = 0; s < 7; s++) {
      bool acceso;
      if (statoSistema == 0) {
        acceso = VOCI_MENU[voceMenu][cifraCorrente][s];
      } else {
        int val = cifreDisplay[cifraCorrente];
        acceso = CIFRE[val][s];
      }
      if (ANODO_COMUNE) acceso = !acceso;
      digitalWrite(PIN_SEGMENTI[s], acceso ? HIGH : LOW);
    }

    // Gestione punto decimale
    bool puntoAcceso = false;
    if (statoSistema == 2) {
      if (decimiTotali < 6000) {
        puntoAcceso = (cifraCorrente == 0 || cifraCorrente == 2); // M.SS.d
      } else {
        puntoAcceso = (cifraCorrente == 1); // MM.SS
      }
    } else if (statoSistema == 3) {
      puntoAcceso = (cifraCorrente == 1); // GG.MM
    }
    if (ANODO_COMUNE) puntoAcceso = !puntoAcceso;
    digitalWrite(PIN_DP, puntoAcceso ? HIGH : LOW);

    // Accendi la cifra corrente
    digitalWrite(PIN_CIFRE[cifraCorrente], ANODO_COMUNE ? HIGH : LOW);

    cifraCorrente = (cifraCorrente + 1) % 4;
  }
}