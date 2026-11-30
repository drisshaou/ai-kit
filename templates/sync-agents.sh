#!/usr/bin/env bash
# ai-kit sync-agents.sh: brings the skills (.claude/skills/, .agents/skills/) and the learned rules
# (LEARNED-RULES.md) of the main branch into the current branch, without merging the rest of main.
# Added, modified and deleted files are taken as they are on main, then committed apart:
# "chore(agents): sync skills and rules from main". Identical to main, so no conflict at merge time.
#
# Usage: sync-agents.sh [--dry-run]     --dry-run: only lists what would change
# Stops without changing anything if the branch itself changed these files (other than earlier syncs)
# or has uncommitted changes in them. Needs only git.
# Installed by init-project in .claude/skills/learn-skill/scripts/sync-agents.sh.
set -uo pipefail

PATHS=".claude/skills .agents/skills LEARNED-RULES.md"
SUBJECT="chore(agents): sync skills and rules from main"

die() { echo "ai-kit sync: $*" >&2; exit 1; }

dry=0
for a in "$@"; do case "$a" in --dry-run) dry=1 ;; *) die "unknown argument $a (usage: sync-agents.sh [--dry-run])" ;; esac; done

root="$(git rev-parse --show-toplevel 2>/dev/null)" || die "not inside a git repository"
cd "$root" || exit 1

remote=""
if git remote | grep -qx origin; then remote=origin; else remote="$(git remote | head -n1)"; fi
branch="${AI_KIT_BRANCH:-}"
if [ -z "$branch" ] && [ -n "$remote" ]; then
  branch="$(git symbolic-ref -q --short "refs/remotes/$remote/HEAD" 2>/dev/null)"; branch="${branch#"$remote"/}"
fi
if [ -z "$branch" ]; then
  for b in main master; do
    if git show-ref -q --verify "refs/remotes/$remote/$b" 2>/dev/null || git show-ref -q --verify "refs/heads/$b"; then branch="$b"; break; fi
  done
fi
[ -n "$branch" ] || die "main branch not found (set AI_KIT_BRANCH)"

if [ -n "$remote" ]; then
  git fetch -q "$remote" "$branch" 2>/dev/null || echo "ai-kit sync: fetch failed, using the last known $remote/$branch" >&2
  base="refs/remotes/$remote/$branch"
else
  base="refs/heads/$branch"
fi
git rev-parse -q --verify "$base^{commit}" >/dev/null || die "$base not found"

current="$(git symbolic-ref -q --short HEAD)" || die "detached HEAD: switch to your branch first"
[ "$current" = "$branch" ] && die "you are on $branch: run git pull instead"

# shellcheck disable=SC2086
[ -z "$(git status --porcelain -- $PATHS)" ] || die "uncommitted changes in skills or LEARNED-RULES.md: commit or stash them first"

mb="$(git merge-base HEAD "$base")" || die "no common history with $base"
# shellcheck disable=SC2086
own="$(git log --format='%h %s' "$mb..HEAD" -- $PATHS | grep -vF "$SUBJECT")"
if [ -n "$own" ]; then
  echo "ai-kit sync: this branch changed skills or rules itself; nothing done:" >&2
  echo "$own" | sed 's/^/  /' >&2
  exit 1
fi

# shellcheck disable=SC2086
changes="$(git diff --no-renames --name-status HEAD "$base" -- $PATHS)"
if [ -z "$changes" ]; then echo "ai-kit sync: skills and rules already up to date with $branch"; exit 0; fi

summary() { # skills and rules touched, one line each
  echo "$changes" | awk -F'\t' '
    { st = ($1 == "A") ? "added" : ($1 == "D") ? "removed" : "updated"; p = $2
      if (p == "LEARNED-RULES.md") k = "rules: LEARNED-RULES.md"
      else { n = split(p, a, "/"); k = (n >= 3) ? "skill: " a[3] " (" a[1] "/" a[2] ")" : "file: " p }
      if (!(k in seen)) { seen[k] = st; order[++c] = k } else if (seen[k] != st) seen[k] = "updated" }
    END { for (i = 1; i <= c; i++) print "  " seen[order[i]] " " order[i] }'
}

if [ "$dry" = 1 ]; then echo "ai-kit sync: would bring from $branch:"; summary; exit 0; fi

while IFS="$(printf '\t')" read -r st path; do
  [ -n "$path" ] || continue
  case "$st" in
    D) git rm -q --cached -- "$path" && rm -rf -- "$path"
       d="$(dirname "$path")"   # folders of a removed skill left empty go too
       while case "$d" in .claude/skills/*|.agents/skills/*) true ;; *) false ;; esac; do
         rmdir "$d" 2>/dev/null || break; d="$(dirname "$d")"
       done; true ;;
    *) git checkout "$base" -- "$path" ;;
  esac || die "cannot update $path"
done <<EOF
$changes
EOF

files="$(echo "$changes" | cut -f2)"
# Only the synced files: anything else already staged stays out of this commit.
# shellcheck disable=SC2086
git commit -q -m "$SUBJECT" -- $files || die "commit failed (see the pre-commit output above); the files are staged"
echo "ai-kit sync: brought from $branch:"; summary
echo "ai-kit sync: run /clear so the agent reloads the skills and rules"
