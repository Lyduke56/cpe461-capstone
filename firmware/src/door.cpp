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
  clearingDoor_ = false;
}
void Door::command(Action a, Source s, uint32_t n, const Inputs& i) {
  if (a == Action::Disarm) {
    if (alarm) {
      alarm = false;
      acknowledged_ = true;
      event("ALARM_DISARMED", "Alarm disarmed", "info", s, n);
    }
    return;
  }
  if (a == Action::Auto || a == Action::Security) {
    bool next = a == Action::Security;
    if (security != next) {
      security = next;
      visit_ = visitor = detecting_ = clearingVisit_ = false;
      acknowledged_ = false;
      if (security && state != State::CLOSED)
        move(false, s);
      event(security ? "DOOR_MODE_SECURITY" : "DOOR_MODE_AUTO",
            security ? "Mode changed to Security" : "Mode changed to Auto Door", "info", s, n);
    }
    return;
  }
  if (a == Action::Open) {
    if (security)
      acknowledged_ = true;
    if (state != State::OPEN && state != State::OPENING)
      move(true, s);
  }
  if (a == Action::Close) {
    // Auto mode never closes onto a person, including on a manual command.
    if (!security && (i.outside || i.inside))
      return;
    if (state != State::CLOSED && state != State::CLOSING)
      move(false, s);
  }
}
void Door::toggle(uint32_t n, const Inputs& i) {
  if (alarm) {
    command(Action::Disarm, Source::Button, n, i);
    return;
  }
  command(state == State::CLOSED || state == State::CLOSING ? Action::Open : Action::Close,
          Source::Button, n, i);
}
void Door::update(uint32_t n, const Inputs& i) {
  bool present = i.outside || i.inside;
  if (!security && present && (state == State::CLOSED || state == State::CLOSING))
    move(true, Source::Automatic);
  servo.update(n);
  if ((state == State::OPENING || state == State::CLOSING) && servo.done()) {
    bool opening = state == State::OPENING;
    setState(opening ? State::OPEN : State::CLOSED);
    event(opening ? "DOOR_OPENED" : "DOOR_CLOSED", opening ? "Door opened" : "Door closed", "info",
          source_, n);
  }
  if (state == State::OPEN && !present) {
    if (!clearingDoor_) {
      doorClearSince_ = n;
      clearingDoor_ = true;
    }
    if (elapsed(n, doorClearSince_, cfg::DOOR_CLOSE_DELAY_MS))
      move(false, Source::Automatic);
  } else
    clearingDoor_ = false;
  if (!security)
    return;
  if (i.outside) {
    clearingVisit_ = false;
    if (!visit_) {
      visit_ = true;
      acknowledged_ = state != State::CLOSED;
    }
    if (!detecting_) {
      detectedSince_ = n;
      detecting_ = true;
    }
    if (!visitor && elapsed(n, detectedSince_, cfg::VISITOR_NOTIFY_MS)) {
      visitor = true;
      event("DOOR_VISITOR", "Someone is at your door", "info", Source::Automatic, n);
    }
    if (!acknowledged_ && !alarm && elapsed(n, detectedSince_, cfg::INTRUDER_ALARM_MS)) {
      alarm = true;
      event("INTRUDER_ALARM", "Possible intruder at the door", "alert", Source::Automatic, n);
    }
  } else {
    detecting_ = false;  // Notification/alarm thresholds require continuous detection.
    if (visit_) {
      if (!clearingVisit_) {
        clearingVisit_ = true;
        visitClearSince_ = n;
      }
      if (elapsed(n, visitClearSince_, cfg::VISIT_CLEAR_MS)) {
        visit_ = visitor = clearingVisit_ = false;
        acknowledged_ = false;
      }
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
