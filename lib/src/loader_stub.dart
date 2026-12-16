/// Loads and parses a `.env` file to retrieve environment variables.
///
/// Reads the `.env` file at [filePath] and parses it into a
/// `Map<String, String>` of key-value pairs.
///
/// File system access is not available on this platform (for example the
/// web), so this implementation always throws an [UnsupportedError]. Bundle
/// the `.env` file as an asset and use `parseEnv` on its content instead.
///
/// Example usage:
/// ```dart
/// final envVars = await loadEnvFile('.env');
/// print(envVars['APP_KEY']); // Access a specific variable
/// ```
Future<Map<String, String>> loadEnvFile(String filePath) async {
  throw UnsupportedError(
      'loadEnvFile is not supported on this platform. Load the content of '
      '"$filePath" (e.g. with rootBundle.loadString) and use parseEnv.');
}
