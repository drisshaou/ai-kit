#!/usr/bin/env bash
# ai-kit init-files.sh: copies the kit files a project needs, from the project root. Called by
# init-project (step 8); run it again after a kit update to bring the new scripts and skills.
#
# Usage: ~/.claude/templates/init-files.sh en|fr
# - workflow skills of the language -> .claude/skills/ (an existing skill is kept), Codex links
#   in .agents/skills/, each new skill validated by check-skill.sh;
# - kit scripts -> .claude/skills/learn-skill/scripts/ (always replaced: they belong to the kit);
# - templates used after setup -> .claude/templates/ (an existing one is kept);
# - docs folders, with a .gitkeep in each empty one.
# Never touches CLAUDE.md, the docs written from templates or anything else.
set -uo pipefail

lang="${1:-}"
case "$lang" in en|fr) ;; *) echo "usage: init-files.sh en|fr (from the project root)" >&2; exit 2 ;; esac
KIT_TPL="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
[ -d "$KIT_TPL/$lang/skills" ] || { echo "init-files: $KIT_TPL/$lang/skills not found" >&2; exit 1; }
root="$(git rev-parse --show-toplevel 2>/dev/null || pwd)"
cd "$root" || exit 1

SCRIPTS="check-skill.sh main-write.sh pre-commit-check.sh sync-agents.sh session-start.sh"
TEMPLATES="SPEC.tpl.md TICKET.tpl.md ADR.tpl.md SKILL.tpl.md SKILL-RECORD.tpl.md"
FOLDERS="docs/specs docs/adr docs/tickets docs/drafts docs/skill-backlog/to-evaluate docs/skill-backlog/ready docs/skill-backlog/accepted docs/skill-backlog/rejected"
S=".claude/skills/learn-skill/scripts"
status=0
fail() { echo "FAIL $*" >&2; status=1; }

mkdir -p .claude/skills .agents/skills .claude/templates || fail "cannot create the .claude/ and .agents/ folders"
new_skills=""
for src in "$KIT_TPL/$lang/skills"/*/; do
  name="$(basename "$src")"
  if [ -f ".claude/skills/$name/SKILL.md" ]; then echo "kept    .claude/skills/$name (already there)"
  elif mkdir -p ".claude/skills/$name" && cp -R "$src." ".claude/skills/$name/"; then echo "copied  .claude/skills/$name"; new_skills="$new_skills $name"
  else fail "cannot copy .claude/skills/$name"; continue; fi
  link=".agents/skills/$name"
  if [ -L "$link" ] && [ "$(cd "$link" 2>/dev/null && pwd -P)" = "$(cd ".claude/skills/$name" && pwd -P)" ]; then continue; fi
  if [ -L "$link" ]; then rm -f "$link"; echo "relink  $link (it pointed elsewhere)"
  elif [ -e "$link" ]; then fail "$link exists and is not a link to .claude/skills/$name"; continue; fi
  ln -s "../../.claude/skills/$name" "$link" && echo "linked  $link" || fail "cannot link $link"
done

mkdir -p "$S" || fail "cannot create $S"
for f in $SCRIPTS; do
  if [ -f "$S/$f" ] && cmp -s "$KIT_TPL/$f" "$S/$f"; then continue; fi
  [ -f "$S/$f" ] && action="updated" || action="copied "
  { cp "$KIT_TPL/$f" "$S/$f" && chmod +x "$S/$f" && echo "$action $S/$f"; } || fail "cannot copy $S/$f"
done

for f in $TEMPLATES; do
  if [ -e ".claude/templates/$f" ]; then continue; fi
  { cp "$KIT_TPL/$lang/$f" ".claude/templates/$f" && echo "copied  .claude/templates/$f"; } || fail "cannot copy .claude/templates/$f"
done

for d in $FOLDERS; do
  mkdir -p "$d" || { fail "cannot create $d"; continue; }
  [ -n "$(ls -A "$d")" ] || { touch "$d/.gitkeep" && echo "created $d/"; } || fail "cannot create $d/.gitkeep"
done

for name in $new_skills; do
  "$S/check-skill.sh" validate .claude/skills "$name" --agents .agents/skills || status=1
done
exit $status
