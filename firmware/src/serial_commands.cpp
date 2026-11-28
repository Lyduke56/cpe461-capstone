#include "serial_commands.h"

#include <Arduino.h>

#include "mqtt_task.h"
namespace {
void line(String text) {
  text.trim();
  text.toLowerCase();
  Command c;
  c.source = Source::Serial;
  if (text == "help") {
    Serial.println(
        "gate open|close; door open|close; mode auto|security; disarm; lamp auto|on|off; status; "
        "net info; broker <ip>; broker port <1..65535>; broker reset; help");
    return;
  }
  if (text == "gate open" || text == "gate close") {
    c.feature = Feature::Gate;
    c.action = text.endsWith("open") ? Action::Open : Action::Close;
  } else if (text == "door open" || text == "door close") {
    c.feature = Feature::Door;
    c.action = text.endsWith("open") ? Action::Open : Action::Close;
  } else if (text == "mode auto" || text == "mode security") {
    c.feature = Feature::Door;
    c.action = text.endsWith("auto") ? Action::Auto : Action::Security;
  } else if (text == "disarm") {
    c.feature = Feature::Door;
    c.action = Action::Disarm;
  } else if (text == "lamp auto" || text == "lamp on" || text == "lamp off") {
    c.feature = Feature::Lamp;
    c.action = text.endsWith("auto") ? Action::Auto
               : text.endsWith("on") ? Action::On
                                     : Action::Off;
  } else if (text == "status")
    c.action = Action::Sync;
  else if (text == "net info")
    c.action = Action::NetInfo;
  else if (text == "broker reset")
    c.action = Action::Reset;
  else if (text.startsWith("broker port ")) {
    String v = text.substring(12);
    char* end = nullptr;
    long p = strtol(v.c_str(), &end, 10);
    if (!v.length() || *end || p < 1 || p > 65535) {
      Serial.println("[SERIAL] Port must be 1..65535");
      return;
    }
    c.action = Action::Port;
    v.toCharArray(c.value, sizeof(c.value));
  } else if (text.startsWith("broker ")) {
    String v = text.substring(7);
    IPAddress ip;
    if (!ip.fromString(v)) {
      Serial.println("[SERIAL] Expected an IPv4 broker address");
      return;
    }
    c.action = Action::Broker;
    v.toCharArray(c.value, sizeof(c.value));
  }
  if (!enqueueCommand(c))
    Serial.println("[SERIAL] Command queue full; retry");
}
}  // namespace
void pollSerial() {
  static String buffer;
  static bool overflow = false;
  // Bound work per loop so a flooded serial port cannot stall motion.
  for (int j = 0; j < 64 && Serial.available(); ++j) {
    char c = Serial.read();
    if (c == '\n') {
      if (!overflow && buffer.length())
        line(buffer);
      else if (overflow)
        Serial.println("[SERIAL] Line too long");
      buffer = "";
      overflow = false;
    } else if (c != '\r') {
      if (buffer.length() < 120)
        buffer += c;
      else
        overflow = true;
    }
  }
}
