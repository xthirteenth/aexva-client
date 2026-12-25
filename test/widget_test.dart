import 'dart:async';
import 'dart:convert';

import 'package:aexva_client/core/subscription/subscription_credential_store.dart';
import 'package:aexva_client/core/subscription/subscription_repository.dart';
import 'package:aexva_client/domain/subscription.dart';
import 'package:aexva_client/core/vpn/vpn_engine.dart';
import 'package:aexva_client/main.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter/widgets.dart' show Scrollable;
import 'package:material_ui/material_ui.dart' show TextField;

class FakeCredentialStore implements SubscriptionCredentialStore {
  String? savedUrl;

  @override
  Future<String?> readSubscriptionUrl() async => savedUrl;

  @override
  Future<void> saveSubscriptionUrl(String value) async => savedUrl = value;

  @override
  Future<void> deleteSubscriptionUrl() async => savedUrl = null;
}

class FakeVpnEngine implements VpnEngine {
  final _states = StreamController<VpnConnectionState>.broadcast();
  final _stats = StreamController<VpnTrafficStats>.broadcast();
  VpnConnectionState state = VpnConnectionState.disconnected;

  @override
  Future<void> prepare() async {}

  @override
  Future<void> connect(AexvaServer server) async {
    state = VpnConnectionState.connected;
    _states.add(state);
  }

  @override
  Future<void> disconnect() async {
    state = VpnConnectionState.disconnected;
    _states.add(state);
  }

  @override
  Stream<VpnConnectionState> get connectionStates async* {
    yield state;
    yield* _states.stream;
  }

  @override
  Stream<VpnTrafficStats> get trafficStats => _stats.stream;
}

class FakeSubscriptionRepository implements SubscriptionRepository {
  @override
  Future<AexvaSubscription> fetch(Uri subscriptionUri) async {
    return AexvaSubscription(
      id: 'sub_test',
      expiresAt: DateTime.utc(2027, 1, 31),
      servers: const [
        AexvaServer(
          id: 'de-1',
          name: 'Germany 1',
          countryCode: 'DE',
          engineProfileId: 'profile_de_1',
        ),
        AexvaServer(
          id: 'fi-1',
          name: 'Finland 1',
          countryCode: 'FI',
          engineProfileId: 'profile_fi_1',
        ),
      ],
    );
  }
}

String aexvaLink(String endpoint) =>
    'aexva://import/v1/${base64Url.encode(utf8.encode(endpoint)).replaceAll('=', '')}';

