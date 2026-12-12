# Context Index — `youversion_platform_sdk`

Canonical entrypoint for AI coding agents and contributors working in `youversion_platform_sdk` (GitHub repo `Milestones-Media-Group-LLC/youversion_sdk`).

| Topic | Reference | Purpose |
| --- | --- | --- |
| Workspace architecture | [system/architecture.md](system/architecture.md) | Four-layer (`L0`–`L3`) MFE / nano-service design, package DAG & 53 endpoints |
| Verification commands | [system/verification.md](system/verification.md) | Format, strict analyzer, invariant checks, unit tests & GitOps validators |
| Architectural invariants | [standards/invariants.md](standards/invariants.md) | `INV-01..INV-08` enforced by [`tool/lint_invariants.dart`](../tool/lint_invariants.dart) |
| Coding standards | [standards/coding-standards.md](standards/coding-standards.md) | Pure Dart `^3.9.0`, strict casts/inference/raw-types, immutable models & `.scratch/` |
| Knowledge graph ontology | [graph/knowledge_graph.yaml](graph/knowledge_graph.yaml) | JIT ontology mapping `youversion_contract`, `youversion_platform_sdk`, `youversion_mfe_bridge` & tests |
| Domain contract registry | [contracts/registry.yaml](contracts/registry.yaml) | Authority, implementation, consumers & verification for `L0`, `L1`, and `L3` contracts |
| Branch & CI/CD workflow | [orchestration/workflow.md](orchestration/workflow.md) | Modified Git Flow (`integration -> main`), PR branch naming & CI checks |
| Authoritative task board | [kanban/board.yaml](kanban/board.yaml) | Milestone tracking and verification evidence |

## Tool Entrypoints (Thin Discovery Shims)

| Tool / Environment | Entrypoint |
| --- | --- |
| Universal / Codex / Jules | [AGENTS.md](../AGENTS.md) |
| Antigravity / Gemini | [GEMINI.md](../GEMINI.md) |
| Claude Code / Air | [CLAUDE.md](../CLAUDE.md) |
