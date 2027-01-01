# DECISIONS.md — MyProjectOS

> Pourquoi des choix structurants. Décisions importantes uniquement, pas les détails d'exécution.
> Chaque décision porte un identifiant stable `DEC-XXXX` et pointe vers les entrées `CHG-` liées.
> Frontière : l'état actuel vit dans `PROGRESS.md` ; ce qui a changé et quand dans `CHANGELOG.md`.

## Format d'une décision

```
### DEC-XXXX — Titre de la décision
- **Date** : YYYY-MM-DD
- **Contexte** : le problème ou le besoin qui a forcé un choix.
- **Options envisagées** : option A, option B, option C.
- **Choix** : l'option retenue.
- **Raison** : pourquoi celle-là plutôt que les autres.
- **Conséquences** : ce que ce choix implique ou contraint.
- **Liens** : CHG-YYYYMMDD-HHMM.
```

---

### DEC-0071 — Publication de la 0.37.0 avec réserves acceptées

- **Date** — 2027-01-01
- **Contexte** — La qualification indépendante de la RC1 conclut à un GO avec réserves : aucune perte ni corruption de données observée, des limites de reprise, de protection et de couverture.
- **Options** — Corriger les réserves avant de publier, ou publier en les documentant et les reporter.
- **Choix** — GO de l'utilisateur. Publication stable avec ces réserves : incohérences résiduelles de reprise après l’accueil ; protection partielle contre l’écrasement de documents et de preuves hors des parcours protégés ; un écart de classement (sous-dossier créé sans avoir été présenté) accepté exceptionnellement pour cette version ; certaines opérations protégées par consigne seulement ; Codex et Hermès en fonctionnement assisté ; couverture conversationnelle partielle selon les modèles ; maintenance depuis un terminal normal ; import entre projets reporté à la 0.38.0.
- **Raison** — Aucun motif bloquant ; les limites sont écrites et suivies.
- **Conséquences** — Les réserves acceptées n’autorisent aucune dégradation supplémentaire et ne changent pas les règles de consentement. Elles alimentent la 0.38.0. La mise à jour des projets existants est un chantier distinct.
- **Liens** — DEC-0067, DEC-0068, DEC-0070, CHG-20270101-2120.

### DEC-0070 — Corrections minimales de la RC1 0.37.0

- **Date** — 2027-01-01
- **Contexte** — Contre-recette de `08ae86b4` : NO GO. Préférences non lues à froid par Haiku, courrier absent d’une synthèse et brouillon introuvable à la reprise, tâche notée « ajoutée » sans l’être, brouillon supprimé sans accord.
- **Options** — Pour les préférences : consigne renforcée, hook de démarrage, import depuis `AGENTS.md`. Pour le reste : consigne ou refus par script.
- **Choix** — GO de l'utilisateur, plan fermé. (1) Import `@01_context/preferences.md` dans `AGENTS.md`, consigne de lecture pour Codex et Hermès. (2) Document neuf refusé à la racine par `accord.sh preparer` (pas par le hook), fichier nommé sans lien compté comme livrable, point de reprise sans lien refusé. (3) Identifiant de tâche absent de toute liste refusé au journal. (4) Fichier non vide des dossiers de travail ni supprimé ni sorti du projet par l’assistant.
- **Raison** — L’import est chargé par le client sans dépendre du modèle et sans nouveau hook. Les autres refus visent les formes observées.
- **Conséquences** — L’import charge la fiche même si elle n’est ni titrée ni liée. La suppression définitive revient à la personne. Suivre une préférence reste le fait du modèle. Une affirmation fausse sans identifiant n’est pas détectée. Les projets existants reçoivent la ligne d’import par un fragment proposé, jamais appliqué.
- **Liens** — DEC-0067, DEC-0068, DEC-0069, CHG-20270101-0601.

---

### DEC-0069 — Verrous ciblés sur les brouillons, les tâches et la proposition

- **Date** — 2026-12-31
- **Contexte** — Recette de sortie de `53c522ae` : NO GO. Brouillons écrasés hors accueil, préférences écrites à la racine, fichier annoncé exclu puis écrit, tâche enregistrée avec une date et un critère inventés.
- **Options** — Renforcer les consignes ; refuser par le hook et `accord.sh` les seules formes observées.
- **Choix** — GO de l'utilisateur pour les quatre blocages. Hors accueil, le remplacement d'un brouillon existant et tout texte nouveau dans `TASKS.md` passent par `accord.sh`. Fiches au nom canonique, lien ajouté à la proposition. Une proposition non appliquée ne rejoint pas la suivante. Les tâches en attente comptent dans la cohérence du cadrage.
- **Raison** — La consigne seule n'a pas tenu ; un même mécanisme (refus, puis montrer et appliquer) couvre les quatre cas.
- **Conséquences** — Amende les points (2) et (4) de DEC-0068 pour les brouillons existants et `TASKS.md`. Les autres registres restent sur consigne. Aucun contrôle ne détecte une invention : le verrou oblige à la montrer. Ajouter une tâche demande un accord. Codex et Hermès : pas de hook, les contrôles de `accord.sh` et de la clôture s'y appliquent.
- **Liens** — DEC-0067, DEC-0068, CHG-20261231-1910.

---

### DEC-0068 — Limites acceptées et périmètre de sortie de la 0.37.0

- **Date** — 2026-12-31
- **Contexte** — Le bilan de stabilisation finale laissait quatre points à arbitrer.
- **Options** — Refermer chaque limite par un nouveau contrôle ; les accepter et les annoncer.
- **Choix** — Arbitré par l'utilisateur. (1) Codex et Hermès restent compatibles en mode assisté, sans garantie de verrouillage par hooks. (2) La création de brouillons sur demande reste une consigne ; la protection contre l'écrasement est maintenue. (3) Mise à jour et retour arrière pris en charge depuis un terminal normal uniquement ; dans le bac à sable de Claude Code, refus avant toute modification avec la procédure compatible. (4) Les écritures durables hors accueil restent encadrées par consigne ; **toute écriture non autorisée effectivement observée reste bloquante à la qualification**. L'import entre projets est reporté à la 0.38.0.
- **Raison** — Refermer 1, 2 et 4 demanderait une refonte ou retirerait des clients ; pour 3, un refus franc vaut mieux qu'un résultat qui dépend du dossier ouvert.
- **Conséquences** — La documentation n'annonce aucun verrou hors de ce qui est testé. Refus fondé sur `SANDBOX_RUNTIME`, les sondes d'écriture en second filet.
- **Liens** — DEC-0067, CHG-20261231-1801.

### DEC-0067 — Trois catégories d'écriture et retrait de l'import interprojets de la 0.37.0

- **Date** — 2026-12-31
- **Contexte** — Contre-recette finale de `e52948b1` : NO GO. Lignes écrites sans présentation, brouillons créés sans demande, retour arrière interrompu sous bac à sable, écritures sans preuve sur installation dégradée, verrou d'accueil contournable, filtre d'exclusion contournable par reformulation, cadrage contradictoire clos, accord d'import périmé appliqué.
- **Options** — Confirmer toute écriture ; distinguer des catégories d'écriture. Pour l'import : renforcer le filtre par motifs ; le retirer.
- **Choix** — Validé par l'utilisateur. (A) Écritures techniques automatiques, limitées à l'état de l'accueil, aux marqueurs et aux métadonnées de progression : aucun fait, choix, décision, préférence ni texte. (B) Brouillon : un fichier de travail neuf seulement sur demande explicite de création, destination annoncée, sans écrasement ; une simple demande de rédaction se satisfait dans la conversation. (C) Écritures durables (préférences, décisions, cadrage, informations métier, engagements, documents validés, registres) : présentation et accord, nouvel accord si le contenu change. L'import entre projets est retiré de la 0.37.0 et reporté à la 0.38.0.
- **Raison** — Un filtre par motifs ne reconnaît pas une signature reformulée et aucun script ne détecte qu'une source a changé entre l'aperçu et l'accord. Confirmer les métadonnées techniques n'apporte aucune protection.
- **Conséquences** — `--parcours` n'écrit que le parcours ; point de reprise libre, et refus pendant l'accueil, passent par `accord.sh`. Les quatre fiches de `01_context/` ne se modifient que par `accord.sh`. Sous Claude Code, une protection absente interdit l'application et la clôture. Sous Codex et Hermès, sans hooks, l'application reste possible avec avertissement (arbitré par DEC-0068). Les registres métier hors accueil restent protégés par consigne seulement.
- **Liens** — DEC-0062, DEC-0064 (l’import qu’elle ouvrait est retiré de la 0.37.0 ; le retrait de règles reste), DEC-0066, CHG-20261231-1627.

### DEC-0066 — Garde des écritures par script et arrêt préalable des mises à jour (0.37.0)

- **Date** — 2026-12-31
- **Contexte** — Qualification 2.6 : NO GO. Écritures jamais présentées, signature importée malgré la consigne, projet à moitié mis à jour déclaré cohérent, refus durable annoncé mais non consigné.
- **Options** — Renforcer les consignes ; contrôler par script ; les deux.
- **Choix** — Contrôle par script d'abord : `accord.sh` et hooks pour l'accueil, filtre des fiches de règles, sondes et marque pour la mise à jour, refus explicite de la mauvaise commande. Guides alignés.
- **Raison** — Les trois anomalies de comportement venaient d'une règle écrite sans contrôle.
- **Conséquences** — Pendant l'accueil, le suivi ne se modifie que par `accord.sh` et le bloc se montre mot pour mot (conversation plus longue). La preuve de présentation n'existe que sous Claude Code et ne prouve aucun accord. P15 reste ouvert jusqu'à une nouvelle qualification conversationnelle.

### DEC-0065 — Développement local de la compatibilité des projets existants (lot 2.5)

- **Date** — 2026-12-31
- **Contexte** — Les lots 2.1 à 2.4 sont développés sur la candidate 0.37.0 (`b44fce67`) sans qualification de la mise à jour des projets existants. P15 reste ouvert.
- **Options envisagées** — Qualifier directement au lot 2.6, ou développer d’abord la compatibilité sur des projets fictifs.
- **Choix** — GO de l'utilisateur pour le développement local du lot 2.5, dernier lot prévu avant la qualification finale. La recette conversationnelle du lot 2.4 est regroupée avec celle du lot 2.6.
- **Raison** — Un projet existant doit recevoir les fonctions 2.1 à 2.4 sans perte de données ni de réglages.
- **Conséquences** — Aucune recette conversationnelle, aucun sous-agent, commit, tag, push, publication, changement de CI ni migration de projet réel. P15, T-APERCU-1 et les réserves antérieures ne sont pas repris, sauf dépendance directe justifiée au bilan. Version candidate conservée.
- **Liens** — DEC-0062 à DEC-0064, CHG du lot 2.5.

---

### DEC-0064 — Développement local de l’import sélectif et du retrait avec P15 ouvert

- **Date** — 2026-12-31
- **Contexte** — Le lot 2.3 a passé son contrôle ciblé avec réserve Life. P15 reste ouvert et un mandat borné décrit le lot 2.4.
- **Options envisagées** — Attendre la résolution de P15 ou développer le lot 2.4 en local en conservant P15 ouvert.
- **Choix** — GO de l'utilisateur pour le seul développement local du lot 2.4, selon le mandat, sur dossiers fictifs.
- **Raison** — Livrer le parcours d’import et de retrait prévu par DEC-0062 avant la qualification d’ensemble.
- **Conséquences** — Aucune recette conversationnelle, aucun commit, publication ni migration. P15, T-APERCU-1, les réserves du lot 2.3 et le lot 2.5 sont hors périmètre.
- **Liens** — DEC-0062, DEC-0063, CHG-20261231-0135.

---

### DEC-0063 — Développement local de l’identité visuelle avec P15 ouvert

- **Date** — 2026-12-30
- **Contexte** — La recette ciblée de la candidate 0.37.0 sur `94d7503e` montre encore des écritures au-delà de l’accord et une reprise Life incohérente en P15. Le rendu visuel peut être vérifié indépendamment sur un texte figé.
- **Options envisagées** — Attendre la résolution de P15 avant tout travail visuel ou poursuivre le lot 2.3 en local tout en conservant P15 ouvert.
- **Choix** — L'utilisateur autorise le développement local du seul lot 2.3, identité visuelle et aperçu HTML sur demande. P15 reste ouvert dans les lots 2.1 et 2.2.
- **Raison** — Vérifier l’habillage et l’intégrité du contenu sur des dossiers fictifs sans dépendre de la clôture du cadrage.
- **Conséquences** — T-PLAN-15.7 devient la tâche active. Les lots 2.1 et 2.2 restent non qualifiés. Aucune relance automatique de leurs corrections, aucun lancement de l’import, aucune publication ni migration du parc. Le risque d’écriture sans accord reste à traiter avant diffusion.
- **Liens** — DEC-0062, CHG-20261230-1856.

---

### DEC-0062 — Personnalisation facultative par projet et usages PRO

- **Date** — 2026-12-30
- **Contexte** — Un courrier personnel et une offre commerciale peuvent partager un style tout en exigeant des règles de signature et de validation distinctes.
- **Options envisagées** — Un profil central, un questionnaire par statut ou des réglages facultatifs propres à chaque projet. Des skills séparées ou un guide intégré à l’assistant existant.
- **Choix** — Un contexte actif par projet. Quatre fiches Markdown facultatives dans `01_context/` pour les préférences, le contexte, le style d’écriture et l’identité visuelle. Réutiliser les références existantes et créer chaque fiche à la demande après accord. En rapide, montrer le résultat avant de proposer de retenir un choix. En guidé, laisser choisir les rubriques. Le guide de `my-project-os` est consulté au besoin.
- **Raison** — PRO recouvre les usages professionnels du freelance à la PME. La tâche et les pouvoirs de décision déclarés déterminent les questions utiles. Le statut professionnel ne confère aucun mandat.
- **Conséquences** — Aucun nouveau type de projet. Le premier parcours couvre préférences, contexte et style. Le pilote prévoit ensuite un aperçu HTML local sur demande à partir d’une charte ou d’un modèle existant, à texte inchangé. L’import se limite aux règles de dialogue ou de style choisies dans un extrait fourni ou une fiche désignée, après aperçu et accord, sans synchronisation.
- **Liens** — DEC-0059, DEC-0060, DEC-0061, CHG-20261230-0101.

---

### DEC-0061 — La clôture de l'accueil passe par une commande locale

- **Date** : 2026-12-29
- **Contexte** : la recette 0.35.1 montre des clôtures annoncées alors que l'accueil restait ouvert, ou des fichiers mal alignés, malgré les corrections du guide.
- **Options envisagées** : A. garder la version en signalant qu'un modèle léger n'est pas recommandé pour clore ; B. développer une commande de clôture indépendante du fournisseur.
- **Choix** : option B, sur accord de l'utilisateur (lot 1.2).
- **Raison** : les éléments observables (tâche, critère, livrable, repère, journal) se vérifient par script, avec le même résultat quel que soit l'assistant.
- **Conséquences** : la comparaison du sens reste humaine et conversationnelle. L'empreinte détecte un changement, elle ne prouve aucun accord. Un assistant qui ignore la commande et le contrôle de reprise peut encore annoncer un succès erroné. Aucun hook propre à un agent n'est imposé.
- **Liens** : CHG-20261229-2302.

---

### DEC-0060 — Aucun service de suivi externe distribué ni proposé par défaut

- **Date** : 2026-12-29
- **Contexte** : les essais croisés du wizard sur la v0.35.0 n'ont observé aucune proposition de Blue dans les quatre parcours. L'utilisateur a décidé de retirer les skills Blue de MyProjectOS plutôt que de renforcer la proposition.
- **Options envisagées** : A. rappeler la proposition dans la sortie du cadrage ; B. garder Blue au catalogue, sur demande seulement ; C. retirer Blue de la distribution, sans service de remplacement.
- **Choix** : option C, demandée par l'utilisateur.
- **Raison** : `TASKS.md` suffit au suivi par défaut. Un service tiers ajoute un compte, des secrets et une synchronisation que la personne n'a pas demandés.
- **Conséquences** : `templates/skills/blue-app/` et `templates/configuration/GOUVERNANCE_BLUE.md` sortent de la distribution. Remplace DEC-0028, et DEC-0027 pour ce qui concerne le gabarit distribué. Aucun tableau externe n'est proposé sans demande explicite. Une mise à jour ne supprime pas une intégration ajoutée par un projet. La règle de source unique des skills (DEC-0029, DEC-0052) reste en vigueur.
- **Liens** : DEC-0028, DEC-0027, CHG-20261229-2132.

### DEC-0059 — Un seul contexte par projet et deux parcours d’accueil avec reprise sur fichiers

- **Date** — 2026-12-29
- **Contexte** — À la création comme à l’adoption, certains utilisateurs veulent obtenir un premier résultat rapidement. D’autres souhaitent préciser dès le départ leurs contraintes et leurs outils. Une interruption ou un changement d’assistant doit permettre de poursuivre sans ressaisir les réponses.
- **Options envisagées** — Un questionnaire interactif dans le script d’installation, un profil central commun aux projets ou un entretien mené par l’assistant à partir des fichiers du projet.
- **Choix** — L’utilisateur a choisi un seul contexte par projet et deux parcours interchangeables, démarrage rapide et parcours guidé complet. Les modes 5 et 6 conduisent l’entretien. Les scripts restent non interactifs et aucun profil central n’est créé.
- **Raison** — Chaque projet conserve ses références et ses choix. Un assistant peut repartir des fichiers sans historique de conversation. Le script reste utilisable dans une installation automatisée.
- **Conséquences** — Les réponses validées vont dans leurs fichiers de référence. Une seule ligne temporaire « Accueil » dans le travail en cours de `PROGRESS.md` indique le scénario, le parcours et le point à reprendre. Elle est remplacée au fil des étapes, conservée à la mise à jour et retirée après validation du cadrage. Chaque option demande un accord distinct.
- **Liens** — DEC-0057, CHG-20261229-1643, [guide d’accueil](templates/skills/my-project-os/accueil.md).

### DEC-0058 — La mise à jour de la méthode exige un `PROGRESS.md` par sujet

- **Date** : 2026-11-05
- **Contexte** : DEC-0053 demande un `PROGRESS.md` par dossier de sujet, mais `--update-method` laisse un projet sans ces fichiers dans cet état, et seul un avertissement du contrôle complet le signale. Mesuré le 2026-11-03 dans SYNC : un projet Life (9 sujets sur 9) et un projet Hybrid (11 sur 11).
- **Options envisagées** :
  - A. Garder l'avertissement seul : l'écart dure, et la compaction de DEC-0057 n'a nulle part où ranger le détail d'un sujet.
  - B. Créer les fichiers automatiquement pendant la mise à jour : un script ne peut pas rattacher les faits aux sujets ni trancher un doute.
  - C. Bloquer avec une option de contournement : le blocage devient facultatif.
  - D. Bloquer sans contournement, et faire rédiger les fichiers par l'agent du projet après accord de l'utilisateur.
- **Choix** : D.
- **Raison** : l'agent a accès aux fichiers sacrés et peut faire le rattachement, mais l'utilisateur garde la décision et tranche chaque doute. L'arrêt avant toute écriture rend le refus sans conséquence sur le projet.
- **Conséquences** :
  - `init-project.sh --update-method` s'arrête avec le code 3 avant toute écriture, et `install.sh` transmet ce code et le message. `--into-existing` et les dossiers `02_*` hors `Sxx_` ne sont pas concernés.
  - La règle vit dans le script, téléchargé à jour : une ancienne skill de projet la reçoit par le message, qui porte la consigne pour l'agent et le lien vers `docs/migration-progres-locaux.md`.
  - Un non bloque aussi les correctifs tant qu'il dure. Conséquence connue et acceptée par l'utilisateur.
  - La mise à jour ne touche toujours pas le contenu du projet : marqueurs, projection et compaction viennent après, par l'agent et avec accord.
- **Liens** : DEC-0053, DEC-0057, CHG-20261105-0146, un plan de l'atelier.

### DEC-0057 — `PROGRESS.md` se remplace, il ne s'empile pas : règle, contrôles et compaction guidée

- **Date** : 2026-11-03
- **Contexte** : la règle « jamais un journal » existe, mais rien ne la fait respecter. Mesuré le 2026-11-03 : 13 `PROGRESS.md` sur 32 dépassent 20 Ko dans le parc, jusqu'à 90 Ko, et ce dépôt en fait 39 Ko à 0 avertissement, avec des tâches closes encore citées comme ouvertes. Le seul contrôle de taille (120 lignes) ne vise que les projets avec sujets et compte des lignes. La lecture allégée (DEC-0051) repose sur un `PROGRESS.md` court, et `check-iteration.sh` poussait à y recopier chaque fichier modifié.
- **Options envisagées** :
  - A. Règle d'écriture seule : déjà tentée, elle ne tient pas sans signal.
  - B. Contrôles seuls : des alertes sans moyen de les résorber.
  - C. Découpage systématique par sujets : un projet Life est remonté de 3,7 à 11 Ko en un mois, le contenu sans sujet s'accumule quand même.
  - D. Compaction automatique : une réécriture sans validation peut retirer une obligation encore vivante.
  - E. Index SQLite généré : traite la recherche, pas le contenu périmé.
  - F. Combiner règle d'écriture, contrôles et compaction proposée puis validée.
