import 'package:flutter_test/flutter_test.dart';
import 'package:aexva_client/main.dart';

void main() {
  testWidgets('shows the AEXVA subscription-first home screen', (tester) async {
    await tester.pumpWidget(const AexvaApp());

    expect(find.text('AEXVA'), findsOneWidget);
    expect(find.text('Добавить подписку'), findsOneWidget);
    expect(find.text('Не подключено'), findsOneWidget);
    expect(find.text('Подключиться'), findsOneWidget);
  });
}
