# AI Kit v3 — Workflow Claude Code & OpenAI Codex

[English](README.md) · **Français**

Kit réutilisable pour initialiser de nouveaux projets, restructurer des dépôts existants et cadrer le travail avec **Claude Code** et **OpenAI Codex**, avec les mêmes skills pour les deux, **en français ou en anglais**.

Pour une vue d'ensemble en schéma, le dictionnaire des termes et le fonctionnement des templates et des skills : voir [GUIDE.fr.md](GUIDE.fr.md).

![Articulation et flux de travail d'un projet](docs/assets/workflow-fr.png)

## 1. Installation

Placez ce dossier où vous le souhaitez (par exemple `~/ai-kit/`, idéalement versionné dans votre dépôt Git personnel), puis lancez :

```bash
cd ~/ai-kit && ./install.sh
```

Le script peut être lancé depuis n'importe quel dossier. Ne déplacez pas le kit après l'installation (sinon, relancez `install.sh`).

### Ce que fait `install.sh`
- Lie `templates/` vers `~/.claude/templates`. Seule la skill `init-project` est globale : les skills du workflow sont copiées dans chaque projet, dans sa langue.
- Ajoute **un lien par skill globale du kit** dans `~/.claude/skills/` (Claude) et `~/.agents/skills/` (Codex), et retire les liens morts vers le kit (skill supprimée ou renommée). Ces deux dossiers restent les vôtres : vos propres skills, et celles que Claude synchronise depuis claude.ai, ne sont jamais déplacées.
- Avant de créer un lien, déplace tout dossier ou fichier existant au même endroit dans `~/.ai-kit-backup/<date>/`, hors des dossiers de skills (une sauvegarde laissée dans `~/.claude/skills/` serait chargée comme une skill en double).
- Rend les scripts exécutables (un zip peut perdre les droits).
- Si le kit est un dépôt Git : active son `pre-commit` (`core.hooksPath = .githooks`). Il bloque un commit si une skill n'est pas conforme ou si `templates/fr` et `templates/en` ne contiennent pas les mêmes fichiers, et avertit si un fichier dépasse son budget de lignes. Quand un script shell est ajouté au commit, il lance aussi `tests/run.sh`.

À relancer après l'ajout manuel d'une skill globale dans le kit. `learn-skill` crée le lien Codex lui-même.

### Désinstaller
`./install.sh --uninstall` retire les liens vers le kit (`~/.claude/templates`, et les liens vers les skills du kit dans `~/.claude/skills/` et `~/.agents/skills/`), propose de remettre chaque sauvegarde de `~/.ai-kit-backup/` une par une, et désactive le `pre-commit` du kit. Il ne supprime que des liens qui pointent vers ce kit ; le dossier du kit et les projets déjà initialisés ne sont pas touchés.

### Limites connues
- Les règles `deny` de `settings.json` (Claude) et `forbidden` de `.codex/rules/default.rules` (Codex) sont un garde-fou, pas une sécurité : une commande formulée autrement peut passer (ex. `git push origin main --force`, option à la fin).
- Les deux listes de commandes interdites sont séparées : **toute interdiction ajoutée d'un côté doit être ajoutée de l'autre**.
- **`.env`** : côté Claude, lecture et modification bloquées par `settings.json` (`.env`, `.env.local`, `.env.development`, `.env.production`, `.env.test`, à la racine du projet et dans tous ses sous-dossiers ; `.env.example` reste accessible). Ces règles s'appliquent aussi aux commandes que Claude reconnaît (`cat`, `head`, `tail`…). Côté Codex, les règles bloquent `cat`, `head`, `tail`, `less`, `more` et `bat` sur ces fichiers à la racine (`.env` ou `./.env`), mais ni ceux des sous-dossiers ni sa lecture de fichiers native : l'interdiction est donc aussi écrite dans `AGENTS.md`. Un refus s'affiche dans la session, et l'agent doit vous le signaler.
- **Conteneurs** : `init-project` repère `Dockerfile`, les fichiers Compose et `.devcontainer/`, et demande toujours si le projet utilise des conteneurs et où tournent les tests et le lint. Les commandes sont alors écrites telles qu'on les lance vraiment (ex. `docker compose exec api npm test`). Les deux agents ont l'interdiction de lancer `docker system prune`, `docker volume rm`/`prune` et `docker compose down -v`/`--volumes`, qui effacent des données ; une option placée avant `-v` passe quand même.
- **Budgets de lignes** (avertissement, sans blocage) : `CLAUDE.tpl.md` ≤ 100 et `AGENTS.tpl.md` ≤ 45 (vérifiés au commit dans le kit), chaque `SKILL.md` ≤ 80, et `CLAUDE.md` + `LEARNED-RULES.md` d'un projet ≤ 150 à eux deux (vérifié au début de chaque session ; rien ne s'affiche s'il est dans la limite).
- **Skills et templates copiés** : une amélioration du kit n'atteint pas toute seule les projets déjà initialisés. Relancer `~/.claude/templates/init-files.sh <langue>` dans un projet remplace les scripts du kit et ajoute les nouvelles skills et les nouveaux templates ; les skills et templates déjà présents sont gardés, leurs améliorations sont donc à recopier à la main.
- Les règles Codex sont expérimentales et ne s'appliquent qu'aux commandes lancées hors du bac à sable, dans un projet approuvé. Pour tester une commande : `codex execpolicy check --pretty --rules .codex/rules/default.rules -- rm -rf build`.
- Codex demande d'approuver une fois les hooks d'un projet (`/hooks` dans Codex). Un bug signalé empêche les hooks `SessionStart` de s'exécuter dans l'application Codex Desktop ; la CLI n'est pas concernée.
- `disable-model-invocation` est un réglage de Claude Code. Côté Codex, c'est la description de chaque skill (« seulement quand l'utilisateur le demande ») qui évite un déclenchement automatique.
- Extension VS Code de Claude Code : un bug signalé peut empêcher les skills **projet** (`.claude/skills/`) d'apparaître dans la liste `/`. Cela concerne les skills du workflow, qui sont copiées dans le projet. En cas de souci, lancez `claude` dans le terminal intégré.

