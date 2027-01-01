# MyProjectOS

**Une méthode d'organisation de projets assistée par IA, pour reprendre n'importe quel projet à froid, sans aucun historique de conversation.**

> Ce dépôt est la **vitrine publique** de MyProjectOS : templates, règles, scripts, skill assistant et exemples, régénérés à chaque release. La méthode est développée dans un atelier privé (retours d'expérience, plans, projets réels). Version courante : **0.37.0**. Installable tel quel, réutilisable en tout ou partie.

Ce n'est pas un logiciel. C'est un système documentaire versionné : des fichiers Markdown, des rituels de session, des garde-fous exécutés par des hooks, et une skill qui guide l'agent. Il tient dans un dossier, se lit sur GitHub sans outil, et se met à jour comme un logiciel.

## Le problème

Un porteur de projet, non-développeur, pilote plusieurs projets avec des agents IA (Claude Code, Codex, Hermès). Chaque session repart de zéro : l'agent n'a pas de mémoire, les décisions se perdent dans les conversations, les fichiers s'éparpillent, chaque outil impose sa convention. Au bout de trois semaines, plus personne ne sait où en est le dossier, ni pourquoi tel choix a été fait.

## La réponse

Dire **« Reprends le projet »** et obtenir en quelques secondes un état fiable : où on en est, ce qui a été fait, pourquoi, et quelle est la prochaine action. Pour ça, tout projet répond à trois questions, chacune dans un fichier dédié :

- **Où en est-on ?** → `PROGRESS.md`
- **Qu'est-ce qui a été fait ?** → `CHANGELOG.md`
- **Pourquoi ?** → `DECISIONS.md`

```
  Agent IA  ──── « Reprends le projet » ────►  PROJECT.md   pourquoi le projet existe
     │                                         PROGRESS.md  où on en est (photo, jamais un journal)
     │  rituels de session                     TASKS.md     ce qui reste à faire, une tâche par itération
     │  (démarrage, pendant, clôture)          CHANGELOG.md ce qui a changé, daté, figé
     │                                         DECISIONS.md pourquoi, avec options et raison
     ▼
  Hooks (Claude Code) ── refusent des écritures ou commandes reconnues (nommage, placement, git destructif)
  check-project.sh   ── contrôle à la demande, informe sans bloquer
  check-update.sh    ── détecte une nouvelle version de la méthode, n'applique rien seul
```

Les projets **Life** ajoutent : *quelle est la preuve ?* (`PREUVES.md`). Les projets **Code** ajoutent : *la stack est-elle validée, quels fichiers sont impactés ?* (`STACK_VALIDATION.md`, `IMPACT_ANALYSIS.md`). L'extension **Knowledge** organise une documentation dense en niveaux, avec un sommaire chargé avant tout le reste.

## Ce que ce projet démontre

- **Gouverner plusieurs agents avec un seul jeu de fichiers** : Claude Code, Codex, Hermès et OpenCode lisent les mêmes rituels (`AGENTS.md`), chacun avec son mécanisme d'installation de skills.
- **Des règles outillées quand c'est possible, des consignes pour le reste** : certaines sont contrôlées par un hook (Claude Code) ou un script, avec preuve d'exécution ; les autres dépendent de l'assistant, et les limites sont écrites (`docs/enforcement.md`).
- **Des décisions tracées** : 70 décisions au format contexte / options / choix / raison / conséquences, jamais réécrites : une décision remplacée reste lisible (`DECISIONS.md`).
- **Une méthode versionnée et propagée** : SemVer, `check-update.sh` dans chaque projet, mise à jour qui ne touche jamais au contenu de l'utilisateur (`docs/versioning.md`).
- **Une boucle d'amélioration gouvernée** : une leçon monte d'un cran à la fois (correction locale → RETEX → procédure → skill → hook), par décision humaine.
- **Le contexte comme ressource rare** : « le sommaire, pas tout le livre », lecture progressive, `PROGRESS.md` optimisé pour la reprise à froid.
- **Une mémoire d'agent complète en Markdown** : contexte du moment, historique, faits établis, savoir-faire et oubli, sans base de données ni infrastructure ([docs/memoire-agent.md](docs/memoire-agent.md)).

## Une mémoire d'agent, sans base de données

Un agent IA n'a pas de mémoire : chaque session repart de zéro. La recherche sur les architectures d'agents (cadre CoALA) distingue quatre couches pour y remédier : ce que l'agent a sous les yeux, ce qui s'est passé, ce qui est établi, comment faire. MyProjectOS les couvre avec des fichiers Markdown que l'on lit, que l'on versionne et que l'on corrige à la main, et y ajoute une cinquième, l'oubli.

Concrètement : le **contexte du moment** est lu en lecture allégée au démarrage ; l'**historique** vit dans `CHANGELOG.md` et dans le `PROGRESS.md` de chaque sujet ; les **faits établis** dans `DECISIONS.md` et, pour les projets Life, `PREUVES.md` ; le **savoir-faire** dans les skills de `98_configuration/skills/` ; l'**oubli** dans `99_archive/`, zone froide consultée sur demande, et dans un `PROGRESS.md` purgé pour rester une photo de l'instant.

La mémoire d'un projet tient tout entière dans son dossier : il se déplace, se donne ou s'archive d'un bloc.

**Pourquoi des fichiers plutôt qu'une base vectorielle ou un graphe ?** Parce que tout ce que l'agent « sait » doit pouvoir être relu, corrigé et contesté par un humain, sur GitHub, sans outil. Et parce qu'un fichier lisible permet de vérifier ce qu'un modèle a réellement fait, là où aucun contrôle automatique ne l'empêche. Détail, y compris ce que la méthode choisit de ne pas faire : [docs/memoire-agent.md](docs/memoire-agent.md).

## Essayer en deux minutes

Une seule commande, à partir du lien du dépôt. Le dépôt est cloné dans un dossier temporaire, le projet est posé, le clone est supprimé. **Le projet final est autonome** : les hooks sont copiés dans son `.claude/hooks/` et ne dépendent plus de MyProjectOS.

```sh
curl -fsSL https://raw.githubusercontent.com/Mediatros/MyProjectOS/main/install.sh \
  | sh -s -- ~/MonProjet --life
```

Les options `--life`, `--code` et `--knowledge` se combinent. Sans option, un nouveau projet reçoit le socle Core. Pour compléter un dossier existant, ajoutez `--into-existing`. La greffe conserve le type du projet. Si les en-têtes divergent ou que les options changeraient ce type, elle s’arrête avant toute écriture et indique [comment reprendre](docs/INSTALL-AGENT.md#greffe).

Installation sans `curl`

```sh
git clone --depth 1 https://github.com/Mediatros/MyProjectOS.git /tmp/mpos
sh /tmp/mpos/scripts/init-project.sh ~/MonProjet --life
rm -rf /tmp/mpos
```

## Premier démarrage

Ouvrez le dossier du projet avec votre assistant et dites **« Aide-moi à démarrer ce projet »**. L’entretien a lieu dans la conversation. Vous pouvez aussi demander uniquement l’installation et revenir plus tard.

| Parcours | Ce que vous obtenez |
|---|---|
| **Démarrage rapide** | Quelques questions sur le résultat attendu, le public, le périmètre et les contraintes. Une première ébauche à relire et une action concrète |
| **Parcours guidé complet** | Le même cadrage, puis les sources, les responsabilités, les règles de travail et un essai des outils que vous choisissez |

Vous pouvez dire « Termine en rapide », « Complète ma configuration » ou « On fait une pause ». Après sauvegarde, **« Reprends ma configuration »** permet de continuer avec un autre assistant qui a accès au même dossier. Les réponses validées restent dans les fichiers du projet. Seul l’assistant MyProjectOS est installé. Vos tâches restent dans `TASKS.md`. Aucun service de suivi externe n’est proposé par défaut. Si vous demandez à relire un brouillon plus tard, l’assistant vérifie avec vous son enregistrement et vous indique où le retrouver.

Une fois le cadrage terminé, dites « Reprends le projet ». Pour vérifier où vous en êtes au terminal, lancez `sh scripts/check-project.sh --accueil .` depuis le projet. Si votre assistant ne trouve pas le guide, demandez-lui de lire `98_configuration/skills/my-project-os/accueil.md`.

À partir de la v0.36.0, continuez à parler naturellement à votre assistant : il vérifie le cadrage, demande votre accord, puis clôt l'accueil avec une commande dédiée. Ce contrôle n'est pas une garantie : un assistant qui ne le suit pas peut encore annoncer un succès à tort ([fonctionnement et limites](docs/enforcement.md#clore-laccueil--close-onboardingsh)).

À partir de la v0.37.0, vous pouvez dire « Tutoie-moi, mais vouvoie mes destinataires », « écris comme moi » ou « Montre-moi mes réglages ». Tout est facultatif, et l’assistant doit vous montrer chaque préférence et attendre votre accord avant de l’enregistrer (contrôle technique partiel sous Claude Code, consigne ailleurs) : préférences de dialogue, contexte et style d’écriture restent dans des fichiers lisibles de `01_context/`, propres à ce projet. Sous Claude Code, les préférences de dialogue sont chargées dès le démarrage ; ailleurs, c’est une consigne. Ces choix sont appliqués par l’assistant, aucun contrôle automatique ne garantit qu’il les suive ([le guide](templates/skills/my-project-os/personnalisation.md)).

Vous pouvez demander de corriger ou de retirer une règle : l’assistant montre le changement et attend votre accord. La reprise de règles depuis un autre projet n’est pas disponible dans cette version.

Sous Claude Code, les suppressions de brouillons reconnues sont refusées : l’assistant les archive dans `99_archive/`, et la suppression définitive vous revient. Ce n’est pas une isolation, et avec Codex ou Hermès ce n’est qu’une consigne.

Limites connues de la v0.37.0 :

- vos documents et vos preuves (`03_documents/`, `06_preuves/`, `07_echeances/`, `08_modeles/`) ne sont pas protégés contre l'écrasement : vérifiez le nom de destination avant d'accepter un classement, et gardez une copie des pièces importantes ;
- après une pause ou à la clôture de l'accueil, relisez le suivi : une note périmée ou un texte d'exemple peut y rester ;
- Codex et Hermès travaillent en mode assisté, sans verrou technique, et les essais en conversation ne couvrent pas tous les modèles ([détail](docs/enforcement.md#7-garde-des-écritures--accordsh-hook-pre-writesh-hook-stop-progresssh)).

Vous pouvez aussi dire « montre-moi ce que ça donne avec mon logo » : vous obtenez un aperçu HTML local, lisible hors connexion, avec votre texte inchangé. Ce n’est ni un PDF, ni un document Word, et rien n’est envoyé. Sans charte, la présentation est annoncée comme provisoire.

[Voir le déroulé de l’accueil](templates/skills/my-project-os/accueil.md) · [Explorer les exemples](examples/)

**Vous êtes un agent ?** Le protocole complet est écrit pour vous : [docs/INSTALL-AGENT.md](docs/INSTALL-AGENT.md).

## Parcours de lecture

- **10 minutes** : ce README, puis `examples/life-copropriete/PROGRESS.md` et `DECISIONS.md` pour voir à quoi ressemble un projet tenu.
- **1 heure** : [Vision](docs/vision.md), [Principes](docs/principles.md), [Gouvernance](docs/governance.md), [Cycle de vie et de travail](docs/lifecycle.md), puis `templates/core/AGENTS.md` (ce que lit réellement l'agent) et `templates/skills/my-project-os/SKILL.md` (les 7 modes de l'assistant).
- **Je veux l'adopter** : [Installation par un agent](docs/INSTALL-AGENT.md), [Enforcement](docs/enforcement.md), [Versionnement](docs/versioning.md), puis `DECISIONS.md` pour comprendre les choix avant de les remettre en cause.

## Architecture

```
Core MyProjectOS             commun à tous les projets
├── Extension Life          projets personnels, administratifs, juridiques
├── Extension Code          projets logiciels
└── Extension Knowledge     documentation dense, navigation par niveaux, dépendances transverses
```

Un projet est de type **Life**, **Code**, **Hybrid** (Life + Code) ou **Core** (aucune extension). Le type est déclaré dans `PROJECT.md`. Les extensions s'activent par flags d'installation.

### Les fichiers sacrés du Core

Obligatoires dans tout projet, avec une frontière stricte : **une information vit à un seul endroit**, les autres fichiers la référencent par identifiant (`DEC-XXXX`, `CHG-YYYYMMDD-HHMM`, `Tx.y`).

| Fichier | Rôle | Ce qui n'y vit pas |
|---|---|---|
| `PROJECT.md` | Pourquoi le projet existe, périmètre, objectifs, critères de réussite | Tout état daté, historique, tâches |
| `PROGRESS.md` | État actuel : photo de l'instant, **jamais un journal** | Historique de versions, récits de session |
| `CHANGELOG.md` | Historique daté, registre figé (`CHG-YYYYMMDD-HHMM`) | Analyse longue, état courant |
| `TASKS.md` | File d'actions cochables, une tâche = une itération | Narratif, résultats détaillés |
| `DECISIONS.md` | Pourquoi des choix structurants (`DEC-XXXX`), registre figé | Micro-choix d'exécution |

Le socle pose aussi la paire `AGENTS.md` (rituels de session, garde-fous) + `CLAUDE.md` (la seule ligne `@AGENTS.md`, pour Claude Code) : ce ne sont pas des registres.

### Les extensions

- **Life** : `PREUVES.md` (`P-XXXX`), `ECHEANCES.md`, `CORRESPONDANCES.md` (`C-XXXX`), dossiers `05_correspondances/` à `08_modeles/`, organisation par sujets `02_sujets/Sxx_NomDuSujet/` où chaque sujet porte son propre `PROGRESS.md`, projeté en une ligne dans le `PROGRESS.md` racine.
- **Code** : `CONSTITUTION.md`, `STACK_VALIDATION.md` (gate avant la première ligne de code), `ARCHITECTURE.md`, `SPECS.md`, `TEST_PLAN.md`, `IMPACT_ANALYSIS.md`, `RELEASE.md`, dossiers `05_specs/` à `src/`.
- **Knowledge** (transverse) : `SUJETS.md` (routeur métier, lu avant l'index), `docs/INDEX.md`, `docs/kb_governance.md`, niveaux `01_global/` → `02_domains/` → `03_details/`, `runbooks/`, `plan/`.

### Structure d'un projet

```
MonProjet/
├── PROJECT.md / PROGRESS.md / CHANGELOG.md / TASKS.md / DECISIONS.md   # fichiers sacrés
├── AGENTS.md / CLAUDE.md                                             # rituels et garde-fous
├── 00_inbox/          # entrées non classées
├── 01_context/        # contexte stable
├── 02_work/           # travail actif (ou 02_sujets/ pour les projets Life)
├── 03_documents/      # PDF, emails, pièces jointes
├── 04_deliverables/   # livrables finaux
├── 97_gouvernance/    # présent dès la création, supprimable : droit local du projet (GOUVERNANCE_LOCALE.md)
├── 98_configuration/  # présent dès la création : intégrations d'outils, handoff inter-agents, skills du projet (my-project-os comprise)
└── 99_archive/        # zone froide : clôturé, obsolète, consulté sur demande, jamais chargé par la reprise
```

## Comment on travaille avec

1. Installer MyProjectOS sur le dossier du projet.
2. Choisir le type dans `PROJECT.md` et les extensions nécessaires.
3. À chaque session, suivre les rituels de [docs/governance.md](docs/governance.md) :
   - **Au démarrage** : lire `PROJECT.md` → `PROGRESS.md` → `TASKS.md` → `CHANGELOG.md` → `DECISIONS.md`, produire *État actuel / Dernière action / Prochaine action / Points de vigilance*, lancer `check-update.sh` une fois.
   - **Pendant** : mettre à jour `PROGRESS.md` après toute avancée, logger dans `CHANGELOG.md`, consigner les décisions structurantes dans `DECISIONS.md`.
   - **En clôture** : produire le résumé (*fait / reste / décisions / risques / prochaine action*) **en premier**, déléguer la tenue des fichiers Core à un sous-agent, puis vider le contexte.
4. [Cycle de vie et de travail](docs/lifecycle.md) : **une tâche par itération**. Reprendre → exécuter une tâche → clôturer → vider le contexte → recommencer. La conversation est jetable, les fichiers font foi.

## Mise à jour d'un projet

Chaque projet embarque `scripts/check-update.sh` : il compare la version du projet à la dernière version publiée ici, liste les apports et les artefacts qui seraient remplacés, et **n'applique jamais rien seul**.

```sh
sh scripts/check-update.sh          # détecter et auditer
curl -fsSL https://raw.githubusercontent.com/Mediatros/MyProjectOS/main/install.sh \
  | sh -s -- ~/MonProjet --apercu          # voir les changements, sans rien écrire
curl -fsSL https://raw.githubusercontent.com/Mediatros/MyProjectOS/main/install.sh \
  | sh -s -- ~/MonProjet --update-method   # appliquer, après validation
```

La mise à jour et le retour arrière se lancent depuis un terminal normal. Dans le bac à sable de Claude Code, ils sont refusés sans rien modifier ; l’aperçu y reste possible.

Depuis une version précédente, `AGENTS.md` n’est jamais modifié : la mise à jour affiche le complément à y ajouter, et vous (ou votre assistant, après votre accord) l’ajoutez. Sans lui, les préférences ne sont pas chargées au démarrage et l’assistant peut ignorer les nouvelles commandes. Pour revenir en arrière, depuis la racine du projet : `sh 99_archive/methode-avant-vX.Y.Z/RESTAURATION.sh`, où `X.Y.Z` est la version d’avant la mise à jour ([détail](docs/versioning.md#aperçu-sauvegarde-et-retour-arrière)).

`--update-method` ne remplace que les artefacts méthode listés dans `.myprojectos/manifest` (hooks, skill, scripts de vérification, empreinte de version), avec sauvegarde préalable dans `99_archive/`. Le contenu du projet n'est jamais touché. Un fichier du projet qui porte le même nom qu'un artefact est conservé, et la sauvegarde contient `RESTAURATION.sh` pour revenir à l'état antérieur. Un projet organisé par sujets doit d'abord avoir un `PROGRESS.md` par sujet : sinon la mise à jour s'arrête sans rien modifier et l'agent propose de les créer, après accord ([procédure](docs/migration-progres-locaux.md)).

## Comment c'est pensé : neuf décisions qui structurent tout

Le registre complet est dans [DECISIONS.md](DECISIONS.md). Celles-ci expliquent la forme du système :

| Décision | Ce qu'elle fixe | Pourquoi |
|---|---|---|
| DEC-0005 | Frontières PROGRESS / CHANGELOG / DECISIONS | Une information, un seul endroit ; l'agent sait où lire et où écrire |
| DEC-0009 | `STACK_VALIDATION.md` avant la première ligne de code | Un non-développeur doit être protégé en amont, pas corrigé en aval |
| DEC-0015 | Versionnement SemVer de la méthode, `VERSION` à la racine | Répondre mécaniquement à « ce projet est-il à jour ? » |
| DEC-0025 | Hooks copiés dans chaque projet, pas référencés à distance | Un projet Life avec des données sensibles ne change pas de comportement depuis l'extérieur |
| DEC-0036 | Boucle de correction gouvernée, une montée de cran à la fois | Jamais transformer une réponse de modèle en règle du système |
| DEC-0040 | Hermès reçoit les skills par déclaration, pas par copie | Supprimer le second exemplaire plutôt que surveiller sa dérive |
| DEC-0041 | `99_archive/` zone froide, exclue des scans | On n'archive pas parce que c'est vieux, mais parce que c'est remplacé ou terminé |
| DEC-0043 | Knowledge : « le sommaire, pas tout le livre » | Le contexte est une ressource rare ; charger le détail seulement quand l'action l'exige |
| DEC-0048 | Atelier privé, vitrine publique générée | Faire évoluer la méthode librement, publier une version propre et sûre à chaque release |

## La doctrine, en treize principes

La formulation complète, le détail de chaque principe et les arbitrages qu'ils tranchent vivent dans [Principes](docs/principles.md), source unique : simplicité avant élégance, Markdown-first, human-friendly, agent-friendly, git-friendly, une information à un seul endroit, reprise à froid, validation humaine, règles non négociables automatiques, contexte progressif, dépendances transverses avant action, suggestion plutôt que prescription unique, réponse avant la tenue des registres.

Interdit absolu : **jamais transformer une réponse de modèle en règle du système**. Une leçon devient canonique par décision humaine tracée (DEC-0036).

## Les agents

- **Claude Code** (Mac) : agent principal, seul à exécuter les hooks, exécute la skill assistant (7 modes : reprise, orientation, explication, clôture, cadrage, adoption, mise à jour) et la colonne vertébrale Code (Harness).
- **Hermès** (VPS) : mode assisté, sans verrouillage technique : consomme les fichiers Markdown sans exécuter les hooks ; reçoit les skills par déclaration `skills.external_dirs` (DEC-0040).
- **Codex** : mode assisté, sans verrouillage technique par hooks ; skills par lien symbolique relatif dans `.agents/skills/`.
- **OpenCode** : découvre `.claude/skills/` et `.agents/skills/`.
- **Agent futur, ou sans mécanisme de découverte natif** : lit directement `98_configuration/skills/<skill>/SKILL.md`, `AGENTS.md` le lui indique — c'est le repli qui rend le dispositif agnostique.

Toutes les skills du projet, la skill assistant `my-project-os` comprise, vivent dans `98_configuration/skills/<skill>/` (source canonique unique). Détail : [docs/skills-portables.md](docs/skills-portables.md). Les projets sont synchronisés entre machines par Syncthing : ne jamais modifier le même projet simultanément sur deux machines.

## Structure de ce dépôt

```
MyProjectOS/
├── README.md / ROADMAP.md / CHANGELOG.md / DECISIONS.md
├── docs/              # vision, principes, gouvernance, cycle de vie et de travail, enforcement, versionnement, nommage
├── templates/
│   ├── core/          # PROJECT, PROGRESS, CHANGELOG, TASKS, DECISIONS, AGENTS, CLAUDE (socle)
│   ├── configuration/ # gabarits des dossiers 97_gouvernance/ et 98_configuration/
│   ├── extensions/    # life/, code/, knowledge/
│   └── skills/        # skills distribuables : my-project-os (assistant), _squelette, courrier-manuscrit, redaction-humaine-fr
├── structures/        # core-tree, life-tree, code-tree, knowledge-tree
├── agents/            # claude-code, hermes, meta-skill
├── examples/          # projets fictifs complets, Life et Code
├── 97_gouvernance/    # vitrine du dossier « droit local du projet », supprimable
├── 98_configuration/  # vitrine du dossier « intégrations, handoff et skills du projet »
└── scripts/           # init-project.sh, check-project.sh, check-update.sh, check-secrets.sh, sync-progress.sh, sujet.sh, hooks/
```

## Documentation

- [Vision](docs/vision.md) : le problème et la promesse « Reprends le projet ».
- [Principes](docs/principles.md) : les règles qui tranchent les arbitrages.
- [Gouvernance](docs/governance.md) : qui met à jour quoi, quand, et ce qui exige une validation humaine.
- [Cycle de vie et de travail](docs/lifecycle.md) : de la création à l'archivage, et le rythme d'exécution — une tâche par itération, clôture, contexte vidé, reprise à froid.
- [Installation par un agent](docs/INSTALL-AGENT.md) : création sur dossier vierge ou adoption d'un projet existant.
- [Enforcement](docs/enforcement.md) : les trois couches, les hooks, le contrôle à la demande.
- [Versionnement](docs/versioning.md) : numérotation, mise à jour des projets, publication d'une release.
- [Skills portables](docs/skills-portables.md) : où vit une skill de projet, comment chaque agent l'installe.
- [Mémoire d'agent](docs/memoire-agent.md) : les cinq couches de mémoire et leur équivalent en fichiers, ce que la méthode choisit de ne pas faire.
- [Outils natifs](docs/OUTILS.md) : catalogue des outils qu'un projet peut activer.
- [Conventions de nommage](docs/NAMING-CONVENTIONS.md) : fichiers, dossiers, identifiants.
- [Glossaire](docs/glossary.md) : le vocabulaire commun.

Spécifique à l'extension Code :

- [Gate de validation de stack](docs/stack-validation-gate.md) : prouver que les versions choisies tiennent ensemble, avant la première ligne de code.
- [Kit de rails](docs/kit-de-rails.md) : les recettes d'ajout de fonctionnalité qui gardent un projet cohérent quand un agent y travaille.
- [Levée d'ambiguïté](docs/clarify.md) : le réflexe de questionner une spec floue plutôt que de deviner.
- [Harness](docs/harness.md) : l'outillage d'exécution encadrée et son articulation aux fichiers sacrés.

## Où ça va

La méthode est en `0.x` : elle tourne sur plusieurs projets réels (personnels, administratifs, logiciels) mais n'a pas encore passé son banc d'essai formel sur un projet Code de bout en bout, condition du `1.0.0`. Les versions publiées sont listées dans [CHANGELOG.md](CHANGELOG.md) ; les grandes étapes dans [ROADMAP.md](ROADMAP.md).

## Pièges à éviter

- Ne pas transformer `PROGRESS.md` en journal : c'est une photo de l'instant.
- Ne pas dupliquer l'information entre fichiers : référencer par identifiant.
- Ne pas créer de dossier racine jumeau (`99_archives` vs `99_archive`) : le hook le bloque.
- Ne pas supposer qu'une skill installée pour un agent l'est pour un autre : vérifier `platforms:` et l'installation par agent.
- Ne pas laisser `derniere_maj` et `prochaine_action` de `PROGRESS.md` se périmer : la promesse de reprise à froid en dépend.

## Auteur

Conçu et maintenu par [Mediatros](https://github.com/Mediatros), en dogfooding sur ses propres projets. Licence MIT. Les issues sont ouvertes ; elles sont traitées dans l'atelier et ressortent à la release suivante.
