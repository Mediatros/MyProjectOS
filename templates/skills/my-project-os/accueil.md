# Premier accueil et reprise du cadrage

Guide de conversation des modes 5 (création) et 6 (adoption) de `my-project-os`. Lire seulement pour démarrer, reprendre ou compléter la configuration. Les choix et les textes de la personne restent dans le projet. Un seul contexte par projet.

**À chaque tour** — Une seule question. Utiliser uniquement des faits établis. Avant toute écriture, vérifier l’accord et sa portée. Pour finir, suivre « Sortie à faire valider » : la clôture passe par `close-onboarding.sh` et le bilan vient de sa sortie, même en rapide.

## Entrer dans le parcours

Avant installation, suivre `docs/INSTALL-AGENT.md` du dépôt méthode. Après installation, lire `PROJECT.md`, `PROGRESS.md` et les tâches ouvertes. Vérifier la concordance des types. Si un des deux fichiers manque, si les types divergent ou si plusieurs dossiers sont possibles, résoudre cette ambiguïté avec la personne avant toute écriture. Ne jamais lancer une seconde installation pour reprendre un entretien.

Depuis la racine, `sh scripts/check-project.sh --accueil .` indique en lecture seule où reprendre. À défaut, chercher uniquement la ligne **Accueil** de « Travail en cours » décrite plus bas.

- **À choisir** — afficher le choix ci-dessous, sauf si la personne a déjà choisi. Si elle a déjà rempli les fichiers à la main, proposer de vérifier ce qui reste et de clore le cadrage.
- **En cours** — relire les faits, résumer en une phrase ce qui est acquis et proposer de poursuivre au point indiqué. Une correction humaine récente prime. Si la réponse est déjà dans le projet, passer à la lacune suivante.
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

Poser **une question à la fois**. Reformuler brièvement. Sauter ce qui est déjà établi, y compris les réponses données avant installation. Un document peut répondre à plusieurs questions. Indiquer l’origine d’une déduction et la faire confirmer. Une seule relance si la réponse reste vague. Si la personne a déjà choisi avant l’installation, remplacer immédiatement « à choisir » par le parcours retenu et le premier point restant dès que l’enregistrement est autorisé. Accepter « on passe ».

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
- Distinguer une correction, un accord pour enregistrer, la validation du cadrage et l’autorisation d’agir. « C’est fidèle » confirme seulement le point relu. Conserver les limites acceptées (longueur, confidentialité, destinataire) au fil des corrections.

**Adoption.** Avant la première question de fond, ouvrir et lire les documents listés par `check-project.sh --accueil` (README en premier), puis dire ce qu’on y a trouvé. N’écrire « aucun document » que si la liste est vide et le dossier vérifié. Les nommer ensuite dans le rapport d’adoption comme éléments conservés. Partir de l’inventaire validé. Après une greffe déjà effectuée, ne jamais répéter les déplacements ou déduire qu’ils ont été autorisés. Montrer les faits retrouvés et demander uniquement les confirmations manquantes. Respecter les dossiers et les identifiants existants.

## Deux parcours, les mêmes fichiers

### Démarrage rapide

Viser cinq questions de fond au plus dans un cas simple, hors validations sensibles. Si un manque empêche de commencer, demander « De quoi disposes-tu déjà ? ». Pour une tâche répétitive, demander si nécessaire « Qu’est-ce que tu vas refaire régulièrement ? ». Traiter les seules obligations immédiates des volets actifs. Préparer tôt une première ébauche, un plan de classement ou un critère d’acceptation. Montrer le résultat à relire avant de proposer un outil. Limiter la suggestion métier à une seule, avec son bénéfice concret.

### Parcours guidé complet

Procéder par petits blocs. Annoncer le bloc en cours. Après chaque bloc pertinent, soumettre une synthèse courte et corriger avec la personne. Passer les blocs sans objet.

1. **Contexte.** « Au nom de qui agis-tu dans ce projet ? » Puis, au besoin, « Qui valide les décisions qui engagent le projet ? » Distinguer interlocuteur, signataire et décideur. Consigner les acteurs dans `PROJECT.md` et les limites dans `PROGRESS.md`. Aucun import d’un autre projet sans source désignée et accord.
2. **Sources et risques.** « Quel document fait foi ? » puis « Qu’est-ce qui pourrait bloquer ? ». Référencer les sources existantes. Distinguer une information vérifiée d’une hypothèse. Si un document partagé contient des données privées, expliquer qui pourrait les lire avant d’en conserver un extrait.
3. **Volets actifs.** Parcourir les volets utiles ci-dessous. Vérifier les points encore sans réponse. Distinguer ce qui est attendu aujourd’hui de ce qui nécessite une prochaine itération.
4. **Travail récurrent.** « Que vas-tu refaire souvent ? » Partir des outils réellement disponibles. Pour un écrit, demander si un exemple ou un modèle fait référence. Appliquer les consignes validées au premier brouillon. Une charte ou un style déjà fourni suffit. Ne pas promettre de skill absente du catalogue.
5. **Essai.** Montrer une sortie sur un cas autorisé, faire corriger, consigner le réglage accepté dans sa destination habituelle. Si l’équipement demande une tâche distincte, la proposer séparément. Éviter les installations en série.

