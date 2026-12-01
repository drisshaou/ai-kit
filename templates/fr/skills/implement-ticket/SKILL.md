---
name: implement-ticket
description: Exécute un ticket atomique de bout en bout (branche, tests, code, vérification, suivi). À utiliser seulement quand l'utilisateur le demande explicitement (`/implement-ticket <ticket>` dans Claude Code, `$implement-ticket <ticket>` dans Codex).
disable-model-invocation: true
---

# implement-ticket

**Ticket à exécuter :** le nom de fichier donné par l'utilisateur après le nom de la skill, sans dossier ni `.md` (ex. `01-01-login-endpoint`, cherché dans `docs/tickets/` ; un chemin complet marche aussi). S'il n'y en a pas, demande-le avant tout.

Lis ce ticket et la section de la spec liée. Les fichiers du démarrage (`BACKLOG.md`, `docs/DEVELOPMENT.md`, `docs/TESTING.md`…) seulement s'ils ne sont pas déjà lus dans cette session.

1. **Clarifier d'abord :** si un point est ambigu, arrête-toi et pose tes questions avant de coder. Si le statut de `docs/TESTING.md` est « Non installé » (et que ce ticket n'est pas celui de sa mise en place), arrête-toi aussi : propose d'abord le ticket de mise en place de l'outil de test.
2. **Prise du ticket, puis branche :** si la branche du ticket existe déjà sur le dépôt distant (`git ls-remote --heads origin <branche>`), arrête-toi et préviens-moi. Sinon, lance `.claude/skills/learn-skill/scripts/main-write.sh claim <ticket>` (le même script via `.agents/skills/` dans Codex) : il écrit mon nom (`git config user.name`) dans la ligne « Assigné à » directement sur main, pour que tout le monde le voie tout de suite. S'il répond que le ticket est pris, ou s'il échoue, arrête-toi et préviens-moi. Puis `git fetch` et crée la branche conforme (`feat/...`, `fix/...`, `refactor/...`) depuis la branche principale à jour (`origin/main`, ou `main` sans dépôt distant), qui contient déjà la prise. Ne modifie jamais la ligne « Assigné à » à la main.
3. **Tests :** écris les tests listés dans la section « Tests à écrire » du ticket, en suivant `docs/TESTING.md`.
4. **Implémentation :** code la solution la plus simple qui répond strictement aux critères d'acceptation.
5. **Vérification :** lance la commande de format, puis la commande de test de `docs/TESTING.md` et les commandes de lint et de type-check de `docs/DEVELOPMENT.md` ; ne corrige jamais le formatage à la main. Garde chaque commande exacte et son résultat pour la checklist.
6. **Suivi :** propose les modifications de documentation nécessaires (`CHANGELOG.md`, `README.md`, `BACKLOG.md`, ticket…) et attends mon accord avant de les écrire. Une sous-tâche repoussée va dans `BACKLOG.md`, section « Reporté / Incomplet » : c'est la seule écriture sans accord préalable (voir `CLAUDE.md`), signalée dans « Reports : … ». Si c'était le dernier ticket de la spec, propose aussi de passer la spec en « Implémentée » et de cocher sa ligne dans `ROADMAP.md`.
7. **Validation puis commit :** donne le résumé et la checklist d'auto-vérification (Pass/Fail avec preuve) de `CLAUDE.md` — pour le point 6, la preuve est le nom de la branche et le titre de commit proposé (Conventional Commits). Termine en proposant le commit (fichiers concernés + titre) et attends mon accord avant de le faire.
8. **Clôture :** après le commit, vérifie que tout l'avancement est écrit sur le disque (critères cochés dans le ticket, `BACKLOG.md`, `ROADMAP.md`, `CHANGELOG.md`, selon ce qui a été validé) : la session suivante repartira de ces fichiers, pas de la conversation. Termine par : « Étape suivante : `/prepare-pr` (`$prepare-pr` dans Codex), dans cette session ou après `/clear` : il relit le diff, pas la conversation. » Le rappel de `/clear` avant le ticket suivant est donné à la fin de `prepare-pr`.
