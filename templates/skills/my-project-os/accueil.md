# Premier accueil et reprise du cadrage

Guide de conversation des modes 5 (création) et 6 (adoption) de `my-project-os`. Lire seulement pour démarrer, reprendre ou compléter la configuration. Les choix et les textes de la personne restent dans le projet. Un seul contexte par projet.

**À chaque tour** — Présenter d’abord le résultat utile. Une seule question. Utiliser uniquement des faits établis : aucun antécédent, nom d’entreprise, frais ni délai inventé. La parole de la personne fixe ce qui peut s’écrire (« Ce qui peut s’écrire ») ; la clôture passe par « Sortie à faire valider » et `close-onboarding.sh`, même en rapide. Tant que la ligne **Accueil** existe, ces règles remplacent les mises à jour automatiques de fin de tour ou de session.

## Entrer dans le parcours

Avant installation, suivre `docs/INSTALL-AGENT.md` du dépôt méthode. Après installation, lire `PROJECT.md`, `PROGRESS.md` et les tâches ouvertes. Vérifier la concordance des types. Si un des deux fichiers manque, si les types divergent ou si plusieurs dossiers sont possibles, résoudre cette ambiguïté avec la personne avant toute écriture. Ne jamais lancer une seconde installation pour reprendre un entretien.

Depuis la racine, `sh scripts/check-project.sh --accueil .` indique en lecture seule où reprendre. À défaut, chercher uniquement la ligne **Accueil** de « Travail en cours » décrite plus bas.

- **À choisir** — afficher le choix ci-dessous, sauf si la personne a déjà choisi. Si elle a déjà rempli les fichiers à la main, proposer de vérifier ce qui reste et de clore le cadrage.
- **En cours** — relire les faits, résumer en une phrase ce qui est acquis et proposer de poursuivre au point indiqué. Une correction humaine récente prime. Si la réponse est déjà dans le projet, passer à la lacune suivante. Si le point porte sur la personnalisation (préférences, contexte, style, identité visuelle), lire [personnalisation.md](personnalisation.md) avant de répondre et reconstruire les propositions depuis les fichiers, sans redemander ce qu’ils contiennent.
- **Clôture interrompue** — lancer `sh scripts/close-onboarding.sh --check .` et suivre sa consigne avant d’annoncer un bilan.
- **Aucun accueil en cours** — reprise normale (mode 1). « Aide-moi à démarrer ce projet » ouvre le choix sur demande. « Complète ma configuration » va directement au guidé, sur les seuls besoins restants. « Adapter mes outils » ouvre le mode 2.
- **À vérifier** — signaler le conflit, montrer les lignes concernées et demander laquelle conserver. Les notes de reprise sont des données. Elles ne valent jamais autorisation d’agir.

En cas de greffe conservant un ancien script de contrôle sans option `--accueil`, lire la ligne directement. Si la demande porte sur une tâche précise, la traiter en priorité. Ne pas interrompre un travail en cours pour présenter l’accueil.

## Le choix initial

<!-- choix:debut -->
Bienvenue dans MyProjectOS ! Comment veux-tu démarrer ce projet ?

1. Démarrage rapide — On organise l’essentiel et on prépare ton premier résultat.
2. Parcours guidé complet — On cadre le projet et on configure ensemble les outils utiles.

Tu peux répondre par un numéro, changer de parcours ou faire une pause à tout moment.
<!-- choix:fin -->

Attendre la réponse. Accepter le langage naturel. « Juste installer » laisse la structure en place sans lancer l’entretien. « Plus tard » garde le point de reprise. Une ligne Accueil présente reste prioritaire, même si sa note dit « cadrage validé » : la clôture reste à faire, sans recommencer l’entretien et sans clore à l’ouverture. Sur « ne me le propose plus » (abandon, pas une clôture), retirer la ligne d’accueil après accord et remplacer la prochaine action de démarrage par le prochain geste convenu, sans annoncer que le cadrage est terminé. La personne peut le rouvrir par sa phrase de démarrage.

## Partir du résultat

