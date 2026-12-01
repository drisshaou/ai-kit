#!/usr/bin/env bash
# ai-kit test suite: runs the kit scripts on throwaway repositories (temporary folders, fake HOME,
# local bare remotes). Never touches your machine or this repository. Needs only bash and git.
#
# Usage: tests/run.sh [filter]     filter = part of a test group name (check, main-write, claim...)
# Exit code: 0 = all pass, 1 = at least one failure.
set -uo pipefail

KIT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
TPL="$KIT/templates"
FILTER="${1:-}"
TMP="$(mktemp -d)"
trap 'rm -rf "$TMP"' EXIT
export GIT_CONFIG_NOSYSTEM=1 GIT_AUTHOR_DATE="2026-01-01T00:00:00" GIT_COMMITTER_DATE="2026-01-01T00:00:00"
export HOME="$TMP/home"; mkdir -p "$HOME"
git config --global user.email test@example.com
git config --global user.name Tester
git config --global init.defaultBranch main
git config --global advice.detachedHead false

pass=0; fail=0
ok() { # ok <description> <command...>: passes when the command succeeds
  local d="$1"; shift
  if ( "$@" ) >/dev/null 2>&1; then pass=$((pass + 1)); else fail=$((fail + 1)); echo "FAIL $group: $d"; fi
}
ko() { # ko <description> <command...>: passes when the command fails
  local d="$1"; shift
  if ( "$@" ) >/dev/null 2>&1; then fail=$((fail + 1)); echo "FAIL $group: $d"; else pass=$((pass + 1)); fi
}
has() { grep -q -- "$2" "$1"; }  # has <file> <text>
run_group() { group="$1"; case "$1" in *"$FILTER"*) "$2" ;; esac; }

# ---------------------------------------------------------------- check-skill.sh
skill() { # skill <dir> <name> <frontmatter body lines...>
  local d="$1/$2"; shift 2; mkdir -p "$d"; printf '%s\n' "$@" > "$d/SKILL.md"
}
t_check() {
  local C="$TPL/check-skill.sh" S="$TMP/cs/skills" A="$TMP/cs/agents"
  mkdir -p "$S" "$A"
  skill "$S" good --- "name: good" "description: Does a thing. Use only when asked." "disable-model-invocation: true" --- "# good"
  ok  "valid skill passes" "$C" check "$S"
  skill "$S" empty --- "name: empty" "description:" --- "# x"
  ko  "A01 empty description fails" "$C" check "$S"; rm -rf "$S/empty"
  skill "$S" open --- "name: open" "description: Unclosed." "# x"
  ko  "A02 unclosed frontmatter fails" "$C" check "$S"; rm -rf "$S/open"
  skill "$S" dup --- "name: dup" "name: dup" "description: Twice." --- "# x"
  ko  "duplicate key fails" "$C" check "$S"; rm -rf "$S/dup"
  skill "$S" other --- "name: wrong" "description: Name differs." --- "# x"
  ko  "name different from folder fails" "$C" check "$S"; rm -rf "$S/other"
  skill "$S" second --- "name: second" "description: Another one." --- "# x"
  ln -s ../skills/good "$A/second"; ln -s ../skills/good "$A/good"
  ko  "A03 Codex link to another skill fails" "$C" check "$S" --agents "$A"
  rm "$A/second"; ln -s ../skills/second "$A/second"
  ok  "correct Codex links pass" "$C" check "$S" --agents "$A"
  rm -rf "$S/second"
  ko  "A04 orphan Codex link of a deleted skill fails" "$C" check "$S" --agents "$A"
  rm "$A/second"
  ok  "validate records the fingerprint" "$C" validate "$S" good --agents "$A"
  ok  ".validated holds the hash" grep -Eq "^[0-9a-f]{64} good$" "$S/.validated"
  ok  "--changed is silent after validation" test -z "$("$C" check "$S" --changed --agents "$A" 2>&1)"
  rm -f "$S/.validated"; mkdir "$S/.validated"
  ko  "A06 unwritable .validated fails" "$C" validate "$S" good
  rmdir "$S/.validated"
  seq 100 > "$TMP/cs/a"; seq 60 > "$TMP/cs/b"
  ok  "budget warns over the limit (2 files)" test -n "$("$C" budget "$TMP/cs/a" 150 "$TMP/cs/b")"
  ok  "budget silent under the limit" test -z "$("$C" budget "$TMP/cs/a" 150 "$TMP/cs/none")"
}

