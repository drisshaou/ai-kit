#!/usr/bin/env bash
# ai-kit main-write.sh: writes directly on the main branch, from a hidden worktree
# (.git/ai-kit-agents, sparse on docs/skill-backlog/ and docs/tickets/, detached):
# - skill-backlog records, so ticket branches never carry them;
# - ticket claims (Assignee line), so a taken ticket is visible and locked for everyone at once.
#
# Usage (from anywhere in the repository):
#   main-write.sh list [ready|to-evaluate|accepted|rejected|active|all] [--fetch]
#                                                       ids, comma-separated (active = to-evaluate + ready;
#                                                       all = one line per folder)
#   main-write.sh new <slug> <type> <trigger> <problem> <expected> [example]
#   main-write.sh hit <id>                                  one more occurrence (moves to ready/ at the threshold)
#   main-write.sh pending <id> skill|rule <name> <pr>       PR opened: notes it, the record stays in ready/
#   main-write.sh close <id> accepted|rejected <result>     fills "Result" and moves to accepted/ or rejected/
# A pending record is closed by itself once its skill (.claude/skills/<name>/SKILL.md) or its
# rule ("## NNN — " heading in LEARNED-RULES.md) is on the main branch (checked by "list").
#   main-write.sh path <id>                                 path of the record in the hidden worktree
#   main-write.sh claim <ticket>                            writes "git config user.name" as Assignee on main;
#                                                       refused if someone else has it (push race included)
#   main-write.sh release <ticket>                          clears your own claim
#   main-write.sh tickets [--own]                           tickets on main with their Assignee (--own: yours only)
#   main-write.sh sync                                      updates the hidden worktree, pushes pending commits
# <id> is the number (007) or the full name (007-docker-rebuild); <ticket> is a file name in
# docs/tickets/ (with or without .md) or its unique prefix. Needs only git.
# Installed by init-project in .claude/skills/learn-skill/scripts/main-write.sh.
set -uo pipefail

THRESHOLD=3
SUB="docs/skill-backlog"
TICKETS="docs/tickets"
FOLDERS="to-evaluate ready accepted rejected"

die() { echo "ai-kit main-write: $*" >&2; exit 1; }

root="$(git rev-parse --show-toplevel 2>/dev/null)" || die "not inside a git repository"
common="$(cd "$root" && git rev-parse --path-format=absolute --git-common-dir)" || die "no git dir"
WT="$common/ai-kit-agents"
LOCK="$common/ai-kit-agents.lock"

remote=""
if git -C "$root" remote | grep -qx origin; then remote=origin
else remote="$(git -C "$root" remote | head -n1)"; fi

branch="${AI_KIT_BRANCH:-}"
if [ -z "$branch" ] && [ -n "$remote" ]; then
  branch="$(git -C "$root" symbolic-ref -q --short "refs/remotes/$remote/HEAD" 2>/dev/null)"
  branch="${branch#"$remote"/}"
fi
if [ -z "$branch" ]; then
  for b in main master; do
    if git -C "$root" show-ref -q --verify "refs/remotes/$remote/$b" 2>/dev/null \
      || git -C "$root" show-ref -q --verify "refs/heads/$b"; then branch="$b"; break; fi
  done
fi
[ -n "$branch" ] || die "main branch not found (set AI_KIT_BRANCH)"

if [ -n "$remote" ]; then base="refs/remotes/$remote/$branch"; else base="refs/heads/$branch"; fi

wt() { git -C "$WT" "$@"; }

lock() {
  local i=0
  until mkdir "$LOCK" 2>/dev/null; do
    i=$((i + 1)); [ "$i" -ge 20 ] && die "busy (remove $LOCK if no other main-write.sh is running)"
    sleep 0.5
  done
  trap 'rmdir "$LOCK" 2>/dev/null' EXIT
}

fetch() {
  [ -n "$remote" ] || return 0
  if command -v timeout >/dev/null 2>&1; then
    timeout "${1:-30}" git -C "$root" fetch -q "$remote" "$branch" 2>/dev/null
  else
    git -C "$root" fetch -q "$remote" "$branch" 2>/dev/null
  fi
}

