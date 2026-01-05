# SSDP Roku Remote

A minimal Android Flutter app that discovers Roku devices via SSDP and sends directional commands via ECP (External Control Protocol).

## Features

- **SSDP Discovery**: Finds Roku devices on your local network
- **ECP Control**: Sends Up/Down/Left/Right commands to the selected Roku
- **No cloud/backend**: All communication is local LAN only

## Requirements

- Flutter SDK (3.0+)
- Android device (physical device recommended)
- Python 3.7+ (for mock server, if no real Roku)
- Roku device OR the mock server running on the same network

## Quick Start

### 1. Clone and install dependencies

```bash
git clone <repo-url>
cd ssdp_roku_remote
flutter pub get
```

### 2. Start the Mock Roku Server (if you don't have a real Roku)

In a separate terminal:

```bash
cd mock_roku_server
python3 mock_roku.py
```

You'll see:

```info
============================================================
  MOCK ROKU SERVER
============================================================
  Device Name:  Mock Roku (Dev)
  Local IP:     192.168.1.XXX
  ECP:          http://192.168.1.XXX:8060
============================================================
```

**Note the IP address** - your Android device must be on the same network.

### 3. Build and install the app

Connect your Android device via USB (or use wireless ADB):

```bash
# Build the APK
flutter build apk --debug

# Install on connected device
adb install build/app/outputs/flutter-apk/app-debug.apk
```

Or run directly:

```bash
flutter run
```

### 4. Use the app

1. Open **SSDP Roku Remote** on your Android device
2. Tap **"Scan for Devices"**
3. Wait for devices to appear (the mock server or real Roku)
4. Tap a device to select it
5. Use the directional pad (Up/Down/Left/Right)

### 5. Verify it works

If using the mock server, you'll see commands logged:

```info
[12:34:56.789] ECP POST /keypress/Up from 192.168.1.50
[12:34:56.789]   *** KEYPRESS: Up ***
[12:34:56.789]   Command received: ⬆️  UP
```

## Using with a Real Roku

1. Ensure Roku and Android are on the **same WiFi network**
2. On Roku: Go to **Settings → System → Advanced system settings → Control by mobile apps** → Set to **"Enabled"**
3. Run the app and scan - the Roku should appear
4. Commands will control the actual Roku device

## Project Structure

```info
lib/
├── main.dart                      # App entry point
├── models/
│   └── roku_device.dart           # Device data model
├── screens/
│   ├── discovery_screen.dart      # Device list UI
│   └── control_screen.dart        # D-pad control UI
└── services/
    ├── ssdp_discovery_service.dart # SSDP multicast discovery
    └── roku_command_service.dart   # ECP HTTP commands

mock_roku_server/
├── mock_roku.py                   # Python mock server
└── README.md                      # Mock server docs
```

## Android Permissions

The app requires these permissions (already configured in `AndroidManifest.xml`):

| Permission                    | Purpose                        |
| ----------------------------- | ------------------------------ |
| `INTERNET`                    | HTTP requests to ECP port 8060 |
| `ACCESS_NETWORK_STATE`        | Check network connectivity     |
| `ACCESS_WIFI_STATE`           | Get WiFi info                  |
| `CHANGE_WIFI_MULTICAST_STATE` | UDP multicast for SSDP         |

Plus `android:usesCleartextTraffic="true"` for HTTP (non-HTTPS) traffic.

## Troubleshooting

### App doesn't find any devices

1. **Check network**: Android and Roku/mock server must be on the same WiFi
2. **Check firewall**: Ports 1900 (UDP) and 8060 (TCP) must be open
3. **Check mock server**: Verify it's running and shows your local IP
4. **Try manual test**:

    ```bash
    curl http://<ROKU_IP>:8060/query/device-info
    ```

### Commands don't work on real Roku

1. Enable **Control by mobile apps** in Roku settings
2. Some Roku OS versions require developer mode for ECP

### Android emulator issues

Physical devices work best. Emulators have limited multicast support.

## Protocol Reference

- **SSDP**: Multicast to `239.255.255.250:1900`, search for `roku:ecp`
- **ECP**: HTTP POST to `http://<ip>:8060/keypress/<Key>`
  - Keys: `Up`, `Down`, `Left`, `Right`, `Select`, `Home`, `Back`

## License

MIT