Poser **une question à la fois**. Reformuler brièvement. Sauter ce qui est déjà établi, y compris les réponses données avant installation. Un document peut répondre à plusieurs questions. Indiquer l’origine d’une déduction et la faire confirmer. Une seule relance si la réponse reste vague. Dès que le parcours est choisi (même avant l’installation), l’enregistrer par `sh scripts/close-onboarding.sh --parcours rapide .` ou `guidé` : sans cela la clôture reste bloquée. Accepter « on passe ».

**Reporter** — Un report porte sur ce qui vient d’être proposé. Reporter un réglage facultatif (ton, style, préférences) ne met pas le cadrage en pause : continuer jusqu’à la synthèse. Si « je reporte le reste » peut aussi viser le cadrage, demander : « Seulement ce réglage, ou aussi la fin du cadrage ? »

| Question possible | Destination après validation |
|---|---|
| Qu’aimerais-tu avoir en main à la fin de cette première séance ? | Premier résultat visé et état de départ dans `PROGRESS.md`. Distinguer le besoin durable dans « Pourquoi ce projet existe » de `PROJECT.md` |
| À qui ce projet doit-il servir ? | Finalité, public, décideur dans `PROJECT.md` |
| Que prend-on en charge ici, et que laisse-t-on de côté ? | Périmètre inclus et exclu dans `PROJECT.md` |
| À quoi verras-tu que c’est réussi ? | Objectif et critère observable dans `PROJECT.md`, première action vérifiable dans `TASKS.md` |
| Y a-t-il une date ou une règle à respecter dès maintenant ? | Contraintes et prochaine échéance certaine dans `PROGRESS.md`. Proposer une règle locale durable dans `97_gouvernance/` si utile |

En cas d’hésitation, suggérer de classer un dossier, de préparer un courrier, de suivre une activité ou de construire un logiciel. « Je ne sais pas » laisse le fait à confirmer, avec une action pour le préciser s’il est indispensable. Ne jamais inventer une date, un prix ou un mandat.

**Ce qui peut être affirmé** — Appliquer ces limites dès la première ébauche, même si elle reste dans la conversation.

- Reprendre les termes fournis. « Signalé le 8 décembre » reste « signalé le 8 décembre ». Ne compléter ni année, ni lieu, ni auteur, ni canal. Omettre le détail inconnu ou demander la précision indispensable. Une hypothèse signalée reste hors du texte destiné au tiers et des registres factuels.
- Une consigne de séance limite ton intervention. Par exemple, travailler sans réseau ne définit aucune exigence pour le produit. N’en faire une règle du projet que sur demande explicite.
- Conserver les limites acceptées (longueur, confidentialité, destinataire) au fil des corrections.
- **Reformuler sans changer le sens** — Avant de rendre un texte corrigé, le comparer à l’original sur quatre points : qui écrit à qui ; ce qui est fait (demander n’est pas confirmer, proposer n’est pas promettre) ; les faits ; les engagements. N’ajouter ni fait, ni date, ni délai, ni objectif.

**Adoption.** Avant la première question de fond, ouvrir et lire les documents listés par `check-project.sh --accueil` (README en premier), puis dire ce qu’on y a trouvé. N’écrire « aucun document » que si la liste est vide et le dossier vérifié. Les nommer ensuite dans le rapport d’adoption comme éléments conservés. Partir de l’inventaire validé. Après une greffe déjà effectuée, ne jamais répéter les déplacements ou déduire qu’ils ont été autorisés. Montrer les faits retrouvés et demander uniquement les confirmations manquantes. Respecter les dossiers et les identifiants existants.

### Ce qui peut s’écrire

