# init-ai-shit

Одна команда разворачивает набор ИИ-настроек в текущем проекте: правила для агентов,
план работ, ignore-файлы всех популярных агентов и глобальные скиллы.

## Установка

Запустить в корне любого проекта:

```bash
curl -fsSL https://raw.githubusercontent.com/tanraya/init-ai-shit/main/bin/install | bash
```

Никаких аргументов не нужно. Скрипт не проверяет существование файлов - просто разворачивает
набор (существующие одноимённые файлы будут перезаписаны).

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
| systematic-debugging | `obra/superpowers` |
| verification-before-completion | `obra/superpowers` |
| requesting-code-review | `obra/superpowers` |

## RTK (Rust Token Killer)

Скрипт также ставит и инициализирует [RTK](https://github.com/rtk-ai/rtk):

- бинарь `rtk` в `~/.local/bin` через `install.sh`, если его ещё нет;
- глобально: `rtk init -g` (хук для Claude Code в `~/.claude/`);
- в проекте: `rtk init --agent cline` (правит `.clinerules`) и `rtk init --agent kimi`
  (правит `AGENTS.md`).

Все вызовы неинтерактивны (`--auto-patch --no-trust-filters`, stdin из `/dev/null`).

## Структура репозитория

```
bin/install     установщик (curl | bash)
templates/      шаблоны, которые копируются в проект
```

## Безопасность

`curl | bash` исполняет удалённый код. Для воспроизводимости можно пиннить тег вместо ветки
`main` (правка `REF` в `bin/install`) и/или сверять sha256 tarball.
