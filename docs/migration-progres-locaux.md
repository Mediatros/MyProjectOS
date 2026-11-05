# Migration vers les progrès locaux

> Procédure pour l'agent qui travaille dans le projet (Claude Code, Hermès, Codex), quand `--update-method` s'arrête avec le code 3. Décision : DEC-0058.

## Pourquoi la mise à jour s'arrête

Un projet organisé par sujets tient un `PROGRESS.md` dans chaque dossier `02_*/Sxx_*/`, et le `PROGRESS.md` général n'en porte qu'une ligne par sujet (DEC-0053). Sans ces fichiers, tout le détail reste dans le fichier général, lu en entier à chaque reprise.

La mise à jour de la méthode exige donc ces progrès locaux. Elle s'arrête avant toute écriture et ne modifie rien. Aucune option ne contourne ce contrôle.

## Déroulé

1. **Expliquer et demander.** Dire à l'utilisateur ce que ça apporte : un suivi par sujet, une ligne par sujet dans le `PROGRESS.md` général, des reprises moins coûteuses. Puis demander : « Je crée les progrès locaux à partir des fichiers du projet ? »
2. **Sur non.** Rien ne change et la mise à jour ne se fait pas, y compris les correctifs. Le dire à l'utilisateur et s'arrêter.
3. **Sur oui.** Créer les fichiers (section suivante).
4. **Rendre compte.** Lister les progrès créés et ce qui reste « à confirmer ».
5. **Seconde question.** « On met à jour vers la dernière version ? » Sans oui, on s'arrête là : les fichiers créés restent utiles et la mise à jour pourra se faire plus tard.
6. **Après la mise à jour.** Voir la dernière section.

## Créer les progrès locaux

**Sauvegarder d'abord**, dans `99_archive/migration-progres-locaux-YYYY-MM-DD/` : `PROGRESS.md`, `02_sujets/INDEX.md` s'il existe, et `AGENTS.md` s'il faut y changer une règle. Les dossiers de sujets ne sont pas copiés : on y ajoute un fichier sans toucher au reste.

**Partir des sources du projet.** Les fichiers sacrés et `INDEX.md` suffisent en général pour rattacher chaque élément du `PROGRESS.md` général à un sujet, ou le laisser au niveau général. N'ouvrir un dossier de sujet qu'en cas de besoin. Aucun fait sans source dans le projet.

**Écrire un fichier par sujet**, y compris pour un sujet clos, à partir du gabarit :

- `sh scripts/sujet.sh` sert à créer un nouveau sujet, pas à compléter un dossier existant ;
- le gabarit est ici : `https://raw.githubusercontent.com/Mediatros/MyProjectOS/main/templates/extensions/life/02_sujets/Sxx_NomDuSujet/PROGRESS.md`.

L'en-tête est celui que lit la méthode :

| Champ | Règle |
|---|---|
| `projet` | Le nom du projet |
| `sujet` | L'identifiant du dossier, par exemple `S03` |
| `titre` | Le titre du sujet |
| `statut` | `actif`, `en pause` ou `clos`, rien d'autre |
| `derniere_maj` | La date du jour, au format `YYYY-MM-DD` |
| `etat` | Une phrase sur une ligne |
| `prochaine_action` | Une phrase sur une ligne |
| `prochaine_echeance` | Une date certaine, sinon vide |

Le corps reprend les sections du gabarit. Retirer les textes d'exemple : un placeholder laissé dans l'en-tête compte pour vide. Le corps du `PROGRESS.md` général n'est pas allégé à ce stade.

## En cas de doute

L'agent ne tranche pas. Il regroupe ses questions à la fin de chaque sujet, avec les sources et sa recommandation :

- deux sources qui se contredisent ;
- statut incertain ;
- fait qui concerne deux sujets ;
- échéance ou obligation incertaine, jamais retirée ni modifiée de lui-même ;
- prochaine action introuvable.

Si l'utilisateur ne sait pas, le fichier porte « à confirmer », repris dans le compte rendu.

**Projet sensible** (dossier juridique, échéances actives, projet sans git) : faire relire le contenu sujet par sujet avant d'écrire.

## Après la mise à jour

1. **Règle locale contraire.** Si `AGENTS.md` interdit `sync-progress.sh` en attendant cette migration, le oui de l'utilisateur lève cette interdiction : retirer la ligne. Si ce fichier approche de sa limite de taille, retirer sans ajouter.
2. **Marqueurs.** Si `PROGRESS.md` ne les a pas, les poser dans « État actuel » :

   ```markdown
   <!-- sujets:debut -->
   <!-- sujets:fin -->
   ```

3. **Projection.** `sh scripts/sync-progress.sh` relie le général aux sujets.
4. **Contrôle.** `sh scripts/check-project.sh` et `sh scripts/check-project.sh --progres .`. Sur le code 2, proposer la compaction (skill assistant, section « Compaction de `PROGRESS.md` ») : c'est elle qui allège le fichier général, après validation.
5. **Trace.** Une entrée `CHG-` dans le `CHANGELOG.md` du projet.
