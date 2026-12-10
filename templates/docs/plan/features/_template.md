# Feature: <Название фичи>

- **Status:** `DRAFT` | `IN_PROGRESS` | `DONE`
- **Branch / Worktree:** `feat/<slug>`
- **Execution Mode:** `Subagents` | `Handoff (new_task)` | `Single-Session (executing-plans)`

## 1. Context & Goal (для оркестратора и субагентов)
> Кратко (3–5 строк): что делаем, зачем и какие архитектурные ограничения действуют (ссылки на `docs/plan/decisions.md`).

- **Goal:** ...
- **Non-Goals (строго НЕ трогаем):** ...
- **Key Decisions / Constraints:** ...

---

## 2. Atomic Tasks (нарезка под изолированный запуск)

> **Правила нарезки для `PLAN:`:**
> 1. **1 задача = 1 изолированный контекст** (укладывается в 1 TDD-цикл: red -> green -> refactor).
> 2. **Независимые задачи** (не пересекаются по `Files`) помечать `[PARALLEL]` — их можно запускать одновременно.
> 3. **Зависимые задачи** помечать `Depends on: T-X`.

### [ ] T-1: <Короткое название задачи> `[PARALLEL]`
- **Depends on:** `none`
- **Files (строгий скоуп):**
  - `src/path/to/file.ts` (modify)
  - `tests/path/to/file.test.ts` (create)
- **Context / Contract:** <Входные/выходные типы, сигнатуры, ссылки на контракты — всё, чтобы субагент не искал это по всему репо>
- **Done Criteria (TDD Gate):**
  - [ ] Написан падающий тест на <сценарий>
  - [ ] Реализация проходит тест
  - [ ] Проверка: `<точная команда, например: npm test -- path/to/file.test.ts>`
- **Result Ledger** *(заполняется по итогам выполнения)*:
  - `STATUS:` —
  - `SUMMARY:` —

### [ ] T-2: <Короткое название задачи>
- **Depends on:** `T-1`
- **Files (строгий скоуп):**
  - `src/path/to/other.ts` (modify)
  - `tests/path/to/other.test.ts` (modify)
- **Context / Contract:** ...
- **Done Criteria (TDD Gate):**
  - [ ] ...
  - [ ] Проверка: `<точная команда>`
- **Result Ledger:**
  - `STATUS:` —
  - `SUMMARY:` —

---

## 3. Integration & Final Verification (`SHIP:`)
- [ ] Все задачи `T-1..T-N` имеют статус `OK`
- [ ] Прогнан полный набор тестов / линтер: `<команда>`
- [ ] Пройдено ревью (`requesting-code-review`)