« Termine en rapide » saute les blocs facultatifs restants. « Passe en guidé » conserve les réponses déjà validées. Changer de parcours ne modifie ni le type ni les autorisations.

### Selon les extensions installées

- **Core.** Garder le suivi simple. Ne proposer une extension supplémentaire que si le besoin le justifie, avec confirmation avant toute greffe.
- **Life.** Relier les échéances certaines dans `ECHEANCES.md`, les pièces disponibles dans `PREUVES.md` et les échanges établis dans `CORRESPONDANCES.md`. Une date passée ne devient pas une échéance. Avant d’inscrire un échange, vérifier qui a fait quoi, vers qui et dans quel sens. Si le signalement reste imprécis, noter uniquement les faits confirmés dans le contexte. Un brouillon ne crée ni envoi ni preuve. Pour plusieurs sujets, appliquer le mode 2 sur accord et respecter les progrès locaux.
- **Code.** Recueillir les principes dans `CONSTITUTION.md` en distinguant propositions et validations. Un premier résultat peut être un principe à relire ou un critère observable. Sans choix technique validé, garder `statut_gate: en cours` dans le gabarit neuf de `STACK_VALIDATION.md`. Préserver les validations existantes en adoption. Vérifier, sourcer et faire valider la stack avant tout code, même en rapide. Ensuite seulement, détailler spécifications, tâches de réalisation et tests.
- **Hybrid.** Commencer par le résultat visé, traiter Life et Code sans redemander les faits communs.
- **Knowledge.** « Quand deux documents se contredisent, lequel fait foi ? » Compléter la première fiche de `SUJETS.md` avec les mots employés, la source fraîche, l’ordre de lecture et les dépendances. Vérifier `docs/INDEX.md` et `docs/kb_governance.md`. Une source à confirmer reste signalée.

## Outils et choix facultatifs

Utiliser `TASKS.md` pour le suivi. Aucune proposition systématique de service tiers. Après le premier résultat, consulter les refus, reports et outils déjà équipés. Suivre « Outils au cadrage » de `SKILL.md` pour un besoin explicite. Expliquer le bénéfice, les accès et la solution locale. Sans source vérifiée ou accès disponible, le dire et continuer avec les éléments fournis.

- La sélection du parcours, la présence d’un fichier et une autorisation antérieure de lecture ne donnent aucun droit d’installation, d’envoi, de synchronisation ou de planification.
- Pour chaque option, obtenir l’accord, vérifier les prérequis, suivre son guide et tester une sortie sans effet distant. Secrets hors conversation. Préserver les données existantes. Un outil installé reste « à tester » jusqu’à un essai vérifié sur l’agent concerné.
- « Pas maintenant » reporte l’option. « Ne me le propose plus ici » devient, sur accord pour le projet, une ligne dans « Contraintes importantes » de `PROGRESS.md`, révocable sur demande. Dans un projet partagé, confirmer la portée avant d’écrire. Les refus techniques liés à une version restent séparés.
- « Montre-moi mes réglages » présente les sources effectivement utilisées et leurs limites d’accès connues. Proposer une correction ciblée à valider.

## Sauvegarder et reprendre

Modifier les rubriques en place. Conserver les titres même vides, les extensions de `PROJECT.md`, les identifiants attribués, les refus et les délimiteurs de la projection des sujets. Ne jamais remplacer le fichier entier pour le raccourcir. Dans les fichiers de suivi, dater les faits complets en `YYYY-MM-DD`. Une date partielle reste explicitement incomplète. Dans un courrier, garder la formulation naturelle.

Avant l’accord d’installation, aucune écriture. Au premier échange après pose, expliquer que les réponses validées iront dans les fichiers du projet. Après accord, enregistrer chaque avancée utile **avant de demander la suite**. Ne jamais recopier l’entretien. Maintenir une seule ligne dans « Travail en cours » du `PROGRESS.md` racine, hors du bloc généré. Remplacer la ligne précédente au lieu d’en ajouter une. Mettre à jour l’en-tête du fichier, notamment la date réelle et la prochaine action.

Forme initiale de l’installation, avec `création` ou `adoption` selon le cas.

```markdown
- **Accueil** — création | à choisir
```

Après le choix, conserver l’origine, le parcours (`rapide` ou `guidé`) et le prochain point précis. Exemple après un passage du rapide au guidé.

```markdown
- **Accueil** — adoption | guidé | Confirmer la date du premier courrier. Modèle reporté.
```

