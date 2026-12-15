// ESP32 #5 - Universal Subscriber (ControlloreSTATO)
//
// Si iscrive a tutti i topic MQTT con la wildcard "#", tiene in RAM l'ultimo
// stato di ogni componente e lo mostra nella dashboard web (pagina.h).
//
// Endpoint HTTP:
//   GET /          dashboard (pagina.h)
//   GET /stato     JSON con tutti gli stati ricevuti
//   GET /refresh   ?componente=led&id=1&dato=color
//                  pubblica la richiesta di aggiornamento sul topic dello stato
//
// Topic memorizzati (tutto il resto viene ignorato):
//   <componente>/<id>/state/<dato>
//   <componente>/<id>/status

#include <WiFi.h>
#include <WebServer.h>
#include <ESPmDNS.h>
#include <PubSubClient.h>
#include "pagina.h"

// ====================== CONFIGURAZIONE ======================
const char* WIFI_SSID      = "ESP32_MQTT";
const char* WIFI_PASS      = "12345678";
const char* BROKER_HOST    = "192.168.4.1";   // IP dell'ESP32 #1 (broker)
const uint16_t BROKER_PORT = 1883;

const char* HOSTNAME       = "esp32-stato";   // http://esp32-stato.local
const char* CLIENT_ID      = "esp32-universal-1";
const char* TOPIC_STATUS   = "universal/1/status";

// Payload pubblicato dal tasto "Aggiorna". Viene ignorato quando ci torna
// indietro dal broker, cosi' non sovrascrive il valore salvato.
const char* REFRESH_PAYLOAD = "__refresh__";
// ============================================================

const int MAX_ENTRIES = 64;
const size_t LEN_TOPIC  = 64;
const size_t LEN_COMP   = 16;
const size_t LEN_ID     = 8;
const size_t LEN_DATO   = 24;
const size_t LEN_VALORE = 64;

// Una riga del database: l'ultimo valore ricevuto su un topic di stato.
struct Entry {
    char topic[LEN_TOPIC];
    char componente[LEN_COMP];
    char id[LEN_ID];
    char dato[LEN_DATO];
    char valore[LEN_VALORE];
    unsigned long aggiornato;   // millis() dell'ultimo messaggio
    bool usata;
};

Entry db[MAX_ENTRIES];

WiFiClient wifiClient;
PubSubClient mqtt(wifiClient);
WebServer server(80);

unsigned long ultimoTentativoMqtt = 0;

// ---------------- Database ----------------

bool copiaCampo(char* dest, size_t capacita, const char* src, size_t len) {
    if (len == 0 || len >= capacita) return false;
    memcpy(dest, src, len);
    dest[len] = '\0';
    return true;
}

// Scompone il topic in componente / id / dato.
//   <comp>/<id>/status        -> dato = "status"
//   <comp>/<id>/state/<dato>  -> dato = <dato>
// Restituisce false se il topic non e' uno stato o non ci sta nei buffer.
bool leggiTopic(const char* topic, Entry& e) {
    if (strlen(topic) >= LEN_TOPIC) return false;

    const char* s1 = strchr(topic, '/');
    if (s1 == nullptr) return false;
    const char* s2 = strchr(s1 + 1, '/');
    if (s2 == nullptr) return false;

    const char* resto = s2 + 1;
    const char* dato;
    if (strcmp(resto, "status") == 0) {
        dato = resto;
    } else if (strncmp(resto, "state/", 6) == 0 && resto[6] != '\0') {
        dato = resto + 6;
    } else {
        return false;
    }

    if (!copiaCampo(e.componente, sizeof(e.componente), topic, s1 - topic)) return false;
    if (!copiaCampo(e.id, sizeof(e.id), s1 + 1, s2 - (s1 + 1))) return false;
    if (!copiaCampo(e.dato, sizeof(e.dato), dato, strlen(dato))) return false;
    strlcpy(e.topic, topic, sizeof(e.topic));
    return true;
}

// Inserisce la riga o aggiorna quella con lo stesso topic.
void salvaStato(const Entry& e) {
    Entry* libera = nullptr;

    for (int i = 0; i < MAX_ENTRIES; i++) {
        if (!db[i].usata) {
            if (libera == nullptr) libera = &db[i];
        } else if (strcmp(db[i].topic, e.topic) == 0) {
            db[i] = e;
            return;
        }
    }

    if (libera == nullptr) {
        Serial.printf("Database pieno, scartato: %s\n", e.topic);
        return;
    }
    *libera = e;
}

Entry* cercaStato(const char* componente, const char* id, const char* dato) {
    for (int i = 0; i < MAX_ENTRIES; i++) {
        if (db[i].usata
            && strcmp(db[i].componente, componente) == 0
            && strcmp(db[i].id, id) == 0
            && strcmp(db[i].dato, dato) == 0) {
            return &db[i];
        }
    }
    return nullptr;
}

// ---------------- MQTT ----------------

