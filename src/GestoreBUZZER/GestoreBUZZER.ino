// TO-DO: Fix intentazione come specificato nelle indicazioni del progetto

#include <WiFi.h>
#include <PubSubClient.h>

// --- CONFIGURAZIONE RETE E MQTT ---
const char* ssid = "TUO_SSID_WIFI";
const char* password = "TUA_PASSWORD_WIFI";
const char* mqtt_server = "INDIRIZZO_IP_DEL_BROKER_MQTT";

WiFiClient espClient;
PubSubClient client(espClient);

// --- CONFIGURAZIONE HARDWARE (PIN D13 e D32) ---
const int buzzer1Pin = 13; // GPIO 13 (D13)
const int buzzer2Pin = 32; // GPIO 32 (D32)

void setup_wifi() {
    delay(10);
    Serial.println();
    Serial.print("Connessione a ");
    Serial.println(ssid);

    WiFi.begin(ssid, password);

    while (WiFi.status() != WL_CONNECTED) {
        delay(500);
        Serial.print(".");
    }

    Serial.println("\nWiFi connesso!");
    Serial.print("Indirizzo IP: ");
    Serial.println(WiFi.localIP());
}

void callback(char* topic, byte* payload, unsigned int length) {
    String message = "";
    for (int i = 0; i < length; i++) {
        message += (char)payload[i];
    }
    message.trim();

    String strTopic = String(topic);

    Serial.print("Topic [");
    Serial.print(strTopic);
    Serial.print("]: ");
    Serial.println(message);

    // Controllo Buzzer 1 (Topic: iot/buzzer1)
    if (strTopic == "iot/buzzer1") {
        if (message == "ON") {
            digitalWrite(buzzer1Pin, HIGH);
            Serial.println("Buzzer 1 ATTIVO");
        } else if (message == "OFF") {
            digitalWrite(buzzer1Pin, LOW);
            Serial.println("Buzzer 1 SPENTO");
        }
    }
    
    // Controllo Buzzer 2 (Topic: iot/buzzer2)
    else if (strTopic == "iot/buzzer2") {
        if (message == "ON") {
            digitalWrite(buzzer2Pin, HIGH);
            Serial.println("Buzzer 2 ATTIVO");
        } else if (message == "OFF") {
            digitalWrite(buzzer2Pin, LOW);
            Serial.println("Buzzer 2 SPENTO");
        }
    }
}

void reconnect() {
    while (!client.connected()) {
        Serial.print("Connessione al broker MQTT...");
        String clientId = "ESP32_DualBuzzer_" + String(random(0xffff), HEX);
        
        if (client.connect(clientId.c_str())) {
            Serial.println("connesso!");
            // Sottoscrizione ai topic di entrambi i buzzer
            client.subscribe("iot/buzzer1");
            client.subscribe("iot/buzzer2");
        } else {
            Serial.print("errore, rc=");
            Serial.print(client.state());
            Serial.println(" riprovo tra 5 secondi");
            delay(5000);
        }
    }
}

void setup() {
    Serial.begin(115200);
    
    // Configurazione dei pin come uscite
    pinMode(buzzer1Pin, OUTPUT);
    pinMode(buzzer2Pin, OUTPUT);
    
    // Spegni entrambi all'avvio
    digitalWrite(buzzer1Pin, LOW);
    digitalWrite(buzzer2Pin, LOW);

    setup_wifi();
    client.setServer(mqtt_server, 1883);
    client.setCallback(callback);
}

void loop() {
    if (!client.connected()) {
        reconnect();
    }
    client.loop();
}