#!/usr/bin/env bash
# ai-kit pre-commit check: blocks the commit if it stages skill-backlog records or if a project
# skill is not conformant. Copied by init-project to .claude/skills/learn-skill/scripts/ and called
# by the project's pre-commit hook, whatever the tool: .githooks/pre-commit, .husky/pre-commit,
# lefthook, pre-commit... Uses the files copied into the project: works on any clone without the kit.
set -uo pipefail

root="$(git rev-parse --show-toplevel)"
check="$root/.claude/skills/learn-skill/scripts/check-skill.sh"

# Skill-backlog records live on the main branch only and are written by main-write.sh
# (.claude/skills/learn-skill/scripts/main-write.sh), never in a ticket commit. Merge commits are skipped.
if [ ! -f "$(git -C "$root" rev-parse --absolute-git-dir)/MERGE_HEAD" ]; then
  staged="$(git -C "$root" diff --cached --name-only -- docs/skill-backlog/ | grep -v '/\.gitkeep$')"
  if [ -n "$staged" ]; then
    echo "ai-kit: commit blocked, skill-backlog records are managed by main-write.sh, not committed by hand:" >&2
    echo "$staged" | sed 's/^/  /' >&2
    echo "ai-kit: unstage them (git restore --staged docs/skill-backlog/) and use main-write.sh." >&2
    exit 1
  fi
fi

if [ ! -x "$check" ]; then
  echo "ai-kit: $check not found, project skills not checked." >&2
  exit 0
fi

# Check what is being committed (the index), not the working tree: a fix left unstaged
# must not let a broken skill through, and an unstaged draft must not block a good commit.
[ -n "$(git -C "$root" ls-files -- .claude/skills)" ] || exit 0
snap="$(mktemp -d)" || { echo "ai-kit: no temporary folder, project skills not checked." >&2; exit 0; }
trap 'rm -rf "$snap"' EXIT
if ! git -C "$root" ls-files -z -- .claude/skills .agents/skills | git -C "$root" checkout-index -z --stdin --prefix="$snap/" \
   || [ ! -d "$snap/.claude/skills" ]; then
  echo "ai-kit: commit blocked, the staged skills could not be read for the check (git checkout-index failed)." >&2
  exit 1
fi

if ! "$check" check "$snap/.claude/skills" --agents "$snap/.agents/skills"; then
  echo "ai-kit: commit blocked, fix the FAIL items above (checked: the staged version of the skills)." >&2
  exit 1
fi

