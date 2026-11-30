---
name: update-collaborators
description: Montre qui a pris quel ticket, d'après la branche principale à jour. À utiliser seulement sur demande explicite de l'utilisateur (`/update-collaborators` dans Claude Code, `$update-collaborators` dans Codex).
disable-model-invocation: true
---

# update-collaborators

1. Lance `.claude/skills/learn-skill/scripts/main-write.sh tickets` (le même script via `.agents/skills/` dans Codex) : il récupère main et affiche chaque ticket de `docs/tickets/` avec son « Assigné à » (`-` s'il est libre).
2. Présente le résultat en tableau (ticket, assigné à), les tickets libres en dernier. Ajoute le titre du ticket (sa première ligne) si je le demande.
3. Ne modifie rien. Pour prendre un ticket, utilise `/implement-ticket` (`$implement-ticket` dans Codex) ; pour libérer ta propre prise, `main-write.sh release <ticket>` (seulement après mon accord).
