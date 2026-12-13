# Security Policy

## Unofficial SDK Disclaimer

`youversion_platform_sdk`, `youversion_contract`, and `youversion_mfe_bridge` are independent, unofficial pure-Dart packages maintained by **Milestones Media Group LLC**. They are **not** affiliated with, endorsed by, or maintained by YouVersion or Life.Church.

- Do **not** report vulnerabilities in this SDK to YouVersion or Life.Church.
- Upstream YouVersion Platform REST API or credential-platform issues should be reported directly through YouVersion's official developer channels.

## Supported Versions

| Version | Supported |
| --- | --- |
| `0.1.x` | Yes |

## Reporting a Vulnerability

Please report security vulnerabilities **privately** rather than opening a public GitHub issue:

- **GitHub Security Advisories:** <https://github.com/Milestones-Media-Group-LLC/youversion_sdk/security/advisories/new>

Include a clear description, reproduction steps, affected package(s) and version(s), and any potential impact. You should receive an initial response within 72 hours.

## Security Design & Practices

- **No hardcoded secrets:** Credentials (`appKey`, `appId`, `bearerToken`) are injected cleanly via `YouVersionClientConfig` or environment variables at runtime.
- **Credential redaction:** `YouVersionClientConfig.toString()` and `YouVersionTokenResponse.toString()` expose only boolean presence flags, never credential strings. `YouVersionApiException` and `HttpYouVersionTransport` automatically redact sensitive query parameters (`app_key`, `api_key`, `apikey`, `token`, `access_token`, `refresh_token`, `id_token`, `code`, `code_verifier`, `authorization`, `key`, `secret`, `client_secret`) from stored `Uri`s and client error messages.
- **Sign-In OIDC & token storage:** `AuthNanoService` uses public-client PKCE (`S256`) and enforces YouVersion's `<= 256` UTF-8 byte `state` cap. Always verify `id_token` `RS256` signatures against `GET /.well-known/jwks.json` before trusting identity claims (and key accounts on `yvp_id`, never `email`); treat `access_token` (`at+JWT`) strictly as an opaque Bearer header for YouVersion APIs; never persist OAuth tokens in browser `localStorage` (use HttpOnly server cookies or OS secure storage).
- **Minimal runtime footprint:** All runtime packages are pure Dart depending only on `package:http` and `package:meta` — zero `dart:mirrors`, zero dynamic code loading, and zero shell execution.
- **Supply-chain hardening:** GitHub Actions workflows pin third-party actions by full commit SHA and run with least-privilege `contents: read` permissions by default.
- **External PR review gate:** External and fork pull requests must target `integration`, require maintainer (`CODEOWNERS`) approval before CI workflows execute, and require approving team member review (`Team Review Required` ruleset with stale-review dismissal and last-push approval) prior to merge.