setup() {
  if [ -e "$WT/.git" ]; then
    wt sparse-checkout list 2>/dev/null | grep -qx "$TICKETS" || wt sparse-checkout set "$SUB" "$TICKETS" || die "sparse-checkout failed"
    return 0
  fi
  git -C "$root" rev-parse -q --verify "$base^{commit}" >/dev/null || die "$base not found (push the main branch first)"
  git -C "$root" worktree prune
  git -C "$root" worktree add -q --no-checkout --detach "$WT" "$base" || die "cannot create $WT"
  wt sparse-checkout set "$SUB" "$TICKETS" || die "sparse-checkout failed"
  wt checkout -q --detach 2>/dev/null || wt checkout -q 2>/dev/null || die "checkout failed in $WT"
}

# Brings the hidden worktree on top of the main branch, keeping commits not pushed yet.
refresh() {
  wt rebase -q --autostash "$base" >/dev/null 2>&1 && return 0
  wt rebase --abort >/dev/null 2>&1
  die "cannot rebase the hidden worktree on $base (conflict on a record?). Inspect: git -C \"$WT\" status"
}

publish() {
  if [ -z "$remote" ]; then
    local sha target
    sha="$(wt rev-parse HEAD)"
    target="$(git -C "$root" worktree list --porcelain | awk -v b="branch refs/heads/$branch" \
      '/^worktree /{p=substr($0,10)} $0==b{print p}')"
    if [ -n "$target" ]; then
      git -C "$target" merge -q --ff-only "$sha" || die "cannot fast-forward $branch in $target"
    else
      git -C "$root" update-ref "refs/heads/$branch" "$sha" || die "cannot update $branch"
    fi
    return 0
  fi
  [ "$(wt rev-list --count "$base..HEAD")" -gt 0 ] || return 0
  local i
  for i in 1 2 3; do
    wt push -q "$remote" "HEAD:refs/heads/$branch" 2>/dev/null && { fetch 10; return 0; }
    local before after
    before="$(git -C "$root" rev-parse "$base")"
    fetch 30
    after="$(git -C "$root" rev-parse "$base")"
    if [ "$before" = "$after" ]; then
      echo "ai-kit main-write: push to $remote/$branch refused (offline, no rights or protected branch)." >&2
      echo "ai-kit main-write: the commit is kept in the hidden worktree and will be pushed by the next main-write.sh call." >&2
      return 2
    fi
    refresh
    [ -n "${NEW_ID:-}" ] && renumber
  done
  echo "ai-kit main-write: push failed 3 times, kept locally." >&2
  return 2
}

next_number() {
  local max=0 d f n
  for d in $FOLDERS; do
    for f in "$WT/$SUB/$d"/[0-9][0-9][0-9]-*.md; do
      [ -f "$f" ] || continue
      [ "$(basename "$f" .md)" = "${NEW_ID:-}" ] && continue
      n="$(basename "$f" | cut -c1-3 | sed 's/^0*//')"; n="${n:-0}"
      [ "$n" -gt "$max" ] && max="$n"
    done
  done
  printf '%03d' $((max + 1))
}

# After a rebase, another clone may have taken the same number: take the next free one.
renumber() {
  local num="${NEW_ID%%-*}" slug="${NEW_ID#*-}" d f clash=0 new
  for d in $FOLDERS; do
    for f in "$WT/$SUB/$d/$num"-*.md; do
      [ -f "$f" ] && [ "$(basename "$f" .md)" != "$NEW_ID" ] && clash=1
    done
  done
  [ "$clash" = 1 ] || return 0
  new="$(next_number)-$slug"
  wt mv "$SUB/to-evaluate/$NEW_ID.md" "$SUB/to-evaluate/$new.md" || die "cannot renumber $NEW_ID"
  sed "1s/^# $num /# ${new%%-*} /" "$WT/$SUB/to-evaluate/$new.md" > "$WT/$SUB/to-evaluate/$new.md.tmp" \
    && mv -f "$WT/$SUB/to-evaluate/$new.md.tmp" "$WT/$SUB/to-evaluate/$new.md"
  wt add -A -- "$SUB" && wt commit -q --no-verify --amend -m "chore(agents): log friction $new" || die "cannot renumber $NEW_ID"
  echo "ai-kit main-write: $NEW_ID renumbered $new (number taken meanwhile)" >&2
  NEW_ID="$new"
}

