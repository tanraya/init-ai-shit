#!/usr/bin/env bash
# sync-plan.sh - авто-синхронизация состояния плана после коммита задачи.
#
# Вызывается из .githooks/post-commit (можно запускать и вручную). Если в теме
# HEAD-коммита есть тег задачи [T-XX], скрипт:
#   1. проставляет короткий SHA и время в `COMMIT:` соответствующей задачи
#      docs/plan/features/<slug>.md, ставит `STATUS: OK` и отмечает чекбокс;
#   2. обновляет блок «Сейчас» в docs/plan/README.md (фича, волна, прогресс X/Y,
#      остановились на, следующее);
#   3. делает отдельный механический chore(plan)-коммит план-файлов.
# Слаг фичи берётся из скоупа темы коммита (feat(<slug>): ...) или из имени
# ветки feature/<slug>. Зависимости: только git и coreutils. Всегда выходит с
# кодом 0 - сбой синхронизации не должен ломать основной коммит.
set -uo pipefail

# Защита от рекурсии: собственный chore(plan)-коммит не пересинхронизируем
[ "${PLAN_SYNC:-0}" = "1" ] && exit 0

git rev-parse --is-inside-work-tree >/dev/null 2>&1 || exit 0
root="$(git rev-parse --show-toplevel 2>/dev/null)" || exit 0
cd "$root"

subject="$(git log -1 --format=%s 2>/dev/null)" || exit 0
case "$subject" in chore\(plan\)*) exit 0 ;; esac

# Тег задачи [T-XX] в теме коммита; нет тега - это не коммит задачи
# (гейт волны, merge, ручная правка) - тихо выходим
[[ "$subject" =~ \[T-([0-9]+)\] ]] || exit 0
raw_tag="${BASH_REMATCH[0]}"       # вид как в теме, например [T-01]
tnum="$((10#${BASH_REMATCH[1]}))"  # нормализация нулей: T-01 -> 1

# Слаг фичи: приоритет у скоупа темы коммита, запасной вариант - имя ветки
slug=""
if [[ "$subject" =~ ^[a-zA-Z-]+(!)?\(([^\)]+)\)!?: ]]; then
  slug="${BASH_REMATCH[2]}"
else
  branch="$(git rev-parse --abbrev-ref HEAD 2>/dev/null || true)"
  [[ "$branch" =~ ^(feature|feat)/(.+)$ ]] && slug="${BASH_REMATCH[2]}"
fi
if [ -z "$slug" ]; then
  echo "sync-plan: не удалось определить слаг фичи из '$subject' - пропускаю" >&2
  exit 0
fi

card="docs/plan/features/${slug}.md"
readme="docs/plan/README.md"
[ -f "$card" ] || { echo "sync-plan: карточка $card не найдена - пропускаю" >&2; exit 0; }

sha="$(git rev-parse --short HEAD)"
ts="$(date '+%Y-%m-%d %H:%M')"

