---
name: write-feature-spec
description: Rédige la spécification technique et fonctionnelle d'une feature après interview, dans docs/specs/. À utiliser seulement quand l'utilisateur le demande explicitement (`/write-feature-spec <nom>` dans Claude Code, `$write-feature-spec <nom>` dans Codex).
disable-model-invocation: true
---

# write-feature-spec

Vérifie s'il existe des notes pertinentes dans `docs/drafts/`. Les fichiers du démarrage (`ROADMAP.md`, `BACKLOG.md`, `docs/DEVELOPMENT.md`, `docs/TESTING.md`) seulement s'ils ne sont pas déjà lus dans cette session.

**Feature à spécifier :** le nom donné par l'utilisateur après le nom de la skill. S'il n'y en a pas, demande-le avant tout.

1. **Challenge :** avant d'écrire, pose-moi des questions ciblées sur les cas limites (*edge cases*), la sécurité, le modèle de données et ce qui reste explicitement **hors périmètre**.
2. **Nom du fichier :** `docs/specs/NN-<slug>.md`
   - **Socle technique** (setup du dépôt, environnement de dev avec les conteneurs si `CLAUDE.md` en prévoit, DB, CI, `.env.example` — la ligne « Socle & infra » de `ROADMAP.md`) : le fichier est toujours `docs/specs/00-setup.md`.
   - **Autres features :** `NN` = numéro à 2 chiffres = plus grand numéro existant dans `docs/specs/` + 1, en commençant à `01` (le `00` est réservé au socle).
   - `<slug>` : le nom de la feature en kebab-case, minuscules, sans accents ni espaces (ex. « Authentification OAuth » → `authentification-oauth`).
   - Annonce-moi le nom choisi avant d'écrire.
3. **Rédaction :** une fois mes réponses obtenues, crée la spec en suivant strictement `.claude/templates/SPEC.tpl.md`.
4. Ne code rien. Demande ma validation sur la spec.
