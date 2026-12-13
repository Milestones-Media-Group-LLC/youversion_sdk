# youversion_platform_sdk

> [!IMPORTANT]
> **Unofficial SDK Notice:** This repository (`Milestones-Media-Group-LLC/youversion_sdk`) and its Dart packages (`youversion_platform_sdk`, `youversion_contract`, `youversion_mfe_bridge`) are independent, unofficial software maintained by Milestones Media Group LLC. They are **not** affiliated with, endorsed by, sponsored by, or officially supported by YouVersion or Life.Church. "YouVersion" is a trademark of Life.Church.
>
> You must obtain your own YouVersion Platform API credentials and comply with the YouVersion Platform Terms of Use and all Bible publisher license terms.

Pure-Dart **MFE / Nano-Service SDK** for the **YouVersion Platform REST API**, structured using Milestones Media Group's four-layer architecture (`L0`–`L3`) so it runs identically in Flutter (mobile, desktop, Web WASM), Jaspr SSR, and backend Dart services.

## Architecture (`L0`–`L3`)

```text
┌────────────────────────────────────────────────────────────────────────────┐
│ L3 — MFE Contract & Headless Bridge                                        │
│  • contracts/youversion_contract       (sealed intents, results, bus)      │
│  • packages/youversion_mfe_bridge      (YouVersionServiceScope + MFE Host) │
├────────────────────────────────────────────────────────────────────────────┤
│ L2 — Composition Host                                                      │
│  • packages/youversion_platform_sdk    (YouVersionClient composition host) │
├────────────────────────────────────────────────────────────────────────────┤
│ L1 — 16 Isolated Domain Nano-Services (zero sibling imports)               │
│  • auth · data_exchange · apps · permissions · bibles · audio_bibles       │
│  • highlights · notes · search · verse_of_the_day · images                 │
│  • videos · fonts · languages · licenses · organizations                   │
├────────────────────────────────────────────────────────────────────────────┤
│ L0 — Core Transport, Pagination, Boundary & Shared Models                  │
│  • package:youversion_platform_sdk/core.dart                               │
└────────────────────────────────────────────────────────────────────────────┘
```

- **Pure Dart:** Depends only on `http` and `meta` (`youversion_platform_sdk`). Zero `package:flutter` or `dart:ui`.
- **Standalone L1 Nano-Services:** Import a single domain (`package:youversion_platform_sdk/bibles.dart` or `auth.dart`) or the full host (`package:youversion_platform_sdk/youversion_platform_sdk.dart`).
- **Injectable HTTP & Sandbox Switching:** Swap `http.Client` (e.g. `MockClient`) or toggle between `YouVersionClient.production(...)` (`https://api.youversion.com`) and `YouVersionClient.sandbox(...)` (`https://api-dev.youversion.com`).
- **MFE Contract Bus Ready:** Use `youversion_contract` + `youversion_mfe_bridge` to expose YouVersion capabilities across isolated MFEs without leaking `package:http` into UI packages.
- **Exhaustive Sealed Unions:** `YouVersionApiException` (10 typed exception leaves), `YouVersionOutcome<T>`, `YouVersionPageSize`, `DataExchangeApprovalResponse`, `DataExchangeCallbackResult`, `YouVersionAuthCallbackResult`, `YouVersionIdTokenValidationResult`, and all L3 contract roots are Dart 3 `sealed` hierarchies with `final` leaves.
- **Credential Hygiene & OIDC Safety:** `YouVersionClientConfig.toString()` and `YouVersionTokenResponse.toString()` expose only boolean presence flags, and `YouVersionApiException` / `HttpYouVersionTransport` automatically redact sensitive query parameters (`app_key`, `code`, `code_verifier`, `id_token`, `token`, etc.). Sign-In PKCE (`S256`) strictly enforces YouVersion's `<= 256` UTF-8 byte `state` cap, two-hop callback parsing, `id_token` JWKS verification (`yvp_id`), and `at+JWT` bearer-only separation (never store OAuth tokens in `localStorage`).

## Quick Start

### 1. Full Composition Host (`YouVersionClient`)

