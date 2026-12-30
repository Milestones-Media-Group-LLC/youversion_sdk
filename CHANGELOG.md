# Changelog

All notable changes to the unofficial `youversion_platform_sdk`, `youversion_contract`, and `youversion_mfe_bridge` workspace are documented in this file.

## 0.1.0

- Initial release of the unofficial pure-Dart YouVersion Platform REST API & Sign-In SDK following the four-layer MFE / nano-service architecture (`L0` core, `L1` 16 isolated domain nano-services across 58 routes — 15 REST resource groups / 53 OpenAPI endpoints plus the `auth` OAuth 2.0 + OIDC PKCE Sign-In domain / 5 routes, `L2` `YouVersionClient` composition host, `L3` `youversion_contract` & `youversion_mfe_bridge`).
- Added `package:youversion_platform_sdk/testing.dart` stateful fakes/fixtures and automated OpenAPI schema lockfile + CI drift checks.
- Hardened credential handling (URI query parameter redaction, `toString()` redaction, `SECURITY.md`, MIT `LICENSE`, and unofficial SDK disclosures).
