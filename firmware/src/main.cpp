#include <Arduino.h>

#include "house.h"
#include "mqtt_task.h"
void setup() {
  Serial.begin(115200);
  startNetwork();  // Only this task owns the WiFi, TLS and MQTT clients (core 0).
  beginHouse();
  Serial.println("[HOUSE] Ready on core 1. Type help for commands.");
}
void loop() {
  updateHouse();
  // Yield to the scheduler without blocking any feature on network operations.
  vTaskDelay(1);
}
