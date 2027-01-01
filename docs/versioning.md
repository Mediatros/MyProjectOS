# Versionnement de la méthode — MyProjectOS

> Comment MyProjectOS (la méthode) se numérote, et comment un projet sait s'il suit une version à jour.
> Cette page parle de la version de **la méthode**, pas de la version d'un projet ni d'un logiciel.

## Pourquoi une version

La méthode évolue : on change une règle, on ajoute une extension, on renomme un format (par exemple le passage des dates françaises au format anglais `YYYY-MM-DD`). Sans numéro de version, impossible de savoir si un projet créé il y a deux mois suit encore les règles actuelles.

Le versionnement répond à deux questions :

- **Dans quelle version de la méthode suis-je ?** → le fichier `VERSION` à la racine du dépôt.
- **Ce projet est-il à jour avec la méthode ?** → `scripts/check-project.sh` compare l'empreinte du projet à la version courante.

## La source de vérité : le fichier `VERSION`

Un seul fichier à la racine, contenant une seule ligne, par exemple :

```
0.1.0
```

C'est la version courante de la méthode. Tout le reste (scripts, estampille des projets) lit ce fichier. On ne maintient le numéro qu'à un seul endroit.

## Le format : `MAJEUR.MINEUR.CORRECTIF`

Trois nombres séparés par des points. Chacun a un sens précis.

| Partie | Exemple | Quand on l'incrémente |
|---|---|---|
| **MAJEUR** | `1.x.x` → `2.0.0` | Rupture. La structure des fichiers sacrés change, un format devient incompatible. Les anciens projets doivent **migrer**. |
| **MINEUR** | `0.4.x` → `0.5.0` | Ajout compatible. Nouvelle extension, nouvelle règle, nouveau script. Rien ne casse dans les projets existants. |
| **CORRECTIF** | `0.5.0` → `0.5.1` | Détail. Correction de formulation, précision d'un template, correction de script. Aucun impact de fond. |

Règle simple : **est-ce qu'un projet déjà créé risque de devenir non conforme ?** Si oui, c'est un MAJEUR. Si on ajoute sans rien casser, c'est un MINEUR. Si on ne fait que corriger ou préciser, c'est un CORRECTIF.

### Le cas du `0.x`

Tant que le premier nombre est `0`, la méthode est considérée comme **encore en construction** : on s'autorise des ajustements plus libres entre versions mineures. Le passage à `1.0.0` marquera le moment où la méthode est jugée stable (après le banc d'essai sur un vrai projet).

## Une release

Une **release** est une version figée. La marquer signifie :

1. mettre à jour le fichier `VERSION` avec le nouveau numéro ;
2. ajouter la ligne correspondante dans la section « Releases » du `CHANGELOG.md` de la méthode (ce que la version apporte, en clair) ;
3. poser un tag git `vX.Y.Z` sur le commit (`git tag v0.1.0`), pour retrouver l'état exact plus tard.

Le `CHANGELOG.md` garde le détail daté des changements (`CHG-YYYYMMDD-HHMM`) ; la section « Releases » les regroupe sous un numéro de version lisible.

## L'empreinte dans chaque projet

Quand `scripts/init-project.sh` crée un projet, il inscrit la version de la méthode utilisée dans le frontmatter de `PROJECT.md` :

```yaml
methode: my-project-os
version_methode: 0.1.0
```

Le projet sait ainsi sur quelle version de la méthode il est né. Cette empreinte ne change pas toute seule : elle ne bouge que si on décide de migrer le projet vers une version plus récente de la méthode.

## Le check d'alignement

`scripts/check-project.sh` lit `version_methode` dans le `PROJECT.md` du projet, le compare au `VERSION` de la méthode installée, et répond :

- **à jour** : `[ok] suit MyProjectOS v0.1.0 (version courante)` ;
- **en retard** : `[!] suit MyProjectOS v0.1.0, version courante v0.2.0 : voir les changements dans le CHANGELOG de la méthode` ;
- **sans empreinte** : `[!] projet sans empreinte de version (créé avant le versionnement)`.

