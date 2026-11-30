---
name: write-feature-spec
description: Writes the technical and functional specification of a feature after an interview, in docs/specs/. Use only when the user explicitly asks for it (`/write-feature-spec <name>` in Claude Code, `$write-feature-spec <name>` in Codex).
disable-model-invocation: true
---

# write-feature-spec

Check whether `docs/drafts/` holds relevant notes. The session-start files (`ROADMAP.md`, `BACKLOG.md`, `docs/DEVELOPMENT.md`, `docs/TESTING.md`) only if not already read in this session.

**Feature to specify:** the name given by the user after the skill name. If there is none, ask for it first.

1. **Challenge:** before writing, ask me targeted questions about edge cases, security, the data model and what is explicitly **out of scope**.
2. **File name:** `docs/specs/NN-<slug>.md`
   - **Technical base** (repo setup, dev environment including containers if `CLAUDE.md` lists any, DB, CI, `.env.example` — the "Base & Infra" line of `ROADMAP.md`): the file is always `docs/specs/00-setup.md`.
   - **Other features:** `NN` = 2-digit number = highest existing number in `docs/specs/` + 1, starting at `01` (`00` is reserved for the base).
   - `<slug>`: the feature name in kebab-case, lowercase, no accents or spaces (e.g. "OAuth Authentication" → `oauth-authentication`).
   - Tell me the chosen name before writing.
3. **Writing:** once I have answered, create the spec strictly following `.claude/templates/SPEC.tpl.md`.
4. Do not write any code. Ask me to validate the spec.
