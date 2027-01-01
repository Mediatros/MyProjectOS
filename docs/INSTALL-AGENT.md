# INSTALL-AGENT — Protocole d'installation pour un agent

> Tu es un agent (Claude Code, Codex, Hermès ou autre) et on t'a donné le lien de ce dépôt avec pour mission d'installer MyProjectOS sur un projet. Voici le protocole exact. Il est écrit pour toi, pas pour l'humain.

## Étape 0 — Identifier le scénario

Regarde le dossier cible :

| Constat | Scénario |
|---|---|
| Dossier inexistant ou vide | **Méthode 1 — création** |
| Un seul de `PROJECT.md` et `PROGRESS.md` | Diagnostic en lecture seule. Expliquer ce qui manque et proposer une réparation ciblée sur accord |
| Dossier peuplé, sans ces deux fichiers | **Méthode 2 — adoption** |
| Paire présente avec `version_methode` dans `PROJECT.md` | Reprise du projet ou de son accueil. Pour une mise à jour demandée, voir `docs/versioning.md` |
| Paire présente sans `version_methode` dans `PROJECT.md` | Migration d'un projet né avant le versionnement (`docs/versioning.md`, runbook dédié) |

## Commencer avec la personne

Pour une création ou une adoption accompagnée, lire [le guide d’accueil](../templates/skills/my-project-os/accueil.md) et proposer **Démarrage rapide** ou **Parcours guidé complet**. Attendre la réponse puis demander « Qu’aimerais-tu avoir en main à la fin de cette première séance ? ». Si le parcours ou le résultat est déjà connu, ne pas le redemander. Sur « uniquement installer », se limiter à la structure et à la vérification.

Confirmer le dossier et le type avant d’installer. Utiliser des mots concrets avec un débutant. Core convient au suivi simple, Life aux échanges et échéances, Code au développement logiciel et Hybrid aux deux derniers usages réunis. Ajouter Knowledge si la documentation devient dense. En adoption, vérifier les traces existantes avant de demander ce qui manque. Ne rien écrire avant accord.

Le suivi courant repose sur `TASKS.md`. Aucun service tiers à proposer par défaut. Lors de la validation, vérifier que le livrable à reprendre est accessible et terminer par le bilan du guide (installation, cadrage, outils, prochaine action).

À partir de la v0.36.0, la clôture passe par `close-onboarding.sh`, sans changer la conversation avec la personne : lancer `sh scripts/close-onboarding.sh --check .`, relire, demander l'accord explicite, puis seulement lancer la commande `--apply --attendu <empreinte> .` affichée. N'annoncer la fin que sur `CLOTURE` ou `DEJA_CLOTURE` et restituer le bilan affiché. Si la commande est absente, le dire, proposer la mise à jour de la méthode et laisser l'accueil ouvert. États, reprise après interruption et limites : [enforcement](enforcement.md#clore-laccueil--close-onboardingsh).

La personnalisation (préférences, contexte, style d’écriture, identité visuelle) est facultative : aucune fiche n’est créée à l’installation. Suivre `personnalisation.md` quand la personne la demande ou au moment prévu par le guide d’accueil.

Après la pose, garder le choix et les réponses validées. Passer au guide livré dans `98_configuration/skills/my-project-os/accueil.md`, même si l’agent ne découvre pas les skills automatiquement. Le choix reste ouvert si la personne a seulement demandé l’installation.

Pour un projet déjà équipé, consulter la ligne **Accueil** de « Travail en cours » dans `PROGRESS.md`. Depuis la v0.35.0, `sh scripts/check-project.sh --accueil .` indique en lecture seule si le choix reste à faire, si une question attend ou si le projet suit la reprise normale. Exécuter depuis la racine du projet. Une mise à jour ne démarre aucun entretien.

## Ce que tu reçois

Quelle que soit la méthode, `install.sh` pose la skill assistant `my-project-os` en source unique dans `98_configuration/skills/my-project-os/` (`SKILL.md` et ses guides `accueil.md` et `personnalisation.md`, avec la commande d’aperçu `scripts/apercu-document.sh`), au même titre que toute autre skill du catalogue du projet. Il pose aussi deux liens symboliques relatifs, hors manifest, recréés idempotemment à chaque exécution :

- `.claude/skills/my-project-os -> ../../98_configuration/skills/my-project-os` (Claude Code) ;
- `.agents/skills/my-project-os -> ../../98_configuration/skills/my-project-os` (Codex).

Un agent autre que Claude Code l'obtient par l'un de ces mécanismes, jamais par copie :

- **Codex** : découverte native par le lien `.agents/skills/` ci-dessus.
- **OpenCode** : découverte native, il lit les deux dossiers de liens sans rien à poser.
- **Hermès** : déclaration de configuration `skills.external_dirs` pointant sur `<projet>/98_configuration/skills`, qui offre tout le catalogue, `my-project-os` comprise.
- **Un agent futur, sans mécanisme connu** : repli par lecture directe de `98_configuration/skills/my-project-os/SKILL.md`, si l'`AGENTS.md` du projet le lui indique.

Détail complet du dispositif : `docs/skills-portables.md`.

## Méthode 1 — Création (dossier vierge)

1. Installer en une commande (le clone est temporaire, le projet final est autonome) :

   ```sh
   curl -fsSL https://raw.githubusercontent.com/Mediatros/MyProjectOS/main/install.sh \
     | sh -s -- <chemin-projet> [--life] [--code] [--knowledge]
   ```

