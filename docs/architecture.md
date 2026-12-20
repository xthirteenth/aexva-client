# AEXVA Client architecture

## Product boundary

The mobile client is an AEXVA-only client. It must reject generic third-party profiles and accept only subscription credentials issued by AEXVA. The app must not call Remnawave administrative endpoints or make entitlement decisions locally.

## Layers

1. **Presentation (Flutter/Dart)** — subscription entry, server list, connection state, traffic counters, settings.
2. **Subscription provider** — retrieves and validates the AEXVA subscription document. It is intentionally independent from the current Remnawave URL/format.
3. **Domain model** — normalized `Subscription`, `Server`, `Entitlement`, and `ConnectionStatus` objects. No protocol-specific fields in widgets.
4. **VPN engine adapter** — narrow API for `prepare`, `connect(serverId)`, `disconnect`, status, traffic, and logs.
5. **Platform host** — Android `VpnService`; iOS `NetworkExtension` Packet Tunnel extension. VPN lifecycle must be owned by the OS-native service/extension, not by a Flutter screen lifecycle.

## Subscription flow

`AEXVA URL -> HTTPS fetch -> AEXVA response validation -> normalized model -> server selection -> engine config translation -> native VPN tunnel`

The first HTTP adapter now accepts the proposed AEXVA Subscription API v1 JSON document. The API contract is documented in [subscription-api-contract.md](subscription-api-contract.md) and is still a proposal: the backend endpoint, token semantics, and final host/path must be implemented and agreed before production use. The Flutter UI does not parse Remnawave formats directly.

## Security requirements

- Subscription token is a bearer secret. Never write it, full URL, or raw engine configuration to logs or analytics.
- The subscription URL is a bearer credential and is persisted only through `flutter_secure_storage`: Android encrypted storage backed by Android Keystore and iOS Keychain. It is never copied into preferences, app logs, crash reports, or UI text.
- On startup, the client re-fetches the saved subscription so server-side expiry, revocation, and entitlement changes remain authoritative. The raw URL is not prefilled into the text field. The user can explicitly delete the saved credential from the device.
- Validate TLS and the AEXVA subscription host allowlist before release.
- Do not embed Remnawave admin credentials or API tokens in the app.
- Revoke/expiry/traffic limits remain authoritative on the server.
- Keep generated engine configuration in memory where possible; redact credentials from diagnostics.

## Platform requirements

- Flutter 3.50.3 Android and iOS host projects are now checked in. Android application ID and iOS bundle ID are both `com.aexva.client`.
- Android VPN integration remains to be implemented: foreground service based on `VpnService`, system consent flow, protected service declaration, lifecycle recovery.
- iOS VPN integration remains to be implemented: Packet Tunnel Provider extension, Network Extension entitlement, App Group/shared secure state as required, physical-device testing and Apple signing.
- Shared Flutter UI does not remove the need for native platform code or platform-specific release testing.

## Repository rules

- Work on this DEV project and feature branches only.
- Do not deploy to production or modify production panel/nodes.
- Do not rewrite the existing AEXVA engine or change the current NaiveProxy/command mechanism as part of this client project.

## Engine integration gate

The mobile engine is intentionally not selected yet. `mbox` is the leading single-core candidate because it adds Mieru to the sing-box protocol ecosystem, but Android/iOS embedding and GPL-3.0 redistribution obligations remain unverified. Do not enable a fake connected state or implement a tunnel stub that captures traffic without forwarding it. The Connect action remains disabled until a real core and OS-native tunnel pass the device proof-of-concept matrix in [engine-decision.md](engine-decision.md).
