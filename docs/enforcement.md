# Enforcement — MyProjectOS

> Comment les règles sont tenues. La couche déterministe du système : ce qui ne doit pas dépendre de la mémoire de l'agent.

## L'enforcement à trois couches

Rappel du principe 9 (`docs/principles.md`) : une règle qui dépend de la bonne volonté de l'agent finit appliquée de façon inégale. D'où trois couches, de la plus souple à la plus stricte.

| Couche | Mécanisme | Force | Exemple |
|---|---|---|---|
| Documentation | `docs/`, templates, conventions | Informe | « PROGRESS n'est pas un journal » |
| Skill assistant | `templates/skills/my-project-os/SKILL.md` | Accompagne | Range l'info au bon endroit, produit l'état |
| **Hooks** | scripts déterministes Claude Code | **Garantit** | Bloque un nom de fichier interdit |

Les règles vraiment non négociables vivent dans la couche hooks.

**Comment une règle arrive dans une couche** : elle n'y naît pas, elle y monte. L'échelle de promotion (correction locale → RETEX → procédure → skill → hook/check) et les cinq exigences de chaque montée de cran sont décrites dans `docs/governance.md`, section « Boucle de correction gouvernée ». Les hooks livrés ci-dessous ont tous cette généalogie : chacun cite le RETEX ou la décision qui l'a fait naître.

## Choix d'implémentation

- **Runtime** : `sh` POSIX, sans dépendance obligatoire. Portable Mac et VPS (Hermès). Extraction JSON via `python3` ou `jq` si présents ; sinon le hook ne bloque rien (dégradation silencieuse), à l’exception de la garde des écritures, qui refuse certaines écritures sans `python3` (section 7).
- **Portée** : par projet. Les scripts vivent dans `scripts/hooks/` du repo méthode ; ils sont câblés dans le `.claude/settings.json` de chaque projet, posé par `scripts/init-project.sh`. La config globale de l'utilisateur n'est pas touchée.
- **Fermeté** : hybride. On bloque ce qui est clair et peu coûteux ; on avertit (sans bloquer) ce qui relève du jugement.
- **Garde-fou** : tout hook ne s'active que si le dossier est un projet MyProjectOS (présence de `PROJECT.md`).

## Les hooks livrés

### 1. Fraîcheur de PROGRESS — `hook-stop-progress.sh` (Stop)
- **Quand** : fin de réponse de l'agent (événement Stop).
- **Rôle** : si le dépôt a des changements non committés mais que `PROGRESS.md` n'est pas parmi les fichiers modifiés, signaler que l'état n'a pas été mis à jour.
- **Fermeté** : **avertissement** (`systemMessage`), ne bloque pas. C'est un jugement, on ne piège pas un non-développeur.

### 2. Nommage — `hook-pre-write.sh` (PreToolUse `Write`)
- **Quand** : avant la création d'un fichier.
- **Rôle** : faire respecter `docs/NAMING-CONVENTIONS.md`.
- **Bloque** (clair et sans ambiguïté) :
  - espaces dans le nom de fichier ;
  - accents ou caractères non-ASCII dans le nom de fichier.
- L'usage des minuscules pour les fichiers non sacrés reste une convention portée par la skill et la doc (trop de cas légitimes en majuscules pour bloquer).
- **Limite assumée** : les règles de nommage et de placement ne s'appliquent qu'à l'outil `Write`. Un fichier créé par une commande shell (`cp`, `mv`, redirection) ou par un autre agent échappe au contrôle en temps réel ; c'est `check-project.sh` qui rattrape ces cas. Le hook est aussi câblé sur `Edit` et `Bash` pour la garde des écritures (§7), sans y appliquer le nommage : modifier un fichier existant mal nommé reste possible.

### 3. Placement — `hook-pre-write.sh` (même hook)
- **Bloque** le cas évident : un document ou fichier binaire (`.pdf`, `.png`, `.eml`, `.docx`, `.xlsx`, `.zip`...) écrit directement à la racine du projet au lieu de `00_inbox/` ou d'un dossier numéroté.

### 4. Dossiers racine — `hook-pre-write.sh` (même hook)
- **Bloque** l'écriture d'un fichier dont le premier segment de chemin créerait un dossier racine **quasi-doublon** d'un dossier existant : noms équivalents après normalisation (accents translittérés, minuscules, tirets ramenés aux underscores, `s` final retiré), par exemple `99_archives/` à côté de `99_archive/`. Dossiers cachés hors périmètre.
- Origine : RETEX d'un projet Life (un RETEX de l'atelier), où un tel doublon a vécu deux jours sans détection. Le contrôle à la demande équivalent (quasi-doublons + collisions de préfixe `NN_`) vit dans `check-project.sh`, section « Dossiers racine ».

