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

# One call at a time per clone. A lock whose process is gone (killed, crashed) is taken over.
lock() {
  local i=0 pid
  until mkdir "$LOCK" 2>/dev/null; do
    pid="$(cat "$LOCK/pid" 2>/dev/null)"
    # Dead owner: one call at a time takes the lock over (marker $LOCK.takeover), after checking
    # the owner did not change. A marker left by a dead call is removed the same way.
    if [ -n "$pid" ] && ! kill -0 "$pid" 2>/dev/null; then
      if mkdir "$LOCK.takeover" 2>/dev/null; then
        echo $$ > "$LOCK.takeover/pid"
        if [ "$(cat "$LOCK/pid" 2>/dev/null)" = "$pid" ]; then rm -f "$LOCK/pid"; rmdir "$LOCK" 2>/dev/null; fi
        rm -f "$LOCK.takeover/pid"; rmdir "$LOCK.takeover"
        continue
      fi
      tpid="$(cat "$LOCK.takeover/pid" 2>/dev/null)"
      if [ -n "$tpid" ] && ! kill -0 "$tpid" 2>/dev/null; then
        rm -f "$LOCK.takeover/pid"; rmdir "$LOCK.takeover" 2>/dev/null; continue
      fi
    fi
    i=$((i + 1)); [ "$i" -ge 20 ] && die "busy (remove $LOCK if no other main-write.sh is running)"
    sleep 0.5
  done
  echo $$ > "$LOCK/pid"
  trap 'rm -f "$LOCK/pid"; rmdir "$LOCK" 2>/dev/null' EXIT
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

# Brings the hidden worktree on top of the main branch. Local commits not pushed yet (offline,
# protected branch) are kept when they still apply; when they conflict with main (someone changed
# the same record meanwhile), they are dropped with a warning instead of blocking every later call.
refresh() {
  wt rebase -q --autostash "$base" >/dev/null 2>&1 && return 0
  wt rebase --abort >/dev/null 2>&1
  local ref="refs/ai-kit/dropped/$(date +%Y%m%d-%H%M%S)-$$"
  git -C "$root" update-ref "$ref" "$(wt rev-parse HEAD)" || die "cannot keep the local changes; nothing dropped"
  echo "ai-kit main-write: dropped local changes that conflict with $branch: $(wt log --format=%s "$base..HEAD" | paste -sd';' -)" >&2
  echo "ai-kit main-write: they are kept in $ref (see: git log -p $base..$ref)" >&2
  wt reset -q --hard "$base"
}

ahead() { [ "$(wt rev-list --count "$base..HEAD")" -gt 0 ]; }

# Publishes the commits of the hidden worktree on the main branch.
# Returns 0 = on main; 2 = kept locally (offline, no rights, protected branch);
# 3 = main moved meanwhile: the operation's commit (if any, after OP_BASE) is dropped and the
#     operation must be replayed; commits made before the operation are kept and rebased.
push() {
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
  ahead || return 0
  wt push -q "$remote" "HEAD:refs/heads/$branch" 2>/dev/null && { fetch 10; return 0; }
  local before after
  before="$(git -C "$root" rev-parse "$base")"; fetch 30; after="$(git -C "$root" rev-parse "$base")"
  if [ "$before" = "$after" ]; then
    echo "ai-kit main-write: push to $remote/$branch refused (offline, no rights or protected branch)." >&2
    echo "ai-kit main-write: the commit is kept in the hidden worktree and will be pushed by the next main-write.sh call." >&2
    return 2
  fi
  [ "$(wt rev-parse HEAD)" != "${OP_BASE:-}" ] && [ -n "${OP_BASE:-}" ] && wt reset -q --hard "$OP_BASE"
  refresh
  return 3
}

# Opens a session: lock, up-to-date hidden worktree, commits left by an earlier call pushed.
prepare() {
  lock; fetch "${1:-30}"; setup; refresh
  if [ -n "$remote" ] && ahead; then wt push -q "$remote" "HEAD:refs/heads/$branch" 2>/dev/null && fetch 10; fi
  return 0
}

# run <op> [args]: the op reads the hidden worktree, writes and commits (or exits). If main moved
# before the push, the op is replayed on the new main: numbers, counts and claims stay right.
run() {
  local i rc
  for i in 1 2 3 4 5; do
    OP_BASE="$(wt rev-parse HEAD)"
    "$@"
    push; rc=$?
    [ "$rc" -eq 3 ] || return "$rc"
  done
  echo "ai-kit main-write: $branch keeps moving, try again." >&2
  return 2
}

next_number() {
  local max=0 d f n
  for d in $FOLDERS; do
    for f in "$WT/$SUB/$d"/[0-9]*-*.md; do
      [ -f "$f" ] || continue
      n="$(basename "$f")"; n="${n%%-*}"
      case "$n" in *[!0-9]*) continue ;; esac
      n="$(echo "$n" | sed 's/^0*//')"; n="${n:-0}"
      [ "$n" -gt "$max" ] && max="$n"
    done
  done
  printf '%03d' $((max + 1))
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
  local t="$1" f found=""
  case "$t" in
    */*|*.md) die "give the ticket name, without folder or .md (e.g. 01-02-logout): $1" ;;
    *[!A-Za-z0-9._-]*|"") die "bad ticket: $1" ;;
  esac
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

# ---- operations: each one reads the hidden worktree, writes and commits; run() pushes and replays.

pending_fields() { # pending_fields <file>: sets kind, name, pr from a "pending: <kind> <name> <pr>" Result
  local res
  res="$(result_of "$1")"
  kind=""; name=""; pr=""
  case "$res" in "pending: "*) ;; *) return 1 ;; esac
  read -r kind name pr <<EOF
${res#pending: }
EOF
}

# Closes a pending record once its skill or rule is on the main branch (nothing to do otherwise).
op_accept_merged() { # op_accept_merged <id>
  local f="$WT/$SUB/ready/$1.md" num="${1%%-*}"
  [ -f "$f" ] && pending_fields "$f" || return 0
  if [ "$kind" = skill ]; then
    git -C "$root" cat-file -e "$base:.claude/skills/$name/SKILL.md" 2>/dev/null || return 0
    close_record "$f" accepted "skill $name (PR $pr)"
  elif [ "$kind" = rule ]; then
    git -C "$root" show "$base:LEARNED-RULES.md" 2>/dev/null | grep -q "^## $num " || return 0
    if [ "$(lang)" = fr ]; then close_record "$f" accepted "règle dans LEARNED-RULES.md (PR $pr)"
    else close_record "$f" accepted "rule in LEARNED-RULES.md (PR $pr)"; fi
  else return 0; fi
  echo "ai-kit main-write: $1 accepted, its PR $pr is merged" >&2
}

close_merged() {
  local f
  for f in "$WT/$SUB/ready"/*.md; do
    [ -f "$f" ] || continue
    run op_accept_merged "$(basename "$f" .md)" || true
  done
}

op_new() { # op_new <slug> <type> <trigger> <problem> <expected> [example]
  local num out
  num="$(next_number)"; id="$num-$1"
  mkdir -p "$WT/$SUB/to-evaluate"
  out="$WT/$SUB/to-evaluate/$id.md"
  template | NNN="$num" NAME="$1" DAY="$(today)" TYPE="$2" TRIG="$3" PROB="$4" EXP="$5" EX="${6:-}" awk '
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
}

op_hit() { # op_hit <id>
  local f tmp msg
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
        wt mv "$SUB/to-evaluate/$id.md" "$SUB/ready/$id.md" 2>/dev/null \
          || mv "$f" "$WT/$SUB/ready/$id.md" || die "cannot move $id to ready/"
        msg="chore(agents): friction $id ready ($count occurrences)"
      fi ;;
  esac
  commit "$msg"
}

op_pending() { # op_pending <id> <kind> <name> <pr>
  local f
  f="$(find_record "$1")" || exit 1
  id="$(basename "$f" .md)"
  case "$f" in */ready/*) ;; *) die "$id is not in ready/" ;; esac
  set_result "$f" "pending: $2 $3 $4"
  commit "chore(agents): friction $id pending ($2 $3, PR $4)"
}

op_close() { # op_close <id> accepted|rejected <result>
  local f
  f="$(find_record "$1")" || exit 1
  id="$(basename "$f" .md)"
  case "$f" in */accepted/*|*/rejected/*) die "$id is already closed" ;; esac
  close_record "$f" "$2" "$3"
}

op_claim() { # op_claim <ticket>
  local f who
  f="$(find_ticket "$1")" || exit 1
  t="$(basename "$f" .md)"
  who="$(assignee_of "$f")"
  if [ -n "$who" ]; then
    [ "$who" = "$me" ] && { echo "ai-kit main-write: $t is already yours"; exit 0; }
    die "$t is taken by $who"
  fi
  set_assignee "$f" "$me"
  commit "chore(tickets): claim $t ($me)" "$TICKETS"
}

op_release() { # op_release <ticket>
  local f who
  f="$(find_ticket "$1")" || exit 1
  t="$(basename "$f" .md)"
  who="$(assignee_of "$f")"
  [ -n "$who" ] || die "$t is not claimed"
  [ "$who" = "$me" ] || die "$t is claimed by $who, not by you"
  set_assignee "$f" "-"
  commit "chore(tickets): release $t" "$TICKETS"
}

need_name() { me="$(git -C "$root" config user.name)"; [ -n "$me" ] || die "git config user.name is empty: set it first"; }

cmd="${1:-}"; [ $# -gt 0 ] && shift
case "$cmd" in
  list)
    folder=ready; do_fetch=0
    for a in "$@"; do
      case "$a" in --fetch) do_fetch=1 ;; ready|to-evaluate|accepted|rejected|active|all) folder="$a" ;; *) die "list: unknown argument $a" ;; esac
    done
    if [ "$do_fetch" = 1 ]; then prepare 5; else lock; setup; refresh; fi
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
        if pending_fields "$f"; then echo "$(basename "$f" .md) (PR ${pr:-?} pending)"; else basename "$f" .md; fi
      done
    done | sort | paste -sd, - | sed 's/,/, /g'
    ;;
  path)
    [ $# -eq 1 ] || die "usage: path <id>"
    lock; setup; find_record "$1"
    ;;
  sync)
    prepare; run true
    ;;
  new)
    [ $# -ge 5 ] || die "usage: new <slug> <type> <trigger> <problem> <expected> [example]"
    case "$1" in *[!a-z0-9-]*|-*|"") die "slug must be lowercase letters, digits and hyphens" ;; esac
    prepare; run op_new "$@"; rc=$?
    echo "ai-kit main-write: $id created (1 occurrence)"; exit "$rc"
    ;;
  hit)
    [ $# -eq 1 ] || die "usage: hit <id>"
    prepare; run op_hit "$1"; rc=$?
    echo "ai-kit main-write: $id at $count occurrence(s)$( [ "$count" -ge "$THRESHOLD" ] && echo ", ready for learn-skill")"; exit "$rc"
    ;;
  pending)
    [ $# -eq 4 ] || die "usage: pending <id> skill|rule <name> <pr>"
    case "$2" in skill|rule) ;; *) die "pending: kind must be skill or rule" ;; esac
    case "$3" in *[!a-z0-9-]*|"") die "pending: bad name $3" ;; esac
    pr="#${4#\#}"
    case "$pr" in "#"|"#"*[!0-9]*) die "pending: bad PR number $4" ;; esac
    prepare; run op_pending "$1" "$2" "$3" "$pr"; rc=$?
    echo "ai-kit main-write: $id waits for PR $pr; closed by itself once merged"; exit "$rc"
    ;;
  close)
    [ $# -eq 3 ] || die "usage: close <id> accepted|rejected <result>"
    case "$2" in accepted|rejected) ;; *) die "close: accepted or rejected" ;; esac
    prepare; run op_close "$1" "$2" "$3"; rc=$?
    echo "ai-kit main-write: $id $2 ($3)"; exit "$rc"
    ;;
  claim)
    [ $# -eq 1 ] || die "usage: claim <ticket>"
    need_name; prepare; run op_claim "$1" || die "$t not claimed: the claim did not reach $branch (see above)"
    echo "ai-kit main-write: $t claimed by $me"
    ;;
  release)
    [ $# -eq 1 ] || die "usage: release <ticket>"
    need_name; prepare; run op_release "$1"; rc=$?
    echo "ai-kit main-write: $t released"; exit "$rc"
    ;;
  tickets)
    own=0
    for a in "$@"; do case "$a" in --own) own=1 ;; *) die "tickets: unknown argument $a" ;; esac; done
    [ "$own" = 1 ] && need_name
    prepare 10
    for f in "$WT/$TICKETS"/*.md; do
      [ -f "$f" ] || continue
      who="$(assignee_of "$f")"
      [ "$own" = 1 ] && [ "$who" != "$me" ] && continue
      echo "$(basename "$f" .md): ${who:--}"
    done
    ;;
  *)
    sed -n '2,26p' "$0" | sed 's/^# \{0,1\}//'
    [ -z "$cmd" ] || [ "$cmd" = help ] || [ "$cmd" = -h ] || exit 1
    ;;
esac
