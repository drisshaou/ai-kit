---
name: plan-spec-tickets
description: Plans the tickets of a validated spec - splits it into atomic tickets (1 ticket = 1 branch = 1 PR), each with the tests to write. Use only when the user explicitly asks for it (`/plan-spec-tickets <spec>` in Claude Code, `$plan-spec-tickets <spec>` in Codex).
disable-model-invocation: true
---

# plan-spec-tickets

**Spec to split:** the file name given by the user after the skill name, without folder or `.md` (e.g. `01-authentication`, looked up in `docs/specs/`; a full path also works). If there is none, ask for it first.

Read this spec; `docs/DEVELOPMENT.md` and `docs/TESTING.md` only if not already read in this session. Leave each ticket's Assignee and Issue lines empty (`-`): `implement-ticket` claims the ticket.

Split the spec into atomic tickets (1 ticket = 1 PR = 1 session) following `.claude/templates/TICKET.tpl.md`.

- **Name of each ticket:** `docs/tickets/<spec NN>-<ticket NN>-<slug>.md` (e.g. spec `01-authentication.md` → `01-01-login-endpoint.md`, `01-02-logout-endpoint.md`).
- **Ticket order:** split and order the tickets so that each one, once merged, leaves `main` working (build and tests pass). If a ticket cannot do so on its own, flag it in the table.
- **Tests to Write:** for each ticket, fill this section with at least one test per acceptance criterion, following the location and naming of `docs/TESTING.md`.

First present the split as a table (file, title, criteria, tests). Once validated, save the tickets in `docs/tickets/`: the files are the reference. Then ask me whether to also create a linked GitHub Issue per ticket (`gh issue create`, only if `gh` works); if yes, write each Issue number in its ticket's Issue line. The tickets must reach main (commit and PR) before `implement-ticket`: claims are written on main.