- **Choix** : F, limité à `PROGRESS.md`. Reprend le principe du plan du 2026-08-21 : on retire ce qui est dépassé, jamais ce qui est seulement ancien ou long.
- **Raison** : le signal rend la règle visible, la procédure rend le signal traitable, la validation humaine et la copie dans `99_archive/` protègent ce qui compte encore.
- **Conséquences** :
  - `check-project.sh` signale pour tout projet, sans jamais bloquer : plus de 20 000 octets hors bloc projeté, lignes barrées, tâche cochée encore citée dans l'en-tête, « Travail en cours » ou « Prochaines étapes ». Seuls les identifiants sont comparés : une contradiction de sens n'est pas détectée, et une tâche close citée dans un chantier vivant est un faux positif assumé.
  - `--progres` (0, 2 ou 3) et `--progres-refus` suivent le modèle de `--socle` (DEC-0056), avec la clé `compaction-progres` dans `.myprojectos/preferences`. La vérification se fait à la reprise, à la clôture et après une mise à jour de la méthode, car une proposition limitée à la clôture peut ne jamais arriver.
  - `check-iteration.sh` accepte un fichier modifié cité dans les lignes de `CHANGELOG.md` ajoutées depuis le dernier commit (amende DEC-0046 sur ce point).
  - La skill assistant porte la procédure de compaction, seule autorité. Les projets existants reçoivent le contrôle et la procédure par `--update-method` ; leur `AGENTS.md` n'est pas réécrit et leur compaction se fait projet par projet.
  - Le seuil de 120 lignes des projets à sujets reste en place. Le seuil de 20 Ko et le bruit du signal sont à réévaluer après les premières compactions.
- **Liens** : CHG-20261103-2130, DEC-0046, DEC-0051, DEC-0053, DEC-0056, un plan de l'atelier.

### DEC-0056 — Alignement de la paire proposé à chaque reprise, refus mémorisé par version de la méthode

- **Date** : 2026-09-30
- **Contexte** : DEC-0055 fait signaler les écarts de la paire `AGENTS.md` + `CLAUDE.md` par les scripts, qui ne réécrivent jamais un contenu. Test du 2026-09-30 sur quatre cas (adoption avec `AGENTS.md` seul ou `CLAUDE.md` seul, mise à jour sans l'un ou l'autre) : un `AGENTS.md` étranger sans les rituels de la méthode passait inaperçu, un `CLAUDE.md` manquant n'était pas recréé, et rien ne garantissait qu'un agent propose la correction. Demande de l'utilisateur : que l'assistant propose l'alignement en expliquant qu'il rend le projet agent-agnostique, le repropose à chaque reprise tant que l'écart demeure, et cesse sur refus explicite jusqu'à la prochaine mise à jour de MyProjectOS.
- **Options envisagées** :
  - A. **Mémoire propre à l'agent** (mémoire Claude Code) : invisible pour Codex et Hermès, qui reproposeraient.
  - B. **Entrée `DEC-` dans le projet** (patron du refus de `02_sujets/`) : un refus définitif, alors que celui-ci doit tomber à la mise à jour suivante.
  - C. **Fichier de préférences de la méthode** `.myprojectos/preferences`, clé `alignement-socle-agent=<version>`, écrit et lu par `check-project.sh`.
