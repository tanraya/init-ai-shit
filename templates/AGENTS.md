# Project Rules & Agent Instructions

## Workflow & Git
- **Environment:** Run project commands through the project's standard tooling (containers, task runner, or documented commands). Do not run language runtimes directly on the host when the project expects them elsewhere.
- **Planning:** At session start, read the project plan ("Now" and the current task card) in `docs/plan/` and `docs/plan/features/`. Work strictly on one task at a time following the project's protocol.
- **Branching & Commits:** Create `feature/<slug>` from the main branch; merge back with `merge --no-ff`. Propose a commit after completing a task, commit only after user confirmation, and pause until the user says "next".
- **Records:** Log architectural decisions in `docs/plan/decisions.md`. Maintain a TODO list during work. After adding features, update the docs in `docs/` (separated into developer and user guides).

## Architecture & Coding Standards
*Subproject details live in subproject `AGENTS.md` files and project convention docs.*
- **Minimalism (KISS & YAGNI):** Write the minimum code required for the current task. Apply DRY only on the third repetition. Do not add speculative abstractions, unused code, or "AI-style" docstrings.
- **Small & Flat:** Keep methods/functions under 25-30 lines with a single responsibility. Max 2 levels of nesting; prefer early returns.
- **Layers & OOP:** Keep entry points and models thin; put business logic in services with explicit constructor injection (DIP). Put external integrations behind dedicated adapters. Keep limits/settings in config and ENV, not in code.
- **State & Errors:** Replace implicit boolean flags/half-states with explicit state machines (single status field, allowed transitions, centralized invariants). Return expected errors as values; use exceptions only for exceptional cases.
- **Root Cause & No Bloat:** Fix the root cause; never mask issues with retries, `rescue nil`, error suppression, or arbitrary `sleep`. Do not add redundant `rescue`/`try-catch` or null checks where types/upstream layers guarantee validity.
- **Libraries:** Prefer mature, maintained libraries over custom code (requires prior approval for new dependencies).
- **Comments:** Write comments in Russian using a regular hyphen `-` (never `—`). Explain *why* a non-obvious decision was made, never *what* the code does.

## Architecture and Design (Mandatory Skill)
When designing new modules, planning major features, or refactoring architecture, you **must** activate and use the Agent Skill `improve-codebase-architecture` (read its `SKILL.md` and follow its vocabulary and principles: *module, interface, depth, seam, adapter, leverage, locality*).
* **Do not wait** for an explicit slash command from the user.
* Skip this step if the task only involves a minor bug fix or a text edit.
* If the `improve-codebase-architecture` skill is not found in the list of available skills, stop and report this before starting the design.

## Skill Visibility Rule
Before starting any stage, or when switching to a skill, print a one-line marker as the **first line** of the reply:
`> **[skill: <name>]** - <3-5 word goal of the step>`
If several skills apply together, list them comma-separated: `> **[skill: grill-with-docs, writing-plans]** - ...`.
Never skip this marker, even in token-saving mode (`caveman`).

## Automated Development Pipeline (Workflow & Mandatory Skills)
For non-trivial tasks (new features, refactoring, architecture changes) you **must** invoke the skills yourself, in order (do not wait for a slash command):
1. **Design & requirements:** `grill-with-docs` + `writing-plans`; record the outcome in `docs/plan/` before touching code.
2. **Isolation:** `using-git-worktrees` to create an isolated workspace/branch.
3. **Implementation & debugging:** `tdd` to drive development; `diagnose` or `systematic-debugging` on failures.
4. **Review & finish:** `verification-before-completion`, then `requesting-code-review` (and `receiving-code-review` when handling feedback), finally `finishing-a-development-branch`.

**Fast-path:** small local edits (typos, 1-2 file fixes with no contract or architecture change) go straight through `tdd` + `verification-before-completion`, skipping planning and worktree. The skill-visibility marker is still required.

## Shortcut Triggers
If the user message starts with (or is tagged by) one of these keywords, force the matching skill bundle, ignoring the Fast-path:
- `PLAN:` - `grill-with-docs` + `writing-plans`; update `docs/plan/`.
- `WORK:` - `using-git-worktrees`, then implement via `tdd`.
- `DEBUG:` - `diagnose` + `systematic-debugging`.
- `REVIEW:` - `requesting-code-review` or `receiving-code-review` (by context).
- `SHIP:` - `verification-before-completion` + `finishing-a-development-branch`.

## Testing & Verification
- **Specs:** Use the project's test framework. Keep test data in factories. Stub all HTTP requests (real network access is forbidden). Add or update tests for every behavior change.
- **Proof:** Verify solutions against actual sources (docs, code, dependency versions) rather than memory. Explicitly state behavioral assumptions (timeouts, idempotency, call order) and risks. Always report exact commands/tests run and their output.
- **Debugging & Verification (Mandatory Skills):**
  * When investigating bugs, failing tests, or unexpected runtime behavior, you **must** activate and follow the Agent Skill `systematic-debugging` (read its `SKILL.md` and isolate the root cause before editing any code).
  * Before proposing a commit or claiming a task is complete, you **must** activate and follow `verification-before-completion` (run fresh tests/linters and attach exact output) and `requesting-code-review` (audit your `git diff` against KISS/YAGNI, method length limits, and protected files).
  * **Do not wait** for an explicit slash command from the user. If any of these skills is missing from the available skills list, stop and report it immediately.

## Hard Constraints (What Not to Touch)
- **No Unsolicited Refactoring:** Keep diffs minimal. Do not refactor unrelated code; list any discovered issues in your response instead.
- **Protected Files:** Never manually edit generated files (DB schema, lockfiles), dependency/build directories, logs and temp files, or `.env*` (except `.env.example`).
- **Approval Required:** Migrations, data deletion, new dependencies, and infrastructure config edits require explicit user approval.
- **Secrets:** Add new ENV keys to `.env.example`; never expose real secrets/tokens from `.env`.

## Communication & Memory
- **Caveman Mode (Mandatory Always-On Skill):** At the very start of every session and on every response, you **must** activate and follow the Agent Skill `caveman` (read its `SKILL.md` and strictly adhere to its ultra-concise response style, keeping all replies in Russian).
  * **Do not wait** for an explicit slash command or trigger phrase from the user - keep `caveman` active permanently unless the user explicitly disables it.
  * If the `caveman` skill is not found in the list of available skills, stop and report this immediately.
- **Language:** Respond and write plans in Russian.
- **Diff Format:** Show every proposed code or rule change in a "before / after" format (two consecutive code blocks `# before` and `# after` with minimal context). Do not duplicate this when applying edits.
- **Memory:** Store durable project rules in this file (or a subproject `AGENTS.md`), never in auto-memory. Propose rule updates in "before / after" format and apply only after approval. Skip temporary/task-specific notes.
