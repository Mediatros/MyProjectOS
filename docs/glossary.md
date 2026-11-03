# Glossaire — MyProjectOS

Vocabulaire commun du système. Une définition par terme.

- **MyProjectOS** : la méthode d'organisation de projets assistée par IA décrite dans ce repository.
- **Core** : le socle commun à tous les projets (cinq fichiers sacrés, dossiers numérotés, gouvernance).
- **Extension Life** : ajout pour les projets personnels, administratifs ou juridiques (preuves, échéances, correspondances).
- **Extension Code** : ajout pour les projets logiciels (stack, architecture, specs, tests, impact, release).
- **Extension Knowledge** : ajout transverse pour les projets avec documentation dense, navigation par niveaux et analyse de dépendances transverses.
- **Type de projet** : Core, Life, Code ou Hybrid, déclaré dans `PROJECT.md`. Détermine les extensions activées ; Knowledge est transverse et peut s'ajouter à l'un de ces types.
- **Hybrid** : type activant simultanément les extensions Life et Code.
- **Fichiers sacrés** : les cinq fichiers Core obligatoires (`PROJECT.md`, `PROGRESS.md`, `CHANGELOG.md`, `TASKS.md`, `DECISIONS.md`).
- **Reprise à froid** : capacité à reprendre un projet sans aucun historique de conversation, à partir des seuls fichiers.
- **Bloc d'en-tête** : front-matter YAML en tête de `PROGRESS.md`, lisible par machine, tenu à jour à chaque modification.
- **CHG-YYYYMMDD-HHMM** : identifiant d'une entrée datée du `CHANGELOG.md`.
- **DEC-XXXX** : identifiant d'une décision structurante du `DECISIONS.md`.
- **P-XXXX** : identifiant d'une preuve du `PREUVES.md` (Life), reliant une affirmation à un document source.
- **Tx.y** : identifiant d'une tâche du `TASKS.md` (phase.tâche).
- **Gate STACK_VALIDATION** : contrôle de compatibilité de stack, sourcé, obligatoire avant tout code (extension Code).
- **Kit de rails** : ensemble de conventions, règles agent et recettes propre à un type de stack, qui fait coder l'IA « comme un senior » (extension Code).
- **Claude Code** : agent IA opérant les projets côté Mac.
- **Hermès** : agent IA autonome (Nous Research) opérant les projets côté VPS.
- **Skill assistant** : la skill centrale à sept modes qui pilote les rituels (reprise, orientation, explication, clôture, cadrage, adoption, mise à jour de la méthode ; voir `agents/meta-skill.md`).
- **Hook** : mécanisme déterministe du harness qui rend une règle non négociable automatique.
- **Niveau 1 / Global** : documentation de vue d'ensemble, lue avant les domaines.
- **Niveau 2 / Domaines** : documentation par composant, flux, module ou responsabilité.
- **Niveau 3 / Détails** : documentation technique précise, lue seulement si nécessaire.
- **RETEX** : retour d'expérience consignant une friction vécue sur un projet et ce qu'elle apprend au système, au format « problème → correction locale → évolution générique attendue ». Vit dans `RETEX/` du dépôt méthode, porte un statut à valeurs fermées (`ouvert`, `en-cours`, `integre`, `rejete`, `hors-canon`).
- **Boucle de correction gouvernée** : l'échelle par laquelle une leçon monte en fermeté (correction locale → RETEX → procédure → skill → hook/check), avec ce qu'exige chaque montée de cran. Définie dans `docs/governance.md`.
- **Runbook** : procédure d'action vérifiable avec prérequis, étapes, validation et rollback si pertinent.
- **Plan Knowledge** : document de travail temporaire avec analyse par niveaux, dépendances transverses, validation et retour arrière.
- **Understand-Anything** : outil complémentaire de visualisation ou d'analyse d'impact ; il n'est pas source de vérité.