# --- 1) Патчу карточку: чекбокс задачи, STATUS, COMMIT -------------------------
# Блок задачи = от заголовка `### [.] T-N:` до следующего заголовка ###/####,
# разделителя --- или секции ##. SUMMARY не трогаю - его заполняет агент.
tmp_card="$(mktemp)"
awk -v tnum="$tnum" -v sha="$sha" -v ts="$ts" '
  function tnum_of(line,   s) {
    if (match(line, /T-[0-9]+/)) { s = substr(line, RSTART, RLENGTH); sub(/^T-/, "", s); return s + 0 }
    return -1
  }
  BEGIN { inblock = 0; found = 0 }
  /^###[ \t]/ {
    inblock = 0
    if ($0 ~ /^###[ \t]*\[[^]]*\][ \t]*T-[0-9]+:/ && tnum_of($0) == tnum) {
      inblock = 1; found = 1
      sub(/\[[^]]*\]/, "[x]")   # отмечаю чекбокс - первая скобка в заголовке
    }
    print; next
  }
  inblock && (/^##[ \t]/ || /^####[ \t]/ || /^---[ \t]*$/) { inblock = 0; print; next }
  inblock && /^[ \t]*-[ \t]*`STATUS:`/ { print "  - `STATUS:` `OK`"; next }
  inblock && /^[ \t]*-[ \t]*`COMMIT:`/ { print "  - `COMMIT:` `" sha "` @ `" ts "`"; next }
  { print }
  END { exit found ? 0 : 3 }
' "$card" > "$tmp_card"
awk_rc=$?

card_changed=0
if [ "$awk_rc" -ne 0 ]; then
  echo "sync-plan: задача $raw_tag не найдена в $card - пропускаю" >&2
  rm -f "$tmp_card"
  exit 0
fi
if ! cmp -s "$card" "$tmp_card"; then
  cat "$tmp_card" > "$card"   # перезаписываю содержимое, сохраняя файл
  card_changed=1
fi
rm -f "$tmp_card"

# --- 2) Статистика по карточке для блока «Сейчас» ------------------------------
# Пустые поля печатаю как "-", иначе read схлопнет пробелы и сдвинет позиции
stats="$(awk '
  function tnum_of(line,   s) {
    if (match(line, /T-[0-9]+/)) { s = substr(line, RSTART, RLENGTH); sub(/^T-/, "", s); return s + 0 }
    return -1
  }
  /^###[ \t]*\[[^]]*\][ \t]*T-[0-9]+:/ {
    n++
    match($0, /T-[0-9]+/)
    id[n] = substr($0, RSTART, RLENGTH)   # ID как написан в карточке
    done[n] = ($0 ~ /^###[ \t]*\[[xX]\]/) ? 1 : 0
    wave[n] = -1
    deps[n] = ""
    cur = n
    next
  }
  cur && /^[ \t]*- \*\*Wave:\*\*/ {
    line = $0; sub(/^[^:]*:[ \t]*/, "", line); gsub(/[^0-9]/, "", line); wave[cur] = line + 0
    next
  }
  cur && /^[ \t]*- \*\*Depends on:\*\*/ {
    d = ""; tmpdeps = $0
    while (match(tmpdeps, /T-[0-9]+/)) {
      d = d " " tnum_of(substr(tmpdeps, RSTART, RLENGTH))
      tmpdeps = substr(tmpdeps, RSTART + RLENGTH)
    }
    deps[cur] = d
    next
  }
  END {
    total = n; dn = 0; wmin = -1
    for (i = 1; i <= n; i++) {
      if (done[i]) { dn++; continue }
      w = (wave[i] >= 0) ? wave[i] : 0
      if (wmin < 0 || w < wmin) wmin = w
    }
    first = "-"; last = "-"
    for (i = 1; i <= n; i++) {
      if (done[i]) continue
      w = (wave[i] >= 0) ? wave[i] : 0
      if (w == wmin) { if (first == "-") first = id[i]; last = id[i] }
    }
    nxt = "-"
    for (i = 1; i <= n; i++) {
      if (done[i]) continue
      ok = 1
      m = split(deps[i], dl, " ")
      for (j = 1; j <= m; j++) {
        if (dl[j] == "") continue
        dnum = dl[j] + 0; dep_found = 0
        for (k = 1; k <= n; k++) if (tnum_of(id[k]) == dnum) { dep_found = 1; if (!done[k]) ok = 0 }
        if (!ok) break
      }
      if (ok) { nxt = id[i]; break }
    }
    printf "%d %d %d %s %s %s\n", total, dn, wmin, first, last, nxt
  }
' "$card")"
read -r total done_cnt wmin first_id last_id next_id <<< "$stats"

stopped_id="${raw_tag:1:-1}"   # [T-01] -> T-01
feature_txt="\`${slug}\`"
stopped_txt="\`${stopped_id}\` (\`${sha}\`)"
prog_txt="${done_cnt}/${total}"
if [ "$total" -eq 0 ]; then
  wave_txt="-"; next_txt="-"
elif [ "$wmin" -lt 0 ]; then
  wave_txt="все задачи закрыты"; next_txt="фича закрыта - пора SHIP:"
else
  if [ "$first_id" = "$last_id" ]; then
    wave_txt="\`Wave ${wmin}\` (\`${first_id}\`)"
  else
    wave_txt="\`Wave ${wmin}\` (\`${first_id}..\`${last_id}\`)"
  fi
  if [ "$next_id" != "-" ]; then
    next_txt="\`${next_id}\`"
  else
    next_txt="открытые задачи ждут зависимостей (Wave Gate)"
  fi
fi

# --- 3) Патчу блок «Сейчас» в docs/plan/README.md -------------------------------
readme_changed=0
if [ -f "$readme" ]; then
  add_prog=0
  grep -q '\*\*Прогресс фичи:\*\*' "$readme" || add_prog=1
  tmp_readme="$(mktemp)"
  FEATURE="$feature_txt" WAVE_TXT="$wave_txt" PROG_TXT="$prog_txt" \
  STOP_TXT="$stopped_txt" NEXT_TXT="$next_txt" ADD_PROG="$add_prog" \
  awk '
    /^[ \t]*- \*\*Текущая фича:\*\*/ { print "- **Текущая фича:** " ENVIRON["FEATURE"]; next }
    /^[ \t]*- \*\*Активная волна:\*\*/ {
      print "- **Активная волна:** " ENVIRON["WAVE_TXT"]
      if (ENVIRON["ADD_PROG"] == "1") print "- **Прогресс фичи:** " ENVIRON["PROG_TXT"] " (обновляет sync-plan.sh)"
      next
    }
    /^[ \t]*- \*\*Прогресс фичи:\*\*/ { print "- **Прогресс фичи:** " ENVIRON["PROG_TXT"] " (обновляет sync-plan.sh)"; next }
    /^[ \t]*- \*\*Остановились на:\*\*/ { print "- **Остановились на:** " ENVIRON["STOP_TXT"]; next }
    /^[ \t]*- \*\*Следующее:\*\*/ { print "- **Следующее:** " ENVIRON["NEXT_TXT"]; next }
    { print }
  ' "$readme" > "$tmp_readme"
  if ! cmp -s "$readme" "$tmp_readme"; then
    cat "$tmp_readme" > "$readme"
    readme_changed=1
  fi
  rm -f "$tmp_readme"
fi

# --- 4) Механический коммит план-файлов -----------------------------------------
# В момент post-commit индекс соответствует HEAD, поэтому add ровно наших файлов
# безопасен; чужие грязные файлы в рабочей копии не затрагиваю.
targets=()
[ "$card_changed" -eq 1 ] && targets+=("$card")
[ "$readme_changed" -eq 1 ] && targets+=("$readme")
if [ "${#targets[@]}" -gt 0 ]; then
  git add -- "${targets[@]}" 2>/dev/null
  if ! git diff --cached --quiet 2>/dev/null; then
    if PLAN_SYNC=1 git commit --no-verify -q -m "chore(plan): sync ledger ${raw_tag}@${sha}"; then
      echo "sync-plan: ${raw_tag} ${sha} -> карточка и «Сейчас» обновлены (chore(plan)-коммит сделан)"
    else
      echo "sync-plan: sync-коммит не удался - правки план-файлов остались в индексе" >&2
    fi
  fi
fi
exit 0