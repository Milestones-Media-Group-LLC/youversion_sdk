# youversion_platform_sdk

> [!IMPORTANT]
> **Unofficial SDK Notice:** `youversion_platform_sdk` is an independent, unofficial pure-Dart SDK developed and maintained by Milestones Media Group LLC. It is **not** affiliated with, endorsed by, sponsored by, or officially supported by YouVersion or Life.Church. "YouVersion" is a trademark of Life.Church.
>
> To call live endpoints, you must obtain your own YouVersion Platform API credentials and comply with the YouVersion Platform Terms of Use and Bible publisher license agreements.

Pure-Dart four-layer MFE / Nano-Service SDK for the **YouVersion Platform REST API** covering all **15 resource groups** and **53 OpenAPI endpoints**. Works across Flutter (mobile, web WASM, desktop) and pure-Dart backends/CLIs (`dart:ui`-free).

## Installation

```yaml
dependencies:
  youversion_platform_sdk: ^0.1.0
```

## Quick Start

### Unified L2 Client (`YouVersionClient`)

```dart
import 'package:youversion_platform_sdk/youversion_platform_sdk.dart';

Future<void> main() async {
  final client = YouVersionClient(
    config: YouVersionClientConfig.production(
      appKey: const String.fromEnvironment('YOUVERSION_API_KEY'),
      appId: const String.fromEnvironment('YOUVERSION_APP_ID'),
    ),
  );

  try {
    final passage = await client.bibles.getPassage(
      12,
      'JHN.3.16',
      format: PassageFormat.text,
    );
    // Use passage.content
    final _ = passage.content;
  } finally {
    client.close();
  }
}
```

### Standalone L1 Domain Import (Tree-Shaken Nano-Services)

```dart
import 'package:youversion_platform_sdk/bibles.dart';
import 'package:youversion_platform_sdk/core.dart';

Future<void> main() async {
  final transport = HttpYouVersionTransport(
    config: YouVersionClientConfig.production(appKey: '<app-key>'),
  );
  try {
    final bibles = HttpBiblesNanoService(transport);
    final asv = await bibles.getBible(12);
    final _ = asv.title;
  } finally {
    transport.close();
  }
}
```

### Offline Fakes & Fixtures (`package:youversion_platform_sdk/testing.dart`)

```dart
import 'package:youversion_platform_sdk/testing.dart';

Future<void> main() async {
  final fake = FakeYouVersionClient.seeded();
  final asv = await fake.client.bibles.getBible(12);
  fake.controller.failNext(YouVersionFixtures.rateLimitedException());
  final _ = asv.abbreviation;
}
```

## Coverage

- **Scripture & Calendar:** `bibles` (10), `audio_bibles` (7), `verse_of_the_days` (2)
- **User & Auth:** `data_exchange` (3), `apps` (1), `permissions` (1), `highlights` (3), `notes` (5)
- **Discovery & Metadata:** `search` (6), `images` (2), `videos` (2), `fonts` (3), `languages` (2), `licenses` (1), `organizations` (5)
- **Error Handling & Security:** Sealed [`YouVersionApiException`](https://pub.dev/documentation/youversion_platform_sdk/latest/core/YouVersionApiException-class.html) union (10 typed `final` leaves for exhaustive `switch` matching + Apigee fault parsing), credential-safe `YouVersionClientConfig.toString()`, and automatic redaction of sensitive query parameters (`app_key`, `x-yvp-app-key`, `token`, etc.) on exception URIs and causes.
