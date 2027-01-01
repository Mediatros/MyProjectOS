# Gouvernance — MyProjectOS

Les règles d'opération du système : qui met à jour quoi, quand, et ce qui exige une validation humaine.

## Fichiers sacrés du Core

Tout projet, quel que soit son type, possède ces cinq fichiers à sa racine :

| Fichier | Rôle | Nature |
|---|---|---|
| `PROJECT.md` | Pourquoi le projet existe, périmètre, objectifs, critères de réussite | Stable |
| `PROGRESS.md` | État actuel, dernières actions, en cours, prochaine action | Photo de l'instant |
| `CHANGELOG.md` | Historique daté de ce qui a changé | Registre figé |
| `TASKS.md` | Checklist d'actions concrètes cochables | Vivant |
| `DECISIONS.md` | Pourquoi des choix structurants | Registre figé |

## Frontière entre fichiers sacrés

Règle d'aiguillage unique. Une information ne vit qu'à un seul endroit.

- **État présent et prochaines actions**, jamais d'historique → `PROGRESS.md`.
- **Ce qui a changé, daté** (`CHG-YYYYMMDD-HHMM`) → `CHANGELOG.md`.
- **Actions atomiques cochables** (`Tx.y`) → `TASKS.md`.
- **Le pourquoi des choix structurants** (`DEC-XXXX`) → `DECISIONS.md`.

Les autres fichiers référencent par identifiant (« voir DEC-0003 »), ils ne recopient pas.

Le socle Core pose aussi la paire `AGENTS.md` + `CLAUDE.md` à la racine de chaque projet (tous types) : ces rituels sont recopiés dans `AGENTS.md` pour que l'agent les charge sans dépendre du repo méthode, et `CLAUDE.md` ne contient que la ligne `@AGENTS.md`, qui les fait charger par Claude Code (DEC-0055). Ce ne sont pas des fichiers sacrés (pas de registre à tenir à jour), mais leur **sens** est contrôlé : la section « Socle agent » de `check-project.sh` signale une paire incomplète, un `CLAUDE.md` qui porte du contenu ou un `AGENTS.md` qui renvoie vers `CLAUDE.md`, à la racine comme dans les dossiers de zone.

Un dossier de travail peut en plus porter ses propres règles d'opération, dans un `AGENTS.md` posé **dans ce dossier** (DEC-0054), chargé automatiquement à l'entrée dans la zone : une seule descente (racine + zone), cible 8 000 caractères, une consigne sur une seule feuille, jamais d'état ni de décision, pose à la demande. Cadre complet : `structures/core-tree.md`.

## Rituels de session

### Au démarrage

**Lecture allégée** (DEC-0051) : `PROJECT.md` et `PROGRESS.md` en entier ; `DECISIONS.md` par `grep "^### DEC-"` (identifiant + titre) ; `CHANGELOG.md` par les dernières entrées `CHG-` ; `TASKS.md` par `grep "\- \[ \]"` (tâches ouvertes). Jamais de `Read` intégral de ces trois derniers fichiers dans le rituel de reprise ; une tâche qui a besoin du détail les lit normalement en dehors du rituel.

Puis produire : **État actuel / Dernière action / Prochaine action / Points de vigilance.**

**Projet organisé par sujets** (`02_sujets/Sxx_*/PROGRESS.md`, DEC-0053) : lancer `sh scripts/sync-progress.sh --check` avant de lire le `PROGRESS.md` racine, et le synchroniser s'il est en retard ; son bloc « sujets » est alors la vue d'ensemble, une ligne par sujet. Les progrès locaux ne se lisent pas à cette étape. Pour travailler sur un sujet : sa ligne dans `02_sujets/INDEX.md` (de quoi il traite), puis son `PROGRESS.md` (où il en est), puis ses notes et documents seulement si nécessaire.

Une fois par session, avant de proposer l'itération (jamais si la séance interdit le réseau : le contrôle est reporté, sans tentative) : vérifier la version de la méthode (`sh scripts/check-update.sh`, DEC-0039). Silence total si le réseau manque ou si le projet est à jour ; en cas de retard, l'annoncer en une phrase et proposer le Mode 7 de la skill assistant, sans jamais appliquer de mise à jour dans le rituel lui-même.

À chaque reprise : vérifier la paire d'instructions (`sh scripts/check-project.sh --socle`, DEC-0056). Code 0 : silence. Code 2 : proposer l'alignement en expliquant qu'il rend le projet agent-agnostique (une seule source de règles, lue par tous les agents), et offrir la sortie « si tu ne veux plus que je te le propose, dis-le ». Code 3 : l'utilisateur a refusé pour la version installée, ne pas reproposer. Un refus explicite se consigne par `sh scripts/check-project.sh --socle-refus` dans `.myprojectos/preferences`, lu par tous les agents ; il tombe à la mise à jour suivante de la méthode.

