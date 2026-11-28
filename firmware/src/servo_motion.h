#pragma once
#include <stdint.h>
// Pure motion math lets us test timing without a board or an Arduino stub.
class ServoMotion {
 public:
  explicit ServoMotion(int initial) : current_(initial), target_(initial) {}
  void target(int angle) {
    target_ = angle;
  }
  void update(uint32_t now);
  int angle() const {
    return current_;
  }
  bool done() const {
    return current_ == target_;
  }

 private:
  int current_, target_;
  uint32_t last_ = 0;
};
