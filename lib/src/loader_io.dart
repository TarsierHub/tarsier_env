import 'dart:io';

import 'parser.dart';

/// Loads and parses a `.env` file to retrieve environment variables.
///
/// Reads the `.env` file at [filePath] and parses it with [parseEnv] into a
/// `Map<String, String>` of key-value pairs, so the same parsing rules apply
/// (comments, quotes, inline comments and `${VAR}` references).
///
/// This function requires `dart:io` (CLI, server, desktop and mobile). In a
/// Flutter app, bundle the `.env` file as an asset and use [parseEnv] on its
/// content instead, which also works on the web.
///
/// Example usage:
/// ```dart
/// final envVars = await loadEnvFile('.env');
/// print(envVars['APP_KEY']); // Access a specific variable
/// ```
///
/// Throws:
/// - [FileSystemException] if the `.env` file does not exist or can't be read.
Future<Map<String, String>> loadEnvFile(String filePath) async {
  final file = File(filePath);
  if (!await file.exists()) {
    throw FileSystemException('The .env file was not found.', filePath);
  }
  return parseEnv(await file.readAsString());
}
