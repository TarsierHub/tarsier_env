/// This library provides tools for loading and managing environment variables
/// from `.env` files in Dart and Flutter applications. It helps developers
/// store configuration settings, such as API keys or database credentials,
/// outside the source code.
///
/// Usage:
/// - Run `dart run tarsier_env new` to create a `.env` file.
/// - Run `dart run tarsier_env generate` to generate a typed `Env` class.
/// - Use [parseEnv] to parse `.env` content on any platform (including web).
/// - Use [loadEnvFile] to load a `.env` file from disk (requires `dart:io`).
library;

import 'src/loader_stub.dart' if (dart.library.io) 'src/loader_io.dart';
import 'src/parser.dart';

export 'src/loader_stub.dart' if (dart.library.io) 'src/loader_io.dart'
    show loadEnvFile;
export 'src/parser.dart'
    show convertType, parseEnv, resolveReferences, resolvedDefaultValue;