# ---------------------------------------------------------------- main-write.sh
new_project() { # new_project <dir> <remote|none>: project with records and tickets folders
  local d="$1"
  if [ "$2" = remote ]; then
    git init -q --bare "$d.git"; git clone -q "$d.git" "$d" 2>/dev/null
  else git init -q "$d"; fi
  mkdir -p "$d/docs/skill-backlog/to-evaluate" "$d/docs/tickets"
  touch "$d/docs/skill-backlog/to-evaluate/.gitkeep"
  printf -- '- **Templates language:** `en`\n' > "$d/CLAUDE.md"
  for t in 01-01-login 01-02-logout; do printf '# feat: %s\n\n- **Assignee:** -\n- **Issue:** -\n' "$t" > "$d/docs/tickets/$t.md"; done
  git -C "$d" add -A; git -C "$d" commit -qm init
  [ "$2" = remote ] && git -C "$d" push -q origin main 2>/dev/null
  return 0
}
t_records() {
  local M="$TPL/main-write.sh" P="$TMP/mw/a" out
  new_project "$P" remote; cd "$P" || return
  ok  "new creates 001" "$M" new docker-rebuild Repetition trig prob exp
  ok  "record pushed to the remote main" git -C "$P.git" cat-file -e main:docs/skill-backlog/to-evaluate/001-docker-rebuild.md
  ok  "ticket branch untouched" test -z "$(git status --short)"
  ok  "hit 2" "$M" hit 001
  ok  "still in to-evaluate/ at 2 occurrences" test -z "$("$M" list ready)"
  ok  "hit 3" "$M" hit 001
  ok  "3rd occurrence moves to ready/" test "$("$M" list ready)" = 001-docker-rebuild
  ok  "pending" "$M" pending 001 skill docker-rebuild 4
  ok  "list shows pending" sh -c "'$M' list ready | grep -q pending"
  git pull -q --ff-only; mkdir -p .claude/skills/docker-rebuild; echo s > .claude/skills/docker-rebuild/SKILL.md
  git add -A; git commit -qm skill; git push -q origin main 2>/dev/null
  "$M" list ready >/dev/null 2>&1
  ok  "merged skill moves the record to accepted/" sh -c "'$M' list accepted | grep -q 001-docker-rebuild"
  ok  "new 002" "$M" new lint-loop Loop t p e
  ok  "reject" "$M" close 002 rejected "dropped (duplicate)"
  ko  "hit on a rejected record refused" "$M" hit 002
  ko  "hit on an accepted record refused" "$M" hit 001
  ko  "close with a wrong status refused" "$M" close 002 done x
  out="$("$M" list all)"
  ok  "list all shows each folder" sh -c "printf '%s' '$out' | grep -q '^rejected: 002-lint-loop'"
  ok  "switch main not blocked by the hidden worktree" sh -c "git switch -q -c feat/x && git switch -q main"
  # Push race: another clone pushes between our fetch and our push; the number is taken again.
  git clone -q "$P.git" "$TMP/mw/b" 2>/dev/null
  cat > "$P/.git/hooks/pre-push" <<EOF
#!/bin/sh
[ -f "$TMP/mw/raced" ] && exit 0; touch "$TMP/mw/raced"
( unset \$(env | sed -n 's/^\(GIT_[A-Z_]*\)=.*/\1/p'); cd "$TMP/mw/b" && "$M" new race-b Failure t p e ) >/dev/null 2>&1
exit 0
EOF
  chmod +x "$P/.git/hooks/pre-push"
  ok  "push race retried" "$M" new race-a Failure t p e
  rm -f "$P/.git/hooks/pre-push"
  ok  "clashing number renumbered" sh -c "'$M' list to-evaluate | grep -q '003-race-b' && '$M' list to-evaluate | grep -q '004-race-a'"
  # Same record changed by both clones: replayed, both counted, never stuck.
  git -C "$TMP/mw/b" config user.name B
  cat > "$P/.git/hooks/pre-push" <<EOF
#!/bin/sh
[ -f "$TMP/mw/raced2" ] && exit 0; touch "$TMP/mw/raced2"
( unset \$(env | sed -n 's/^\(GIT_[A-Z_]*\)=.*/\1/p'); cd "$TMP/mw/b" && "$M" hit 003 ) >/dev/null 2>&1
exit 0
EOF
  chmod +x "$P/.git/hooks/pre-push"
  ok  "concurrent hits on the same record replayed" "$M" hit 003
  rm -f "$P/.git/hooks/pre-push"
  ok  "both concurrent hits counted" sh -c "'$M' list ready | grep -q '003-race-b'"
  cat > "$P/.git/hooks/pre-push" <<EOF
#!/bin/sh
[ -f "$TMP/mw/raced3" ] && exit 0; touch "$TMP/mw/raced3"
( unset \$(env | sed -n 's/^\(GIT_[A-Z_]*\)=.*/\1/p'); cd "$TMP/mw/b" && "$M" hit 004 ) >/dev/null 2>&1
exit 0
EOF
  chmod +x "$P/.git/hooks/pre-push"
  ok  "close while another clone hits: replayed" "$M" close 004 rejected "dropped (test)"
  rm -f "$P/.git/hooks/pre-push"
  ok  "next calls not blocked after a conflict" "$M" list all
  # An unpushed local commit that conflicts with main (e.g. left by an offline call) is dropped.
  ( cd "$P/.git/ai-kit-agents" && f="$(ls docs/skill-backlog/*/003-*.md)" && echo local >> "$f" && git commit -qam "local only" )
  ( cd "$TMP/mw/b" && "$M" sync >/dev/null 2>&1; f="$(ls .git/ai-kit-agents/docs/skill-backlog/*/003-*.md)"; echo remote >> "$f"
    git -C .git/ai-kit-agents commit -qam "remote change" && git -C .git/ai-kit-agents push -q origin HEAD:main 2>/dev/null )
  ok  "conflicting unpushed commit dropped instead of blocking" sh -c "'$M' list ready --fetch && '$M' list all"
  ok  "main kept the other clone's change" sh -c "git -C '$P.git' show main:\$(git -C '$P.git' ls-tree -r --name-only main | grep 003-) | grep -q remote"
  ok  "dropped local commit kept under refs/ai-kit/dropped/" sh -c "git for-each-ref --format='%(refname)' refs/ai-kit/dropped/ | head -n1 | xargs git log -1 --format=%s | grep -qx 'local only'"
  printf '#!/bin/sh\nexit 1\n' > "$P.git/hooks/pre-receive"; chmod +x "$P.git/hooks/pre-receive"
  ko  "protected main reported" "$M" hit 003
  rm -f "$P.git/hooks/pre-receive"
  ok  "pending commit pushed by sync" "$M" sync
  ok  "hidden worktree recreated if deleted" sh -c "rm -rf '$P/.git/ai-kit-agents' && '$M' list all"
  cd "$TMP" || return
  new_project "$TMP/mw/solo" none; cd "$TMP/mw/solo" || return
  git switch -q -c feat/y
  ok  "no remote: record on local main" sh -c "'$M' new solo Loop t p e && git cat-file -e main:docs/skill-backlog/to-evaluate/001-solo.md"
  cd "$TMP" || return
}
t_claim() {
  local M="$TPL/main-write.sh" P="$TMP/cl/a"
  new_project "$P" remote
  git clone -q "$P.git" "$TMP/cl/b" 2>/dev/null; git -C "$TMP/cl/b" config user.name Bob
  git -C "$P" config user.name Alice
  cat > "$TMP/cl/b/.git/hooks/pre-push" <<EOF
#!/bin/sh
[ -f "$TMP/cl/raced" ] && exit 0; touch "$TMP/cl/raced"
( unset \$(env | sed -n 's/^\(GIT_[A-Z_]*\)=.*/\1/p'); cd "$P" && "$M" claim 01-01 ) >/dev/null 2>&1
exit 0
EOF
  chmod +x "$TMP/cl/b/.git/hooks/pre-push"
  cd "$TMP/cl/b" || return
  ko  "claim race: the second claimer is refused" "$M" claim 01-01-login
  rm -f .git/hooks/pre-push
  ok  "claim race: the first claimer holds it" sh -c "'$M' tickets | grep -qx '01-01-login: Alice'"
  ok  "claim a free ticket" "$M" claim 01-02
  ok  "claim again your own ticket" "$M" claim 01-02
  ok  "tickets --own" test "$("$M" tickets --own)" = "01-02-logout: Bob"
  cd "$P" || return
  ko  "release someone else's ticket refused" "$M" release 01-02
  ok  "release your own ticket" "$M" release 01-01
  ok  "released ticket is free" sh -c "'$M' tickets | grep -qx '01-01-login: -'"
  ko  "unknown ticket refused" "$M" claim 99
  ko  "wildcard in a ticket name refused" "$M" claim "01-*"
  "$M" claim 01-01-login >/dev/null 2>&1
  ko  "a path is refused (name only)" "$M" release docs/tickets/01-01-login.md
  ko  "a .md name is refused (name only)" "$M" release 01-01-login.md
  ok  "the name alone works" "$M" release 01-01-login
  cd "$TMP" || return
}