Future<void> reveal(
  WidgetTester tester,
  Finder target, {
  double delta = 160,
}) async {
  await tester.scrollUntilVisible(
    target,
    delta,
    scrollable: find.byType(Scrollable).first,
  );
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('shows the AEXVA subscription-first home screen', (tester) async {
    await tester.pumpWidget(
      AexvaApp(
        credentialStore: FakeCredentialStore(),
        vpnEngine: FakeVpnEngine(),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('AEXVA'), findsOneWidget);
    expect(find.text('Добавить подписку'), findsOneWidget);
    expect(find.text('Не подключено'), findsOneWidget);
    expect(find.text('Подключиться'), findsOneWidget);
  });

  testWidgets('loads and displays AEXVA servers', (tester) async {
    final store = FakeCredentialStore();
    await tester.pumpWidget(
      AexvaApp(
        subscriptionRepository: FakeSubscriptionRepository(),
        credentialStore: store,
        vpnEngine: FakeVpnEngine(),
      ),
    );
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byType(TextField),
      aexvaLink('https://web.aexva.shop/subscription/test-token'),
    );
    await tester.tap(find.text('Добавить подписку'));
    await tester.pumpAndSettle();

    expect(store.savedUrl, 'https://web.aexva.shop/subscription/test-token');
    await reveal(tester, find.textContaining('Срок подписки:'));
    expect(find.textContaining('Срок подписки:'), findsOneWidget);
    await reveal(tester, find.text('Удалить подписку с устройства'));
    expect(find.text('Удалить подписку с устройства'), findsOneWidget);
    await reveal(tester, find.text('Серверы · 2'));
    expect(find.text('Серверы · 2'), findsOneWidget);
    await reveal(tester, find.text('Germany 1'));
    expect(find.text('Germany 1'), findsOneWidget);
    expect(find.text('DE'), findsOneWidget);
    await reveal(tester, find.text('Finland 1'));
    await tester.tap(find.text('Finland 1'));
    await tester.pumpAndSettle();
    await reveal(tester, find.textContaining('Сервер: Finland 1.'));
    expect(find.textContaining('Сервер: Finland 1.'), findsOneWidget);
  });

  testWidgets(
    'deep link prepares import without automatic credential replacement',
    (tester) async {
      final store = FakeCredentialStore();
      final incoming = StreamController<Uri>.broadcast();
      addTearDown(incoming.close);
      await tester.pumpWidget(
        AexvaApp(
          subscriptionRepository: FakeSubscriptionRepository(),
          credentialStore: store,
          vpnEngine: FakeVpnEngine(),
          incomingLinks: incoming.stream,
        ),
      );
      await tester.pumpAndSettle();
      incoming.add(
        Uri.parse(aexvaLink('https://web.aexva.shop/subscription/test-token')),
      );
      await tester.pumpAndSettle();
      expect(store.savedUrl, isNull);
      await tester.tap(find.text('Добавить подписку'));
      await tester.pumpAndSettle();
      expect(store.savedUrl, 'https://web.aexva.shop/subscription/test-token');
    },
  );

  testWidgets('connects and disconnects through the VPN engine', (
    tester,
  ) async {
    final store = FakeCredentialStore();
    final engine = FakeVpnEngine();
    await tester.pumpWidget(
      AexvaApp(
        subscriptionRepository: FakeSubscriptionRepository(),
        credentialStore: store,
        vpnEngine: engine,
      ),
    );
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byType(TextField),
      aexvaLink('https://web.aexva.shop/subscription/test-token'),
    );
    await tester.tap(find.text('Добавить подписку'));
    await tester.pumpAndSettle();

    await reveal(tester, find.text('Подключиться'));
    await tester.tap(find.text('Подключиться'));
    await tester.pumpAndSettle();
    expect(engine.state, VpnConnectionState.connected);
    await reveal(tester, find.text('Защищённое соединение'), delta: -160);
    expect(find.text('Защищённое соединение'), findsOneWidget);
    expect(find.text('Отключиться'), findsOneWidget);

    await reveal(tester, find.text('Отключиться'));
    await tester.tap(find.text('Отключиться'));
    await tester.pumpAndSettle();
    expect(engine.state, VpnConnectionState.disconnected);
    expect(find.text('Не подключено'), findsOneWidget);
  });

  testWidgets(
    'restores a saved subscription without displaying its bearer URL',
    (tester) async {
      final store = FakeCredentialStore()
        ..savedUrl = 'https://web.aexva.shop/subscription/secret-token';
      await tester.pumpWidget(
        AexvaApp(
          subscriptionRepository: FakeSubscriptionRepository(),
          credentialStore: store,
          vpnEngine: FakeVpnEngine(),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.textContaining('secret-token'), findsNothing);
      await reveal(tester, find.text('Удалить подписку с устройства'));
      expect(find.text('Удалить подписку с устройства'), findsOneWidget);
      await reveal(tester, find.text('Germany 1'));
      expect(find.text('Germany 1'), findsOneWidget);
      await reveal(
        tester,
        find.text('Удалить подписку с устройства'),
        delta: -160,
      );
      await tester.tap(find.text('Удалить подписку с устройства'));
      await tester.pumpAndSettle();

      expect(store.savedUrl, isNull);
      expect(find.text('Germany 1'), findsNothing);
      expect(find.text('Не подключено'), findsOneWidget);
    },
  );
}
