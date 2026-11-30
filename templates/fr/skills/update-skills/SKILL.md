---
name: update-skills
description: Ramène dans la branche en cours les skills et les règles apprises fusionnées sur main, sans fusionner le reste de main. À utiliser seulement sur demande explicite de l'utilisateur (`/update-skills` dans Claude Code, `$update-skills` dans Codex).
disable-model-invocation: true
---

# update-skills

`Y` désigne `.claude/skills/learn-skill/scripts/sync-agents.sh` (le même script via `.agents/skills/` dans Codex).

1. Lance `Y --dry-run` et montre-moi ce qui viendrait de main : skills ajoutées, mises à jour ou supprimées, et `LEARNED-RULES.md`. S'il dit que tout est à jour, arrête-toi là.
2. S'il s'arrête (branche sur main, modifications non commitées dans les skills, ou skills modifiées par cette branche elle-même), montre-moi son message et ne change rien.
3. Après mon accord, lance `Y` : il prend ces fichiers tels qu'ils sont sur main et les commite à part (`chore(agents): sync skills and rules from main`). Identiques à main, ils ne créent ni conflit ni différence dans la PR.
4. Montre sa sortie, puis termine par : « Lance `/clear` pour que l'agent recharge les skills et les règles. »