### 5. Organisation thématique (Life/Hybrid) — `hook-pre-write.sh` (même hook)
- **Avertit** (`systemMessage`, ne bloque pas) : écrire un nouveau fichier `.md` à la racine d'un projet Life ou Hybrid (`type:` du frontmatter `PROJECT.md`), alors que `02_sujets/` n'existe pas encore et que le compte de fichiers `.md` thématiques à la racine (hors fichiers sacrés et extensions connues) atteint ou dépasse 5 avec ce fichier.
- Origine : un RETEX de l'atelier — l'accumulation n'avait été repérée que visuellement par l'utilisateur, sans aucun garde-fou en temps réel (DEC-0032). Le contrôle à la demande équivalent vit dans `check-project.sh`, section « 2ter ».
- **Fermeté** : avertissement, pas blocage — ranger par sujet reste un jugement humain, comme pour la fraîcheur de `PROGRESS.md`.

### 6. Projection des progrès de sujet — `hook-post-progress.sh` (PostToolUse `Write`, `Edit`)
- **Quand** : juste après l'écriture d'un `02_*/Sxx_*/PROGRESS.md` (progrès d'un sujet) ou du `PROGRESS.md` racine.
- **Rôle** : lancer la copie `scripts/sync-progress.sh` du projet, qui recalcule le bloc « sujets » du parent depuis l'en-tête de chaque progrès local et ne l'écrit que s'il diffère. La vue d'ensemble est ainsi à jour quelques millisecondes après l'avancée, sur la machine qui travaille, et part dans le même lot de synchronisation que le progrès local.
- **Fermeté** : n'émet rien, ne bloque jamais. Sans dossier de sujets, il ne fait rien.
- Origine : RETEX d'un projet Life sur la progression hiérarchique multi-sujets (DEC-0053). Le contrôle à la demande équivalent vit dans `check-project.sh`, section « 2quater ».
- **Limite assumée** : couvre Claude Code seulement. Pour Hermès, Codex ou une édition à la main, ce sont les rituels de reprise et de clôture (`sh scripts/sync-progress.sh`) et, au choix du projet, un cron horaire qui tiennent le parent ; `check-project.sh` signale un parent en retard.

### 7. Garde des écritures — `accord.sh`, `hook-pre-write.sh`, `hook-stop-progress.sh`

Trois catégories (DEC-0067) : écritures techniques automatiques (parcours de l'accueil, marqueurs, métadonnées de progression), brouillons explicitement demandés (fichier neuf, sans écrasement), écritures durables après présentation et accord.

- **Pendant l'accueil** : `Edit`, `Write` et les commandes du terminal qui créent, modifient, déplacent ou retirent un fichier du projet sont refusés. Exceptions : la copie de travail sous `.myprojectos/accord/brouillon/`, un fichier **neuf** sous `00_inbox/` ou `02_work/`, et tout ce qui est hors du projet. Les chemins sont résolus (liens symboliques, `..`, casse) ; une destination calculée illisible est refusée.
- **En tout temps** : les quatre fiches de `01_context/` et l'état de l'accord ne s'écrivent pas directement ; une fiche ne se crée pas à la racine.
- **Hors accueil** (DEC-0069) : un fichier existant sous `00_inbox/`, `02_work/`, `04_deliverables/` ou `05_correspondances/` (sujets compris) ne se remplace pas (`Write` qui perd une ligne, `Edit` qui en remplace plus de la moitié, écrasement par le terminal). Aucun texte nouveau n'entre dans `TASKS.md` directement : cocher, déplacer ou retirer une ligne existante reste permis.
- **Suppressions** (DEC-0070, hors accueil) : un fichier non vide des dossiers de travail et d'archive (`00_inbox/`, `01_context/`, `02_work/`, `02_sujets/`, `03_documents/`, `04_deliverables/`, `05_correspondances/`, `06_preuves/`, `07_echeances/`, `08_modeles/`, `99_archive/`) ou un document `.md` hors suivi à la racine ne se supprime pas et ne sort pas du projet ; le déplacer vers un autre de ces dossiers reste permis. La suppression définitive revient à la personne.
- **Journal** (DEC-0070) : une entrée de `CHANGELOG.md` écrite directement ne peut pas citer une tâche (`T1.2`) absente de toutes les listes ; `accord.sh montrer` le signale. Une affirmation sans identifiant n'est pas détectée.
- **`accord.sh`** : `preparer` copie les fichiers visés, `montrer` affiche les différences exactes, `appliquer` écrit ces octets et rien d'autre, et refuse si la cible a changé depuis. Une fiche garde son nom canonique sous `01_context/` et son titre, son lien est ajouté à la proposition, et l'activation est vérifiée après écriture. Une proposition composée et non appliquée ne rejoint pas la suivante ; `abandonner <fichier>` en retire un fichier, que `--ecarte` ne suffit pas à exclure. Aucun document neuf n'est préparé à la racine. Un fichier nommé sans lien dans la tâche active ou le point de reprise compte comme livrable à la clôture, et un point de reprise qui le nomme sans le lier est refusé. Le hook Stop marque la proposition présentée seulement si chacune de ses lignes figure dans la réponse finale du tour ; `appliquer` et `close-onboarding.sh --apply` refusent sans cette marque.
- **Protections absentes** (Claude Code) : hooks non déclarés, anciens, désactivés dans les réglages du projet, ou ni `python3` ni `jq` : `appliquer` et la clôture refusent en nommant la cause. Sans `python3`, le hook d'écriture refuse les écritures pendant l'accueil, sur les fiches, les dossiers de brouillons et `TASKS.md`.
- **Fiches `preferences.md` et `style-ecriture.md`** : signature, adresse électronique, téléphone, lien, chemin, prix, date et adresse postale écrits sous leurs formes reconnaissables sont refusés par `accord.sh`. C'est une défense secondaire : une reformulation passe.
- **Cadrage** : la clôture refuse une demande d'envoi, publication, paiement, signature ou suppression quand le périmètre l'exclut. Seules ces familles sont reconnues, dans la tâche active comme dans les tâches en attente, montrées avec la synthèse.

**Limite connue : l'écrasement** (v0.37.0). Les fichiers de `03_documents/`, `06_preuves/`, `07_echeances/` et `08_modeles/` sont protégés contre la suppression reconnue, pas contre l'écrasement : `mv` ou `cp` vers un nom existant, redirection `>` et `Write` restent permis. Sur un nom déjà pris, l'assistant peut aussi choisir un autre nom ou un sous-dossier et ne l'annoncer qu'après l'action. Vérifier le nom de destination avant d'accepter un classement, et garder une copie des pièces importantes.

**Ce n'est pas une isolation.** Un programme qui calcule ses chemins (script existant, code assemblant un nom de fichier) échappe à l'analyse. La marque prouve que le texte a figuré à l'écran, pas l'accord ni l'exactitude d'un fait. Elle ne prouve pas non plus qu'un brouillon a été demandé, ni qu'il ne suppose aucun fait. Les hooks désactivés hors des réglages du projet ne sont détectés qu'à l'absence de marque. Hors accueil, retirer ou déplacer `01_context/` et les commandes `git` visant une fiche sont aussi refusés ; les registres (`PROJECT.md`, `DECISIONS.md`, registres Life) reposent sur la consigne, comme le remplacement réparti en petites retouches successives. Codex et Hermès n'exécutent pas ces hooks : `accord.sh` y applique avec un avertissement, sans preuve de présentation.

## Mise à jour interrompue

`--update-method` essaie chaque destination avant d'écrire : un fichier verrouillé ou un dossier protégé arrête tout, projet inchangé. Pendant l'application, `.myprojectos/maj.encours` reste posé ; tant qu'il existe, `check-project.sh` rend un bloquant et `check-update.sh` ne répond pas « à jour ». La mise à jour et le retour arrière ne sont pris en charge que depuis un terminal normal : quand `SANDBOX_RUNTIME=1` (bac à sable de Claude Code, constaté sur 2.1.358), `--update-method` et `RESTAURATION.sh` refusent avant toute écriture et donnent la commande à lancer ; `--apercu` reste permis. La détection dépend de cette variable du client, les sondes restant en second filet ; les autres bacs à sable n'ont pas été essayés.

Relancer `--update-method` termine la mise à jour en conservant la sauvegarde d'origine ; la `RESTAURATION.sh` de cette sauvegarde revient à l'état d'avant, et se relance si elle est elle-même coupée. Elle essaie elle aussi toutes ses destinations avant d'écrire.

## Câblage

Le projet reste autonome, insensible à un déplacement ou à la disparition du repo méthode : `scripts/init-project.sh` copie les hooks dans `.claude/hooks/` du projet cible, puis écrit (ou fusionne) un `.claude/settings.json` qui les référence via `$CLAUDE_PROJECT_DIR` :

```json
{
  "hooks": {
    "PreToolUse": [
      { "matcher": "Write|Edit|MultiEdit|Bash",
        "hooks": [{ "type": "command", "command": "sh \"$CLAUDE_PROJECT_DIR/.claude/hooks/hook-pre-write.sh\"" }] }
    ],
    "PostToolUse": [
      { "matcher": "Write|Edit",
        "hooks": [{ "type": "command", "command": "sh \"$CLAUDE_PROJECT_DIR/.claude/hooks/hook-post-progress.sh\"" }] }
    ],
    "Stop": [
      { "matcher": "",
        "hooks": [{ "type": "command", "command": "sh \"$CLAUDE_PROJECT_DIR/.claude/hooks/hook-stop-progress.sh\"" }] }
    ]
  }
}
```

Si le projet a déjà un `.claude/settings.json`, le script fusionne ce bloc dedans (via `python3`, sans écraser la config existante) au lieu de l'écraser. Sans `python3`, il affiche le bloc à fusionner à la main. `--update-method` refait cette fusion : un hook ajouté par une version est câblé sur le projet existant, pas seulement copié.

Pour mettre à jour les hooks (et tous les autres artefacts méthode : skill, `check-project.sh`, `check-update.sh`, `VERSION`) d'un projet après une évolution de la méthode, utiliser `init-project.sh --update-method` : les artefacts sont sauvegardés dans `99_archive/methode-avant-vX.Y.Z/` puis remplacés, le contenu du projet n'est jamais touché. `--into-existing` reste le mode « greffe » : il ne pose que les fichiers manquants et n'écrase rien.

## Vérification à la demande — `scripts/check-project.sh`

Les hooks agissent pendant le travail. Le script `check-project.sh` complète le dispositif par un contrôle global, lancé à la main quand on veut faire le point sur un projet. `init-project.sh` en pose une copie dans `scripts/check-project.sh` du projet cible, accompagnée d'une empreinte `VERSION` figée : le contrôle reste utilisable même si le repo méthode a disparu (voir `docs/versioning.md`).

```sh
sh <REPO>/scripts/check-project.sh [chemin-projet]   # défaut : dossier courant
# ou, depuis la copie locale posée dans le projet :
sh scripts/check-project.sh
```

Il signale, sans rien modifier :
- **alignement de version** : l'empreinte `version_methode` du projet comparée à `VERSION` ;
- **type du projet** — avertissement si les en-têtes de `PROJECT.md` et `PROGRESS.md` indiquent des types différents, absents ou invalides, ou si tous les fichiers d’une extension Life ou Code non déclarée sont présents. [Procédure d’alignement](INSTALL-AGENT.md#greffe).
- **fichiers sacrés** manquants (Core, puis extensions Life / Code / Knowledge selon le `type:` déclaré dans `PROJECT.md`) ;
- **PROGRESS périmé** : `derniere_maj` absent, illisible, ou plus vieux que 14 jours ;
- **PROGRESS non compact** (section 3bis, DEC-0057, avec ou sans sujets) : plus de 20 000 octets hors bloc projeté, lignes barrées, tâche cochée dans `TASKS.md` encore citée dans l'en-tête, « Travail en cours » ou « Prochaines étapes ». Faux positif assumé : une tâche close citée dans un chantier encore vivant ; seul un identifiant est comparé, une contradiction de sens n'est pas détectée. Lancé seul à la reprise, à la clôture et après une mise à jour de la méthode par `--progres` (0 conforme, 2 compaction à proposer, 3 refus consigné par `--progres-refus` jusqu'à la version suivante), sans parcourir le projet ;
- **placeholders** de gabarit non substitués (nom du projet resté en balise) ;
- **références cassées** : un `DEC-XXXX` ou `CHG-YYYYMMDD-HHMM` cité quelque part mais absent du registre correspondant ;
  - `99_archive/` est exclu des scans croisés de contenu depuis DEC-0041 : zone froide consultée sur demande, ses identifiants ne déclenchent pas d'avertissement (repo méthode uniquement) ;
- **format de date** : dates `JJ/MM/AAAA`, mois en toutes lettres (hors dossiers `05_correspondances/` des projets Life et Hybrid, où un courrier garde sa forme naturelle), champs datés hors `YYYY-MM-DD` ;
- **RETEX** (si un dossier `RETEX/` existe) : statut absent ou hors des cinq valeurs fermées, et RETEX déclaré fermé sans référence `DEC-XXXX`/`CHG-` justifiant la clôture ;
- **progrès par sujet** (section 2quater, dès qu'un dossier `02_*/Sxx_*/` existe) : sujet sans `PROGRESS.md`, en-tête incomplet ou statut hors `actif` / `en pause` / `clos`, sujet `actif` périmé (14 jours ; un sujet `en pause` peut dormir), sujet `clos` depuis plus de 30 jours (à archiver), `etat` ou `prochaine_action` vide ou de plus de 200 caractères, carte `INDEX.md` absente, ligne manquante, objet resté « à compléter » ou ligne vers un dossier disparu, parent en retard sur les sujets ou sans zone « sujets », parent de plus de 120 lignes hors bloc projeté ;
- **conflits de synchronisation** (section 14) : toute copie `*sync-conflict*` hors `99_archive/`, à comparer, fusionner et supprimer.

Sortie : `[ok]` / `[!]` avertissement / `[X]` bloquant, puis un bilan. Code de sortie 1 s'il existe au moins un bloquant, 0 sinon. Comme les hooks, le script reste informatif et ne bloque jamais un flux de travail.

## Vérifier l’accueil en lecture seule

Depuis la racine du projet, `sh scripts/check-project.sh --accueil .` lit les deux types et la ligne **Accueil** de « Travail en cours » dans `PROGRESS.md`. Il renvoie 0 si le choix initial, le point de reprise ou la reprise normale peut être déterminé. Un code 1 signale un dossier incomplet, un type incohérent, une ligne ambiguë ou un guide requis manquant. Les exemples situés ailleurs, les choix d’outils et les gabarits inachevés ne déclenchent rien.

Le contrôle complet avertit si le manifeste déclare `accueil.md` ou `personnalisation.md` et que le guide manque ou est vide. Un accueil différé est un choix normal.

Lorsque le guide est installé, les deux contrôles vérifient aussi l'emplacement du repère. « Travail en cours » en double est signalé dans tous les cas. Son absence l'est quand une ligne Accueil subsiste ailleurs, ou quand `PROGRESS.md` suit encore le gabarit (délimiteur `sujets:debut` et au moins cinq des neuf titres). Quand le gabarit est reconnu et que « Travail en cours » figure une seule fois, le contrôle complet liste les autres rubriques disparues. Si « Travail en cours » manque, lui seul est nommé : les autres pertes apparaissent au contrôle suivant, une fois ce titre rétabli.

Limites assumées :

- un `PROGRESS.md` réécrit sans le délimiteur, ou avec moins de cinq titres du gabarit, est traité comme un suivi personnalisé et ne déclenche rien ;
- le contrôle compare des titres, pas le contenu des rubriques ;
- l'exception sur les dates ne couvre pas un courrier rangé ailleurs que dans `05_correspondances/` ;
- la version comparée est celle du fichier `VERSION` du projet contrôlé.

Le contrôle ne juge ni la qualité des réponses ni l’accord humain, vérifiés dans [le parcours accompagné](../templates/skills/my-project-os/accueil.md).

## Clore l'accueil : `close-onboarding.sh`

À partir de la v0.36.0, cette commande vérifie le cadrage puis clôt l'accueil. Aucun hook ne la déclenche : l'assistant la lance en suivant le [guide d'accueil](../templates/skills/my-project-os/accueil.md), la personne continue à lui parler naturellement.

```sh
sh scripts/close-onboarding.sh --check .
sh scripts/close-onboarding.sh --apply --attendu <empreinte> .
sh scripts/close-onboarding.sh --parcours rapide|guidé .
sh scripts/close-onboarding.sh --pause "point de reprise" [--parcours rapide|guidé] .
```

`--check` ne modifie pas le projet ; sous Claude Code, il note la synthèse attendue sous `.myprojectos/accord/`. `--parcours` n'écrit que le parcours. `--pause` n'écrit rien dans le projet : il prépare la ligne dans la copie de travail d'`accord.sh`, à montrer puis à appliquer après accord. Sur `PRET`, l'assistant présente le cadrage et demande l'accord. Après un accord explicite seulement, il lance la commande `--apply --attendu` affichée. Celle-ci ne modifie que `PROGRESS.md` (retrait de la ligne Accueil, date) et `CHANGELOG.md` (entrée de clôture), avec un verrou temporaire.

En adoption, `sh scripts/check-project.sh --accueil .` liste les documents existants à lire. `--check` affiche un bloc « À comparer » (objectifs, critères, tâche, livrable, outils) : la personne le relit avant de valider, car la commande ne juge pas le sens.

| Première ligne | Code | Sens |
|---|---|---|
| `PRET` | 0 | Cadrage contrôlable, accueil encore ouvert |
| `CLOTURE` | 0 | Accueil clos |
| `DEJA_CLOTURE` | 0 | Clôture déjà enregistrée, rien n'est modifié |
| `A_COMPLETER` | 2 | Points à corriger, ou fichiers modifiés depuis la relecture |
| `SANS_ACCUEIL` | 3 | Aucune clôture à faire |
| `ERREUR` | 1 | Usage, accès, clôture concurrente ou interrompue à reprendre |

Le code 0 ne suffit donc pas : seuls `CLOTURE` et `DEJA_CLOTURE` annoncent la fin. L'empreinte couvre `PROJECT.md`, `PROGRESS.md`, `TASKS.md` les livrables liés dans la tâche active, les fiches de personnalisation reconnues et les liens directs de « Références de personnalisation ». Si l'un d'eux change, relancer `--check`, présenter la différence et redemander l'accord.

**Après une interruption**, le verrou `.myprojectos/cloture.encours` peut rester en place. Relancer `--check` et suivre sa consigne : il répond `PRET` si l'accueil est encore ouvert, ou `ERREUR` avec la commande `--apply` à reprendre si la ligne Accueil est déjà retirée. Si le verrou désigne un processus actif ou une autre machine, attendre. Ne le supprimer à la main qu'après avoir vérifié que ce processus n'existe plus, ou quand le message le demande, après examen des fichiers avec la personne. Dans ce cas d'interruption, `--accueil` renvoie 1 si la ligne est retirée, et 0 avec un message si elle est encore là.

Limites :

- un assistant qui ignore à la fois la commande et le contrôle `--accueil` peut encore annoncer un succès erroné ;
- l'empreinte prouve que les fichiers n'ont pas changé depuis la relecture, elle ne prouve aucun consentement ;
- aucune garantie universelle : les contrôles portent sur la forme, pas sur l'exactitude du cadrage.

## Personnalisation : ce que les contrôles voient

Les fiches `01_context/preferences.md`, `contexte.md`, `style-ecriture.md` et `identite-visuelle.md` sont facultatives : leur absence n'est jamais signalée. Le contrôle complet avertit, sans bloquer, quand un lien Markdown désigne l'une d'elles et ne mène à rien : dans `PROJECT.md`, `PROGRESS.md` ou une fiche. Les liens de la section « Références de personnalisation » de `PROJECT.md` et ceux écrits dans une fiche sont tous vérifiés. Aucun contenu ni chemin libre n'est affiché.

`apercu-document.sh` habille un texte figé en un fichier HTML autonome, sans le réécrire. Il refuse avant lecture tout chemin qui mène hors du projet, n'écrase aucune sortie, échappe le texte, n'embarque qu'un logo PNG et une police locale, et affiche dans l'aperçu chaque ressource manquante ou règle non appliquée. Il contrôle la forme des ressources (signature), pas leur intégrité : un fichier abîmé peut ne pas s'afficher. Il ne décide ni des règles à appliquer ni de l'accord à obtenir : le guide `personnalisation.md` le demande à l'assistant.

En adoption, `--accueil` ne liste pas les fiches reconnues à leur titre comme documents à lire d'office. Un homonyme au contenu différent reste listé.

Non couverts : le respect des réglages par l'assistant, leur exactitude, l'accord de la personne. La commande de clôture inclut les fiches reconnues et les références directes dans son empreinte tant que l'accueil est ouvert : une modification entre l'aperçu et l'accord fait refuser la clôture. Hors accueil, rien ne les surveille.

`--update-method` livre le guide mais ne réécrit pas l'`AGENTS.md` d'un projet existant : il affiche le fragment que l'assistant propose, sous accord. La section « Personnalisation » qu'un nouveau projet reçoit n'y figure donc pas : la lecture des préférences au démarrage repose alors sur la skill `my-project-os`. Un agent qui ne la lit pas les ignore. De même, l’aiguillage de « Montre-moi mes réglages » vers les préférences du projet ne figure, pour ces projets, que dans la skill. C’est une consigne : elle ne garantit pas l’isolation et n’empêche pas un agent de chercher hors du projet. Seules les permissions du client le font.

## Garde-fou Git destructif — `hook-pre-git.sh` (PreToolUse `Bash`, optionnel Code/Hybrid)

Origine : A1 du plan Pro Workflow (CHG-20260822-XXXX). Les règles documentaires seules n'interceptent pas une commande Git destructrice générée par l'agent — risque principal pour un utilisateur non-développeur.

- **Quand** : avant toute commande Bash contenant un `git` (chaque segment d'une commande composée, délimité par `&&`, `||`, `;` ou `|`, est évalué séparément). Les préfixes d'environnement (`FOO=bar git…`) et les enveloppes (`env`, `command`, `exec`, `nohup`, `time`, `sudo`) sont retirés avant l'analyse. Les commandes enveloppées dans `sh -c "…"` (ou `bash -c`, `zsh`, `dash`) sont dépliées et réanalysées, jusqu'à trois niveaux de profondeur.
- **Bloque** (matrice des 5 irréversibles, DEC-0044) :
  - `git push --force` / `-f` (alternative proposée : `--force-with-lease`) ;
  - `git reset --hard` (alternatives : `git stash`, commit avant reset) ;
  - `git clean -fd` / `-x` et variantes (alternative : `git clean -nd` pour prévisualiser) ;
  - `git branch -D` (alternative : `git branch -d`, qui refuse si non fusionnée) ;
  - `git rebase` d'une branche présente sur `origin/` (alternative : `git merge`). Le rebase interactif ou `--onto` reste hors matrice (jugement).

  La détection se fait par token exact et non par sous-chaîne : un nom de branche contenant `-f` (`release-final`) n'est pas bloqué, pas plus que `--force-with-lease` ou `--force-if-includes`, et une prévisualisation `git clean -n…` n'est jamais bloquée.
- **Dérogation** : ponctuelle et traçable. L'humain valide en session, puis l'agent relance avec `MYPROJECTOS_GIT_OVERRIDE=1` ; le hook affiche un rappel de consigner l'opération dans `CHANGELOG.md` (entrée `CHG-`). Aucune variable d'environnement posée en dur ne neutralise le contrôle silencieusement.
- **Fermeté** : bloquant sur la matrice, jamais sur le reste. Commandes sûres (`status`, `diff`, `add`, `commit`, `push` simple, `branch -d`, `reset` doux) non affectées.
- **Activation** : optionnelle, projets Code/Hybrid uniquement (`init-project.sh` copie et câble le hook ; Core et Life n'y ont pas droit).
- **Couverture multi-agents** : le hook temps réel ne couvre que Claude Code (protocole PreToolUse). Pour Hermès et Codex, `check-project.sh` (section 12) signale un projet Code/Hybrid sans `hook-pre-git.sh` — le contrôle y reste documentaire, à la demande.
- **Limite assumée** : garde-fou lexical et non parser shell complet ; ce qui reste hors couverture est un enchaînement d'enveloppes au-delà de trois niveaux, les options globales git exotiques placées avant la sous-commande, et un message de commit passé par `-F <fichier>` (DEC-0049) ; sans `python3` ni `jq`, le hook ne bloque rien.
- **Test** : `sh scripts/tests/test-hook-pre-git.sh` rejoue la matrice (30 cas : commandes sûres, commandes bloquées, contournements par enveloppe et par préfixe d'environnement, dérogation, trailer d'agent) et tourne en CI à chaque push.
- **Rollback** : retirer `.claude/hooks/hook-pre-git.sh` et son entrée du `.claude/settings.json` du projet.

## Projection des progrès de sujet — `sync-progress.sh` et `sujet.sh` (DEC-0053)

Un projet qui suit plusieurs sujets de fond (`02_sujets/Sxx_*/`, `structures/life-tree.md`) donne à chaque sujet son propre `PROGRESS.md`. Le `PROGRESS.md` racine reste la vue d'ensemble, mais il ne recopie rien : son bloc « sujets » est **une projection déterministe** de l'en-tête de chaque progrès local, écrite entre deux marqueurs HTML par `scripts/sync-progress.sh` (posé dans `scripts/` de chaque projet, comme `check-project.sh`).

- **Déterminisme** : la ligne d'un sujet ne dépend que de son frontmatter (`sujet`, `titre`, `statut`, `derniere_maj`, `etat`, `prochaine_action`, `prochaine_echeance`), jamais de sa prose. Même entrée, même sortie à l'octet près : le hook sur le Mac, le rituel d'Hermès sur le VPS et un cron produisent le même contenu, donc aucune écriture différente à faire converger par la synchronisation de fichiers. Le script est idempotent (deux passages, zéro écriture), sans état, à écriture atomique.
- **Ce qu'il touche** : la zone entre `<!-- sujets:debut -->` et `<!-- sujets:fin -->` de la section « État actuel », `derniere_maj` (date du jour si le bloc a changé) et `prochaine_echeance` (la plus proche des échéances des sujets non clos). Rien d'autre. Marqueurs absents : il s'arrête (code 2) et n'insère jamais à un endroit deviné.
- **Ce qu'il rend** : une ligne par sujet non clos (identifiant, titre, statut, date, échéance, état, prochaine action, chemin du progrès local) ; les sujets clos regroupés sur une ligne finale ; un sujet sans progrès ou à en-tête invalide rendu comme tel, visible et signalé, jamais inventé.
- **Quatre portes d'entrée, un seul script** : le hook `hook-post-progress.sh` (Claude Code, immédiat) ; le rituel de reprise (`sh scripts/sync-progress.sh --check`, puis synchronisation si en retard, avant de lire le parent) ; le rituel de clôture (`sh scripts/sync-progress.sh`) ; un cron horaire facultatif, script seul, silencieux, au choix du projet.
- **`scripts/sujet.sh`** : `new [Sxx] "Titre"` crée le dossier, pose le progrès de sujet depuis le gabarit (en-tête renseigné, gabarit embarqué identique à `templates/extensions/life/02_sujets/`, contrôlé en CI), ajoute la ligne à la carte `INDEX.md` et projette le parent ; `archive Sxx` déplace un sujet `clos` vers `99_archive/02_sujets/`, retire sa ligne et resynchronise. Il refuse un identifiant déjà pris et un sujet non clos.
- **Limite assumée** : si deux machines modifient deux sujets différents au même instant, chacune calcule un parent qui ne porte que son propre changement et la synchronisation de fichiers produit une copie de conflit, comme pour tout fichier partagé. Le bloc se répare seul au passage suivant (les progrès locaux, un fichier par sujet, ne sont jamais en conflit) ; seule la partie manuscrite du parent peut réellement diverger. `check-project.sh` (section 14) signale les copies de conflit.
- **Condition de mise à jour (DEC-0058)** : `init-project.sh --update-method` s'arrête avec le code 3, avant toute écriture, si un dossier `02_*/Sxx_*/` n'a pas de `PROGRESS.md`. Son message porte la consigne pour l'agent et le lien vers `docs/migration-progres-locaux.md`. Aucune option de contournement. Hermès n'a pas de hook sur ce parcours : il repose sur ce message.
- **Test** : `sh scripts/tests/test-progres-par-sujet.sh` (création, projection, idempotence, échéance dérivée, sujet clos, archivage, hook, cas dégradés, `check-iteration`, `--update-method`, condition de mise à jour à travers `install.sh`), rejoué en CI.
- **Rollback** : retirer `scripts/sync-progress.sh`, `scripts/sujet.sh`, `.claude/hooks/hook-post-progress.sh` et son entrée de `.claude/settings.json` ; les progrès locaux restent lisibles tels quels.

## Clôture déterministe d'itération — `check-iteration.sh` (A4, DEC-0046)

Commande **explicite** (`sh scripts/check-iteration.sh`), lancée par l'agent en clôture d'une itération Code/Hybrid (étape 4 du mode 4 de la skill). Jamais branchée au hook Stop : un contrôle automatique à chaque fin de réponse serait trop bruyant ; il faudra un RETEX démontrant le contraire.

- **Vérifie** : dépôt git propre ; fichiers modifiés consignés dans `PROGRESS.md` ou dans les lignes de `CHANGELOG.md` ajoutées depuis le dernier commit (DEC-0057 ; un fichier sous `02_*/Sxx_*/` est accepté s'il est cité dans le `PROGRESS.md` de ce sujet, DEC-0053) ; fraîcheur de `PROGRESS.md` ; prochaine action déclarée ; si `TEST_PLAN.md` existe, rappel des commandes de validation à exécuter.
- **Bloque** seulement deux cas (arbitrage humain) : fichiers modifiés absents de `PROGRESS.md` et de `CHANGELOG.md`, et `PROGRESS.md` périmé (> 14 jours). Tout le reste est informatif — un check de clôture ne juge pas des tests qu'il ne peut pas évaluer.
- **Aucune exigence artificielle** pour les projets documentaires : sans git ni TEST_PLAN, la section correspondante est silencieuse.
- **Rollback** : retirer `scripts/check-iteration.sh` du projet et son entrée du manifest.

## Détection locale de secrets — `check-secrets.sh` (A2, DEC-0045)

Posé par `init-project.sh` à côté de `check-project.sh`, appelé par sa section 13. Contrôle **à la demande** (pas de hook temps réel : l'analyse de contenu avant chaque Write serait trop coûteuse et trop bruyante).

- **Bloque** (formes certaines) : clés privées PEM, tokens à préfixe connu (`ghp_`/`gho_`/`ghs_` GitHub, `sk-[proj-]…` OpenAI, `AKIA…` AWS, `xox…` Slack, `AIza…` Google, `sk_live_`/`rk_live_` Stripe). Un secret certain = code de sortie 1 + bloquant dans le bilan du check.
- **Avertit** (suspect mais incertain) : affectations `password=`/`api_key=`/etc. avec valeur plausible ; fichiers `.env*`, `*.env`, `*.pem`, `*.key` suivis par git.
- **Jamais la valeur affichée** : type de secret, fichier, ligne. La sortie ne fuit pas ce qu'elle détecte.
- **Exclusions** : `.myprojectos/secrets-allow` (un chemin relatif par ligne), pour fixtures factices et exemples documentés — porte étroite, explicite, auditable.
- **Limites assumées** : signatures lexicales (un token sans préfixe standard passe) ; scan des fichiers suivis/candidats git seulement ; ne remplace ni BWS/SOPS (stockage) ni une revue de staging.
- **Rollback** : retirer `scripts/check-secrets.sh` du projet et son entrée du manifest.

## Inventaire de l'enforcement — section « Hooks » de `check-project.sh`

Depuis le plan Pro Workflow (A6, CHG-20260822-2354), `check-project.sh` expose la surface d'enforcement réellement installée dans un projet (section 12) : chaque hook câblé dans `.claude/settings.json` doit exister dans `.claude/hooks/`, et réciproquement tout script de hooks non câblé est signalé (`_lib.sh`, bibliothèque sourcée, est hors périmètre). Les écarts sont des avertissements, jamais des bloquants — un hook absent dégrade en contrôle documentaire, il ne doit pas empêcher de travailler. Extraction des commandes sans dépendance obligatoire : `python3` ou `jq` si présents, sinon `grep`. Limite assumée : l'inventaire décrit le câblage Claude Code ; il ne prouve pas qu'un agent tiers (Hermès, Codex) exécute ces contrôles.

## Protocole des hooks (référence)

- **Bloquer** (PreToolUse) : émettre sur stdout
  `{"hookSpecificOutput":{"hookEventName":"PreToolUse","permissionDecision":"deny","permissionDecisionReason":"..."}}` et sortir en code 0.
- **Avertir** (Stop, ou PreToolUse sans bloquer depuis DEC-0032) : émettre `{"systemMessage":"..."}` et sortir en code 0. Sur un hook PreToolUse, l'absence de `permissionDecision` vaut laisser-passer : le `systemMessage` s'affiche sans empêcher l'action.
- **Laisser passer** : sortir en code 0 sans rien émettre.

Cible Claude Code v2.1+.

## Lecture bornée au projet (v0.37.0)

`check-project.sh`, `close-onboarding.sh`, `sync-progress.sh` et `check-update.sh` vérifient le chemin réel (liens symboliques et dossiers parents suivis) avant d’ouvrir un fichier. Un fichier de la méthode lié hors du projet arrête la commande sans être lu ; une fiche, un sujet ou une zone liés hors du projet sont signalés sans être lus. Limites : liens physiques, fichier remplacé entre la vérification et la lecture, `init-project.sh`, `sujet.sh`, hooks et lectures faites directement par l’assistant.
