# Architecture & Nano-Service Topology (`L0`–`L3`)

`youversion_platform_sdk` implements the YouVersion Platform REST API (unofficially) using Milestones Media Group's four-layer **MFE / Nano-Service Architecture**:

```text
┌────────────────────────────────────────────────────────────────────────────┐
│ L3 — MFE Contract & Headless Bridge                                        │
│  • contracts/youversion_contract: pure-Dart sealed YouVersionIntent,       │
│    YouVersionResult, YouVersionEvent, YouVersionResolution & Bus           │
│  • packages/youversion_mfe_bridge: YouVersionServiceScope (DI) and         │
│    YouVersionMfeHost wiring all 16 L1 nano-services onto the intent bus    │
├────────────────────────────────────────────────────────────────────────────┤
│ L2 — Composition Host                                                      │
│  • packages/youversion_platform_sdk/lib/src/client/youversion_client.dart: │
│    YouVersionClient composing shared transport, registry & fault boundary  │
├────────────────────────────────────────────────────────────────────────────┤
│ L1 — 16 Isolated Domain Nano-Services (depend ONLY on L0 Core; INV-03)     │
│  • auth            • data_exchange  • apps           • permissions         │
│  • bibles          • audio_bibles   • highlights     • notes               │
│  • search          • verse_of_the_day                • images              │
│  • videos          • fonts          • languages      • licenses            │
│  • organizations                                                           │
├────────────────────────────────────────────────────────────────────────────┤
│ L0 — Pure Transport, Pagination, Fault Containment & Shared Models         │
│  • packages/youversion_platform_sdk/lib/src/core/: YouVersionClientConfig, │
│    HttpYouVersionTransport, YouVersionApiException, YouVersionPage,        │
│    YouVersionPaginator, YouVersionServiceRegistry & Boundary, shared DTOs  │
└────────────────────────────────────────────────────────────────────────────┘
```

## Endpoint Surface

All 15 REST resource groups (53 endpoints) defined in the YouVersion Platform OpenAPI schema plus the YouVersion Sign-In OAuth 2.0 + OIDC PKCE guide domain (`auth`, 5 endpoints: `/auth/authorize`, `/auth/callback`, `/auth/token`, `/.well-known/openid-configuration`, `/.well-known/jwks.json`) are mapped onto explicit L1 descriptors validated at client construction time by `YouVersionServiceRegistry`.
