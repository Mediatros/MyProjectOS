# Cycle de vie et cycle de travail — MyProjectOS

De la création à l'archivage, les étapes par lesquelles passe un projet, et le rythme d'exécution qui le fait avancer : une tâche par itération, clôture, contexte vidé, reprise à froid. Ce document est la source unique pour les deux sujets : le cycle de travail, auparavant documenté séparément, est fusionné ici.

## 1. Création

Un projet naît à partir des templates, posés par `scripts/init-project.sh` (ou en une commande via `install.sh`, voir `README.md`). On choisit son **type** (Core, Life, Code ou Hybrid), ce qui détermine les extensions activées.

- Les cinq fichiers sacrés Core sont copiés depuis `templates/core/`, avec la paire `AGENTS.md` (rituels de session, garde-fous, frontière des fichiers sacrés) + `CLAUDE.md` (la seule ligne `@AGENTS.md`).
- Les templates des extensions choisies sont ajoutés (Life, Code, ou les deux pour Hybrid) ; l'extension Code ajoute sa propre section dans `AGENTS.md` au lieu d'un fichier séparé.
- L'extension `knowledge` ne s'active que si le projet a assez de documentation pour justifier une navigation par niveaux et une analyse transverse.
- Les dossiers numérotés sont créés à la demande, au moment où ils servent.
- La skill assistant (`templates/skills/my-project-os/SKILL.md`) est installée dans `98_configuration/skills/`, et les hooks d'enforcement dans `.claude/hooks/` (voir `docs/enforcement.md`).
- Une copie de `scripts/check-project.sh` et une empreinte `VERSION` figée sont posées dans le projet : il reste auto-vérifiable même si le repo méthode disparaît ensuite.
- `PROJECT.md` reste à renseigner (pourquoi, périmètre, objectifs, critères de réussite) : lui seul ne peut pas être automatisé.

Sur un projet déjà peuplé (« bordélique » ou partiellement structuré), `--into-existing` greffe les fichiers manquants sans écraser l'existant. L'adoption complète (inventaire en lecture seule, classification, proposition de mapping, validation humaine, réorganisation) est décrite dans `docs/INSTALL-AGENT.md`, méthode 2.

## 2. Travail

Le cœur de la vie du projet. À chaque session, les rituels de `docs/governance.md` s'appliquent : lecture des fichiers sacrés au démarrage, mises à jour pendant, clôture en fin de session.

L'information se range selon la frontière des fichiers sacrés. Les documents entrants passent par `00_inbox/` puis sont classés.

### Pourquoi ce rythme

La fenêtre de contexte d'un agent est limitée. Quand elle sature, l'agent perd le fil, résume mal, improvise. La méthode ne lutte pas contre cette limite : elle l'organise. Toute l'information durable vit dans les fichiers sacrés, jamais dans la conversation. La conversation est jetable ; les fichiers font foi.

Corollaire : il ne faut jamais avoir besoin de « se souvenir » d'une session précédente. Si une reprise à froid échoue, ce n'est pas la mémoire qui a manqué, c'est `PROGRESS.md` qui n'a pas été tenu.

### L'itération

```text
reprendre → exécuter UNE tâche → clôturer → vider le contexte → recommencer
```

