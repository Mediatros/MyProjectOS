# Installation de la skill `courrier-manuscrit`

> La source unique du projet est `98_configuration/skills/courrier-manuscrit/`. Après accord, y déposer une seule fois le dossier complet de `templates/skills/courrier-manuscrit/` depuis la méthode. Si une version locale existe, la comparer avant toute modification. Aucun compte ni secret requis.

## Prérequis

1. **WeasyPrint** (rendu HTML → PDF) :
   - Mac : `brew install weasyprint` (ou `pipx install weasyprint`)
   - Debian/Ubuntu : `sudo apt-get install -y weasyprint` (ou `pipx install weasyprint`)
   - Vérification : `weasyprint --version`
2. **Outils d'aperçu** (contrôle visuel du PDF) : Mac : `sips` et `mdls` (fournis par le système) ; Linux : `pdfinfo` et `pdftoppm` (`sudo apt-get install -y poppler-utils`).

## Onboarding : choisir et installer la police manuscrite

La police n'est pas fournie avec la skill (les polices manuscrites sont souvent en licence « Personal Use Only », non redistribuable). À dérouler par l'agent avec l'utilisateur :

1. **Vérifier l'existant** : l'utilisateur a-t-il déjà une police manuscrite qu'il aime ? (Mac : `ls ~/Library/Fonts` ; Linux : `fc-list | grep -ii hand`)
2. **Sinon, guider le choix** : proposer les liens — Google Fonts, catégorie « Handwriting » (licences libres, ex. Caveat, Homemade Apple) : `https://fonts.google.com/?category=Handwriting` ; ou dafont catégorie « Script > École » : `https://www.dafont.com/fr/` (vérifier la licence de chaque police avant usage).
3. **Installer le fichier `.ttf`/`.otf`** : Mac : double-clic ou copie dans `~/Library/Fonts/` ; Linux : copie dans `~/.local/share/fonts/` puis `fc-cache -f`.
4. **Choisir la famille** avec l’utilisateur. Conserver son nom interne dans `98_configuration/reglages/courrier-manuscrit.md` sous la forme `Police : Nom choisi`. Réutiliser la valeur existante si elle convient. Le chemin du fichier se résout sur chaque machine au moment du rendu. Garder `SKILL.md` et `template.html` intacts.

## Installation par agent

Avant de poser les liens, vérifier si `~/.claude/skills/courrier-manuscrit/` existe. Cette installation personnelle peut masquer celle du projet. En cas de conflit, montrer les deux sources et demander laquelle conserver avant toute modification de la copie personnelle.

Depuis la racine du projet, exécuter le bloc pour les agents choisis. Claude Code lit `.claude/skills/`, Codex lit `.agents/skills/`. Retirer de la ligne `set --` tout agent non concerné. OpenCode découvre les liens existants.

```sh
(
    outil=courrier-manuscrit
    source_projet="98_configuration/skills/$outil"
    set -- .claude/skills .agents/skills
    if [ ! -f "$source_projet/SKILL.md" ]; then
        echo "Source manquante dans $source_projet" >&2
        exit 1
    fi
    for dossier do
        lien="$dossier/$outil"
        if [ -L "$lien" ] && [ "$(readlink "$lien")" = "../../$source_projet" ]; then
            continue
        elif [ -e "$lien" ] || [ -L "$lien" ]; then
            echo "Conflit à examiner, chemin conservé : $lien" >&2
            exit 1
        fi
    done
    for dossier do
        [ ! -L "$dossier/$outil" ] || continue
        mkdir -p "$dossier" && ln -s "../../$source_projet" "$dossier/$outil" || exit 1
    done
)
```

**Hermès** découvre tout le catalogue par `skills.external_dirs` dans le profil concerné. Vérifier si le chemin absolu de `98_configuration/skills/` est déjà déclaré. Pour l’ajouter, préserver les autres dossiers et faire valider la modification du profil. Vérifier la commande proposée dans ce profil. Voir `docs/skills-portables.md` du dépôt méthode. Un agent sans découverte native peut lire directement `98_configuration/skills/courrier-manuscrit/SKILL.md`.

Lancer `sh scripts/check-project.sh .`, vérifier les liens et consigner les agents réellement équipés dans `98_configuration/skills/README.md`.

## Vérification post-installation (smoke test)

Sur chaque machine, vérifier le nom choisi et le chemin local. Si WeasyPrint ou la police manque, limiter l’usage au brouillon Markdown. Pour le test, remplacer les deux balises dans la commande temporaire par le nom et le chemin absolu encodé en URL (espaces en `%20`).

```sh
essai=$(mktemp -d)
printf '<!DOCTYPE html><html><head><meta charset="utf-8"><style>@font-face{font-family:"<NOM_POLICE>";src:url("file://<CHEMIN_POLICE_ENCODE_URL>");}body{font-family:"<NOM_POLICE>";color:#1e2a78;}</style></head><body><p>Essai de police manuscrite.</p></body></html>' > "$essai/courrier.html"
weasyprint "$essai/courrier.html" "$essai/courrier.pdf"
```

Ouvrir ou convertir le PDF en image et vérifier que la police manuscrite est bien appliquée (un rendu en police standard = chemin ou nom de police incorrect). Supprimer les fichiers d'essai ensuite. Une fois vérifié, renseigner sa ligne au tableau d'équipement du projet si une gouvernance existe (sinon, noter l'installation dans le `CHANGELOG.md` du projet).