2. Vérifier : `sh <chemin-projet>/scripts/check-project.sh <chemin-projet>` doit sortir sans bloquant.
3. Poursuivre le **mode 5** avec le guide d’accueil installé. Conserver le type et les réponses déjà donnés. En cas de pause, maintenir une seule ligne de reprise. Après relecture, présenter le résultat, les points à confirmer et la prochaine action.

## Méthode 2 — Adoption (dossier peuplé, désordonné ou non)

Séquence stricte. La réorganisation d'une arborescence est une **action sensible** (`docs/governance.md`) : rien ne bouge sans validation humaine explicite.

1. **Inventaire** (lecture seule). Arborescence sur 2 ou 3 niveaux, types et volumes de fichiers, README ou notes existants, historique git s'il y en a un. Ne modifie rien, ne déplace rien.
2. **Classification.** Rapproche l'existant des concepts de la méthode : quel fichier joue déjà le rôle d'un `PROGRESS` ou d'un `README` de projet ; quels documents iraient dans `03_documents/` ; quelles preuves, échéances ou correspondances (Life) ; quel code ou specs (Code) ; quelle documentation dense (Knowledge).
3. **Proposition de mapping.** Présente à l'humain un tableau : élément existant → destination proposée (déplacement, renommage conforme à `docs/NAMING-CONVENTIONS.md`, ou statu quo), plus les fichiers sacrés à créer et les extensions recommandées avec leur raison. Termine par des questions fermées (« valides-tu ces déplacements ? », « ce dossier est-il bien de l'archive ? »).
4. **Exécution** (après validation seulement). Greffe d'abord la structure sans rien écraser :

   ```sh
   curl -fsSL https://raw.githubusercontent.com/Mediatros/MyProjectOS/main/install.sh \
     | sh -s -- <chemin-projet> --into-existing [--life] [--code] [--knowledge]
   ```

   Puis applique uniquement les déplacements et renommages validés au point 3.
5. **Remplissage assisté.** Poursuis le mode 6 avec le même guide d’accueil et les seules questions restées ouvertes. Pré-remplis `PROJECT.md` et `PROGRESS.md` à partir des traces trouvées (README, commits, structure, documents datés). Marque clairement ce qui est déduit (« à confirmer ») et soumets les deux fichiers à relecture humaine. Un fichier de cadrage encore vierge signifie que le cadrage reste à faire.
6. **Rapport de migration.** Une seule fois, à la sortie du parcours ou avant une pause, consigne dans le `CHANGELOG.md` du projet (entrée `CHG-`) ce qui a été créé, conservé, déplacé et renommé. Distingue les faits vérifiés des opérations inconnues. Termine par `sh scripts/check-project.sh` : zéro bloquant attendu.

<a id="greffe"></a>

## Compléter une installation ou résoudre un conflit de type

`--into-existing` reprend le type déclaré dans les en-têtes existants. Un projet Code conserve son volet Code si on ajoute seulement `--knowledge`. Un ancien `PROGRESS.md` sans en-tête reçoit celui du type retenu et conserve son texte.

Si la greffe s’arrête pour un conflit de type (code 1), aucun fichier du projet n’a changé. Ne déplace encore aucun document.

1. Montre les valeurs de `type:` dans les en-têtes initiaux de `PROJECT.md` et `PROGRESS.md`, les extensions présentes et celles demandées. Une liste comme `Core | Life | Code | Hybrid` est une ancienne valeur de gabarit. La seule présence de fichiers ne prouve pas l’intention du porteur.
2. Fais confirmer le type final. Pour ajouter Life à Core, proposer Life. Pour ajouter Code à Life ou Life à Code, proposer Hybrid. Knowledge est indépendant du type.
3. Sur accord, corrige uniquement les champs concernés dans les fichiers existants, puis vérifie la rubrique « Type et extensions » de `PROJECT.md`. Préserve les autres textes. Relance la greffe avec les options validées, puis le contrôle complet. Sur refus, conserve le projet intact.
4. Si le message signale plutôt une fusion impossible des hooks, vérifie la structure de `.claude/settings.json`. Fais valider toute correction de cette configuration avant de réessayer.

`--update-method` ne change pas le type. Sur un ancien projet, le nouveau contrôle signale les incohérences sans réécrire les en-têtes.

## Après l'installation, dans tous les cas

- Les rituels de session vivent dans l'`AGENTS.md` du projet. Codex et Hermès le lisent nativement ; Claude Code le charge par l'import `@AGENTS.md`, seule ligne de `CLAUDE.md` (DEC-0055). Vérifié le 2026-09-30 sur Claude Code 2.1.285 : `CLAUDE.md` prime sur `AGENTS.md`, et un `AGENTS.md` n'est lu directement (depuis 2.1.277) qu'en l'absence de tout `CLAUDE.md` dans le dossier ou au-dessus ; l'import fonctionne sur toutes les versions. À revérifier à chaque release (documentation : `code.claude.com/docs/en/memory`, section « AGENTS.md »).
- Ne jamais écrire de contenu dans `CLAUDE.md`, ni lancer `/init` ou `/import` de Claude Code dans un projet MyProjectOS : ces commandes recopient des instructions dans `CLAUDE.md`.
- Le rythme d'exécution est **une tâche par itération** : `docs/lifecycle.md`.
- Vérification à la demande : `sh scripts/check-project.sh`. Détection de mise à jour : `sh scripts/check-update.sh`.
- Ce que tu ne fais jamais sans validation humaine : liste complète dans `docs/governance.md` (source unique, DEC-0050).
