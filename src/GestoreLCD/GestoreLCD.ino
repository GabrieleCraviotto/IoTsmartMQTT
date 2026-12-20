
#include <WiFi.h>
#include <Wire.h>
#include <PubSubClient.h>
#include <LiquidCrystal_I2C.h>

// ====================== CONFIGURAZIONE ======================
const char* WIFI_SSID = "A25 di Paolo";
const char* WIFI_PASS = "irnitorinco99";
const char* BROKER_HOST = "192.168.4.1";     // IP dell'ESP32 #1 (broker)
const uint16_t BROKER_PORT = 1883;

const int     LCD_ID = 1;             // {id} del dispositivo
const uint8_t LCD_ADDR = 0x27;    // spesso 0x27 oppure 0x3F
const uint8_t LCD_COLS = 16;
const uint8_t LCD_ROWS = 2;
// ============================================================

#define SDA_PIN 21
#define SCL_PIN 22

LiquidCrystal_I2C lcd(LCD_ADDR, LCD_COLS, LCD_ROWS);

// ---------------- Piccolo wrapper MQTT con callback per topic ----------------
typedef void (*MessageCallback)(const char* topic, const char* payload);

class MqttSubscriber {
public:
    MqttSubscriber(Client& net) : _client(net) {}

    void begin(const char* host, uint16_t port, const char* clientId,
        const char* willTopic, const char* willMsg) {
        _client.setServer(host, port);
        _client.setBufferSize(256);
        _client.setCallback([](char* topic, byte* payload, unsigned int len) {
            instance->dispatch(topic, payload, len);
        });
        instance = this;
        _clientId    = clientId;
        _willTopic = willTopic;
        _willMsg     = willMsg;
    }

    // Registra callback (e sottoscrive subito se già connesso)
    bool subscribe(const char* topic, MessageCallback cb) {
        if (_count >= MAX_SUBS) return false;
        _subs[_count].topic = topic;
        _subs[_count].cb = cb;
        _count++;
        if (_client.connected()) _client.subscribe(topic, 1);    // QoS 1 per i comandi
        return true;
    }

    bool publish(const char* topic, const char* payload, bool retained = true) {
        return _client.publish(topic, payload, retained);
    }

    bool connected() { return _client.connected(); }
    void setOnConnect(void (*fn)()) { _onConnect = fn; }

    void loop() {
        if (!_client.connected()) reconnect();
        _client.loop();
    }

private:
    static const int MAX_SUBS = 8;
    struct Sub { String topic; MessageCallback cb; };

    PubSubClient _client;
    Sub _subs[MAX_SUBS];
    int _count = 0;
    String _clientId, _willTopic, _willMsg;
    unsigned long _lastTry = 0;
    void (*_onConnect)() = nullptr;
    static MqttSubscriber* instance;

    void reconnect() {
        if (millis() - _lastTry < 3000 && _lastTry != 0) return;
        _lastTry = millis();
        Serial.print("Connessione al broker MQTT... ");
        // LWT: "offline" retained, QoS 1
        if (_client.connect(_clientId.c_str(), nullptr, nullptr,
            _willTopic.c_str(), 1, true, _willMsg.c_str())) {
            Serial.println("OK");
            for (int i = 0; i < _count; i++) _client.subscribe(_subs[i].topic.c_str(), 1);
            if (_onConnect) _onConnect();
        } else {
            Serial.printf("fallita (rc=%d)\n", _client.state());
        }
    }

    void dispatch(char* topic, byte* payload, unsigned int len) {
        // Validazione: lunghezza compatibile col buffer
        if (len == 0 || len > 128) {
            Serial.printf("Payload scartato (lunghezza %u)\n", len);
            return;
        }
        char msg[129];
        memcpy(msg, payload, len);
        msg[len] = '\0';
        for (int i = 0; i < _count; i++) {
            if (_subs[i].topic == topic) {
                _subs[i].cb(topic, msg);
                return;
            }
        }
        Serial.printf("Topic non riconosciuto: %s\n", topic);
    }
};
MqttSubscriber* MqttSubscriber::instance = nullptr;

// ---------------- Oggetti globali ----------------
WiFiClient wifiClient;
MqttSubscriber mqtt(wifiClient);

char topicSetText[48];
char topicStateText[48];
char topicStatus[48];
String currentText = "";

// ---------------- Gestione LCD ----------------
// Scrive il testo sull'LCD: '\n' va a capo, il resto va a capo automatico.
void showOnLcd(const char* text) {
    lcd.clear();
    uint8_t col = 0, row = 0;
    for (const char* p = text; *p && row < LCD_ROWS; p++) {
        char c = *p;
        if (c == '\n' || c == '\r') {
            if (c == '\n') { row++; col = 0; lcd.setCursor(0, row); }
            continue;
        }
        if (c < 32 || c > 126) c = '?';                    // caratteri non stampabili
        if (col >= LCD_COLS) {                             // a capo automatico
            row++; col = 0;
            if (row >= LCD_ROWS) break;
            lcd.setCursor(0, row);
        }
        lcd.write(c);
        col++;
    }
}

// ---------------- Callback ----------------
void onTextReceived(const char* topic, const char* payload) {
    Serial.printf("[%s] -> \"%s\"\n", topic, payload);
    currentText = payload;
    showOnLcd(payload);
    mqtt.publish(topicStateText, payload, true);     // stato effettivo
}

void onMqttConnected() {
    mqtt.publish(topicStatus, "online", true);
    mqtt.publish(topicStateText, currentText.c_str(), true);
}

// ---------------- Wi-Fi ----------------
void connectWifi() {
    lcd.clear();
    lcd.print("WiFi...");
    WiFi.mode(WIFI_STA);
    WiFi.begin(WIFI_SSID, WIFI_PASS);
    while (WiFi.status() != WL_CONNECTED) {
        delay(500);
        Serial.print(".");
    }
    Serial.println();
    Serial.print("IP: "); Serial.println(WiFi.localIP());
    lcd.clear();
    lcd.print("WiFi OK");
    lcd.setCursor(0, 1);
    lcd.print(WiFi.localIP());
}

// ---------------- Setup / Loop ----------------
void setup() {
    Serial.begin(115200);

    Wire.begin(SDA_PIN, SCL_PIN);
    lcd.init();
    lcd.backlight();

    snprintf(topicSetText, sizeof(topicSetText),     "lcd/%d/set/text", LCD_ID);
    snprintf(topicStateText, sizeof(topicStateText), "lcd/%d/state/text", LCD_ID);
    snprintf(topicStatus, sizeof(topicStatus),        "lcd/%d/status", LCD_ID);

    connectWifi();

    char clientId[24];
    snprintf(clientId, sizeof(clientId), "esp32-lcd-%d", LCD_ID);

    mqtt.begin(BROKER_HOST, BROKER_PORT, clientId, topicStatus, "offline");
    mqtt.setOnConnect(onMqttConnected);
    mqtt.subscribe(topicSetText, onTextReceived);     // lcd/1/set/text
}

void loop() {
    if (WiFi.status() != WL_CONNECTED) {
        connectWifi();
    }
    mqtt.loop();
}
