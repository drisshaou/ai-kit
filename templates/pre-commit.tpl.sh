#!/usr/bin/env bash
# ai-kit pre-commit: blocks the commit if it stages skill-backlog records or if a project skill is not conformant.
# Installed by init-project in .githooks/pre-commit (git config core.hooksPath .githooks).
# Uses the checker copied into the project, so it works on any clone without the kit installed.
set -uo pipefail

root="$(git rev-parse --show-toplevel)"
check="$root/.claude/skills/learn-skill/scripts/check-skill.sh"

# Skill-backlog records live on the main branch only and are written by record.sh
# (.claude/skills/learn-skill/scripts/record.sh), never in a ticket commit. Merge commits are skipped.
if [ ! -f "$(git -C "$root" rev-parse --absolute-git-dir)/MERGE_HEAD" ]; then
  staged="$(git -C "$root" diff --cached --name-only -- docs/skill-backlog/ | grep -v '/\.gitkeep$')"
  if [ -n "$staged" ]; then
    echo "ai-kit: commit blocked, skill-backlog records are managed by record.sh, not committed by hand:" >&2
    echo "$staged" | sed 's/^/  /' >&2
    echo "ai-kit: unstage them (git restore --staged docs/skill-backlog/) and use record.sh." >&2
    exit 1
  fi
fi

if [ ! -x "$check" ]; then
  echo "ai-kit: $check not found, project skills not checked." >&2
  exit 0
fi

[ -d "$root/.claude/skills" ] || exit 0

if ! "$check" check "$root/.claude/skills" --agents "$root/.agents/skills"; then
  echo "ai-kit: commit blocked, fix the FAIL items above." >&2
  exit 1
fi

