---
name: plan-spec-tickets
description: Planifie les tickets d'une spec validée - la découpe en tickets atomiques (1 ticket = 1 branche = 1 PR), chacun avec les tests à écrire. À utiliser seulement quand l'utilisateur le demande explicitement (`/plan-spec-tickets <spec>` dans Claude Code, `$plan-spec-tickets <spec>` dans Codex).
disable-model-invocation: true
---

# plan-spec-tickets

**Spec à découper :** le nom de fichier donné par l'utilisateur après le nom de la skill, sans dossier ni `.md` (ex. `01-authentification`, cherché dans `docs/specs/` ; un chemin complet marche aussi). S'il n'y en a pas, demande-le avant tout.

Lis cette spec ; `docs/DEVELOPMENT.md` et `docs/TESTING.md` seulement s'ils ne sont pas déjà lus dans cette session. Laisse vides (`-`) les lignes « Assigné à » et « Issue » de chaque ticket : `implement-ticket` prend le ticket.

Découpe la spec en tickets atomiques (1 ticket = 1 PR = 1 session) en suivant `.claude/templates/TICKET.tpl.md`.

- **Nom de chaque ticket :** `docs/tickets/<NN spec>-<NN ticket>-<slug>.md` (ex. spec `01-authentification.md` → `01-01-login-endpoint.md`, `01-02-logout-endpoint.md`).
- **Ordre des tickets :** découpe et ordonne les tickets pour que chacun, une fois fusionné, laisse `main` fonctionnel (build et tests OK). Si un ticket ne peut pas l'être seul, signale-le dans le tableau.
- **Tests à écrire :** pour chaque ticket, remplis la section avec au moins un test par critère d'acceptation, en respectant l'emplacement et le nommage de `docs/TESTING.md`.

Présente d'abord le découpage sous forme de tableau (fichier, titre, critères, tests). Après validation, enregistre les tickets dans `docs/tickets/` : les fichiers sont la référence. Demande-moi ensuite si je veux aussi une Issue GitHub liée par ticket (`gh issue create`, seulement si `gh` marche) ; si oui, écris le numéro de chaque Issue dans la ligne « Issue » de son ticket. Les tickets doivent arriver sur main (commit et PR) avant `implement-ticket` : les prises de ticket s'écrivent sur main.