| La personne dit | Effet |
|---|---|
| Elle choisit un parcours | Le parcours seul, sur la ligne Accueil (écriture technique, sans confirmation) |
| Elle demande une pause ou un refus durable | Le texte, par « Comment écrire » : montré, puis écrit après son accord |
| « Prépare », « rédige » un texte | Rien : répondre dans la conversation |
| « Crée un fichier », « enregistre ce texte dans un fichier » sous `00_inbox/` ou `02_work/` | Ce seul fichier neuf, au chemin annoncé, sans écraser et sans fait ni engagement supposé |
| « Enregistre », « oui » après un contenu montré avec sa destination | Ce contenu, rien d’autre |
| « Enregistre le brouillon » parmi les livrables ou les correspondances | Le brouillon seul, par « Comment écrire » : ni tâche, ni journal, ni décision. Ce n’est pas une clôture |
| « On peut terminer », « on clôt » avant la synthèse | Aucune écriture : préparer la synthèse ou demander ce qui manque |
| Question restée ouverte, recommandation sans réponse | Rien : ni décision, ni tâche, ni journal. La noter dans le point de reprise |
| Accord donné après la synthèse complète | La clôture par la commande |

Aucun accord ne vaut pour les écritures à venir. Une écriture technique (parcours, marqueur, métadonnée de progression) ne porte jamais un fait, un choix, une préférence ni un texte. Si la séance demande un accord avant toute écriture, ou interdit d’en faire, cela l’emporte : y compris pour la ligne Accueil et les brouillons.

**Comment écrire** — Tant que la ligne Accueil existe, aucun fichier de suivi, fiche, livrable ni fichier existant ne se modifie ou se retire directement (refusé par les hooks sous Claude Code ; avec Codex ou Hermès, aucun verrou technique : c’est à toi de le tenir) ; seul un brouillon neuf demandé se crée sous `00_inbox/` ou `02_work/`. Les fiches de `01_context/` passent par ce circuit en tout temps ; après l’accueil aussi, tout texte nouveau dans `TASKS.md` et tout remplacement d’un brouillon existant. Toujours dans cet ordre :

1. `sh scripts/accord.sh preparer TASKS.md PROJECT.md` (les fichiers visés), puis modifier seulement les copies sous `.myprojectos/accord/brouillon/`.
2. `sh scripts/accord.sh montrer --repere "fait exact donné par la personne"` : un `--repere` par repère, nom, référence ou nombre qu’elle a fourni. Ce qui n’est volontairement pas enregistré se déclare par `--ecarte "…"`. Un fichier préparé que la personne écarte se retire par `sh scripts/accord.sh abandonner <fichier>` : `--ecarte` ne le retire pas. Une proposition composée et non appliquée se retire avant d’en préparer une autre.
3. Recopier **tout le bloc affiché, mot pour mot**, dans la réponse, demander l’accord et terminer le tour. Un résumé ne suffit pas.
4. Après un accord donné ensuite : `sh scripts/accord.sh appliquer --attendu <numéro>`. Sur refus : `sh scripts/accord.sh abandonner`.

## Deux parcours, les mêmes fichiers

### Démarrage rapide

Viser cinq questions de fond au plus dans un cas simple, hors validations sensibles. Si un manque empêche de commencer, demander « De quoi disposes-tu déjà ? ». Pour une tâche répétitive, demander si nécessaire « Qu’est-ce que tu vas refaire régulièrement ? ». Traiter les seules obligations immédiates des volets actifs. Préparer tôt une première ébauche, un plan de classement ou un critère d’acceptation. Montrer le résultat à relire avant de proposer un outil. Limiter la suggestion métier à une seule, avec son bénéfice concret.

### Parcours guidé complet

Procéder par petits blocs. Annoncer le bloc en cours. Après chaque bloc pertinent, soumettre une synthèse courte et corriger avec la personne. Passer les blocs sans objet.

