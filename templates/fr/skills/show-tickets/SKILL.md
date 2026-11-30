---
name: show-tickets
description: Montre qui a pris quel ticket, d'après la branche principale à jour ; `--own` ne montre que les miens. À utiliser seulement sur demande explicite de l'utilisateur (`/show-tickets [--own]` dans Claude Code, `$show-tickets [--own]` dans Codex).
disable-model-invocation: true
---

# show-tickets

1. Lance `.claude/skills/learn-skill/scripts/main-write.sh tickets` (le même script via `.agents/skills/` dans Codex) : il récupère main et affiche chaque ticket de `docs/tickets/` avec son « Assigné à » (`-` s'il est libre). Avec `--own` dans ma demande, ajoute `--own` : seulement mes tickets (`git config user.name`).
2. Présente le résultat en tableau (ticket, assigné à), les tickets libres en dernier. Ajoute le titre du ticket (sa première ligne) si je le demande.
3. Ne modifie rien. Pour prendre un ticket, utilise `/implement-ticket` (`$implement-ticket` dans Codex) ; pour libérer ta propre prise, `/release-ticket <ticket>` (`$release-ticket` dans Codex).
