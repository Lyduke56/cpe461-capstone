#include "servo_motion.h"

#include "config.h"
#include "types.h"
void ServoMotion::update(uint32_t now) {
  if (!elapsed(now, last_, cfg::SERVO_STEP_MS))
    return;
  last_ = now;  // Do not jump through missed steps after a busy iteration.
  int d = target_ - current_;
  if (d > 0)
    current_ += d < cfg::SERVO_STEP_DEGREES ? d : cfg::SERVO_STEP_DEGREES;
  if (d < 0)
    current_ -= -d < cfg::SERVO_STEP_DEGREES ? -d : cfg::SERVO_STEP_DEGREES;
}
