---
name: update-collaborators
description: Shows who has claimed which ticket, read from the up-to-date main branch. Use only when the user explicitly asks for it (`/update-collaborators` in Claude Code, `$update-collaborators` in Codex).
disable-model-invocation: true
---

# update-collaborators

1. Run `.claude/skills/learn-skill/scripts/main-write.sh tickets` (the same script through `.agents/skills/` in Codex): it fetches main and prints each ticket of `docs/tickets/` with its Assignee (`-` if free).
2. Show the result as a table (ticket, assignee), free tickets last. Add the ticket's title (its first line) if I ask for it.
3. Change nothing. To take a ticket, use `/implement-ticket` (`$implement-ticket` in Codex); to give up your own claim, `main-write.sh release <ticket>` (only after my approval).
