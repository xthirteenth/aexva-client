import 'dart:convert';

import 'package:http/http.dart' as http;

import '../../domain/subscription.dart';
import 'subscription_repository.dart';

class HttpSubscriptionRepository implements SubscriptionRepository {
  HttpSubscriptionRepository({http.Client? client})
    : _client = client ?? http.Client();

  static const _maxDocumentBytes = 1024 * 1024;
  final http.Client _client;

  @override
  Future<AexvaSubscription> fetch(Uri subscriptionUri) async {
    _validateUri(subscriptionUri);

    final request = http.Request('GET', subscriptionUri)
      ..followRedirects = false
      ..headers['Accept'] = 'application/json'
      ..headers['X-AEXVA-Client'] = '1'
      ..headers['User-Agent'] = 'AEXVA/0.1';

    final response = await _client
        .send(request)
        .timeout(const Duration(seconds: 20));
    if (response.statusCode >= 300 && response.statusCode < 400) {
      throw const SubscriptionFetchException(
        'Ссылка подписки перенаправляет на другой адрес. Обнови её в личном кабинете.',
      );
    }
    if (response.statusCode != 200) {
      throw SubscriptionFetchException(_messageForStatus(response.statusCode));
    }

    final contentType = response.headers['content-type']?.toLowerCase() ?? '';
    if (!contentType.contains('application/json')) {
      throw const SubscriptionFetchException(
        'Сервер вернул неподдерживаемый формат подписки.',
      );
    }

    final bytes = <int>[];
    await for (final chunk in response.stream.timeout(
      const Duration(seconds: 20),
    )) {
      if (bytes.length + chunk.length > _maxDocumentBytes) {
        throw const SubscriptionFetchException(
          'Документ подписки превышает допустимый размер.',
        );
      }
      bytes.addAll(chunk);
    }

    try {
      final decoded = jsonDecode(utf8.decode(bytes));
      if (decoded is! Map<String, dynamic>) {
        throw const FormatException();
      }
      return AexvaSubscription.fromJson(decoded);
    } on FormatException {
      throw const SubscriptionFetchException(
        'Не удалось прочитать подписку AEXVA. Проверь ссылку или обратись в поддержку.',
      );
    }
  }

  void _validateUri(Uri uri) {
    final host = uri.host.toLowerCase();
    final isAexvaHost =
        host == 'aexva.online' ||
        host.endsWith('.aexva.online') ||
        host == 'aexva.shop' ||
        host.endsWith('.aexva.shop');
    if (uri.scheme != 'https' ||
        !isAexvaHost ||
        uri.userInfo.isNotEmpty ||
        uri.hasFragment) {
      throw const SubscriptionFetchException(
        'Нужна корректная HTTPS-ссылка подписки AEXVA.',
      );
    }
  }

  String _messageForStatus(int statusCode) {
    if (statusCode == 401 || statusCode == 403 || statusCode == 404) {
      return 'Подписка не найдена или ссылка недействительна.';
    }
    if (statusCode == 429) {
      return 'Слишком много запросов. Попробуй немного позже.';
    }
    if (statusCode >= 500) {
      return 'Сервис подписок временно недоступен.';
    }
    return 'Не удалось загрузить подписку (HTTP $statusCode).';
  }
}

class SubscriptionFetchException implements Exception {
  const SubscriptionFetchException(this.message);
  final String message;

  @override
  String toString() => message;
}