# ---------------------------------------------------------------- pre-commit
t_precommit() {
  local P="$TMP/pc/p" S
  mkdir -p "$TMP/pc"; new_project "$P" none; cd "$P" || return
  S=.claude/skills/learn-skill/scripts; mkdir -p "$S" .githooks
  cp "$TPL/check-skill.sh" "$TPL/pre-commit-check.sh" "$S/"
  skill .claude/skills learn-skill --- "name: learn-skill" "description: Learns. Use only when asked." --- "# x"
  mkdir -p .agents/skills; ln -s ../../.claude/skills/learn-skill .agents/skills/learn-skill
  "$S/check-skill.sh" validate .claude/skills learn-skill --agents .agents/skills >/dev/null
  cp "$TPL/pre-commit.tpl.sh" .githooks/pre-commit; chmod +x .githooks/pre-commit; git config core.hooksPath .githooks
  ok  "normal commit passes" sh -c "git add -A && git commit -qm setup"
  echo r > docs/skill-backlog/to-evaluate/009-hand.md; git add -A
  ko  "hand-made record blocked" git commit -qm rec
  git restore --staged docs/skill-backlog; rm docs/skill-backlog/to-evaluate/009-hand.md
  skill .claude/skills bad --- "name: bad" "description:" --- "# x"
  ln -s ../../.claude/skills/bad .agents/skills/bad; git add -A
  ko  "non-conformant skill blocked" git commit -qm bad
  rm -rf .claude/skills/bad .agents/skills/bad; git add -A
  printf '#!/bin/sh\necho other-tool >> "%s/pc/ran"\n.claude/skills/learn-skill/scripts/pre-commit-check.sh\n' "$TMP" > .githooks/pre-commit
  echo r > docs/skill-backlog/to-evaluate/010-hand.md; git add -A
  ko  "Husky-style hook calling the check blocks the record" git commit -qm rec2
  ok  "Husky-style hook ran its own command" test -s "$TMP/pc/ran"
  git restore --staged docs/skill-backlog; rm -f docs/skill-backlog/to-evaluate/010-hand.md
  skill .claude/skills staged --- "name: staged" "description:" --- "# x"
  ln -s ../../.claude/skills/staged .agents/skills/staged; git add -A
  sed -i.bak 's/^description:$/description: Fixed only in the working tree./' .claude/skills/staged/SKILL.md; rm -f .claude/skills/staged/SKILL.md.bak
  ko  "checks the staged content, not the working tree" git commit -qm staged
  git add -A; sed -i.bak 's/^description: .*/description:/' .claude/skills/staged/SKILL.md; rm -f .claude/skills/staged/SKILL.md.bak
  ok  "an unstaged draft does not block a good commit" git commit -qm "staged ok"
  # If the staged skills cannot be read, the check must not pass on an empty snapshot.
  mkdir -p "$TMP/pc/bin"; real_git="$(command -v git)"
  printf '#!/bin/sh\ncase " $* " in *" checkout-index "*) exit 1 ;; esac\nexec "%s" "$@"\n' "$real_git" > "$TMP/pc/bin/git"; chmod +x "$TMP/pc/bin/git"
  skill .claude/skills broken --- "name: broken" "description:" --- "# x"; ln -s ../../.claude/skills/broken .agents/skills/broken; git add -A
  ko  "checkout-index failure blocks instead of passing" env PATH="$TMP/pc/bin:$PATH" "$S/pre-commit-check.sh"
  git rm -rq --cached .claude/skills/broken .agents/skills/broken; rm -rf .claude/skills/broken .agents/skills/broken
  cd "$TMP" || return
}

