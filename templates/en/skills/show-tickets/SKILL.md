---
name: show-tickets
description: Shows who has claimed which ticket, read from the up-to-date main branch; `--own` shows only mine. Use only when the user explicitly asks for it (`/show-tickets [--own]` in Claude Code, `$show-tickets [--own]` in Codex).
disable-model-invocation: true
---

# show-tickets

1. Run `.claude/skills/learn-skill/scripts/main-write.sh tickets` (the same script through `.agents/skills/` in Codex): it fetches main and prints each ticket of `docs/tickets/` with its Assignee (`-` if free). With `--own` in my request, add `--own`: only my tickets (`git config user.name`).
2. Show the result as a table (ticket, assignee), free tickets last. Add the ticket's title (its first line) if I ask for it.
3. Change nothing. To take a ticket, use `/implement-ticket` (`$implement-ticket` in Codex); to give up your own claim, `/release-ticket <ticket>` (`$release-ticket` in Codex).
