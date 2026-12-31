#!/usr/bin/env bash
#
# Static checks for the plan-skill family: skills/plan-*/ and skills/plan-shared/.
# Turns the audit's mechanical findings into a regression guard. Run it before committing.
#
#   bash check-plan-skills.sh                 check this checkout
#   bash check-plan-skills.sh --root <dir>    check a copy of the repo at <dir>
#
# Prints `FAIL [Kn] file:line — message` per failure and exits 1 on any; prints
# `ok — N checks, M files` and exits 0 when clean. Check ids are K1–K22, each named in a comment below.
set -uo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
if [[ "${1:-}" == "--root" ]]; then
  [[ -n "${2:-}" && -d "$2" ]] || { echo "usage: $0 [--root <dir>]" >&2; exit 2; }
  ROOT="$(cd "$2" && pwd)"
fi
cd "$ROOT" || exit 2

SKILLS=(plan-add plan-build plan-code-review plan-finish plan-review plan-status plan-summary)
checks=0
# Failures go to a report file, not a counter: a counter bumped inside a pipeline lives in a
# subshell and is lost (bash 3.2, the macOS default, has no lastpipe).
REPORT="$(mktemp)"
trap 'rm -f "$REPORT"' EXIT

fail() { echo "FAIL [$1] $2 — $3" | tee -a "$REPORT"; }

# K0 — SKILLS names exactly the skills/plan-*/ directories (plan-shared aside), and each exists:
# a skill missing from the list would escape every per-skill check without a failure.
DIRS=()
for s in "${SKILLS[@]}"; do DIRS+=("skills/$s"); done
DIRS+=(skills/plan-shared)
for d in "${DIRS[@]}"; do [[ -d "$d" ]] || fail K0 "$d:1" "listed in SKILLS but missing"; done
for d in skills/plan-*/; do
  s="$(basename "$d")"
  [[ "$s" == plan-shared || " ${SKILLS[*]} " == *" $s "* ]] || fail K0 "$d:1" "not listed in SKILLS"
done

# Every markdown file in the family, repo-relative, built from the same list.
FILES=()
while IFS= read -r f; do FILES+=("$f"); done < <(find "${DIRS[@]}" -name '*.md' -type f 2>/dev/null | sort)
[[ ${#FILES[@]} -gt 0 ]] || { echo "FAIL [K0] $ROOT — no plan-skill files found"; exit 1; }

# Grep the family for a pattern, excluding one file; report each hit.
hits_except() { # <id> <exclude-file> <ere> <message>
  local f
  for f in "${FILES[@]}"; do
    [[ "$f" == "$2" ]] && continue
    grep -nE "$3" "$f" 2>/dev/null | while IFS=: read -r n _; do
      echo "FAIL [$1] $f:$n — $4"
    done
  done
}
record() { tee -a "$REPORT"; }

frontmatter() { awk 'NR==1 && /^---$/ {f=1; next} f && /^---$/ {exit} f' "$1"; }
description() {
  frontmatter "$1" | awk '/^description:/ {d=1; sub(/^description: *(>-)? */, ""); if ($0 != "") printf "%s ", $0; next}
    d && /^[a-z-]+:/ {exit} d {sub(/^ +/, ""); printf "%s ", $0}' | sed 's/ $//'
}

# K1 — every family .md is at most 200 lines
checks=$((checks + 1))
for f in "${FILES[@]}"; do
  n=$(wc -l <"$f" | tr -d ' ')
  (( n > 200 )) && fail K1 "$f:$n" "$n lines, over the 200-line ceiling"
done

# K2 — frontmatter keys exact; argument-hint pinned per skill
checks=$((checks + 1))
for s in "${SKILLS[@]}"; do
  f="skills/$s/SKILL.md"
  [[ -f "$f" ]] || { fail K2 "$f:1" "missing"; continue; }
  keys="$(frontmatter "$f" | grep -oE '^[a-z-]+:' | tr -d ':' | sort | tr '\n' ' ')"
  [[ "$keys" == "argument-hint description disable-model-invocation name " ]] \
    || fail K2 "$f:1" "frontmatter keys are '$keys'"
  frontmatter "$f" | grep -qx "name: $s" || fail K2 "$f:1" "name is not $s"
  frontmatter "$f" | grep -qx 'disable-model-invocation: true' || fail K2 "$f:1" "disable-model-invocation is not true"
  case "$s" in
    plan-add) want='argument-hint: "<what to add> [optional plan path]"' ;;
    plan-build) want='argument-hint: "[optional plan path] [--dry-run]"' ;;
    plan-code-review) want='argument-hint: "[again] [optional PR numbers or URLs] [optional guide names]"' ;;
    *) want='argument-hint: "[optional plan path]"' ;;
  esac
  frontmatter "$f" | grep -qxF "$want" || fail K2 "$f:1" "argument-hint changed; want $want"
