# AI Kit v3 — Claude Code & OpenAI Codex workflow

**English** · [Français](README.fr.md)

Reusable kit to bootstrap new projects, restructure existing repositories and frame the work with **Claude Code** and **OpenAI Codex**, with the same skills for both, **in English or French**.

For a diagram overview, the glossary and how templates and skills work: see [GUIDE.md](GUIDE.md).

![Structure and workflow of a project](docs/assets/workflow-en.png)

## 1. Installation

Put this folder wherever you like (e.g. `~/ai-kit/`, ideally versioned in your personal Git repository), then run:

```bash
cd ~/ai-kit && ./install.sh
```

The script can be run from any folder. Do not move the kit after installing it (otherwise, run `install.sh` again).

### What `install.sh` does
- Links `templates/` into `~/.claude/templates`. Only the `init-project` skill is global: the workflow skills are copied into each project, in its language.
- Adds **one link per global skill of the kit** in `~/.claude/skills/` (Claude) and `~/.agents/skills/` (Codex), and removes dead links to the kit (deleted or renamed skill). These two folders stay yours: your own skills, and those Claude syncs from claude.ai, are never moved.
- Before creating a link, moves any existing folder or file at the same place into `~/.ai-kit-backup/<date>/`, outside the skill folders (a backup left in `~/.claude/skills/` would be loaded as a duplicate skill).
- Makes the scripts executable (a zip can lose permissions).
- If the kit is a Git repository: enables its `pre-commit` (`core.hooksPath = .githooks`). It blocks a commit if a skill is not conformant or if `templates/en` and `templates/fr` do not hold the same files, and warns when a file exceeds its line budget. When a shell script is staged, it also runs `tests/run.sh`.

Run it again after manually adding a global skill to the kit. `learn-skill` creates the Codex link itself.

