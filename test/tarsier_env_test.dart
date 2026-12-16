import 'dart:io';

import 'package:tarsier_env/src/generator.dart';
import 'package:tarsier_env/tarsier_env.dart';
import 'package:test/test.dart';

void main() {
  group('parseEnv', () {
    test('parses the README examples', () {
      const content = r'''
# Comment
APP_NAME="Flutter System"
APP_ENV=local
APP_KEY="qwbNB#OzGbS95Q="
APP_SCHEME=http
APP_DOMAIN=localhost #This is domain name
APP_URL="${APP_SCHEME}://${APP_DOMAIN}"
APP_PATH=/api/v1
APP_ENDPOINT="${APP_URL}${APP_PATH}"
''';
      expect(parseEnv(content), {
        'APP_NAME': 'Flutter System',
        'APP_ENV': 'local',
        'APP_KEY': 'qwbNB#OzGbS95Q=',
        'APP_SCHEME': 'http',
        'APP_DOMAIN': 'localhost',
        'APP_URL': 'http://localhost',
        'APP_PATH': '/api/v1',
        'APP_ENDPOINT': 'http://localhost/api/v1',
      });
    });

    test('keeps # without a preceding space and = inside values', () {
      final env = parseEnv('A=abc#123\nB=x=y==\nC=');
      expect(env, {'A': 'abc#123', 'B': 'x=y==', 'C': ''});
    });

    test('handles CRLF, export prefix and invalid lines', () {
      final env =
          parseEnv('export A=1\r\nINVALID LINE\r\n=no_key\r\nB = 2 \r\n');
      expect(env, {'A': '1', 'B': '2'});
    });

    test('quoted values keep spaces, # and ignore trailing comments', () {
      final env = parseEnv('A="hello # world" # comment\nB=\'  x \'');
      expect(env, {'A': 'hello # world', 'B': '  x '});
    });

    test('double quotes support escapes and multiple lines', () {
      final env = parseEnv('A="line1\\nline2 \\"q\\""\nB="first\nsecond"\nC=1');
      expect(env['A'], 'line1\nline2 "q"');
      expect(env['B'], 'first\nsecond');
      expect(env['C'], '1');
    });

    test('single quoted values are literal', () {
      final env = parseEnv("A=1\nB='\${A}\\n'");
      expect(env['B'], r'${A}\n');
    });

    test('resolves forward, missing, fallback and circular references', () {
      final env = parseEnv(r'''
URL=${HOST}/api
HOST=localhost
MISSING=[${NOPE}]
FALLBACK=${NOPE:-default}
X=${Y}
Y=${X}
''');
      expect(env['URL'], 'localhost/api');
      expect(env['MISSING'], '[]');
      expect(env['FALLBACK'], 'default');
      expect(env['X'], '');
      expect(env['Y'], '');
    });

    test('later definitions override earlier ones', () {
      expect(parseEnv('A=1\nA=2'), {'A': '2'});
    });
  });

  group('resolveReferences', () {
    test('resolves references in place', () {
      final env = {'APP_URL': 'http://localhost', 'API': r'${APP_URL}/api'};
      expect(resolveReferences(env)['API'], 'http://localhost/api');
      expect(env['API'], 'http://localhost/api');
    });
  });

  group('convertType', () {
    test('converts supported types', () {
      expect(convertType<String>('x'), 'x');
      expect(convertType<int>('42'), 42);
      expect(convertType<int>(' 42 '), 42);
      expect(convertType<int>('abc'), isNull);
      expect(convertType<double>('3.14'), 3.14);
      expect(convertType<num>('7'), 7);
      expect(convertType<List<String>>('a, b ,c'), ['a', 'b', 'c']);
      expect(convertType<int?>('5'), 5);
      expect(convertType<String?>('x'), 'x');
    });

    test('converts booleans', () {
      for (final value in ['true', 'TRUE', '1', 'yes', 'on']) {
        expect(convertType<bool>(value), isTrue, reason: value);
      }
      for (final value in ['false', '0', 'no', 'off']) {
        expect(convertType<bool>(value), isFalse, reason: value);
      }
      expect(convertType<bool>('maybe'), isNull);
    });

    test('returns null for unsupported types', () {
      expect(convertType<DateTime>('2024-01-01'), isNull);
    });
  });

  group('resolvedDefaultValue', () {
    test('returns the provided value', () {
      expect(resolvedDefaultValue<int>(5), 5);
    });

    test('returns type defaults', () {
      expect(resolvedDefaultValue<String>(null), '');
      expect(resolvedDefaultValue<int>(null), 0);
      expect(resolvedDefaultValue<double>(null), 0.0);
      expect(resolvedDefaultValue<bool>(null), isFalse);
      expect(resolvedDefaultValue<List<String>>(null), isEmpty);
      expect(resolvedDefaultValue<Map<String, String>>(null), isEmpty);
      expect(resolvedDefaultValue<String?>(null), isNull);
    });

    test('throws when there is no fallback', () {
      expect(() => resolvedDefaultValue<DateTime>(null), throwsArgumentError);
    });
  });

  group('loadEnvFile', () {
    late Directory tempDir;

    setUp(() => tempDir = Directory.systemTemp.createTempSync('tarsier_env'));
    tearDown(() => tempDir.deleteSync(recursive: true));

    test('loads and parses a file', () async {
      final file = File('${tempDir.path}/.env')
        ..writeAsStringSync('A=1\nB="\${A}2" # comment\n');
      expect(await loadEnvFile(file.path), {'A': '1', 'B': '12'});
    });

    test('throws when the file does not exist', () {
      expect(loadEnvFile('${tempDir.path}/missing.env'),
          throwsA(isA<FileSystemException>()));
    });
  });

  group('generator', () {
    test('toCamelCase', () {
      expect(toCamelCase('APP_NAME'), 'appName');
      expect(toCamelCase('aws.default-region'), 'awsDefaultRegion');
      expect(toCamelCase('__'), '');
    });

    test('getterNameFor avoids invalid and duplicate names', () {
      final used = <String>{};
      expect(getterNameFor('APP_NAME', used), 'appName');
      expect(getterNameFor('app.name', used), 'appName2');
      expect(getterNameFor('1PASSWORD', used), 'v1password');
      expect(getterNameFor('GET', used), 'getValue');
      expect(getterNameFor('CLASS', used), 'classValue');
      expect(getterNameFor('---', used), isNull);
    });

    test('generateEnvDartSource', () {
      final source = generateEnvDartSource(
          {'APP_NAME': 'x', r"WEIRD'$KEY": 'y'},
          assetPath: '.env.prod');
      expect(source, contains("fileName = '.env.prod'"));
      expect(
          source,
          contains("static String? get appName => "
              "_variables['APP_NAME'];"));
      expect(source, contains(r"_variables['WEIRD\'\$KEY']"));
      expect(source, isNot(contains("'x'"))); // Values are never embedded.
    });

    test('normalizeOutputPath', () {
      expect(normalizeOutputPath(null), 'env.dart');
      expect(normalizeOutputPath('lib'), 'env.dart');
      expect(normalizeOutputPath('common/environment/'),
          'common/environment/env.dart');
      expect(normalizeOutputPath(r'lib\config'), 'config/env.dart');
      expect(normalizeOutputPath('./lib/mylib/'), 'mylib/env.dart');
      expect(normalizeOutputPath('config/app_env.dart'), 'config/app_env.dart');
    });
  });

  group('updateMainDartSource', () {
    test('updates a block main and adds the import', () {
      const content = "import 'package:flutter/material.dart';\n\n"
          'void main() {\n  runApp(const MyApp());\n}\n';
      expect(
          updateMainDartSource(content, 'env.dart'),
          "import 'env.dart';\nimport 'package:flutter/material.dart';\n\n"
          'Future<void> main() async {\n'
          '  WidgetsFlutterBinding.ensureInitialized();\n'
          '  await Env.init();\n'
          '  runApp(const MyApp());\n}\n');
    });

    test('converts an arrow main', () {
      const content = "import 'package:flutter/material.dart';\n\n"
          'void main() => runApp(\n  const MyApp(),\n);\n\nclass A {}\n';
      final result = updateMainDartSource(content, 'env.dart')!;
      expect(
          result,
          contains('Future<void> main() async {\n'
              '  WidgetsFlutterBinding.ensureInitialized();\n'
              '  await Env.init();\n'
              '  runApp(\n  const MyApp(),\n);\n}\n\nclass A {}'));
    });

    test('adds Env.init after an existing ensureInitialized', () {
      const content = "import 'package:flutter/material.dart';\n"
          'Future<void> main() async {\n'
          '  WidgetsFlutterBinding.ensureInitialized();\n'
          '  runApp(const MyApp());\n}\n';
      final result = updateMainDartSource(content, 'env.dart')!;
      expect(
          result,
          contains('  WidgetsFlutterBinding.ensureInitialized();\n'
              '  await Env.init();\n  runApp'));
    });

    test('is idempotent and does not duplicate imports', () {
      const content = "import 'package:flutter/material.dart';\n"
          "import 'common/env.dart';\n"
          'Future<void> main() async {\n'
          '  WidgetsFlutterBinding.ensureInitialized();\n'
          '  await Env.init();\n'
          '  runApp(const MyApp());\n}\n';
      expect(updateMainDartSource(content, 'common/env.dart'), content);
    });

    test('keeps CRLF line endings', () {
      const content = "import 'a.dart';\r\nvoid main() {\r\n}\r\n";
      final result = updateMainDartSource(content, 'env.dart')!;
      expect(result.replaceAll('\r\n', ''), isNot(contains('\n')));
    });

    test('returns null without main', () {
      expect(updateMainDartSource('class A {}', 'env.dart'), isNull);
    });
  });

  group('updatePubspecSource', () {
    test('adds the asset under the top-level flutter section only', () {
      const content = 'name: app\n'
          'dependencies:\n'
          '  flutter:\n'
          '    sdk: flutter\n'
          '\n'
          'flutter:\n'
          '  uses-material-design: true\n';
      expect(
          updatePubspecSource(content, '.env'),
          'name: app\n'
          'dependencies:\n'
          '  flutter:\n'
          '    sdk: flutter\n'
          '\n'
          'flutter:\n'
          '  assets:\n'
          '    - .env\n'
          '  uses-material-design: true\n');
    });

    test('appends to an existing assets list', () {
      const content = 'flutter:\n  assets:\n    - images/\n  fonts: []\n';
      expect(updatePubspecSource(content, '.env'),
          'flutter:\n  assets:\n    - images/\n    - .env\n  fonts: []\n');
    });

    test('does nothing when the asset already exists', () {
      const content = "flutter:\n  assets:\n    - '.env'\n";
      expect(updatePubspecSource(content, '.env'), content);
    });

    test('creates the flutter section when missing', () {
      expect(updatePubspecSource('name: app\n', '.env'),
          'name: app\n\nflutter:\n  assets:\n    - .env\n');
    });
  });
}