find_record() {
  local id="$1" f found=""
  case "$id" in *[!a-z0-9-]*|"") die "bad id: $id" ;; esac
  for d in $FOLDERS; do
    for f in "$WT/$SUB/$d/$id".md "$WT/$SUB/$d/$id"-*.md; do
      [ -f "$f" ] || continue
      [ -n "$found" ] && die "several records match $id"
      found="$f"
    done
  done
  [ -n "$found" ] || die "record $id not found"
  echo "$found"
}

lang() {
  if grep -q "Langue des templates" "$root/CLAUDE.md" 2>/dev/null; then echo fr; else echo en; fi
}

skeleton() {
  if [ "$(lang)" = fr ]; then
    printf '%s\n' '# {{NNN}} — {{SKILL_NAME}}' '' \
      '- **Type de friction :** Répétition | Échec | Contexte manquant | Boucle' \
      '- **Occurrences :** 1 (dernière fois : {{YYYY-MM-DD}})' \
      '- **Déclencheur :** {{SITUATION}}' '- **Problème :** {{WHAT_GOES_WRONG}}' \
      '- **Skill attendue :** {{WHAT_IT_SHOULD_DO}}' '- **Exemple (facultatif) :** > « {{QUOTE}} »' \
      '- **Résultat :** —'
  else
    printf '%s\n' '# {{NNN}} — {{SKILL_NAME}}' '' \
      '- **Friction type:** Repetition | Failure | Missing context | Loop' \
      '- **Occurrences:** 1 (last seen: {{YYYY-MM-DD}})' \
      '- **Trigger:** {{SITUATION}}' '- **Problem:** {{WHAT_GOES_WRONG}}' \
      '- **Expected skill:** {{WHAT_IT_SHOULD_DO}}' '- **Example (optional):** > "{{QUOTE}}"' \
      '- **Result:** —'
  fi
}

template() {
  local t
  for t in "$root/.claude/templates/SKILL-RECORD.tpl.md" "$HOME/.claude/templates/$(lang)/SKILL-RECORD.tpl.md"; do
    [ -f "$t" ] && { cat "$t"; return; }
  done
  skeleton
}

commit() {
  local dir="${2:-$SUB}"
  wt add -A -- "$dir" && wt commit -q --no-verify -m "$1" -- "$dir" || die "commit failed"
}

