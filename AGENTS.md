# Agent Entrypoint — `youversion_platform_sdk`

Canonical repository guidance lives in [`.context/`](.context/README.md).
Start with [`.context/index.md`](.context/index.md), review the
[invariants](.context/standards/invariants.md),
[coding standards](.context/standards/coding-standards.md),
[architecture](.context/system/architecture.md),
[knowledge graph](.context/graph/knowledge_graph.yaml), and inspect current work
in the [task board](.context/kanban/board.yaml).

## Core Architectural Invariants (`INV-01..INV-08`)

- **`INV-01` (Pure Dart Everywhere):** Zero `package:flutter/` or `dart:ui` imports in `contracts/`, `packages/`, or `tool/`.
- **`INV-02` (L0 Core Purity):** `packages/youversion_platform_sdk/lib/src/core/` never imports `src/services/` or `src/client/`.
- **`INV-03` (Strict L1 Nano-Service Isolation):** No file in `packages/youversion_platform_sdk/lib/src/services/<domain>/` imports a sibling domain or `src/client/`.
- **`INV-04` (Exhaustive Sealed Unions):** Every class extending/implementing sealed contract unions in `contracts/youversion_contract/lib/` or SDK unions (`YouVersionApiException`, `YouVersionOutcome`, `YouVersionPageSize`, `DataExchangeApprovalResponse`, `DataExchangeCallbackResult`) in `packages/youversion_platform_sdk/lib/` is `sealed` or `final`.
- **`INV-05` (Contract Purity):** `contracts/youversion_contract/` never imports `package:http/`, `package:youversion_platform_sdk/`, `package:youversion_mfe_bridge/`, `package:flutter/`, or `dart:ui`.
- **`INV-06` (Workspace & Version Parity):** Root [`VERSION`](VERSION) matches `version:` in root [`pubspec.yaml`](pubspec.yaml) and every package `pubspec.yaml`; no root `lib/` or `test/`.
- **`INV-07` (Scratch Hygiene):** Keep temporary scripts and scratch outputs strictly in `.scratch/`, never in repo root or package trees.
- **`INV-08` (Ponytail / Barberism Structural Simplicity):** Non-test Dart files in `contracts/`, `packages/`, and `tool/` stay at `<= 400` code lines, `<= 15` imports, `<= 60` lines per callable, `<= 4` control-nesting depth, with zero decorative comment banners or unresolved marker noise.

## Standard Verification Gate

```bash
dart format --output=none --set-exit-if-changed packages contracts tool
dart analyze --fatal-infos
dart run tool/lint_invariants.dart
dart run melos run test
```

Or via Task:

```bash
task check
```