---

### Travailler en équipe
Tout ce dont le projet a besoin est dans le dépôt : un coéquipier qui le clone n'a pas besoin du kit (seule une `learn-skill` globale l'exige). Après un clone, suivre la section « Après un clone » de `docs/DEVELOPMENT.md` (hook Git, hook Codex, langue des réponses personnelle). La langue du projet est commune et fixée ; la langue des réponses est personnelle, réglée dans `~/.claude/CLAUDE.md` et `~/.codex/AGENTS.md`, jamais commitée. `CLAUDE.md`, `LEARNED-RULES.md` et les skills ne changent que par une pull request relue ; un ticket est pris sur `main` avant la création de sa branche, et `implement-ticket` s'arrête s'il est déjà pris (voir section 7).

## 2. Structure

```text
ai-kit/
├── README.md · README.fr.md     # usage (en / fr)
├── GUIDE.md · GUIDE.fr.md       # vue d'ensemble et dictionnaire (en / fr)
├── docs/assets/                 # images du workflow du README (restent dans le kit)
├── install.sh
├── .githooks/pre-commit         # vérifie skills, symétrie fr/en et budgets ; lance les tests quand un script change
├── tests/run.sh                 # tests des scripts du kit, sur des dépôts jetables
├── skills/                      # skills globales (Claude + Codex)
│   └── init-project/            # seule skill globale du kit, bilingue
└── templates/
    ├── check-skill.sh           # vérification déterministe des skills (copiée dans chaque projet)
    ├── main-write.sh            # records et prises de ticket, poussés sur main (copié dans chaque projet)
    ├── sync-agents.sh           # ramène les skills et règles de main dans une branche (copié dans chaque projet)
    ├── session-start.sh         # ce qu'affichent les deux hooks de session (copié dans chaque projet)
    ├── init-files.sh            # copie les fichiers du kit dans un projet (lancé par init-project)
    ├── settings.tpl.json        # .claude/settings.json (permissions + hook SessionStart)
    ├── codex-hooks.tpl.json     # .codex/hooks.json (hook SessionStart)
    ├── codex-rules.tpl.rules    # .codex/rules/default.rules (commandes interdites)
    ├── pre-commit.tpl.sh        # .githooks/pre-commit du projet (appelle pre-commit-check.sh)
    ├── pre-commit-check.sh      # vérifications du kit avant un commit, appelées par n'importe quel outil de hooks
    ├── en/                      # CLAUDE, LEARNED-RULES, AGENTS, ROADMAP, BACKLOG, CHANGELOG, DEVELOPMENT, TESTING, SPEC, TICKET, ADR, SKILL, SKILL-RECORD
    │   └── skills/              # les 8 skills du workflow
    └── fr/                      # mêmes fichiers, en français
        └── skills/
```

