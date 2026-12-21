import 'dart:convert';

import 'package:aexva_client/core/subscription/aexva_subscription_link.dart';
import 'package:flutter_test/flutter_test.dart';

String link(String endpoint) =>
    'aexva://import/v1/${base64Url.encode(utf8.encode(endpoint)).replaceAll('=', '')}';

void main() {
  test('decodes the backend v1 link preserving API prefix and token', () {
    final endpoint = 'https://web.aexva.shop/api/sub/test-token';
    expect(parseAexvaSubscriptionLink(link(endpoint)).toString(), endpoint);
  });

  test('refuses direct HTTPS imports and malicious endpoints', () {
    for (final input in [
      'https://web.aexva.shop/api/sub/token',
      link('https://example.com/token'),
      link('https://aexva.shop.example.com/token'),
      link('http://web.aexva.shop/token'),
      link('https://name@web.aexva.shop/token'),
      link('https://web.aexva.shop/token?x=1'),
      link('https://web.aexva.shop/token#fragment'),
      'aexva://import/v2/invalid',
      'aexva://import/v1/!!!',
    ]) {
      expect(parseAexvaSubscriptionLink(input), isNull);
    }
  });
}
