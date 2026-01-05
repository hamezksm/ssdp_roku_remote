# Mock Roku Server

A standalone Python server that simulates a Roku device for testing the Flutter app without real hardware.

## Features

- **SSDP Discovery**: Responds to M-SEARCH multicast requests on `239.255.255.250:1900`
- **ECP Commands**: Accepts keypress commands on port `8060`
- **No dependencies**: Uses Python standard library only

## Requirements

- Python 3.7+
- Same network as your Android device/emulator

## Usage

### 1. Start the mock server

```bash
cd mock_roku_server
python mock_roku.py
```

You'll see output like:

```info
============================================================
  MOCK ROKU SERVER
============================================================
  Device Name:  Mock Roku (Dev)
  Serial:       MOCKROKU123456
  Local IP:     192.168.1.100
  SSDP:         239.255.255.250:1900
  ECP:          http://192.168.1.100:8060
============================================================
```

### 2. Run the Flutter app

On your Android device (or emulator on the same network):

1. Open the app
2. Tap "Scan for Devices"
3. The mock Roku should appear in the list
4. Select it and use the directional pad

### 3. Watch the logs

The mock server logs all received commands:

```info
[12:34:56.789] SSDP M-SEARCH received from 192.168.1.50:54321
[12:34:56.790] Sent SSDP response
[12:34:58.123] ECP POST /keypress/Up from 192.168.1.50
[12:34:58.123]   *** KEYPRESS: Up ***
[12:34:58.123]   Command received: ⬆️  UP
```

## Testing from Terminal

You can also test the mock server directly:

```bash
# Test device info
curl http://localhost:8060/query/device-info

# Test keypress
curl -X POST http://localhost:8060/keypress/Up
curl -X POST http://localhost:8060/keypress/Down
curl -X POST http://localhost:8060/keypress/Left
curl -X POST http://localhost:8060/keypress/Right
```

## Network Notes

- The Android device must be on the **same local network** as the computer running the mock server
- If using an Android emulator, it may need special network configuration to reach the host machine
- Firewall must allow:
  - UDP port `1900` (SSDP)
  - TCP port `8060` (ECP)

## Troubleshooting

### App doesn't find the mock device

1. Check both devices are on the same network
2. Check firewall isn't blocking ports 1900 or 8060
3. Try the curl commands above to verify the server is running

### Android emulator can't reach host

- Use `10.0.2.2` instead of `localhost` to reach the host from Android emulator
- Or use a physical Android device on WiFi