---

## 3. Appeler une skill

| Claude Code | Codex | Ce qu'elle fait | Disponible |
|-------------|-------|-----------------|------------|
| `/init-project` | `$init-project` | Prépare le projet (questions, puis fichiers et skills) | partout (globale) |
| `/write-feature-spec`<br>`/write-feature-spec authentification` | `$write-feature-spec`<br>`$write-feature-spec authentification` | Sans argument : demande le nom de la fonctionnalité<br>Avec : écrit la spec `docs/specs/NN-authentification.md` | dans un projet initialisé |
| `/plan-spec-tickets`<br>`/plan-spec-tickets 01-authentification` | `$plan-spec-tickets`<br>`$plan-spec-tickets 01-authentification` | Sans : demande quelle spec<br>Avec : découpe `docs/specs/01-authentification.md` en tickets dans `docs/tickets/` | dans un projet initialisé |
| `/implement-ticket`<br>`/implement-ticket 01-01-login-endpoint` | `$implement-ticket`<br>`$implement-ticket 01-01-login-endpoint` | Sans : demande quel ticket<br>Avec : réalise `docs/tickets/01-01-login-endpoint.md` (prise, branche, tests, code, vérifications, commit) | dans un projet initialisé |
| `/prepare-pr` | `$prepare-pr` | Audite la branche et rédige la description de la PR | dans un projet initialisé |
| `/learn-skill`<br>`/learn-skill 007-docker-rebuild` | `$learn-skill`<br>`$learn-skill 007-docker-rebuild` | Sans : propose les records prêts, ou analyse la session<br>Avec : part de ce record ; transforme une procédure répétée en skill ou en règle | dans un projet initialisé |
| `/show-tickets`<br>`/show-tickets --own` | `$show-tickets`<br>`$show-tickets --own` | Sans : tous les tickets et qui les a pris, d'après main à jour<br>Avec : seulement les tiens | dans un projet initialisé |
| `/release-ticket`<br>`/release-ticket 01-02-logout` | `$release-ticket`<br>`$release-ticket 01-02-logout` | Sans : liste tes tickets et demande lequel libérer<br>Avec : libère `01-02-logout` (sa branche n'est pas touchée) | dans un projet initialisé |
| `/update-skills` | `$update-skills` | Ramène dans ta branche les skills et `LEARNED-RULES.md` fusionnés sur main, sans le reste de main | dans un projet initialisé |

Un argument est le nom du fichier sans son dossier ni `.md` : chaque skill sait où chercher (`docs/specs/`, `docs/tickets/`, `docs/skill-backlog/`).

`/clear` n'est pas une skill du kit, mais une commande de l'agent qui vide le contexte. Le workflow la demande après chaque PR et après `/update-skills`. À chaque `/clear`, le hook de session se relance et signale les records prêts pour `/learn-skill`.

Les noms suivent la règle **verbe + objet** et se lisent dans l'ordre : une fonctionnalité reçoit une spec, la spec est découpée en tickets, chaque ticket est réalisé, puis sa PR est préparée.

Taper `/` (Claude Code) ou `$` (Codex) affiche la liste avec les descriptions, sans consommer de tokens.

---

## 4. Cycle de vie d'un projet

### Démarrer ou convertir un projet
Dans le dossier du projet (vide ou existant), lancez `claude` ou `codex`, puis `init-project`.
L'agent demande d'abord la **langue du projet** (`fr` / `en`) : tous les fichiers du projet, skills comprises, sont créés dans cette langue. Il demande ensuite la **langue des réponses** (par défaut, la même) : c'est celle des réponses et des comptes rendus. Elle est personnelle : elle va dans `~/.claude/CLAUDE.md` et `~/.codex/AGENTS.md` (proposé une fois par machine, jamais commité) ; `CLAUDE.md` ne garde que la valeur par défaut pour qui n'en a pas réglé. La question est sautée si l'un de ces deux fichiers a déjà une ligne `Reply in …`. Il analyse le dépôt (tests et hooks Git existants compris), pose ses questions par blocs de 3-4 (objectif, cibles, hors périmètre, commandes dev / lint / build, tests), puis génère :
- `CLAUDE.md` (uniquement des règles sur la façon de travailler de l'agent, < 150 lignes) et `LEARNED-RULES.md` (règles apprises ensuite avec `learn-skill`, chargé par `CLAUDE.md`), `docs/DEVELOPMENT.md` (stack, conteneurs, dossiers, commandes dev/format/lint/type-check/build) et `AGENTS.md` (pour Codex : renvoi vers `CLAUDE.md` et `LEARNED-RULES.md`, interdiction de lire `.env` et obligation de signaler une commande refusée)
- `ROADMAP.md`, `BACKLOG.md`, `CHANGELOG.md`
- `docs/TESTING.md` (outil, emplacement, nommage, commandes de test, format de preuve). Son statut vaut « Existant », « Mis en place le … » ou « Non installé » : dans ce dernier cas, `implement-ticket` s'arrête et propose d'abord le ticket de mise en place de l'outil.
- **Les 8 skills du workflow** dans `.claude/skills/` (dans la langue choisie), leurs liens Codex dans `.agents/skills/`, les scripts `check-skill.sh`, `main-write.sh`, `pre-commit-check.sh`, `sync-agents.sh` et `session-start.sh`, et les templates qu'elles utilisent ensuite (SPEC, TICKET, ADR, SKILL, SKILL-RECORD) dans `.claude/templates/`, pour qu'un clone marche sans le kit ; elles sont validées dès la copie
- `.claude/settings.json` et `.codex/hooks.json` (hooks de session via `session-start.sh` : vérification des skills, budget de lignes, records prêts ; permissions côté Claude)
- `.codex/rules/default.rules` (commandes interdites côté Codex)
- `.githooks/pre-commit` si aucun hook Git n'existait ; sinon, après ton accord, une ligne qui appelle `pre-commit-check.sh` dans le hook existant (Husky, lefthook, pre-commit…)
- `docs/specs/`, `docs/adr/`, `docs/tickets/`, `docs/drafts/`, `docs/skill-backlog/` (`to-evaluate/`, `ready/`, `accepted/`, `rejected/`)
- `.claude/settings.local.json` ajouté au `.gitignore` (vos autorisations personnelles ne sont pas commitées)

Aucun fichier existant n'est écrasé (sauf les scripts du kit dans `.claude/skills/learn-skill/scripts/`, que `init-files.sh` remplace quand on le relance), et aucun outil de test n'est installé sans votre accord. Format, lint et type-check sont trois commandes séparées ; un outil absent reçoit `aucun` (ou `none`), et la checklist l'accepte comme preuve. L'agent ne corrige jamais le formatage à la main : il lance la commande de format, ce qui ne coûte presque aucun token.

### En rythme de croisière
1. **Brouillons (optionnel) :** notes brutes dans `docs/drafts/`.
2. **Spécifier une feature :** `write-feature-spec authentification` → `docs/specs/01-authentification.md`. Le socle technique (dépôt, DB, CI, `.env.example`) est toujours `docs/specs/00-setup.md` (`write-feature-spec setup`) ; les autres features sont numérotées à partir de `01`.
3. **Découper en tickets :** `plan-spec-tickets` → `docs/tickets/01-01-login-endpoint.md`, … (numéro de la spec, puis du ticket). Chaque ticket liste ses tests à écrire et doit laisser `main` fonctionnel. Les fichiers sont la référence ; sur demande, une Issue GitHub liée est créée par ticket (son numéro va dans la ligne « Issue » du ticket). Les tickets doivent arriver sur `main` avant `implement-ticket`, car les prises de ticket s'y écrivent.
4. **Exécuter un ticket :** `implement-ticket 01-01-login-endpoint`. L'agent prend le ticket sur `main` (il s'arrête si quelqu'un d'autre l'a), crée la branche depuis `main` à jour, écrit les tests puis le code, lance tests et lint, donne la checklist avec preuves et propose le commit (après votre accord). En fin de ticket, il écrit tout l'avancement sur le disque et renvoie à `prepare-pr` (dans la même session ou après `/clear`) ; `prepare-pr` rappelle ensuite de lancer `/clear` avant le ticket suivant : chaque ticket repart d'un contexte vide, ce qui évite de payer à chaque message l'historique des tickets précédents. Après le dernier ticket d'une spec, il propose de la passer en « Implémentée » et de cocher sa ligne dans `ROADMAP.md`.
5. **Préparer la Pull Request :** `prepare-pr` (audit du diff, tests, documentation, description de PR). Si la commande de formatage modifie des fichiers, il les montre et propose un commit `style: format` avant les tests ; avant la description, il vérifie que rien ne reste non commité ou non poussé, pour que la PR décrive le code testé.

### Règles clés du `CLAUDE.md`
- Tous les `.md` du projet sont tenus à jour, mais chaque modification est **proposée puis écrite après accord**. Trois exceptions, faites sans attendre puis signalées : un report dans « Reporté / Incomplet » du `BACKLOG.md`, un record du skill backlog (poussé sur main par `main-write.sh`), et la prise d'un ticket (`main-write.sh claim` écrit ton nom sur `main` avant la création de la branche : un ticket déjà pris par quelqu'un d'autre est refusé, même si deux push arrivent en même temps). `CLAUDE.md` et les skills ne changent jamais sans accord.
- Une branche par ticket (1 ticket = 1 branche = 1 PR), et chaque ticket laisse `main` fonctionnel.
- Un fichier déjà lu dans la session n'est relu que s'il a pu changer (après un `git pull`, une fusion ou une modification) ; les skills lisent leurs propres entrées, et les fichiers du démarrage seulement s'ils ne sont pas déjà lus.
- Une nouvelle règle générique n'est inscrite dans `CLAUDE.md` **que sur autorisation explicite**.
- `CLAUDE.md` est écrit en **style compact léger** (phrases courtes et complètes, sans remplissage) : moins de tokens par session, à un niveau testé pour que les règles restent suivies. `learn-skill` écrit les nouvelles skills et règles dans ce style.
- **Skill backlog :** l'agent note chaque friction (erreur répétée, procédure refaite à la main) dans un record de `docs/skill-backlog/to-evaluate/`, en comptant les occurrences d'une session à l'autre. Il ne fait que juger la friction : `main-write.sh` numérote, date et compte le record, et le pousse **directement sur `main`** depuis un worktree caché (`.git/ai-kit-agents`, limité à `docs/skill-backlog/` et `docs/tickets/`, qui sert aussi aux prises de ticket) ; les records ne passent donc jamais par les branches de tickets et n'entrent jamais en conflit ; le `pre-commit` du projet bloque les records commités à la main. À 3 occurrences, le record passe dans `ready/` et l'agent propose `/learn-skill`, qui part de ce record, travaille sur sa propre branche `chore/agents-<nom>` et ouvre sa propre PR. Une règle courte va dans `LEARNED-RULES.md` (sous le numéro du record), pas dans `CLAUDE.md`, qui ne garde que les règles du kit. Le record reste dans `ready/`, marqué en attente, et passe tout seul dans `accepted/` une fois la skill ou la règle sur `main` ; si la PR est refusée, le rappel continue et tu choisis de réessayer ou d'abandonner (`rejected/`). Avant de noter une friction, l'agent regarde les noms de tous les records : une friction refusée n'est pas notée à nouveau, et une friction acceptée qui revient t'est signalée. Les skills, `CLAUDE.md` et `LEARNED-RULES.md` ne changent toujours que par une PR ; les changements du fonctionnement des agents ont leurs propres commits `chore(agents)`. Le hook de début de session (démarrage, reprise, `/clear`) liste les records en attente dans `ready/` sur `main` : aucun n'est oublié. Limite : si `main` est protégée, le push est refusé et `main-write.sh` le signale (le record reste en local).
- La checklist exige une **preuve** pour chaque Pass vérifiable (commande de test + résultat, branche, fichiers modifiés). La commande de test est dans `docs/TESTING.md` ; celles de format, lint et type-check dans `docs/DEVELOPMENT.md`.
- Compte rendu de fin de tour : ce qui a été fait, les fichiers modifiés, « Reports : … » (ou « aucun nouveau » / « none » selon la langue des réponses) et une seule question écrite. Jamais « fait » s'il manque une partie (« en partie » + ce qui manque). Un accord donné pour une suite d'actions vaut pour toute la suite.

---

## 5. Capitaliser sur les erreurs (`learn-skill`)

En fin de session, `learn-skill` propose une règle pour `LEARNED-RULES.md` ou une skill, **dans la langue du projet**. Rien n'est écrit sans votre autorisation.

| Portée | Fichier | Lien Codex |
|--------|---------|------------|
| **Projet (par défaut)** | `.claude/skills/<nom>/SKILL.md` | `.agents/skills/<nom>` (lien relatif, versionné) |
| **Globale (sur demande)** | `<kit>/skills/<nom>/SKILL.md`, liée dans `~/.claude/skills/<nom>` | `~/.agents/skills/<nom>` |

- Le nom doit être libre : ni une skill du projet, ni une de vos skills perso, ni une skill du kit ou du workflow. Une skill globale portant le nom d'une skill du workflow l'écraserait dans tous vos projets ; le `pre-commit` du kit bloque ce cas.
- Une skill ne passe en globale que si elle ne cite rien de propre au projet. Sinon, l'agent bloque et montre ce qu'il a trouvé.
- Après vérification, l'agent propose le commit : dans le projet, sur sa propre branche `chore/agents-<nom>` et sa propre PR (le record est alors marqué en attente jusqu'à la fusion), ou dans le dépôt du kit pour une globale (`git -C <kit> …`), suivi d'un push si le kit a un remote. Chaque commit et push attend votre accord.
- Toute mention propre à un agent donne l'équivalent de l'autre (`/nom` ↔ `$nom`, `.claude/skills` ↔ `.agents/skills`…).
- Un appel de skill s'écrit toujours entre backticks (`` `/nom` `` et `` `$nom` ``) : un `/nom` sans backticks est lu comme un chemin de dossier et n'est pas contrôlé.

---

## 6. Vérification des skills (`check-skill.sh`)

Un script contrôle chaque skill, sans passer par le modèle : frontmatter (`name` = nom du dossier, `description`), parité Claude/Codex, lien Codex, budget de lignes. Dans un projet, il est copié dans `.claude/skills/learn-skill/scripts/` ; dans le kit, il est dans `templates/`.

```bash
CHECK=.claude/skills/learn-skill/scripts/check-skill.sh
$CHECK check    .claude/skills --agents .agents/skills          # toutes les skills
$CHECK check    .claude/skills --changed --agents .agents/skills # nouvelles ou modifiées seulement
$CHECK validate .claude/skills <nom> --agents .agents/skills     # valide et enregistre l'empreinte
$CHECK budget   CLAUDE.md 150 LEARNED-RULES.md                    # avertit si les deux fichiers dépassent 150 lignes à eux deux
```

- `check` et `budget` ne modifient aucun fichier ; seul `validate` écrit l'empreinte.
- Les empreintes des skills validées sont dans `.claude/skills/.validated` pour un projet et dans `skills/.validated` pour le kit (à versionner).
- **Début de session** (Claude et Codex) : les deux hooks appellent le même script, `session-start.sh` : il lance `check --changed` et `budget` sur `CLAUDE.md` + `LEARNED-RULES.md`, puis liste les records prêts, sauf ceux dont la PR est déjà ouverte. S'il n'y a rien à signaler, il n'affiche rien et ne coûte aucun token. Hors dépôt Git (avant `git init`), le hook Codex contrôle le dossier courant. Si le script est absent, le hook ne fait rien.
- **Commit** : le `pre-commit` bloque si une skill du projet n'est pas conforme (version préparée pour le commit, voir section 7) ou si un record du skill backlog est commité à la main. Comme le script est copié dans le projet, ces contrôles fonctionnent aussi sur un clone où le kit n'est pas installé.

### Tests du kit (`tests/run.sh`)

`tests/run.sh` teste les scripts du kit (`check-skill.sh`, `main-write.sh`, `pre-commit-check.sh`, `sync-agents.sh`, `session-start.sh`, `init-files.sh`, `install.sh`, les hooks de session) dans des dossiers temporaires, avec un faux `HOME` et des dépôts distants locaux : il ne touche jamais ta machine. Il ne demande que bash et git, et prend quelques secondes. `tests/run.sh claim` ne lance que les groupes dont le nom contient `claim`. Le `pre-commit` du kit le lance quand un script shell est ajouté au commit.

**Contribuer :** chaque changement d'un script du kit arrive avec ses tests dans `tests/run.sh`.

## 7. Fiabilité des scripts

Ce que les scripts garantissent quand plusieurs agents, sessions ou personnes travaillent en même temps, et ce qu'ils font quand quelque chose se passe mal. Chaque point est couvert par `tests/run.sh`.

- **Écrire sur `main` (`main-write.sh`).** Les records et les prises de ticket sont écrits dans un worktree caché (`.git/ai-kit-agents`) et poussés directement sur `main`.
  - *Quelqu'un a poussé avant :* l'opération est rejouée sur le nouveau `main` (numéro du record, nombre d'occurrences et prise de ticket recalculés). Deux clones qui prennent le même ticket : le second est refusé, avec le nom de celui qui l'a.
  - *Push refusé (hors ligne, pas de droits, `main` protégée) :* le commit reste dans le worktree caché et l'appel suivant le pousse.
  - *Un commit local qui ne s'applique plus* (il entre en conflit avec ce que `main` a reçu entre-temps) : il est mis de côté au lieu de bloquer tous les appels suivants, et gardé sous `refs/ai-kit/dropped/` (`git log -p refs/ai-kit/dropped/<nom>` le montre).
  - *Les numéros* continuent après 999 (1000, 1001…) ; un nom de ticket avec des caractères génériques est refusé.
- **Un appel à la fois par clone (verrou).** Claude, Codex et les hooks de session peuvent lancer `main-write.sh` au même moment sur le même clone, dans le même worktree caché. Un verrou (`.git/ai-kit-agents.lock`, qui contient le numéro du processus) les fait passer chacun leur tour (jusqu'à 10 s, puis `busy`). Un verrou laissé par un processus arrêté est repris par un seul des appels en attente, grâce à un marqueur de reprise (`.git/ai-kit-agents.lock.takeover`), lui-même repris si son processus s'est arrêté. Un verrou ne contient aucune donnée : rien n'est perdu. Entre deux machines, c'est le push de Git qui départage, pas le verrou.
- **Début de session (`session-start.sh`).** Silencieux quand il n'y a rien à dire. Il affiche les avertissements de `main-write.sh` (changements mis de côté ou non poussés, verrou occupé, worktree caché cassé), sauf les cas attendus : pas encore de dépôt Git, `main` pas encore poussée.
- **Commit (`pre-commit-check.sh`).** Vérifie la version des skills préparée pour le commit, pas celle du disque : une correction non ajoutée au commit ne laisse pas passer une skill cassée, et un brouillon non ajouté ne bloque pas un bon commit. Si les skills préparées ne peuvent pas être lues, le commit est bloqué.
- **Fichiers du kit (`init-files.sh`).** Une erreur de copie change le code de retour (`init-project` s'arrête dessus) ; un lien Codex vers la mauvaise skill est réparé ; un fichier qui n'est pas un lien à cet endroit est signalé.