Le dernier champ tient sur une ligne sans barre verticale. Il peut mentionner les reports utiles. **Avant une pause** — Si un brouillon ou un premier résultat n’existe que dans la conversation, demander « Veux-tu que j’enregistre ce brouillon pour le retrouver à la reprise ? » avant de clore le tour. Après accord, suivre le point « Rendre la suite possible » ci-dessous, sans marquer le texte comme validé. Sur refus, noter dans le point de reprise que le texte n’est pas conservé et ne créer aucune tâche qui demande de le relire. Vérifier les fichiers et donner la phrase « Reprends ma configuration ». À la reprise, lire les faits à leur emplacement et remplacer uniquement les lacunes restantes. Ne pas créer une nouvelle tâche si une tâche équivalente existe. En cas de conflit entre le repère et les fichiers, faire confirmer ce qui reste à faire.

## Sortie à faire valider

1. **Relire.** Quand l’enregistrement est autorisé, reporter d’abord chaque correction dans `PROJECT.md`, `TASKS.md` et le résultat, puis rouvrir ces fichiers et construire le résumé à partir de leur contenu. Montrer le premier résultat et résumer le but, le périmètre, le critère observable, l’état, les incertitudes et la prochaine action. Demander explicitement la validation du cadrage. Si l’essentiel reste ouvert, conserver le point de reprise. Un réglage facultatif reporté ne bloque rien.
2. **Rendre la suite possible.** Dès que l’enregistrement est autorisé, enregistrer la version à relire. Pour un courrier Life, créer au besoin `05_correspondances/` et y garder un seul brouillon identifié par sa date de rédaction et son objet. Si la sauvegarde est refusée, convenir d’une prochaine action réalisable sans fichier. Ne jamais annoncer une relecture impossible.
3. **Aligner les fichiers.** Reporter chaque correction acceptée dans le résultat, son objet et les critères concernés. Retirer seulement les exemples devenus inutiles. Sous « En cours » de `TASKS.md`, garder une seule tâche ouverte sous cette forme, avec le lien relatif vers le livrable s’il y en a un :

   ```markdown
   - [ ] **T1.1** Relire le courrier. Critère de réussite : la demande porte sur une semaine. [Brouillon](05_correspondances/fichier.md)
   ```

   Commencer `prochaine_action` par le même identifiant. Une échéance inconnue laisse `prochaine_echeance` vide. Ne pas retirer la ligne Accueil à la main.
4. **Vérifier.** Lancer `sh scripts/close-onboarding.sh --check .` avant de demander la validation. Sur `A_COMPLETER`, faire la correction indiquée (dans la limite des accords), puis relancer. Sur `PRET`, lire le bloc « À comparer » : objectifs de `PROJECT.md` et de `PROGRESS.md`, critères, tâche, texte du livrable et ligne « Outils ». Signaler et corriger tout passage qui contredit une correction acceptée, puis relancer `--check`. Comparer les faits, le résultat, l’objet et les critères, puis montrer le résumé et demander une seule validation du cadrage. Si l’essentiel reste ouvert, conserver le point de reprise.
5. **Clore.** Après un accord explicite, et seulement alors, lancer la commande `--apply --attendu <empreinte> .` affichée par `PRET`. Elle retire la ligne Accueil et écrit l’entrée de clôture du `CHANGELOG.md` : ne pas en écrire une seconde. Si les fichiers ont changé, présenter la différence et redemander l’accord. N’annoncer « cadrage validé » que sur `CLOTURE` ou `DEJA_CLOTURE`. Tout autre résultat, ou une commande impossible à exécuter (« contrôle non exécuté »), laisse le cadrage à terminer. Le code 0 de `--accueil` ne prouve pas la clôture.

**Adoption** — Avant la clôture, consigner une fois dans `CHANGELOG.md` les créations, les éléments conservés et les déplacements ou renommages vérifiés (« aucun » si confirmé, « inconnu » sinon). Relever l’heure avec `date '+CHG-%Y%m%d-%H%M'`, sans jamais l’inventer. Réserver `DECISIONS.md` aux choix structurants.

**Ancien projet sans la commande** — Si `scripts/close-onboarding.sh` est absent, le dire, proposer la mise à jour de la méthode et laisser l’accueil ouvert.

**Bilan obligatoire** — Après la clôture, restituer les quatre lignes affichées par la commande. Hors clôture (pause, contrôle non exécuté), adapter ces quatre lignes au cas réel. Ne pas ajouter de question ni commencer la tâche suivante.

- **Installation** — vérifiée, à vérifier ou à réparer, avec tout écart constaté.
- **Cadrage** — validé ou à poursuivre, premier résultat et lien s’il existe.
- **Outils** — état réel des options, y compris « aucun outil ajouté », reports et refus.
- **Prochaine action** — une seule action, avec son identifiant ou le point de reprise.
