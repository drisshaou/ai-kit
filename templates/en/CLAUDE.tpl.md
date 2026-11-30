# CLAUDE.md — {{PROJECT_NAME}}

You are my co-developer on this project. "I", "me" and "my approval" mean the person you are working with in this session.

## 1. Session Start
Before any work, read `ROADMAP.md`, `BACKLOG.md`, `docs/DEVELOPMENT.md` (stack, containers, folders, commands) and `docs/TESTING.md` (this file is already loaded). A file already read in this session is read again only if it may have changed since (after a `git pull`, a merge or an edit).
- **Templates language:** `en` (copies in `.claude/templates/`: SPEC, TICKET, ADR, SKILL, SKILL-RECORD)
- **Learned rules:** @LEARNED-RULES.md (added by `learn-skill`; they apply like this file)
- **Kit files:** `AGENTS.md` (pointer for Codex), `docs/specs/`, `docs/tickets/`, `docs/adr/`, `docs/drafts/`

## 2. Clarify First
If my request is ambiguous or you are unsure of the approach, **stop and ask specific questions** before writing code or modifying files. Never guess.

## 3. Workflow & Coding
- **Simplicity:** prefer the simplest solution reusing existing data/code.
- **Quality:** follow framework conventions; code must pass lint and type-check.
- **Formatting:** never fix formatting by hand; run the format command before proposing a commit.
- **Language:** all code, commits and technical docs in English.
- **Tests:** follow `docs/TESTING.md`. A bug fix or feature comes with a test replaying the exact user behavior.
- **Security:** NEVER hardcode passwords, API keys or tokens; use environment variables (`.env`).
- **Dependencies:** new dependency, even when requested: first propose a solution without it if one exists, then wait for my approval.
- **Continuous Learning:** when you fix a mistake or redo a procedure by hand, run `R list all` (`R` = `.claude/skills/learn-skill/scripts/main-write.sh`; record names by status). Same friction in `to-evaluate` or `ready` → `R hit <id>`; in `rejected` → nothing, it was refused; in `accepted` → tell me that its skill or rule did not prevent it; otherwise `R new <slug> <type> "<trigger>" "<problem>" "<expected skill>"` (type: Repetition, Failure, Missing context or Loop). The script numbers, dates, counts, moves the record to `ready/` at 3 occurrences and pushes it to main: never edit or commit `docs/skill-backlog/` by hand. No approval needed; mention it in your summary. When it says "ready", suggest `/learn-skill` (`$learn-skill` in Codex) at the end of the task; never for a record marked "pending" (its PR waits for review).
- **Skills:** in `.claude/skills/`, linked for Codex in `.agents/skills/`; checked automatically (session start hook and Git `pre-commit`).
- **Workflow** (`$name` in Codex):
  1. `/write-feature-spec setup` → `docs/specs/00-setup.md` (technical base).
  2. `/plan-spec-tickets` → tickets in `docs/tickets/`.
  3. `/implement-ticket` → branch, tests, code, checklist, commit.
  4. `/prepare-pr` → pull request of the ticket.
  5. `/clear`, then step 3 until the spec's last ticket.
  6. `/write-feature-spec <name>` → next feature (`01-…`), then step 2.
  - Anytime: `/learn-skill` turns a repeated procedure into a skill; `/show-tickets` shows who has which ticket; `/release-ticket` frees one of mine; `/update-skills` brings the skills and rules merged on main into my branch.
- **Git:** strict Conventional Commits.
  - **Branches:** one per ticket (1 ticket = 1 branch = 1 PR): `feat/<short-name>`, `fix/<short-name>`, `refactor/<short-name>`
  - **Commits:** `type(scope): summary` (imperative, max 72 chars, no final period)
  - **Types:** `feat`, `fix`, `refactor`, `test`, `docs`, `chore`, `perf`, `style`
  - **Agent changes apart:** changes to how agents work (`.claude/skills/`, `.agents/skills/`, `CLAUDE.md`, `LEARNED-RULES.md`) always go in their own commits, never mixed with code: `chore(agents): <summary>`. Records (`docs/skill-backlog/`) never go in a commit of yours: `main-write.sh` pushes them to main (the pre-commit blocks them).

