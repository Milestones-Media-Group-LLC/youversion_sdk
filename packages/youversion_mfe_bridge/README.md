# youversion_mfe_bridge

> [!IMPORTANT]
> **Unofficial Package Notice:** `youversion_mfe_bridge` is an independent, unofficial pure-Dart bridge package developed and maintained by Milestones Media Group LLC. It is **not** affiliated with, endorsed by, sponsored by, or officially supported by YouVersion or Life.Church. "YouVersion" is a trademark of Life.Church.

Headless L3 bridge connecting `youversion_platform_sdk` (`YouVersionClient` and all 16 L1 nano-services) onto the `youversion_contract` intent/event bus with hierarchical LIFO dependency-injection scoping (`YouVersionServiceScope`).

## Installation

```yaml
dependencies:
  youversion_mfe_bridge: ^0.1.0
  youversion_contract: ^0.1.0
  youversion_platform_sdk: ^0.1.0
```

## Quick Start

```dart
import 'package:youversion_contract/youversion_contract.dart';
import 'package:youversion_mfe_bridge/youversion_mfe_bridge.dart';
import 'package:youversion_platform_sdk/youversion_platform_sdk.dart';

Future<void> main() async {
  final client = YouVersionClient(
    config: YouVersionClientConfig.production(appKey: '<app-key>'),
  );
  final host = YouVersionMfeHost.start(
    client: client,
    closeClientOnDispose: true,
  );

  try {
    final resolution = await host.bus.dispatch<GetPassageIntent, YouVersionJsonResult>(
      const GetPassageIntent(bibleId: 12, passageId: 'JHN.3.16', format: 'text'),
    );
    switch (resolution) {
      case YouVersionCompleted(:final result):
        final _ = result.data['content'];
      case YouVersionFaulted(:final code, :final message):
        throw StateError('$code: $message');
    }
  } finally {
    await host.dispose();
  }
}
```