# ---------------------------------------------------------------- install.sh
t_install() {
  local K="$TMP/in/kit"
  mkdir -p "$TMP/in"; cp -R "$KIT" "$K"; rm -rf "$K/.git"
  mkdir -p "$HOME/.claude/skills" "$HOME/elsewhere/init-project"
  ln -s "$HOME/elsewhere/init-project" "$HOME/.claude/skills/init-project"
  ok  "install runs" sh -c "'$K/install.sh' </dev/null"
  ok  "init-project linked to the kit" test "$(readlink "$HOME/.claude/skills/init-project")" = "$K/skills/init-project"
  ok  "A05 foreign link backed up" sh -c "ls -d '$HOME'/.ai-kit-backup/*/claude-skills/init-project"
  ok  "templates linked" test "$(readlink "$HOME/.claude/templates")" = "$K/templates"
  ok  "uninstall runs" sh -c "'$K/install.sh' --uninstall </dev/null"
  ko  "kit link removed" test -L "$HOME/.claude/templates"
  rm -rf "$HOME/.claude" "$HOME/.agents" "$HOME/.ai-kit-backup" "$HOME/elsewhere"
}

# ---------------------------------------------------------------- session hooks
hook_cmd() { # hook_cmd <json file>: the SessionStart command
  awk -F'"command": "' '/"command": "/ { s = $2; sub(/",?[ \t]*$/, "", s); gsub(/\\"/, "\"", s); gsub(/\\\\/, "\\", s); print s; exit }' "$1"
}
t_hooks() {
  local P="$TMP/hk/p" S out
  mkdir -p "$TMP/hk"; new_project "$P" remote
  S="$P/.claude/skills/learn-skill/scripts"; mkdir -p "$S"
  cp "$TPL/check-skill.sh" "$TPL/main-write.sh" "$TPL/session-start.sh" "$S/"
  skill "$P/.claude/skills" learn-skill --- "name: learn-skill" "description: Learns. Use only when asked." --- "# x"
  cd "$P" || return
  for i in 1 2 3; do [ "$i" = 1 ] && "$S/main-write.sh" new rebuild Repetition t p e >/dev/null 2>&1 || "$S/main-write.sh" hit 001 >/dev/null 2>&1; done
  out="$(CLAUDE_PROJECT_DIR="$P" bash -c "$(hook_cmd "$TPL/settings.tpl.json")" 2>&1)"
  ok  "Claude hook lists the ready record" sh -c "printf '%s' '$out' | grep -q 'ready: 001-rebuild'"
  out="$(bash -c "$(hook_cmd "$TPL/codex-hooks.tpl.json")" 2>&1)"
  ok  "Codex hook lists the ready record" sh -c "printf '%s' '$out' | grep -q 'ready: 001-rebuild'"
  ok  "Codex hook names the Codex call" sh -c "printf '%s' '$out' | grep -qF '\$learn-skill'"
  "$S/main-write.sh" pending 001 skill rebuild 7 >/dev/null 2>&1
  out="$(CLAUDE_PROJECT_DIR="$P" bash -c "$(hook_cmd "$TPL/settings.tpl.json")" 2>&1)"
  ok  "record with an open PR not suggested" sh -c "printf '%s' '$out' | grep -q 'waiting for their PR: 001-rebuild' && ! printf '%s' '$out' | grep -q 'records ready'"
  ok  "silent hook when nothing to say" test -z "$(cd "$TMP" && CLAUDE_PROJECT_DIR="$TMP/none" bash -c "$(hook_cmd "$TPL/settings.tpl.json")" 2>&1)"
  # A local change dropped by main-write.sh must reach the agent, not be hidden by the hook.
  ( cd "$P/.git/ai-kit-agents" && echo local >> docs/skill-backlog/ready/001-rebuild.md && git commit -qam "local only" )
  git clone -q "$P.git" "$TMP/hk/b" 2>/dev/null
  ( cd "$TMP/hk/b" && f=docs/skill-backlog/ready/001-rebuild.md && echo remote >> "$f" && git commit -qam remote && git push -q origin main 2>/dev/null )
  out="$(cd "$P" && CLAUDE_PROJECT_DIR="$P" bash -c "$(hook_cmd "$TPL/settings.tpl.json")" 2>&1)"
  ok  "hook shows a dropped local change" sh -c "printf '%s' '$out' | grep -q 'dropped'"
  # A failure that stops the reminders (hidden worktree impossible to create) must be shown too.
  git init -q "$TMP/hk/q"; ( cd "$TMP/hk/q" && git commit -q --allow-empty -m i && mkdir -p .claude/skills/learn-skill && cp -R "$S" .claude/skills/learn-skill/ && : > .git/ai-kit-agents )
  out="$(cd "$TMP/hk/q" && CLAUDE_PROJECT_DIR="$TMP/hk/q" bash -c "$(hook_cmd "$TPL/settings.tpl.json")" 2>&1)"
  ok  "hook shows a main-write failure" sh -c "printf '%s' '$out' | grep -q 'cannot create'"
  ok  "hook stays silent outside a git repository" test -z "$(mkdir -p "$TMP/hk/nogit/.claude/skills/learn-skill" && cp -R "$S" "$TMP/hk/nogit/.claude/skills/learn-skill/" && cd "$TMP/hk/nogit" && GIT_CEILING_DIRECTORIES="$TMP/hk" CLAUDE_PROJECT_DIR="$TMP/hk/nogit" bash -c "$(hook_cmd "$TPL/settings.tpl.json")" 2>&1 | grep -v 'skill(s) checked\|^PASS\|^FAIL\|0 skill')"
  cd "$TMP" || return
}