- **Choix** : option C. `check-project.sh --socle` (contrôle rapide de la seule paire) rend 0 si conforme, 2 si l'alignement est à proposer, 3 si l'utilisateur l'a refusé pour la version installée ; `--socle-refus` consigne le refus. La skill assistant lance `--socle` à chaque reprise (Mode 1), après une adoption (Mode 6) et après une mise à jour (Mode 7), propose l'alignement avec l'explication agent-agnostique et la porte de sortie ; « pas maintenant » ne vaut pas refus durable. Le rituel de démarrage de référence (`docs/governance.md`) et le gabarit `AGENTS.md` portent la même étape, pour un agent sans la skill. Compléments de DEC-0055 : `--update-method` crée le `CLAUDE.md` manquant (`@AGENTS.md`, rien à perdre), nomme l'absence d'`AGENTS.md`, et le contrôle signale un `AGENTS.md` racine sans la section « Rituels de session ».
- **Raison** : le refus doit être vu par tous les agents du projet, donc vivre dans un fichier du projet ; il doit tomber à la mise à jour, donc porter la version ; il doit être écrit de façon déterministe, donc par le script et non à la main.
- **Conséquences** : `scripts/check-project.sh` (modes `--socle`, `--socle-refus`, détection des rituels absents), `scripts/init-project.sh`, skill `my-project-os` (étape 4 du Mode 1, étape 8 du Mode 6, étape 5 du Mode 7, section « Alignement de la paire d'instructions »), `docs/governance.md`, `templates/core/AGENTS.md`, test `scripts/tests/test-socle-agent.sh` (30 cas). Rollback : revert du commit ; un fichier `.myprojectos/preferences` laissé en place est inerte.
- **Liens** : DEC-0055, DEC-0051 (rituel de démarrage), DEC-0039 (vérification de version à la reprise).

### DEC-0055 — Paire d'instructions : `AGENTS.md` porte le contenu, `CLAUDE.md` ne contient que `@AGENTS.md`, partout, avec contrôle de dérive

- **Date** : 2026-09-30
- **Contexte** : le canon posait `AGENTS.md` (contenu) et un `CLAUDE.md` renvoi rédigé en prose, sans jamais contrôler leur sens : `check-project.sh` vérifiait leur seule présence, et les deux fichiers sont hors manifeste. Mesure du parc (un RETEX de l'atelier, reproduite sur le Mac le 2026-09-30) : 5 projets conformes sur 20 équipés, dérive encore active. La documentation Claude Code (`code.claude.com/docs/en/memory`, lue le 2026-09-30) établit que `CLAUDE.md` prime, qu'un `AGENTS.md` n'est lu qu'en l'absence de tout `CLAUDE.md` dans le dossier ou au-dessus (y compris en sous-dossier), qu'un renvoi en prose n'est suivi que si le modèle décide d'ouvrir le fichier, et qu'un import `@AGENTS.md` est chargé de façon déterministe, sans double lecture. Test du 2026-09-30 (Claude Code 2.1.285) : import racine chargé ; `AGENTS.md` de zone ignoré quand la racine a un `CLAUDE.md` ; chargé dès que la zone a sa propre paire. Détail : un plan de l'atelier §7.
- **Options envisagées** :
  - A. **`AGENTS.md` seul, sans `CLAUDE.md`** : les fichiers de zone fonctionnent seuls ; mais aucune règle pour Claude Code antérieur à 2.1.277, plugin `agents-md` désactivé ou première session après mise à jour.
  - B. **`CLAUDE.md` lien symbolique** : fragile à travers Git, Syncthing et Windows ; l'édition par l'agent refuse d'écrire à travers le lien.
  - C. **Renvoi en prose** (canon antérieur) : non déterministe, anti-patron selon la documentation.
  - D. **Paire avec import** : `CLAUDE.md` = `@AGENTS.md`, à la racine et dans chaque zone.
- **Choix** : option D, sans exception : **aucune** consigne propre à Claude sous l'import (la documentation l'autorise ; la méthode l'interdit pour garder un seul contenu et un contrôle mécanique). Une consigne propre à Claude Code va dans `AGENTS.md`, sous un titre « Claude Code ». `/init` et `/import` de Claude Code sont proscrits dans un projet MyProjectOS (ils recopient des instructions dans `CLAUDE.md`).
- **Raison** : seule option qui sert les quatre profils d'adoptants (Claude Code seul, Codex seul, Hermès seul, les trois) quelle que soit la version de Claude Code ; une seule source de contenu ; règle vérifiable par une comparaison de texte.
- **Conséquences** : `templates/core/CLAUDE.md` réduit à `@AGENTS.md` ; section « Paire d'instructions » dans `templates/core/AGENTS.md` ; DEC-0054 amendée (la zone porte la paire) ; `check-project.sh` §1bis passe de la présence au sens, à la racine et dans chaque zone (paire incomplète, `CLAUDE.md` qui porte du contenu, sens inversé, profondeur et taille des zones), en avertissement ; `check-project.sh` étant au manifeste, le contrôle atteint le parc par `--update-method`. Restent à faire : test versionné rejoué en CI, alerte en mode greffe d'`init-project.sh`, migration de l'atelier (dogfooding), documents et exemples, puis alignement du parc projet par projet sur GO. Rollback : revert du commit ; le contrôle n'émet que des avertissements.
- **Liens** : un RETEX de l'atelier, un plan de l'atelier, DEC-0054, DEC-0019.

### DEC-0054 — Règles locales par dossier : un `AGENTS.md` de zone, un seul niveau, à la demande

- **Date** : 2026-09-29
- **Contexte** : le canon ne connaît qu'un seul fichier d'instructions d'agent par projet, à la racine (`AGENTS.md` + renvoi `CLAUDE.md`). Conséquence : un agent qui travaille dans une zone (`02_sujets/Sxx_…/`, `05_specs/`, `src/`) n'a aucune règle propre à cette zone, et rien ne permet d'en écrire une sans gonfler le fichier racine commun à tout le projet. Une source externe (post X `@HermesWatcher`, 2026-09-29) a décrit ce motif ; sa lecture a montré que la brique d'exécution existe déjà : Hermes (`agent/subdirectory_hints.py`) et Claude Code chargent les fichiers d'instructions imbriqués **quand l'agent touche le dossier**. Manquaient donc côté méthode le cadre, le gabarit et le contrôle, pas le mécanisme. Constats complets : un RETEX de l'atelier.
- **Options envisagées** :
  - A. **Statu quo** : un seul `AGENTS.md` racine ; toute règle de zone y est écrite au niveau projet.
  - B. **Fichier par extension** (Life / Code séparés) : écarté, c'est déjà l'inverse du canon — une extension ajoute une section dans `AGENTS.md`, elle ne crée pas de fichier.
  - C. **Fichier de zone facultatif** : un `AGENTS.md` posé dans le dossier de travail concerné, chargé automatiquement à l'entrée dedans, créé seulement quand le besoin est démontré.
- **Choix** : option C, avec sept modalités arrêtées le 2026-09-29 :
  1. **Nom** : le contenu dans `AGENTS.md`, seul nom lu par Hermes, Claude Code et Codex, accompagné d'un `CLAUDE.md` réduit à la ligne `@AGENTS.md` (paire, DEC-0055). *Amendé le 2026-09-30 avant commit* : la version initiale excluait tout `CLAUDE.md` de dossier ; le test du 2026-09-30 a montré que Claude Code ignore alors l'`AGENTS.md` de zone, un `CLAUDE.md` existant à la racine.
  2. **Profondeur** : **une seule descente** — racine + zone. Pas de fichier dans `02_sujets/` ni plus profond dans la zone.
  3. **Dossiers éligibles** : les zones de travail — `02_sujets/Sxx_…/` (Life), `05_specs/`, `src/` (Code). Jamais `03_documents/`, `99_archive/`, ni un dossier de dépendances.
  4. **Volume** : cible 8 000 caractères, jamais au-delà du seuil de prudence du contrôle (20 000). Un dépassement signale un mauvais découpage, pas un cas à supporter — l'agent tronque au-delà de son plafond sans le dire.
  5. **Une consigne, une seule feuille** : le fichier de zone porte ce qui est propre à la zone, ou un renvoi vers la racine ; il ne recopie jamais une règle racine (une copie est de toute façon inerte, l'agent déduplique).
  6. **Propriété** : opératoire (comment travailler ici) → fichier de zone ; gouvernance (qui décide quoi) → `97_gouvernance/` ; outils et skills → `98_configuration/` ; état et décisions → registres (`PROGRESS.md` de la zone, `DECISIONS.md`).
  7. **Pose** : à la demande, jamais automatique — ni `init-project.sh` ni `--update-method` n'en créent ; l'agent propose quand le besoin est démontré, l'humain valide.
- **Raison** : la règle de zone répond à un manque réel (aujourd'hui, aucune règle ne peut viser un sujet ou un dossier technique) sans imposer de structure d'avance : le fichier reste facultatif et ne s'ajoute que là où on travaille souvent. Le cadre est serré volontairement (nom unique, un niveau, plafond, zéro duplication) parce que le vrai risque de ce motif est la prolifération de fichiers d'instructions divergents — défaut déjà mesuré à la racine (voir un RETEX de l'atelier). Ce qui doit s'appliquer *toujours* (ton, format de sortie, validations humaines) reste à la racine : un fichier de zone ne peut pas gouverner une réponse produite sans jamais ouvrir la zone.
- **Conséquences** : gabarit inerte `templates/configuration/AGENTS_DOSSIER.md` ; section dédiée dans `templates/core/AGENTS.md` ; cadre rappelé dans `structures/core-tree.md` et, par renvoi, dans `structures/code-tree.md` et `structures/life-tree.md` ; `docs/governance.md` (socle) et `docs/NAMING-CONVENTIONS.md`. Restent à faire, dans l'ordre : le contrôle de `scripts/check-project.sh` (fichier de zone trop gros ou dupliqué → avertissement, jamais bloquant) et le rituel de lecture dans la skill assistant — un cadre non contrôlé ne tient pas. La release (bump `VERSION`, entrée `CHG-`, ligne Releases, tag) est posée **quand la capacité est complète et vérifiée**, pas à mi-parcours. Rollback : les fichiers de zone sont de simples `.md` (suppression sans effet de bord) ; le canon se retire par revert du commit ; aucun projet existant n'est touché tant que la pose reste à la demande.
- **Liens** : un RETEX de l'atelier (statut ouvert) ; entrée `CHG-` à poser avec la release.

### DEC-0053 — Progrès par sujet : un `PROGRESS.md` par sujet, le parent en porte une projection générée

- **Date** : 2026-09-13.
- **Contexte** : un projet Life qui suit une quinzaine de sujets de fond voit son `PROGRESS.md` racine porter l'état détaillé de chacun (un projet Life : 25 Ko à chaque reprise, duplication avec les notes locales). Le RETEX préliminaire de un projet Life (T-RETEX-4, ouvert le 2026-08-13) a testé un mois durant un `PROGRESS.md` par sujet avec parent compact, réconcilié par un script Python propre au projet lancé par cron ; la première réconciliation réelle local → parent a été observée le 2026-09-13, critère de confirmation attendu. Deux dérives mesurées sur la période ont dicté la conception : le parent a regrossi par une section « Contexte utile » qui absorbait toute activité sans sujet, et les lignes générées par troncature de la prose étaient deux à trois fois plus longues que celles écrites à la main. Plan : un plan de l'atelier ; RETEX : un RETEX de l'atelier.
- **Options envisagées** :
  - A. Statu quo : un seul `PROGRESS.md`, le parent porte tout.
  - B. Généraliser le mécanisme un projet Life tel quel : réconciliateur Python par cron, ligne parent fabriquée depuis la prose de « État actuel ».
  - C. Le parent est une **projection** : la ligne d'un sujet est calculée uniquement depuis l'en-tête de son `PROGRESS.md` local (`etat` et `prochaine_action`, 200 caractères au plus chacun), jamais de sa prose ; un seul script POSIX idempotent (`scripts/sync-progress.sh`) qui ne possède que la zone entre deux marqueurs du parent ; quatre portes d'entrée (hook PostToolUse `hook-post-progress.sh`, rituel de reprise, rituel de clôture, cron horaire facultatif).
- **Choix** : C, avec les arbitrages suivants pris le 2026-09-13 : mécanisme principal = hook immédiat + rituels, cron en filet facultatif (recommandé toutes les heures, script seul, silencieux) ; `02_sujets/INDEX.md` **conservé** et recentré sur l'objet des sujets (le pourquoi), l'état vivant dans les progrès (le où en est-on), ses colonnes de statut et de date retirées pour ne rien dupliquer ; champs remontés `etat` + `prochaine_action` ; `prochaine_echeance` du parent dérivée de la plus proche échéance des sujets non clos ; helper `scripts/sujet.sh` (`new`, `archive`) inclus ; **trois statuts de sujet** `actif` / `en pause` / `clos`, la distinction un projet Life entre attente subie (`standby`) et arrêt choisi (`paused`) étant jugée sans effet sur ce que l'agent doit faire ; un sujet `clos` a vocation à partir en archive : après 30 jours le contrôle propose `sujet.sh archive`, décision humaine.
- **Raison** : B fonctionne mais n'est pas portable (dossier, compteur et ancre d'insertion en dur, snapshot et heuristiques de date) et sa fabrication de ligne depuis la prose a produit la dérive n° 2. A laisse le problème entier. C rend l'écrasement automatique fiable par construction : même entrée, même sortie à l'octet près, donc plusieurs déclencheurs sur plusieurs machines ne produisent jamais d'écriture différente à faire converger par Syncthing ; le bloc se répare seul au passage suivant. Le hook est la bonne porte principale, contrairement à la réserve du RETEX préliminaire : il tourne sur la machine qui vient d'écrire le progrès local, les deux fichiers partent dans le même lot de synchronisation ; un cron seul laisse jusqu'à six heures de parent périmé et écrit depuis une autre machine que celle qui travaille. `INDEX.md` conservé sur arbitrage utilisateur : la carte des sujets (de quoi ils traitent) et leur état sont deux choses, la frontière `PROJECT.md` / `PROGRESS.md` appliquée au niveau du sujet.
- **Conséquences** : nouveaux artefacts posés dans tout projet et inscrits au manifest (`scripts/sync-progress.sh`, `scripts/sujet.sh`, `.claude/hooks/hook-post-progress.sh`), `--update-method` câble désormais les hooks dans `.claude/settings.json` (fusion) au lieu de seulement les copier ; gabarits `templates/extensions/life/02_sujets/` (`INDEX.md` recentré, `Sxx_NomDuSujet/PROGRESS.md` nouveau, gabarit embarqué dans `sujet.sh` contrôlé en CI) ; marqueurs `<!-- sujets:debut -->` / `<!-- sujets:fin -->` dans `templates/core/PROGRESS.md` ; `check-project.sh` section 2quater (en-têtes, fraîcheur des seuls sujets actifs, sujets clos à archiver, carte, parent synchronisé, parent de plus de 120 lignes hors bloc) et section 14 (copies de conflit de synchronisation) ; `check-iteration.sh` accepte un fichier de sujet cité dans le progrès du sujet ; rituels de `templates/core/AGENTS.md`, skill assistant (Modes 1, 2, 4, garde-fous), `docs/`, `structures/life-tree.md`, exemple `examples/life-copropriete/` ; test `scripts/tests/test-progres-par-sujet.sh` en CI ; version 0.30.0. Limite assumée : deux machines modifiant deux sujets différents au même instant produisent une copie de conflit du parent, comme pour tout fichier partagé ; le bloc se répare seul, seule la partie manuscrite peut diverger, le contrôle signale la copie. La lecture ciblée du `CHANGELOG.md` demandée par le RETEX était déjà le canon (DEC-0051) : point clos. Reste : migration de un projet Life vers le canon (plan §9, lot dédié, gestes humains) ; le mélange français / anglais du reste de la méthode est noté comme chantier ultérieur. T-RETEX-4 close.
- **Liens** : un plan de l'atelier, un RETEX de l'atelier, T-RETEX-4, DEC-0032, DEC-0033, DEC-0051, CHG-20260913-2300.

---

### DEC-0052 — Une seule règle de skills pour tout projet, la skill assistant comprise ; le contrat d'un agent

- **Date** : 2026-09-13.
- **Contexte** : un plan de l'atelier (§2, §3) constate que la skill assistant `my-project-os` est la seule skill du canon à ne pas suivre les décisions déjà prises pour les skills techniques (DEC-0034 lien symbolique, DEC-0040 déclaration Hermès) : source dupliquée en quatre versions distinctes sur le terrain (empreintes relevées le 2026-09-12/13), atterrissage dans le dossier d'un seul agent (`.claude/skills/`) au lieu de `98_configuration/skills/`, Codex et Hermès sans accès. Fait décisif : la documentation Claude Code (page Skills) donne priorité entreprise > personnel (`~/.claude/skills/`) > projet ; la copie globale déposée le 3 août masquait donc, sur tout projet, la copie projet 0.25.1. **Vérification par exécution (exigée par DEC-0036 avant toute montée de cran, geste P0)** : mesure faite en session sur ce dépôt lui-même, qui ne porte aucune copie locale `.claude/skills/my-project-os/` — seule la copie globale a répondu à l'invocation de la skill, confirmant le constat du plan. La copie globale est supprimée le jour même (réversible : la source vit dans `skills/my-project-os/` du dépôt).
- **Options envisagées** :
  - A. Statu quo : la skill assistant continue d'échapper au canon des skills portables.
  - B. Contournement au cas par cas façon un projet Code (lien symbolique d'un agent vers le dossier d'un autre agent), sans le généraliser.
  - C. Une seule règle pour toutes les skills d'un projet, la skill assistant comprise : source unique dans `98_configuration/skills/`, contrat d'un agent à trois mécanismes (lien symbolique pour découverte native, déclaration pour Hermès, lecture directe du `SKILL.md` en repli pour tout agent futur sans mécanisme), `97_gouvernance/` et `98_configuration/` présents dès la création.
- **Choix** : C.
- **Raison** : A a produit la divergence mesurée (quatre versions, dont une copie globale masquante) et laisse Codex et Hermès sans accès à la pièce centrale de la méthode. B (constaté chez un projet Code) résout un cas isolé sans corriger la règle, et le RETEX qui l'avait fait remonter (un RETEX de l'atelier) avait déjà été perdu une fois faute de généralisation. C applique enfin à la skill assistant les décisions déjà prises pour le reste du parc, fait du critère « un agent ou un harnais qui n'existe pas encore trouve-t-il les skills du projet » la mesure de la cible, et referme l'incohérence « 97/98 optionnels » que la présence systématique de la skill assistant rend intenable.
- **Conséquences** : supersède la partie « skills par agent » de DEC-0024 et le caractère optionnel de `97_gouvernance/` posé par DEC-0047 (devient systématique, README dédié, supprimable par l'utilisateur et jamais recréé après suppression). Referme la frontière « skill spécifique au poste Mac » de `agents/hermes.md`, `agents/claude-code.md` et `ROADMAP.md` (T7.1), à vérifier par exécution avant réécriture (lot 4). Confirme et étend à la skill assistant DEC-0034 (lien symbolique) et DEC-0040 (déclaration Hermès). Tranche Q1 à Q9 du plan : source dans `templates/skills/my-project-os/` (Q1) ; copie globale supprimée en P0 (Q2) ; écart des skills internes de l'atelier consigné sans correction (Q3) ; `AGENTS.md` déjà posés signalés au Mode 7 étape 6, correction manuelle par projet (Q4) ; version cible `0.29.0` (Q5) ; `examples/` corrigés sans liens ni `SKILL.md` propres (Q6) ; liens hors manifest, recréés idempotemment par une étape dédiée du script (Q8) ; migration de `97_gouvernance/README.md` conditionnée à une version de départ antérieure à `0.29.0`, jamais recréée au-delà (Q9). Ouvre les lots 1 à 7 du plan, gate `evolve-method` et batterie `validate` entre chaque, aucun changement de canon avant leur exécution.
- **Erratum (2026-09-13, lot 4)** : la frontière « à vérifier par exécution » est en partie refermée. Mesure faite sur un projet jetable (posé par `init-project.sh` avec `98_configuration/skills/my-project-os/` et ses deux liens, copié sur le VPS, profil Hermès jetable créé avec `skills.external_dirs` pointé dessus) : `scan_skill_commands()` liste `/my-project-os` avec le `skill_dir` correct (aucune copie, aucun lien) et une description complète de 29 Ko, non tronquée malgré l'absence de `platforms:` — c'était le point réellement incertain. Non observé pour cette même mesure, faute de credentials provisionnés sur le profil jetable (obstacle d'infrastructure du test, sans rapport avec le mécanisme évalué) : une session complète « Reprends le projet » menée par Hermès de bout en bout. Profil et projet de test supprimés après la mesure. `agents/hermes.md`, `agents/meta-skill.md`, `ROADMAP.md` et `TASKS.md` (T7.1) mis à jour en conséquence : la portabilité des garde-fous vers Hermès se réduit désormais aux hooks Claude Code.
- **Liens** : un plan de l'atelier, T-PLAN-14, DEC-0034, DEC-0036, DEC-0040, DEC-0024, DEC-0047, CHG-20260913-1330.

---

### DEC-0051 — Lecture allégée au démarrage

- **Date** : 2026-09-13.
- **Contexte** : le rituel de reprise (Mode 1 de la skill assistant) lit intégralement les cinq fichiers sacrés à chaque démarrage de session. Mesuré sur ce dépôt : ~225 Ko chargés, alors qu'une bonne part de `DECISIONS.md` (décisions closes) et `CHANGELOG.md` (historique clos) n'entre dans aucun des quatre champs produits par le rituel (État actuel / Dernière action / Prochaine action / Points de vigilance). Proposition analysée le 2026-08-29 (avis Opus), restée en attente d'exécution (T-PLAN-12 lot 4).
- **Options envisagées** :
  - A. Statu quo : lecture intégrale des cinq fichiers à chaque reprise.
  - B. Index séparé, maintenu à jour en parallèle des fichiers sacrés.
  - C. Lecture partielle dérivée à la volée, jamais de fichier miroir : `PROJECT.md` et `PROGRESS.md` en entier (déjà des résumés courts, à jour par construction) ; `DECISIONS.md` par `grep "^### DEC-"` (identifiant + titre seulement) ; `CHANGELOG.md` par les N dernières entrées `CHG-` ; `TASKS.md` par `grep "\- \[ \]"` (tâches ouvertes seulement).
- **Choix** : C.
- **Raison** : B recrée exactement le défaut que le Core interdit (« une information ne vit qu'à un seul endroit ») en ajoutant une source à resynchroniser. C ne retire rien qui serve à la synthèse d'état : le format même du rituel ne demande ni l'historique clos ni les tâches déjà cochées. Mesure sur ce dépôt : ~225 Ko en lecture intégrale contre ~35 Ko en lecture dérivée (facteur ~6).
- **Conséquences** : `templates/core/AGENTS.md`, `docs/governance.md`, `agents/meta-skill.md` et `skills/my-project-os/SKILL.md` (Mode 1, étape 1) prescrivent désormais l'extraction par `grep`/`head`, jamais un `Read` intégral de `DECISIONS.md`/`CHANGELOG.md`/`TASKS.md` au démarrage. **Garde-fou** : `PROGRESS.md` doit porter le miroir des refus actifs de l'utilisateur (ligne + pointeur `DEC-`), puisque `DECISIONS.md` n'est plus relu en entier à chaque reprise — un refus qui n'y figure pas peut être reproposé par erreur. `check-project.sh` et `check-iteration.sh` ne changent pas : leurs contrôles de cohérence continuent de lire les fichiers en entier, seule la lecture rituelle de l'agent change. Cette lecture allégée ne s'applique qu'au **rituel de démarrage** ; toute tâche qui a besoin du détail (chercher une décision précise, comprendre l'historique d'un sujet) lit le fichier normalement.
- **Liens** : CHG-20260913-1200, DEC-0050, un plan de l'atelier §4, T-PLAN-12 lot 4.
- **Note du 2026-11-03** : l'hypothèse d'un `PROGRESS.md` « déjà court » ne tenait plus, ce fichier pesant à lui seul 39 Ko sur ce dépôt et jusqu'à 90 Ko dans le parc. DEC-0057 la rétablit par un budget et une compaction guidée.

### DEC-0050 — Une autorité unique par règle transverse (canon vs référence)

- **Date** : 2026-09-13.
- **Contexte** : l'audit du 2026-09-10 (B6, B7, I9, I10, M13, M14) a constaté que le rituel de démarrage et la liste « actions nécessitant une validation humaine » étaient recopiés dans six à sept fichiers distincts (`docs/governance.md`, `CLAUDE.md` racine, `AGENTS.md` racine, `agents/claude-code.md`, `agents/meta-skill.md`, `docs/INSTALL-AGENT.md`, `templates/core/AGENTS.md`), avec des divergences accumulées silencieusement : listes de 4, 5 ou 6 items pour la même règle, présence ou absence de « changement de stack », rituel avec ou sans l'étape `check-update.sh` (DEC-0039). Le patron déjà correct de `templates/core/CLAUDE.md` (« `AGENTS.md` est la source unique... ce fichier ne duplique pas le contenu ») n'avait jamais été étendu au reste du canon.
- **Options envisagées** :
  - A. Statu quo, corriger chaque divergence au fil de l'eau — c'est le régime qui les a produites.
  - B. Fusionner tous les fichiers en un seul — casse la distinction déjà voulue entre documentation du dépôt méthode, fiches d'agent et gabarit livré (autonome par construction dans `templates/`).
  - C. Deux autorités déclarées selon le contexte : `docs/governance.md` fait foi pour ce dépôt (documentation et fichiers racine qui le lisent) ; `templates/core/AGENTS.md` fait foi pour tout projet livré, qui doit rester autonome sans dépendance à `docs/`. Tout autre fichier référence l'une des deux, ne recopie jamais.
- **Choix** : C.
- **Raison** : A a produit six formulations divergentes en quelques mois pour deux règles seulement. B casserait l'autonomie voulue des gabarits livrés. C généralise à l'ensemble du canon un patron déjà appliqué et correct ailleurs dans ce même dépôt, sans inventer de mécanisme nouveau.
- **Conséquences** : `CLAUDE.md` racine ne recopie plus le rituel ni la liste de validation, il renvoie vers `AGENTS.md` (comme le fait déjà `templates/core/CLAUDE.md` pour tout projet livré). `AGENTS.md` racine renvoie vers `docs/governance.md` pour le détail complet du rituel. `agents/claude-code.md` et `docs/INSTALL-AGENT.md` renvoient à `docs/governance.md` au lieu de recopier la liste de validation. `docs/governance.md` devient la version complète et à jour : ajoute l'étape `check-update.sh` (B7), et une liste de validation à 5 items alignée sur `templates/core/AGENTS.md` (I10), avec l'addendum « l'extension Code ajoute : changement de stack technique ». `templates/extensions/knowledge/docs/kb_governance.md` est corrigé (B6) : sa règle « rien d'autre » excluait par erreur sa propre lecture, alors que le Mode 1 de la skill la prescrit. Toute nouvelle règle transverse future doit désigner son autorité dès sa création plutôt que d'être recopiée.
- **Liens** : CHG-20260913-1200, DEC-0051, un plan de l'atelier (B6, B7, I9, I10, M13, M14), T-PLAN-12 lot 4.

### DEC-0049 — Identité de contribution : le titulaire du dépôt, jamais un agent (règle immuable)

- **Date** : 2026-09-10 (arbitrage humainen session).
- **Contexte** : les agents qui travaillent sur ce dépôt et sur les projets (Claude Code, Codex, Hermès, routines cloud) peuvent commiter sous leur propre identité ou ajouter des trailers (`Co-Authored-By`, lien de session). Mesure sur l'atelier avant décision : 91 commits sous l'identité du titulaire, 1 commit signé « Claude » par la routine cloud de veille (DEC-0013), 2 identités locales de l'utilisateur ; aucun trailer. La vitrine et ses releases : 100 % titulaire. L'utilisateur veut que le dépôt public, qui sert de portfolio, comme l'atelier, n'affichent jamais un agent comme contributeur.
- **Options envisagées** :
  - A. Consigne seule dans `AGENTS.md`.
  - B. Consigne + contrôle déterministe partout où un commit est produit : hook `hook-pre-git.sh` (livré aux projets), `publish-mirror.sh` (identité forcée, refus des trailers), réécriture unique de l'historique existant.
  - C. Laisser l'identité de l'agent visible (transparence) avec un trailer.
- **Choix** : B.
- **Raison** : la règle est de celles qui ne se discutent pas en session (principe 9 : les règles non négociables sont automatiques). C contredit le besoin exprimé ; A a déjà laissé passer un commit.
- **Conséquences** :
  - Règle immuable, inscrite dans `AGENTS.md` racine et `templates/core/AGENTS.md` : tout commit, tag, release, commentaire d'issue ou de PR porte l'identité du titulaire du dépôt ; aucun trailer `Co-Authored-By` ni mention d'agent dans les messages. L'agent qui commite le fait sous cette identité, ou ne commite pas.
  - `scripts/hooks/hook-pre-git.sh` bloque `git commit` dont le message contient `Co-Authored-By` ou `Claude-Session`. À câbler aussi dans l'atelier (T-PLAN-12 lot 2).
  - `scripts/publish-mirror.sh` commite avec l'identité de `.myprojectos/publish/author.txt` et refuse un export ou un message contenant `Co-Authored-By`, `noreply@anthropic.com` ou `claude.ai/code/session`.
  - Historique de l'atelier réécrit une fois (2026-09-10, avant tout push vers le dépôt privé) : les trois identités étrangères ramenées à celle du titulaire, tags re-pointés. Les routines cloud ne commitent plus : elles déposent, l'humain commite (consigne à mettre à jour dans `docs/veille/_consigne.md`).
- **Liens** : CHG-20260910-2350, DEC-0013 (veille upstream), DEC-0044 (garde-fou Git), DEC-0048.

### DEC-0048 — Atelier privé et vitrine publique générée : deux dépôts, deux rôles, un pipeline

- **Date** : 2026-09-10 (arbitrage humainen session).
- **Contexte** : le dépôt public `Mediatros/MyProjectOS` (DEC-0021 : « conçu pour un dépôt public ») était en réalité une réécriture anonymisée du dépôt local, sans ancêtre git commun (26 commits contre 92), produite à chaque release par un geste manuel : substitutions de noms de projets (« Projet Alpha… ») refaites de tête, sans table versionnée, sans script, sans contrôle anti-fuite (audit du 2026-09-10, constat B5). Le local contient ce qui ne doit pas sortir : RETEX, plans, noms de projets et de personnes réels, chantiers en cours. L'utilisateur précise le besoin : le dépôt public est une **vitrine** (portfolio, installable, compréhensible à la première lecture, présentée comme telle), la méthode **vit et évolue dans un atelier privé**.
- **Options envisagées** :
  - A. Un seul dépôt public, source de vérité, avec les zones privées sorties dans un dépôt annexe (`PLAN/`, `RETEX/` en sous-module privé).
  - B. Deux dépôts : atelier privé = source unique (ce dépôt, historique réel) ; vitrine publique = artefact généré par script à chaque release, un commit par version, jamais éditée à la main.
  - C. Un seul dépôt privé, publication abandonnée (contraire à DEC-0021 et au besoin portfolio).
- **Choix** : B.
- **Raison** : A laisse les fichiers de pilotage vivants (`PROGRESS.md`, `TASKS.md`, `DECISIONS.md` avec noms réels) sous les yeux du public ou impose de les anonymiser en place, ce qui casse le dogfooding. B sépare les rôles sans compromis : l'atelier travaille avec les vrais noms et son vrai historique ; la vitrine est propre par construction (allowlist d'export, substitutions et termes interdits versionnés, un seul terme trouvé = publication refusée). Le test de non-régression a montré que l'export scripté reproduit le miroir manuel v0.25.1 et attrape des formes que le geste manuel ne garantissait pas (un nom de projet collé à un suffixe, un nom de copropriété, un projet jamais listé).
- **Conséquences** :
  - Deux dépôts GitHub : un dépôt privé (remote `origin` de l'atelier, historique réel et tags) et `Mediatros/MyProjectOS` (public, remote `vitrine`, un commit par release, sujet `vX.Y.Z`, corps = la ligne Releases). Issues publiques activées, triées dans l'atelier.
  - La vitrine n'est pas une version « anonymisée » de l'atelier : elle décrit des mécanismes, pas leur provenance. La ligne Releases est rédigée pour elle dès l'atelier (contrat dans `docs/versioning.md` : destinataire extérieur, mécanisme et effet, aucun nom de projet, de personne, de RETEX ni mesure terrain, qui restent dans le `CHG-` privé). Là où un texte exporté cite malgré tout un projet (contexte d'une décision, doc), la substitution le remplace par sa désignation générique de type (« un projet Life », « un projet Code+Knowledge »), jamais par un pseudonyme.
  - À chaque release, l'agent rédige la ligne Releases publique et relit la présentation publique (README, docs touchées) avec la question « lisible et présentable tel quel par un tiers ? ». C'est une étape de la procédure, pas une option.
  - `scripts/publish-mirror.sh` (jamais exporté) : préconditions (arbre propre, tag sur HEAD, `PROJECT.md` aligné), export de l'allowlist, `CHANGELOG.md` réduit aux notes de version (requises par `check-update.sh`), version injectée dans le README, substitutions Perl ancrées, contrôles bloquants (termes interdits, `check-secrets.sh`, `check-project.sh` sur les exemples), commit et tag dans un clone temporaire, **push humain**.
  - `.myprojectos/publish/{allowlist,substitutions,denylist}.txt` : versionnés dans l'atelier, jamais exportés, validés par l'utilisateur. Tout nouveau dossier de l'atelier est privé par défaut.
  - Sortent de la vitrine : `PROGRESS.md`, `TASKS.md`, le registre `CHG-` détaillé, `PLAN/`, `RETEX/`, `99_archive/`, `.myprojectos/`, `.claude/` (skills internes), `docs/veille/`. Restent : `DECISIONS.md` anonymisé (registre de conception, les `DEC-` cités partout doivent rester résolubles ; argument portfolio), `ROADMAP.md`, `docs/`, templates, structures, scripts, skill, agents, exemples, notes de version.
  - `README.md` devient la vitrine (bandeau, problème, réponse, ce que le projet démontre, essai en deux minutes, parcours de lecture, digest de neuf décisions) ; sa ligne « Version courante » suit `VERSION` à l'export. `ATELIER.md` (privé) décrit les deux dépôts et la procédure. `docs/versioning.md` gagne l'étape « publier la vitrine ». `miroir-public/` et `.public-draft/` sortent de l'arbre.
  - `--update-method` et `check-update.sh` restent pointés sur la vitrine (`VERSION`, section Releases) : rien ne change pour les projets utilisateurs.
- **Liens** : CHG-20260910-2245 (audit), CHG-20260910-2350 (mise en place), DEC-0021 (précisée, non annulée), un plan de l'atelier, T-PLAN-13.

### DEC-0047 — Dossier `97_gouvernance/` : droit local du projet (gouvernance spécifique utilisateur) + vitrine 97/98 dans le dépôt

- **Date** : 2026-08-23 (arbitrage humainen session).
- **Contexte** : les règles de gouvernance spécifiques à un projet et à son utilisateur (qui décide quoi, validations supplémentaires, rituels propres, règles de contenu locales) n'ont pas de case canon : `AGENTS.md` porte les rituels génériques de la méthode, `98_configuration/` (DEC-0026) porte la configuration des outils tiers et le handoff inter-agents — pas le « droit local » du projet. Par ailleurs, ce droit local était invisible à l'ouverture du dépôt méthode : `98_configuration/` n'existait que dans `structures/core-tree.md`, `templates/configuration/` et les projets appliqués (un projet Life…), jamais en dossier physique dans le repository.
- **Options envisagées** :
  - A. Canoniser `97_gouvernance/` + créer une vitrine physique `97_gouvernance/` et `98_configuration/` à la racine du dépôt (README explicatif chacun).
  - B. Canoniser `97_gouvernance/` sans dossier physique (uniquement docs + gabarit, comme c'était le cas pour 98 avant ce jour).
  - C. Ranger ces règles dans `AGENTS.md` ou les fusionner dans `98_configuration/` sans nouveau dossier.
- **Choix** : A.
- **Raison** : L'utilisateur veut qu'en ouvrant le repository sur GitHub on comprenne immédiatement la structure d'un projet MyProjectOS, avec les dossiers 97 et 98 visibles ; la vitrine sert aussi de dogfooding du canon (le dépôt montre ce qu'il prêche). La frontière 97/98 est nette : les règles de gouvernance du projet lui-même (droit local) → `97_gouvernance/` ; la configuration technique des outils tiers et le handoff inter-agents → `98_configuration/` ; les rituels et garde-fous génériques de la méthode → `AGENTS.md` (le dossier est complément, jamais doublon).
- **Conséquences** : nouveau dossier optionnel `97_gouvernance/` (tous types), fichier principal `GOUVERNANCE_LOCALE.md` complété par `GOUVERNANCE_<DOMAINE>.md` si besoin ; gabarit `templates/configuration/GOUVERNANCE_LOCALE.md` ; vitrines `97_gouvernance/README.md` et `98_configuration/README.md` à la racine du dépôt ; mise à jour de `structures/core-tree.md`, `docs/NAMING-CONVENTIONS.md`, `README.md` du dépôt, `VERSION` v0.25.0.
- **Liens** : CHG-20260823-1621, DEC-0026 (98_configuration), DEC-0041 (zone froide), demande de l'utilisateur 2026-08-23.

### DEC-0041 — `99_archive/` est une zone froide, exclue des scans croisés de contenu (CHG-/DEC-)

- **Date** : 2026-08-21
- **Contexte** : l'étape 1 d'archivage (CHANGELOG + PROGRESS) déplace les entrées `CHG-` antérieures à 2026-08-01 vers `99_archive/CHANGELOG-2026.md` et y pose une copie intégrale de PROGRESS. La règle d'archivage existait déjà (en-tête de `CHANGELOG.md` : « archiver les entrées anciennes dans `99_archive/CHANGELOG-YYYY.md` »), mais le statut de `99_archive/` vis-à-vis des scans de `check-project.sh` n'avait jamais été tranché : `EXCLUDES` ne couvrait que `templates/`, `examples/`, `PLAN/` et `NAMING-CONVENTIONS.md`. Or le contrôle des références croisées (section 5) scanne tout l'arbre Markdown et déclare « cité mais non défini » tout `CHG-`/`DEC-` absent de son registre : déplacer 34 entrées vers l'archive aurait créé ~35 avertissements sur une base actuelle de 3, rendant l'archivage structurellement puni.
- **Options envisagées** :
  - A. Exclure `99_archive/` des scans croisés de contenu : zone froide, consultée sur demande.
  - B. Garder l'archive scannée et poser une ligne-pointeur par identifiant archivé dans `CHANGELOG.md`.
  - C. Surseoir l'archivage tant que la règle de seuils n'est pas actée.
- **Choix** : A.
- **Raison** : l'archive est froide par définition (consultation sur demande, jamais chargée par défaut) ; la traiter comme du contenu actif inverse l'objectif et punit l'archivage. B réduit le gain de taille (l'obésité est le problème) et crée une dette de maintenance à chaque archivage futur. C laisse l'obésité en place et dégrade la reprise à froid, raison d'être du système. A est documenté, réversible, et n'affecte que le repo méthode (un projet normal n'a pas de `99_archive/` ; l'exclusion n'est activée que sur détection du repo méthode).
- **Conséquences** : `scripts/check-project.sh` gagne `--exclude-dir=99_archive` dans `EXCLUDES` (repo méthode) avec un commentaire explicite ; `docs/enforcement.md` documente que `99_archive/` est exclu des scans croisés de contenu ; les références `CHG-`/`DEC-` portées par l'archive ne déclenchent plus d'avertissement ; le hook `hook-pre-write.sh` (quasi-doublons de dossiers racine) reste inchangé — `99_archive/` est un dossier canonique unique.
- **Liens** : CHG-20260821-2157, DEC-0036.

---

### DEC-0043 — Doctrine Knowledge « le sommaire, pas tout le livre » : 3 niveaux + zone froide unique dans `99_archive/knowledge/`

- **Date** : 2026-08-22
- **Contexte** : la proposition « Extension Knowledge v2 » (un plan de l'atelier, T-PLAN-8) proposait une hiérarchie à 4 niveaux (N1 constitution toujours chargée, N2 méso, N3 micro, N4 archive) inspirée du système de documentation du VPS Hermes. Challengée par quatre modèles (deepseek-pro, ox-alpha, kimi-k3, gpt-5.6-sol — sol indisponible ce jour, quota Codex épuisé), elle a été rejetée en l'état : N1=constitution est une erreur de catégorie (les fichiers sacrés sont Core, hors extension), N4 duplique la zone froide existante, le nommage miroir strict casse des projets équipés, le budget N2 à 500 lignes n'a aucune base terrain (max réel mesuré : 216 lignes chez un projet Code). L'utilisateur a reformulé une doctrine en 3 niveaux : le sommaire (toujours chargé, informe l'agent du contenu du knowledge), les niveaux (chargés à la demande), et le strict nécessaire. Deux modèles (deepseek-pro, ox-alpha) l'ont challengée et consolidée ; l'utilisateur a tranché l'ajout N4 : l'archive knowledge vit dans `99_archive/knowledge/`, pas dans un nouveau dossier `docs/archive/`.
- **Options envisagées** :
  - A. Adopter la v2 telle quelle (4 niveaux, N1=constitution, N4=docs/archive/).
  - B. Doctrine 3 niveaux avec N4 = `docs/archive/` (archive knowledge dans le knowledge).
  - C. Doctrine 3 niveaux avec zone froide unique : N3 révolus → `99_archive/knowledge/<domaine>/<sujet>.md` (provenance conservée), pas de second dossier d'archive.
- **Choix** : C.
- **Raison** : le sommaire n'est pas un niveau — le renommer en « N1 » entrerait en collision avec `01_global/` (vision) déjà en place ; la constitution (PROJECT/PROGRESS/AGENTS/CLAUDE) reste Core, jamais un niveau Knowledge. L'objectif de l'utilisateur (creuser « comment c'était fait » sans perdre l'archive knowledge dans l'archive Core) est satisfait par le sous-dossier `99_archive/knowledge/`, qui conserve la provenance sans créer de seconde zone froide — le RETEX d'un projet Life (un RETEX de l'atelier) et l'état du VPS (9+ fichiers `.bak` hors archive) prouvent que toute zone froide additionnelle est une dérive en germe. Le chargement du sommaire est un rituel agent (AGENTS.md/CLAUDE.md), pas une injection systémique : Hermes n'injecte nativement que les fichiers de contexte racine (AGENTS.md, CLAUDE.md, SOUL.md...), jamais le contenu de `docs/INDEX.md`.
- **Conséquences** : `templates/extensions/knowledge/docs/kb_governance.md` réécrit sur la doctrine consolidée (sommaire / vision / domaines / détails / zone froide, règle de chargement, frontmatter enrichi du rôle graphe `depend_de`/`alimente`, budgets sommaire ≤ 200 cumulés / N1 ≤ 200 / N2 ≤ 300, circulation, anti-dérive, enforcement) ; `structures/knowledge-tree.md` gagne `99_archive/knowledge/` et les règles consolidées ; `scripts/check-project.sh` §8 étendu (budget sommaire cumulé, liens cassés depuis SUJETS.md, `.bak` hors `99_archive/`, warnings jamais bloquants) ; `AGENTS.md` racine documente la lecture du sommaire au démarrage quand Knowledge est active. Le plan un plan de l'atelier est arbitré — fusion partielle, à marquer. DEC-0042 reste réservée par le plan archivage (multi-progress, non actée). Vocabulaire « carte / territoire » renommé en « sommaire / livre » le même jour à la demande de l'utilisateur (CHG-20260822-1745).
- **Liens** : CHG-20260822-0918.

---

### DEC-0040 — Hermès reçoit le catalogue de skills par déclaration, pas par copie ; et une mesure vaut ce que vaut son instrument

- **Date** : 2026-08-08
- **Contexte** : le RETEX `retex-projet-life-skills-portables-hermes-external-dirs.md`, déposé par Hermès depuis le VPS, soutient que la copie physique globale retenue par DEC-0029 D3 et DEC-0034 n'est pas la bonne voie, et qu'un mécanisme natif la remplace avantageusement : `skills.external_dirs`, une clé de la configuration de profil qui désigne le catalogue `98_configuration/skills/` du projet comme dossier scanné. Deux constats l'étayaient : la copie globale ne serait pas vue par un déploiement profilé, et `blue-app` deviendrait visible après la pose de la déclaration. La contre-vérification menée le jour même depuis Claude Code a établi que **la conclusion est juste mais que la preuve ne l'était pas**. Les mesures du RETEX avaient été prises avec `hermes skills list`, une commande qui n'observe pas le registre réellement offert à l'agent : sur le même profil, elle renvoie 224 skills, le dossier du profil en contient 174, et le registre effectif en compte 148. `blue-app` apparaissait grâce à une copie globale déposée trois jours plus tôt, pas grâce à la déclaration ; et la contre-preuve était présente dans les mêmes données sans avoir été relevée, `radar-projets` n'apparaissant nulle part alors qu'il vivait dans le catalogue. Le mécanisme a donc été re-mesuré sur le chemin de code que l'agent emprunte, `scan_skill_commands()` : 148 commandes, `/radar-projets` offert, source le catalogue du projet, sans copie ni lien, et `SKILLS_DIR` résolvant vers le dossier du profil et non vers le dossier global.
- **Options envisagées** :
  - A. Canoniser `external_dirs` sur la foi du RETEX, sans re-mesure.
  - B. Rejeter l'évolution, la preuve produite étant cassée.
  - C. Re-mesurer avec le bon instrument, puis trancher sur le résultat.
  - D. Conserver la copie globale et lui ajouter un contrôle de dérive.
- **Choix** : C, avec adoption. `skills.external_dirs` devient la voie canonique côté Hermès ; la copie physique globale est abandonnée ; une variante propre à un agent passe par un lien symbolique dans le dossier de skills du profil. L'enseignement d'instrument est consigné comme règle dans `docs/skills-portables.md`. A est écarté : DEC-0036 interdit de transformer une réponse de modèle en règle du système, et le RETEX AllDebrid portait déjà sur un faux diagnostic remonté par une skill. B est écarté parce qu'une preuve mal instrumentée n'invalide pas la thèse, elle oblige à la mesurer correctement. D est écarté parce qu'il outillait la surveillance d'un artefact qui, sur un déploiement profilé, n'était même pas offert à l'agent.
- **Raison** : la déclaration supprime le second exemplaire au lieu d'en surveiller la dérive, ce qui referme définitivement le sujet ouvert par le constat 5 du RETEX d'un projet Code+Knowledge et par T-RETEX-2. Elle a aussi un mérite que la copie n'avait pas : elle porte sur le dossier, donc toute skill future du catalogue arrive sans geste d'installation. Et le défaut de la copie globale était plus grave que la dérive qu'on lui reprochait, puisqu'elle pouvait exister sur le disque sans jamais être offerte.
- **Conséquences** : `docs/skills-portables.md`, `agents/hermes.md` et `templates/skills/_squelette/INSTALL.md` décrivent la déclaration et non plus la copie, avec les deux pièges vérifiés (valeur en chaîne simple sous peine d'être ignorée en silence, bit d'exécution non propagé par la synchronisation) et la commande de re-vérification correcte. La justification de DEC-0029 D3 et de DEC-0034 sur ce point précis est corrigée, le reste de ces décisions tient. Le Mode 7 de la skill assistant gagne une sixième étape : offrir, après une mise à jour de méthode, le passage du parc de skills en mode portable, sans jamais rien migrer d'autorité. `docs/skills-portables.md` documente le motif « deux versions d'une même skill » comme signal de consolidation, et acte que le dispositif fonctionne sur les quatre agents en usage, OpenCode découvrant `.claude/skills/` et `.agents/skills/` sans installation propre (vérifié par lecture des chemins du binaire v1.18.15, non exercé en session). `check-project.sh` reste inchangé pour la quatrième version consécutive : il s'exécute sous le compte du projet et ne peut pas lire la configuration d'Hermès, la garantie reste documentaire. Le RETEX est corrigé sur place plutôt que laissé tel quel, faute de quoi sa preuve cassée serait relue plus tard comme vérifiée.
- **Liens** : CHG-20260808-1130, T-RETEX-3, DEC-0029, DEC-0034, DEC-0036, DEC-0038.

---

### DEC-0039 — La détection de mise à jour passe au rituel de reprise, le contrôle local cesse de prétendre y répondre

- **Date** : 2026-08-08
- **Contexte** : quatre projets structurés avaient accumulé jusqu'à **neuf versions de retard** sans que rien ne le signale. Diagnostic vérifié sur `SYNC/un projet Life` (projet en v0.11.0, méthode en v0.20.0) : son propre `check-project.sh` affichait `[ok] suit MyProjectOS v0.11.0 (version courante)`. La section 0 du script compare `version_methode:` de `PROJECT.md` au fichier `VERSION` **du projet**, or `--update-method` rafraîchit les deux ensemble (`scripts/init-project.sh:141`) : ces valeurs ne divergent qu'en cas de mise à jour interrompue. Le contrôle vérifie une cohérence interne et **ne peut structurellement pas** détecter qu'une version plus récente est publiée, faute de réseau. Or le Mode 7 de la skill assistant avait pour déclencheur « avertissement de version dans `check-project.sh` », un avertissement qui ne peut pas se produire. La chaîne était donc rompue aux deux bouts : le seul contrôle lancé à chaque vérification était aveugle sur le sujet, et `scripts/check-update.sh`, qui interroge correctement le dépôt distant, n'était lancé que si quelqu'un y pensait. Rien de périodique, rien d'automatique.
- **Options envisagées** :
  - A. Statu quo, avec une consigne de lancer `check-update.sh` de temps en temps.
  - B. Faire interroger le dépôt distant par `check-project.sh`.
  - C. Déclencher `check-update.sh` au rituel de reprise (Mode 1), et rendre le message du contrôle local honnête.
  - D. Ajouter un contrôle réseau périodique dans un hook (`hook-stop-progress.sh` ou un nouveau hook), pour une garantie déterministe.
- **Choix** : option C.
- **Raison** : A est le régime qui a produit les neuf versions de retard. B changerait la nature de `check-project.sh`, qui est aujourd'hui local, rapide et utilisable hors ligne, et le rendrait dépendant du réseau pour un besoin qui ne se pose qu'une fois par session, pas à chaque exécution. D donnerait la garantie déterministe que C n'a pas, mais fait entrer un appel réseau dans un hook exécuté à chaque fin de session, avec ses délais, ses blocages possibles et un throttling à concevoir : c'est une montée de cran séparée, à instruire avec sa propre preuve, et le rituel de reprise est de toute façon le bon moment puisque c'est là que la mise à jour peut être proposée et validée. C rétablit la chaîne au niveau le plus bas qui la rende fonctionnelle, et supprime surtout l'affirmation fausse qui rassurait à tort.
- **Vérification par exécution (exigée par DEC-0036)** : cinq cas sur des projets fabriqués pour le test, plus le diagnostic d'origine sur un projet réel. (1) Projet **cohérent mais en retard**, le cas des quatre projets : le contrôle local répond désormais « empreinte cohérente : projet installé en v0.11.0 (contrôle local ; pour savoir si une version plus récente est publiée : `sh scripts/check-update.sh`) », au lieu de « version courante ». (2) **Mise à jour interrompue** (`PROJECT.md` en v0.11.0, artefacts en v0.20.0) : avertissement explicite « mise à jour à moitié appliquée, relancer `--update-method` », sortie 0, non bloquant. (3) **Détection amont** sur le projet en retard : `[!] Mise à jour disponible : projet en v0.11.0, méthode en v0.20.0`, code de sortie **10**. (4) **Hors réseau** (dépôt injoignable) : message explicite et code de sortie **0**, donc une reprise n'est jamais ni ralentie ni bloquée. (5) **Projet à jour** : `[ok]`, code 0. `shellcheck -S warning` passe sur les deux scripts.
- **Conséquences** : `skills/my-project-os/SKILL.md` gagne une étape 3 au Mode 1 (reprise), qui lance `check-update.sh` une fois par session avant de proposer l'itération, avec quatre règles : silence total si le réseau manque ou si le projet est à jour, annonce en une phrase et proposition du Mode 7 en cas de retard, refus non reproposé de la session et consigné dans `PROGRESS.md` au-delà de trois versions mineures de retard, et interdiction d'appliquer une mise à jour dans le rituel de reprise (c'est une action validée). Le déclencheur du Mode 7 est corrigé : il ne renvoie plus à un avertissement impossible. `scripts/check-project.sh` garde son contrôle local mais cesse de le formuler en « version courante » ; ses deux messages d'écart nomment désormais la cause réelle, une mise à jour à moitié appliquée, au lieu de suggérer une mise à jour de la méthode. `docs/versioning.md` gagne un tableau qui oppose les deux scripts (ce qu'ils regardent, réseau ou non, à quelle question ils répondent) et documente qui déclenche la détection. **Limite assumée** : la garantie reste au niveau « skill », donc dépendante de l'exécution de l'agent, comme le rappelle le dernier garde-fou de la skill. Une garantie déterministe supposerait l'option D, qui reste ouverte. **Ironie structurelle à connaître** : ce correctif est lui-même un artefact de méthode, donc les quatre projets en retard ne le recevront qu'après une mise à jour manuelle. Après quoi ils se signaleront seuls. Version portée à `0.21.0` (nouvelle règle, rien ne casse).
- **Liens** : CHG-20260808-0015, T-UPD-1. Répare le déclencheur posé par DEC-0022 (manifest et `check-update.sh`) et le Mode 7 de la skill. Applique DEC-0036 (preuve exécutée avant montée de cran, un cran à la fois : l'option D est laissée à une décision distincte).

---

### DEC-0038 — RETEX d'un projet Code+Knowledge arbitré : cinq évolutions retenues, contrôle de dérive Hermès écarté sur preuve

- **Date** : 2026-08-07
- **Contexte** : le RETEX d'un projet Code+Knowledge (un RETEX de l'atelier, CHG-20260807-1915) proposait six évolutions, laissées à l'arbitrage sous T-RETEX-1. La sixième, un contrôle de dérive entre la copie Hermès d'une skill et sa source projet, portait la même règle que la seule piste canonique du RETEX AllDebrid (T-RETEX-2), les deux devant être instruites ensemble. Le RETEX laissait par ailleurs un point explicitement ouvert : pour `mainwp-ssh`, `platforms: [macos]` produit le bon effet mais pour une raison techniquement fausse.
- **Options envisagées** :
  - A. Adopter les six évolutions telles que proposées.
  - B. Adopter les cinq premières et instrumenter la sixième dans `check-project.sh`.
  - C. Adopter les cinq premières et écarter la sixième si la mesure ne la soutient pas.
  - D. N'adopter que la cinquième (renvoi vers le squelette), qui traite la cause racine à coût quasi nul, et laisser le reste ouvert.
- **Choix** : option C.
- **Vérification par exécution (exigée par DEC-0036 avant toute montée de cran)** : mesure en lecture seule sur le VPS, sous les deux utilisateurs concernés. (1) **Le contrôle proposé est infaisable là où il devrait tourner** : `check-project.sh` s'exécute depuis le dossier projet, donc sous `utilisateur`, et `ls /root/.hermes/skills/` renvoie `Permission denied` ; les projets vivent sous `/home/utilisateur/projects/`, les skills d'Hermès sous `/root/.hermes/`. Le contrôle resterait silencieux exactement là où on l'attend. (2) **La dérive redoutée n'existe pas** : une seule skill de projet est réellement installée chez Hermès, `blue-app` ; `diff -rq` avec sa source `un projet Life` ne relève **aucun écart**, malgré 24 jours d'écart de date de modification, versions déclarées identiques (1.2.0). (3) **L'écart réel est ailleurs et il est correct** : 8 des 9 skills de projet ne sont pas installées chez Hermès, dont les 7 d'un projet Code+Knowledge, ce qui est précisément la conclusion de l'audit de portabilité de ce projet ; un contrôle de couverture ne produirait donc que des faux positifs. (4) **La vraie dérive est dans le périmètre de T-RETEX-2 mais hors du dépôt** : entre le profil `projet-life` et le dossier global d'Hermès, **15 skills sur 31 divergent**, sur 15 profils portant chacun 31 à 36 skills. Ce constat est une mesure, pas un diagnostic : cette divergence peut être une personnalisation voulue par Hermès, dont MyProjectOS ne connaît pas la sémantique.
- **Raison** : A et B outilleraient un problème dont la mesure établit qu'il ne se produit pas, avec un contrôle que les permissions rendent muet, ce que DEC-0036 interdit explicitement (preuve exécutée avant toute montée de cran, pas de règle née d'une supposition). C'est le même piège que DEC-0037 vient de désamorcer sur les 20 000 caractères, à une version d'intervalle. D sous-utilise un RETEX dont quatre autres évolutions sont peu coûteuses et déjà éprouvées sur huit skills réelles. C retient ce qui est démontré et écarte ce qui ne l'est pas, en traçant la mesure pour que la question ne soit pas réinstruite dans six mois.
- **Conséquences** : les évolutions 1 à 5 sont appliquées, avec deux écarts assumés par rapport à la lettre du RETEX. **Écart 1, un artefact au lieu de deux** : le RETEX proposait un `98_configuration/AUDIT_SKILLS.md` (constat 1) *et* un tableau d'inventaire dans le `README.md` de `98_configuration/skills/` (constat 4), dont les colonnes sont un sous-ensemble des premières. Un seul fichier est retenu, `98_configuration/skills/README.md` (gabarit `templates/configuration/README_SKILLS.md`), l'audit devenant l'acte de le remplir et non un document de plus ; le détail par opération vit dans l'`INSTALL.md` de chaque skill. La règle « une information, un seul endroit » prime, et l'invariant « aucun nouveau registre obligatoire sans besoin démontré » vaut ici comme il valait pour DEC-0036. **Écart 2, pas de huitième mode** : le rattrapage d'un parc de skills devient un déclencheur du Mode 2 (Orientation) de `skills/my-project-os/SKILL.md` plutôt qu'un mode supplémentaire dans une skill qui en compte déjà sept. Le squelette gagne un champ `portable:` optionnel de premier niveau à quatre valeurs (`oui` par défaut si absent, `partiel`, `conditionnel`, `non`), documentation pure assumée comme telle, avec la règle de cohérence « toute valeur `non` ou `partiel` d'origine technique s'accompagne d'un `platforms:` restrictif ». Aucun contrôle ne l'accompagne : ce serait deux crans d'un coup, la question se rouvrira quand un parc réel l'utilisera. `templates/skills/_squelette/INSTALL.md` gagne un tableau « limites par environnement » et une section « ne pas installer ». **Le point ouvert sur `mainwp-ssh` est tranché : pas de `platforms:` pour une restriction par décision.** `platforms:` dit « ne peut pas tourner ici », pas « ne doit pas être offerte ici » ; le jour où un Hermès tourne sur macOS, `platforms: [macos]` lui offrirait la skill précisément dans le cas qu'on voulait interdire, alors que la frontière visait l'agent joignable depuis un téléphone et non le système d'exploitation. Le mécanisme correct est la non-installation, qui pour Hermès est dure et non déclarative puisque son installation est une copie physique. **La sixième évolution est écartée**, et T-RETEX-2 est close côté dépôt méthode : ses trois pistes relèvent désormais toutes de la gouvernance Hermès. `scripts/check-project.sh` reste inchangé pour la troisième version consécutive. La documentation de ce dispositif, jusqu'ici éparpillée entre le squelette, `docs/OUTILS.md`, `agents/hermes.md` et quatre décisions, est rassemblée dans un document de référence unique, `docs/skills-portables.md`, qui distingue explicitement les affirmations vérifiées par exécution des conventions non contrôlées : c'est la contrepartie documentaire de deux corrections successives où une règle tenue pour acquise n'a pas survécu à la mesure. Version portée à `0.20.0`.
- **Liens** : CHG-20260807-2230, un RETEX de l'atelier, un RETEX de l'atelier, T-RETEX-1, T-RETEX-2. Applique DEC-0036 (montée de cran adossée à une preuve exécutée). Complète DEC-0037 (partage `platforms:` / `portable:`). Prolonge DEC-0034 (skills portables, installation par agent).

---

### DEC-0037 — Limites Hermès vérifiées : deux affirmations fausses corrigées, filtre natif `platforms:` adopté, `environments:` écarté

- **Date** : 2026-08-07
- **Contexte** : le squelette de skill portable prescrivait « `SKILL.md` sous 20 000 caractères (seuil de troncature Hermès) », et `agents/hermes.md` décrivait un seuil fixe de 20 000 (DEC-0020). Deux fichiers du dépôt dépassaient ce seuil sans que rien ne le signale : `skills/my-project-os/SKILL.md` (21 245 caractères) et `templates/skills/blue-app/SKILL.md` (21 689 caractères), ce dernier ayant franchi le seuil malgré une vigilance explicite posée en juillet. Un chantier de découpage allait être lancé. La vérification préalable sur le VPS (lecture du code Hermès, commit `015aae836` du 2026-08-04) a établi trois faits. (1) La troncature `_truncate_content()` de `agent/prompt_builder.py` n'est appelée que par les cinq chargeurs de fichiers de contexte racine (`AGENTS.md`, `CLAUDE.md`, `.hermes.md`, `SOUL.md`, `.cursorrules`) ; les `SKILL.md` sont lus intégralement par `read_text()` sans plafond, et quatre skills livrées avec Hermès dépassent 20 000 sur cette installation, dont `hermes-agent/SKILL.md` à 74 278 caractères. (2) Le seuil de 20 000 n'est plus une limite mais un plancher : la valeur est dérivée de la fenêtre du modèle (`context_length × 4 × 0,06`, plafond 500 000), et `context_file_max_chars` est absent de la configuration du VPS. (3) Hermès lit déjà deux champs de frontmatter qui filtrent activement les skills, `platforms:` et `environments:` (`agent/skill_utils.py:226/251/335`), appliqués à l'offre dans `agent/skill_commands.py:403-409`, avec « champ absent égale compatible partout » comme défaut rétrocompatible. Preuves complètes et procédure de re-vérification : un plan de l'atelier.
- **Options envisagées** :
  - A. Statu quo : conserver la règle des 20 000 dans le squelette et découper `blue-app` et `my-project-os` par précaution.
  - B. Corriger les deux affirmations fausses et s'arrêter là.
  - C. Corriger les affirmations **et** porter les filtres natifs au squelette, en articulant le champ `portable:` du RETEX d'un projet Code+Knowledge avec `platforms:` au lieu de le doubler.
  - D. Idem C, plus un contrôle de taille des `SKILL.md` dans `check-project.sh` sur un seuil recalculé.
- **Choix** : option C.
- **Raison** : A propage une règle inventée dans toute skill créée depuis le squelette, et déclencherait un refactoring de deux fichiers qui sont en réalité à 40 % et 54 % du budget officiel Anthropic (500 lignes de corps). D est réfutée par DEC-0036 elle-même, qui interdit de transformer une supposition en règle du système et exige une preuve exécutée avant toute montée de cran : outiller un seuil dont on vient d'établir qu'il ne s'applique pas serait le contre-exemple parfait de la règle posée la veille. B laisse sur la table un mécanisme natif, gratuit et rétrocompatible qui traite la cause même du RETEX d'un projet Code+Knowledge (huit skills macOS proposées puis échouant sur un VPS Linux, alors que `platforms: [macos]` les aurait écartées avant l'offre). C remplace de la documentation par un mécanisme, ce qui est le sens même de l'échelle de fermeté de DEC-0036.
- **Vérification par exécution (exigée par DEC-0036 avant toute montée de cran)** : les deux filtres ont été appelés directement dans l'interpréteur du venv d'Hermès sur le VPS, sans créer ni modifier de skill. Un test naïf par `hermes skills list` aurait été trompeur, ce lanceur étant un wrapper bash qui lit le système de fichiers et court-circuite le filtre. Résultat : `platforms:` valide **6 cas sur 6** (`[macos]` et `[windows]` écartés sur Linux, `[linux]` et `[macos, linux]` offerts, champ absent et liste vide compatibles partout). `environments:` est en revanche **écarté** : `environments: [docker]` renvoie `True` sur un VPS qui n'est pas un conteneur (ni `/.dockerenv`, ni `/run/.containerenv`, ni marqueur cgroup, PID 1 `systemd`), parce que `is_container()` cherche `containerd` dans `/proc/self/mountinfo` et que Docker est installé sur l'hôte. Ce test a donc évité de canoniser un mécanisme défaillant.
- **Conséquences** : `templates/skills/_squelette/SKILL.md` perd l'affirmation des 20 000 caractères et gagne le champ `platforms:` documenté au frontmatter, avec la règle « absent égale compatible partout ». `environments:` est explicitement **hors périmètre** : ses trois seules valeurs reconnues (`kanban`, `docker`, `s6`) sont internes à l'infrastructure Hermès et ne servent aucun besoin de portabilité de MyProjectOS, et sa détection est démontrée faillible. Un tag non reconnu n'y écarte d'ailleurs jamais la skill (`fail open`), donc une faute de frappe n'y filtrerait rien en silence. `templates/skills/_squelette/INSTALL.md` articule `platforms:` avec la section d'installation par agent. `agents/hermes.md` corrige le seuil (plancher d'un calcul dynamique, pas une limite fixe), ajoute le troisième levier (un modèle à plus grande fenêtre) et documente le filtre natif `platforms:`, en signalant `environments:` comme existant mais écarté du canon avec sa raison. `scripts/check-project.sh` reste inchangé : `HERMES_MAX_CHARS=20000` demeure défendable puisque 20 000 est le repli réel quand la fenêtre du modèle est inconnue, mais il est désormais qualifié de seuil de prudence et non de limite. Le champ `portable:` du RETEX d'un projet Code+Knowledge (évolution 2, T-RETEX-1) survit avec un rôle redéfini : il porte ce que la machine ne peut pas déduire (`partiel`, `conditionnel`, et le « non portable **par décision** » du cas `mainwp-ssh`), tandis que `platforms:` porte l'incompatibilité technique et doit accompagner systématiquement une valeur `non` ou `partiel` d'origine technique. Limite consignée : `hermes skills list` n'extrait du frontmatter que `description`, `version` et `author`, donc un champ `portable:` n'y apparaîtra pas. L'externalisation des recettes de `blue-app` vers un fichier compagnon est reclassée en confort (économie de contexte au titre du progressive disclosure) et sort du périmètre des corrections. DEC-0020 n'est pas annulée : son contrôle reste valide, seul son fondement chiffré est requalifié.
- **Liens** : CHG-20260807-2047, un plan de l'atelier, T-RETEX-1. Requalifie le fondement factuel de DEC-0020. Applique DEC-0036 (montée de cran adossée à une preuve exécutée, pas de règle née d'une supposition). Reconfigure l'évolution 2 du RETEX d'un projet Code+Knowledge.

---

### DEC-0036 — Boucle de correction gouvernée : une échelle de promotion et un statut de clôture pour les RETEX

- **Date** : 2026-08-07
- **Contexte** : la méthode capitalise déjà par `RETEX/`, `DECISIONS.md`, les skills et les hooks, mais aucune règle ne dit quand une leçon monte en fermeté, ni qui referme un RETEX. Le plan Pro Workflow identifiait ce manque (A3, un plan de l'atelier, priorité « très haute »). La revue complète du backlog d'évolution du 2026-08-07 l'a démontré sur pièces : sur 7 RETEX, 3 portaient un statut faux ou jamais mis à jour (`98_configuration` et `doublon-archives` marqués « à évaluer » alors qu'ils sont intégrés depuis v0.7.0/v0.8.0 ; comptabilité marqué « à convertir » alors que sa section 1 est intégrée depuis v0.5.0), et 4 plans dormaient sans qu'on sache s'ils avaient été refusés ou simplement oubliés. Le mot « RETEX » n'était même pas défini dans le glossaire, alors que trois documents du canon s'appuient dessus. Aggravant : la veille upstream d'août signale que Harness v5 a ajouté un audit log de déclenchement de règles, c'est-à-dire la traçabilité de l'enforcement, précisément ce qui manquait ici en amont.
- **Options envisagées** :
  - A. Statu quo : laisser le jugement de promotion à l'agent au cas par cas, corriger les 3 statuts faux et s'arrêter là.
  - B. Formaliser l'échelle de promotion dans la documentation seule (`docs/governance.md` + garde-fou de la skill), sans contrôle déterministe.
  - C. Formaliser l'échelle **et** normaliser le statut des RETEX en valeurs fermées, avec un contrôle dans `check-project.sh` qui signale un statut absent, hors nomenclature, ou fermé sans référence justifiant la clôture.
  - D. Créer un registre dédié (`LEARNINGS.md`) recensant les leçons et leur état d'avancement.
- **Choix** : option C.
- **Raison** : A est réfutée par les faits, c'est exactement le régime qui a produit les 3 statuts faux. B laisse la règle au niveau « documentation » de l'échelle d'enforcement, or DEC-0016 a déjà tranché qu'une règle sans détection concrète est creuse, et l'ironie serait complète pour une règle qui décrit justement comment une règle devient déterministe. D est explicitement écarté par le plan A3 et par l'invariant « aucun nouveau registre obligatoire sans RETEX démontrant le besoin » : les cinq surfaces existantes couvrent les cinq crans, le défaut n'était pas le repérage mais l'absence de statut de clôture. C ajoute le minimum vérifiable, sans nouveau fichier.
- **Conséquences** : `docs/governance.md` gagne une section « Boucle de correction gouvernée » (échelle à cinq crans correction locale → RETEX → procédure → skill → hook/check ; les cinq exigences de toute montée de cran ; définition du RETEX comme surface et de ses cinq statuts fermés ; règle du refus consigné et non reproposé, prolongement du principe 12 et de DEC-0033 ; interdiction de l'écriture automatique depuis une réponse de modèle et de la création réflexe d'un registre). `docs/enforcement.md` relie les trois couches à cette échelle (une règle n'y naît pas, elle y monte) et documente le nouveau contrôle. `docs/glossary.md` définit enfin « RETEX » et « Boucle de correction gouvernée ». `skills/my-project-os/SKILL.md` gagne deux garde-fous permanents : proposer la montée d'un cran (jamais l'appliquer, un cran à la fois, refus consigné et non reproposé), et ne jamais transformer une réponse de modèle en règle du système. `scripts/check-project.sh` gagne la section 11 « RETEX », non bloquante, active seulement si un dossier `RETEX/` existe. Dogfooding : les 7 RETEX du dépôt sont normalisés, dont les 3 aux statuts faux. Un projet n'a pas de `RETEX/` obligatoire, rien n'est ajouté au Core. Version portée à `0.18.0` (nouvelle capacité, rien ne casse).
- **Liens** : CHG-20260807-1923, A3 de un plan de l'atelier, T-PLAN-6. Prolonge DEC-0016 (une règle sans détection est creuse) et DEC-0033 (un écart assumé ne se re-signale pas indéfiniment).

---

### DEC-0035 — Clôture de session : répondre d'abord, déléguer la tenue des registres à un sous-agent ensuite

- **Date** : 2026-08-03
- **Contexte** : le Mode 4 (Clôture) de la skill assistant impose l'ordre « mettre à jour PROGRESS/CHANGELOG/DECISIONS/TASKS » PUIS « produire le résumé ». L'utilisateur signale (hors dépôt méthode, dans une session généraliste) que cet ordre le fait attendre la tenue des registres avant d'obtenir sa réponse, quel que soit l'agent ou le projet concerné, ce qui est contraire à ce qu'il attend : la réponse à sa question passe en premier, la tenue des fichiers sacrés est un travail d'arrière-plan délégué. Le `CLAUDE.md` global de l'utilisateur porte la même ambiguïté (« mettre à jour... avant interruption ou changement de sujet », sans préciser l'ordre relatif à la réponse), et sa section « Délégation aux sous-agents » ne listait pas la tenue des registres MyProjectOS comme tâche déléguable.
- **Options envisagées** :
  - A. Statu quo : garder l'ordre actuel, considérer que le résumé de clôture EST la réponse donc qu'il n'y a pas de délai perçu.
  - B. Inverser l'ordre dans le Mode 4 (produire le résumé d'abord, mettre à jour les fichiers ensuite), en gardant la mise à jour synchrone dans le même tour de l'agent.
  - C. Inverser l'ordre ET déléguer explicitement la mise à jour des fichiers Core à un sous-agent (lancé en parallèle du résumé ou juste après), avec une mention de confirmation courte une fois la mise à jour faite.
- **Choix** : option C.
- **Raison** : A est réfutée par le signalement direct de l'utilisateur, en particulier quand le Mode 4 se déclenche sur un changement de sujet au milieu d'une question ponctuelle plutôt que sur une vraie fin de session. B corrige l'ordre mais garde devant l'utilisateur le coût en tours d'agent de la lecture/écriture des quatre fichiers Core. C aligne la skill sur le principe de délégation déjà établi côté `CLAUDE.md` global (agents `Explore`, `Snipper`, `general-purpose`) et tient le principe 7 « Reprise à froid » sans en faire payer le coût en synchrone à l'utilisateur.
- **Conséquences** : `skills/my-project-os/SKILL.md`, Mode 4 réordonné (résumé produit en premier, délégation de la mise à jour des fichiers Core à un sous-agent `general-purpose` en parallèle ou juste après, mention de confirmation courte en fin, suggestion de `/clear` inchangée en dernière étape). Nouveau principe 13 dans `docs/principles.md` (« Répondre avant de tenir les registres »). En miroir, hors dépôt méthode, le `CLAUDE.md` global de l'utilisateur (`~/.claude/CLAUDE.md`) est corrigé : section PROGRESS.md reformulée pour lever l'ambiguïté de l'ordre, section Délégation aux sous-agents étendue à la tenue des fichiers de suivi. Aucun changement de `check-project.sh` : l'ordre dans lequel un agent produit ses actions au fil d'une session n'est pas un fait vérifiable a posteriori sur le disque. Version portée à `0.17.0` (nouvelle capacité comportementale, rien ne casse).
- **Liens** : CHG-20260803-2248.

---

### DEC-0034 — Skills portables : proposition systématique + lien symbolique, correction du chemin Codex

- **Date** : 2026-07-15
- **Contexte** : le pattern « skill technique portable » (`98_configuration/skills/<skill>/` en source canonique + copie par agent, DEC-0027 à DEC-0030) reste cantonné aux outils du catalogue (`docs/OUTILS.md`) et aux skills utilitaires sans compte. Le dogfood du projet un projet Code (`un projet Code local`, hors dépôt méthode, neuf skills dont six bespoke, piloté par Claude Code et Codex) fait remonter deux constats vérifiés en exécution (un RETEX de l'atelier) : (1) le chemin projet réel de découverte de Codex est `.agents/skills/`, alors que le canon documente encore `.codex/skills/` (hérité de la vérification de la brique Blue, DEC-0029) ; (2) une installation par lien symbolique relatif (au lieu de `cp -r`) élimine toute dérive entre la source canonique et les copies installées, exactement le risque qui avait motivé le dossier `98_configuration/` (RETEX d'un projet Life, DEC-0026).
- **Options envisagées** :
  - A. Statu quo : le pattern reste réservé au catalogue d'outils, activé seulement à la demande explicite pour une skill bespoke ; seules les deux corrections factuelles (chemin Codex, squelette) sont propagées.
  - B. Rendre le pattern systématique par défaut (proposé à toute nouvelle skill projet), installation par copie physique (`cp -r`, comme aujourd'hui).
  - C. Rendre le pattern systématique par défaut, installation par lien symbolique relatif pour Claude Code et Codex.
- **Choix** : option C.
- **Raison** : la portabilité multi-agents ne se limite pas aux outils catalogués — dès qu'un projet est piloté par plusieurs agents, n'importe quelle skill bespoke rencontre le même besoin (cas vérifié : les six skills métier `bespoke` de un projet Code). Le lien symbolique supprime la dérive source/copie plutôt que de la déplacer (B la laisse identique au risque déjà documenté). Rester optionnel (A) laisserait chaque projet réinventer sa propre variante, comme un projet Code l'a fait en dehors du canon.
- **Conséquences** : `templates/skills/_squelette/INSTALL.md` et `templates/skills/blue-app/INSTALL.md` corrigent le chemin Codex (`.agents/skills/`) et remplacent `cp -r` par `ln -s` (relatif) pour Claude Code et Codex ; Hermès reste en copie physique globale, DEC-0029 D3 non rediscutée (la contrainte anti-conflit Syncthing qui l'a motivée reste valable, aucun contexte nouveau). `skills/my-project-os/SKILL.md` : correction de la ligne 192 (Garde-fous) et nouveau garde-fou permanent — à la création de toute nouvelle skill technique de projet (catalogue ou bespoke), proposer systématiquement la pose en `98_configuration/skills/<skill>/` avec lien symbolique vers l'emplacement natif de chaque agent présent sur le projet, jamais imposé. `structures/core-tree.md` et `docs/OUTILS.md` généralisent la description du dossier `98_configuration/skills/` au-delà du seul catalogue. `scripts/check-project.sh` gagne une section non bloquante détectant un lien symbolique cassé sous `.claude/skills/` ou `.agents/skills/` pointant vers `98_configuration/skills/`. Version portée à `0.16.0` (nouvelle capacité, rien ne casse). Rétrofit des skills déjà installées par copie physique (Blue notamment sur les projets existants) : jamais automatique, à la discrétion de chaque projet.
- **Liens** : CHG-20260715-1954.

---

### DEC-0033 — `02_sujets/` est une suggestion, pas un nom imposé : tolérance de nommage + traçage de l'écart

- **Date** : 2026-07-14
- **Contexte** : en testant DEC-0032, on constate qu'un projet ayant déjà organisé sa racine par sujets sous un autre nom que `02_sujets/` (ex. `02_thematique/`) reçoit quand même l'avertissement « aucun 02_sujets/ », alors qu'il est déjà organisé — un faux positif confirmé par exécution. L'utilisateur refuse tout renommage automatique ou suggéré comme seule option : la méthode doit accompagner, pas prescrire un nom unique. Si l'utilisateur choisit délibérément de garder un autre nom, ce choix doit être respecté et mémorisé pour ne plus être reproposé, y compris après une mise à jour de la méthode.
- **Options envisagées** :
  - A. Garder la détection stricte sur le nom `02_sujets/` et laisser le faux positif (documentation seule, « c'est un avertissement, ignore-le »).
  - B. Renommer automatiquement ou proposer le renommage comme seule issue possible.
  - C. Rendre la détection tolérante à tout dossier racine `02_<nom>` (hors `02_work/`), et donner à la skill assistant une consigne de proposition unique (jamais répétée) + un mécanisme d'enregistrement de l'écart dans le `DECISIONS.md` du **projet** (pas de la méthode) quand l'utilisateur choisit de garder son propre nom.
- **Choix** : option C.
- **Raison** : A laisse un signal faux et non actionnable vivre indéfiniment, contraire au principe « avertissement utile, jamais du bruit ». B contredit frontalement la demande explicite de l'utilisateur et le principe déjà établi que la réorganisation reste un geste humain (DEC-0032). C est cohérent avec la philosophie déjà en place ailleurs dans la méthode (ex. dossiers numérotés « à la demande », DEC-0002) : proposer une fois, respecter le choix, ne jamais insister. Devient le principe 12 de `docs/principles.md` (« Suggestion, pas prescription unique »), généralisable au-delà de ce seul cas.
- **Conséquences** : `scripts/check-project.sh` (section 2ter) et `scripts/hooks/hook-pre-write.sh` reconnaissent tout dossier racine `02_<nom>` (autre que `02_work/`) comme « déjà organisé », quel que soit le nom exact — testé par exécution (plus d'avertissement avec `02_thematique/`, comportement inchangé sur tous les autres scénarios : seuil sans dossier, `02_sujets/` canon, fichier sacré, projet Code, blocages binaire/espace). `skills/my-project-os/SKILL.md` (Mode Orientation) : avant de proposer l'organisation par sujets, vérifier si un dossier `02_*` existe déjà et si le `DECISIONS.md` du projet documente un choix de nom ; sinon proposer une fois l'alignement sur `02_sujets/` ; en cas de refus, consigner immédiatement une entrée `DEC-XXXX` dans le `DECISIONS.md` **du projet** (nom retenu, raison si donnée) pour ne plus jamais reproposer. La lecture d'un sujet (« l'état du dossier X ») cherche `02_sujets/` ou, à défaut, le dossier documenté par le `DECISIONS.md` du projet. `structures/life-tree.md` précise que `02_sujets/` est un nom suggéré, pas imposé. Nouveau principe 12 dans `docs/principles.md`.
- **Liens** : CHG-20260714-2254.

---

### DEC-0032 — Slot 02 spécialisé par extension : `02_sujets/` pour Life, `02_work/` inchangé pour Code

- **Date** : 2026-07-14
- **Contexte** : le un RETEX de l'atelier (2026-07-14) documente que deux projets Life distincts ont chacun réinventé, séparément et par imitation humaine directe, un dossier de rangement thématique (`02_SUJETS/` puis `02_sujets/`), en collision non détectée avec `02_work/` du socle Core (`structures/core-tree.md`), qui réserve déjà ce préfixe à « travail actif en cours ». Aucun garde-fou (hook, `check-project.sh`, skill) n'a signalé la collision. L'utilisateur confirme vouloir ce motif comme approche par défaut de tout projet Life suivant plusieurs sujets, avec le numéro 02 et le nom « sujets » (préférence explicite), tout en excluant que cela affecte les projets Code qui n'ont pas ce besoin.
- **Options envisagées** :
  - A. Renommer `02_work/` globalement dans le Core en `02_sujets/`, pour tous les types de projets.
  - B. Garder `02_work/` partout tel quel et réserver un tout autre préfixe (ex. dans la plage Life `05`-`08`, ou un nouveau numéro) pour l'organisation thématique.
  - C. Spécialiser le slot `02` par extension : le Core garde `02_work/` (générique, « travail actif », tous types) ; l'extension Life le redéfinit explicitement en `02_sujets/` pour les projets Life/Hybrid (organisation par sujets, sous-dossiers `Sxx_NomDuSujet/`) ; Code garde `02_work/` sans aucun changement.
- **Choix** : option C.
- **Raison** : A casserait la sémantique de `02_work/` pour les projets Code (« travail actif en cours », un sens générique qui leur convient) sans bénéfice réel côté Code. B ignore que les deux projets réels ont spontanément choisi le numéro 02, pas un autre, et éloignerait un motif qui structure souvent l'essentiel du contenu Life vers le bas de l'arborescence. C réconcilie la préférence explicite de l'utilisateur (numéro 02, nom « sujets ») avec la préservation de la sémantique Code, et codifie une pratique qui a émergé deux fois indépendamment plutôt que d'en inventer une troisième.
- **Conséquences** : `structures/life-tree.md` documente `02_sujets/` comme override du slot 02 pour Life/Hybrid (sous-dossiers `Sxx_NomDuSujet/`, `02_sujets/INDEX.md`) ; `structures/core-tree.md` renvoie vers ce cas particulier depuis la ligne `02_work/` ; `docs/NAMING-CONVENTIONS.md` fixe le nommage des sous-dossiers `Sxx_` ; gabarit `templates/extensions/life/INDEX.md` (posé à la demande, jamais par `init-project.sh` automatiquement, cohérent avec DEC-0002) ; `skills/my-project-os/SKILL.md` (Mode Orientation) suggère proactivement l'organisation par sujets dès qu'un projet Life accumule des fichiers thématiques en racine ; `scripts/check-project.sh` avertit (jamais bloquant) si un projet Life a 5 fichiers `.md` thématiques ou plus à la racine sans `02_sujets/`. Rétrofit des projets existants : jamais automatique, `--update-method` ne touche jamais le contenu d'un projet (principe déjà posé par DEC-0025) ; la détection reste une suggestion, la réorganisation reste un geste humain à chaque projet. deux projets Life sont déjà conformes a posteriori (réorganisés manuellement avant cette décision). **Cas Hybrid (Life+Code)** : `02_sujets/` l'emporte systématiquement sur `02_work/`, tranché avec l'utilisateur — les dossiers dédiés de l'extension Code (`05_specs/` à `09_scripts/`, `src/`) couvrent déjà le travail actif côté code, donc `02_work/` n'y ajoutait qu'un fourre-tout redondant ; `check-project.sh` applique déjà la règle Life à `*Hybrid*`, désormais documentée explicitement dans `structures/core-tree.md`, `life-tree.md` et `code-tree.md`. **Garde-fou temps réel** : l'utilisateur précise que le déclencheur initial était purement visuel (constat a posteriori d'une racine encombrée), sans aucun garde-fou actif au moment de la création des fichiers — `check-project.sh` seul ne rattrape le problème qu'à l'exécution manuelle. `hook-pre-write.sh` (PreToolUse Write) gagne donc la même règle en temps réel : avertissement `systemMessage` (non bloquant, cohérent avec la fermeté hybride de `docs/enforcement.md`) dès qu'un nouveau `.md` à la racine d'un projet Life/Hybrid porterait le compte de fichiers thématiques à 5 ou plus sans `02_sujets/`. Documenté dans `docs/enforcement.md` (nouvelle section 5) et `.claude/skills/validate/SKILL.md`.
- **Version portée à `0.14.0` (nouvelle capacité, rien ne casse).**
- **Liens** : CHG-20260714-2039.

---

### DEC-0031 — Secrets VPS : SOPS + age remplace Infisical auto-hébergé, saisie hors-LLM via hook `/secret` (supersède D2 de DEC-0030)

- **Date** : 2026-07-13
- **Contexte** : la D2 de DEC-0030 (Infisical auto-hébergé sur VPS, actée le matin même) a été soumise le jour même à son banc d'essai réel : trois heures d'installation en échec sur le VPS. L'utilisateur tranche : abandon d'Infisical self-host (« on va vite switcher sur une autre option »). Bitwarden Secrets Manager est écarté comme voie de repli (devenu payant). Le besoin, lui, ne change pas : plus de fichiers `.env` en clair éparpillés sur le VPS, gratuité, et pilotage possible depuis la seule interface de l'utilisateur en mobilité (chat Telegram d'Hermès).
- **Options envisagées** :
  - A. Persister sur Infisical auto-hébergé (dépannage de l'installation).
  - B. Vaultwarden auto-hébergé pour garder l'outillage `bws` gratuitement.
  - C. OpenBao (fork open source de Vault).
  - D. SOPS + age : boîte à secrets = un fichier dotenv chiffré, sans serveur, backend `sops` ajouté à `secrets.sh`.
- **Choix** : option D, complétée par deux voies de saisie hors-LLM : le script interactif `scripts/ajout-secret.sh` (Mac ou VPS, saisie masquée) et, côté Hermès, un hook de gateway Telegram `/secret NOM valeur` qui exécute `sops set` de façon déterministe sans que le message n'atteigne le LLM.
- **Raison** : A est réfutée par l'essai réel (complexité Docker/PostgreSQL/Redis disproportionnée pour un VPS solo, exactement la vigilance notée en DEC-0030). B est impossible : l'API Secrets Manager est sous licence propriétaire Bitwarden, jamais implémentée dans Vaultwarden (discussions #3368 et #5702 du dépôt). C reproduit la famille de complexité de A (serveur, unseal, policies). D est la seule voie sans serveur : deux binaires statiques, un seul secret racine (la clé age, hors dossier projet), fichier chiffré au repos donc synchronisable sans risque (Syncthing/Git), multi-destinataires (clé Mac + clé VPS, révocation par `updatekeys` + `rotate`). Le principe de saisie hors-bande de DEC-0030 est conservé et même renforcé : le hook de gateway intercepte la commande AVANT le LLM (ni contexte, ni logs de session), là où l'UI Infisical ne faisait que contourner la conversation. La D3 de DEC-0030 (pas de backend canonique unique, existant d'abord) reste valable : `sops` devient la voie VPS *proposée*, les backends `keychain`/`bws`/`infisical`/`file` restent supportés par `secrets.sh`.
- **Conséquences** : `templates/skills/_squelette/scripts/secrets.sh` gagne le backend `sops` (boîte par défaut `~/.config/secrets/secrets.env`, surchargeable par `<PREFIXE>_SOPS_FILE`, clé age au chemin standard de sops) ; nouveau script `scripts/ajout-secret.sh` (deux questions, saisie masquée, validation du nom, création de la boîte au premier usage) ; `docs/OUTILS.md` remplace la ligne Infisical par SOPS + age et réécrit l'arbre des voies (Tailscale reste au catalogue mais n'est plus prérequis de la brique secrets) ; `agents/hermes.md` documente la cible du hook `/secret` (à valider en réel : test à blanc d'interception avant toute vraie valeur, cf. issue hermes-agent #2817 sur des hooks documentés non invoqués) ; la Phase 2 de T-PLAN-5 est remaniée sur ce parcours (Tailscale conservé pour l'accès VPS, plus comme prérequis Infisical). Limite assumée et documentée : la valeur envoyée par `/secret` transite par les serveurs Telegram (pas de chiffrement de bout en bout avec un bot) ; pour un secret critique, la saisie se fait côté Mac. Migration à mener en Phase 2 : inventaire des `.env` du VPS, import dans la boîte, suppression des fichiers en clair après validation humaine. Version portée à `0.13.0`.
- **Liens** : CHG-20260713-1923.

---

### DEC-0030 — Catalogue d'outils natifs : vocabulaire, secrets par plateforme, AgentMail, handoff via PROGRESS (D1-D6)

- **Date** : 2026-07-13
- **Contexte** : la brique Blue (DEC-0027 à DEC-0029) a inauguré un pattern complet (gouvernance + skill portable + équipage) mais restait un cas unique. L'utilisateur demande que `98_configuration/` devienne le point d'entrée d'un **catalogue d'outils supportés nativement** (suivi Blue, mail AgentMail, secrets, Tailscale, skills utilitaires), chaque outil étant proposé (jamais imposé) avec un onboarding guidé par l'agent, y compris la création du compte. Plan : un plan de l'atelier (T-PLAN-5). Six points nécessitaient un arbitrage humain (D1-D6, § 6 du plan) ; tranchés par l'utilisateur le 2026-07-13.
- **Options envisagées et choix (D1-D6)** :
  - **D1 — Vocabulaire** : deux niveaux — « outil » partout face à l'utilisateur (catalogue `docs/OUTILS.md`), « brique » en terme interne pour le pattern complet (« brique » seul écarté : jargon ; « outil » seul écarté : collision avec les outils internes de la méthode).
  - **D2 — Secrets sur VPS** : Infisical **auto-hébergé**, installé automatiquement par l'agent, UI exclusivement accessible via Tailscale (jamais exposée à l'extérieur), lien Tailscale fourni à l'utilisateur ; deux modes au choix explicite de l'utilisateur : full-auto (clés confiées à l'agent dans la conversation) ou hors-bande (saisie dans l'UI). age relégué en repli hors-SaaS d'une ligne (l'option « age recommandé » initiale est écartée : moins pilotable par l'agent, pas d'UI de saisie).
  - **D3 — Pas de backend de secrets canonique unique** : priorité au gestionnaire que l'utilisateur possède déjà (ex. BSM), sinon proposition par plateforme (trousseau Mac, Infisical VPS, WSL Windows), jamais obligatoire. La méthode est pensée pour n'importe quel adoptant, pas pour la configuration de son auteur.
  - **D4 — AgentMail** : un seul et unique compte, utilisable par les trois agents. L'agent n'est que le moteur intelligent du projet : l'identité mail appartient au projet/à l'utilisateur (une inbox par agent écartée : contraire à l'objectif agent-agnostique et consommerait tout le free tier).
  - **D5 — Signal des handoffs** : mention à destination de l'agent cible dans le bloc d'en-tête de `PROGRESS.md` au moment du dépôt, découverte à la lecture rituelle en début de session (notification mail écartée : complexité sans gain, l'agent ne lit de toute façon qu'en session).
  - **D6 — Windows** : via WSL, mêmes propositions que Linux, zéro portage des scripts POSIX (Credential Manager natif écarté du support : lecture de secret difficile hors PowerShell, inaccessible proprement depuis WSL, aucune machine de test).
- **Raison** : chaque choix suit les principes établis — simplicité pour un non-développeur, gratuité obligatoire des voies proposées, méthode agent-agnostique, aucun secret dans la conversation par défaut (principe nouveau de **saisie hors-bande**, généralisé à tout onboarding), aucune recette non testée (Windows documenté seulement, Infisical VPS à valider au banc d'essai).
- **Conséquences** : Phase 1 du plan (ce DEC) : `docs/OUTILS.md` (catalogue, deux familles : outils à compte, skills utilitaires), `templates/skills/_squelette/` (SKILL.md, INSTALL.md avec onboarding, `scripts/secrets.sh` générique multi-backend keychain/bws/infisical/file, testé 7/7), première skill utilitaire `templates/skills/courrier-manuscrit/` (police NON embarquée — licences « Personal Use Only » non redistribuables — et paramétrée à l'installation, chemins dé-personnalisés, prérequis WeasyPrint), skill assistant Mode 5/6 généralisée au catalogue, `structures/core-tree.md` à jour. Version portée à `0.12.0`. Phases restantes : 2 (brique secrets exercée en réel : Tailscale puis Infisical auto-hébergé sur VPS), 3 (AgentMail au banc d'essai), 4 (handoff : mention PROGRESS + relevé au Mode 1).
- **Liens** : CHG-20260713-1120, CHG-20260713-1140, CHG-20260713-1302, CHG-20260713-1330.

---

### DEC-0029 — Brique Blue complète : skill technique portable, secrets multi-backend, registre d'équipement (D1-D5)

- **Date** : 2026-07-12
- **Contexte** : DEC-0027/0028 posent la gouvernance Blue (`GOUVERNANCE_BLUE.md`) et sa proposition active, mais la méthode ne livrait qu'un gabarit documentaire, pas d'outillage technique installable. Le plan un plan de l'atelier (T-PLAN-4, englobe T-PLAN-2/T-PLAN-3) propose qu'un projet qui active Blue reçoive en plus une skill technique portable (CLI + GraphQL + résolution de secrets), agnostique agent (Claude Code, Codex, Hermès), et un protocole d'équipement inter-agents. Cinq points d'architecture nécessitaient un arbitrage humain (D1-D5, § 10 du plan) ; tranchés par l'utilisateur le 2026-07-12.
- **Options envisagées et choix (D1-D5)** :
  - **D1 — Nom de la skill** : `blue-app` sous `templates/skills/blue-app/`, minuscules-tirets (compatibilité multi-implémentations du standard agentskills.io ; `blue.app`/`blue_app` écartés). Variante `blue-app-<projet>` réservée à un *comportement* différent, la *configuration* spécifique restant dans `GOUVERNANCE_BLUE.md` du projet.
  - **D2 — Conversion d'un workspace en template** : exécutée par l'agent (`convertWorkspaceToTemplate`), après accord explicite de l'humain en session (action réversible via `removeWorkspaceFromTemplates`, mais nouvelle au niveau organisation). Les réglages visuels du modèle restent un geste humain.
  - **D3 — Installation Hermès** : copie unique globale dans son dossier skills (chemin réel vérifié au premier essai VPS, `~/.hermes/skills/`), plutôt que `skills.external_dirs` (écarté : modifiable par toute session touchant le dossier projet, vulnérable aux conflits Syncthing).
  - **D4 — Migration de `~/.claude/skills/blue-cli`** (myagent, skill globale personnelle antérieure au plan) vers une instance de `blue-app`, débloquée une fois la Phase 2 (banc d'essai un projet Life) validée en réel.
  - **D5 — Windows** : documentation seule dans `INSTALL.md` (PowerShell SecretManagement/SecretStore), aucun script `.ps1` tant qu'aucune machine Windows réelle ne permet de le tester (règle « aucune recette théorique »).
- **Raison** : chaque option retenue suit un principe déjà établi ailleurs dans la méthode — compatibilité multi-agent avant confort de frappe (D1), accord humain explicite avant toute action au niveau organisation (D2), simplicité et intégrité de la source projet avant flexibilité de configuration (D3), séquencement par validation réelle plutôt que migration anticipée (D4), aucune recette non testée (D5, cohérent avec le refus des « faits non sourcés » de la méthode).
- **Conséquences** : `templates/skills/blue-app/` créé (SKILL.md, INSTALL.md, `scripts/blue-secrets.sh`/`blue-cli.sh`/`blue-gql.sh`/`blue-files.sh`), testé en réel sur les trois agents (Phases 1-3, voir CHG-20260712-1345/1658). Workspace modèle et workflow commentaires validés en réel (Phase 4, CHG-20260712-1720). Wiring méthode (Phase 5, ce DEC) : `skills/my-project-os/SKILL.md` propose désormais la pose de la skill en Mode 5/6 après la gouvernance, et corrige la ligne obsolète sur le support de skills par Codex/Hermès ; `docs/NAMING-CONVENTIONS.md` fixe les noms d'agents canoniques (`CLAUDECODE`, `HERMES`, `CODEX`) ; `agents/hermes.md` documente les chemins skills réels et cite `blue-app` comme premier cas concret de skill partagée entre les trois agents ; `structures/core-tree.md` mentionne `98_configuration/skills/` ; `templates/configuration/HANDOFF_INTERAGENT.md` gagne le renvoi vers le tableau d'équipement et le modèle d'entrée « Équiper un agent ». Version portée à `0.11.0` (nouvelle capacité = évolution mineure). Restent, hors câblage interne du dépôt méthode : la propagation `--update-method` aux projets structurés, la mise à jour des `GOUVERNANCE_BLUE.md` déjà instanciées (deux projets Life) et la migration D4 de `blue-cli` — actions sur des systèmes externes/live, traitées dans une session dédiée.
- **Liens** : CHG-20260712-1250, CHG-20260712-1345, CHG-20260712-1658, CHG-20260712-1720, CHG à venir pour ce wiring.

---

### DEC-0028 — Blue proposé activement par la skill assistant (Mode 5 et Mode 6)

- **Statut** : remplacée par DEC-0060 (2026-12-29).
- **Date** : 2026-07-12
- **Contexte** : DEC-0027 rend le gabarit `GOUVERNANCE_BLUE.md` disponible, mais rien ne le propose : un agent ne l'utilise que si l'utilisateur amène le sujet Blue le premier. L'utilisateur demande l'inverse : que la skill assistant pose la question elle-même en cadrage de projet (Mode 5) et en adoption de projet existant (Mode 6), avec une courte présentation de Blue, et propose d'activer immédiatement `98_configuration/GOUVERNANCE_BLUE.md` en cas de oui.
- **Options envisagées** :
  - A. Conditionner la proposition à la détection de Blue sur la machine (CLI `blue` ou skill `blue-cli` présente), pour rester neutre envers les adoptants du dépôt public MyProjectOS qui n'ont pas de compte Blue.
  - B. Proposer Blue par défaut à tout adoptant de la méthode, sans détection, en Mode 5 (cadrage) et Mode 6 (adoption).
- **Choix** : option B, tranché explicitement par l'utilisateur malgré le caractère public du dépôt (`https://github.com/Mediatros/MyProjectOS`).
- **Raison** : décision utilisateur explicite après qu'on lui a présenté l'alternative (neutralité vis-à-vis des autres adoptants vs simplicité). La question posée reste fermée et non engageante (« utilises-tu un outil de suivi ? ») : un adoptant sans Blue répond non et rien ne se passe, le coût d'une proposition non pertinente est faible face au bénéfice pour l'usage principal du dépôt (l'utilisateur lui-même, qui dogfoode la méthode).
- **Conséquences** : `skills/my-project-os/SKILL.md` — Mode 5 (Cadrage), nouvelle étape 8 après le pré-remplissage de `PROJECT.md` : présenter Blue en une phrase, question fermée, activation immédiate du gabarit si oui. Mode 6 (Adoption), nouvelle étape 6 (avant le rapport) : même proposition une fois `TASKS.md` peuplé. Aucun changement de `init-project.sh`/`check-project.sh` (l'activation reste un geste de session, pas un flag d'installation — cohérent avec DEC-0002/DEC-0027 : dossier optionnel, à la demande, seule la *proposition* devient systématique). Version portée à `0.10.0` (nouvelle capacité comportementale = évolution mineure). Point de vigilance : si le dépôt gagne des adoptants externes, cette proposition par défaut sera revisitée (piste A gardée en mémoire).
- **Liens** : CHG-20260712-1145.

---

### DEC-0027 — Blue en brique optionnelle : gabarit pré-rempli `GOUVERNANCE_BLUE.md`

- **Date** : 2026-07-12
- **Contexte** : idée notée le 2026-07-12 (avant DEC-0026), volontairement différée : transformer l'usage de Blue en brique optionnelle de MyProjectOS, avec une gouvernance de nommage/remplissage de cartes pré-remplie et réutilisable, au lieu de repartir à chaque fois du gabarit générique vide `GOUVERNANCE_INTEGRATION.md`. Condition posée à l'époque : attendre que `GOUVERNANCE_BLUE.md` de un projet Life ait « assez vécu » pour en extraire ce qui est vraiment générique. Le jour même, comparaison avec un second projet indépendant utilisant Blue sur un compte différent (`un projet Code/.claude/skills/blue-cli-projet-code`, compte `projet-code`, hors méthode MyProjectOS — pas de `TASKS.md`/`PROJECT.md` à sa racine) : les deux ont découvert indépendamment les mêmes pièges CLI (`records update` exige `-w` sinon *Internal server error* ; description avec retour à la ligne/caractères spéciaux → *Unterminated string* ; checklist en deux commandes) et le même principe de nommage (tag = domaine, checklist dès que plusieurs étapes). Confirmation qu'une partie est vraiment générique (niveau outil), le reste étant spécifique au mode d'usage.
- **Options envisagées** :
  - A. Ne rien extraire, laisser chaque projet repartir du gabarit générique vide.
  - B. Gabarit unique couvrant deux modes (miroir `TASKS.md` façon un projet Life, et registre autonome façon un projet Code).
  - C. Gabarit `templates/configuration/GOUVERNANCE_BLUE.md` scopé au seul mode « miroir `TASKS.md` ↔ Blue », le seul cohérent avec `TASKS.md` comme fichier sacré de la méthode ; les pièges CLI confirmés par les deux projets (niveau outil, indépendants du mode) y sont intégrés comme sous-section technique.
- **Choix** : option C.
- **Raison** : A répète l'erreur déjà actée en DEC-0026 (convention non canonisée = redécouverte à chaque projet). B aurait documenté un mode observé uniquement hors méthode (un projet Code n'a pas de `TASKS.md`), sans valeur pour un projet piloté par MyProjectOS, au prix d'un gabarit plus long — écarté après clarification avec l'utilisateur. C ne canonise que ce qui est confirmé par deux sources indépendantes (pièges CLI) ou directement dérivé du fichier sacré `TASKS.md` (workflow de miroir), sans figer prématurément un usage à observation unique (principe déjà tenu en DEC-0002).
- **Conséquences** : `templates/configuration/GOUVERNANCE_BLUE.md` ajouté, non wiré à `init-project.sh` (posé à la demande, comme `GOUVERNANCE_INTEGRATION.md` et `HANDOFF_INTERAGENT.md`). `docs/NAMING-CONVENTIONS.md` et `skills/my-project-os/SKILL.md` mentionnent qu'une variante pré-remplie par outil prime sur le gabarit générique vide quand elle existe. Pas de changement de `check-project.sh`/`init-project.sh` (même raisonnement que DEC-0026 : dossier et contenu optionnels, non détectables comme obligatoires). Version portée à `0.9.0` (nouvelle capacité = évolution mineure). Le gabarit reste silencieusement daté par nature (IDs et pièges CLI valables à la vérification citée) : à rafraîchir si de nouveaux projets Blue révèlent des pièges supplémentaires.
- **Liens** : CHG-20260712-1130.

---

### DEC-0026 — Canoniser `98_configuration/` : gouvernance partagée et handoff inter-agents

- **Date** : 2026-07-12
- **Contexte** : le RETEX d'un projet Life du 2026-07-11 (un RETEX de l'atelier) montre qu'un projet piloté par plusieurs agents distincts (Claude Code, Hermès Agent, Codex) a besoin (1) d'un endroit pour des règles de configuration/gouvernance d'outils tiers partagées entre agents, pour éviter qu'un outil externe (ex. Blue) devienne une source non fiable par divergence silencieuse, et (2) d'un mécanisme d'échange asynchrone entre agents sans canal de communication direct. Aucune case du canon existant (`0X_` métier, `05_correspondances/`, `99_archive/`, `.claude/skills/`) ne convenait (détail dans le RETEX). La solution locale posée dans un projet Life (`98_configuration/` avec `GOUVERNANCE_BLUE.md` et `HANDOFF_CLAUDE_HERMES.md`) est jugée réutilisable.
- **Options envisagées** :
  - A. Ne rien canoniser, laisser chaque projet multi-agent réinventer sa solution.
  - B. Canoniser `98_configuration/` dans `structures/core-tree.md` (optionnel, tous types), documenter la convention dans `docs/NAMING-CONVENTIONS.md`, fournir deux gabarits génériques (`templates/configuration/HANDOFF_INTERAGENT.md`, `templates/configuration/GOUVERNANCE_INTEGRATION.md`), et étendre le garde-fou temps réel de `hook-pre-write.sh` aux collisions de préfixe numérique `NN_` (pas seulement aux quasi-doublons de nom) pour attraper les abréviations (`98_config` à côté de `98_configuration`) que la détection de quasi-doublon existante ne voit pas.
- **Choix** : option B.
- **Raison** : A répète l'erreur déjà documentée dans `retex-projet-life-doublon-archives.md` (une convention non canonisée devient une variante par projet). B suit le principe déjà établi (DEC-0002 : dossiers créés à la demande, pas de squelette imposé) et referme un angle mort du garde-fou dossiers racine (T-R.1/T-R.2, v0.7.0) qui ne détectait que les noms quasi-identiques, pas les préfixes partagés par des noms différents.
- **Conséquences** : `structures/core-tree.md` et `docs/NAMING-CONVENTIONS.md` documentent `98_configuration/` (optionnel) ; `templates/configuration/` accueille les deux gabarits génériques, non wirés à `init-project.sh` (posés à la demande, comme tous les dossiers numérotés au-delà de `00_inbox/`) ; `scripts/hooks/_lib.sh` gagne `root_prefix()`, réutilisée par `hook-pre-write.sh` pour refuser en temps réel une collision de préfixe `NN_` entre deux dossiers racine distincts ; `check-project.sh` n'a pas besoin de changement, sa section « Dossiers racine » (9b) détectait déjà génériquement les collisions de préfixe en audit. La consigne « consulter le canon avant de créer un dossier racine » (T-R.4, restée ouverte depuis le RETEX précédent) est ajoutée dans la skill `my-project-os` et `docs/NAMING-CONVENTIONS.md`, ce qui clôt T-R.4 par la même occasion. Version portée à `0.8.0` (nouvelle capacité = évolution mineure).
- **Liens** : CHG-20260712-1110, un RETEX de l'atelier.

### DEC-0025 — Isolation complète des hooks : copie locale au lieu d'une référence à `MyProjectOS`

- **Date** : 2026-07-04 (consignée le 2026-07-09, récupérée du clone divergent résorbé)
- **Contexte** : `init-project.sh` câblait `.claude/settings.json` de chaque projet avec un chemin absolu vers `MyProjectOS/scripts/hooks/*.sh`. Les gabarits Markdown étaient copiés (isolés), mais les hooks référencés à distance : un projet dépendait donc du dépôt `MyProjectOS` restant en place à ce chemin exact, et modifier un script de hook affectait silencieusement tous les projets déjà créés (4 projets concernés au moment du constat, aucun averti). Repéré lors d'un audit du projet un projet Life, qui a demandé l'arrêt de ce partage.
- **Options envisagées** :
  - A. Garder la référence à distance, documenter le risque.
  - B. Copier les scripts de hooks (`_lib.sh`, `hook-pre-write.sh`, `hook-stop-progress.sh`) dans `.claude/hooks/` de chaque projet à la création, et câbler `settings.json` sur `$CLAUDE_PROJECT_DIR/.claude/hooks/...`.
- **Choix** : option B.
- **Raison** : cohérence avec le principe déjà appliqué aux gabarits Markdown (un projet ne dépend d'aucun autre dossier pour fonctionner) ; un projet Life peut contenir des données sensibles (succession, santé) et ne doit pas voir son comportement changer sans qu'on le sache, du fait d'une modification faite ailleurs.
- **Conséquences** : chaque nouveau projet reçoit sa propre copie des hooks, modifiable indépendamment des autres. Corriger un bug de hook dans `MyProjectOS` ne se propage plus automatiquement : recopie projet par projet, ou `--update-method` depuis la v0.5.0. Les 4 projets créés avant cette décision gardent l'ancien câblage tant qu'ils ne sont pas migrés individuellement.
- **Note** : décision prise et implémentée le 2026-07-04 dans un clone divergent du dépôt, sous le numéro « DEC-0017 » déjà attribué ici ; l'implémentation équivalente existait déjà dans ce dépôt (v0.3.0 du 2026-07-02, puis manifest en v0.5.0). Consignée pour conserver le pourquoi.
- **Liens** : CHG-20260709-0017.

### DEC-0024 — SUJETS.md à la racine, source fraîche prioritaire (intégration du RETEX d'un projet Life+Knowledge)

- **Date** : 2026-07-07
- **Contexte** : le RETEX d'un projet Life+Knowledge (2026-06-14) montre que les demandes métier (« dépenses maison ») ne sont pas bien routées : `docs/INDEX.md` décrit la carte documentaire mais pas le vocabulaire utilisateur, et une synthèse peut être moins fraîche que le fichier source.
- **Options envisagées** : A. `SUJETS.md` à la racine du projet ; B. `docs/SUJETS.md` dans l'extension Knowledge.
- **Choix** : option A, recommandée par le RETEX.
- **Raison** : c'est un fichier de routage, pas de la documentation de détail ; il doit être visible immédiatement par tout agent.
- **Conséquences** : template `templates/extensions/knowledge/SUJETS.md` posé à la racine par `--knowledge` ; règle « SUJETS.md avant INDEX.md, source fraîche avant synthèse » dans la skill, `templates/core/AGENTS.md`, `kb_governance.md` et `docs/governance.md` ; avertissement de `check-project.sh` si Knowledge est actif sans `SUJETS.md` rempli.
- **Liens** : CHG-20260707-1100.

### DEC-0023 — Le cycle itératif devient une règle de la méthode ; la skill passe à 7 modes

- **Date** : 2026-07-07
- **Contexte** : la pratique éprouvée de l'utilisateur (une tâche par session, clôture des fichiers sacrés, `/clear`, reprise à froid) n'était codifiée nulle part ; le cadrage amont (besoin, stack, découpage), couche la plus critique pour un non-développeur, n'était pas accompagné ; l'adoption d'un projet existant n'existait pas.
- **Options envisagées** : A. laisser ces pratiques à la culture orale ; B. les codifier en doc + templates + skill.
- **Choix** : option B.
- **Raison** : une pratique non écrite ne survit ni au changement d'agent ni à la reprise à froid, ce qui contredit le principe fondateur de la méthode.
- **Conséquences** : `docs/cycle-de-travail.md` (rythme officiel), règles de découpage dans `templates/core/TASKS.md`, sections dédiées dans `templates/core/AGENTS.md`, skill à 7 modes (reprise, orientation, explication, clôture, cadrage, adoption, mise à jour), `docs/INSTALL-AGENT.md` comme protocole d'entrée agent. La skill embarquée ne référence plus de chemins internes au repo méthode : elle est identique dans le repo et dans les projets.
- **Liens** : CHG-20260707-1100.
- **Note de renvoi (2026-10-23)** : `docs/cycle-de-travail.md` a été fusionné dans `docs/lifecycle.md` ; la conséquence historique ci-dessus (rythme officiel) reste vraie, seul le fichier propriétaire change.

### DEC-0022 — Mise à jour de la méthode par manifest d'artefacts, détection distante et `--update-method`

- **Date** : 2026-07-07
- **Contexte** : les artefacts méthode copiés dans un projet (skill, `check-project.sh`, `VERSION`) n'étaient jamais rafraîchis (`--into-existing` les conserve) : un projet créé en 0.3.0 gardait la skill 0.3.0 à vie, et rien ne détectait qu'une version plus récente existait (T-B.5/T-B.6).
- **Options envisagées** : A. forcer la réécriture via `--into-existing` ; B. frontière explicite par manifest + détection qui informe seulement + application dédiée avec sauvegarde.
- **Choix** : option B.
- **Raison** : A mélange greffe de contenu et mise à jour d'outillage, sans trace de ce qui appartient à la méthode ; B rend la frontière déterministe (le manifest), garantit que le contenu du projet n'est jamais touché, et impose le workflow humain : détecter → auditer → valider → appliquer → tracer.
- **Conséquences** : `.myprojectos/manifest` posé dans chaque projet ; `scripts/check-update.sh` copié à côté de `check-project.sh` (sortie 0/10/1, replis dossier local et `git ls-remote`) ; `init-project.sh --update-method` sauvegarde dans `99_archive/methode-avant-vX.Y.Z/` puis remplace les seuls fichiers du manifest et met à jour l'empreinte ; mode 7 de la skill impose la validation humaine ; runbooks dans `docs/versioning.md` ; scénario complet testé en CI.
- **Liens** : CHG-20260707-1100.

### DEC-0021 — La méthode est conçue pour un dépôt public ; la publication reste le dernier geste humain

- **Date** : 2026-07-07
- **Contexte** : DEC-0017 gardait le dépôt privé, ce qui casse `install.sh` par `curl` et la détection de mise à jour depuis une machine tierce ou le VPS Hermès. L'utilisateur demande de concevoir le système comme si le dépôt allait être public.
- **Options envisagées** : A. rester privé et documenter un accès authentifié partout ; B. concevoir pour le public (URLs brutes GitHub par défaut, replis authentifiés), la publication effective restant une action humaine.
- **Choix** : option B.
- **Raison** : le public rend l'installation et la mise à jour triviales sur toutes les machines ; la licence MIT est posée ; le contenu est vérifié sans donnée personnelle (exemples anonymisés). Les replis (`MYPROJECTOS_REPO_URL`, `git ls-remote` SSH) couvrent l'intervalle et un éventuel retour au privé.
- **Conséquences** : remplace DEC-0017 dans son intention ; T-A.2 (publier le dépôt) redevient la dernière étape, à faire par l'utilisateur (`gh repo edit --visibility public`), idéalement au moment de pousser la release v0.5.0 ; la CI sert de filet avant publication.
- **Liens** : CHG-20260707-1100, DEC-0017.

### DEC-0020 — Le check vérifie AGENTS.md/CLAUDE.md pour tous les types, et leur taille contre la limite de troncature Hermès

- **Date** : 2026-07-04
- **Contexte** : DEC-0019 (T-A.5) fait poser `AGENTS.md`/`CLAUDE.md` par `init-project.sh` pour tous les types de projet, mais `scripts/check-project.sh` ne vérifiait leur présence que dans la liste de l'extension Code (ligne réservée à `*Code*|*Hybrid*`) : un projet Core ou Life pur n'était jamais audité sur ce point, alors que le fichier est censé y être. Par ailleurs, l'utilisateur confirme (documentation officielle Hermès/Nous Research) qu'Hermès Agent charge `AGENTS.md`, `CLAUDE.md`, `.hermes.md`, `SOUL.md` et `.cursorrules` dans son prompt système, tronqués par défaut à 20 000 caractères (`context_file_max_chars`) — un risque concret en usage mobile où Hermès est le seul point d'accès au projet, sans conversation Claude Code pour compenser une troncature silencieuse.
- **Options envisagées** :
  - A. Ne rien changer : laisser le contrôle d'`AGENTS.md` dans la liste Code uniquement.
  - B. Déplacer le contrôle de présence dans une section universelle (tous types), en avertissement (fichier non sacré) ; ajouter une section dédiée qui mesure la taille des fichiers de contexte agent et avertit au-delà de 20 000 caractères.
  - C. Bloquer (fail) si `AGENTS.md` dépasse la limite, plutôt qu'avertir.
- **Choix** : option B.
- **Raison** : cohérent avec DEC-0019 (le fichier est censé exister partout, donc vérifiable partout) et avec la distinction déjà actée dans `docs/governance.md` (AGENTS.md/CLAUDE.md ne sont pas des fichiers sacrés → avertissement, pas blocage). C est rejetée : la taille tolérable dépend de la config Hermès du déploiement (`context_file_max_chars` est ajustable côté VPS), un dépassement n'est donc pas toujours une erreur.
- **Conséquences** : `scripts/check-project.sh` gagne une section « Socle agent » (présence, tous types) et une section « Taille des fichiers de contexte agent » (`AGENTS.md`, `CLAUDE.md`, `.hermes.md`, `SOUL.md`, `.cursorrules` si présents, seuil 20 000 caractères, avertissement non bloquant). `agents/hermes.md` documente la liste des fichiers chargés par Hermès et la limite de troncature. Version portée à `0.4.0` (nouvelle capacité de contrôle = évolution mineure).
- **Liens** : CHG-20260704-1200.

### DEC-0019 — AGENTS.md est un fichier Core, l'extension Code y ajoute une section

- **Date** : 2026-07-02
- **Contexte** : l'audit du 2026-07-02 constate que seul le type Code recevait un `AGENTS.md` ; un projet Core, Life ou Hybrid fraîchement créé n'avait donc aucune instruction agent à la racine (T-A.5).
- **Options envisagées** :
  - A. Dupliquer un `AGENTS.md` générique par extension (un par type).
  - B. Poser un `AGENTS.md` Core générique pour tous les types, et faire des extensions des sections ajoutées au même fichier.
  - C. Ne rien changer, accepter que seuls les projets Code aient des instructions agent.
- **Choix** : option B.
- **Raison** : un seul contenu source par projet, lisible nativement par Codex (`AGENTS.md`) et par Claude Code (`CLAUDE.md` qui y renvoie), sans fichiers concurrents qui s'écrasent au moment de la génération.
- **Conséquences** : `templates/core/AGENTS.md` et `templates/core/CLAUDE.md` posés par `init-project.sh` pour tous les types. `templates/extensions/code/AGENTS.md` n'est plus un document autonome mais un fragment (« ## Extension Code ») ajouté une seule fois au fichier racine (`append_code_agents`, idempotent en mode `--into-existing`). `structures/core-tree.md`, `structures/code-tree.md` et le `CLAUDE.md` du repo méthode alignés.
- **Liens** : CHG-20260702-1851.

### DEC-0018 — Licence MIT

- **Date** : 2026-07-02
- **Contexte** : le repo n'avait pas de `LICENSE`, ce qui bloque tout usage entreprise ou partage (constat de l'audit, T-A.3).
- **Choix** : licence MIT.
- **Raison** : cohérent avec les outils empruntés par la méthode (Harness, Spec Kit), tous deux MIT.
- **Conséquences** : fichier `LICENSE` ajouté à la racine.
- **Liens** : CHG-20260702-1851.

### DEC-0017 — Le dépôt GitHub reste privé pour l'instant

- **Date** : 2026-07-02
- **Contexte** : l'audit signale que le repo privé `Mediatros/MyProjectOS` casse le scénario « je donne le lien à mon agent » (T-A.2), puisque `install.sh` clone via `curl`/`git clone` sans authentification.
- **Options envisagées** : rendre le repo public ; le garder privé et documenter un accès authentifié ; ne pas trancher maintenant.
- **Choix** : rester privé, publication reportée.
- **Raison** : décision utilisateur ; les autres tâches de la Phase A (installation réelle sur le principe) ont priorité avant d'ouvrir l'accès public.
- **Conséquences** : `install.sh`/`curl` tel que documenté dans le `README.md` ne fonctionnera pas depuis une machine tierce tant que le repo reste privé ou qu'un accès authentifié n'est pas documenté. T-A.2 reste ouverte dans `TASKS.md`.

---

### DEC-0001 — Regrouper les extensions sous `templates/extensions/`

- **Date** : 2026-06-13
- **Contexte** : le dossier `templates/` mélangeait le socle (`core/`) et les modules activables (`life/`, `code/`, `knowledge/`) au même niveau, ce qui ne rendait pas lisible la distinction socle / extension.
- **Options envisagées** :
  - A. Renommer `templates/` en `extensions/`.
  - B. Sortir `core/` à la racine, puis renommer `templates/` en `extensions/`.
  - C. Renommer `templates/` en `modules/`.
  - D. Garder `templates/`, créer `templates/extensions/` et y déplacer les trois modules.
- **Choix** : option D.
- **Raison** : principe « nature d'abord, rôle ensuite ». Niveau 1 = nature (`templates/` = des gabarits inertes copiés par `init-project.sh`) ; niveau 2 = rôle (`core/` socle vs `extensions/` activables). A est contradictoire car `core/` n'est pas une extension. B perd le signal « gabarit » et entre en collision avec le dogfooding (le repo a déjà ses propres `PROGRESS.md`, `TASKS.md` réels à la racine). C induit en erreur : « module » évoque une unité logicielle qui fait quelque chose, or ce ne sont que des fichiers Markdown.
- **Conséquences** : une extension = sa description dans `structures/<x>-tree.md` + ses gabarits dans `templates/extensions/<x>/`. Seul l'emplacement des gabarits a changé, le concept est inchangé. Les chemins en dur dans le script et les docs ont dû être alignés.
- **Liens** : CHG-20260613-2055, CHG-20260613-2226. Détail du raisonnement : `PLAN/handoff-2026-06-13-renommage-templates-extensions.md`.

### DEC-0002 — Structure de projet : dossiers numérotés créés à la demande

- **Date** : 2026-06-07 (consignée)
- **Contexte** : définir l'arborescence physique d'un projet sans imposer une coquille vide lourde à un non-développeur.
- **Choix** : dossiers numérotés (`00_inbox` … `99_archive`), rôles fixés par la gouvernance, créés à la demande plutôt qu'imposés d'emblée. Archive = `99_archive/`.
- **Raison** : éviter le squelette vide intimidant ; laisser la structure émerger au besoin tout en gardant des rôles stables.
- **Conséquences** : le détail des rôles de chaque dossier reste à finaliser une fois la gouvernance posée.

### DEC-0003 — Enforcement à trois couches

- **Date** : 2026-06-07 (consignée)
- **Contexte** : garantir le respect des règles de la méthode sans compter uniquement sur la bonne volonté de l'agent.
- **Choix** : trois couches, documentation (règles), skill assistant (accompagnement), hooks (déterministe). Les non-négociables passent par des hooks.
- **Raison** : une consigne Markdown peut être ignorée ; seul un hook garantit un comportement.
- **Conséquences** : voir DEC-0008 pour l'implémentation technique des hooks.

### DEC-0004 — PROGRESS toujours à jour, garanti par hook

- **Date** : 2026-06-07 (consignée)
- **Contexte** : `PROGRESS.md` est la source de vérité opérationnelle ; sa fraîcheur conditionne toute reprise fiable.
- **Choix** : règle immuable, PROGRESS et son bloc d'en-tête sont toujours à jour, garantie par un hook de fin de session.
- **Raison** : une source de vérité périmée est pire qu'absente.
- **Conséquences** : toute mise à jour de PROGRESS doit aussi mettre à jour le frontmatter.

### DEC-0005 — Frontière entre les fichiers sacrés

- **Date** : 2026-06-07 (consignée)
- **Contexte** : éviter que PROGRESS, CHANGELOG et DECISIONS se chevauchent et deviennent redondants.
- **Choix** : PROGRESS = photo de l'instant ; CHANGELOG = registre daté (`CHG-YYYYMMDD-HHMM`) ; DECISIONS = le pourquoi (`DEC-XXXX` reliés aux CHG).
- **Raison** : chaque fichier répond à une seule question (où en est-on / qu'a-t-il changé / pourquoi ce choix).
- **Conséquences** : les décisions structurantes vivent ici, pas dans PROGRESS ; PROGRESS ne garde que l'état courant.

### DEC-0006 — PROGRESS aligné sur le CLAUDE.md global, anatomy abandonné

- **Date** : 2026-06-07 (consignée)
- **Contexte** : cohérence entre la structure de PROGRESS du projet et les règles globales de l'utilisateur.
- **Choix** : aligner PROGRESS sur le `CLAUDE.md` global ; abandonner `anatomy.md` comme fichier suivi.
- **Raison** : éviter deux conventions divergentes ; `anatomy.md` est auto-régénéré et n'a pas à être versionné.
- **Conséquences** : `anatomy.md` reste non suivi.

### DEC-0007 — Skill assistant livrée comme skill Claude Code installable

- **Date** : 2026-06-07 (consignée)
- **Contexte** : l'assistant de méthode est la pièce centrale pour un non-développeur, pas un bonus.
- **Options envisagées** : simple spécification Markdown ; skill Claude Code installable.
- **Choix** : skill installable (`skills/my-project-os/SKILL.md`), avec 4 modes (reprise / orientation / explication / clôture).
- **Raison** : être réellement dogfoodable et exécutable, pas seulement décrit.
- **Conséquences** : nouveau dossier `skills/` ajouté au repo.

### DEC-0008 — Hooks d'enforcement en sh POSIX, par projet, fermeté hybride

- **Date** : 2026-06-07 (consignée)
- **Contexte** : implémenter la couche déterministe de DEC-0003 de façon portable Mac/VPS.
- **Choix** : hooks en `sh` POSIX (dégradation silencieuse si `python3`/`jq` absents), portée par projet (scripts dans le repo méthode, câblés via le `.claude/settings.json` posé par `init-project.sh`, config globale non touchée), fermeté hybride (bloque le nommage avec espaces/accents et le placement de document à la racine ; avertit sans bloquer sur la fraîcheur de PROGRESS via le signal git).
- **Raison** : portabilité, non-intrusion sur la config globale, et fermeté proportionnée au risque.
- **Conséquences** : implémente DEC-0003 ; documenté dans `docs/enforcement.md`.

### DEC-0009 — Volet Code : gate de validation de stack avant tout code

- **Date** : 2026-06-07 (consignée)
- **Contexte** : un non-développeur ne maîtrise pas la compatibilité des versions ; aucun outil ne la garantit.
- **Choix** : gate `STACK_VALIDATION` avec compatibilité vérifiée et sourcée avant la première ligne de code ; `IMPACT_ANALYSIS` avant toute modification ; conseil de séquençage.
- **Raison** : protéger l'avant du pipeline Code, couche la plus critique pour l'utilisateur.
- **Conséquences** : `STACK_VALIDATION.md` obligatoire ; valeur ajoutée maison sourcée dans `docs/stack-validation-gate.md`.

### DEC-0010 — Extensions MCP reportées en ROADMAP

- **Date** : 2026-06-07 (consignée)
- **Contexte** : tentation d'intégrer tôt Calendar, Gmail, Drive.
- **Choix** : reporter ces extensions MCP en ROADMAP.
- **Raison** : rester simple et centré sur le socle avant d'ajouter des intégrations externes.
- **Conséquences** : non implémentées dans la version courante.

### DEC-0011 — Extension Knowledge comme brique transverse optionnelle

- **Date** : 2026-06-07
- **Contexte** : besoin de navigation progressive et de gestion de dépendances dans des projets riches en documentation.
- **Choix** : activer Knowledge comme brique transverse optionnelle, non comme nouveau type de projet. Elle formalise la navigation progressive (`docs/INDEX.md`, niveaux global/domaines/détails), l'analyse des dépendances transverses avant modification, les plans et runbooks.
- **Raison** : garder Knowledge orthogonale à Life/Code sans dupliquer. Understand-Anything reste un outil complémentaire, pas une source de vérité.
- **Conséquences** : `structures/knowledge-tree.md`, `templates/extensions/knowledge/`, `scripts/init-project.sh --knowledge`.

### DEC-0012 — Colonne vertébrale Code = Harness, emprunts Spec Kit figés

- **Date** : 2026-06-07 (consignée)
- **Contexte** : choisir un moteur d'exécution encadrée côté Code sans cumuler deux outils.
- **Options envisagées** : Spec Kit comme moteur ; Harness comme moteur ; combinaison des deux moteurs.
- **Choix** : Harness exécuté côté Mac/Claude Code, avec emprunt à Spec Kit (sous forme de documents Markdown figés) de la constitution et du réflexe clarify. Deux modes : complet / allégé.
- **Raison** : un seul outil exécuté, aucune couture entre deux moteurs ; suit Claude Code, garde-fous déterministes natifs, surfaces HTML non-dev, charge minimale pour un non-développeur.
- **Conséquences** : `docs/harness.md`, `docs/clarify.md`, `templates/extensions/code/CONSTITUTION.md`. État réel juin 2026 : garde-fous natifs Go, 5 verbes (setup/plan/work/review/release), surfaces HTML, MIT, Claude Code v2.1+.

### DEC-0013 — Veille mensuelle upstream via routine planifiée

- **Date** : 2026-06-07 (consignée)
- **Contexte** : suivre l'évolution des outils amont (Spec Kit, Harness) sans intégration automatique risquée.
- **Choix** : routine planifiée Claude Code (cloud Anthropic) le 1er du mois, qui compare l'état des deux repos à un état mémorisé et écrit un rapport dans `docs/veille/VEILLE-OUTILS.md` avec verdict (à intégrer / à surveiller / à ignorer). Elle propose, n'intègre jamais seule.
- **Raison** : rester à jour tout en gardant la décision d'intégration humaine.
- **Conséquences** : prérequis projet sur GitHub ; VPS = plan B. Routine `veille-outils-upstream` (id `trig_01UTxP1TgxFUVUsap7KkY6Ta`), cron `0 8 1 * *`, modèle sonnet-4-6, écriture sur `main`. Premier passage réel : 2026-07-01.
- **Amendement (2026-09-11)** : la routine ne commite plus rien et ne pousse plus rien. Cause du dérapage du 2026-09-01 : sa source pointait encore sur l'ancien nom du dépôt public, que GitHub redirige vers la vitrine ; son rapport y a donc été poussé sous une identité d'agent, contre DEC-0048 (la vitrine est générée par script, on n'y pousse jamais à la main) et contre DEC-0049 (identité de contribution immuable). Reconfiguration : source = l'atelier privé, interdiction de commit et de push posée en tête de prompt, livraison du rapport par issue GitHub sur l'atelier, repli en cas d'échec = rapport intégral restitué dans la réponse de la session, jamais un commit. Cron, modèle et périmètre (`docs/veille/` seulement, l'intégration reste humaine) inchangés. Voir CHG-20260911-1505.

### DEC-0016 — Le check vérifie la conformité de contenu, pas seulement l'empreinte

- **Date** : 2026-06-14
- **Contexte** : l'empreinte `version_methode` (DEC-0015) est déclarative, posée à la main. Un projet peut afficher la bonne version tout en restant, dans son contenu, sur l'ancienne convention (ex : dates `JJ/MM/AAAA` alors que la méthode impose `YYYY-MM-DD`). Le check ne regardait la date qu'au champ `derniere_maj`, pour la fraîcheur, et ne scannait jamais le contenu.
- **Choix** : ajouter à `check-project.sh` une détection de non-conformité de contenu, en commençant par le format de date (dates `JJ/MM/AAAA`, mois en toutes lettres, champs datés hors `YYYY-MM-DD`). Avertissement non bloquant.
- **Raison** : un versionnement sans détection concrète est creux. L'empreinte dit « sur quelle version je suis né » ; la conformité de contenu dit « est-ce que je respecte vraiment les conventions courantes ». Les deux se complètent.
- **Conséquences** : `check-project.sh` gagne une section « Format de date » ; version portée à `0.2.0` (nouvelle capacité = évolution mineure). D'autres contrôles de conformité pourront s'ajouter sur le même principe.
- **Liens** : CHG-20260614-2100.

### DEC-0046 — Clôture déterministe des itérations Code (A4 du plan Pro Workflow)

- **Date** : 2026-08-23 (arbitrage humainen session).
- **Contexte** : le hook Stop vérifie la fraîcheur de PROGRESS.md, mais rien ne prouve qu'une itération Code se termine avec les validations attendues — des sessions se fermaient avec du code modifié et un état documentaire obsolète.
- **Décisions tranchées** :
  1. **Déclaration des commandes de validation** : dans `TEST_PLAN.md` quand il existe ; sinon A4 ne vérifie que l'état documentaire, sans exigence artificielle pour les projets documentaires (critère explicite du plan).
  2. **Fermeté** : tout informatif sauf deux bloquants — fichiers modifiés non consignés dans PROGRESS.md, PROGRESS périmé. Un check de clôture ne bloque pas sur des tests qu'il ne peut pas juger.
  3. **Déclenchement** : commande explicite `sh scripts/check-iteration.sh` lancée par l'agent en clôture (étape ajoutée au mode 4 de la skill). Pas de hook automatique sans RETEX démontrant que ce n'est pas trop bruyant.
- **Conséquences** : nouveau `scripts/check-iteration.sh`, posé par `init-project.sh` (manifest), câblé au mode Clôture de la skill, documenté dans `docs/enforcement.md`. Matrice testée en réel : 4 scénarios (itération propre exit 0, fichier non consigné exit 1, PROGRESS périmé exit 1, projet documentaire sans git/TEST_PLAN exit 0 sans exigence technique).
- **Liens** : CHG-20260823-0845, plan Pro Workflow A4.

### DEC-0045 — Détection locale de secrets (A2 du plan Pro Workflow)

- **Date** : 2026-08-23 (arbitrage humainen session).
- **Contexte** : la gouvernance des secrets était documentée (BWS/SOPS, `secrets.sh`) mais aucun contrôle générique n'empêchait la persistance accidentelle d'un secret dans les fichiers suivis par git d'un projet.
- **Décisions tranchées** (trois questions ouvertes du plan) :
  1. **Périmètre** : option transverse, tous types de projets — un `.env` fuit aussi dangereusement en Life qu'en Code.
  2. **Fermeté** : deux niveaux. Bloquer les formes certaines (PEM, préfixes de tokens connus) ; avertir sur les affectations suspectes et fichiers à risque. Justification de l'asymétrie : un faux blocage coûte dix secondes de dérogation, un avertissement manqué coûte une clé compromise irrévocablement poussée. Cohérent avec la fermeté hybride existante.
  3. **Faux positifs** : fichier d'exclusion explicite `.myprojectos/secrets-allow`, un chemin par ligne — porte étroite et auditable, pas de commentaire inline dispersé dans les fichiers.
- **Choix d'implémentation** : contrôle à la demande (`check-secrets.sh` appelé par `check-project.sh` section 13), pas de hook temps réel (analyse de contenu avant chaque Write trop coûteuse et bruyante). Valeur jamais affichée dans la sortie.
- **Conséquences** : nouveau `scripts/check-secrets.sh`, posé par `init-project.sh` (manifest `--update-method`), documenté dans `docs/enforcement.md`. Matrice testée 11/11 en réel (détection PEM/ghp_/AKIA/sk-, aucune valeur exposée, exclusions fonctionnelles). Limites assumées : signatures lexicales, couverture des fichiers suivis git seulement.
- **Liens** : CHG-20260823-0041, plan Pro Workflow A2.

### DEC-0044 — Garde-fou Git destructif (A1 du plan Pro Workflow)

- **Date** : 2026-08-22 (arbitrage humainen session).
- **Contexte** : les règles documentaires seules n'interceptent pas une commande Git destructrice générée par l'agent (`push --force`, `reset --hard`, `clean -fd`, `branch -D`, rebase de branche partagée). Risque principal pour un utilisateur non-développeur.
- **Décisions tranchées** (trois questions ouvertes du plan) :
  1. **Matrice** : les 5 irréversibles ci-dessus sont bloquées ; `checkout -- .`, `stash drop/clear` restent hors matrice (avertissement documentaire suffisant, faux positifs trop fréquents).
  2. **Dérogation** : ponctuelle et traçable — validation humaine en session, réexécution avec `MYPROJECTOS_GIT_OVERRIDE=1`, consignation exigée dans le CHANGELOG du projet. Pas de fichier de dérogation persistant (porte ouverte à la dérive).
  3. **Périmètre** : hook temps réel Claude Code (PreToolUse Bash), activation optionnelle Code/Hybrid uniquement ; contrôle portable à la demande via `check-project.sh` pour Hermès/Codex (le hook ne prétend pas couvrir leurs runtimes).
- **Raison** : bloquer ce qui est clair et irréversible, avertir sans piéger sur ce qui relève du jugement — cohérent avec la fermeté hybride de `docs/enforcement.md`. La dérogation par variable d'environnement ne peut pas être posée en dur silencieusement : elle exige une action explicite de l'agent dans la session, donc une trace.
- **Conséquences** : nouveau `scripts/hooks/hook-pre-git.sh`, câblage optionnel dans `init-project.sh` (Code/Hybrid), sous-section « Hooks » de `check-project.sh` étendue, `docs/enforcement.md` complété. Matrice testée 14/14 en réel (7 commandes sûres passent, 6 destructrices bloquées, dérogation fonctionnelle). Limite assumée : garde-fou lexical, pas parser shell complet.
- **Erratum (2026-09-11)** : l'affirmation « matrice testée 14/14 » ci-dessus ne tenait pas. L'audit du 2026-09-10 a montré par exécution que le hook livré refusait `git push origin release-final` (un nom de branche contenant `-f`) et `git push --force-with-lease`, que son propre message de refus propose pourtant comme alternative, et qu'il laissait passer `sh -c "git push --force"` ainsi que `FOO=bar git reset --hard`. La matrice avait été vérifiée à la main, sans test rejouable : c'est ce qui a permis à l'affirmation de survivre neuf mois. Leçon consignée : une décision ne déclare un contrôle testé que si le test est versionné et exécuté en intégration continue. Corrigé le 2026-09-11 (analyse par tokens, dépliage des commandes enveloppées, retrait des préfixes d'environnement) et tenu depuis par `scripts/tests/test-hook-pre-git.sh`, 30 cas, exécuté en CI. La matrice elle-même n'a pas changé : les 5 irréversibles bloquées et les commandes sûres restent les mêmes. Voir CHG-20260911-1530.
- **Liens** : CHG-20260823-0007, CHG-20260911-1530, plan Pro Workflow A1.

### DEC-0015 — Versionnement de la méthode en SemVer simplifié, démarrage à 0.1.0

- **Date** : 2026-06-14
- **Contexte** : la méthode évolue (ex : passage des dates françaises au format `YYYY-MM-DD`) sans qu'aucun numéro ne dise dans quelle version on est, ni si un projet existant suit encore les règles courantes. Le template `PROJECT.md` portait un `methode: my-project-os v1` statique, non relié à une vraie version.
- **Options envisagées** :
  - A. Garder un libellé statique (`v1`) sans mécanique.
  - B. Versionner via les seules entrées datées `CHG-` du CHANGELOG.
  - C. Numéro `MAJEUR.MINEUR.CORRECTIF` dans un fichier `VERSION`, estampille dans chaque projet, check d'alignement.
- **Choix** : option C, démarrage à `0.1.0`.
- **Raison** : une source de vérité unique (`VERSION`) lisible par l'humain et les scripts ; un format standard et compréhensible ; une empreinte par projet qui permet de répondre mécaniquement à « ce projet est-il à jour avec la méthode ? ». Démarrage en `0.x` car la méthode n'est pas encore validée sur un vrai projet (banc d'essai un projet Code, Phase 6) ; le `1.0.0` marquera ce cap.
- **Conséquences** : `VERSION` à la racine devient un fichier de référence ; `docs/versioning.md` fixe la politique et la procédure de release (tag git `vX.Y.Z` + section « Releases » du CHANGELOG) ; `init-project.sh` lit `VERSION` et substitue `version_methode` ; `check-project.sh` gagne une section d'alignement non bloquante. Migrer un projet vers une version plus récente reste une décision humaine.
- **Liens** : CHG-20260614-0312.

### DEC-0014 — Repo unique privé sur GitHub

- **Date** : 2026-06-07 (consignée)
- **Contexte** : choisir l'hébergement et la granularité du dépôt.
- **Choix** : repo unique privé `MyProjectOS` (compte Mediatros, `gh` connecté), contenant Core + extensions Life et Code dans des sous-dossiers. Commits signés avec l'email noreply GitHub.
- **Raison** : un seul point de vérité versionné, email personnel gardé privé.
- **Conséquences** : tout vit dans ce dépôt ; les projets réels sont générés ailleurs via `init-project.sh`.
