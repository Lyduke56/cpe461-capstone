#pragma once
// Copy to secrets.h (ignored). Examples compile but cannot connect until filled.
constexpr char DEVICE_ID[] = "cpe461-house-demo";
constexpr char HOTSPOT_SSID[] = "YOUR_2_4_GHZ_HOTSPOT";
constexpr char HOTSPOT_PASSWORD[] = "YOUR_HOTSPOT_PASSWORD";
constexpr char LOCAL_BROKER_HOST[] = "192.168.43.100";
constexpr unsigned short LOCAL_BROKER_PORT = 1883;
constexpr char LOCAL_USERNAME[] = "";
constexpr char LOCAL_PASSWORD[] = "";
// AWS IoT console > Settings > Device data endpoint (ATS hostname, no scheme).
constexpr char AWS_ENDPOINT[] = "YOUR_ENDPOINT-ats.iot.YOUR_REGION.amazonaws.com";
constexpr unsigned short AWS_PORT = 8883;  // Use 443 with ALPN if 8883 is blocked.
// Used by optional real-board AWS environment; Wokwi uses Wokwi-GUEST.
constexpr char CLOUD_WIFI_SSID[] = "YOUR_2_4_GHZ_WIFI";
constexpr char CLOUD_WIFI_PASSWORD[] = "YOUR_WIFI_PASSWORD";
