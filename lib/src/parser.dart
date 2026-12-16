/// Platform-independent `.env` parsing and value conversion helpers.
///
/// Nothing in this file depends on `dart:io`, so it can be used on every
/// platform, including the web and WebAssembly.
library;

/// Matches `${VAR_NAME}` and `${VAR_NAME:-fallback}` references.
final RegExp _referencePattern =
    RegExp(r'\$\{([A-Za-z_][A-Za-z0-9_.]*)(?::-([^}]*))?\}');

/// Matches an inline comment: a `#` preceded by at least one whitespace.
final RegExp _inlineCommentPattern = RegExp(r'\s+#');

/// Matches an optional leading `export ` keyword (shell compatible files).
final RegExp _exportPrefixPattern = RegExp(r'^export\s+');

/// Parses the `.env` file [content] into a `Map<String, String>`.
///
/// Parsing rules:
/// - Empty lines and lines starting with `#` are ignored.
/// - An optional leading `export ` keyword is ignored (`export KEY=value`).
/// - Unquoted values: an inline comment is removed only when there is
///   whitespace before `#` (`KEY=abc#123` keeps `abc#123`).
/// - Double quoted values (`"..."`) may contain `#`, span several lines and
///   support the escape sequences `\n`, `\r`, `\t`, `\"` and `\\`.
/// - Single quoted values (`'...'`) are taken literally: no escapes and no
///   variable references are resolved.
/// - Variable references (`${VAR_NAME}`, or `${VAR_NAME:-fallback}`) are
///   resolved in unquoted and double quoted values. See [resolveReferences].
/// - Lines without `=` are ignored.
///
/// Example:
/// ```dart
/// const content = 'APP_NAME="My App"\nAPP_URL=http://localhost\n'
///     'API_URL=${APP_URL}/api';
/// final envVars = parseEnv(content);
/// print(envVars['APP_NAME']); // My App
/// print(envVars['API_URL']); // http://localhost/api
/// ```
Map<String, String> parseEnv(String content) {
  final envMap = <String, String>{};
  final literalKeys = <String>{};
  final lines = content.split(RegExp(r'\r\n|\r|\n'));

  for (var i = 0; i < lines.length; i++) {
    var line = lines[i].trim();
    if (line.isEmpty || line.startsWith('#')) continue;

    line = line.replaceFirst(_exportPrefixPattern, '');

    final separatorIndex = line.indexOf('=');
    if (separatorIndex <= 0) continue;

    final key = line.substring(0, separatorIndex).trim();
    if (key.isEmpty || key.contains(RegExp(r'\s'))) continue;

    var rawValue = line.substring(separatorIndex + 1).trimLeft();
    String value;

    final quote = rawValue.isNotEmpty ? rawValue[0] : '';
    if (quote == '"' || quote == "'" || quote == '`') {
      // Quoted value: look for the closing quote, possibly on a later line.
      var closing = _findClosingQuote(rawValue, quote, 1);
      var j = i;
      while (closing == -1 && j + 1 < lines.length) {
        j++;
        rawValue = '$rawValue\n${lines[j]}';
        closing = _findClosingQuote(rawValue, quote, 1);
      }

      if (closing == -1) {
        // No closing quote at all: treat the line as an unquoted value.
        value = _stripInlineComment(line.substring(separatorIndex + 1)).trim();
      } else {
        i = j;
        value = rawValue.substring(1, closing);
        if (quote == '"') {
          value = _unescape(value);
        } else if (quote == "'") {
          literalKeys.add(key);
        }
      }
    } else {
      value = _stripInlineComment(rawValue).trim();
    }

    envMap[key] = value;
    if (quote != "'") literalKeys.remove(key);
  }

  return _resolveAll(envMap, literalKeys);
}

/// Resolves variable references within the environment map.
///
/// A value containing `${VAR_NAME}` gets the reference replaced with the
/// value of `VAR_NAME`. A reference may declare a fallback with
/// `${VAR_NAME:-fallback}`, used when `VAR_NAME` is missing or empty.
/// A reference to an undefined variable (without fallback) is replaced with
/// an empty string. References may point to variables declared later in the
/// map, and circular references are replaced with an empty string.
///
/// The map is updated in place and also returned.
///
/// Example:
/// ```dart
/// final env = {'APP_URL': 'http://localhost', 'API_PATH': r'${APP_URL}/api'};
/// final resolved = resolveReferences(env);
/// print(resolved['API_PATH']); // http://localhost/api
/// ```
Map<String, String> resolveReferences(Map<String, String> envMap) =>
    _resolveAll(envMap, const <String>{});

