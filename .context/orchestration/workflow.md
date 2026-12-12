# Branch & CI/CD Workflow — `youversion_platform_sdk`

Follow Milestones Media Group's **Two-Trunk Modified Git Flow**:

1. **Default Trunk (`integration`)**: All feature, fix, refactor, docs, and chore branches target `integration` (e.g. `<User|Agent>/feature/youversion-dart-sdk`) with Conventional Commit titles (`feat:`, `fix:`, `refactor:`, `docs:`, `chore:`).
2. **Production Trunk (`main`)**: Receives promotions solely from `integration` or `*/hotfix/*` branches. Never backmerge `main -> integration`.
3. **CI Gate ([`.github/workflows/ci.yml`](../../.github/workflows/ci.yml))**: Executes `dart pub get`, `format:check`, `dart analyze --fatal-infos`, `tool/lint_invariants.dart`, `tool/check_api_sync.dart --offline`, `melos run test`, `dart pub publish --dry-run` (for `youversion_contract` and `youversion_platform_sdk`), and `VERSION` manifest parity checks on every PR and push to `integration` or `main`.
4. **External PR Team Review**: [`.github/CODEOWNERS`](../../.github/CODEOWNERS) designates `@jlambright` and `@freakachu` as required reviewers, GitHub Actions requires maintainer approval for all external fork contributor workflows (`all_external_contributors`), and the `Team Review Required` repository ruleset enforces `required_approving_review_count: 1`, `require_code_owner_review: true`, `dismiss_stale_reviews_on_push: true`, and `require_last_push_approval: true`.
