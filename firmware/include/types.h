#pragma once
#include <stdint.h>
enum class Feature { Gate, Door, Lamp, System };
enum class Action {
  Open,
  Close,
  Auto,
  Security,
  On,
  Off,
  Sync,
  NetInfo,
  Broker,
  Port,
  Reset,
  Unknown
};
enum class Source { Automatic, App, Button, Serial };
struct Command {
  Feature feature = Feature::System;
  Action action = Action::Unknown;
  Source source = Source::App;
  char value[96] = {};
};
struct Inputs {
  bool gateA, gateB, doorNear;  // doorNear: the single HC-SR04 door sensor sees someone
  Inputs(bool a = false, bool b = false, bool d = false) : gateA(a), gateB(b), doorNear(d) {}
};
using TransitionSink = void (*)(Feature, const char*, const char*);
using EventSink = void (*)(Feature, const char*, const char*, const char*, Source, uint32_t);
inline const char* featureName(Feature f) {
  return f == Feature::Gate   ? "gate"
         : f == Feature::Door ? "door"
         : f == Feature::Lamp ? "lamp"
                              : "system";
}
inline const char* sourceName(Source s) {
  return s == Source::App      ? "app"
         : s == Source::Button ? "button"
         : s == Source::Serial ? "serial"
                               : "automatic";
}
inline bool elapsed(uint32_t now, uint32_t since, uint32_t interval) {
  return uint32_t(now - since) >= interval;
}