Le check informe, il ne migre rien et ne bloque rien. La mise à jour d'un projet vers une version plus récente reste une décision humaine.

## La détection de mise à jour : `check-update.sh`

`check-project.sh` compare le projet à sa copie locale de la méthode ; `check-update.sh` (copié lui aussi dans chaque projet) compare le projet à la **dernière version publiée** sur GitHub. Il lit `version_methode`, interroge le dépôt distant (fichier `VERSION` brut, ou tags `vX.Y.Z` en repli), puis :

- affiche les apports de chaque version plus récente (section « Releases » du CHANGELOG distant) ;
- liste les artefacts méthode locaux qui seraient remplacés (d'après `.myprojectos/manifest`) ;
- indique la commande d'application.

Il n'applique jamais rien lui-même. Codes de sortie : `0` à jour, `10` mise à jour disponible, `1` erreur.

### Qui déclenche la détection, et pourquoi ce n'est pas `check-project.sh`

Deux scripts vivent dans chaque projet et il ne faut pas les confondre.

| | `check-project.sh` | `check-update.sh` |
|---|---|---|
| Regarde | les fichiers du projet, entre eux | le dépôt méthode, en amont |
| Réseau | jamais | oui (`curl`, repli `git ls-remote`) |
| Sur la version, répond à | « mon empreinte et mes artefacts sont-ils cohérents ? » | « une version plus récente existe-t-elle ? » |

`check-project.sh` compare `version_methode:` de `PROJECT.md` au fichier `VERSION` du projet. Ces deux valeurs sont posées ensemble à l'installation et rafraîchies ensemble par `--update-method` : elles ne divergent que si une mise à jour a été interrompue. **Ce contrôle ne peut donc pas détecter un retard**, et il ne prétend plus le faire.

C'est le **rituel de reprise** qui déclenche la détection : l'étape 3 du Mode 1 de la skill assistant lance `check-update.sh` une fois par session, avant de proposer l'itération. Sans réseau, le script le dit et sort en `0` : la reprise n'est jamais ralentie ni bloquée. En cas de retard, l'agent l'annonce en une phrase et propose le Mode 7 ; il n'applique jamais rien de lui-même.

Historique : jusqu'à la v0.20.0, aucun de ces deux mécanismes n'était branché. Le Mode 7 attendait un avertissement de `check-project.sh` qui ne pouvait pas se produire, et `check-update.sh` n'était lancé que si quelqu'un y pensait. Quatre projets ont accumulé jusqu'à neuf versions de retard, chacun s'entendant répondre « version courante » par son propre contrôle. Voir DEC-0039.

## Le manifest des artefacts méthode

`init-project.sh` pose `.myprojectos/manifest` dans chaque projet : la liste des fichiers qui appartiennent à la **méthode** (hooks, skill, `check-project.sh`, `check-update.sh`, `check-secrets.sh`, `check-iteration.sh`, `close-onboarding.sh`, `sync-progress.sh`, `sujet.sh`, `apercu-document.sh`, `VERSION`, et `hook-pre-git.sh` là où il est posé) avec la version d'origine. Le câblage des hooks dans `.claude/settings.json` est hors manifest mais refait par `--update-method` (fusion sans écrasement) : un hook ajouté par une version est câblé sur le projet existant. Cette frontière est déterministe : une mise à jour ne remplace que les fichiers du manifest, jamais le contenu du projet (fichiers sacrés, documents, code).

La skill assistant comprend trois artefacts suivis dans `98_configuration/skills/my-project-os/` — `SKILL.md` et ses guides `accueil.md` et `personnalisation.md`. La mise à jour sauvegarde les fichiers existants puis installe les trois. Les fiches de personnalisation de `01_context/` sont du contenu du projet : jamais au manifest, jamais touchées. Elle laisse intact le point de reprise de l’entretien dans `PROGRESS.md`. Un projet existant reçoit le guide sans relance automatique. En revanche, les deux liens symboliques qui l'offrent à Claude Code (`.claude/skills/my-project-os`) et à Codex (`.agents/skills/my-project-os`) sont **hors manifest** : ils sont recréés de façon idempotente par une étape dédiée du script, au même titre que les hooks. `97_gouvernance/README.md` est lui aussi hors manifest : posé une seule fois par `--update-method`, au franchissement du seuil de version `0.29.0`, jamais recréé ensuite.

À partir de la v0.36.0, `--update-method` livre `scripts/close-onboarding.sh`. Un fichier local de même nom, non géré par la méthode, est conservé et reste hors manifest : la commande de la méthode n'est alors pas installée et ce fichier ne doit pas être pris pour elle. Un ancien `AGENTS.md` n'est pas réécrit : ses consignes peuvent donc ignorer la commande. Détail : [enforcement](enforcement.md#clore-laccueil--close-onboardingsh).

## Aperçu, sauvegarde et retour arrière

`init-project.sh <chemin-projet> --apercu` calcule la mise à jour et ne l'écrit pas : ajouts, remplacements, retraits, liens, fichiers du projet conservés et points à voir. Il passe par les mêmes contrôles et le même plan que l'application.

- **Fichiers propres au projet** : un fichier qui porte le nom d'un artefact sans son en-tête (ou un `VERSION` qui ne contient pas la version installée), comme tout lien symbolique à cet emplacement, est conservé, signalé et hors manifest. La fonction correspondante de la méthode n'est alors pas disponible. Un fichier de la méthode modifié à la main reste un artefact : il est remplacé, après sauvegarde.
- **Liens** : un lien qui ferait écrire hors du projet arrête la mise à jour avant toute écriture.
- **`AGENTS.md`** : jamais modifié. S'il précède la version, le fragment exact est affiché. Refus durable : `sh scripts/check-project.sh --refus "compléter AGENTS.md" .`, puis montrer et appliquer par `accord.sh`
- **Seconde mise à jour** : sans changement à appliquer, rien n'est écrit, sauvegarde comprise.
- **Retour arrière** : chaque mise à jour crée un dossier de sauvegarde neuf avec `RESTAURATION.sh`, à lancer depuis la racine, dans un terminal normal (`sh 99_archive/methode-avant-vX.Y.Z/RESTAURATION.sh`). Il remet les fichiers remplacés ou retirés, retire les ajouts et rétablit la ligne `version_methode`. L'état courant des fichiers concernés est d'abord copié dans `avant-restauration/`. S'il existe plusieurs sauvegardes, commencer par la plus récente.

## Runbook : mettre à jour un projet

1. **Détecter** : `sh scripts/check-update.sh` depuis la racine du projet.
2. **Auditer** : lancer l'aperçu (`--apercu`), lire ce que les nouvelles versions apportent et les changements annoncés. En cas de saut MAJEUR, lire aussi le `CHANGELOG.md` du dépôt méthode (les ruptures y sont détaillées).
3. **Valider** : décision humaine. Rien ne s'applique sans elle.
4. **Appliquer**, depuis un terminal normal (refusé dans le bac à sable de Claude Code, DEC-0068) :
   ```sh
   curl -fsSL https://raw.githubusercontent.com/Mediatros/MyProjectOS/main/install.sh \
     | sh -s -- <chemin-projet> --update-method
   # ou, depuis un clone local du repo méthode :
   sh <REPO>/scripts/init-project.sh <chemin-projet> --update-method
   ```
   Les anciens artefacts sont sauvegardés dans `99_archive/methode-avant-vX.Y.Z/` avant remplacement ; l'empreinte `version_methode` et le manifest sont mis à jour. Un projet dont un sujet n'a pas de `PROGRESS.md` local s'arrête ici avec le code 3, avant toute écriture : voir `docs/migration-progres-locaux.md` (DEC-0058).
5. **Vérifier** : `sh scripts/check-project.sh` doit rester sans bloquant.
6. **Consigner** : entrée `CHG-` dans le `CHANGELOG.md` du projet (« migration méthode vX.Y.Z → vX.Y.Z »).

## Runbook : migrer un projet né avant le versionnement

Pour un projet sans empreinte `version_methode` (signalé par les deux checks) :

1. Lancer `sh <REPO>/scripts/check-project.sh <chemin-projet>` et corriger les écarts de structure signalés (fichiers sacrés manquants, dates hors format).
2. Greffer les fichiers manquants sans rien écraser : `init-project.sh <chemin-projet> --into-existing` (+ flags d'extension du projet).
3. Passer en artefacts courants : `init-project.sh <chemin-projet> --update-method` (pose aussi `version_methode` et le manifest).
4. Consigner la migration dans le `CHANGELOG.md` du projet, relancer le check.

## Procédure pour publier une nouvelle version

La méthode est développée dans un atelier privé et publiée sur une vitrine publique générée (DEC-0048) : les étapes 1 à 6 se font dans l'atelier, les étapes 7 et 8 produisent et publient la vitrine.

1. Décider la partie à incrémenter (MAJEUR / MINEUR / CORRECTIF) selon la règle ci-dessus.
2. Écrire le nouveau numéro dans **trois** endroits, toujours ensemble : `VERSION`, le champ `version_methode` de `PROJECT.md`, et la ligne « Version courante : **X.Y.Z** » de `README.md` (le dépôt méthode n'est pas un projet installé : `--update-method` ne s'applique pas à lui-même). `publish-mirror.sh` réaligne le README à l'export, mais ne corrige pas la source : un README d'atelier laissé en arrière est un numéro faux affiché pendant tout le cycle de développement.
3. Ajouter une entrée datée dans `CHANGELOG.md` (`CHG-`) : c'est le registre privé, avec la preuve terrain (projet concerné, mesures, RETEX). Puis une ligne dans la section « Releases », **rédigée pour la vitrine** : c'est le texte que `check-update.sh` montre aux projets et le corps du commit public.
   - Destinataire : quelqu'un qui découvre ou utilise la méthode (client, recruteur, adoptant), pas nous.
   - Contenu : le mécanisme concerné et ce que ça change pour lui ; renvoi `DEC-` si structurant. Style libre, une ligne, phrases courtes.
   - Interdits : nom de projet, de personne ou de RETEX, chemin de machine, mesure terrain (tout cela vit dans le `CHG-`). `publish-mirror.sh` refuse la publication s'il en trouve.
   - Format conservé : `- **vX.Y.Z** — YYYY-MM-DD — texte` (c'est ce que `check-update.sh` lit).
4. Si le choix est structurant, le consigner dans `DECISIONS.md` (`DEC-`).
5. **Revue de la présentation publique** : relire `README.md` et les docs touchées par la version avec une seule question, « est-ce lisible et présentable tel quel par un tiers ? ». Mettre à jour ce qui ne l'est plus (fonctionnalité nouvelle absente du README, doc qui décrit un ancien comportement). Cette étape fait partie de la release, elle n'est pas optionnelle.
6. Commiter et pousser sur l'atelier. Identité de contribution : celle du titulaire du dépôt, sans trailer (DEC-0049). **Attendre le verdict de la CI** : `gh run watch --exit-status`. Un push n'est pas une publication tant que le run n'est pas vert ; un commit `docs:` peut casser le lint (CHG-20260823-0840). Poser le tag une fois le run vert : `git tag vX.Y.Z && git push origin vX.Y.Z`, pour ne jamais avoir à déplacer un tag déjà poussé.
7. `sh scripts/publish-mirror.sh` : export de l'allowlist, substitutions, contrôles bloquants (termes interdits, secrets, exemples, ligne Releases présente), commit (sujet `vX.Y.Z`, corps = ligne Releases) et tag sous l'identité de `.myprojectos/publish/author.txt`, dans un clone temporaire de la vitrine. Le script s'arrête avant le push et affiche les commandes.
8. Relire le diff, pousser la vitrine, créer la release GitHub avec le fichier de notes produit par le script (`gh release create vX.Y.Z --repo Mediatros/MyProjectOS --title "vX.Y.Z" --notes-file …`). Le README de la vitrine reçoit son numéro de version à l'export : ne pas l'éditer à la main.
