# Inserisco qui degli esempi di codice per aiurarvi a programmare

## ES 1: Callback per il client/subriber LED

```cpp
void onColorReceived(const char* topic, const char* payload);
void onBrightnessReceived(const char* topic, const char* payload);

void setup() {

    mqtt.subscribe("led/1/set/color", onColorReceived);
    mqtt.subscribe("led/1/set/brightness", onBrightnessReceived);

}
```