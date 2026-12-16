## 1.1.0

* Full support for Web and WebAssembly: `dart:io` is no longer imported by the main library (`loadEnvFile` uses a conditional import).
* Removed the unnecessary library name (pub static analysis).
* Parsing improvements:
    - Quoted values may contain ` #`; trailing comments after a closing quote are ignored
    - Single quoted values are literal, double quoted values support escapes and multiline values
    - References to variables defined later are resolved; circular references are handled
    - Added `${VAR:-default}` fallback syntax and support for the `export` prefix
    - `loadEnvFile` now uses the same parser as `parseEnv` and throws `FileSystemException` as documented
* `convertType`/`resolvedDefaultValue` support nullable types, `num` and `List<String>`; booleans accept `1/0`, `yes/no`, `on/off`.
* Generated `Env` class: typed `Future<void> init({String fileName})`, `load`, `has`, `isInitialized` and safe getter names for any key.
* CLI:
    - Fixed: messages were never printed (logger only printed when asserts were enabled); removed the `tarsier_logger` dependency
    - Fixed `pubspec.yaml` update adding assets under `dependencies: flutter:`
    - Fixed duplicated imports and arrow/non-async `main` functions when updating `main.dart`
    - Fixed output paths containing `lib/`, Windows separators and leading `lib/`
    - Added `--env=<file>` and `--help` options, non-zero exit code on errors
    - `generate` also declares the env file as a Flutter asset
* Upgraded the example to the latest Flutter and added unit tests.
* Reduced the README logo size.

## 1.0.7

* Updated version constraints
- Removed .idea from repository and add to gitignore

## 1.0.6

* Optimized parsing for better readability.
* Improved parsing or `.env` content
    - Keeps `#` inside values if there’s no space before it
    - Removes inline comments only when a space exists before `#`
    - Trims surrounding double quotes
    - Supports variable referencing (`${VAR_NAME}`)
    - Handles concatenation (e.g., `"${APP_URL}${APP_PATH}"`)
    - Removes quotes & skips comments properly
+ Added function to get value dynamically for any type while providing a valid default fallback. 
+ Added pubspec topics
+ Modified README file for newly added enhancement

## 1.0.5

* Enabled package to support global activate
+ Fixed issue on loading `.env` file
+ Added `.env` as flutter assets on pubspec
+ Loaded `.env` file as assets
+ Added capability to auto add `WidgetFlutterBinding`
* Enhanced flutter example
+ Upgrade SDK constraint
+ Added flutter example screenshot

## 1.0.4

+ Added pubspec screenshot

## 1.0.3

- Fixed wrong command entries
+ Added more detailed library docs

## 1.0.2

-  Fixed pub analysis warning
+  Added package logo

## 1.0.1

-  Fixed placeholder of app name in the `.env` file

## 1.0.0

- Initial version.
