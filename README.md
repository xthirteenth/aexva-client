# AEXVA Client

A dedicated AEXVA VPN client for Android and iOS.

## Current status

The Flutter app has Android/iOS host projects, subscription import and secure
credential storage, server selection, a native sing-box plugin adapter, and
connection/traffic state UI. The connect action calls the VPN engine; it does
not simulate a connected state.

Two backend contracts are still required and are not implemented by the current
backend:

- The subscription URL must return the AEXVA JSON document described in
  docs/subscription-api-contract.md.
- The profile endpoint must return a complete sing-box configuration as
  described in docs/mobile-profile-api-contract.md.

The pinned mbox native core has not yet been compiled against the Flutter
plugin. The iOS Packet Tunnel target has not yet been generated. No Android or
iOS native build, device tunnel, protocol, DNS-leak, or reconnect test has been
reported as passing. Until those gates pass, this is a development build, not a
production-ready VPN client.

## Product scope

- AEXVA subscriptions only; no generic third-party profile importer.
- One shared Flutter UI for Android and iOS.
- Platform-native Android VpnService and iOS Packet Tunnel lifecycle.
- VPN engine isolated behind an adapter.
- Remnawave remains the current source of user entitlements until the AEXVA
  mobile subscription/profile API is implemented.

## Development

Requires Flutter 3.50.3 and the Dart version bundled with it. Android native
builds require Android SDK, NDK, JDK 17 and Go 1.26. iOS native builds require
macOS, Xcode and the Network Extension capability.

For ordinary UI development:

~~~bash
flutter pub get
flutter run
~~~

For the native Android core and debug APK:

~~~bash
flutter pub get
tool/build_mbox_android.sh
flutter build apk --debug
~~~

For the native iOS core, Packet Tunnel target and app build:

~~~bash
flutter pub get
tool/build_mbox_ios.sh
tool/setup_ios.sh
~~~

The native build scripts enforce a minimum of 6 GiB RAM and 10 GiB free disk.
They deliberately refuse to run on the current small DEV server. Do not bypass
the guard on a production or application host. CI builds Android and iOS on
dedicated GitHub-hosted runners and checks out both source submodules.

See [architecture](docs/architecture.md),
[subscription API contract](docs/subscription-api-contract.md),
[mobile profile API contract](docs/mobile-profile-api-contract.md), and
[engine decision](docs/engine-decision.md).
