# Local demo broker

The laptop, ESP32 and app need a reachable local network on a **2.4 GHz hotspot**.
Internet is not needed. Use the laptop's hotspot-facing IPv4 address, not localhost
and not the phone's gateway address. Some hotspots isolate clients; test
phone-to-laptop connectivity before demo day.

## Windows

1. Install [Eclipse Mosquitto](https://mosquitto.org/download/), including its clients.
2. If the Windows service already uses port 1883, stop that service or configure
   it with this file instead. Run only one broker on that port.
3. From the repository root, run `./local-broker/start.ps1`. It creates the data
   folder and launches Mosquitto with this configuration. Keep the console open.
4. Run `ipconfig` and note the WiFi adapter's IPv4 address on the hotspot.
5. Allow inbound TCP 1883 in Windows Defender Firewall for the hotspot's active
   network profile. Limit the rule to the local subnet. An administrator must
   create the rule if Windows asks for elevation.

## macOS

Install Mosquitto using `brew install mosquitto`, then from this folder run:

```sh
mkdir -p data
mosquitto -c mosquitto.conf -v
```

Use the WiFi IP shown in System Settings → WiFi → Details → TCP/IP.
Allow incoming Mosquitto connections if the firewall prompts.
A Homebrew-managed service may already use the port; stop it before this console
instance or point the service at this configuration.

## Connectivity check

On the laptop, subscribe using its actual hotspot IP:

```sh
mosquitto_sub -h LAPTOP_IP -p 1883 -t 'smarthouse/DEVICE_ID/#' -v
```

Use double quotes around the topic in Windows shells. Keep commands unretained.
The configuration listens on all interfaces because Mosquitto 2.x otherwise
defaults to loopback-only access. Anonymous access is for the private demo
hotspot. The commented password-file setup is available when required.
Persisted retained statuses survive restarts; both clients still request fresh
state when they reconnect. Stop the console cleanly with Ctrl+C to save state.

## Demo day

1. Enable the hotspot and explicitly choose **2.4 GHz**.
2. Connect the laptop and start Mosquitto with the provided configuration.
3. Find the laptop's hotspot IP.
4. Power the ESP32. In Serial, run `broker LAPTOP_IP`, then `net info`.
   If needed use `broker port 1883`. These values persist across power cycles.
5. In the app, open Settings → Local (Hotspot), enter the same laptop IP and
   device ID, then Save & Reconnect.
6. Confirm Connected, house online, and all feature statuses.
7. Turn hotspot internet off and repeat feature controls. Stop/restart Mosquitto
   to confirm automatic reconnection on both sides.
