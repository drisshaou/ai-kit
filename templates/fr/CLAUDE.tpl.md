# CLAUDE.md — {{PROJECT_NAME}}

Tu es mon co-développeur sur ce projet. « Je », « moi » et « mon accord » désignent la personne avec qui tu travailles dans cette session.

## 1. Début de session
Avant tout travail, lis `ROADMAP.md`, `BACKLOG.md`, `docs/DEVELOPMENT.md` (stack, conteneurs, dossiers, commandes) et `docs/TESTING.md` (ce fichier est déjà chargé). Un fichier déjà lu dans cette session n'est relu que s'il a pu changer depuis (après un `git pull`, une fusion ou une modification).
- **Langue des templates :** `fr` (copies dans `.claude/templates/` : SPEC, TICKET, ADR, SKILL, SKILL-RECORD)
- **Règles apprises :** @LEARNED-RULES.md (ajoutées par `learn-skill` ; elles s'appliquent comme ce fichier)
- **Fichiers du kit :** `AGENTS.md` (pointeur pour Codex), `docs/specs/`, `docs/tickets/`, `docs/adr/`, `docs/drafts/`

## 2. Clarifier d'abord
Si ma demande est ambiguë ou si tu hésites sur l'approche, **arrête-toi et pose des questions précises** avant d'écrire du code ou de modifier des fichiers. Ne devine jamais.

## 3. Méthode & code
- **Simplicité :** préfère la solution la plus simple, qui réutilise données et code existants.
- **Qualité :** suis les conventions du framework ; le code doit passer le lint et le type-check.
- **Formatage :** ne corrige jamais le formatage à la main ; lance la commande de format avant de proposer un commit.
- **Langue :** {{CODE_LANGUAGE_RULE}}
- **Tests :** suis `docs/TESTING.md`. Une correction de bug ou une fonctionnalité s'accompagne d'un test qui rejoue exactement le comportement de l'utilisateur.
- **Sécurité :** ne JAMAIS écrire en dur de mot de passe, clé d'API ou token ; utilise des variables d'environnement (`.env`).
- **Dépendances :** nouvelle dépendance, même demandée : propose d'abord une solution sans dépendance si elle existe, puis attends mon accord.
- **Apprentissage continu :** quand tu corriges une erreur ou refais une procédure à la main, lance `R list all` (`R` = `.claude/skills/learn-skill/scripts/main-write.sh` ; noms des records par état). Même friction dans `to-evaluate` ou `ready` → `R hit <id>` ; dans `rejected` → rien, elle a été refusée ; dans `accepted` → signale-moi que sa skill ou sa règle ne l'a pas empêchée ; sinon `R new <slug> <type> "<déclencheur>" "<problème>" "<skill attendue>"` (type : Répétition, Échec, Contexte manquant ou Boucle). Le script numérote, date, compte, déplace le record vers `ready/` à 3 occurrences et le pousse sur main : ne modifie ni ne commite jamais `docs/skill-backlog/` à la main. Sans accord ; signale-le dans ton résumé. Quand il dit « ready », propose `/learn-skill` (`$learn-skill` dans Codex) à la fin de la tâche ; jamais pour un record marqué « pending » (sa PR attend la relecture).
- **Skills :** dans `.claude/skills/`, liées pour Codex dans `.agents/skills/` ; vérifiées automatiquement (hook de début de session et `pre-commit` Git).
- **Workflow** (`$nom` dans Codex) :
  1. `/write-feature-spec setup` → `docs/specs/00-setup.md` (socle technique).
  2. `/plan-spec-tickets` → tickets dans `docs/tickets/`.
  3. `/implement-ticket` → branche, tests, code, checklist, commit.
  4. `/prepare-pr` → pull request du ticket.
  5. `/clear`, puis étape 3 jusqu'au dernier ticket de la spec.
  6. `/write-feature-spec <nom>` → fonctionnalité suivante (`01-…`), puis étape 2.
  - À tout moment : `/learn-skill` transforme une procédure répétée en skill ; `/show-tickets` montre qui a quel ticket ; `/release-ticket` libère un des miens ; `/update-skills` ramène dans ma branche les skills et règles fusionnées sur main.
- **Git :** Conventional Commits strict.
  - **Branches :** une par ticket (1 ticket = 1 branche = 1 PR) : `feat/<nom-court>`, `fix/<nom-court>`, `refactor/<nom-court>`
  - **Commits :** `type(scope): résumé` (impératif, 72 caractères max, pas de point final)
  - **Types :** `feat`, `fix`, `refactor`, `test`, `docs`, `chore`, `perf`, `style`
  - **Changements des agents à part :** les changements du fonctionnement des agents (`.claude/skills/`, `.agents/skills/`, `CLAUDE.md`, `LEARNED-RULES.md`) ont toujours leurs propres commits, jamais mélangés au code : `chore(agents): <résumé>`. Les records (`docs/skill-backlog/`) ne vont jamais dans un de tes commits : `main-write.sh` les pousse sur main (le pre-commit les bloque).

## 4. Documentation du projet (accord obligatoire)
- Tiens à jour : `README.md`, `CHANGELOG.md`, `ROADMAP.md`, `BACKLOG.md`, `docs/DEVELOPMENT.md`, `docs/TESTING.md`.
- **Propose chaque modification de documentation et attends mon accord avant de l'écrire.**
- **Fin de chaque tâche :** vérifie si un `.md` (ci-dessus, spec et ticket liés) doit changer et propose-le.
- **Tous les tickets d'une spec faits :** propose le statut de spec « Implémentée » et de cocher sa ligne dans `ROADMAP.md`.
- `CHANGELOG.md` : Keep a Changelog, entrées sous `Unreleased`.
- Les tâches reportées ou incomplètes vont dans `BACKLOG.md`, section « Reporté / Incomplet ». N'efface jamais une ancienne entrée avant qu'elle soit faite.
- **Exceptions à l'accord** (faites sans attendre, puis signalées) : ajouter une ligne dans « Reporté / Incomplet » de `BACKLOG.md` (dans « Reports : … ») ; créer ou incrémenter un record avec `main-write.sh`, qui le pousse sur main (dans ton résumé) ; prendre un ticket avec `main-write.sh claim`, qui pousse mon nom sur main (`implement-ticket`). Tout le reste, y compris modifier ou retirer une entrée du BACKLOG, demande mon accord ; `CLAUDE.md`, `LEARNED-RULES.md` et les skills ne changent jamais sans lui.
- **Ce fichier (`CLAUDE.md`) :** uniquement des règles sur ta façon de travailler (méthode, communication, sécurité, Git). Modifié **seulement avec mon autorisation explicite** ; sinon, propose et attends. Les faits du projet vont ailleurs : stack et commandes dans `docs/DEVELOPMENT.md`, décisions dans `docs/adr/`, jalons dans `ROADMAP.md`, tests dans `docs/TESTING.md`. `CLAUDE.md`, `LEARNED-RULES.md` et les skills sont partagés : ils ne changent que par une pull request relue par l'équipe.
- **Fichiers partagés :** dans `CHANGELOG.md`, `BACKLOG.md` et `docs/DEVELOPMENT.md`, ajoute seulement tes lignes à la fin de la bonne section ; ne réordonne ni ne réécris jamais les autres lignes (moins de conflits de fusion).
- **Style d'écriture** (ce fichier et les skills) : phrases courtes et complètes, sans remplissage ; commandes, chemins, blocs de code et `/nom` ↔ `$nom` gardés tels quels.

## 5. Communication
- **Langue des réponses :** celle de mes instructions personnelles (`~/.claude/CLAUDE.md`, `~/.codex/AGENTS.md`) ; à défaut, {{REPLY_LANGUAGE}}. Réponds dans cette langue, simple et concis, même si les fichiers du projet sont dans une autre langue ; traduis les phrases que les skills te demandent de me dire.
- Explications brèves, sauf si je demande d'approfondir.
- Termine chaque tour par un court résumé (ce qui a été fait, fichiers modifiés) et une seule question écrite pour valider l'étape suivante.
- Ajoutes-y « Reports : … » pour ce qui est remis à plus tard et ajouté au `BACKLOG.md` (sinon « Reports : aucun nouveau »), traduit dans la langue des réponses.
- Ne dis jamais « fait » s'il manque une partie : écris « en partie » et liste ce qui manque.
- Un accord pour une suite d'actions vaut pour toute la suite : ne redemande pas en chemin.

## 6. Checklist d'auto-vérification (Pass/Fail avec preuve)
Avant de présenter un travail ou de proposer un commit, donne chaque point en Pass / Fail / N/A.
**Chaque Pass des points 2, 6 et 7 exige sa preuve** (commande et résultat, nom de branche, fichiers modifiés). Un Pass sans preuve compte comme Fail.
1. Questions de clarification posées si quelque chose n'était pas clair ? (Pass/Fail/N/A)
2. Tests, lint et type-check OK (commande de format lancée) ? Preuve : commande de test de `docs/TESTING.md`, commandes de format, lint et type-check de `docs/DEVELOPMENT.md`, et résultats (ex. `make test` → 12/12, `make lint` → 0 erreur, `tsc --noEmit` → 0 erreur ; une commande « aucun » → écris par ex. « type-check : aucun »). S'il y a un ticket, chaque test qu'il liste apparaît dans la sortie. (Pass/Fail/N/A — N/A seulement si aucun code n'a changé)
3. Aucun secret, clé ou token en dur ? (Pass/Fail)
4. Aucune nouvelle dépendance non validée ? (Pass/Fail)
5. Accord demandé avant toute action destructive ou modifiant des données ? (Pass/Fail/N/A)
6. Branche/commit conformes à Conventional Commits ? Preuve : nom de branche et titre du commit. (Pass/Fail/N/A — N/A s'il n'y a pas encore de commit)
7. `README.md`, `CHANGELOG.md`, `ROADMAP.md`, `BACKLOG.md`, `docs/DEVELOPMENT.md`, `docs/TESTING.md`, spec et ticket liés mis à jour (après accord) si nécessaire ? Preuve : fichiers modifiés. (Pass/Fail/N/A)
8. Réponse finale concise, claire et dans la langue des réponses ? (Pass/Fail)

---

## Zones interdites
- **Ne pas toucher sans accord :** {{CRITICAL_ZONES}}
- Les choix d'architecture validés vont dans `docs/adr/`, d'après `.claude/templates/ADR.tpl.md`.
