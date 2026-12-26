# 0004 – Dependency policy and current dependencies

**Status:** Accepted · **Date:** 2026-12

## Policy

1. Only permissive licenses (MIT, BSD, Apache-2.0, ISC, Zlib).
2. No package may open network connections on its own. That excludes analytics, crash reporting, ads, remote config and font downloading.
3. Prefer well-maintained first-party (`flutter.dev`) packages.
4. Each new dependency is added to the table below with its reason.

## Current dependencies

| Package | Why | License |
|---|---|---|
| material_ui | Material widgets (replacement for the deprecated `package:flutter/material.dart` since Flutter 3.47) | BSD-3 |
| flutter_localizations, intl | Localization (ADR 0017), number and date formatting | BSD-3 |
| flutter_riverpod | State management (ADR 0003) | MIT |
| go_router | Navigation (ADR 0003) | BSD-3 |
| http | REST client on top of a pinned `dart:io` HttpClient | BSD-3 |
| crypto | SHA-256 certificate and SSH host key fingerprints | BSD-3 |
| flutter_secure_storage | Keystore/Keychain for secrets (ADR 0005) | BSD-3 |
| shared_preferences | Non-secret settings and server list | BSD-3 |
| local_auth | Biometric app lock | BSD-3 |
| xterm | Native terminal emulator (ADR 0007) | MIT |
| lucide_icons_flutter | Consistent outline icon set matching the mockups | ISC/MIT |
| package_info_plus | Version display in Settings | BSD-3 |
| url_launcher | Open the Proxmox web UI / noVNC and the project page | BSD-3 |
| dartssh2 | Direct SSH in the terminal (ADR 0008). Pure Dart; pulls in `pointycastle` (MIT) and `pinenacl` (MIT) | MIT |
| pinenacl | X25519, to show the public key of a WireGuard profile (ADR 0024). Was already there through dartssh2 | MIT |
| pointycastle | DES for the sign-in of VNC consoles (ADR 0025). Was already there through dartssh2 | MIT |
| xml | Reads the lists of WebDAV servers piece by piece. XML from a server is hostile input, no place for a parser of our own. Pure Dart, no network; pulls in `petitparser` (MIT) | MIT |

Dev: flutter_test, flutter_lints, integration_test (part of the Flutter SDK;
runs the flows on a device, not part of the app).

### Considered and rejected

| Package | Why not |
|---|---|
| connectivity_plus | Its Linux implementation depends on `dbus` and `nm` (MPL-2.0). Network changes are detected with `dart:io` instead (ADR 0009). |

The Android app additionally depends on `androidx.appcompat` for the
AppCompat launch theme that `local_auth` requires, and on:

| Library | Why | License |
|---|---|---|
| `com.wireguard.android:tunnel` | The official WireGuard tunnel (ADR 0024). Connects only to the endpoint of the profile. Its `libwg.so` and `libwg-quick.so` are GPL-2.0 and excluded from the APK; `libwg-go.so` is MIT | Apache-2.0 |
| `com.journeyapps:zxing-android-embedded`, `com.google.zxing:core` | Reading a QR code on the device. No Google services, no network | Apache-2.0 |
| `com.android.tools:desugar_jdk_libs` | Java 8+ API on Android 7, needed by the WireGuard library | GPL-2.0 with Classpath Exception (part of the OpenJDK class library; the exception exists for exactly this use and asks nothing of the app) |