# ---------------------------------------------------------------- residual risks
t_residual() {
  local M="$TPL/main-write.sh" P="$TMP/rr/a" W
  mkdir -p "$TMP/rr"; new_project "$P" remote; cd "$P" || return
  "$M" new one Loop t p e >/dev/null 2>&1; "$M" hit 001 >/dev/null 2>&1; "$M" hit 001 >/dev/null 2>&1
  "$M" pending 001 skill none-yet 1 >/dev/null 2>&1
  W="$P/.git/ai-kit-agents"
  # An unpushed commit, then a race at the next push: a replay with no new commit must keep it.
  ( cd "$W" && echo kept >> docs/skill-backlog/ready/001-one.md && git commit -qam "pending local" )
  git clone -q "$P.git" "$TMP/rr/b" 2>/dev/null
  cat > "$P/.git/hooks/pre-push" <<EOF
#!/bin/sh
[ -f "$TMP/rr/raced" ] && exit 0; touch "$TMP/rr/raced"
( unset \$(env | sed -n 's/^\(GIT_[A-Z_]*\)=.*/\1/p'); cd "$TMP/rr/b" && "$M" new other Loop t p e ) >/dev/null 2>&1
exit 0
EOF
  chmod +x "$P/.git/hooks/pre-push"
  "$M" list ready --fetch >/dev/null 2>&1
  rm -f "$P/.git/hooks/pre-push"
  ok  "replay with no new commit keeps an unpushed commit" sh -c "git -C '$P.git' log --format=%s main | grep -qx 'pending local'"
  # Numbers beyond 999.
  ( cd "$W" && printf '# 999\n\n- **Occurrences:** 1\n- **Result:** —\n' > docs/skill-backlog/to-evaluate/999-last.md && git add -A && git commit -qm n999 && git push -q origin HEAD:main 2>/dev/null )
  "$M" new big Loop t p e >/dev/null 2>&1; "$M" new bigger Loop t p e >/dev/null 2>&1
  ok  "numbers go on after 999" sh -c "'$M' list to-evaluate | grep -q '1000-big' && '$M' list to-evaluate | grep -q '1001-bigger'"
  # A lock left by a dead process.
  mkdir "$P/.git/ai-kit-agents.lock"; echo 999999 > "$P/.git/ai-kit-agents.lock/pid"
  ok  "lock of a dead process removed" "$M" list all
  mkdir "$P/.git/ai-kit-agents.lock" "$P/.git/ai-kit-agents.lock.takeover"
  echo 999999 > "$P/.git/ai-kit-agents.lock/pid"; echo 999998 > "$P/.git/ai-kit-agents.lock.takeover/pid"
  ok  "takeover marker of a dead process removed" "$M" list all
  # Several calls finding the same dead lock: only one may take it over.
  local r i
  for r in 1 2 3 4; do
    mkdir "$P/.git/ai-kit-agents.lock"; echo 999999 > "$P/.git/ai-kit-agents.lock/pid"
    for i in 1 2 3 4 5 6 7 8; do ( "$M" new "race$r-$i" Loop t p e >/dev/null 2>"$TMP/rr/lock$r-$i.err"; echo $? > "$TMP/rr/lock$r-$i.rc" ) & done; wait
  done
  ok  "dead lock taken over by one call at a time" sh -c "! grep -qv '^0\$' '$TMP'/rr/lock*.rc && ! grep -q 'Another git process' '$TMP'/rr/lock*.err"
  cd "$TMP" || return
}

