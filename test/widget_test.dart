import 'package:aexva_client/core/subscription/subscription_repository.dart';
import 'package:aexva_client/domain/subscription.dart';
import 'package:aexva_client/main.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart' show TextField;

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
      ],
    );
  }
}

void main() {
  testWidgets('shows the AEXVA subscription-first home screen', (tester) async {
    await tester.pumpWidget(const AexvaApp());

    expect(find.text('AEXVA'), findsOneWidget);
    expect(find.text('Добавить подписку'), findsOneWidget);
    expect(find.text('Не подключено'), findsOneWidget);
    expect(find.text('Подключиться'), findsOneWidget);
  });

  testWidgets('loads and displays AEXVA servers', (tester) async {
    await tester.pumpWidget(
      AexvaApp(subscriptionRepository: FakeSubscriptionRepository()),
    );
    await tester.enterText(
      find.byType(TextField),
      'https://web.aexva.shop/subscription/test-token',
    );
    await tester.tap(find.text('Добавить подписку'));
    await tester.pumpAndSettle();

    expect(find.text('Серверы · 1'), findsOneWidget);
    expect(find.text('Germany 1'), findsOneWidget);
    expect(find.text('DE'), findsOneWidget);
    expect(find.textContaining('Срок подписки:'), findsOneWidget);
  });
}
