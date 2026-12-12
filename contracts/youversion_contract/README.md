# youversion_contract

> [!IMPORTANT]
> **Unofficial Package Notice:** `youversion_contract` is an independent, unofficial pure-Dart contract package developed and maintained by Milestones Media Group LLC. It is **not** affiliated with, endorsed by, sponsored by, or officially supported by YouVersion or Life.Church. "YouVersion" is a trademark of Life.Church.

Pure-Dart L3 sealed contract library defining cross-MFE intents, results, domain events, and a fault-containing bus (`YouVersionIntentBus` / `InMemoryYouVersionIntentBus`) for microfrontend architectures using `youversion_platform_sdk`.

Zero HTTP or UI dependencies — depends only on `package:meta`.

## Installation

```yaml
dependencies:
  youversion_contract: ^0.1.0
```

## Quick Start

```dart
import 'package:youversion_contract/youversion_contract.dart';

Future<void> main() async {
  final bus = InMemoryYouVersionIntentBus();
  final sub = bus.registerIntentHandler<GetBibleIntent, YouVersionJsonResult>(
    (intent) async => YouVersionJsonResult({'id': intent.bibleId, 'title': 'ASV'}),
  );

  final resolution = await bus.dispatch<GetBibleIntent, YouVersionJsonResult>(
    const GetBibleIntent(12),
  );
  switch (resolution) {
    case YouVersionCompleted(:final result):
      final _ = result.data['title'];
    case YouVersionFaulted(:final code, :final message):
      throw StateError('$code: $message');
  }

  sub.cancel();
  await bus.dispose();
}
```
