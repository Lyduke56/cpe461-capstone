#include "gate.h"
const char* Gate::stateName() const {
  static const char* n[] = {"CLOSED", "OPENING", "OPEN", "WARNING", "CLOSING"};
  return n[int(state)];
}
void Gate::event(const char* c, const char* t, const char* l, uint32_t n) {
  if (sink_)
    sink_(Feature::Gate, l, c, t, source_, n);
}
void Gate::move(bool open, Source s, uint32_t) {
  source_ = s;
  setState(open ? State::OPENING : State::CLOSING);
  left.target(open ? cfg::GATE_LEFT_OPEN : cfg::GATE_LEFT_CLOSED);
  right.target(open ? cfg::GATE_RIGHT_OPEN : cfg::GATE_RIGHT_CLOSED);
}
void Gate::command(Action a, Source s, uint32_t n, const Inputs&) {
  if (a == Action::Open) {
    // A manual open waits for the garage to be empty before auto-close can trigger, so a car
    // that is already parked (and now leaving) does not close the gate on itself.
    armed_ = false;
    if (state != State::OPEN && state != State::OPENING)
      move(true, s, n);
  }
  if (a == Action::Close && state != State::CLOSED && state != State::CLOSING)
    move(false, s, n);
}
void Gate::toggle(uint32_t n, const Inputs& i) {
  command(state == State::CLOSED || state == State::CLOSING ? Action::Open : Action::Close,
          Source::Button, n, i);
}
void Gate::update(uint32_t n, const Inputs& i) {
  left.update(n);
  right.update(n);
  if ((state == State::OPENING || state == State::CLOSING) && left.done() && right.done()) {
    bool opening = state == State::OPENING;
    setState(opening ? State::OPEN : State::CLOSED);
    event(opening ? "GATE_OPENED" : "GATE_CLOSED", opening ? "Gate opened" : "Gate closed", "info",
          n);
  }
  if (state == State::OPEN) {
    // The gate only opens on a manual command. IR A and IR B are two layers of the same
    // parking-spot sensor inside the garage: once both have read clear for GATE_ARM_MS the
    // gate is armed, and the next detection on either one means a car has parked, so the gate
    // closes automatically.
    bool detected = i.gateA || i.gateB;
    if (detected)
      clearing_ = false;
    else if (!clearing_) {
      clearing_ = true;
      clearSince_ = n;
    }
    if (clearing_ && elapsed(n, clearSince_, cfg::GATE_ARM_MS))
      armed_ = true;
    if (detected && armed_) {
      armed_ = false;
      setState(State::WARNING);
      warningSince_ = n;
      source_ = Source::Automatic;
      event("GATE_ENTRY", "Car parked, gate closing automatically", "info", n);
    }
  } else
    clearing_ = false;
  if (state == State::WARNING && elapsed(n, warningSince_, cfg::GATE_WARNING_MS))
    move(false, Source::Automatic, n);
}

void Gate::setState(State next) {
  if (state == next)
    return;
  const char* from = stateName();
  state = next;
  if (transitions_)
    transitions_(Feature::Gate, from, stateName());
}
