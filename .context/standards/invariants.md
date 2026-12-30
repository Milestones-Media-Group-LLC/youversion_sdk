# Architectural Invariants (`INV-01..INV-08`)

Automated static enforcement for `INV-01..INV-08` lives in [`tool/lint_invariants.dart`](../../tool/lint_invariants.dart) and [`tool/src/barberism_check.dart`](../../tool/src/barberism_check.dart).

1. **`INV-01` — Pure Dart Everywhere:**
   - All packages under `contracts/`, `packages/`, and `tool/` must remain pure Dart with zero `package:flutter/` or `dart:ui` imports so `youversion_platform_sdk` runs cleanly on Flutter (mobile, desktop, Web WASM), Jaspr SSR, and backend Dart workers.

2. **`INV-02` — `L0` Core Purity:**
   - [`packages/youversion_platform_sdk/lib/core.dart`](../../packages/youversion_platform_sdk/lib/core.dart) and files under `packages/youversion_platform_sdk/lib/src/core/` must never import `src/services/`, `src/client/`, or domain entrypoints.

3. **`INV-03` — Strict `L1` Nano-Service Isolation:**
   - Every domain nano-service under `packages/youversion_platform_sdk/lib/src/services/<domain>/` depends strictly on `L0` core (`../../core/`), `package:http/`, and `package:meta/`. Sibling cross-domain imports and `L2` client imports are forbidden.

4. **`INV-04` — Exhaustive Sealed Unions:**
   - Every class inside [`contracts/youversion_contract/lib/`](../../contracts/youversion_contract/lib/youversion_contract.dart) implementing or extending `YouVersionIntent`, `YouVersionResult`, `YouVersionEvent`, or `YouVersionResolution`, and every class inside `packages/youversion_platform_sdk/lib/` extending `YouVersionApiException`, `YouVersionOutcome`, `YouVersionPageSize`, `DataExchangeApprovalResponse`, or `DataExchangeCallbackResult`, must be declared `sealed` or `final` across all library parts so pattern matching stays compile-time exhaustive.

5. **`INV-05` — Contract Purity:**
   - `contracts/youversion_contract/` must remain dependency-free of `package:http/`, `package:youversion_platform_sdk/`, `package:youversion_mfe_bridge/`, `package:flutter/`, and `dart:ui`.

6. **`INV-06` — Workspace & Version Parity:**
   - Root [`VERSION`](../../VERSION) must equal the `version:` field in root [`pubspec.yaml`](../../pubspec.yaml) and every workspace package `pubspec.yaml` (`release_tagger.py verify-versions`). Root `lib/` and `test/` directories are forbidden.

7. **`INV-07` — Scratch Hygiene:**
   - Temporary scripts, test snippets, and scratch outputs belong strictly inside `.scratch/` (gitignored), never in the repository root or package trees.

8. **`INV-08` — Ponytail / Barberism Structural Simplicity:**
   - Non-test Dart files in `contracts/`, `packages/`, and `tool/` must stay within `<= 400` non-comment/non-blank code lines, `<= 15` imports, `<= 60` lines per callable, `<= 4` control-flow nesting depth, with zero decorative comment banners or unresolved marker comments.