Map<String, String> _resolveAll(
    Map<String, String> envMap, Set<String> literalKeys) {
  final raw = Map<String, String>.of(envMap);
  final resolved = <String, String>{};

  String resolve(String key, Set<String> visiting) {
    final cached = resolved[key];
    if (cached != null) return cached;

    final value = raw[key];
    if (value == null) return '';
    if (literalKeys.contains(key) || !value.contains(r'${')) {
      return resolved[key] = value;
    }
    if (!visiting.add(key)) return ''; // Circular reference.

    final result = value.replaceAllMapped(_referencePattern, (match) {
      final refKey = match.group(1)!;
      final fallback = match.group(2);
      final refValue = raw.containsKey(refKey) ? resolve(refKey, visiting) : '';
      if (refValue.isEmpty && fallback != null) return fallback;
      return refValue;
    });

    visiting.remove(key);
    return resolved[key] = result;
  }

  for (final key in raw.keys) {
    envMap[key] = resolve(key, <String>{});
  }
  return envMap;
}

/// Returns the index of the closing [quote] in [text], starting at [start].
///
/// For double quotes, a quote escaped with a backslash is skipped.
int _findClosingQuote(String text, String quote, int start) {
  for (var i = start; i < text.length; i++) {
    final char = text[i];
    if (quote == '"' && char == r'\') {
      i++; // Skip the escaped character.
      continue;
    }
    if (char == quote) return i;
  }
  return -1;
}

String _stripInlineComment(String value) {
  final match = _inlineCommentPattern.firstMatch(value);
  return match == null ? value : value.substring(0, match.start);
}

String _unescape(String value) {
  if (!value.contains(r'\')) return value;
  final buffer = StringBuffer();
  for (var i = 0; i < value.length; i++) {
    final char = value[i];
    if (char != r'\' || i + 1 >= value.length) {
      buffer.write(char);
      continue;
    }
    final next = value[++i];
    switch (next) {
      case 'n':
        buffer.write('\n');
      case 'r':
        buffer.write('\r');
      case 't':
        buffer.write('\t');
      case '"':
        buffer.write('"');
      case r'\':
        buffer.write(r'\');
      default:
        buffer
          ..write(r'\')
          ..write(next);
    }
  }
  return buffer.toString();
}

/// Returns the [Type] of [T]. Used to compare nullable types.
Type _typeOf<T>() => T;

/// Whether [T] is [S] or its nullable counterpart `S?`.
bool _isType<T, S>() => T == S || T == _typeOf<S?>();

/// Returns a default value of type `T` if none is provided.
///
/// When [defaultValue] is `null`:
/// - Nullable types (`String?`, `int?`, `dynamic`...) default to `null`.
/// - `String` defaults to `''`.
/// - `int` defaults to `0`.
/// - `double` and `num` default to `0.0` and `0`.
/// - `bool` defaults to `false`.
/// - `List`/`List<String>` default to an empty list.
/// - `Map`/`Map<String, String>` default to an empty map.
///
/// Throws [ArgumentError] if no valid fallback is found.
///
/// Example:
/// ```dart
/// int defaultInt = resolvedDefaultValue<int>(null); // 0
/// String? missing = resolvedDefaultValue<String?>(null); // null
/// ```
T resolvedDefaultValue<T>(T? defaultValue) {
  if (defaultValue != null) return defaultValue;
  if (null is T) return null as T;

  if (T == String) return '' as T;
  if (T == int) return 0 as T;
  if (T == double) return 0.0 as T;
  if (T == num) return 0 as T;
  if (T == bool) return false as T;
  if (T == List || T == _typeOf<List<String>>()) return <String>[] as T;
  if (T == Map || T == _typeOf<Map<String, String>>()) {
    return <String, String>{} as T;
  }

  throw ArgumentError(
      'No default value provided and no valid fallback for type $T');
}

/// Converts a `String` value to the specified type `T`.
///
/// Supported conversions (nullable variants are supported as well):
/// - `String` → `String`
/// - `String` → `int`
/// - `String` → `double`
/// - `String` → `num`
/// - `String` → `bool`: `true`, `1`, `yes`, `on` are `true` and
///   `false`, `0`, `no`, `off` are `false` (case insensitive).
/// - `String` → `List<String>`: comma separated values, trimmed.
///
/// Returns `null` if the conversion is not possible.
///
/// Example:
/// ```dart
/// int? value = convertType<int>('42'); // 42
/// bool? isDebug = convertType<bool>('true'); // true
/// List<String>? hosts = convertType<List<String>>('a, b'); // [a, b]
/// ```
T? convertType<T>(String value) {
  if (_isType<T, String>() || T == dynamic || T == Object) return value as T;

  final trimmed = value.trim();
  if (_isType<T, int>()) return int.tryParse(trimmed) as T?;
  if (_isType<T, double>()) return double.tryParse(trimmed) as T?;
  if (_isType<T, num>()) return num.tryParse(trimmed) as T?;
  if (_isType<T, bool>()) return _parseBool(trimmed) as T?;
  if (_isType<T, List<String>>() || _isType<T, List>()) {
    if (trimmed.isEmpty) return <String>[] as T;
    return trimmed.split(',').map((item) => item.trim()).toList() as T;
  }
  return null; // Unsupported type.
}

bool? _parseBool(String value) {
  switch (value.toLowerCase()) {
    case 'true':
    case '1':
    case 'yes':
    case 'on':
      return true;
    case 'false':
    case '0':
    case 'no':
    case 'off':
      return false;
  }
  return null;
}
