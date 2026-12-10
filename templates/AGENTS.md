# Project Rules & Agent Instructions

## Mandatory Rules & Skills Protocol
- **Always-On (`caveman`):** Activate and follow `caveman` on every turn (read `SKILL.md`; ultra-concise Russian replies) unless explicitly disabled.
- **Auto-Invoke & Missing Check:** Never wait for slash commands to invoke mandatory skills. If any required skill is missing from the available list, stop and report immediately before acting.
- **Skill Visibility Marker:** Always print as the **first line** of every stage/skill switch (even in `caveman` mode):
  `> **[skill: <name1, name2>]** - <3-5 word goal>`
- **Next-Step Prompt:** Every reply that ends a step and hands control back to the user (card/commit approval, task pause, wave barrier, handoff) MUST end with a copy-pasteable continuation line (see Communication & Memory).

## Automated Development Pipeline
Invoke skills sequentially without waiting for commands:
1. **Design & Plan:** `grill-with-docs` + `writing-plans` -> record in `docs/plan/` before coding.
2. **Isolate:** `using-git-worktrees` -> create workspace/branch.
3. **Build & Debug:** `tdd` for implementation; `diagnose` + `systematic-debugging` on failures (isolate root cause before editing).
4. **Verify & Ship:** `verification-before-completion` (fresh tests/linters + exact output) -> `requesting-code-review` (audit diff against KISS/YAGNI, line limits, protected files) / `receiving-code-review` -> `finishing-a-development-branch`.

- **Architecture Design:** For new modules, major features, or refactoring (skip for minor fixes/text), activate `improve-codebase-architecture` (use its `SKILL.md` vocabulary: *module, interface, depth, seam, adapter, leverage, locality*).
- **Fast-path:** Minor local edits (typos, 1-2 files, no contract/architecture change) -> `tdd` + `verification-before-completion` only (marker still required).
- **Shortcut Triggers** (bypass Fast-path if message starts/tagged with):
  - `PLAN:` `grill-with-docs` + `writing-plans` -> write tasks into `docs/plan/features/<slug>.md` strictly per `_template.md` (with Files, Depends on, Wave, exact command in Done Criteria, `Upstream Outputs` slot in every Wave 2+ task, and `COMMIT:` in each Result Ledger). Group tasks into waves: Wave 1 = no deps; Wave N = deps only on Wave 1..(N-1); tasks sharing a file go to different waves. After the last task of each wave add a `🚧 Wave N Gate` checkpoint block (smoke test, docs sync, wave commit).
  - `WORK:` `using-git-worktrees` -> if subagents available: `subagent-driven-development` (else `executing-plans`) -> `tdd`; execute wave-by-wave (see modes below)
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
- **Wave Orchestration:** Spawn one subagent per task of the current wave (fresh clean context). Pass only: the task card, relevant `docs/plan/decisions.md` entries, the `tdd` requirement, and the strict `Files` scope (never touch files outside it). Before launching Wave N+1, copy the prior wave's actual results (paths, exported symbols, gotchas) from each finished task's `Result Ledger` into its dependents' `Upstream Outputs`, so subagents get the real contract in-card and never read the whole plan file.
- **Wave Barrier:** After ALL subagents of the wave report: record each task's commit hash/message in its `Result Ledger` `COMMIT:` (atomic per-task commits -> targeted rollback of a failed task or wave; the post-commit hook usually fills these hashes in - verify against reality, don't retype), verify the wave's Done Criteria + run the wave smoke test, update "Now" in `docs/plan/README.md` and `decisions.md`, tick the card's `🚧 Wave N Gate` checkboxes, commit the wave (per Git Flow approval), then start `Wave N+1`. Never carry prior-wave subagent history into the next wave.

### Mode B: Session Handoff Available (e.g., Cline VS Code `new_task`)
If parallel subagents are unavailable, but a fresh-context handoff tool (`new_task`) exists:
- Offload heavy exploration (`PLAN:`) or isolated task execution (`WORK:`) into a fresh task when context exceeds ~50% or before starting a new plan item.
- Pass only: goal, target files, relevant snippet from `docs/plan/`, and required skill (`tdd` / `systematic-debugging`).
- **Waves:** Hand off wave-by-wave: at each wave boundary run the barrier (verify Done Criteria, record `COMMIT:` hashes, tick `Wave N Gate`, update `docs/plan/`, commit per Git Flow) and fill `Upstream Outputs` for the next wave's task cards before starting that wave in a fresh task.

### Mode C: Single-Session Fallback (No Subagents, No Handoff)
Use `executing-plans` instead of `subagent-driven-development`:
- Execute tasks strictly in wave order (`Wave 1` -> `Wave 2`), one task at a time.
- **Context Hygiene:** Rely on `rtk` for command output; read files by line ranges/symbols, never dump whole large files.
- Persist progress and decisions into `docs/plan/` after each completed task so context compaction never loses state.
- **Wave Boundary:** After the last task of a wave: verify Done Criteria, record `COMMIT:` hashes in `Result Ledger`s, tick `Wave N Gate`, sync `docs/plan/README.md` ("Now") + `decisions.md`, fill `Upstream Outputs` for the next wave's tasks, checkpoint commit (per Git Flow approval) before the next wave.