void onMessage(char* topic, byte* payload, unsigned int len) {
    Entry e;
    if (!leggiTopic(topic, e)) return;   // non e' uno stato

    size_t n = (len < LEN_VALORE - 1) ? len : LEN_VALORE - 1;
    memcpy(e.valore, payload, n);
    e.valore[n] = '\0';

    if (strcmp(e.valore, REFRESH_PAYLOAD) == 0) return;   // nostra richiesta di refresh

    e.aggiornato = millis();
    e.usata = true;
    salvaStato(e);
}

// Tentativo di connessione senza bloccare il web server per piu' di qualche secondo.
void gestisciMqtt() {
    if (mqtt.connected()) {
        mqtt.loop();
        return;
    }

    if (ultimoTentativoMqtt != 0 && millis() - ultimoTentativoMqtt < 3000) return;
    ultimoTentativoMqtt = millis();

    Serial.print("Connessione al broker MQTT... ");
    // LWT: "offline" retained, QoS 1
    if (mqtt.connect(CLIENT_ID, nullptr, nullptr, TOPIC_STATUS, 1, true, "offline")) {
        Serial.println("OK");
        mqtt.subscribe("#", 1);
        mqtt.publish(TOPIC_STATUS, "online", true);
    } else {
        Serial.printf("fallita (rc=%d)\n", mqtt.state());
    }
}

// ---------------- Web server ----------------

// Il valore arriva da MQTT e puo' contenere qualsiasi carattere:
// va sempre escapato per non rompere il JSON.
void aggiungiTestoJson(String& out, const char* s) {
    for (; *s; s++) {
        unsigned char c = (unsigned char)*s;
        if (c == '"' || c == '\\') {
            out += '\\';
            out += (char)c;
        } else if (c < 0x20) {
            char buf[7];
            snprintf(buf, sizeof(buf), "\\u%04x", c);
            out += buf;
        } else {
            out += (char)c;
        }
    }
}

void aggiungiCampoJson(String& out, const char* nome, const char* valore) {
    out += '"';
    out += nome;
    out += "\":\"";
    aggiungiTestoJson(out, valore);
    out += '"';
}

void handleRoot() {
    server.send_P(200, "text/html; charset=utf-8", paginaHTML);
}

void handleStato() {
    String json;
    json.reserve(2048);
    json += '[';

    unsigned long ora = millis();
    bool primo = true;

    for (int i = 0; i < MAX_ENTRIES; i++) {
        if (!db[i].usata) continue;
        if (!primo) json += ',';
        primo = false;

        json += '{';
        aggiungiCampoJson(json, "componente", db[i].componente);
        json += ',';
        aggiungiCampoJson(json, "id", db[i].id);
        json += ',';
        aggiungiCampoJson(json, "dato", db[i].dato);
        json += ',';
        aggiungiCampoJson(json, "valore", db[i].valore);
        json += ",\"eta\":";
        json += String((ora - db[i].aggiornato) / 1000UL);
        json += '}';
    }

    json += ']';
    server.sendHeader("Cache-Control", "no-store");
    server.send(200, "application/json; charset=utf-8", json);
}

// Pubblica la richiesta solo per stati gia' presenti nel database: la pagina
// non e' autenticata, quindi non si accetta un topic arbitrario dal client.
void handleRefresh() {
    if (!server.hasArg("componente") || !server.hasArg("id") || !server.hasArg("dato")) {
        server.send(400, "text/plain", "parametri mancanti");
        return;
    }

    Entry* e = cercaStato(server.arg("componente").c_str(),
                          server.arg("id").c_str(),
                          server.arg("dato").c_str());
    if (e == nullptr) {
        server.send(404, "text/plain", "stato sconosciuto");
        return;
    }
    if (!mqtt.connected()) {
        server.send(503, "text/plain", "broker non raggiungibile");
        return;
    }

    // retained = false: altrimenti la richiesta sostituirebbe lo stato retained
    mqtt.publish(e->topic, REFRESH_PAYLOAD, false);
    Serial.printf("Richiesta di aggiornamento su %s\n", e->topic);
    server.send(200, "text/plain", "ok");
}

// ---------------- Wi-Fi ----------------

void connectWifi() {
    WiFi.mode(WIFI_STA);
    WiFi.setHostname(HOSTNAME);
    WiFi.setAutoReconnect(true);
    WiFi.begin(WIFI_SSID, WIFI_PASS);

    Serial.print("Connessione Wi-Fi");
    while (WiFi.status() != WL_CONNECTED) {
        delay(500);
        Serial.print(".");
    }
    Serial.println();
    Serial.print("IP: ");
    Serial.println(WiFi.localIP());
}

// ---------------- Setup / Loop ----------------

void setup() {
    Serial.begin(115200);

    connectWifi();

    if (MDNS.begin(HOSTNAME)) {
        MDNS.addService("http", "tcp", 80);
    }

    mqtt.setServer(BROKER_HOST, BROKER_PORT);
    mqtt.setBufferSize(512);
    mqtt.setSocketTimeout(2);
    mqtt.setCallback(onMessage);

    server.on("/", handleRoot);
    server.on("/stato", handleStato);
    server.on("/refresh", handleRefresh);
    server.begin();
}

void loop() {
    if (WiFi.status() != WL_CONNECTED) return;   // la riconnessione e' automatica

    gestisciMqtt();
    server.handleClient();
}