1. **Reprendre.** Lire les fichiers sacrés dans l'ordre (`PROJECT.md`, `PROGRESS.md`, `TASKS.md`, `CHANGELOG.md`, `DECISIONS.md`), produire l'état, puis prendre **une seule** tâche : celle de `prochaine_action` dans l'en-tête de `PROGRESS.md`, ou la première tâche « En cours » de `TASKS.md`.
2. **Exécuter.** La tâche, rien que la tâche. Une découverte en cours de route (bug, idée, tâche manquante) se **note dans `TASKS.md`** et ne détourne pas l'itération en cours.
3. **Clôturer.** Mettre à jour `PROGRESS.md` (état réel + bloc d'en-tête : `derniere_maj`, `prochaine_action`), ajouter l'entrée `CHG-` dans `CHANGELOG.md`, consigner les `DEC-` éventuelles, cocher la tâche dans `TASKS.md`. Produire le résumé : fait / reste / décisions / risques / prochaine action.
4. **Vider le contexte.** `/clear` côté Claude Code, fin de session ailleurs. Ce geste n'est pas une perte : si la clôture est faite, rien d'utile ne vit dans la conversation.
5. **Recommencer.** La reprise à froid suivante doit retomber exactement sur la prochaine action.

### Règles de découpage d'une tâche

Une tâche de `TASKS.md` est bien découpée si :

- elle **tient dans une itération** (une session de travail, sans saturer le contexte) ;
- elle porte un **critère de succès vérifiable**, pas une intention :
  - « corriger le bug » → « écrire un test qui reproduit le bug, puis le faire passer » ;
  - « ajouter une validation » → « les entrées invalides X, Y, Z sont rejetées avec un message » ;
  - « rédiger le courrier » → « courrier relu, daté, classé dans `04_deliverables/` » ;
- elle est **autonome** : on peut la commencer après un `/clear` sans rouvrir la précédente.

Si une tâche ne remplit pas ces conditions, la découper en `Tx.y` **avant** de commencer, pas en cours de route.

Signaux qu'une tâche est trop grosse : plusieurs décisions structurantes surgissent en la traitant ; elle touche plusieurs domaines à la fois ; sa description contient « et » plus de deux fois ; on ne sait pas dire quand elle sera finie.

### Signaux de clôture

L'agent propose la clôture (il n'attend pas que l'humain y pense) quand :

- la tâche en cours est **terminée et vérifiée** ;
- la conversation devient longue et la tâche suivante peut repartir à froid ;
- le sujet change (une autre tâche, un autre projet) ;
- une action sensible attend une validation humaine qui n'arrivera pas dans la session.

Enchaîner une deuxième tâche dans la même fenêtre est l'exception (deux tâches minuscules et liées), jamais le réflexe.

### Ce que garantit le rythme

- **Reprise fiable** : n'importe quel agent (Claude Code, Codex, Hermès), sur n'importe quelle machine, repart des fichiers.
- **Pas de dérive de périmètre** : ce qui n'est pas la tâche de l'itération va dans `TASKS.md`, pas dans l'exécution.
- **Traçabilité** : chaque itération laisse une entrée `CHG-` ; les choix laissent des `DEC-`.
- **Contexte toujours frais** : l'agent travaille en début de fenêtre, là où il est le plus fiable.

## 3. Reprise

Une reprise est un démarrage de session sur un projet existant, éventuellement après une longue interruption ou un changement d'agent (Claude Code ↔ Hermès). Le principe **reprise à froid** garantit qu'aucun historique de conversation n'est nécessaire : tout est dans les fichiers.

## 4. Décision

Quand un choix structurant se présente, l'agent éclaire (options, avantages, inconvénients, recommandation) avant de laisser l'humain trancher. La décision retenue est consignée en `DEC-XXXX` dans `DECISIONS.md`.

## 5. Archivage

Quand un projet est clôturé, son statut passe à `clôturé` dans l'en-tête de `PROGRESS.md` et `PROJECT.md`. Les éléments obsolètes vont dans `99_archive/`. Le projet reste lisible et repris à froid si besoin.

Même cycle pour un **sujet** d'un projet organisé par sujets (DEC-0053) : réglé, il passe en `clos` dans l'en-tête de son `PROGRESS.md` et reste visible sur la ligne « Sujets clos » du parent ; après 30 jours, le contrôle propose l'archivage, et sur accord humain `sh scripts/sujet.sh archive Sxx` déplace le dossier vers `99_archive/02_sujets/`. Un sujet clos n'a pas vocation à rester dans `02_sujets/`.

## Le cas Hybrid

Un projet **Hybrid** active simultanément les extensions Life et Code. Cas typique : un sujet à la fois réel et logiciel, par exemple un litige qui débouche sur un outil, ou une activité administrative pilotée par un logiciel. Les fichiers des deux extensions cohabitent à la racine ; aucun ne se substitue à un fichier sacré Core.

## Le cas Knowledge

L'extension **Knowledge** est optionnelle et transverse : elle peut s'ajouter à Life, Code ou Hybrid quand la documentation devient assez dense pour nécessiter `docs/INDEX.md`, `docs/kb_governance.md`, des niveaux `01_global/`, `02_domains/`, `03_details/`, des runbooks et des plans.

Elle sert à naviguer, analyser les dépendances et limiter la dérive documentaire. Elle ne remplace pas les fichiers sacrés Core et ne transforme pas le projet en wiki généraliste.

## Voir aussi

- `docs/governance.md` — rituels de session et frontière des fichiers sacrés.
- `docs/INSTALL-AGENT.md` — création sur dossier vierge et adoption d'un projet existant.
- `docs/memoire-agent.md` — la reprise à froid et les cinq couches de mémoire.
- `templates/skills/my-project-os/SKILL.md` — la skill qui applique ce rythme (modes reprise et clôture).
