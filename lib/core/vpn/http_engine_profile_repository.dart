import 'dart:convert';

import 'package:http/http.dart' as http;

import '../../domain/subscription.dart';
import '../subscription/subscription_credential_store.dart';
import 'engine_profile_repository.dart';

/// Loads a short-lived sing-box profile using the bearer subscription URL.
///
/// The backend contract is documented in docs/mobile-profile-api-contract.md.
/// The profile URL is derived from the subscription URL so the bearer token
/// stays on the AEXVA host and is never copied into headers or logs.
class HttpEngineProfileRepository implements EngineProfileRepository {
  HttpEngineProfileRepository({
    required SubscriptionCredentialStore credentialStore,
    http.Client? client,
  }) : _credentialStore = credentialStore,
       _client = client ?? http.Client();

  static const _maxDocumentBytes = 512 * 1024;
  final SubscriptionCredentialStore _credentialStore;
  final http.Client _client;

  @override
  Future<String> loadConfig(AexvaServer server) async {
    final savedUrl = await _credentialStore.readSubscriptionUrl();
    if (savedUrl == null) {
      throw const EngineProfileException('Сначала добавь подписку AEXVA.');
    }

    final subscriptionUri = Uri.tryParse(savedUrl);
    if (subscriptionUri == null || !_isAllowedAexvaUri(subscriptionUri)) {
      throw const EngineProfileException(
        'Сохранённая ссылка подписки недействительна. Добавь её заново.',
      );
    }

    final pathSegments =
        subscriptionUri.pathSegments
            .where((segment) => segment.isNotEmpty)
            .toList(growable: true)
          ..add('profiles')
          ..add(server.engineProfileId);
    final profileUri = subscriptionUri.replace(
      pathSegments: pathSegments,
      fragment: null,
    );

    final request = http.Request('GET', profileUri)
      ..followRedirects = false
      ..headers['Accept'] = 'application/json'
      ..headers['X-AEXVA-Client'] = '1'
      ..headers['User-Agent'] = 'AEXVA/0.1';

    final response = await _client
        .send(request)
        .timeout(const Duration(seconds: 20));
    if (response.statusCode >= 300 && response.statusCode < 400) {
      throw const EngineProfileException(
        'Сервер профилей перенаправляет запрос. Обратись в поддержку AEXVA.',
      );
    }
    if (response.statusCode == 401 ||
        response.statusCode == 403 ||
        response.statusCode == 404) {
      throw const EngineProfileException(
        'Профиль сервера недоступен. Обнови подписку или проверь её срок.',
      );
    }
    if (response.statusCode != 200) {
      throw const EngineProfileException(
        'Не удалось получить конфигурацию VPN-сервера.',
      );
    }

    final contentType = response.headers['content-type']?.toLowerCase() ?? '';
    if (!contentType.contains('application/json')) {
      throw const EngineProfileException(
        'Сервер вернул неподдерживаемый формат VPN-профиля.',
      );
    }

    final bytes = <int>[];
    await for (final chunk in response.stream.timeout(
      const Duration(seconds: 20),
    )) {
      if (bytes.length + chunk.length > _maxDocumentBytes) {
        throw const EngineProfileException(
          'Конфигурация VPN превышает допустимый размер.',
        );
      }
      bytes.addAll(chunk);
    }

    try {
      final decoded = jsonDecode(utf8.decode(bytes));
      if (decoded is! Map<String, dynamic> ||
          decoded['schema_version'] != 1 ||
          decoded['profile_id'] != server.engineProfileId) {
        throw const FormatException();
      }
      final config = decoded['config'];
      if (config is! Map<String, dynamic>) {
        throw const FormatException();
      }
      final outbounds = config['outbounds'];
      if (outbounds is! List || outbounds.isEmpty) {
        throw const FormatException();
      }
      return jsonEncode(config);
    } on FormatException {
      throw const EngineProfileException(
        'VPN-профиль повреждён или имеет неподдерживаемую версию.',
      );
    }
  }

  bool _isAllowedAexvaUri(Uri uri) {
    final host = uri.host.toLowerCase();
    final allowedHost =
        host == 'aexva.online' ||
        host.endsWith('.aexva.online') ||
        host == 'aexva.shop' ||
        host.endsWith('.aexva.shop');
    return uri.scheme == 'https' &&
        allowedHost &&
        uri.userInfo.isEmpty &&
        !uri.hasFragment;
  }
}

class EngineProfileException implements Exception {
  const EngineProfileException(this.message);
  final String message;

  @override
  String toString() => message;
}
