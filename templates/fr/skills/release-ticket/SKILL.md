---
name: release-ticket
description: Libère un ticket que j'ai pris, pour que quelqu'un d'autre puisse le prendre. À utiliser seulement sur demande explicite de l'utilisateur (`/release-ticket <ticket>` dans Claude Code, `$release-ticket <ticket>` dans Codex).
disable-model-invocation: true
---

# release-ticket

1. Si la demande ne cite pas de ticket, lance `.claude/skills/learn-skill/scripts/main-write.sh tickets --own` (le même script via `.agents/skills/` dans Codex) : il ne liste que mes tickets. S'il n'y en a aucun, dis-le et arrête-toi ; sinon demande-moi lequel libérer. Un ticket se donne par son nom de fichier sans dossier ni `.md` (ex. `01-02-logout`).
2. Lance `main-write.sh release <ticket>` : il vide la ligne « Assigné à » directement sur main. Il refuse si le ticket n'est pas à moi ; dis-moi alors qui l'a.
3. La branche du ticket et son travail ne sont pas touchés. Si la branche existe (`git branch --list`, `git ls-remote --heads origin <branche>`), dis-le-moi ; je décide de la garder, la pousser ou la supprimer.
4. Termine par le résultat de `main-write.sh tickets` pour ce ticket (`-` = libre).