```dart
import 'package:youversion_platform_sdk/youversion_platform_sdk.dart';

Future<void> main() async {
  final client = YouVersionClient.sandbox(
    appKey: '<YOUR_YVP_APP_KEY>',
    appId: '<YOUR_APP_ID>',
    bearerTokenProvider: () async => '<OPTIONAL_USER_BEARER_TOKEN>',
  );

  try {
    final passage = await client.bibles.getPassage(
      3034,
      'JHN.3.16',
      format: PassageFormat.text,
    );
    print('${passage.reference}: ${passage.content}');

    final allBibles = await YouVersionPaginator.collectAll<Bible>(
      (token) => client.bibles.listBibles(
        languageRanges: const ['en'],
        pageSize: YouVersionPageSize.count(25),
        pageToken: token,
      ),
    );
    print('Loaded ${allBibles.length} English Bibles');
  } finally {
    client.close();
  }
}
```

### 2. Standalone L1 Nano-Service

```dart
import 'package:youversion_platform_sdk/core.dart';
import 'package:youversion_platform_sdk/verse_of_the_day.dart';

Future<void> main() async {
  final transport = HttpYouVersionTransport(
    config: YouVersionClientConfig.production(appKey: '<YOUR_YVP_APP_KEY>'),
  );
  final votd = HttpVerseOfTheDayNanoService(transport);

  try {
    final today = await votd.getVerseOfTheDay(1);
    print('Day ${today.day}: ${today.passageId}');
  } finally {
    transport.close();
  }
}
```

### 3. Headless MFE Intent Bus (`youversion_contract` + `youversion_mfe_bridge`)

```dart
import 'package:youversion_contract/youversion_contract.dart';
import 'package:youversion_mfe_bridge/youversion_mfe_bridge.dart';
import 'package:youversion_platform_sdk/youversion_platform_sdk.dart';

Future<void> main() async {
  final host = YouVersionMfeHost.start(
    client: YouVersionClient.sandbox(appKey: '<YOUR_YVP_APP_KEY>'),
    closeClientOnDispose: true,
  );

  final resolution = await host.bus.dispatch<GetBibleIntent, YouVersionJsonResult>(
    const GetBibleIntent(3034),
  );
  switch (resolution) {
    case YouVersionCompleted(:final result):
      print('Loaded Bible: ${result.data['title']}');
    case YouVersionFaulted(:final code, :final message):
      print('Fault [$code]: $message');
  }

  await host.dispose();
}
```

## Endpoint Coverage (16 Resource Groups / 58 Routes)

