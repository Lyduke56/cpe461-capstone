#pragma once
#include <string.h>

#include "config.h"
#include "types.h"
// Codes are string literals. Fixed storage keeps notification throttling allocation-free.
class EventLimiter {
 public:
  bool accept(const char* code, uint32_t now) {
    Entry* empty = nullptr;
    for (auto& entry : entries_) {
      if (entry.code && strcmp(entry.code, code) == 0) {
        if (!elapsed(now, entry.last, cfg::EVENT_COOLDOWN_MS))
          return false;
        entry.last = now;
        return true;
      }
      if (!entry.code && !empty)
        empty = &entry;
    }
    if (!empty)
      return false;
    empty->code = code;
    empty->last = now;
    return true;
  }

 private:
  struct Entry {
    const char* code = nullptr;
    uint32_t last = 0;
  };
  Entry entries_[24];
};
