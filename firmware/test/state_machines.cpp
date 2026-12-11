#include <cassert>
#include <iostream>
#include <string>
#include <vector>

#include "door.h"
#include "event_limiter.h"
#include "gate.h"
#include "lamp.h"
struct E {
  std::string code;
  Source source;
};
std::vector<E> events;
void event(Feature, const char*, const char* c, const char*, Source s, uint32_t) {
  events.push_back({c, s});
}
bool saw(const char* c) {
  for (auto& e : events)
    if (e.code == c)
      return true;
  return false;
}
template <class T>
void advance(T& feature, Inputs& in, uint32_t& n, uint32_t duration) {
  for (uint32_t j = 0; j < duration; j += 15) {
    n += 15;
    feature.update(n, in);
  }
}
int main() {
  EventLimiter limiter;
  assert(limiter.accept("A", 0));
  assert(!limiter.accept("A", 4999));
  assert(limiter.accept("B", 1));
  assert(limiter.accept("A", 5000));
  EventLimiter wrapping;
  assert(wrapping.accept("A", UINT32_MAX - 2000));
  assert(!wrapping.accept("A", 2998));
  assert(wrapping.accept("A", 2999));

  Inputs i;
  uint32_t n = 0;
  Gate gate(event);
  // Sensors alone never open the gate.
  i.gateA = i.gateB = true;
  advance(gate, i, n, 1000);
  assert(gate.state == Gate::State::CLOSED);
  i = {};
  gate.command(Action::Open, Source::App, n, i);
  advance(gate, i, n, 1500);
  assert(gate.state == Gate::State::OPEN);
  assert(gate.left.angle() == cfg::GATE_LEFT_OPEN && gate.right.angle() == cfg::GATE_RIGHT_OPEN &&
         saw("GATE_OPENED"));
  // Garage empty long enough to arm; a car parking on layer A alone closes the gate.
  advance(gate, i, n, 1100);
  i.gateA = true;
  advance(gate, i, n, 30);
  assert(gate.state == Gate::State::WARNING && saw("GATE_ENTRY"));
  advance(gate, i, n, 3000);
  assert(gate.state == Gate::State::CLOSED);
  // Layer B alone does the same.
  i = {};
  gate.command(Action::Open, Source::App, n, i);
  advance(gate, i, n, 2600);
  assert(gate.state == Gate::State::OPEN);
  i.gateB = true;
  advance(gate, i, n, 3100);
  assert(gate.state == Gate::State::CLOSED);
  // Manual close works even while the car is parked in front of the sensors.
  i = {};
  gate.command(Action::Open, Source::App, n, i);
  advance(gate, i, n, 1500);
  i.gateA = i.gateB = true;
  gate.command(Action::Close, Source::App, n, i);
  advance(gate, i, n, 1500);
  assert(gate.state == Gate::State::CLOSED);
  // Leaving: car already parked when opened -> stays open, even if a layer flickers clear
  // for less than GATE_ARM_MS as the car pulls out.
  events.clear();
  gate.command(Action::Open, Source::App, n, i);
  advance(gate, i, n, 1500);
  assert(gate.state == Gate::State::OPEN);
  i.gateA = false;
  advance(gate, i, n, 300);
  i.gateB = false;
  advance(gate, i, n, 300);
  i.gateA = true;
  advance(gate, i, n, 300);
  i.gateA = false;
  advance(gate, i, n, 300);
  assert(gate.state == Gate::State::OPEN && !saw("GATE_ENTRY"));
  // ...but once the garage has been empty for GATE_ARM_MS, the next car closes it.
  advance(gate, i, n, 1100);
  i.gateB = true;
  advance(gate, i, n, 30);
  assert(gate.state == Gate::State::WARNING);
  // Manual open during WARNING cancels the automatic close.
  gate.command(Action::Open, Source::App, n, i);
  advance(gate, i, n, 3000);
  assert(gate.state == Gate::State::OPEN);
  i = {};
  gate.command(Action::Close, Source::App, n, i);
  advance(gate, i, n, 1500);
  assert(gate.state == Gate::State::CLOSED);
  Door door(event);
  // Normal mode: the sensor never moves the door and never raises the indicator.
  assert(!door.security && door.state == Door::State::CLOSED);
  i.doorNear = true;
  advance(door, i, n, 3000);
  assert(door.state == Door::State::CLOSED && !door.visitor);
  // Manual open stays open with nobody near; manual close (lock) works with someone near.
  door.command(Action::Open, Source::App, n);
  advance(door, i, n, 1500);
  assert(door.state == Door::State::OPEN && door.servo.angle() == cfg::DOOR_OPEN &&
         saw("DOOR_OPENED"));
  i = {};
  advance(door, i, n, 10000);
  assert(door.state == Door::State::OPEN);
  i.doorNear = true;
  door.command(Action::Close, Source::App, n);
  advance(door, i, n, 1500);
  assert(door.state == Door::State::CLOSED && door.servo.angle() == cfg::DOOR_CLOSED);
  door.toggle(n);
  advance(door, i, n, 1500);
  assert(door.state == Door::State::OPEN);
  door.toggle(n);
  advance(door, i, n, 1500);
  assert(door.state == Door::State::CLOSED);
  // Security: someone near for VISITOR_NOTIFY_MS raises the indicator; the door stays put.
  i = {};
  door.command(Action::Security, Source::App, n);
  assert(door.security && saw("DOOR_MODE_SECURITY"));
  i.doorNear = true;
  advance(door, i, n, 600);
  assert(!door.visitor);
  advance(door, i, n, 600);
  assert(door.visitor && saw("DOOR_VISITOR") && door.state == Door::State::CLOSED);
  // Short gaps keep the indicator on; VISIT_CLEAR_MS of clear readings turns it off.
  i = {};
  advance(door, i, n, 1000);
  assert(door.visitor);
  advance(door, i, n, 1200);
  assert(!door.visitor);
  // Detection must be continuous: a gap restarts the timer.
  i.doorNear = true;
  advance(door, i, n, 600);
  i = {};
  advance(door, i, n, 100);
  i.doorNear = true;
  advance(door, i, n, 600);
  assert(!door.visitor);
  advance(door, i, n, 600);
  assert(door.visitor);
  // Switching back to Normal clears the indicator.
  door.command(Action::Auto, Source::App, n);
  assert(!door.security && !door.visitor && saw("DOOR_MODE_NORMAL"));
  i = {};
  Lamp lamp(event);
  for (int j = 0; j < 20; ++j) {
    n += 200;
    lamp.sample(3500, n);
  }
  assert(lamp.on && saw("LAMP_NIGHT"));
  for (int j = 0; j < 30; ++j) {
    n += 200;
    lamp.sample(2100, n);
  }
  assert(lamp.on);  // hysteresis band
  for (int j = 0; j < 30; ++j) {
    n += 200;
    lamp.sample(500, n);
  }
  assert(!lamp.on && saw("LAMP_DAYLIGHT"));
  lamp.command(Action::On, Source::App, n);
  for (int j = 0; j < 20; ++j) {
    n += 200;
    lamp.sample(0, n);
  }
  assert(lamp.on);
  lamp.command(Action::Off, Source::App, n);
  for (int j = 0; j < 20; ++j) {
    n += 200;
    lamp.sample(4095, n);
  }
  assert(!lamp.on);
  lamp.command(Action::Auto, Source::App, n);
  for (int j = 0; j < 20; ++j) {
    n += 200;
    lamp.sample(4095, n);
  }
  assert(lamp.on);
  assert(elapsed(20, UINT32_MAX - 20, 40));  // millis rollover must not break timers
  ServoMotion motion(0);
  motion.target(90);
  motion.update(10000);
  assert(motion.angle() == 1);  // missed ticks never jump
  std::cout << "All gate, door, lamp and motion assertions passed.\n";
}