### Uninstalling
`./install.sh --uninstall` removes the links to the kit (`~/.claude/templates`, and the links to the kit's skills in `~/.claude/skills/` and `~/.agents/skills/`), offers to restore each backup from `~/.ai-kit-backup/` one by one, and disables the kit's `pre-commit`. It only removes links pointing to this kit; the kit folder and already initialized projects are left untouched.

### Known limits
- The `deny` rules of `settings.json` (Claude) and the `forbidden` rules of `.codex/rules/default.rules` (Codex) are a guardrail, not security: a command phrased differently can get through (e.g. `git push origin main --force`, option at the end).
- The two lists of forbidden commands are separate: **any ban added on one side must be added on the other**.
- **`.env`**: on the Claude side, reading and editing are blocked by `settings.json` (`.env`, `.env.local`, `.env.development`, `.env.production`, `.env.test`, at the project root and in every subfolder; `.env.example` stays accessible). These rules also apply to the commands Claude recognizes (`cat`, `head`, `tail`…). On the Codex side, the rules block `cat`, `head`, `tail`, `less`, `more` and `bat` on these files at the root (`.env` or `./.env`), but neither those in subfolders nor its native file reading: the ban is therefore also written in `AGENTS.md`. A refusal shows in the session, and the agent must report it to you.
- **Containers**: `init-project` detects `Dockerfile`, Compose files and `.devcontainer/`, and always asks whether the project uses containers and where tests and lint run. Commands are then written as they are really run (e.g. `docker compose exec api npm test`). Both agents are forbidden `docker system prune`, `docker volume rm`/`prune` and `docker compose down -v`/`--volumes`, which delete data; an option placed before `-v` still gets through.
- **Line budgets** (warning, never blocking): `CLAUDE.tpl.md` ≤ 100 and `AGENTS.tpl.md` ≤ 45 (checked at commit time in the kit), each `SKILL.md` ≤ 80, and a project's `CLAUDE.md` + `LEARNED-RULES.md` ≤ 150 together (checked at the start of each session; nothing shows when within the limit).
- **Copied skills and templates**: an improvement of the kit does not reach already initialized projects by itself. Running `~/.claude/templates/init-files.sh <lang>` again in a project replaces the kit scripts and adds the new skills and templates; skills and templates already in the project are kept, so their improvements must be copied by hand.
- Codex rules are experimental and only apply to commands run outside the sandbox, in a trusted project. To test a command: `codex execpolicy check --pretty --rules .codex/rules/default.rules -- rm -rf build`.
- Codex asks to approve a project's hooks once (`/hooks` in Codex). A reported bug prevents `SessionStart` hooks from running in the Codex Desktop app; the CLI is not affected.
- `disable-model-invocation` is a Claude Code setting. On the Codex side, each skill's description ("use only when the user explicitly asks") is what prevents automatic triggering.
- Claude Code VS Code extension: a reported bug can keep **project** skills (`.claude/skills/`) out of the `/` list. This affects the workflow skills, which are copied into the project. If it happens, run `claude` in the integrated terminal.

---

### Working as a team
Everything the project needs is in the repository: a teammate who clones it does not need the kit (only a global `learn-skill` does). After a clone, follow the "After cloning" section of `docs/DEVELOPMENT.md` (Git hook, Codex hook, personal reply language). The project language is shared and fixed; the reply language is personal, set in `~/.claude/CLAUDE.md` and `~/.codex/AGENTS.md`, never committed. `CLAUDE.md`, `LEARNED-RULES.md` and skills change only through a reviewed pull request; a ticket is claimed on `main` before its branch is created, and `implement-ticket` stops if it is already taken (see section 7).

## 2. Structure

```text
ai-kit/
├── README.md · README.fr.md     # usage (en / fr)
├── GUIDE.md · GUIDE.fr.md       # overview and glossary (en / fr)
├── docs/assets/                 # workflow images of the README (stay in the kit)
├── install.sh
├── .githooks/pre-commit         # checks skills, en/fr symmetry and budgets; runs the tests when a script changes
├── tests/run.sh                 # tests of the kit scripts, on throwaway repositories
├── skills/                      # global skills (Claude + Codex)
│   └── init-project/            # the kit's only global skill, bilingual
└── templates/
    ├── check-skill.sh           # deterministic skill checks (copied into each project)
    ├── main-write.sh            # records and ticket claims, pushed to main (copied into each project)
    ├── sync-agents.sh           # brings main's skills and rules into a branch (copied into each project)
    ├── session-start.sh         # what both session hooks print (copied into each project)
    ├── init-files.sh            # copies the kit files into a project (run by init-project)
    ├── settings.tpl.json        # .claude/settings.json (permissions + SessionStart hook)
    ├── codex-hooks.tpl.json     # .codex/hooks.json (SessionStart hook)
    ├── codex-rules.tpl.rules    # .codex/rules/default.rules (forbidden commands)
    ├── pre-commit.tpl.sh        # the project's .githooks/pre-commit (calls pre-commit-check.sh)
    ├── pre-commit-check.sh      # the kit checks before a commit, called by any hook tool
    ├── en/                      # CLAUDE, LEARNED-RULES, AGENTS, ROADMAP, BACKLOG, CHANGELOG, DEVELOPMENT, TESTING, SPEC, TICKET, ADR, SKILL, SKILL-RECORD
    │   └── skills/              # the 8 workflow skills
    └── fr/                      # same files, in French
        └── skills/
```

---

## 3. Calling a skill

| Claude Code | Codex | What it does | Available |
|-------------|-------|--------------|-----------|
| `/init-project` | `$init-project` | Prepares the project (questions, then files and skills) | everywhere (global) |
| `/write-feature-spec`<br>`/write-feature-spec authentication` | `$write-feature-spec`<br>`$write-feature-spec authentication` | Without argument: asks for the feature name<br>With: writes the spec `docs/specs/NN-authentication.md` | in an initialized project |
| `/plan-spec-tickets`<br>`/plan-spec-tickets 01-authentication` | `$plan-spec-tickets`<br>`$plan-spec-tickets 01-authentication` | Without: asks which spec<br>With: splits `docs/specs/01-authentication.md` into tickets in `docs/tickets/` | in an initialized project |
| `/implement-ticket`<br>`/implement-ticket 01-01-login-endpoint` | `$implement-ticket`<br>`$implement-ticket 01-01-login-endpoint` | Without: asks which ticket<br>With: implements `docs/tickets/01-01-login-endpoint.md` (claim, branch, tests, code, checks, commit) | in an initialized project |
| `/prepare-pr` | `$prepare-pr` | Audits the branch and writes the PR description | in an initialized project |
| `/learn-skill`<br>`/learn-skill 007-docker-rebuild` | `$learn-skill`<br>`$learn-skill 007-docker-rebuild` | Without: proposes the ready records, or analyzes the session<br>With: starts from this record; turns a repeated procedure into a skill or a rule | in an initialized project |
| `/show-tickets`<br>`/show-tickets --own` | `$show-tickets`<br>`$show-tickets --own` | Without: every ticket and who claimed it, from the up-to-date main<br>With: only yours | in an initialized project |
| `/release-ticket`<br>`/release-ticket 01-02-logout` | `$release-ticket`<br>`$release-ticket 01-02-logout` | Without: lists your tickets and asks which one to release<br>With: releases `01-02-logout` (its branch is left untouched) | in an initialized project |
| `/update-skills` | `$update-skills` | Brings the skills and `LEARNED-RULES.md` merged on main into your branch, without the rest of main | in an initialized project |

An argument is the file name without its folder and `.md`: each skill knows where to look (`docs/specs/`, `docs/tickets/`, `docs/skill-backlog/`).

`/clear` is not a kit skill but an agent command that empties the context. The workflow asks for it after each PR and after `/update-skills`. At each `/clear`, the session hook runs again and reports the records ready for `/learn-skill`.

Names follow the **verb + object** rule and read in order: a feature gets a spec, the spec gets tickets, each ticket is implemented, then its PR is prepared.

Typing `/` (Claude Code) or `$` (Codex) shows the list with descriptions, without using tokens.

---

## 4. Project lifecycle

### Starting or converting a project
In the project folder (empty or existing), run `claude` or `codex`, then `init-project`.
The agent first asks for the **project language** (`fr` / `en`): every project file, skills included, is created in that language. It then asks for the **reply language** (same by default): the language of replies and reports. It is personal: it goes in `~/.claude/CLAUDE.md` and `~/.codex/AGENTS.md` (proposed once per machine, never committed); `CLAUDE.md` only holds the default for people who set none. The question is skipped when one of these two files already has a `Reply in …` line. It analyzes the repository (existing tests and Git hooks included), asks its questions in blocks of 3-4 (goal, target users, out of scope, dev / lint / build commands, tests), then generates:
- `CLAUDE.md` (rules about how the agent works only, < 150 lines) and `LEARNED-RULES.md` (rules learned later with `learn-skill`, loaded by `CLAUDE.md`), `docs/DEVELOPMENT.md` (stack, containers, folders, dev/format/lint/type-check/build commands) and `AGENTS.md` (for Codex: pointer to `CLAUDE.md` and `LEARNED-RULES.md`, ban on reading `.env` and duty to report a refused command)
- `ROADMAP.md`, `BACKLOG.md`, `CHANGELOG.md`
- `docs/TESTING.md` (tool, location, naming, test commands, evidence format). Its status is "Existing", "Set up on …" or "Not installed": in the last case, `implement-ticket` stops and first proposes the ticket that sets up the tool.
- **The 8 workflow skills** in `.claude/skills/` (in the chosen language), their Codex links in `.agents/skills/`, the `check-skill.sh`, `main-write.sh`, `pre-commit-check.sh`, `sync-agents.sh` and `session-start.sh` scripts, and the templates they use later (SPEC, TICKET, ADR, SKILL, SKILL-RECORD) in `.claude/templates/`, so a clone works without the kit; they are validated right after the copy
- `.claude/settings.json` and `.codex/hooks.json` (session hooks through `session-start.sh`: skill check, line budget, ready records; permissions on the Claude side)
- `.codex/rules/default.rules` (forbidden commands on the Codex side)
- `.githooks/pre-commit` if no Git hook existed; otherwise, after your approval, one line calling `pre-commit-check.sh` in the existing hook (Husky, lefthook, pre-commit…)
- `docs/specs/`, `docs/adr/`, `docs/tickets/`, `docs/drafts/`, `docs/skill-backlog/` (`to-evaluate/`, `ready/`, `accepted/`, `rejected/`)
- `.claude/settings.local.json` added to `.gitignore` (your personal permissions are never committed)

No existing file is overwritten (except the kit scripts in `.claude/skills/learn-skill/scripts/`, which `init-files.sh` replaces when run again), and no test tool is installed without your approval. Format, lint and type-check are three separate commands; a missing tool gets `none` (or `aucun`), and the checklist accepts it as evidence. The agent never fixes formatting by hand: it runs the format command, which costs almost no tokens.

### Day-to-day
1. **Drafts (optional):** raw notes in `docs/drafts/`.
2. **Specify a feature:** `write-feature-spec authentication` → `docs/specs/01-authentication.md`. The technical base (repo, DB, CI, `.env.example`) is always `docs/specs/00-setup.md` (`write-feature-spec setup`); other features are numbered from `01`.
3. **Split into tickets:** `plan-spec-tickets` → `docs/tickets/01-01-login-endpoint.md`, … (spec number, then ticket number). Each ticket lists its tests to write and must leave `main` working. The files are the reference; on request, a linked GitHub Issue is created per ticket (its number goes in the ticket's Issue line). The tickets must reach `main` before `implement-ticket`, because claims are written there.
4. **Run a ticket:** `implement-ticket 01-01-login-endpoint`. The agent claims the ticket on `main` (stops if someone else has it), creates the branch from the up-to-date `main`, writes the tests then the code, runs tests and lint, gives the checklist with evidence and proposes the commit (after your approval). At the end of the ticket, it writes all progress to disk and points to `prepare-pr` (in the same session or after `/clear`); `prepare-pr` then reminds you to run `/clear` before the next ticket: each ticket starts from an empty context, which avoids paying for the previous tickets' history on every message. After a spec's last ticket, it proposes to set it to "Implemented" and to tick its line in `ROADMAP.md`.
5. **Prepare the Pull Request:** `prepare-pr` (diff audit, tests, documentation, PR description). If the format command changes files, it shows them and proposes a `style: format` commit before the tests; before the description, it checks that nothing is left uncommitted or unpushed, so the PR describes the tested code.

### Key rules of `CLAUDE.md`
- Every project `.md` file is kept up to date, but each change is **proposed, then written after approval**. Three exceptions, done without waiting then reported: a postponed item under "Postponed / Incomplete" in `BACKLOG.md`, a skill-backlog record (pushed to main by `main-write.sh`), and the claim of a ticket (`main-write.sh claim` writes your name on `main` before the branch is created: a ticket taken by someone else is refused, even in a push race). `CLAUDE.md` and skills never change without approval.
- One branch per ticket (1 ticket = 1 branch = 1 PR), and each ticket leaves `main` working.
- A file already read in the session is read again only if it may have changed (after a `git pull`, a merge or an edit); skills read their own inputs and the session-start files only when not read yet.
- A new generic rule is written in `CLAUDE.md` **only with explicit authorization**.
- `CLAUDE.md` uses a **light compact style** (short complete sentences, no filler): fewer tokens per session, at a level tested so rules are still followed. `learn-skill` writes new skills and rules in this style.
- **Skill backlog:** the agent logs each friction (repeated mistake, procedure redone by hand) as a record in `docs/skill-backlog/to-evaluate/`, counting occurrences across sessions. It only judges the friction: `main-write.sh` numbers, dates and counts the record, and pushes it **directly to `main`** from a hidden worktree (`.git/ai-kit-agents`, limited to `docs/skill-backlog/` and `docs/tickets/`, also used for ticket claims), so records never go through ticket branches and never conflict; the project `pre-commit` blocks records committed by hand. At 3 occurrences the record moves to `ready/` and the agent suggests `/learn-skill`, which starts from it, works on its own `chore/agents-<name>` branch and opens its own PR. A short rule goes into `LEARNED-RULES.md` (under the record's number), not into `CLAUDE.md`, which keeps only the kit's rules. The record stays in `ready/`, marked pending, and moves by itself to `accepted/` once the skill or the rule is on `main`; if the PR is refused, the reminder goes on and you choose to try again or to drop it (`rejected/`). The agent checks the names of all records before logging a friction: a rejected one is not logged again, and an accepted one that comes back is reported to you. Skills, `CLAUDE.md` and `LEARNED-RULES.md` still change only through a PR; changes to how agents work get their own `chore(agents)` commits. The session-start hook (startup, resume, `/clear`) lists the records waiting in `ready/` on `main`, so none is forgotten. Limit: if `main` is protected, the push is refused and `main-write.sh` says so (the record is kept locally).
- The checklist requires **evidence** for each verifiable Pass (test command + result, branch, files changed). The test command is in `docs/TESTING.md`; the format, lint and type-check commands are in `docs/DEVELOPMENT.md`.
- End-of-turn report: what was done, the files changed, "Reports : …" (or "none" / « aucun nouveau », depending on the reply language) and a single written question. Never "done" if a part is missing ("partly done" + what is missing). An approval given for a sequence of actions covers the whole sequence.

---

## 5. Capturing mistakes (`learn-skill`)

At the end of a session, `learn-skill` proposes a rule for `LEARNED-RULES.md` or a skill, **in the project language**. Nothing is written without your authorization.

| Scope | File | Codex link |
|-------|------|------------|
| **Project (default)** | `.claude/skills/<name>/SKILL.md` | `.agents/skills/<name>` (relative link, versioned) |
| **Global (on request)** | `<kit>/skills/<name>/SKILL.md`, linked in `~/.claude/skills/<name>` | `~/.agents/skills/<name>` |

- The name must be free: not a project skill, not one of your personal skills, not a kit or workflow skill. A global skill named like a workflow skill would override it in all your projects; the kit's `pre-commit` blocks this case.
- A skill only becomes global if it cites nothing specific to the project. Otherwise, the agent stops and shows what it found.
- After the check, the agent proposes the commit: in the project, on its own `chore/agents-<name>` branch and PR (the record is then marked pending until the merge), or in the kit repository for a global one (`git -C <kit> …`), followed by a push if the kit has a remote. Each commit and push waits for your approval.
- Any mention specific to one agent gives the other's equivalent (`/name` ↔ `$name`, `.claude/skills` ↔ `.agents/skills`…).
- A skill call is always written between backticks (`` `/name` `` and `` `$name` ``): a `/name` without backticks is read as a folder path and is not checked.

---

## 6. Skill checks (`check-skill.sh`)

A script checks each skill without going through the model: frontmatter (`name` = folder name, `description`), Claude/Codex parity, Codex link, line budget. In a project, it is copied into `.claude/skills/learn-skill/scripts/`; in the kit, it lives in `templates/`.

```bash
CHECK=.claude/skills/learn-skill/scripts/check-skill.sh
$CHECK check    .claude/skills --agents .agents/skills          # all skills
$CHECK check    .claude/skills --changed --agents .agents/skills # new or modified only
$CHECK validate .claude/skills <name> --agents .agents/skills    # validates and records the fingerprint
$CHECK budget   CLAUDE.md 150 LEARNED-RULES.md                    # warns if both files exceed 150 lines together
```

- `check` and `budget` change no file; only `validate` writes the fingerprint.
- Fingerprints of validated skills are stored in `.claude/skills/.validated` for a project and in `skills/.validated` for the kit (to be versioned).
- **Session start** (Claude and Codex): both hooks call the same script, `session-start.sh`: it runs `check --changed` and `budget` on `CLAUDE.md` + `LEARNED-RULES.md`, then lists the ready records, apart from those whose PR is already open. When there is nothing to report, it prints nothing and costs no tokens. Outside a Git repository (before `git init`), the Codex hook checks the current folder. If the script is missing, the hook does nothing.
- **Commit**: the `pre-commit` blocks if a project skill is not conformant (staged version, see section 7) or if a skill-backlog record is committed by hand. Since the script is copied into the project, these checks also work on a clone where the kit is not installed.

### Kit tests (`tests/run.sh`)

`tests/run.sh` tests the kit scripts (`check-skill.sh`, `main-write.sh`, `pre-commit-check.sh`, `sync-agents.sh`, `session-start.sh`, `init-files.sh`, `install.sh`, the session hooks) in temporary folders, with a fake `HOME` and local remotes: it never touches your machine. Needs only bash and git; takes a few seconds. `tests/run.sh claim` runs only the groups whose name contains `claim`. The kit `pre-commit` runs it when a shell script is staged.

**Contributing:** every change to a kit script comes with its tests in `tests/run.sh`.

## 7. Reliability of the scripts

What the scripts guarantee when several agents, sessions or people work at once, and what they do when something goes wrong. Each point is covered by `tests/run.sh`.

- **Writing to `main` (`main-write.sh`).** Records and ticket claims are written in a hidden worktree (`.git/ai-kit-agents`) and pushed straight to `main`.
  - *Someone pushed first:* the operation is replayed on the new `main` (record number, occurrence count and claim recomputed). Two clones claiming the same ticket: the second one is refused with the owner's name.
  - *Push refused (offline, no rights, protected `main`):* the commit stays in the hidden worktree and the next call pushes it.
  - *A local commit that no longer applies* (it conflicts with what `main` received meanwhile): it is set aside instead of blocking every later call, and kept under `refs/ai-kit/dropped/` (`git log -p refs/ai-kit/dropped/<name>` shows it).
  - *Numbers* go on after 999 (1000, 1001…); a ticket name with wildcards is refused.
- **One call at a time per clone (lock).** Claude, Codex and the session hooks can run `main-write.sh` at the same moment on the same clone, in the same hidden worktree. A lock (`.git/ai-kit-agents.lock`, holding the process number) makes them take turns (up to 10 s, then `busy`). A lock left by a stopped process is taken over by one waiting call only, through a takeover marker (`.git/ai-kit-agents.lock.takeover`), itself taken over if its process stopped. A lock holds no data: nothing is lost. Between two machines, the Git push decides, not the lock.
- **Session start (`session-start.sh`).** Silent when there is nothing to say. It shows the warnings of `main-write.sh` (changes set aside or not pushed, lock busy, broken hidden worktree), except the expected cases: no Git repository yet, `main` not pushed yet.
- **Commit (`pre-commit-check.sh`).** Checks the staged version of the skills, not the working tree: a fix left unstaged does not let a broken skill through, and an unstaged draft does not block a good commit. If the staged skills cannot be read, the commit is blocked.
- **Kit files (`init-files.sh`).** A copy error sets the exit code (`init-project` stops on it); a Codex link to the wrong skill is repaired; a file that is not a link in its place is reported.
