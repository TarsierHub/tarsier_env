import 'common/environment/env.dart';
import 'package:flutter/material.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Env.init();

  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      // Use the generated static getter...
      title: Env.appName ?? 'Flutter App',
      theme: ThemeData(colorSchemeSeed: Colors.brown, useMaterial3: true),
      // ...or read the value from the map.
      home: MyHomePage(title: Env.vars['APP_NAME'] ?? 'Flutter App'),
    );
  }
}

class MyHomePage extends StatelessWidget {
  const MyHomePage({super.key, required this.title});

  final String title;

  @override
  Widget build(BuildContext context) {
    // Typed values with a fallback when the key is missing or invalid.
    final typedValues = <String, Object>{
      "Env.get<String>('APP_ENDPOINT')": Env.get<String>('APP_ENDPOINT'),
      "Env.get<int>('DB_PORT', 5432)": Env.get<int>('DB_PORT', 5432),
      "Env.get<bool>('APP_DEBUG')": Env.get<bool>('APP_DEBUG'),
      "Env.get<double>('THRESHOLD')": Env.get<double>('THRESHOLD'),
      "Env.get<List<String>>('ALLOWED_HOSTS')":
          Env.get<List<String>>('ALLOWED_HOSTS'),
      "Env.get<String>('MISSING', 'fallback')":
          Env.get<String>('MISSING', 'fallback'),
    };
    final envVars = Env.vars.entries.toList();

    return Scaffold(
      appBar: AppBar(title: Text(title)),
      body: ListView(
        children: [
          Container(
            color: Colors.amber,
            padding: const EdgeInsets.all(12),
            child: const Text(
              'This is a demo on how to get the value from .env file.',
              textAlign: TextAlign.center,
            ),
          ),
          const _SectionHeader('Typed values'),
          for (final entry in typedValues.entries)
            ListTile(
              dense: true,
              leading: const Icon(Icons.code),
              title: Text(entry.key),
              subtitle: Text('${entry.value}'),
            ),
          const _SectionHeader('Environment variables'),
          for (final entry in envVars)
            ListTile(
              dense: true,
              leading: const Icon(Icons.settings),
              title: Text(
                entry.key,
                style: const TextStyle(fontWeight: FontWeight.bold),
              ),
              subtitle: Text(entry.value),
            ),
        ],
      ),
    );
  }
}

class _SectionHeader extends StatelessWidget {
  const _SectionHeader(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Container(
      color: colors.primary,
      padding: const EdgeInsets.all(16),
      child: Text(
        text,
        textAlign: TextAlign.center,
        style: TextStyle(
          fontSize: 16,
          fontWeight: FontWeight.bold,
          color: colors.onPrimary,
        ),
      ),
    );
  }
}
