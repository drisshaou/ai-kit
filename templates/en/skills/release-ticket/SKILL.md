---
name: release-ticket
description: Releases a ticket I claimed, so someone else can take it. Use only when the user explicitly asks for it (`/release-ticket <ticket>` in Claude Code, `$release-ticket <ticket>` in Codex).
disable-model-invocation: true
---

# release-ticket

1. Without a ticket in the request, run `.claude/skills/learn-skill/scripts/main-write.sh tickets --own` (the same script through `.agents/skills/` in Codex): it lists only my tickets. If there is none, say so and stop; otherwise ask me which one to release. A ticket is given as its file name without folder or `.md` (e.g. `01-02-logout`).
2. Run `main-write.sh release <ticket>`: it clears the Assignee line directly on main. It refuses if the ticket is not mine; then tell me who has it.
3. The ticket's branch and its work are not touched. If the branch exists (`git branch --list`, `git ls-remote --heads origin <branch>`), tell me so; I decide whether to keep, push or delete it.
4. End with the result of `main-write.sh tickets` for this ticket (`-` = free).
