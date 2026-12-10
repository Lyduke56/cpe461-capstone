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
  clearing_ = false;
}
void Gate::command(Action a, Source s, uint32_t n, const Inputs& i) {
  if (a == Action::Open) {
    if (state != State::OPEN && state != State::OPENING)
      move(true, s, n);
  }
  if (a == Action::Close) {
    if (i.gateA) {
      source_ = s;
      event("GATE_CLOSE_REFUSED", "Close refused: gateway blocked", "warning", n);
      return;
    }
    if (state != State::CLOSED && state != State::CLOSING)
      move(false, s, n);
  }
}
void Gate::toggle(uint32_t n, const Inputs& i) {
  command(state == State::CLOSED || state == State::CLOSING ? Action::Open : Action::Close,
          Source::Button, n, i);
}
void Gate::update(uint32_t n, const Inputs& i) {
  if ((state == State::WARNING || state == State::CLOSING) && i.gateA) {
    move(true, Source::Automatic, n);
    event("GATE_OBSTRUCTION", "Gate closing stopped: obstruction detected", "warning", n);
  }
  left.update(n);
  right.update(n);
  if ((state == State::OPENING || state == State::CLOSING) && left.done() && right.done()) {
    bool opening = state == State::OPENING;
    setState(opening ? State::OPEN : State::CLOSED);
    first_ = pass_ = 0;
    clearing_ = false;
    // A car already waiting at a sensor when the gate finishes opening counts as a fresh
    // detection, so "wait at A, open, drive through" is still seen as A -> B.
    if (opening)
      prevA_ = prevB_ = false;
    event(opening ? "GATE_OPENED" : "GATE_CLOSED", opening ? "Gate opened" : "Gate closed", "info",
          n);
  }
  if (state == State::OPEN) {
    bool a = i.gateA && !prevA_, b = i.gateB && !prevB_;
    // Simultaneous edges have no reliable direction; wait for a fresh passage.
    if (first_ == 0) {
      if (a && !b)
        first_ = 1;
      else if (b && !a)
        first_ = 2;
    }
    if (pass_ == 0) {
      if (first_ == 1 && b)
        pass_ = 1;
      else if (first_ == 2 && a)
        pass_ = 2;
    }
    if (pass_ == 1 && !i.gateA && !i.gateB) {
      if (!clearing_) {
        clearSince_ = n;
        clearing_ = true;
      }
      if (elapsed(n, clearSince_, cfg::GATE_CLEAR_DELAY_MS)) {
        setState(State::WARNING);
        warningSince_ = n;
        source_ = Source::Automatic;
        event("GATE_ENTRY", "Car entered, gate closing automatically", "info", n);
      }
    } else
      clearing_ = false;
  }
  if (state == State::WARNING && elapsed(n, warningSince_, cfg::GATE_WARNING_MS))
    move(false, Source::Automatic, n);
  prevA_ = i.gateA;
  prevB_ = i.gateB;
}

void Gate::setState(State next) {
  if (state == next)
    return;
  const char* from = stateName();
  state = next;
  if (transitions_)
    transitions_(Feature::Gate, from, stateName());
}