| # | Resource Group | Library Entrypoint | Endpoints Covered |
| --- | --- | --- | --- |
| 1 | Auth (Sign-In OIDC/PKCE) | `package:youversion_platform_sdk/auth.dart` | `GET /auth/authorize`, `GET /auth/callback`, `POST /auth/token`, `GET /.well-known/openid-configuration`, `GET /.well-known/jwks.json` |
| 2 | Data Exchange | `package:youversion_platform_sdk/data_exchange.dart` | `GET /data-exchange`, `POST /data-exchange`, `POST /data-exchange/token` |
| 3 | Apps | `package:youversion_platform_sdk/apps.dart` | `GET /v1/apps/{app_id}` |
| 4 | Permissions | `package:youversion_platform_sdk/permissions.dart` | `GET /v1/apps/{app_id}/permissions` |
| 5 | Bibles | `package:youversion_platform_sdk/bibles.dart` | `GET /v1/bibles`, `/{bible_id}`, `/index`, `/passages/{passage_id}`, `/books`, `/books/{book_id}`, `/chapters`, `/chapters/{chapter_id}`, `/verses`, `/verses/{verse_id}` |
| 6 | Audio Bibles | `package:youversion_platform_sdk/audio_bibles.dart` | `GET /v1/audio-bibles`, `/{audio_bible_id}`, `/index`, `/books`, `/books/{book_id}`, `/chapters`, `/chapters/{chapter_id}` |
| 7 | Highlights | `package:youversion_platform_sdk/highlights.dart` | `GET /v1/highlights`, `POST /v1/highlights`, `DELETE /v1/highlights/{passage_id}` |
| 8 | Notes | `package:youversion_platform_sdk/notes.dart` | `GET /v1/notes`, `POST /v1/notes`, `GET /v1/notes/{note_id}`, `PATCH /v1/notes/{note_id}`, `DELETE /v1/notes/{note_id}` |
| 9 | Search | `package:youversion_platform_sdk/search.dart` | `GET /v1/search-queries`, `search-verses`, `search-topics`, `search-images`, `search-videos`, `search-unified` |
| 10 | Verse of the Day | `package:youversion_platform_sdk/verse_of_the_day.dart` | `GET /v1/verse-of-the-days`, `GET /v1/verse-of-the-days/{day}` |
| 11 | Images | `package:youversion_platform_sdk/images.dart` | `GET /v1/images`, `GET /v1/images/{image_id}` |
| 12 | Videos | `package:youversion_platform_sdk/videos.dart` | `GET /v1/videos`, `GET /v1/videos/{video_id}` |
| 13 | Fonts | `package:youversion_platform_sdk/fonts.dart` | `GET /v1/fonts`, `GET /v1/fonts/{font_id}`, `GET /v1/fonts/{font_id}/stylesheet` |
| 14 | Languages | `package:youversion_platform_sdk/languages.dart` | `GET /v1/languages`, `GET /v1/languages/{language_id}` |
| 15 | Licenses | `package:youversion_platform_sdk/licenses.dart` | `GET /v1/licenses` |
| 16 | Organizations | `package:youversion_platform_sdk/organizations.dart` | `GET /v1/organizations`, `/{organization_id}`, `/bibles`, `/playlists`, `/playlists/{playlist_id}` |

### Testing Fakes & Fixtures (`package:youversion_platform_sdk/testing.dart`)

Import the dedicated testing entrypoint for offline unit, MFE, and widget tests without hitting live YouVersion endpoints:

```dart
import 'package:youversion_platform_sdk/testing.dart';

void main() async {
  final fake = FakeYouVersionClient.seeded();

  // Exercise stateful in-memory services (CRUD for highlights/notes, catalog reads)
  final votd = await fake.client.verseOfTheDay.getVerseOfTheDay(1);

  // Inject structured Apigee/API faults and inspect recorded calls
  fake.controller.failNext(YouVersionFixtures.rateLimitedException());
  // Next SDK call throws YouVersionApiException(statusCode: 429, ...);
  print(fake.controller.calls.single.operation); // 'getVerseOfTheDay'
}
```

## Upstream API Sync & Live Verification

Upstream OpenAPI schemas and routes are pinned in [`.context/contracts/youversion_openapi.lock.json`](.context/contracts/youversion_openapi.lock.json) (`53` endpoints, `61` component schemas) and checked in CI:

- **Offline parity check (PR / trunk CI):** `dart run tool/check_api_sync.dart --offline` verifies SDK descriptor routes match the committed lockfile without network access.
- **Live schema sync check (scheduled weekly + manual dispatch via [`.github/workflows/api-sync.yml`](.github/workflows/api-sync.yml)):** `dart run tool/check_api_sync.dart` scrapes `https://developers.youversion.com/api/*` and `~schemas`, reporting any endpoint or schema drift and managing tracking issues automatically.
- **Lockfile refresh:** Run `dart run tool/check_api_sync.dart --write-lock` after updating SDK descriptors/models for intentional upstream changes.
- **Live read-only smoke tests:** Set `YOUVERSION_API_KEY` (or `YOUVERSION_APP_KEY`) when running `dart run melos run test` to execute read-only live checks alongside offline unit tests.

## Verification

```bash
dart pub get
dart format --output=none --set-exit-if-changed packages contracts tool
dart analyze --fatal-infos
dart run tool/lint_invariants.dart
dart run tool/check_api_sync.dart --offline
dart run melos run test
```

## Security & License

- See [`SECURITY.md`](SECURITY.md) for private vulnerability reporting and credential hygiene guarantees.
- Licensed under the [`MIT License`](LICENSE).
- See [`.context/index.md`](.context/index.md) for the full knowledge graph, invariants, and contract registry.