done

# K3 — descriptions: third person, <= 1024 chars, closing "Use when" trigger kept
checks=$((checks + 1))
for s in "${SKILLS[@]}"; do
  f="skills/$s/SKILL.md"; [[ -f "$f" ]] || continue
  d="$(description "$f")"
  (( ${#d} > 1024 )) && fail K3 "$f:3" "description is ${#d} characters"
  first="${d%% *}"
  [[ "$first" =~ ^[A-Z][a-z]+s$ ]] || fail K3 "$f:3" "description opens '$first', not a third-person verb"
  [[ "$d" == *"Use when "* ]] || fail K3 "$f:3" "description lost its 'Use when …' trigger"
done

# K4 — the ladder's rung phrases live only in CONVENTIONS.md; every family skill cites it
checks=$((checks + 1))
hits_except K4 skills/plan-shared/CONVENTIONS.md 'settings\*\.json|ecently modified (plan )?in `~/\.claude/plans/`' \
  "plan ladder restated; cite plan-shared/CONVENTIONS.md" | record
for s in "${SKILLS[@]}"; do
  grep -q 'CONVENTIONS\.md' "skills/$s/SKILL.md" 2>/dev/null || fail K4 "skills/$s/SKILL.md:1" "does not cite CONVENTIONS.md"
done

# K5 — stop rows, the asked-alone list and the harness-prompt rule live only in STOPS.md
checks=$((checks + 1))
hits_except K5 skills/plan-shared/STOPS.md '^\| *(`git push --force`|Database migration apply|Deploying|Publishing to a live surface)' \
  "stop-list row outside STOPS.md" | record
hits_except K5 skills/plan-shared/STOPS.md '[Mm]igration, deploy, publish(,| and) send|migration .{0,20}deploy.{0,20}publish.{0,30}asked' \
  "asked-alone set restated outside STOPS.md" | record
hits_except K5 skills/plan-shared/STOPS.md 'chain it, or wrap it' \
  "harness-prompt rule restated outside STOPS.md" | record
for s in plan-build plan-code-review plan-finish; do
  grep -q 'STOPS\.md' "skills/$s/SKILL.md" 2>/dev/null || fail K5 "skills/$s/SKILL.md:1" "does not cite STOPS.md"
done

# K6 — no iconed Progress-table rows in any skill file (the Stop hook would count them as live work)
checks=$((checks + 1))
hits_except K6 '' '^\| *[A-Za-z0-9§.-]+ (⬜|🟡|✅|⛔|⏭️) *\|' "iconed table row in a skill file" | record

# K7 — markdown links and cross-skill paths resolve
checks=$((checks + 1))
resolve_md() { # <file> <target> — succeed if the target resolves from the file, the skills/ dir, or the root
  local dir t="$2"
  dir="$(dirname "$1")"
  t="${t%%#*}"
  [[ -z "$t" ]] && return 0
  [[ -e "$dir/$t" || -e "skills/$t" || -e "$t" ]]
}
for f in "${FILES[@]}"; do
  # markdown links
  grep -noE '\]\([^)]+\)' "$f" | while IFS=: read -r n m; do
    t="${m#](}"; t="${t%)}"
    [[ "$t" == http* || "$t" == \#* || "$t" == *'<'* || "$t" == mailto:* ]] && continue
    resolve_md "$f" "$t" || echo "FAIL [K7] $f:$n — link target '$t' does not resolve"
  done
  # ../<skill>/<file> paths, including ${CLAUDE_SKILL_DIR}/../<skill>/<file>
  grep -noE '\.\./plan-[a-z-]+/[A-Za-z0-9_./-]+' "$f" | while IFS=: read -r n t; do
    t="${t%.}"
    [[ -e "skills/${t#../}" ]] || echo "FAIL [K7] $f:$n — path '$t' does not resolve"
  done
  # backticked *.md names: bare names against siblings, plan-shared/, rules/ and skill dirs
  grep -noE '`[A-Za-z0-9_./-]+\.md`' "$f" | while IFS=: read -r n t; do
    t="${t//\`/}"
    case "$t" in README.md|AGENTS.md|CLAUDE.md|SKILL.md) continue ;; esac
    if [[ "$t" == */* ]]; then
      resolve_md "$f" "$t" || echo "FAIL [K7] $f:$n — '$t' does not resolve"
    else
      [[ -e "$(dirname "$f")/$t" || -e "skills/plan-shared/$t" || -e "rules/$t" ]] \
        || compgen -G "skills/*/$t" >/dev/null \
        || echo "FAIL [K7] $f:$n — '$t' is not a sibling, a plan-shared file, a rule or a skill file"
    fi
  done
done | record

# K8 — time-sensitive wording: anecdotes and dated claims belong in commit messages, not instructions
checks=$((checks + 1))
hits_except K8 '' '[Oo]nce cut|[Hh]as happened|[Pp]romoted from|[Aa] cold reader|[Ii]n one afternoon|[Mm]easured (on|during|in) ' \
  "time-sensitive wording" | record

# K9 — severity words stay within the five-level scale
checks=$((checks + 1))
hits_except K9 '' '\*\*(Important|Minor|Major|Blocker|Trivial|Nit)\*\*|^\| *(Important|Minor|Blocker|Trivial|Nit) *\|' \
  "severity label outside Critical/High/Medium/Low/Very Low" | record

# K10 — the legend in CONVENTIONS.md matches the rule byte for byte
checks=$((checks + 1))
want="$(grep -m1 '^\*\*Legend:\*\*' rules/plan-progress-section.md 2>/dev/null)"
got="$(grep -m1 '^\*\*Legend:\*\*' skills/plan-shared/CONVENTIONS.md 2>/dev/null)"
[[ -n "$want" && "$want" == "$got" ]] || fail K10 "skills/plan-shared/CONVENTIONS.md:1" "legend differs from rules/plan-progress-section.md"

# K11 — RULES.md rules 1–8 keep their headings: Notes in old plans cite them
checks=$((checks + 1))
expected='## 1. Uninterrupted by default
## 2. Park, don'"'"'t halt
## 3. The stop-list
## 4. A harness prompt is not a stop-list item
## 5. One boundary, one edit
## 6. Shared state
## 7. A check you did not run is not a check that passed
## 8. Never bend the plan to make a step pass'
actual="$(grep -E '^## [1-8]\. ' skills/plan-build/RULES.md 2>/dev/null)"
[[ "$actual" == "$expected" ]] || fail K11 "skills/plan-build/RULES.md:1" "rules 1–8 headings changed"

# K12 — dispatch contract: one status-token line in all three files; each prompt's placeholders
# drawn from its own allowed set, since the controller fills those and nothing else
checks=$((checks + 1))
want=""
for f in skills/plan-build/implementer-prompt.md skills/plan-build/reviewer-prompt.md skills/plan-build/DISPATCH.md; do
  got="$(grep -m1 '^\*\*Status tokens:\*\*' "$f" 2>/dev/null)"
  if [[ -z "$got" ]]; then fail K12 "$f:1" "no **Status tokens:** line"; continue; fi
  [[ -z "$want" ]] && want="$got"
  [[ "$got" == "$want" ]] || fail K12 "$f:$(grep -n -m1 '^\*\*Status tokens:\*\*' "$f" | cut -d: -f1)" "status tokens differ from implementer-prompt.md"
done
placeholders() { # <file> <allowed, space-separated>
  local f="$1" allowed=" $2 "
  grep -noE '\{[a-z_]+\}' "$f" 2>/dev/null | while IFS=: read -r n p; do
    p="${p#\{}"; p="${p%\}}"
    [[ "$allowed" == *" $p "* ]] || echo "FAIL [K12] $f:$n — placeholder {$p} is not in this prompt's set ($2)"
  done
}
placeholders skills/plan-build/implementer-prompt.md "brief findings out fit" | record
placeholders skills/plan-build/reviewer-prompt.md "brief diff report findings checks fit" | record
placeholders skills/plan-code-review/reviewer-prompt.md "pass repo input paths guides findings" | record
placeholders skills/plan-review/reviewer-prompt.md "plan checklist run_dir" | record

# K13 — the executing skill keeps its standing orders near the top, where a re-read after a
# context summary lands
checks=$((checks + 1))
s=plan-build
f="skills/$s/SKILL.md"
n="$(grep -n -m1 '^## Standing orders' "$f" 2>/dev/null | cut -d: -f1)"
if [[ -z "$n" ]]; then fail K13 "$f:1" "no ## Standing orders section"
elif (( n > 40 )); then fail K13 "$f:$n" "## Standing orders starts at line $n, past line 40"; fi

# K14 — plan-shared is not a command; every skill has a README row
checks=$((checks + 1))
[[ -e skills/plan-shared/SKILL.md ]] && fail K14 "skills/plan-shared/SKILL.md:1" "plan-shared must not be a skill"
for d in skills/*/; do
  s="$(basename "$d")"
  [[ -f "$d/SKILL.md" ]] || continue
  grep -qE "^\| \`$s\` \|" README.md 2>/dev/null || fail K14 "README.md:1" "no Skills-table row for $s"
done

# K15 — every script under skills/ parses
checks=$((checks + 1))
while IFS= read -r sh; do
  bash -n "$sh" 2>/dev/null || fail K15 "$sh:1" "bash -n fails"
done < <(find skills -name '*.sh' -type f | sort)

# K16 — the repo's own sanitizer passes
checks=$((checks + 1))
if [[ -f sanitize-check.sh ]]; then
  out="$(bash sanitize-check.sh 2>&1)" || fail K16 "sanitize-check.sh:1" "$(head -3 <<<"$out" | tr '\n' ' ')"
else
  fail K16 "sanitize-check.sh:1" "missing"
fi

# K17 — every family skill has the Codex gate file that keeps it from firing implicitly
checks=$((checks + 1))
for s in "${SKILLS[@]}"; do
  f="skills/$s/agents/openai.yaml"
  [[ -f "$f" ]] || { fail K17 "$f:1" "missing"; continue; }
  awk '/^policy:/ {p = 1; next} /^[^ ]/ {p = 0} p && $0 == "  allow_implicit_invocation: false" {ok = 1}
    END {exit !ok}' "$f" || fail K17 "$f:1" "no line '  allow_implicit_invocation: false' under policy:"
done

# K18 — the peer-safety phrases stay in the files that carry them
checks=$((checks + 1))
for pair in 'plan-build/EXECUTION.md|foreign path' \
  'plan-finish/SKILL.md|@{u}..HEAD' \
  "plan-shared/STOPS.md|upstream branch's name equals the local branch's" \
  'plan-shared/STOPS.md|<sha>:<branch>' \
  'plan-review/SKILL.md|print the diff and wait' \
  'plan-code-review/SKILL.md|git commit --only -- <paths>' \
  'plan-code-review/COMMIT-AND-PUSH.md|git push <remote> <sha>:<branch>' \
  'plan-code-review/COMMIT-AND-PUSH.md|Never a shell variable' \
  'plan-code-review/COMMIT-AND-PUSH.md|git ls-remote <remote> refs/heads/<branch>' \
  'plan-code-review/COMMIT-AND-PUSH.md|Any other' \
  'verify-changes/SKILL.md|## Resolve staging set' \
  'plan-shared/CONVENTIONS.md|## Severity scale' \
  'plan-shared/CONVENTIONS.md|## Model tiers' \
  'plan-build/implementer-prompt.md|{fit}' \
  'plan-build/reviewer-prompt.md|{fit}' \
  'plan-code-review/SKILL.md|PROJECT-FIT.md' \
  'plan-code-review/SKILL.md|SECURITY-REVIEW.md' \
  'plan-code-review/SKILL.md|HOSTS.md' \
  'plan-code-review/SKILL.md|scripts/review-input.sh' \
  'plan-code-review/SKILL.md|review-input.sh --check' \
  'plan-code-review/SKILL.md|one `dispute` reviewer' \
  'plan-code-review/SKILL.md|plan-code-review.<host>.clean' \
  'plan-code-review/COMMIT-AND-PUSH.md|plan-code-review.<host>.clean' \
  'plan-code-review/reviewer-prompt.md|Parts read:' \
  'plan-code-review/reviewer-prompt.md|**`dispute`:**' \
  'plan-build/reviewer-prompt.md|Medium is not the default' \
  'plan-code-review/reviewer-prompt.md|Medium is not the default' \
  'plan-review/reviewer-prompt.md|Medium is not the default' \
  'plan-shared/CONVENTIONS.md|Medium is not the default' \
  'plan-build/EXECUTION.md|review totals:'; do
  f="skills/${pair%%|*}"; phrase="${pair#*|}"
  grep -qF -- "$phrase" "$f" 2>/dev/null || fail K18 "$f:1" "missing phrase '$phrase'"
done
# …and no fenced command in plan-code-review forces a push, commits everything, or lets a reviewer write
for f in skills/plan-code-review/*.md; do
  awk -v f="$f" '/^ *```/ {fence = !fence; next}
    fence && /git push (-f|--force)|commit -a|--fix/ {printf "FAIL [K18] %s:%d — unsafe command in a fence\n", f, NR}' "$f"
done | record

# K19 — no line over 110 characters (fenced code included) unless a single URL or a table row.
# awk counts bytes here, so continuation bytes of multibyte characters are dropped before measuring.
checks=$((checks + 1))
for f in "${FILES[@]}"; do
  LC_ALL=C awk -v f="$f" '
    /^[ \t]*\|/ || /^[ \t]*<?https?:\/\/[^ \t]+>?[ \t]*$/ { next }
    { l = $0; gsub(/[\200-\277]/, "", l)
      if (length(l) > 110) printf "FAIL [K19] %s:%d — line is %d characters, over 110\n", f, NR, length(l) }' "$f"
done | record

# K20 — the tier table resolves for every host it names, so a run's pre-flight cannot fail on it
checks=$((checks + 1))
for host in claude-code cursor codex opencode; do
  out="$(bash skills/plan-shared/scripts/tiers.sh "$host" 2>&1)" \
    || fail K20 "skills/plan-shared/CONVENTIONS.md:1" "tiers.sh $host: $out"
done

# K21 — the files plan-build reads at invocation stay within budget; later files load when needed
checks=$((checks + 1))
total=0
for f in skills/plan-build/SKILL.md skills/plan-build/RULES.md skills/plan-shared/STOPS.md \
  skills/plan-shared/CONVENTIONS.md skills/plan-build/EXECUTION.md; do
  total=$((total + $(wc -c < "$f")))
done
(( total <= 48000 )) \
  || fail K21 "skills/plan-build/SKILL.md:1" "files read at invocation total $total bytes, over 48000"

# K22 — plan-code-review's guides: SKILL.md names each one and each it names exists, so none is
# silently never given to a reviewer; each has the four headings and stays short
checks=$((checks + 1))
s=skills/plan-code-review
named="$(grep -noE 'guides/[A-Za-z0-9_.-]+\.md' "$s/SKILL.md" 2>/dev/null)"
while IFS=: read -r n g; do
  [[ -z "$g" || -f "$s/$g" ]] || fail K22 "$s/SKILL.md:$n" "names $g, which does not exist"
done <<<"$named"
while IFS= read -r f; do
  cut -d: -f2 <<<"$named" | grep -qxF -- "${f#"$s"/}" || fail K22 "$f:1" "not named in SKILL.md"
  for h in '## Questions' '## Evidence' '## Do not flag' '## Could not verify'; do
    grep -qxF -- "$h" "$f" || fail K22 "$f:1" "missing heading '$h'"
  done
  n=$(wc -l <"$f" | tr -d ' ')
  (( n > 90 )) && fail K22 "$f:$n" "$n lines, over the 90-line ceiling for a guide"
done < <(find "$s/guides" -type f ! -name .DS_Store 2>/dev/null | sort)

fails="$(grep -c '^FAIL' "$REPORT")"
if (( fails > 0 )); then
  echo "$fails failure(s) across $checks checks"
  exit 1
fi
echo "ok — $checks checks, ${#FILES[@]} files"