### Pendant

- Répondre d'abord à la demande de l'utilisateur ; la tenue des fichiers Core suit, jamais avant la réponse (DEC-0035).
- Mettre à jour `PROGRESS.md` après toute avancée significative. Sur un sujet : le `PROGRESS.md` du sujet, en-tête compris (`etat`, `prochaine_action`, `statut`, `derniere_maj`) ; le parent n'en porte qu'une projection générée, jamais éditée à la main.
- Logger les changements notables dans `CHANGELOG.md`.
- Documenter les décisions structurantes dans `DECISIONS.md`.

### En fin de session

- Produire d'abord un résumé : fait / reste / décisions / risques / prochaine action.
- Mettre à jour ensuite tous les fichiers Core concernés — jamais l'inverse (DEC-0035). Si des sujets existent : `sh scripts/sync-progress.sh` après le progrès du sujet (le hook Claude Code l'a normalement déjà fait). Puis, comme à chaque reprise, `sh scripts/check-project.sh --progres` : code 2, compaction à proposer ; code 3, refus consigné (DEC-0057).

## Règles immuables

- `PROGRESS.md` est l'état actuel, jamais un journal, et se remplace au lieu de s'empiler : un fait qui change se réécrit à sa place, on renvoie à une entrée `CHG-` sans la raconter, ce qui est fait sort à la clôture. On retire ce qui est dépassé, jamais ce qui est seulement ancien. Budget indicatif de 20 Ko, signal jamais bloquant ; compaction proposée à la reprise, à la clôture et après une mise à jour de la méthode, validée par l'humain (DEC-0057, procédure dans la skill `my-project-os`). Son bloc d'en-tête est tenu à jour à chaque modification du fichier. Un `PROGRESS.md` de sujet suit la même règle sur son périmètre ; le bloc « sujets » du parent est généré, jamais édité à la main (DEC-0053).
- `CHANGELOG.md` est un historique utile, valable aussi pour les projets Life, pas seulement technique.
- `DECISIONS.md` ne contient que des décisions structurantes, au format `DEC-XXXX` (contexte, options, choix, raison, conséquences).
- `PREUVES.md` (Life) relie chaque affirmation à un document source (`P-XXXX`).
- `STACK_VALIDATION.md` (Code) est obligatoire et validé avant la première ligne de code.

## Actions nécessitant une validation humaine

Trois catégories d’écriture (DEC-0067) : **technique** (état de l’accueil, marqueurs, métadonnées de progression, sans fait ni choix), automatique ; **brouillon** (fichier neuf sur demande explicite de création ; un brouillon existant ne se remplace pas, pendant ou après l’accueil) ; **durable** (préférences, décisions, cadrage, informations métier, engagements, documents validés, changements substantiels des registres métier), après présentation et accord. Tout texte nouveau dans `TASKS.md` se montre avant écriture (DEC-0069) ; cocher, déplacer ou retirer reste direct.

Liste Core, valable pour tout projet (source : `templates/core/AGENTS.md`, DEC-0050) :

- Suppression massive de fichiers ou de dossiers.
- Réorganisation de l'arborescence du projet.
- Modification de fichiers de configuration critiques.
- Toute action affectant un système partagé ou distant (push, déploiement).
- Toute action juridique ou administrative sensible.

L'extension Code ajoute : changement de stack technique (gate `STACK_VALIDATION.md`).

L'agent propose et explique ; l'humain tranche.

## Boucle de correction gouvernée

Une friction rencontrée sur le terrain peut rester une correction locale, ou devenir une règle du système. Sans échelle explicite, les deux dérives se produisent : soit chaque incident est promu en règle globale, soit une leçon utile reste enfouie dans un projet et le problème se reproduit ailleurs.

L'échelle a cinq crans, du plus souple au plus ferme :

```text
correction locale        le problème est réglé là où il s'est produit, rien d'autre
  → RETEX                la leçon est réutilisable hors de ce projet
  → procédure            le geste est répétable : runbook, gabarit, section de doc
  → skill                l'agent doit l'appliquer de lui-même dans plusieurs contextes
  → hook / check         la règle ne doit plus dépendre de la bonne volonté de l'agent
```

On ne saute pas de cran sans raison. Un incident unique ne justifie pas un hook ; un problème qui se reproduit sur trois projets ne se contente pas d'un RETEX.

### Ce qu'exige la montée d'un cran

Chacun de ces cinq points doit être renseigné, sinon la promotion n'est pas instruite :

1. **Fréquence ou impact** qui justifie la généralisation (combien de fois, quelle gravité).
2. **Preuve du problème réel**, vérifiée par exécution, pas déduite d'une possibilité technique.
3. **Périmètre** concerné : quels types de projet, quels agents, quelles versions.
4. **Faux positifs et effets de bord** attendus.
5. **Décision humaine**, plus le test et le rollback associés.