# ---------------------------------------------------------------- init-files.sh
t_initfiles() {
  local P="$TMP/if/p" S=.claude/skills/learn-skill/scripts n
  mkdir -p "$TMP/if"; git init -q "$P"; cd "$P" || return
  ok  "init-files fr runs and validates" "$TPL/init-files.sh" fr
  n="$(ls "$TPL/fr/skills" | wc -l | tr -d ' ')"
  ok  "learn-skill copied even next to its scripts folder" sh -c "git init -q '$TMP/if/r' && cd '$TMP/if/r' && mkdir -p .claude/skills/learn-skill/scripts && '$TPL/init-files.sh' en >/dev/null && test -f .claude/skills/learn-skill/SKILL.md"
  ok  "every workflow skill copied and linked" test "$(ls .claude/skills | wc -l | tr -d ' ')" = "$n" -a "$(ls .agents/skills | wc -l | tr -d ' ')" = "$n"
  ok  "skills pass check with their links" .claude/skills/learn-skill/scripts/check-skill.sh check .claude/skills --agents .agents/skills
  ok  "kit scripts executable" sh -c "for f in check-skill main-write pre-commit-check sync-agents session-start; do test -x $S/\$f.sh || exit 1; done"
  ok  "templates copied in the project language" grep -q "Assigné à" .claude/templates/TICKET.tpl.md
  ok  "docs folders with .gitkeep" test -f docs/skill-backlog/rejected/.gitkeep -a -f docs/drafts/.gitkeep
  echo "# mine" >> .claude/skills/prepare-pr/SKILL.md; echo old > $S/main-write.sh
  ok  "rerun keeps an existing skill" sh -c "'$TPL/init-files.sh' fr >/dev/null; grep -q '# mine' .claude/skills/prepare-pr/SKILL.md"
  ok  "rerun updates the kit scripts" cmp -s "$TPL/main-write.sh" $S/main-write.sh
  ko  "unknown language refused" "$TPL/init-files.sh" de
  rm -f .agents/skills/prepare-pr; ln -s ../../.claude/skills/learn-skill .agents/skills/prepare-pr
  ok  "rerun fixes a Codex link to the wrong skill" sh -c "'$TPL/init-files.sh' fr >/dev/null && test \"\$(cd .agents/skills/prepare-pr && pwd -P)\" = \"\$(cd .claude/skills/prepare-pr && pwd -P)\""
  git init -q "$TMP/if/q"; cd "$TMP/if/q" || return; mkdir .claude; touch .claude/templates
  ko  "copy error reported by the exit code" "$TPL/init-files.sh" fr
  cd "$TMP" || return
}