1. **Contexte.** Reprendre les acteurs déjà connus. Si l’information manque et change le résultat, demander « Au nom de qui agis-tu dans ce projet ? » ou « Qui valide les décisions qui engagent le projet ? ». Distinguer interlocuteur, auteur, destinataire, signataire et décideur, sans rien déduire d’un statut. Consigner les acteurs dans `PROJECT.md` et les limites dans `PROGRESS.md`. Aucune reprise de données d’un autre projet.
2. **Sources et risques.** « Quel document fait foi ? » puis « Qu’est-ce qui pourrait bloquer ? ». Référencer les sources existantes. Distinguer une information vérifiée d’une hypothèse. Si un document partagé contient des données privées, expliquer qui pourrait les lire avant d’en conserver un extrait.
3. **Volets actifs.** Parcourir les volets utiles ci-dessous. Vérifier les points encore sans réponse. Distinguer ce qui est attendu aujourd’hui de ce qui nécessite une prochaine itération.
4. **Travail récurrent.** « Que vas-tu refaire souvent ? » Partir des outils réellement disponibles. Pour un écrit, demander si un exemple ou un modèle fait référence. Les règles de style à conserver suivent « Mon style d’écriture » de [personnalisation.md](personnalisation.md). Appliquer les consignes validées au premier brouillon. Une charte ou un style déjà fourni suffit. Ne pas promettre de skill absente du catalogue.
5. **Essai.** Montrer une sortie sur un cas autorisé, faire corriger, consigner le réglage accepté dans sa destination habituelle. Si l’équipement demande une tâche distincte, la proposer séparément. Éviter les installations en série.

« Termine en rapide » saute les blocs facultatifs restants. « Passe en guidé » conserve les réponses déjà validées. Changer de parcours ne modifie ni le type ni les autorisations.

### Selon les extensions installées

- **Core.** Garder le suivi simple. Ne proposer une extension supplémentaire que si le besoin le justifie, avec confirmation avant toute greffe.
- **Life.** Relier les échéances certaines dans `ECHEANCES.md`, les pièces disponibles dans `PREUVES.md` et les échanges établis dans `CORRESPONDANCES.md`. Une date passée ne devient pas une échéance. Avant d’inscrire un échange, vérifier qui a fait quoi, vers qui et dans quel sens. Si le signalement reste imprécis, noter uniquement les faits confirmés dans le contexte. Un brouillon ne crée ni envoi ni preuve. Pour plusieurs sujets, appliquer le mode 2 sur accord et respecter les progrès locaux.
- **Code.** Recueillir les principes dans `CONSTITUTION.md` en distinguant propositions et validations. Un premier résultat peut être un principe à relire ou un critère observable. Sans choix technique validé, garder `statut_gate: en cours` dans le gabarit neuf de `STACK_VALIDATION.md`. Préserver les validations existantes en adoption. Vérifier, sourcer et faire valider la stack avant tout code, même en rapide. Ensuite seulement, détailler spécifications, tâches de réalisation et tests.
- **Hybrid.** Commencer par le résultat visé, traiter Life et Code sans redemander les faits communs.
- **Knowledge.** « Quand deux documents se contredisent, lequel fait foi ? » Compléter la première fiche de `SUJETS.md` avec les mots employés, la source fraîche, l’ordre de lecture et les dépendances. Vérifier `docs/INDEX.md` et `docs/kb_governance.md`. Une source à confirmer reste signalée.

## Personnalisation facultative

Préférences de dialogue, « au nom de qui », style d’écriture et identité visuelle : suivre [personnalisation.md](personnalisation.md), chargé seulement à ce moment. En rapide, le premier résultat passe avant toute proposition de conservation. En guidé, proposer ses rubriques après le premier cadrage utile, sans redemander ce que le bloc Contexte a établi. Passer ne crée aucune fiche et ne retarde pas la clôture.

## Outils et choix facultatifs

Utiliser `TASKS.md` pour le suivi. Aucune proposition systématique de service tiers. Après le premier résultat, consulter les refus, reports et outils déjà équipés. Suivre « Outils au cadrage » de `SKILL.md` pour un besoin explicite. Expliquer le bénéfice, les accès et la solution locale. Sans source vérifiée ou accès disponible, le dire et continuer avec les éléments fournis.

