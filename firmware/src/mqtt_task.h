#pragma once
#include "types.h"
struct HouseSnapshot {
  char gate[192] = {}, door[224] = {}, lamp[160] = {};
};
void startNetwork();
bool enqueueCommand(const Command& command);
bool takeCommand(Command& command);
void submitSnapshot(const HouseSnapshot& snapshot);
void submitEvent(Feature feature, const char* level, const char* code, const char* message,
                 Source source, uint32_t now);