# ---------------------------------------------------------------- sync-agents.sh
t_sync() {
  local Y="$TPL/sync-agents.sh" P="$TMP/sy/p" O="$TMP/sy/other"
  mkdir -p "$TMP/sy"; new_project "$P" remote; cd "$P" || return
  skill .claude/skills keep --- "name: keep" "description: Kept." --- "# v1"
  skill .claude/skills old --- "name: old" "description: Old." --- "# x"
  mkdir -p .claude/skills/old/scripts; echo x > .claude/skills/old/scripts/run.sh
  mkdir -p .agents/skills; ln -s ../../.claude/skills/keep .agents/skills/keep; ln -s ../../.claude/skills/old .agents/skills/old
  git add -A; git commit -qm skills; git push -q origin main 2>/dev/null
  git switch -q -c feat/t; echo code > app.txt; git add app.txt; git commit -qm "feat: code"
  git clone -q "$P.git" "$O" 2>/dev/null; cd "$O" || return
  skill .claude/skills new --- "name: new" "description: New." --- "# x"; ln -s ../../.claude/skills/new .agents/skills/new
  printf '%s\n' "---" "name: keep" "description: Kept." "---" "# v2" > .claude/skills/keep/SKILL.md
  git rm -rq .claude/skills/old .agents/skills/old; printf '# Learned rules\n\n## 001 — x\nRule.\n' > LEARNED-RULES.md
  git add -A; git commit -qm "chore(agents): skills"; git push -q origin main 2>/dev/null
  cd "$P" || return
  ok  "dry-run lists without changing" sh -c "'$Y' --dry-run | grep -q 'added skill: new' && test -z \"\$(git status --short)\" && test ! -e .claude/skills/new"
  echo staged > other.txt; git add other.txt
  ok  "sync runs" "$Y"
  ok  "skill added, with its Codex link" test -f .claude/skills/new/SKILL.md -a -L .agents/skills/new
  ok  "skill updated" grep -q "# v2" .claude/skills/keep/SKILL.md
  ok  "skill removed, with its Codex link" test ! -e .claude/skills/old -a ! -L .agents/skills/old
  ok  "LEARNED-RULES.md brought" test -f LEARNED-RULES.md
  ok  "commit apart with the sync subject" test "$(git log -1 --format=%s)" = "chore(agents): sync skills and rules from main"
  ok  "other staged file left out of the commit" sh -c "git diff --cached --name-only | grep -qx other.txt"
  git commit -qm "feat: other"
  ok  "no difference with main on synced paths" test -z "$(git diff origin/main -- .claude/skills .agents/skills LEARNED-RULES.md)"
  ok  "second run: already up to date" sh -c "'$Y' | grep -q 'already up to date'"
  cd "$O" || return; printf '%s\n' "---" "name: keep" "description: Kept." "---" "# v3" > .claude/skills/keep/SKILL.md
  git commit -qam "chore(agents): keep v3"; git push -q origin main 2>/dev/null; cd "$P" || return
  ok  "later sync after an earlier sync" sh -c "'$Y' && grep -q '# v3' .claude/skills/keep/SKILL.md"
  ok  "merge into main without conflict" sh -c "git switch -q main && git pull -q --ff-only && git merge -q --no-edit feat/t && git switch -q feat/t"
  echo "# mine" >> .claude/skills/keep/SKILL.md
  ko  "uncommitted skill change refused" "$Y"
  git commit -qam "feat: touch skill"
  ko  "branch that changed a skill itself refused" "$Y"
  git switch -q main
  ko  "on main: refused (use git pull)" "$Y"
  cd "$TMP" || return
}

run_group check-skill t_check
run_group main-write t_records
run_group claim t_claim
run_group pre-commit t_precommit
run_group install t_install
run_group hooks t_hooks
run_group sync t_sync
run_group residual t_residual
run_group init-files t_initfiles

echo "$pass passed, $fail failed"
[ "$fail" -eq 0 ]