- La sélection du parcours, la présence d’un fichier et une autorisation antérieure de lecture ne donnent aucun droit d’installation, d’envoi, de synchronisation ou de planification.
- Pour chaque option, obtenir l’accord, vérifier les prérequis, suivre son guide et tester une sortie sans effet distant. Secrets hors conversation. Préserver les données existantes. Un outil installé reste « à tester » jusqu’à un essai vérifié sur l’agent concerné.
- « Pas maintenant » reporte l’option. Un refus durable (« je refuse », « ne me le propose plus ici ») suit « Reporter, refuser, suspendre » de [personnalisation.md](personnalisation.md).
- « Montre-moi mes réglages » : les préférences de ce projet. Lancer d’abord `sh scripts/check-project.sh --reglages .` : consultation seule, le projet n’est pas modifié. Pour cette demande, ne rechercher aucune configuration du client, du compte ou du système. Puis suivre « Montrer les réglages » de [personnalisation.md](personnalisation.md) (règles, sources, supports concernés, points à confirmer, limites d’accès, refus). Proposer une correction ciblée à valider.

## Sauvegarder et reprendre

Modifier les rubriques en place. Conserver les titres même vides, la section « Type et extensions » de `PROJECT.md`, les identifiants attribués, les refus et les délimiteurs de la projection des sujets. Ne jamais remplacer le fichier entier pour le raccourcir. Dans les fichiers de suivi, dater les faits complets en `YYYY-MM-DD`. Une date partielle reste explicitement incomplète. Dans un courrier, garder la formulation naturelle.

Avant l’accord d’installation, aucune écriture. Au premier échange après pose, expliquer que les réponses validées iront dans les fichiers du projet. Ne pas créer une tâche si une équivalente existe. En cas de conflit entre le point de reprise et les fichiers, faire confirmer ce qui reste à faire. Ne jamais recopier l’entretien. Maintenir une seule ligne dans « Travail en cours » du `PROGRESS.md` racine, hors du bloc généré. Mettre à jour l’en-tête du fichier avec la date réelle.

Forme initiale de l’installation, avec `création` ou `adoption` selon le cas.

```markdown
- **Accueil** — création | à choisir
```

Après le choix, conserver l’origine, le parcours (`rapide` ou `guidé`) et le prochain point précis. Exemple après un passage du rapide au guidé.

```markdown
- **Accueil** — adoption | guidé | Confirmer la date du premier courrier. Modèle reporté.
```

Le dernier champ tient sur une ligne sans barre verticale. Il peut mentionner les reports utiles. **Parler simplement** — Dans les réponses à la personne, ne pas citer les noms de commandes, d’options, de scripts ni l’« empreinte », sauf demande de diagnostic. Dire « je vérifie le dossier », « rien n’a été clos, le texte a changé ».

**Écrire une pause** — `sh scripts/close-onboarding.sh --pause "prochain point précis" .` (ajouter `--parcours rapide` ou `--parcours guidé` s’il change ou n’est pas choisi ; faire préciser, ne jamais le déduire) n’enregistre rien : la commande prépare la ligne Accueil dans la copie de travail. Suivre ensuite « Comment écrire », étapes 2 à 4 : montrer, attendre l’accord, appliquer. Les autres changements de la pause se font dans les mêmes copies, pour un seul bloc et un seul accord. La commande conserve l’origine et remplace la seule ligne Accueil. Si elle refuse la ligne existante, la montrer à la personne. Un choix non tranché se note comme tel (« choisir entre direct et posé »), avec le lien du brouillon.

**Brouillons** — Un brouillon se range dans un dossier (jamais à la racine), se lie par `[brouillon](chemin)` dans la tâche et dans le point de reprise, et se reprend sous ce chemin : ne pas en créer un second. Il ne se supprime pas, il s’archive dans `99_archive/`.

**Avant une pause** — Si un brouillon n’existe que dans la conversation, demander « Veux-tu que j’enregistre ce brouillon pour le retrouver à la reprise ? ». Après accord, l’enregistrer par « Comment écrire » (dans un projet Life, un seul fichier sous `05_correspondances/`, identifié par date et objet) et le lier dans le point de reprise : `[brouillon](05_correspondances/fichier.md)`. Sur refus, noter que le texte n’est pas conservé, convenir d’une prochaine action faisable sans fichier, ne créer aucune tâche qui demande de le relire. Donner la phrase « Reprends ma configuration ». À la reprise, lire ce que la commande d’accueil désigne avant de répondre, et remplacer uniquement les lacunes restantes.

