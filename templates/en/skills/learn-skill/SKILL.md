---
name: learn-skill
description: Captures a recurring mistake or a complex procedure by proposing a rule for CLAUDE.md or a new skill (project scope by default, shared between Claude Code and Codex, checked by script). Use only when the user explicitly asks for it (`/learn-skill` in Claude Code, `$learn-skill` in Codex).
disable-model-invocation: true
---

# learn-skill

Analyze the current session (the mistake, the fix or the complex procedure encountered). Topic: the one given by the user after the skill name; if there is none, infer it from the session and have me confirm it. If `docs/skill-backlog/ready/` holds records, start from the one I name (or propose them to me): its trigger, problem and expected skill are your starting point.

In this skill, `CHECK` means the verification script copied into the project:
`.claude/skills/learn-skill/scripts/check-skill.sh` (run from the repository root).
`KIT` means the kit folder: `KIT="$(dirname "$(dirname "$(readlink ~/.claude/skills/init-project)")")"`.

## Step 1: Diagnosis & choice of medium
- **Rule in `CLAUDE.md`**: short permanent rule (1-2 lines) for the whole project. It also applies to Codex, which reads `CLAUDE.md` through `AGENTS.md`.
- **Skill (`SKILL.md`)**: detailed procedure, precise technical pattern or specific pitfall (loaded on demand).

## Step 2: Skill scope
- **Project (default)**: `.claude/skills/<name>/SKILL.md` at the repository root, with the Codex link `.agents/skills/<name>`.
- **Global (only if I explicitly ask)**: `$KIT/skills/<name>/SKILL.md` (in the kit), with one link in `~/.claude/skills/<name>` and one in `~/.agents/skills/<name>`.

**Free name (mandatory, whatever the scope)**: `ls -d .claude/skills/<name> ~/.claude/skills/<name> ~/.agents/skills/<name> "$KIT/skills/<name>" ~/.claude/templates/*/skills/<name> 2>/dev/null` must print nothing. Otherwise the name is taken (project skill, personal skill, kit or workflow skill): propose another one.

**Before a global skill**, check that it cites nothing specific to the project: language, framework, tool, dependency, path, command or file name of the project. If it does, **do not make it global**: list the items found and propose the project scope. It only becomes global if I confirm after seeing this list.

## Step 3: Writing with Claude Code / Codex parity
Write the skill in English (project language), following `~/.claude/templates/en/SKILL.tpl.md`. The `name` must match the folder name. Writing style: short complete sentences, no filler; keep frontmatter, commands, paths and code blocks verbatim (same style for a `CLAUDE.md` rule).

Any mention specific to one of the two agents must give the other's equivalent:

| Claude Code | Codex |
|-------------|-------|
| `/<name>` | `$<name>` |
| `.claude/skills/` | `.agents/skills/` |
| `~/.claude/skills/` | `~/.agents/skills/` |
| `.claude/settings.json` (hooks) | `.codex/hooks.json` |

Citing `CLAUDE.md` is allowed: it is the rules file of both agents. An item with no equivalent is flagged in the proposal, never silently removed.

A skill call is always written between backticks: `` `/<name>` `` and `` `$<name>` ``. A `/name` without backticks is read as a folder path and is not checked.

## Step 4: Proposal and authorization (mandatory)
Show me the exact text, the chosen medium and **the full destination path**. **Write nothing until I have explicitly authorized it.**

## Step 5: Creation and check
After authorization, for a project skill or a rule, work on a dedicated branch:
- `git status` must be clean; otherwise stop and propose to finish or commit the current ticket first.
- If you start from a record, it must already be on `main` (the ticket's PR merged); otherwise tell me and wait.
- Create `chore/agents-<name>` from the up-to-date main branch.

- **Rule**: add it to `CLAUDE.md` (which must stay under 150 lines).
- **Project skill** (from the repository root):
  1. write `.claude/skills/<name>/SKILL.md`;
  2. `mkdir -p .agents/skills && ln -s ../../.claude/skills/<name> .agents/skills/<name>` (relative link, still valid after a clone);
  3. `CHECK validate .claude/skills <name> --agents .agents/skills`
- **Global skill**:
  1. write `$KIT/skills/<name>/SKILL.md`;
  2. `ln -s "$KIT/skills/<name>" ~/.claude/skills/<name> && ln -s "$KIT/skills/<name>" ~/.agents/skills/<name>`;
  3. `CHECK validate "$KIT/skills" <name> --agents ~/.agents/skills`

Give the script output as evidence. If it contains `FAIL`, fix only the reported items, show me the fix and wait for my approval before running it again.

**Closing the record** (if you started from one): fill its "Result" line and move it with `mv` from `docs/skill-backlog/ready/` to `docs/skill-backlog/done/`, in all three cases: `skill <name>` once the output is `PASS`; `rule in CLAUDE.md` once the rule is added; `dropped (<reason>)` if I refuse the proposal in step 4 (duplicate, not useful, bug already fixed).

## Step 6: Commit (and push for a global skill)
Once the output is `PASS`, propose the commit and wait for my approval (an approval for "commit then push" covers both):
- **Project skill or rule**: commit on the `chore/agents-<name>` branch, with `.claude/skills/<name>/`, the link `.agents/skills/<name>` and `.claude/skills/.validated` (or `CLAUDE.md` for a rule), plus `git add docs/skill-backlog/` for the closed record. The project `pre-commit` checks the skill again. Then propose the push and a dedicated PR (`gh pr create`, after my approval).
- **Global skill**: commit in the kit repository (`git -C "$KIT" …`), with `skills/<name>/` and `skills/.validated`. The kit `pre-commit` checks the skill again. Then, if the kit repository has a remote (`git -C "$KIT" remote`), propose the push. A closed record stays in the project repository: commit it there with `git add docs/skill-backlog/`, on a `chore/agents-<name>` branch as above.
- Commit title: `chore(agents): add skill <name>` (or `add rule …`, `drop record NNN`).
