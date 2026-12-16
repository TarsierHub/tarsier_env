import 'package:flutter_test/flutter_test.dart';

import 'package:tarsier_env_example/common/environment/env.dart';
import 'package:tarsier_env_example/main.dart';

void main() {
  setUp(() {
    Env.load('APP_NAME="Test App"\nDB_PORT=1234\n'
        'APP_SCHEME=https\nAPP_URL=\${APP_SCHEME}://example.com');
  });

  test('Env exposes typed values', () {
    expect(Env.isInitialized, isTrue);
    expect(Env.appName, 'Test App');
    expect(Env.appUrl, 'https://example.com');
    expect(Env.get<int>('DB_PORT'), 1234);
    expect(Env.get<bool>('APP_DEBUG', true), isTrue);
    expect(Env.has('MISSING'), isFalse);
  });

  testWidgets('Shows the environment variables', (tester) async {
    await tester.pumpWidget(const MyApp());

    expect(find.text('Test App'), findsWidgets);
    expect(find.text('1234'), findsWidgets); // Env.get<int>('DB_PORT', 5432)

    await tester.scrollUntilVisible(find.text('DB_PORT'), 100);
    expect(find.text('DB_PORT'), findsOneWidget);
  });
}
