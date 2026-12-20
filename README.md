# AEXVA Client

A dedicated AEXVA VPN client for Android and iOS.

## Current status

Early scaffold. The current commit contains the product/architecture baseline and a Flutter UI shell. It does **not** yet import live subscriptions or establish VPN tunnels.

## Product scope

- AEXVA subscriptions only; no generic third-party profile importer.
- One shared Flutter UI for Android and iOS.
- Platform-native VPN lifecycle integration.
- VPN engine isolated behind an adapter so the subscription/API layer does not depend on a particular core.
- Remnawave remains the current source of user entitlements until a separate AEXVA Subscription API is implemented.

## Development

Requires Flutter SDK (Dart 3.7+). Android builds require Android SDK/NDK tooling. iOS builds and signing require macOS with Xcode and the Network Extension capability.

```bash
flutter pub get
flutter run
```

See [architecture](docs/architecture.md) and [engine decision](docs/engine-decision.md).
