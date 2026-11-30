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
#include "pagina.h"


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