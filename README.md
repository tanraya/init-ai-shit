# init-ai-shit

Одна команда разворачивает набор ИИ-настроек в текущем проекте: правила для агентов,
план работ, ignore-файлы всех популярных агентов и глобальные скиллы.

## Установка

Запустить в корне любого проекта:

```bash
curl -fsSL https://raw.githubusercontent.com/tanraya/init-ai-shit/main/bin/install | bash
```

Никаких аргументов не нужно. Существующие файлы, которые будут перезаписаны, скрипт переименовывает
с суффиксом `_backup` (без подтверждения) и перечисляет их выделенным блоком в конце вывода.

## Что разворачивается

В корень проекта:

- один `AGENTS.md` - универсальные правила для агентов (без копий вроде `CLAUDE.md`);
- `docs/plan/` - скелет планирования (`README.md`, `decisions.md`, `features/_template.md`);
- базовый ignore-файл `.aiignore` и симлинки на него для разных агентов: `.clineignore`,
  `.cursorignore`, `.cursorindexingignore`, `.rooignore`, `.kilocodeignore`, `.continueignore`,
  `.aiderignore`, `.codeiumignore`, `.geminiignore`.

Глобально (в систему) доустанавливаются отсутствующие скиллы:

| Скилл | Источник |
|---|---|
| caveman | `mattpocock/skills` |
| improve-codebase-architecture | `mattpocock/skills` |
| tdd | `mattpocock/skills` |
| diagnose | `mattpocock/skills` |
| writing-plans | `obra/superpowers` |
| grill-with-docs | `mattpocock/skills` |
| using-git-worktrees | `obra/superpowers` |
| receiving-code-review | `obra/superpowers` |
| finishing-a-development-branch | `obra/superpowers` |
| systematic-debugging | `obra/superpowers` |
| verification-before-completion | `obra/superpowers` |
| requesting-code-review | `obra/superpowers` |
| subagent-driven-development | `obra/superpowers` |
| executing-plans | `obra/superpowers` |
| dispatching-parallel-agents | `obra/superpowers` |

## RTK (Rust Token Killer)

Скрипт также ставит и инициализирует [RTK](https://github.com/rtk-ai/rtk):

- бинарь `rtk` в `~/.local/bin` через `install.sh`, если его ещё нет;
- глобально: `rtk init -g` (хук для Claude Code в `~/.claude/`);
- в проекте: `rtk init --agent cline` (правит `.clinerules`) и `rtk init --agent kimi`
  (правит `AGENTS.md`).

Все вызовы неинтерактивны (`--auto-patch --no-trust-filters`, stdin из `/dev/null`).

## Пайплайн и триггеры

`AGENTS.md` задаёт автоматический пайплайн скиллов для нетривиальных задач:

1. Проектирование: `grill-with-docs` + `writing-plans` (итоги в `docs/plan/`).
2. Изоляция: `using-git-worktrees`.
3. Реализация: `tdd`; при ошибках - `diagnose`/`systematic-debugging`.
4. Ревью и финиш: `verification-before-completion` -> `requesting-code-review`/`receiving-code-review` -> `finishing-a-development-branch`.

Мелкие правки (Fast-path) идут сразу `tdd` + `verification-before-completion`.

Индикация активного скилла (первой строкой ответа): `> **[skill: <name>]** - <цель>`.

Короткие триггеры в начале сообщения:

| Триггер | Связка |
|---|---|
| `PLAN:` | `grill-with-docs` + `writing-plans`, оформить задачи в `docs/plan/features/<slug>.md` строго по `_template.md` (Files, Depends on, точная команда в Done Criteria) |
| `WORK:` | `using-git-worktrees` -> если доступны субагенты: `subagent-driven-development` (иначе `executing-plans`) -> реализация по `tdd` |
| `DEBUG:` | `diagnose` + `systematic-debugging` (2+ независимых падения и есть субагенты -> `dispatching-parallel-agents`) |
| `REVIEW:` | `requesting-code-review` или `receiving-code-review` |
| `SHIP:` | `verification-before-completion` + `finishing-a-development-branch` |

## Структура репозитория

```
bin/install     установщик (curl | bash)
templates/      шаблоны, которые копируются в проект
```

## Безопасность

`curl | bash` исполняет удалённый код. Для воспроизводимости можно пиннить тег вместо ветки
`main` (правка `REF` в `bin/install`) и/или сверять sha256 tarball.
