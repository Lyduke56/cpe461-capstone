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
  gate.command(Action::Open, Source::App, n, i);
  advance(gate, i, n, 1500);
  assert(gate.state == Gate::State::OPEN);
  assert(gate.left.angle() == 90 && gate.right.angle() == 90 && saw("GATE_OPENED"));
  i.gateA = true;
  advance(gate, i, n, 60);
  i.gateB = true;
  advance(gate, i, n, 60);
  i.gateA = i.gateB = false;
  advance(gate, i, n, 1600);
  assert(gate.state == Gate::State::WARNING);
  i.gateA = true;
  advance(gate, i, n, 30);
  assert(gate.state == Gate::State::OPEN);
  assert(saw("GATE_OBSTRUCTION"));
  gate.command(Action::Close, Source::App, n, i);
  assert(gate.state == Gate::State::OPEN && saw("GATE_CLOSE_REFUSED"));
  i = {};
  gate.command(Action::Close, Source::App, n, i);
  advance(gate, i, n, 1500);
  assert(gate.state == Gate::State::CLOSED);
  gate.toggle(n, i);
  advance(gate, i, n, 1500);
  i.gateB = true;
  advance(gate, i, n, 60);
  i.gateA = true;
  advance(gate, i, n, 60);
  i = {};
  advance(gate, i, n, 5000);
  assert(gate.state == Gate::State::OPEN);
  gate.command(Action::Close, Source::App, n, i);
  advance(gate, i, n, 1500);
  gate.command(Action::Open, Source::App, n, i);
  advance(gate, i, n, 1500);
  i.gateA = true;
  advance(gate, i, n, 60);
  i.gateB = true;
  advance(gate, i, n, 60);
  i = {};
  advance(gate, i, n, 5000);
  assert(gate.state == Gate::State::CLOSED && saw("GATE_ENTRY"));
  // Obstruction partway through closing reverses from the current angle.
  gate.command(Action::Open, Source::App, n, i);
  advance(gate, i, n, 1500);
  gate.command(Action::Close, Source::App, n, i);
  advance(gate, i, n, 450);
  i.gateA = true;
  advance(gate, i, n, 30);
  assert(gate.state == Gate::State::OPENING);
  i = {};
  advance(gate, i, n, 1000);
  assert(gate.state == Gate::State::OPEN);
  // A car already waiting at A when the gate opens still counts as entering.
  gate.command(Action::Close, Source::App, n, i);
  advance(gate, i, n, 1500);
  assert(gate.state == Gate::State::CLOSED);
  events.clear();
  i.gateA = true;
  gate.command(Action::Open, Source::App, n, i);
  advance(gate, i, n, 1500);
  assert(gate.state == Gate::State::OPEN);
  i.gateB = true;
  advance(gate, i, n, 60);
  i.gateA = false;
  advance(gate, i, n, 60);
  i.gateB = false;
  advance(gate, i, n, 5000);
  assert(gate.state == Gate::State::CLOSED && saw("GATE_ENTRY"));
  // A car already waiting at B when the gate opens counts as leaving: stays open.
  events.clear();
  i.gateB = true;
  gate.command(Action::Open, Source::App, n, i);
  advance(gate, i, n, 1500);
  assert(gate.state == Gate::State::OPEN);
  i.gateA = true;
  advance(gate, i, n, 60);
  i.gateB = false;
  advance(gate, i, n, 60);
  i.gateA = false;
  advance(gate, i, n, 5000);
  assert(gate.state == Gate::State::OPEN && !saw("GATE_ENTRY"));
  i = {};
  Door door(event);
  i.outside = true;
  advance(door, i, n, 1500);
  assert(door.state == Door::State::OPEN);
  door.command(Action::Close, Source::App, n, i);
  assert(door.state == Door::State::OPEN);
  i = {};
  advance(door, i, n, 3300);
  assert(door.state == Door::State::CLOSING);
  i.inside = true;
  advance(door, i, n, 1500);
  assert(door.state == Door::State::OPEN);
  i = {};
  advance(door, i, n, 5000);
  assert(door.state == Door::State::CLOSED);
  door.command(Action::Security, Source::App, n, i);
  i.outside = true;
  advance(door, i, n, 2200);
  assert(door.visitor && !door.alarm);
  advance(door, i, n, 8000);
  assert(door.alarm && door.state == Door::State::CLOSED);
  door.toggle(n, i);
  assert(!door.alarm && door.state == Door::State::CLOSED);
  advance(door, i, n, 15000);
  assert(!door.alarm);  // no immediate retrigger this visit
  i = {};
  advance(door, i, n, 2200);
  assert(!door.visitor);
  i.outside = true;
  advance(door, i, n, 10200);
  assert(door.alarm);
  door.command(Action::Disarm, Source::Serial, n, i);
  assert(!door.alarm && saw("ALARM_DISARMED"));
  door.command(Action::Open, Source::App, n, i);
  advance(door, i, n, 1500);
  assert(door.state == Door::State::OPEN && door.security);
  i = {};
  advance(door, i, n, 5000);
  assert(door.state == Door::State::CLOSED && door.security);
  // Gaps reset continuous detection, but a visit needs two seconds clear to end.
  i.outside = true;
  advance(door, i, n, 1500);
  i.outside = false;
  advance(door, i, n, 500);
  i.outside = true;
  advance(door, i, n, 1500);
  assert(!door.visitor);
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
