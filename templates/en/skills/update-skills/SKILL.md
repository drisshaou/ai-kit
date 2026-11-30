---
name: update-skills
description: Brings the skills and learned rules merged on main into the current branch, without merging the rest of main. Use only when the user explicitly asks for it (`/update-skills` in Claude Code, `$update-skills` in Codex).
disable-model-invocation: true
---

# update-skills

`Y` means `.claude/skills/learn-skill/scripts/sync-agents.sh` (the same script through `.agents/skills/` in Codex).

1. Run `Y --dry-run` and show me what would come from main: skills added, updated or removed, and `LEARNED-RULES.md`. If it says everything is up to date, stop there.
2. If it stops (branch on main, uncommitted changes in skills, or skills changed by this branch itself), show me its message and change nothing.
3. Once I approve, run `Y`: it takes these files as they are on main and commits them apart (`chore(agents): sync skills and rules from main`). Identical to main, they cause no conflict and no difference in the PR.
4. Show its output, then end with: "Run `/clear` so the agent reloads the skills and rules."
