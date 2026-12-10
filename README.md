# init-ai-shit

Одна команда разворачивает набор ИИ-настроек в текущем проекте: правила для агентов,
план работ, ignore-файлы всех популярных агентов и глобальные скиллы.

Цель: любой агент, понимающий `AGENTS.md` (Cline, Cursor, Claude Code, Kimi и др.),
работает в проекте по единому пайплайну - планирование, TDD, ревью, финиш - без
повторных объяснений правил в каждой сессии.

## Содержание

- [Требования](#требования)
- [Установка](#установка)
- [Что происходит при запуске](#что-происходит-при-запуске)
- [Как пользоваться после установки](#как-пользоваться-после-установки)
- [Перезапуск и откат](#перезапуск-и-откат)
- [Структура репозитория](#структура-репозитория)
- [Безопасность](#безопасность)

## Требования

Обязательные для работы скрипта:

- `bash`, `curl`, `tar`;
- доступ в интернет (скачивает tarball репозитория и источники скиллов).

Желательные:

- Node.js 22.20+ - нужен для этапа `npx skills` (глобальные скиллы); без него этот
  этап завершится предупреждениями "не удалось установить", остальное отработает штатно;
- Linux или macOS; в Windows используйте WSL или Git Bash - скрипт опирается на bash
  и симлинки.

## Установка

Запустить в корне любого проекта:

```bash
curl -fsSL https://raw.githubusercontent.com/tanraya/init-ai-shit/main/bin/install | bash
```

Или из клонированного репозитория: `./bin/install`. Никаких аргументов не нужно.

Существующие файлы, которые будут перезаписаны, скрипт переименовывает
с суффиксом `_backup` (без подтверждения) и перечисляет их выделенным блоком в конце вывода.

## Что происходит при запуске

Скрипт (`bin/install`) выполняет шаги по порядку, все операции неинтерактивны:

1. **Бэкап.** Существующие файлы, которые будут перезаписаны, переименовываются с
   суффиксом `_backup` и перечисляются выделенным блоком в конце вывода.
2. **Файлы проекта** в корень:
   - один `AGENTS.md` - универсальные правила для агентов (без копий вроде `CLAUDE.md`);
   - `docs/plan/` - скелет планирования (`README.md`, `decisions.md`, `features/_template.md`):
     рабочий план с блоком «Сейчас», карточки фич и журнал архитектурных решений.
3. **Git-хуки плана** (активируются через `git config core.hooksPath .githooks`):
   - `pre-commit` - гигиена коммитов: блокирует staged-диффы больше 500 изменённых
     строк (разовый override: `ALLOW_LARGE_COMMIT=1`; может понадобиться для первого
     коммита скелета) и касания защищённых файлов (`_template.md` при изменении,
     `.env*` кроме `.env.example`);
   - `post-commit` - запускает `scripts/sync-plan.sh`: если в теме коммита есть тег
     задачи `[T-XX]`, скрипт проставляет короткий SHA и время в `COMMIT:` задачи в
     `docs/plan/features/<slug>.md`, отмечает её выполненной, обновляет блок «Сейчас»
     (включая прогресс X/Y) в `docs/plan/README.md` и делает механический
     `chore(plan):`-коммит. Файлы хуков добавляются в индекс - закоммитьте их, чтобы
     хуки доехали до новых worktree. Отключить: `git config --unset core.hooksPath`.
4. **Ignore.** Базовый `.aiignore` (gitignore-синтаксис: зависимости, сборка, кэши,
   секреты) и симлинки на него для агентов: `.clineignore`, `.cursorignore`,
   `.cursorindexingignore`, `.rooignore`, `.kilocodeignore`, `.continueignore`,
   `.aiderignore`, `.codeiumignore`, `.geminiignore`. Правите `.aiignore` - список
   обновится сразу для всех.
5. **Глобальные скиллы** через [`npx skills`](https://github.com/vercel-labs/skills):
   ставятся только отсутствующие (`npx skills ls -g`), поэтому повторный запуск
   безопасен и дёшев. Список:

| Скилл | Источник |
|---|---|
| caveman | `mattpocock/skills` |
| improve-codebase-architecture | `mattpocock/skills` |
| tdd | `mattpocock/skills` |
| diagnose | `mattpocock/skills` |
| grill-with-docs | `mattpocock/skills` |
| writing-plans | `obra/superpowers` |
| using-git-worktrees | `obra/superpowers` |
| receiving-code-review | `obra/superpowers` |
| finishing-a-development-branch | `obra/superpowers` |
| systematic-debugging | `obra/superpowers` |
| verification-before-completion | `obra/superpowers` |
| requesting-code-review | `obra/superpowers` |
| subagent-driven-development | `obra/superpowers` |
| executing-plans | `obra/superpowers` |
| dispatching-parallel-agents | `obra/superpowers` |

6. **RTK (Rust Token Killer)** - сжимает вывод команд, чтобы экономить контекст агента.
   Скрипт ставит бинарь `rtk` в `~/.local/bin` через его `install.sh`, если его ещё нет,
   и инициализирует всё неинтерактивно (`--auto-patch --no-trust-filters`, stdin из `/dev/null`):
   глобально (`rtk init -g`, хук для Claude Code в `~/.claude/`) и в проекте
   (`rtk init --agent cline` правит `.clinerules`, `rtk init --agent kimi` правит `AGENTS.md`).

## Как пользоваться после установки

Ничего дополнительно настраивать не нужно: откройте проект в своём агенте - он прочитает
`AGENTS.md` из корня. Правила там применяются автоматически, без слэш-команд:

### Пайплайн для нетривиальных задач

1. Проектирование: `grill-with-docs` + `writing-plans` (итоги в `docs/plan/`).
2. Изоляция: `using-git-worktrees` (отдельная ветка/ворктри).
3. Реализация: `tdd`; при ошибках - `diagnose`/`systematic-debugging`.
4. Ревью и финиш: `verification-before-completion` -> `requesting-code-review`/
   `receiving-code-review` -> `finishing-a-development-branch`.

Мелкие правки (опечатки, 1-2 файла, без изменения контрактов) идут по fast-path:
сразу `tdd` + `verification-before-completion`.

Прогресс фиксируется механически: post-commit-хук сам заносит SHA атомарного коммита
задачи в `Result Ledger` карточки и обновляет «Сейчас»; новая сессия продолжает с
последней закрытой задачи, не разбирая `git log` (протокол - Task Micro-Cycle в
`AGENTS.md`).

Индикация активного скилла - первой строкой ответа агент печатает:
`> **[skill: <name1, name2>]** - <цель из 3-5 слов>`. Нет маркера - значит, протокол
не собрался.

### Как продолжить работу

Каждый ответ, который останавливается и ждёт вас, агент завершает строкой
`➡️ Напиши: <точная команда>`. Примеры: `продолжи`/`ok`/`да` - согласиться с предложенным шагом
(подтвердить карточку или коммит); `дальше`/`next` - перейти к следующей задаче/волне;
`WORK: <slug>`, `PLAN: <slug>` и прочие триггеры - явно запустить стадию; `стоп` - пауза.
Первой строкой ответа идёт маркер скилла, последней - подсказка продолжения.

### Короткие триггеры

Чтобы пропустить пайплайн и сразу запустить нужную связку скиллов, начните сообщение
с одного из триггеров:

| Триггер | Связка |
|---|---|
| `PLAN:` | `grill-with-docs` + `writing-plans`, оформить задачи в `docs/plan/features/<slug>.md` строго по `_template.md` (Files, Depends on, Wave, точная команда в Done Criteria); задачи сгруппированы в волны |
| `WORK:` | `using-git-worktrees` -> если доступны субагенты: `subagent-driven-development` (иначе `executing-plans`) -> реализация по `tdd` волнами (Wave 1 -> Wave N, барьер синхронизации между волнами) |
| `DEBUG:` | `diagnose` + `systematic-debugging` (2+ независимых падения и есть субагенты -> `dispatching-parallel-agents`) |
| `REVIEW:` | `requesting-code-review` или `receiving-code-review` |
| `SHIP:` | `verification-before-completion` + `finishing-a-development-branch` |

Пример типичной сессии:

```text
Вы:      PLAN: добавить экспорт отчётов в CSV
Агент:   > **[skill: grill-with-docs, writing-plans]** - уточню требования и спишу план
          ...задачи в docs/plan/features/csv-export.md...

Вы:      WORK: csv-export
Агент:   > **[skill: using-git-worktrees, tdd]** - ветка feature/csv-export, тесты, реализация

Вы:      SHIP: csv-export
Агент:   > **[skill: verification-before-completion]** - свежие тесты, ревью и мерж
```

Правила git-потока, ограничения на размер диффов и список защищённых файлов - в самом
`AGENTS.md` (часть проверок механически дублируют гит-хуки из шага 3 установки);
локальные особенности подпроектов дописывайте в его `AGENTS.md`.

## Перезапуск и откат

Скрипт идемпотентен по сути: скиллы ставятся только отсутствующие, а существующие файлы
просто уезжают в `_backup`. Поэтому его можно повторно запустить после обновления репозитория,
чтобы подтянуть новые шаблоны и правила.

Откат делается вручную:

1. Удалите развёрнутые файлы: `AGENTS.md`, `.aiignore`, симлинки `.*ignore`, `docs/plan/`
   (если сам каталог `docs/plan` в проекте больше не нужен), `.githooks/`,
   `scripts/sync-plan.sh` (если каталог `scripts` иначе не нужен), сбросьте настройку
   `git config --unset core.hooksPath`, а также `.clinerules`, созданный `rtk init`.
2. Верните старые версии из бэкапов: `mv <файл>_backup <файл>` для каждого имени из блока
   «ВНИМАНИЕ: скрипт переименовал существующие файлы» в конце вывода установки.
3. Глобальные изменения (скиллы через `npx skills`, бинарь `rtk`, хук `~/.claude/`) при откате
   проекта не трогаются - они общие для всех проектов и обычно нужные везде.

Если нужно убрать глобальные скиллы совсем: `npx skills ls -g` покажет установленные,
`npx skills remove <имя> -g` удалит один, `npx skills remove --all -g` - все; бинарь RTK лежит
в `~/.local/bin/rtk`.

## Структура репозитория

```
bin/install               установщик (curl | bash)
templates/                шаблоны, которые копируются в проект
  AGENTS.md               правила для агентов (копируется в корень проекта)
  .aiignore               базовый ignore-файл (симлинки на него создаются для агентов)
  .githooks/              git-хуки: pre-commit (лимит диффа, защищённые файлы),
                          post-commit (авто-синк Result Ledger после коммита задачи)
  scripts/sync-plan.sh    парсит тег [T-XX] в теме коммита, проставляет SHA и время
                          в карточку фичи и обновляет «Сейчас» в docs/plan/README.md
  docs/plan/              скелет планирования:
    README.md             рабочий план и список задач, блок «Сейчас», протокол работы над фичей
    decisions.md          журнал архитектурных решений
    features/_template.md карточка фичи: атомарные задачи (Wave, Files, Depends on, Done Criteria, Result Ledger c COMMIT и Wave Gate)
```

## Безопасность

`curl | bash` исполняет удалённый код от вашего пользователя. Перед первым запуском можно
прочитать `bin/install` (он небольшой) или запустить его из локальной копии репозитория.

Для воспроизводимости пиннуйте версию вместо ветки `main`: в `bin/install` замените значение
`REF` и префикс `refs/heads/` в `TARBALL` на тег (`refs/tags/<tag>`), либо сверяйте sha256
tarball перед распаковкой.

Скрипт меняет только файлы, перечисленные выше, плюс глобальные настройки (`~/.local/bin`,
скиллы, хук в `~/.claude/`); ничего системного он не трогает.
