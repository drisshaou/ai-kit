#!/usr/bin/env bash
# ai-kit session-start.sh: what the agent must know when a session starts, printed only when
# there is something to say (nothing printed = no token spent). Called by both session hooks:
# .claude/settings.json (Claude Code) and .codex/hooks.json (Codex).
#
# Usage: session-start.sh claude|codex <project-root>
# Prints: skills new or changed since their validation, the CLAUDE.md + LEARNED-RULES.md budget,
# skill-backlog records ready for learn-skill (and those whose PR is waiting for review).
# Never fails: a hook must not block a session.
# Installed by init-project in .claude/skills/learn-skill/scripts/session-start.sh.

agent="${1:-claude}"; root="${2:-$(git rev-parse --show-toplevel 2>/dev/null || pwd)}"
dir="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
call="/learn-skill"; [ "$agent" = codex ] && call="\$learn-skill"

"$dir/check-skill.sh" check "$root/.claude/skills" --changed --agents "$root/.agents/skills" 2>/dev/null
"$dir/check-skill.sh" budget "$root/CLAUDE.md" 150 "$root/LEARNED-RULES.md" 2>/dev/null

if [ -x "$dir/main-write.sh" ]; then
  err="$(mktemp 2>/dev/null || echo "/tmp/ai-kit-session.$$")"
  list="$(cd "$root" && "$dir/main-write.sh" list ready --fetch 2>"$err")"
  # Only the expected cases stay quiet (no git repository yet, main branch not pushed yet);
  # anything else (changes dropped or not pushed, lock busy, hidden worktree broken) must reach the agent.
  grep -vE 'not inside a git repository|push the main branch first|main branch not found' "$err" 2>/dev/null \
    | sed '/accepted, its PR/!s/^ai-kit main-write:/ai-kit: WARNING/; s/^ai-kit main-write:/ai-kit:/'
  rm -f "$err"
  ready="$(printf '%s' "$list" | tr ',' '\n' | sed 's/^ *//' | grep -v ' pending)$' | paste -sd, - | sed 's/,/, /g')"
  waiting="$(printf '%s' "$list" | tr ',' '\n' | sed 's/^ *//' | grep ' pending)$' | paste -sd, - | sed 's/,/, /g')"
  [ -n "$ready" ] && echo "ai-kit: skill records ready: $ready -> suggest $call at the end of the task"
  [ -n "$waiting" ] && echo "ai-kit: skill records waiting for their PR: $waiting (do not suggest $call for them)"
fi
exit 0
