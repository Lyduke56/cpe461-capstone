#include "door.h"
const char* Door::stateName() const {
  static const char* n[] = {"CLOSED", "OPENING", "OPEN", "CLOSING"};
  return n[int(state)];
}
void Door::event(const char* c, const char* t, const char* l, Source s, uint32_t n) {
  if (sink_)
    sink_(Feature::Door, l, c, t, s, n);
}
void Door::move(bool open, Source s) {
  source_ = s;
  setState(open ? State::OPENING : State::CLOSING);
  servo.target(open ? cfg::DOOR_OPEN : cfg::DOOR_CLOSED);
}
void Door::command(Action a, Source s, uint32_t n) {
  // Action::Auto is the "normal" mode (mode_normal / legacy mode_auto).
  if (a == Action::Auto || a == Action::Security) {
    bool next = a == Action::Security;
    if (security != next) {
      security = next;
      visitor = detecting_ = clearing_ = false;
      event(security ? "DOOR_MODE_SECURITY" : "DOOR_MODE_NORMAL",
            security ? "Mode changed to Security" : "Mode changed to Normal", "info", s, n);
    }
    return;
  }
  if (a == Action::Open && state != State::OPEN && state != State::OPENING)
    move(true, s);
  if (a == Action::Close && state != State::CLOSED && state != State::CLOSING)
    move(false, s);
}
void Door::toggle(uint32_t n) {
  command(state == State::CLOSED || state == State::CLOSING ? Action::Open : Action::Close,
          Source::Button, n);
}
void Door::update(uint32_t n, const Inputs& i) {
  servo.update(n);
  if ((state == State::OPENING || state == State::CLOSING) && servo.done()) {
    bool opening = state == State::OPENING;
    setState(opening ? State::OPEN : State::CLOSED);
    event(opening ? "DOOR_OPENED" : "DOOR_CLOSED", opening ? "Door opened" : "Door locked", "info",
          source_, n);
  }
  if (!security)
    return;
  if (i.doorNear) {
    clearing_ = false;
    if (!detecting_) {
      detecting_ = true;
      detectedSince_ = n;
    }
    // Someone must stay near the door continuously before the indicator turns on.
    if (!visitor && elapsed(n, detectedSince_, cfg::VISITOR_NOTIFY_MS)) {
      visitor = true;
      event("DOOR_VISITOR", "Someone is near your door", "warning", Source::Automatic, n);
    }
  } else {
    detecting_ = false;
    if (visitor) {
      if (!clearing_) {
        clearing_ = true;
        clearSince_ = n;
      }
      if (elapsed(n, clearSince_, cfg::VISIT_CLEAR_MS))
        visitor = clearing_ = false;
    }
  }
}

void Door::setState(State next) {
  if (state == next)
    return;
  const char* from = stateName();
  state = next;
  if (transitions_)
    transitions_(Feature::Door, from, stateName());
}
