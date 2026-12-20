import 'package:flutter_secure_storage/flutter_secure_storage.dart';

abstract interface class SubscriptionCredentialStore {
  Future<String?> readSubscriptionUrl();
  Future<void> saveSubscriptionUrl(String value);
  Future<void> deleteSubscriptionUrl();
}

/// Stores the bearer subscription URL only in platform-protected storage.
/// Android uses encrypted storage backed by Android Keystore; iOS uses Keychain.
class SecureSubscriptionCredentialStore implements SubscriptionCredentialStore {
  SecureSubscriptionCredentialStore({FlutterSecureStorage? storage})
    : _storage = storage ?? FlutterSecureStorage();

  static const _subscriptionUrlKey = 'aexva.subscription.url.v1';
  final FlutterSecureStorage _storage;

  @override
  Future<String?> readSubscriptionUrl() =>
      _storage.read(key: _subscriptionUrlKey);

  @override
  Future<void> saveSubscriptionUrl(String value) =>
      _storage.write(key: _subscriptionUrlKey, value: value);

  @override
  Future<void> deleteSubscriptionUrl() =>
      _storage.delete(key: _subscriptionUrlKey);
}
