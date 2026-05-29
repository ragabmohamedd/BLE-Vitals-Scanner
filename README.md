# BLE Vitals Scanner

A Flutter app for scanning nearby Bluetooth Low Energy (BLE) devices, connecting to them, and displaying live sensor data.

Built for internship / technical assessment. Uses **only** `flutter_reactive_ble` — no WebSocket, no fake BLE simulation, no custom native Android/iOS code.

---

## Screenshots

| Scan (start) | Scan (devices found) |
|:------------:|:--------------------:|
| ![Scan start](docs/screenshots/01-scan.jpg) | ![Scan with devices](docs/screenshots/02-scan-devices.jpg) |

| Connected + Live Data | Services & characteristics |
|:---------------------:|:--------------------------:|
| ![Device connected](docs/screenshots/03-device-connected.jpg) | ![GATT services](docs/screenshots/04-services.jpg) |

---

## Features

- Real-time BLE scan with RSSI and signal strength
- Deduplicated device list (by `device.id`)
- Connect to a selected device and discover GATT services & characteristics
- Subscribe to all suitable **Notify / Indicate** characteristics
- **Read** characteristics with fallback polling
- Live Data UI: parsed value, raw bytes (hex), and a mini chart (last 50 readings)
- State management with **Cubit** (`flutter_bloc`)
- Android Bluetooth & Location permission handling
- Material 3 dark theme

---

## Tech Stack

| Technology | Purpose |
|------------|---------|
| [Flutter](https://flutter.dev) | UI |
| [flutter_reactive_ble](https://pub.dev/packages/flutter_reactive_ble) | Scan, connect, discover, notify/read |
| [flutter_bloc](https://pub.dev/packages/flutter_bloc) | `ScanCubit`, `DeviceCubit` |
| [permission_handler](https://pub.dev/packages/permission_handler) | Android permissions |
| [go_router](https://pub.dev/packages/go_router) | Navigation |

---

## Project Structure

```
lib/
├── core/
│   ├── constants/       # BLE UUIDs & constants
│   ├── enums/           # Connection phases
│   ├── errors/          # BLE exceptions
│   ├── permissions/     # PermissionService
│   └── utils/           # DataParser
├── data/
│   └── repositories/    # BleRepository
├── cubits/
│   ├── scan_cubit/      # Device scanning
│   └── device_cubit/    # Connection & live data
├── models/
│   └── ble_device_model.dart
├── screens/
│   ├── scan/            # Scan screen
│   └── device/          # Device & live data screen
└── main.dart
```

---

## Requirements

- Flutter SDK `^3.10.7`
- **Physical Android device** recommended (BLE is unreliable on emulators)
- Bluetooth enabled + Location enabled (required for scanning on Android 10–11)
- Android 6.0+ (API 23+)

---

## Setup & Run

```bash
cd ble_scanner

flutter pub get

flutter run
```

Build a debug APK:

```bash
flutter build apk --debug
```

---

## How to Use

1. Open the app and grant **Bluetooth** and **Location** permissions.
2. Tap **Start scan** and wait for devices to appear.
3. Tap a device in the list.
4. Wait for: `Connecting` → `Discovering services` → `Connected`.
5. On the **Live Data** card:
   - **Large number**: parsed value from incoming bytes
   - **Raw**: original bytes in hex
   - **Source**: characteristic that sent the last update
6. To leave: back button or the disconnect icon.

---

## BLE Flow

```
Scan → Select device → Stop scan → Connect
    → Discover services → Subscribe (Notify)
    → Read + polling → Display live data
```

---

## Supported UUIDs (priority)

Edit in `lib/core/constants/ble_constants.dart`:

| Service / Characteristic | UUID |
|--------------------------|------|
| Vitals (custom / simulator) | `12345678-1234-1234-1234-123456789abc` |
| Vitals characteristic | `abcdefab-cdef-abcd-efab-cdefabcdefab` |
| Heart Rate service | `0000180d-0000-1000-8000-00805f9b34fb` |
| Heart Rate measurement | `00002a37-0000-1000-8000-00805f9b34fb` |

After discovery, the app also subscribes to other **Notify/Read** characteristics (excluding generic GATT services `1800`, `1801`, `180a`).

---

## Data Parsing (`DataParser`)

| Input | Interpretation |
|-------|----------------|
| 2+ bytes | Big-endian integer ÷ 10 (e.g. `0x02 0xD5` → **72.5**) |
| Heart Rate (`0x2A37`) | Bluetooth SIG heart rate format |
| 1 byte | Raw byte value |

---

## Troubleshooting

| Issue | What to try |
|-------|-------------|
| No devices in list | Enable BT + Location, grant permissions, use a real phone |
| Stuck on Connecting | Move closer, disconnect the device from other apps |
| Connected but no Live Data | Device may not send sensor data (phones/speakers). Use a vitals simulator or HR band |
| `Targets found: 0` | Device has no readable/notifiable sensor characteristics |

---

## Android Permissions

Declared in `android/app/src/main/AndroidManifest.xml`:

- `BLUETOOTH`, `BLUETOOTH_SCAN`, `BLUETOOTH_CONNECT`
- `ACCESS_FINE_LOCATION`, `ACCESS_COARSE_LOCATION`

---

## Tests & Analysis

```bash
flutter analyze
flutter test
```

---

## Current Limitations

- **Android only** in this version (no custom iOS setup)
- No cloud sync or local history persistence
- No manual characteristic picker in the UI

---

## License

Educational / assessment project — not published to pub.dev (`publish_to: 'none'`).
