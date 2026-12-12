# Verification Commands & Quality Gates

Run all verification commands from the repository root:

```bash
# Resolve Dart Pub Workspace dependencies
dart pub get

# Check Dart formatting
dart format --output=none --set-exit-if-changed packages contracts tool

# Run strict static analysis (fatal infos)
dart analyze --fatal-infos

# Verify architectural invariants INV-01..INV-08
dart run tool/lint_invariants.dart

# Verify committed OpenAPI lockfile matches SDK descriptor routes offline
dart run tool/check_api_sync.dart --offline

# Run all pure-Dart unit test suites across contracts and packages
dart run melos run test

# Optional: compare live YouVersion docs against OpenAPI lockfile and SDK routes
dart run tool/check_api_sync.dart
```

Or invoke the Taskfile verification bundle:

```bash
task check
```