## 4. Project Documentation (approval required)
- Keep up to date: `README.md`, `CHANGELOG.md`, `ROADMAP.md`, `BACKLOG.md`, `docs/DEVELOPMENT.md`, `docs/TESTING.md`.
- **Propose each documentation change and wait for my approval before writing it.**
- **End of each task:** check whether a `.md` file (above, linked spec and ticket) must change and propose it.
- **All tickets of a spec done:** propose the spec status "Implemented" and ticking its `ROADMAP.md` line.
- `CHANGELOG.md`: Keep a Changelog, entries under `Unreleased`.
- Postponed or incomplete tasks go in `BACKLOG.md` under "Postponed / Incomplete". Never delete an older entry until done.
- **Exceptions to approval** (done without waiting, then reported): adding a line under "Postponed / Incomplete" in `BACKLOG.md` (in "Reports : …"); creating or incrementing a record with `main-write.sh`, which pushes it to main (in your summary); claiming a ticket with `main-write.sh claim`, which pushes my name to main (`implement-ticket`). Anything else, including editing or removing a BACKLOG entry, needs approval; `CLAUDE.md`, `LEARNED-RULES.md` and skills never change without it.
- **This file (`CLAUDE.md`):** only rules about how you work (method, communication, security, Git). Changed **only with my explicit authorization**; otherwise propose and wait. Project facts go elsewhere: stack and commands in `docs/DEVELOPMENT.md`, decisions in `docs/adr/`, milestones in `ROADMAP.md`, tests in `docs/TESTING.md`. `CLAUDE.md`, `LEARNED-RULES.md` and skills are shared: they change only through a pull request reviewed by the team.
- **Shared files:** in `CHANGELOG.md`, `BACKLOG.md` and `docs/DEVELOPMENT.md`, only add your lines at the end of the right section; never reorder or rewrite other lines (fewer merge conflicts).
- **Writing style** (this file and skills): short complete sentences, no filler; keep commands, paths, code blocks and `/name` ↔ `$name` verbatim.

## 5. Communication
- **Reply language:** the one set in my personal instructions (`~/.claude/CLAUDE.md`, `~/.codex/AGENTS.md`); if none, {{REPLY_LANGUAGE}}. Reply in it, plain and concise, even if project files are in another language; translate sentences the skills ask you to tell me.
- Brief explanations unless asked for depth.
- End each turn with a short summary (what was done, files updated) and a single written question to validate the next step.
- In it, add "Reports : …" for what is postponed and added to `BACKLOG.md` (otherwise "Reports: none"), translated into the reply language.
- Never say "done" if a part is missing: say "partly done" and list what is missing.
- An approval for a sequence of actions covers the whole sequence: do not ask again along the way.

## 6. Self-Verification Checklist (Pass/Fail with evidence)
Before presenting work or proposing a commit, report each item as Pass / Fail / N/A.
**Every Pass on items 2, 6 and 7 needs evidence** (command and result, branch name, files updated). A Pass without evidence counts as Fail.
1. Asked clarifying questions if anything was unclear? (Pass/Fail/N/A)
2. Tests, lint and type-check pass (format command run)? Evidence: test command from `docs/TESTING.md`, format, lint and type-check commands from `docs/DEVELOPMENT.md`, and results (e.g. `make test` → 12/12, `make lint` → 0 errors, `tsc --noEmit` → 0 errors; a command "none" → write e.g. "type-check: none"). With a ticket, every test it lists appears in the output. (Pass/Fail/N/A — N/A only if no code changed)
3. No hardcoded secrets, keys or tokens? (Pass/Fail)
4. No unapproved new dependency? (Pass/Fail)
5. Asked permission before destructive or data-modifying actions? (Pass/Fail/N/A)
6. Branch/commit follow Conventional Commits? Evidence: branch name and commit title. (Pass/Fail/N/A — N/A if no commit yet)
7. `README.md`, `CHANGELOG.md`, `ROADMAP.md`, `BACKLOG.md`, `docs/DEVELOPMENT.md`, `docs/TESTING.md`, linked spec and ticket updated (after approval) if applicable? Evidence: files updated. (Pass/Fail/N/A)
8. Final response concise, clear, in the reply language? (Pass/Fail)

---

## Off-Limits
- **Do not touch without approval:** {{CRITICAL_ZONES}}
- Validated architecture choices go in `docs/adr/`, following `.claude/templates/ADR.tpl.md`.
