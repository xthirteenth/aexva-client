# AEXVA Client

A dedicated AEXVA VPN client for Android and iOS.

## Current status

Early development build. The app now has a shared Flutter UI, generated Android and iOS host projects, an HTTPS AEXVA subscription fetch adapter, strict response validation, an AEXVA host allowlist, encrypted local credential storage (Android Keystore-backed storage / iOS Keychain), subscription restoration, and server-list rendering. The subscription JSON contract is a proposal and must be implemented by the AEXVA backend before a real production subscription can be imported. The Android `VpnService`, iOS Packet Tunnel extension, and real VPN engine integration are not implemented yet.

## Product scope

- AEXVA subscriptions only; no generic third-party profile importer.
- One shared Flutter UI for Android and iOS.
- Platform-native VPN lifecycle integration.
- VPN engine isolated behind an adapter so the subscription/API layer does not depend on a particular core.
- Remnawave remains the current source of user entitlements until a separate AEXVA Subscription API is implemented.

## Development

Requires Flutter 3.50+ (Dart 3.14+). Android builds require Android SDK/NDK tooling. iOS builds and signing require macOS with Xcode and the Network Extension capability.

```bash
flutter pub get
flutter run
```

See [architecture](docs/architecture.md), [subscription API contract](docs/subscription-api-contract.md), and [engine decision](docs/engine-decision.md).
