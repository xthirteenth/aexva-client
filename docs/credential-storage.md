# Subscription credential storage

The AEXVA subscription URL is a bearer credential. Possession of the URL may be sufficient to retrieve the user's subscription, so it must be handled as a secret.

## Implementation

- `SubscriptionCredentialStore` isolates persistence from the UI.
- `SecureSubscriptionCredentialStore` uses `flutter_secure_storage`.
- Android storage is encrypted using the package's Android Keystore-backed cipher implementation.
- iOS storage uses Keychain.
- Only the subscription URL is persisted. The parsed subscription document and engine configuration are not written to ordinary preferences or files.
- The URL is not shown again after import and is not included in application logs or diagnostics.
- Startup performs a fresh HTTPS fetch using the stored URL. The server remains authoritative for expiry, revocation, traffic limits, and bans.
- The user can explicitly remove the saved URL from the device.

## Security boundaries

This does not make a compromised or rooted device trustworthy. Do not treat local state as proof of entitlement. Never log the URL, token, raw engine profile, or generated configuration. Avoid analytics events containing user-entered subscription URLs. A future logout/revoke flow must delete the local credential and, separately, revoke it server-side where supported.

## Dependency note

`flutter_secure_storage` 11.2.x requires Dart 3.8 or newer and Android API 23 or newer. The project already targets iOS 15.0. Confirm the final Android `minSdk` and plugin build on the pinned Flutter toolchain before release.
