import 'dart:convert';

import 'package:aexva_client/core/subscription/http_subscription_repository.dart';
import 'package:aexva_client/domain/subscription.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

const validDocument = {
  'schema_version': 1,
  'subscription_id': 'sub_test_01',
  'expires_at': '2027-01-31T23:59:59Z',
  'servers': [
    {
      'id': 'de-1',
      'name': 'Germany 1',
      'country_code': 'de',
      'engine_profile_id': 'profile_de_1',
    },
  ],
};

void main() {
  group('AexvaSubscription.fromJson', () {
    test('normalizes server country codes and expiry', () {
      final subscription = AexvaSubscription.fromJson(validDocument);

      expect(subscription.id, 'sub_test_01');
      expect(subscription.expiresAt.isUtc, isTrue);
      expect(subscription.servers.single.countryCode, 'DE');
      expect(subscription.servers.single.engineProfileId, 'profile_de_1');
    });

    test('parses distinct direct and cascade server entries', () {
      final subscription = AexvaSubscription.fromJson({
        ...validDocument,
        'servers': [
          ...validDocument['servers'] as List,
          {
            'id': 'de-1-cascade',
            'name': 'Germany 1',
            'country_code': 'DE',
            'entry_country_code': 'ru',
            'engine_profile_id': 'de-1-cascade',
          },
        ],
      });
      expect(subscription.servers.first.entryCountryCode, isNull);
      expect(subscription.servers.last.entryCountryCode, 'RU');
      expect(subscription.servers.last.engineProfileId, 'de-1-cascade');
    });

    test(
      'native links are optional and only supported share schemes are kept',
      () {
        expect(AexvaSubscription.fromJson(validDocument).nativeLinks, isEmpty);
        final subscription = AexvaSubscription.fromJson({
          ...validDocument,
          'native_links': [
            'vless://test@example.com:443',
            'mierus://test:password@example.com?profile=DE&port=443&protocol=TCP',
            'https://example.com',
            1,
          ],
        });
        expect(subscription.nativeLinks, hasLength(2));
      },
    );

    test('rejects unsupported schema versions', () {
      expect(
        () =>
            AexvaSubscription.fromJson({...validDocument, 'schema_version': 2}),
        throwsFormatException,
      );
    });

    test('rejects malformed server entries', () {
      expect(
        () => AexvaSubscription.fromJson({
          ...validDocument,
          'servers': [
            {'id': 'de-1', 'name': 'Germany', 'country_code': 'DE'},
          ],
        }),
        throwsFormatException,
      );
    });
  });

  group('HttpSubscriptionRepository', () {
    test('fetches and parses an AEXVA JSON subscription', () async {
      final client = MockClient((request) async {
        expect(request.url.host, 'web.aexva.shop');
        expect(request.headers['Accept'], 'application/json');
        return http.Response(
          jsonEncode(validDocument),
          200,
          headers: {'content-type': 'application/json; charset=utf-8'},
        );
      });
      final repository = HttpSubscriptionRepository(client: client);

      final subscription = await repository.fetch(
        Uri.parse('https://web.aexva.shop/subscription/token'),
      );

      expect(subscription.servers.single.name, 'Germany 1');
      client.close();
    });

    test('rejects non-AEXVA hosts before making a request', () async {
      var requestSent = false;
      final client = MockClient((request) async {
        requestSent = true;
        return http.Response('{}', 200);
      });
      final repository = HttpSubscriptionRepository(client: client);

      await expectLater(
        repository.fetch(Uri.parse('https://example.com/sub/token')),
        throwsA(isA<SubscriptionFetchException>()),
      );
      expect(requestSent, isFalse);
      client.close();
    });

    test('does not follow redirects', () async {
      final client = MockClient((request) async => http.Response('', 302));
      final repository = HttpSubscriptionRepository(client: client);

      await expectLater(
        repository.fetch(Uri.parse('https://aexva.online/sub/token')),
        throwsA(isA<SubscriptionFetchException>()),
      );
      client.close();
    });

    test('rejects non-JSON responses', () async {
      final client = MockClient(
        (request) async => http.Response(
          '<html>login</html>',
          200,
          headers: {'content-type': 'text/html'},
        ),
      );
      final repository = HttpSubscriptionRepository(client: client);

      await expectLater(
        repository.fetch(Uri.parse('https://aexva.online/sub/token')),
        throwsA(isA<SubscriptionFetchException>()),
      );
      client.close();
    });
  });
}
