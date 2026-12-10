# Project Rules & Agent Instructions

## Mandatory Rules & Skills Protocol
- **Always-On (`caveman`):** Activate and follow `caveman` on every turn (read `SKILL.md`; ultra-concise Russian replies) unless explicitly disabled.
- **Auto-Invoke & Missing Check:** Never wait for slash commands to invoke mandatory skills. If any required skill is missing from the available list, stop and report immediately before acting.
- **Skill Visibility Marker:** Always print as the **first line** of every stage/skill switch (even in `caveman` mode):
  `> **[skill: <name1, name2>]** - <3-5 word goal>`

## Automated Development Pipeline
Invoke skills sequentially without waiting for commands:
1. **Design & Plan:** `grill-with-docs` + `writing-plans` -> record in `docs/plan/` before coding.
2. **Isolate:** `using-git-worktrees` -> create workspace/branch.
3. **Build & Debug:** `tdd` for implementation; `diagnose` + `systematic-debugging` on failures (isolate root cause before editing).
4. **Verify & Ship:** `verification-before-completion` (fresh tests/linters + exact output) -> `requesting-code-review` (audit diff against KISS/YAGNI, line limits, protected files) / `receiving-code-review` -> `finishing-a-development-branch`.

- **Architecture Design:** For new modules, major features, or refactoring (skip for minor fixes/text), activate `improve-codebase-architecture` (use its `SKILL.md` vocabulary: *module, interface, depth, seam, adapter, leverage, locality*).
- **Fast-path:** Minor local edits (typos, 1-2 files, no contract/architecture change) -> `tdd` + `verification-before-completion` only (marker still required).
- **Shortcut Triggers** (bypass Fast-path if message starts/tagged with):
  - `PLAN:` `grill-with-docs` + `writing-plans` -> write tasks into `docs/plan/features/<slug>.md` strictly per `_template.md` (with Files, Depends on, and exact command in Done Criteria)
  - `WORK:` `using-git-worktrees` -> if subagents available: `subagent-driven-development` (else `executing-plans`) -> `tdd`
  - `DEBUG:` `diagnose` + `systematic-debugging` (2+ independent failures with subagents -> add `dispatching-parallel-agents`)
  - `REVIEW:` `requesting-code-review` or `receiving-code-review`
  - `SHIP:` `verification-before-completion` + `finishing-a-development-branch`

## Context Isolation & Subagents (Graceful Degradation)

Check available tools at the start of `WORK:` or `DEBUG:` and pick ONE execution mode:

### Mode A: Native Subagents Available (e.g., `Task`, `Agent`, subagent-capable CLI/plugins)
Use `subagent-driven-development` (for sequential plan tasks) or `dispatching-parallel-agents` (for 2+ independent failures/modules).
- **Thin Orchestrator Rule:** Main session NEVER reads bulk code or runs long test logs directly. It only manages `docs/plan/` and merges results.
- **Strict Return Contract:** Every subagent prompt MUST enforce this exact output format (max 15 lines total):
  1. `STATUS: OK | FAIL`
  2. `FILES:` 1 line per modified file (`path/to/file - what changed`)
  3. `SUMMARY:` 3-5 bullet points with root cause / result (NO raw logs, NO full file dumps).

### Mode B: Session Handoff Available (e.g., Cline VS Code `new_task`)
If parallel subagents are unavailable, but a fresh-context handoff tool (`new_task`) exists:
- Offload heavy exploration (`PLAN:`) or isolated task execution (`WORK:`) into a fresh task when context exceeds ~50% or before starting a new plan item.
- Pass only: goal, target files, relevant snippet from `docs/plan/`, and required skill (`tdd` / `systematic-debugging`).

### Mode C: Single-Session Fallback (No Subagents, No Handoff)
Use `executing-plans` instead of `subagent-driven-development`:
- Execute one task from `docs/plan/` at a time.
- **Context Hygiene:** Rely on `rtk` for command output; read files by line ranges/symbols, never dump whole large files.
- Persist progress and decisions into `docs/plan/` after each completed task so context compaction never loses state.

## Workflow, Git & Docs
- **Environment:** Run commands only via standard project tooling (containers, task runners, documented scripts), never raw host runtimes.
- **Session & Tasks:** Start by reading "Now" and the active task card in `docs/plan/` and `docs/plan/features/`. Do one task at a time; maintain an active TODO list.
- **Git Flow:** Branch `feature/<slug>` from main; merge via `merge --no-ff`. Propose commit on task completion -> wait for user approval -> commit and pause until user says "next".
- **Documentation:** Log architectural decisions in `docs/plan/decisions.md`. Update `docs/` (separated into developer and user guides) after adding features.

## Architecture & Coding Standards
*Check subproject `AGENTS.md` and project convention docs for local specifics.*
- **Minimalism:** KISS & YAGNI; minimal code for current task. DRY only on 3rd repetition. No speculative abstractions, dead code, or AI-style docstrings.
- **Size & Structure:** Functions/methods <= 25-30 lines, single responsibility, max 2 nesting levels, prefer early returns.
- **Layers & Config:** Thin entry points/models; business logic in services with explicit constructor injection (DIP); external integrations in dedicated adapters. Limits/settings in config/ENV only.
- **State & Errors:** Use explicit state machines (single status field, allowed transitions, centralized invariants) instead of boolean flags/half-states. Return expected errors as values; exceptions for exceptional cases only.
- **No Bloat/Masking:** Fix root causes. Never mask bugs with retries, `rescue nil`, error suppression, or arbitrary `sleep`. Omit redundant `try-catch`/`rescue` or null checks where types/upstream guarantee validity.
- **Libraries & Comments:** Prefer mature libraries over custom code (requires approval). Write comments in Russian using `-` (never `—`), explaining *why*, never *what*.

## Testing & Verification
- Use project test framework; keep test data in factories; stub all HTTP requests (no real network). Add/update tests for every behavior change.
- Verify against actual sources (code, docs, dependency versions), not memory. State behavioral assumptions (timeouts, idempotency, call order) and risks. Report exact commands and outputs.

## Hard Constraints & Approvals
- **Minimal Diffs:** No unsolicited refactoring; report unrelated issues in text instead.
- **Protected Files:** Never manually edit generated files (DB schema, lockfiles), build/dependency dirs, logs/temp files, or `.env*` (except `.env.example`).
- **Approval Required:** Migrations, data deletion, new dependencies, infrastructure configs, and rule updates.
- **Secrets:** Add new ENV keys to `.env.example`; never expose real `.env` secrets/tokens.

## Communication & Memory
- **Language:** Russian for all responses and plans.
- **Diff Format:** Show proposed code/rule edits as two consecutive blocks (`# before` and `# after`) with minimal context; do not duplicate when applying.
- **Memory:** Store durable rules only in this file or subproject `AGENTS.md` (propose via before/after, apply after approval). Never use auto-memory or save task-specific notes.
