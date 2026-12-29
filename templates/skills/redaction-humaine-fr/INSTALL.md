# Installation de la skill `redaction-humaine-fr`

> La source unique du projet est `98_configuration/skills/redaction-humaine-fr/`. Après accord, y déposer une seule fois le dossier complet de `templates/skills/redaction-humaine-fr/` depuis la méthode. Si une version locale existe, la comparer avant toute modification. Aucun compte ni secret requis.

## Prérequis

Aucun. La skill est un guide de rédaction pur (aucun binaire, aucune clé).

## À savoir avant d'installer

- Deux niveaux : **niveau 1 « soigné »** (défaut, humain sans faute) et **niveau 2 « relâché »** (quelques fautes subtiles crédibles, uniquement sur demande explicite de l'utilisateur).
- Portée : textes publiés ou envoyés **sous le nom de l'utilisateur** (articles, posts, emails, courriers). Elle se combine naturellement avec `courrier-manuscrit` (qui applique son niveau 1 pour le texte des courriers).

## Installation par agent

Avant de poser les liens, vérifier si `~/.claude/skills/redaction-humaine-fr/` existe. Cette installation personnelle peut masquer celle du projet. En cas de conflit, montrer les deux sources et demander laquelle conserver avant toute modification de la copie personnelle.

Depuis la racine du projet, exécuter le bloc pour les agents choisis. Claude Code lit `.claude/skills/`, Codex lit `.agents/skills/`. Retirer de la ligne `set --` tout agent non concerné. OpenCode découvre les liens existants.

```sh
(
    outil=redaction-humaine-fr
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

**Hermès** découvre tout le catalogue par `skills.external_dirs` dans le profil concerné. Vérifier si le chemin absolu de `98_configuration/skills/` est déjà déclaré. Pour l’ajouter, préserver les autres dossiers et faire valider la modification du profil. Vérifier la commande proposée dans ce profil. Voir `docs/skills-portables.md` du dépôt méthode. Un agent sans découverte native peut lire directement `98_configuration/skills/redaction-humaine-fr/SKILL.md`.

Lancer `sh scripts/check-project.sh .`, vérifier les liens et consigner les agents réellement équipés dans `98_configuration/skills/README.md`.

## Vérification post-installation (smoke test)

Demander à l'agent un court paragraphe de test en niveau 1 et vérifier les marqueurs : typographie française (espace avant `:` `!` `?`), aucun tiret cadratin, aucune formule de la liste interdite, rythme de phrases irrégulier. Noter l'installation dans le `CHANGELOG.md` du projet ou au tableau d'équipement si une gouvernance existe.
