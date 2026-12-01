---
name: implement-ticket
description: Runs an atomic ticket end to end (branch, tests, code, checks, follow-up). Use only when the user explicitly asks for it (`/implement-ticket <ticket>` in Claude Code, `$implement-ticket <ticket>` in Codex).
disable-model-invocation: true
---

# implement-ticket

**Ticket to run:** the file name given by the user after the skill name, without folder or `.md` (e.g. `01-01-login-endpoint`, looked up in `docs/tickets/`; a full path also works). If there is none, ask for it first.

Read this ticket and the section of the linked spec. The session-start files (`BACKLOG.md`, `docs/DEVELOPMENT.md`, `docs/TESTING.md`…) only if not already read in this session.

1. **Clarify first:** if anything is ambiguous, stop and ask your questions before coding. If the status in `docs/TESTING.md` is "Not installed" (and this ticket is not the one that sets it up), stop as well: first propose the ticket that sets up the test tool.
2. **Claim, then branch:** if the ticket's branch already exists on the remote (`git ls-remote --heads origin <branch>`), stop and tell me. Otherwise run `.claude/skills/learn-skill/scripts/main-write.sh claim <ticket>` (the same script through `.agents/skills/` in Codex): it writes my name (`git config user.name`) in the Assignee line directly on main, so everyone sees it at once. If it answers that the ticket is taken, or fails, stop and tell me. Then `git fetch` and create the compliant branch (`feat/...`, `fix/...`, `refactor/...`) from the up-to-date main branch (`origin/main`, or `main` without a remote), which already holds the claim. Never edit the Assignee line by hand.
3. **Tests:** write the tests listed in the ticket's "Tests to Write" section, following `docs/TESTING.md`.
4. **Implementation:** code the simplest solution that strictly meets the acceptance criteria.
5. **Checks:** run the format command, then the test command from `docs/TESTING.md` and the lint and type-check commands from `docs/DEVELOPMENT.md`; never fix formatting by hand. Keep each exact command and its result for the checklist.
6. **Follow-up:** propose the needed documentation changes (`CHANGELOG.md`, `README.md`, `BACKLOG.md`, ticket…) and wait for my approval before writing them. A postponed subtask goes to `BACKLOG.md`, "Postponed / Incomplete" section: this is the only write without prior approval (see `CLAUDE.md`), reported in "Reports : …". If this was the spec's last ticket, also propose to set the spec to "Implemented" and to tick its line in `ROADMAP.md`.
7. **Validation then commit:** give the summary and the self-verification checklist (Pass/Fail with evidence) from `CLAUDE.md` — for item 6, the evidence is the branch name and the proposed commit title (Conventional Commits). End by proposing the commit (files involved + title) and wait for my approval before making it.
8. **Wrap-up:** after the commit, check that all progress is written to disk (ticked criteria in the ticket, `BACKLOG.md`, `ROADMAP.md`, `CHANGELOG.md`, as validated): the next session will start from these files, not from the conversation. End with: "Next step: `/prepare-pr` (`$prepare-pr` in Codex), in this session or after `/clear`: it reads the diff, not the conversation." The `/clear` reminder before the next ticket is given at the end of `prepare-pr`.
