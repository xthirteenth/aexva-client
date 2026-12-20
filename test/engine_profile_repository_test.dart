import 'dart:convert';

import 'package:aexva_client/core/subscription/subscription_credential_store.dart';
import 'package:aexva_client/core/vpn/http_engine_profile_repository.dart';
import 'package:aexva_client/domain/subscription.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

class FakeCredentialStore implements SubscriptionCredentialStore {
  FakeCredentialStore(this.savedUrl);

  final String? savedUrl;

  @override
  Future<String?> readSubscriptionUrl() async => savedUrl;

  @override
  Future<void> saveSubscriptionUrl(String value) async {}

  @override
  Future<void> deleteSubscriptionUrl() async {}
}

const profileDocument = {
  'schema_version': 1,
  'profile_id': 'profile-de-1',
  'config': {
    'inbounds': [],
    'outbounds': [
      {
        'type': 'mieru',
        'tag': 'proxy',
        'server': 'node.example',
        'server_port': 443,
        'transport': 'TCP',
        'username': 'test-user',
        'password': 'test-secret',
      },
    ],
    'route': {'final': 'proxy'},
  },
};

const testServer = AexvaServer(
  id: 'de-1',
  name: 'Germany 1',
  countryCode: 'DE',
  engineProfileId: 'profile-de-1',
);

void main() {
  group('HttpEngineProfileRepository', () {
    test('resolves an opaque profile id under the subscription URL', () async {
      final client = MockClient((request) async {
        expect(
          request.url.path,
          '/subscription/bearer-token/profiles/profile-de-1',
        );
        expect(request.headers['Accept'], 'application/json');
        expect(request.headers.containsKey('Authorization'), isFalse);
        return http.Response(
          jsonEncode(profileDocument),
          200,
          headers: {'content-type': 'application/json; charset=utf-8'},
        );
      });
      final repository = HttpEngineProfileRepository(
        credentialStore: FakeCredentialStore(
          'https://web.aexva.shop/subscription/bearer-token',
        ),
        client: client,
      );

      final config = await repository.loadConfig(testServer);

      expect(jsonDecode(config), profileDocument['config']);
      client.close();
    });

    test('rejects a response for a different profile id', () async {
      final client = MockClient(
        (request) async => http.Response(
          jsonEncode({...profileDocument, 'profile_id': 'another-profile'}),
          200,
          headers: {'content-type': 'application/json'},
        ),
      );
      final repository = HttpEngineProfileRepository(
        credentialStore: FakeCredentialStore(
          'https://web.aexva.shop/subscription/bearer-token',
        ),
        client: client,
      );

      await expectLater(
        repository.loadConfig(testServer),
        throwsA(isA<EngineProfileException>()),
      );
      client.close();
    });

    test(
      'rejects non-AEXVA subscription hosts before making a request',
      () async {
        var requestSent = false;
        final client = MockClient((request) async {
          requestSent = true;
          return http.Response('{}', 200);
        });
        final repository = HttpEngineProfileRepository(
          credentialStore: FakeCredentialStore(
            'https://example.com/subscription/bearer-token',
          ),
          client: client,
        );

        await expectLater(
          repository.loadConfig(testServer),
          throwsA(isA<EngineProfileException>()),
        );
        expect(requestSent, isFalse);
        client.close();
      },
    );

    test('rejects a profile without outbounds', () async {
      final client = MockClient(
        (request) async => http.Response(
          jsonEncode({
            ...profileDocument,
            'config': {'inbounds': [], 'outbounds': []},
          }),
          200,
          headers: {'content-type': 'application/json'},
        ),
      );
      final repository = HttpEngineProfileRepository(
        credentialStore: FakeCredentialStore(
          'https://web.aexva.shop/subscription/bearer-token',
        ),
        client: client,
      );

      await expectLater(
        repository.loadConfig(testServer),
        throwsA(isA<EngineProfileException>()),
      );
      client.close();
    });
  });
}