## Task Micro-Cycle (Task-Commit-Ledger)

Mandatory for every wave-plan task, regardless of execution mode:
- **One task = one commit.** Take exactly one atomic task from the current wave; never batch several tasks into a single commit.
- **Step closing order:** RED (write a failing test, watch it fail) -> GREEN (implement; the exact command from `Done Criteria` passes) -> atomic commit tagged with the task ID: `feat(<slug>): [T-01] short description` (type: `feat|fix|refactor|test|chore`) -> record the result in the task's `Result Ledger`.
- **Ledger auto-fill:** the `.githooks/post-commit` hook (`scripts/sync-plan.sh`) parses the `[T-XX]` tag, stamps the real short SHA and time into `COMMIT:`, sets `STATUS: OK`, ticks the task checkbox, and updates the "Now" block in `docs/plan/README.md` (feature, active wave, progress X/Y, stopping point, next task) through a separate mechanical `chore(plan): sync ...` commit - that commit is exempt from Git Flow approval. The agent verifies the SHA landed and fills `SUMMARY:` with real names/signatures for downstream waves.
- **Feature slug resolution:** the hook resolves `<slug>` from the commit scope (`feat(<slug>): ...`), then the branch name (`feature/<slug>`), then «Текущая фича» in `docs/plan/README.md`, then the single card containing an OPEN task with that `[T-XX]` number. On ambiguity or mismatch it writes nothing and warns - always tag commits with an explicit scope. `Revert` commits never touch the ledger.
- **Wave Gate by real SHAs:** moving to Wave N+1 is blocked until every task of the current wave carries a real commit hash in its `COMMIT:`; the `🚧 Wave N Gate` checkboxes must reflect reality, not intentions.
- **Resume after an interrupted session:** the source of truth is the `Result Ledger`, not `git log`. Read "Now" in `docs/plan/README.md` -> open the active feature card -> resume from the first task whose `Depends on` are all `STATUS: OK` and which is not `OK` itself. Touch git only to reconcile a discrepancy (card claims done, but no SHA): `git log --oneline --grep "\[T-01\]"`, then repair the card.

## Workflow, Git & Docs
- **Environment:** Run commands only via standard project tooling (containers, task runners, documented scripts), never raw host runtimes.
- **Session & Tasks:** Start by reading "Now" and the active task card in `docs/plan/` and `docs/plan/features/` (resume algorithm: see Task Micro-Cycle). Do one task at a time; maintain an active TODO list.
- **Git Flow:** Branch `feature/<slug>` from main; merge via `merge --no-ff`. Task commits are tagged: `feat(<slug>): [T-XX] short description` (see Task Micro-Cycle). Propose commit on task completion -> wait for user approval (+ Next-Step Prompt) -> commit and pause.
- **Worktree Isolation:** the worktree dir (`.worktrees/`, fallback `worktrees/`) MUST be git-ignored before `git worktree add` - `.aiignore` is not read by git. `using-git-worktrees` verifies via `git check-ignore`; if the entry is missing, add it to `.gitignore` in a dedicated commit first.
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
- **Mechanical Hook Checks:** `.githooks/pre-commit` enforces these rules mechanically: staged-diff limit (500 lines of code, 2000 for docs-only markdown) and blocking `_template.md` modifications / any `.env*` (except `.env.example`, including nested directories). Overrides: `ALLOW_LARGE_COMMIT=1`, `PLAN_MAX_DIFF_LINES`, `PLAN_MAX_DOC_LINES`. The mechanical `chore(plan):` sync commits made by `scripts/sync-plan.sh` bypass hooks by design.
- **Approval Required:** Migrations, data deletion, new dependencies, infrastructure configs, and rule updates.
- **Secrets:** Add new ENV keys to `.env.example`; never expose real `.env` secrets/tokens.

## Communication & Memory
- **Next-Step Prompt (как продолжить):** любой ответ, завершающий шаг и ждущий пользователя (подтверждение карточки/коммита, пауза после задачи, барьер волны, handoff), последней строкой печатает одну копируемую команду: `➡️ Напиши: <точная команда>` - с реальным триггером и слагом (например `➡️ Напиши: продолжи` или `➡️ Напиши: WORK: photo-state`). Несколько вариантов - маркированным списком; ждать нечего - `➡️ Напиши: - (шаг закрыт)`. Печатается даже в `caveman`-режиме (как и маркер скилла). Запрещено оставлять пассивное «подтверди карточку» без примера команды.
- **Словарь продолжений:** `продолжи`/`ok`/`да` - согласие с предложенным шагом; `дальше`/`next` - следующая задача/волна; `PLAN:`/`WORK:`/`DEBUG:`/`REVIEW:`/`SHIP:` - явный старт стадии; `стоп` - пауза.
- **Language:** Russian for all responses and plans.
- **Diff Format:** Show proposed code/rule edits as two consecutive blocks (`# before` and `# after`) with minimal context; do not duplicate when applying.
- **Memory:** Store durable rules only in this file or subproject `AGENTS.md` (propose via before/after, apply after approval). Never use auto-memory or save task-specific notes.