Ces exigences sont celles du gate d'évolution de la méthode (`DECISIONS.md`, `CHANGELOG.md`, `VERSION`), appliquées à un cas particulier : la promotion d'une leçon.

### Le RETEX comme surface

Un **RETEX** consigne une friction vécue et ce qu'elle apprend au système, au format « problème → correction locale → évolution générique attendue ». Il vit dans `RETEX/` du dépôt méthode. Un projet n'a pas de `RETEX/` obligatoire : il remonte au dépôt méthode ce qui dépasse son propre cas.

Un RETEX porte un **statut à valeurs fermées**, en tête de fichier :

| Statut | Sens |
|---|---|
| `ouvert` | leçon consignée, aucune évolution générique instruite à ce jour |
| `en-cours` | évolution décidée, propagation entamée mais incomplète |
| `integre` | évolution appliquée au canon ; **exige** une référence `DEC-XXXX` ou `CHG-YYYYMMDD-HHMM` |
| `rejete` | généralisation refusée ; **exige** une référence expliquant le refus |
| `hors-canon` | le constat vaut, mais il relève d'un autre système (infrastructure, projet tiers) |

Un RETEX fermé (`integre`, `rejete`, `hors-canon`) sans référence est une impasse : plus personne ne sait si la leçon a été traitée ou oubliée. `check-project.sh` le signale, section « RETEX ».

### Le refus se consigne, il ne se repropose pas

Un refus de généralisation est une réponse, pas une absence de réponse. Il se consigne (statut `rejete` avec sa raison, ou entrée `DEC-XXXX` si le refus est structurant) et l'agent ne le remet plus sur la table à chaque session. Prolongement direct du principe 12 et de DEC-0033.

### Ce qui reste interdit

- Aucune écriture automatique dans une surface du système depuis une réponse de modèle. Une leçon est proposée, jamais appliquée d'autorité.
- Aucun nouveau registre créé par réflexe : `RETEX/`, `DECISIONS.md`, les procédures, les skills et les hooks couvrent déjà les cinq crans. Un registre supplémentaire ne s'envisage qu'après plusieurs RETEX démontrant un défaut de repérage réel.

## Extension Knowledge

L'extension `knowledge` ajoute une couche documentaire progressive dans `docs/` quand un projet devient trop dense pour être repris uniquement par les fichiers sacrés.

Règles :

- Pour une demande métier, `SUJETS.md` (racine) est lu avant `docs/INDEX.md` : il route les alias utilisateur vers le sujet canonique et sa **source fraîche prioritaire**, qui prime sur toute synthèse.
- `docs/INDEX.md` est le point d'entrée documentaire.
- `docs/kb_governance.md` définit les niveaux, la navigation, le frontmatter standard, les budgets de taille et les règles anti-dérive.
- Le niveau global est lu avant les domaines ; les détails sont lus uniquement si l'action l'exige.
- Avant modification, l'agent liste les composants impactés, les composants explicitement non impactés, les dépendances transverses et les documents à mettre à jour.
- Understand-Anything et les graphes sont des aides de visualisation, jamais des sources de vérité.

Structure de référence : `structures/knowledge-tree.md`. Templates : `templates/extensions/knowledge/`.

## Synchronisation Mac / VPS

Le dossier des projets est synchronisé par **Syncthing** (marqueurs `.stfolder` / `.stignore`). Le projet courant est le dossier de travail contenant un `PROJECT.md`. Lancé à la racine du dossier de projets, l'agent liste les projets et demande lequel reprendre.

## Index global multi-projets

Le système répond à « où en est ce projet ? » via `PROGRESS.md`. Pour « où en sont tous mes projets ? », `scripts/build-index.sh` régénère un `INDEX.md` à la racine du dossier de projets.

```sh
sh <REPO>/scripts/build-index.sh [racine]   # défaut : dossier courant
```

Il scanne les sous-dossiers directs, lit le frontmatter de chaque `PROGRESS.md` (projet, type, statut, derniere_maj, prochaine_action, prochaine_echeance) et produit un tableau trié par date de mise à jour. L'`INDEX.md` est un fichier régénéré, jamais édité à la main, et il vit à la racine du dossier de projets (hors du repo méthode).

## Versioning de la méthode

La méthode est versionnée en `MAJEUR.MINEUR.CORRECTIF` (fichier `VERSION` du repo méthode, politique dans `docs/versioning.md`). Chaque projet inscrit la version utilisée dans le frontmatter de `PROJECT.md` (`version_methode`). `check-project.sh` vérifie l'alignement local, `check-update.sh` détecte une version publiée plus récente ; la migration (`--update-method`) reste une décision humaine.

## Archivage

Quand `CHANGELOG.md` ou un registre devient long, les entrées anciennes sont déplacées vers `99_archive/CHANGELOG-YYYY.md`. `PROGRESS.md` reste court par nature.
