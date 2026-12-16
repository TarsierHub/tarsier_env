// Runs on every platform (VM and browsers) to make sure the public library
// doesn't depend on `dart:io`.
import 'package:tarsier_env/tarsier_env.dart';
import 'package:test/test.dart';

void main() {
  test('parseEnv works on the current platform', () {
    final env = parseEnv('HOST=localhost\nURL="http://\${HOST}" # comment');
    expect(env, {'HOST': 'localhost', 'URL': 'http://localhost'});
    expect(convertType<bool>('yes'), isTrue);
  });

  test('loadEnvFile is unsupported on the web', () {
    expect(loadEnvFile('.env'), throwsUnsupportedError);
  }, testOn: 'browser');
}
