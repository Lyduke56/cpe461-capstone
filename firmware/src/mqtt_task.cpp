#include "mqtt_task.h"

#include <ArduinoJson.h>
#include <PubSubClient.h>
#include <WiFi.h>
#include <time.h>

#include "config.h"
#include "net_profile.h"
namespace {
QueueHandle_t commands, outgoing, netCommands, snapshots;
struct EventMessage {
  char json[384];
};
PubSubClient mqtt;
HouseSnapshot latest;
String prefix;
bool dirty = true, force = true;
uint32_t retryAt = 0, backoff = 1000, lastWifi = 0;
String topic(const char* s) {
  return prefix + s;
}
void callback(char* t, byte* p, unsigned int len) {
  Command c;
  c.source = Source::App;
  String name(t), payload;
  for (unsigned int j = 0; j < len && j < 96; ++j) payload += char(p[j]);
  if (name == topic("cmd/gate")) {
    c.feature = Feature::Gate;
    if (payload == "open")
      c.action = Action::Open;
    if (payload == "close")
      c.action = Action::Close;
  } else if (name == topic("cmd/door")) {
    c.feature = Feature::Door;
    if (payload == "open")
      c.action = Action::Open;
    if (payload == "close")
      c.action = Action::Close;
    if (payload == "mode_auto")
      c.action = Action::Auto;
    if (payload == "mode_security")
      c.action = Action::Security;
    if (payload == "disarm")
      c.action = Action::Disarm;
  } else if (name == topic("cmd/lamp")) {
    c.feature = Feature::Lamp;
    if (payload == "auto")
      c.action = Action::Auto;
    if (payload == "on")
      c.action = Action::On;
    if (payload == "off")
      c.action = Action::Off;
  } else if (name == topic("cmd/system") && payload == "sync")
    c.action = Action::Sync;
  if (len >= 96)
    c.action = Action::Unknown;
  if (!enqueueCommand(c))
    Serial.println("[NET] Command queue full; command dropped");
}
void info() {
  Serial.printf("[NET] mode=%s WiFi=%s IP=%s broker=%s:%u MQTT=%s\n", net::mode(),
                WiFi.status() == WL_CONNECTED ? "connected" : "disconnected",
                WiFi.localIP().toString().c_str(), net::host(), net::port(),
                mqtt.connected() ? "connected" : "disconnected");
}
void serviceNetCommands() {
  Command c;
  while (xQueueReceive(netCommands, &c, 0) == pdTRUE) {
    if (c.action == Action::NetInfo) {
      info();
      continue;
    }
    if (net::cloud()) {
      Serial.println("[NET] Broker commands ignored in AWS mode");
      continue;
    }
    if (c.action == Action::Broker)
      net::broker(c.value);
    if (c.action == Action::Port)
      net::brokerPort(uint16_t(atoi(c.value)));
    if (c.action == Action::Reset)
      net::resetBroker();
    // Publish offline before an intentional disconnect; abrupt loss uses Last Will.
    if (mqtt.connected())
      mqtt.publish(topic("status/online").c_str(), "offline", true);
    mqtt.disconnect();
    mqtt.setServer(net::host(), net::port());
    retryAt = millis();
    backoff = 1000;
    info();
  }
}
void task(void*) {
  net::begin();
  prefix = String("smarthouse/") + net::deviceId() + "/";
  mqtt.setClient(net::transport());
  mqtt.setServer(net::host(), net::port());
  mqtt.setCallback(callback);
  if (!mqtt.setBufferSize(cfg::MQTT_BUFFER_SIZE)) {
    Serial.println("[NET] MQTT buffer allocation failed");
    vTaskDelete(nullptr);
    return;
  }
  mqtt.setKeepAlive(cfg::MQTT_KEEPALIVE_SECONDS);
  mqtt.setSocketTimeout(5);
  WiFi.mode(WIFI_STA);
  WiFi.begin(net::ssid(), net::wifiPassword());
  lastWifi = millis();
  if (net::cloud())
    configTime(0, 0, "pool.ntp.org", "time.nist.gov");
  if (!net::credentialsReady())
    Serial.println(
        "[NET] Fill secrets.h and aws_certs.h to enable cloud connection; hardware remains "
        "available");
  for (;;) {
    uint32_t n = millis();
    serviceNetCommands();
    if (xQueueReceive(snapshots, &latest, 0) == pdTRUE)
      dirty = true;
    if (WiFi.status() != WL_CONNECTED) {
      if (elapsed(n, lastWifi, cfg::MAX_RETRY_MS)) {
        WiFi.disconnect();
        WiFi.begin(net::ssid(), net::wifiPassword());
        lastWifi = n;
      }
    } else if (!mqtt.connected() && int32_t(n - retryAt) >= 0) {
      // TLS clock synchronization is cloud-only, so LOCAL has no internet dependency.
      bool ready = net::credentialsReady() && (!net::cloud() || time(nullptr) > 1700000000);
      String clientId = String(net::deviceId()) + "-esp32";
      const char* user = net::username()[0] ? net::username() : nullptr;
      const char* password = user ? net::password() : nullptr;
      if (ready && mqtt.connect(clientId.c_str(), user, password, topic("status/online").c_str(), 1,
                                true, "offline")) {
        bool subscribed = mqtt.subscribe(topic("cmd/+").c_str(), 1);
        if (!subscribed) {
          mqtt.disconnect();
        } else {
          mqtt.publish(topic("status/online").c_str(), "online", true);
          backoff = 1000;
          dirty = force = true;
          Command c;
          c.action = Action::Sync;
          enqueueCommand(c);
          info();
        }
      }
      if (!mqtt.connected()) {
        retryAt = millis() + backoff;
        backoff = backoff >= cfg::MAX_RETRY_MS / 2 ? cfg::MAX_RETRY_MS : backoff * 2;
      }
    }
    if (mqtt.connected()) {
      mqtt.loop();
      if ((dirty || force) && latest.gate[0]) {
        bool ok = mqtt.publish(topic("status/online").c_str(), "online", true);
        ok = mqtt.publish(topic("status/gate").c_str(), latest.gate, true) && ok;
        ok = mqtt.publish(topic("status/door").c_str(), latest.door, true) && ok;
        ok = mqtt.publish(topic("status/lamp").c_str(), latest.lamp, true) && ok;
        dirty = force = !ok;
      }
      EventMessage e;
      if (xQueueReceive(outgoing, &e, 0) == pdTRUE) {
        if (!mqtt.publish(topic("events").c_str(), e.json, false))
          Serial.println("[NET] Event publish failed (QoS 0)");
      }
    } else {
      // Events are live notifications. Do not replay stale alarms after an outage.
      EventMessage discard;
      while (xQueueReceive(outgoing, &discard, 0) == pdTRUE) {
      }
    }
    vTaskDelay(pdMS_TO_TICKS(10));
  }
}
}  // namespace
void startNetwork() {
  commands = xQueueCreate(cfg::COMMAND_QUEUE_SIZE, sizeof(Command));
  netCommands = xQueueCreate(8, sizeof(Command));
  outgoing = xQueueCreate(cfg::EVENT_QUEUE_SIZE, sizeof(EventMessage));
  snapshots = xQueueCreate(1, sizeof(HouseSnapshot));
  configASSERT(commands && netCommands && outgoing && snapshots);
  BaseType_t result =
      xTaskCreatePinnedToCore(task, "house-network", cfg::MQTT_TASK_STACK, nullptr, 1, nullptr, 0);
  configASSERT(result == pdPASS);
}
bool enqueueCommand(const Command& c) {
  bool network = c.action == Action::NetInfo || c.action == Action::Broker ||
                 c.action == Action::Port || c.action == Action::Reset;
  return xQueueSend(network ? netCommands : commands, &c, 0) == pdTRUE;
}
bool takeCommand(Command& c) {
  return xQueueReceive(commands, &c, 0) == pdTRUE;
}
void submitSnapshot(const HouseSnapshot& s) {
  xQueueOverwrite(snapshots, &s);
}
void submitEvent(Feature f, const char* l, const char* c, const char* m, Source s, uint32_t n) {
  JsonDocument doc;
  doc["feature"] = featureName(f);
  doc["level"] = l;
  doc["code"] = c;
  doc["message"] = m;
  doc["uptime"] = n;
  doc["source"] = sourceName(s);
  EventMessage e{};
  serializeJson(doc, e.json, sizeof(e.json));
  if (xQueueSend(outgoing, &e, 0) != pdTRUE)
    Serial.println("[NET] Event queue full; event dropped");
}