find_ticket() {
  local t="${1#"$TICKETS"/}" f found=""
  t="${t%.md}"
  case "$t" in */*|"") die "bad ticket: $1" ;; esac
  for f in "$WT/$TICKETS/$t".md "$WT/$TICKETS/$t"?*.md; do
    [ -f "$f" ] || continue
    [ -n "$found" ] && [ "$found" != "$f" ] && die "several tickets match $1"
    found="$f"
  done
  [ -n "$found" ] || die "ticket $1 not found on $branch (merge the tickets first)"
  echo "$found"
}

assignee_of() {
  awk '/^- \*\*(Assignee|Assigné à)/ { i = index($0, ":** "); v = i ? substr($0, i + 4) : ""
    gsub(/^[ \t]+|[ \t]+$/, "", v); if (v == "-" || v == "{{ASSIGNEE}}" || v == "—") v = ""; print v; exit }' "$1"
}

set_assignee() {
  NAME="$2" awk '
    /^- \*\*(Assignee|Assigné à)/ && !done { i = index($0, ":** "); if (i) $0 = substr($0, 1, i + 3) ENVIRON["NAME"]; done = 1 }
    { print }
    END { if (!done) exit 3 }' "$1" > "$1.tmp" || { rm -f "$1.tmp"; die "no Assignee line in $(basename "$1")"; }
  mv -f "$1.tmp" "$1"
}

today() { date +%Y-%m-%d; }

set_result() {
  RES="$2" awk '
    function val(s, v,   i) { i = index(s, ":** "); return i ? substr(s, 1, i + 3) v : s }
    /^- \*\*(Result|Résultat)/ { print val($0, ENVIRON["RES"]); found = 1; next }
    { print }
    END { if (!found) exit 3 }' "$1" > "$1.tmp" || { rm -f "$1.tmp"; die "no Result line in $(basename "$1" .md)"; }
  mv -f "$1.tmp" "$1"
}

result_of() {
  awk '/^- \*\*(Result|Résultat)/ { i = index($0, ":** "); if (i) print substr($0, i + 4); exit }' "$1"
}

# close_record <file> accepted|rejected <result>: fills Result, moves the record, commits (no push).
close_record() {
  local f="$1" to="$2" id
  id="$(basename "$f" .md)"
  set_result "$f" "$3"
  mkdir -p "$WT/$SUB/$to"
  wt mv "${f#"$WT/"}" "$SUB/$to/$id.md" 2>/dev/null || mv "$f" "$WT/$SUB/$to/$id.md" || die "cannot move $id to $to/"
  commit "chore(agents): friction $id $to ($3)"
}

# Closes the pending records whose skill or rule has reached the main branch.
close_merged() {
  local f id res kind name pr num changed=0
  for f in "$WT/$SUB/ready"/*.md; do
    [ -f "$f" ] || continue
    res="$(result_of "$f")"
    case "$res" in "pending: "*) ;; *) continue ;; esac
    set -- ${res#pending: }
    kind="${1:-}"; name="${2:-}"; pr="${3:-}"
    id="$(basename "$f" .md)"; num="${id%%-*}"
    if [ "$kind" = skill ]; then
      git -C "$root" cat-file -e "$base:.claude/skills/$name/SKILL.md" 2>/dev/null || continue
      close_record "$f" accepted "skill $name (PR $pr)"
    elif [ "$kind" = rule ]; then
      git -C "$root" show "$base:LEARNED-RULES.md" 2>/dev/null | grep -q "^## $num " || continue
      if [ "$(lang)" = fr ]; then close_record "$f" accepted "règle dans LEARNED-RULES.md (PR $pr)"
      else close_record "$f" accepted "rule in LEARNED-RULES.md (PR $pr)"; fi
    else continue; fi
    echo "ai-kit main-write: $id accepted, its PR $pr is merged" >&2
    changed=1
  done
  [ "$changed" = 1 ] && publish >/dev/null
  return 0
}

cmd="${1:-}"; [ $# -gt 0 ] && shift
case "$cmd" in
  list)
    folder=ready; do_fetch=0
    for a in "$@"; do
      case "$a" in --fetch) do_fetch=1 ;; ready|to-evaluate|accepted|rejected|active|all) folder="$a" ;; *) die "list: unknown argument $a" ;; esac
    done
    lock
    [ "$do_fetch" = 1 ] && fetch 5
    setup; refresh
    [ "$do_fetch" = 1 ] && publish >/dev/null 2>&1
    close_merged 2>/dev/null
    if [ "$folder" = all ]; then
      for d in $FOLDERS; do
        echo "$d: $(ls "$WT/$SUB/$d" 2>/dev/null | grep '\.md$' | sed 's/\.md$//' | paste -sd, - | sed 's/,/, /g')"
      done
      exit 0
    fi
    [ "$folder" = active ] && folder="to-evaluate ready"
    for d in $folder; do
      for f in "$WT/$SUB/$d"/*.md; do
        [ -f "$f" ] || continue
        res="$(result_of "$f")"
        case "$res" in
          "pending: "*) set -- ${res#pending: }; echo "$(basename "$f" .md) (PR ${3:-?} pending)" ;;
          *) basename "$f" .md ;;
        esac
      done
    done | sort | paste -sd, - | sed 's/,/, /g'
    ;;
  path)
    [ $# -eq 1 ] || die "usage: path <id>"
    lock; setup; find_record "$1"
    ;;
  sync)
    lock; fetch 30; setup; refresh; publish
    ;;
  new)
    [ $# -ge 5 ] || die "usage: new <slug> <type> <trigger> <problem> <expected> [example]"
    slug="$1"
    case "$slug" in *[!a-z0-9-]*|-*|"") die "slug must be lowercase letters, digits and hyphens" ;; esac
    lock; fetch 30; setup; refresh
    num="$(next_number)"
    id="$num-$slug"
    mkdir -p "$WT/$SUB/to-evaluate"
    out="$WT/$SUB/to-evaluate/$id.md"
    template | NNN="$num" NAME="$slug" DAY="$(today)" TYPE="$2" TRIG="$3" PROB="$4" EXP="$5" EX="${6:-}" awk '
      function rep(s, k, v,   i) { while ((i = index(s, k)) > 0) s = substr(s, 1, i - 1) v substr(s, i + length(k)); return s }
      function val(s, v,   i) { i = index(s, ":** "); return i ? substr(s, 1, i + 3) v : s }
      /^- \*\*/ { item++ }
      item == 1 && /^- \*\*/ { print val($0, ENVIRON["TYPE"]); next }
      /\{\{QUOTE\}\}/ { if (ENVIRON["EX"] == "") next; print rep($0, "{{QUOTE}}", ENVIRON["EX"]); next }
      /^- \*\*(Result|Résultat)/ { print val($0, "—"); next }
      { s = $0
        s = rep(s, "{{NNN}}", ENVIRON["NNN"]); s = rep(s, "{{SKILL_NAME}}", ENVIRON["NAME"])
        s = rep(s, "{{YYYY-MM-DD}}", ENVIRON["DAY"]); s = rep(s, "{{SITUATION}}", ENVIRON["TRIG"])
        s = rep(s, "{{WHAT_GOES_WRONG}}", ENVIRON["PROB"]); s = rep(s, "{{WHAT_IT_SHOULD_DO}}", ENVIRON["EXP"])
        print s }' > "$out" || die "cannot write $out"
    commit "chore(agents): log friction $id"
    NEW_ID="$id"; publish; rc=$?
    echo "ai-kit main-write: $NEW_ID created (1 occurrence)"; exit "$rc"
    ;;
  hit)
    [ $# -eq 1 ] || die "usage: hit <id>"
    lock; fetch 30; setup; refresh
    f="$(find_record "$1")" || exit 1
    id="$(basename "$f" .md)"
    case "$f" in
      */accepted/*) die "$id is accepted: its skill or rule did not prevent this friction; tell the user instead of logging it" ;;
      */rejected/*) die "$id was rejected: do not log it again" ;;
    esac
    tmp="$f.tmp"
    DAY="$(today)" awk '
      /^- \*\*Occurrences/ && !done {
        if (match($0, /:\*\* *[0-9]+/)) {
          pre = substr($0, 1, RSTART + RLENGTH - 1); rest = substr($0, RSTART + RLENGTH)
          num = pre; sub(/.*[^0-9]/, "", num); pre = substr(pre, 1, length(pre) - length(num))
          n = num + 1
          if (match(rest, /[0-9][0-9][0-9][0-9]-[0-9][0-9]-[0-9][0-9]/))
            rest = substr(rest, 1, RSTART - 1) ENVIRON["DAY"] substr(rest, RSTART + RLENGTH)
          $0 = pre n rest; done = 1
          print n > "/dev/stderr"
        }
      }
      { print }' "$f" > "$tmp" 2> "$tmp.n" || die "cannot update $f"
    count="$(cat "$tmp.n")"; rm -f "$tmp.n"
    [ -n "$count" ] || { rm -f "$tmp"; die "no Occurrences line in $id"; }
    mv -f "$tmp" "$f"
    msg="chore(agents): log friction $id ($count occurrences)"
    case "$f" in
      */to-evaluate/*)
        if [ "$count" -ge "$THRESHOLD" ]; then
          mkdir -p "$WT/$SUB/ready"
          git -C "$WT" mv "$SUB/to-evaluate/$id.md" "$SUB/ready/$id.md" 2>/dev/null \
            || mv "$f" "$WT/$SUB/ready/$id.md" || die "cannot move $id to ready/"
          msg="chore(agents): friction $id ready ($count occurrences)"
        fi ;;
    esac
    commit "$msg"
    publish; rc=$?
    echo "ai-kit main-write: $id at $count occurrence(s)$( [ "$count" -ge "$THRESHOLD" ] && echo ", ready for learn-skill")"; exit "$rc"
    ;;
  pending)
    [ $# -eq 4 ] || die "usage: pending <id> skill|rule <name> <pr>"
    case "$2" in skill|rule) ;; *) die "pending: kind must be skill or rule" ;; esac
    case "$3" in *[!a-z0-9-]*|"") die "pending: bad name $3" ;; esac
    pr="#${4#\#}"
    lock; fetch 30; setup; refresh
    f="$(find_record "$1")" || exit 1
    id="$(basename "$f" .md)"
    case "$f" in */ready/*) ;; *) die "$id is not in ready/" ;; esac
    set_result "$f" "pending: $2 $3 $pr"
    commit "chore(agents): friction $id pending ($2 $3, PR $pr)"
    publish; rc=$?
    echo "ai-kit main-write: $id waits for PR $pr; closed by itself once merged"; exit "$rc"
    ;;
  claim)
    [ $# -eq 1 ] || die "usage: claim <ticket>"
    me="$(git -C "$root" config user.name)"
    [ -n "$me" ] || die "git config user.name is empty: set it first"
    lock; fetch 30; setup; refresh; publish >/dev/null 2>&1
    for i in 1 2 3; do
      f="$(find_ticket "$1")" || exit 1
      t="$(basename "$f" .md)"
      who="$(assignee_of "$f")"
      if [ -n "$who" ]; then
        [ "$who" = "$me" ] && { echo "ai-kit main-write: $t is already yours"; exit 0; }
        die "$t is taken by $who"
      fi
      set_assignee "$f" "$me"
      commit "chore(tickets): claim $t ($me)" "$TICKETS"
      if [ -z "$remote" ]; then publish || exit 1; echo "ai-kit main-write: $t claimed by $me"; exit 0; fi
      if wt push -q "$remote" "HEAD:refs/heads/$branch" 2>/dev/null; then
        fetch 10; echo "ai-kit main-write: $t claimed by $me"; exit 0
      fi
      wt reset -q --hard HEAD~1
      before="$(git -C "$root" rev-parse "$base")"; fetch 30; after="$(git -C "$root" rev-parse "$base")"
      [ "$before" = "$after" ] && die "push to $remote/$branch refused (offline, no rights or protected branch): $t not claimed"
      refresh
    done
    die "could not claim $1 (main keeps moving), try again"
    ;;
  release)
    [ $# -eq 1 ] || die "usage: release <ticket>"
    me="$(git -C "$root" config user.name)"
    lock; fetch 30; setup; refresh
    f="$(find_ticket "$1")" || exit 1
    t="$(basename "$f" .md)"
    who="$(assignee_of "$f")"
    [ -n "$who" ] || die "$t is not claimed"
    [ "$who" = "$me" ] || die "$t is claimed by $who, not by you"
    set_assignee "$f" "-"
    commit "chore(tickets): release $t" "$TICKETS"
    publish; rc=$?
    echo "ai-kit main-write: $t released"; exit "$rc"
    ;;
  tickets)
    own=0
    for a in "$@"; do case "$a" in --own) own=1 ;; *) die "tickets: unknown argument $a" ;; esac; done
    me="$(git -C "$root" config user.name)"
    [ "$own" = 1 ] && [ -z "$me" ] && die "git config user.name is empty: set it first"
    lock; fetch 10; setup; refresh
    for f in "$WT/$TICKETS"/*.md; do
      [ -f "$f" ] || continue
      who="$(assignee_of "$f")"
      [ "$own" = 1 ] && [ "$who" != "$me" ] && continue
      echo "$(basename "$f" .md): ${who:--}"
    done
    ;;
  close)
    [ $# -eq 3 ] || die "usage: close <id> accepted|rejected <result>"
    case "$2" in accepted|rejected) ;; *) die "close: accepted or rejected" ;; esac
    lock; fetch 30; setup; refresh
    f="$(find_record "$1")" || exit 1
    id="$(basename "$f" .md)"
    case "$f" in */accepted/*|*/rejected/*) die "$id is already closed" ;; esac
    close_record "$f" "$2" "$3"
    publish; rc=$?
    echo "ai-kit main-write: $id $2 ($3)"; exit "$rc"
    ;;
  *)
    sed -n '2,26p' "$0" | sed 's/^# \{0,1\}//'
    [ -z "$cmd" ] || [ "$cmd" = help ] || [ "$cmd" = -h ] || exit 1
    ;;
esac
