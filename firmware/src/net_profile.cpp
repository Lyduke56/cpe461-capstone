#include "net_profile.h"

#include <Preferences.h>
#if __has_include("secrets.h")
#include "secrets.h"
#else
#include "secrets.example.h"
#endif
#ifdef NET_MODE_AWS
#include <WiFiClientSecure.h>
#if __has_include("aws_certs.h")
#include "aws_certs.h"
#else
#include "aws_certs.example.h"
#endif
#else
#include <WiFiClient.h>
#endif
namespace {
String brokerHost;
uint16_t configuredPort;
#ifdef NET_MODE_AWS
WiFiClientSecure socketClient;
#else
WiFiClient socketClient;
Preferences prefs;
#endif
}  // namespace
namespace net {
void begin() {
#ifdef NET_MODE_AWS
  brokerHost = AWS_ENDPOINT;
  configuredPort = AWS_PORT;
  socketClient.setCACert(AWS_ROOT_CA);
  socketClient.setCertificate(AWS_DEVICE_CERT);
  socketClient.setPrivateKey(AWS_PRIVATE_KEY);
  socketClient.setHandshakeTimeout(8);
  if (configuredPort == 443) {
    static const char* alpn[] = {"x-amzn-mqtt-ca", nullptr};
    socketClient.setAlpnProtocols(alpn);
  }
#else
  prefs.begin("house-net", false);
  brokerHost = prefs.getString("host", LOCAL_BROKER_HOST);
  configuredPort = prefs.getUShort("port", LOCAL_BROKER_PORT);
#endif
}
Client& transport() {
  return socketClient;
}
bool cloud() {
#ifdef NET_MODE_AWS
  return true;
#else
  return false;
#endif
}
bool credentialsReady() {
#ifdef NET_MODE_AWS
  return strlen(AWS_ROOT_CA) > 0 && strlen(AWS_DEVICE_CERT) > 0 && strlen(AWS_PRIVATE_KEY) > 0 &&
         strstr(AWS_ENDPOINT, "YOUR_") == nullptr;
#else
  return true;
#endif
}
const char* deviceId() {
  return DEVICE_ID;
}
const char* mode() {
  return cloud() ? "AWS" : "LOCAL";
}
const char* ssid() {
#ifdef NET_MODE_LOCAL
  return HOTSPOT_SSID;
#elif defined(SIMULATION)
  return "Wokwi-GUEST";
#else
  return CLOUD_WIFI_SSID;
#endif
}
const char* wifiPassword() {
#ifdef NET_MODE_LOCAL
  return HOTSPOT_PASSWORD;
#elif defined(SIMULATION)
  return "";
#else
  return CLOUD_WIFI_PASSWORD;
#endif
}
const char* username() {
  return cloud() ? "" : LOCAL_USERNAME;
}
const char* password() {
  return cloud() ? "" : LOCAL_PASSWORD;
}
const char* host() {
  return brokerHost.c_str();
}
uint16_t port() {
  return configuredPort;
}
void broker(const char* h) {
#ifdef NET_MODE_LOCAL
  brokerHost = h;
  prefs.putString("host", brokerHost);
#else
  (void)h;
#endif
}
void brokerPort(uint16_t p) {
#ifdef NET_MODE_LOCAL
  configuredPort = p;
  prefs.putUShort("port", p);
#else
  (void)p;
#endif
}
void resetBroker() {
#ifdef NET_MODE_LOCAL
  broker(LOCAL_BROKER_HOST);
  brokerPort(LOCAL_BROKER_PORT);
#endif
}
}  // namespace net
