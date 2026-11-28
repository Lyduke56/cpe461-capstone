#pragma once
#include <Arduino.h>
#include <Client.h>
#if defined(NET_MODE_AWS) == defined(NET_MODE_LOCAL)
#error Define exactly one of NET_MODE_AWS or NET_MODE_LOCAL
#endif
namespace net {
void begin();
Client& transport();
bool cloud();
bool credentialsReady();
const char* deviceId();
const char* mode();
const char* ssid();
const char* wifiPassword();
const char* username();
const char* password();
const char* host();
uint16_t port();
void broker(const char* host);
void brokerPort(uint16_t port);
void resetBroker();
}  // namespace net