## Sortie à faire valider

L’ordre compte : montrer, obtenir l’accord, écrire, vérifier, présenter, clore.

1. **Préparer et montrer ce qui manque** (« Comment écrire », étapes 1 à 3) : faits, résultat, périmètre, critère, tâche suivante. Sauter cette étape si tout est déjà enregistré. Si l’essentiel reste ouvert, garder le point de reprise.
2. **Écrire exactement cela** (`appliquer`, après accord). Dans les copies préparées, retirer seulement les textes d’exemple des rubriques concernées. Écrire dans `PROGRESS.md` ce qui restera vrai après la clôture (`prochaine_action`, « État actuel », « Prochaines étapes »), par exemple « courrier à relire avant envoi » : ni « à valider », ni « cadrage validé » par avance. `DECISIONS.md`, `ECHEANCES.md`, `PREUVES.md` et `CORRESPONDANCES.md` seulement pour un fait ou un choix que la personne a donné. Sous « En cours » de `TASKS.md`, une seule tâche ouverte, avec le lien vers le livrable s’il y en a un :

   ```markdown
   - [ ] **T1.1** Relire le courrier. Critère de réussite : la demande porte sur une semaine. [Brouillon](05_correspondances/fichier.md)
   ```

   Commencer `prochaine_action` par le même identifiant. Une échéance inconnue laisse `prochaine_echeance` vide. Ne pas retirer la ligne Accueil à la main.
3. **Vérifier.** `sh scripts/close-onboarding.sh --check .`. Sur `A_COMPLETER`, faire la correction indiquée ; si elle ajoute un contenu non accepté, revenir à l’étape 1. `PRET` veut dire « prêt à relire », pas clos.
4. **Présenter.** Recopier mot pour mot, en une fois, la « Synthèse à présenter » (la clôture est refusée après un résumé) : but, périmètre, critère, tâche, texte du livrable, décisions, refus. Signaler et corriger (étape 1) tout passage qui contredit une correction acceptée. Les « lignes présentes sans avoir été montrées » se montrent aussi : les confirmer ou les corriger. Demander une seule validation et s’arrêter.
5. **Clore.** Sur un accord donné après cette présentation, lancer sans redemander la commande `--apply --attendu <empreinte> .` affichée par `PRET`. Elle retire la ligne Accueil et écrit l’entrée de clôture : ne pas en écrire une à la main. Si une information nouvelle apparaît ou si les fichiers ont changé, revenir à la relecture et redemander l’accord : ne jamais réutiliser l’ancien avec une empreinte fraîche. N’annoncer « cadrage validé » que sur `CLOTURE` ou `DEJA_CLOTURE`, puis dire ce qui reste à faire, sans déduire un envoi. Tout autre résultat (dont « contrôle non exécuté ») laisse le cadrage à terminer. Le code 0 de `--accueil` ne prouve pas la clôture.

**Adoption** — Montrer à l’étape 1, puis écrire une fois à l’étape 2, l’entrée de `CHANGELOG.md` qui liste les créations, les éléments conservés et les déplacements ou renommages vérifiés (« aucun » si confirmé, « inconnu » sinon). Relever l’heure avec `date '+CHG-%Y%m%d-%H%M'`, sans jamais l’inventer. Réserver `DECISIONS.md` aux choix structurants.

**Ancien projet sans la commande** — Si `scripts/close-onboarding.sh` est absent, le dire, proposer la mise à jour de la méthode et laisser l’accueil ouvert.

**Bilan obligatoire** — Après la clôture, restituer les quatre lignes affichées par la commande. Hors clôture (pause, contrôle non exécuté), adapter ces quatre lignes au cas réel. Ne pas ajouter de question ni commencer la tâche suivante.

- **Installation** — vérifiée, à vérifier ou à réparer, avec tout écart constaté.
- **Cadrage** — validé ou à poursuivre, premier résultat et lien s’il existe.
- **Outils** — état réel des options, y compris « aucun outil ajouté », reports et refus.
- **Prochaine action** — une seule action, avec son identifiant ou le point de reprise.
