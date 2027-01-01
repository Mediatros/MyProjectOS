#!/bin/sh
# accord.sh — n'écrit dans le projet que ce qui a été montré à la personne.
# Usage : accord.sh preparer <fichier>...          copies de travail sous .myprojectos/accord/brouillon/
#         accord.sh montrer [--repere X]... [--ecarte X]...   différences exactes à présenter
#         accord.sh appliquer --attendu <numéro>   écrit ces différences, rien d'autre
#         accord.sh abandonner [<fichier>...]     toute la proposition, ou ces seules copies
#         accord.sh filtrer                        entrée standard : règles sans donnée exclue
#         accord.sh citer                          entrée standard : fichiers du projet nommés dans un texte
#         accord.sh presenter                      entrée standard : réponse de l'assistant (hook Stop)
#         accord.sh connaitre                      mémorise l'état de départ d'un accueil
#         accord.sh protections                    client Claude Code : protections absentes (code 1)
# Le script prouve que le texte a figuré dans une réponse terminée avant l'écriture.
# Il ne prouve ni l'accord de la personne, ni la vérité d'un fait. POSIX sh, sans réseau.

set -u
set -f
IFS='
'

P=$(pwd -P)
ACCORD="$P/.myprojectos/accord"
SUIVI="PROJECT.md
PROGRESS.md
CHANGELOG.md
TASKS.md
DECISIONS.md
PREUVES.md
ECHEANCES.md
CORRESPONDANCES.md"

erreur() { printf 'REFUS\n%s\n' "$1" >&2; exit "${2:-1}"; }
# Un contrôle qui n'aboutit pas ne vaut jamais « rien à signaler » : rien n'est écrit,
# et une présentation antérieure ne vaut plus.
panne() {
    rm -f "$ACCORD/attendu-proposition" "$ACCORD/presente-proposition"
    erreur "Comparaison ou filtrage impossible ($1) : rien n'est écrit."
}

# Catégories de données qui n'entrent jamais dans une règle importée ou de style.
categories() {
    _c=""
    _test() {
        printf '%s\n' "$1" | LC_ALL=C grep -Eiq -- "$2"
        case $? in 0) return 0 ;; 1) return 1 ;; *) exit 3 ;; esac
    }
    _test "$1" "(^|[[:space:]\"'(:,-]|’|«)(sign(e|es|er|ez|ons|é|ée|és|ature|atures|ataire)([^A-Za-z]|$))" && _c="$_c signature"
    _test "$1" '[^[:space:]@]+@[^[:space:]@]+\.[A-Za-z]{2,}' && _c="$_c adresse-électronique"
    _test "$1" '(\+|(^|[^0-9])0)[1-9]([ .-]?[0-9]{2}){4}' && _c="$_c téléphone"
    _test "$1" '(https?://|www\.)' && _c="$_c lien"
    _test "$1" '(^|[[:space:]"(])(~|\.\.?)?/[A-Za-z0-9_.-]+|[A-Za-z0-9_-]+/[A-Za-z0-9_-]+\.[A-Za-z]{2,4}' && _c="$_c chemin"
    _test "$1" '[0-9][0-9 .,]*(€|EUR([^A-Za-z]|$)|euros?|\$)' && _c="$_c prix"
    _test "$1" '([0-9]{4}-[0-9]{2}-[0-9]{2}|[0-9]{1,2}/[0-9]{1,2}/[0-9]{2,4}|[0-9]{1,2}(er)? (janvier|février|mars|avril|mai|juin|juillet|août|septembre|octobre|novembre|décembre))' && _c="$_c date"
    _test "$1" '[0-9]+,? (bis |ter )?(rue|avenue|boulevard|chemin|impasse|allée|place) ' && _c="$_c adresse-postale"
    printf '%s' "${_c# }"
}

# Phrases retenues sur la sortie standard, catégories écartées en dernière ligne.
# Code 0 : rien d'écarté, 2 : donnée exclue, 3 : filtrage impossible.
filtrer() {
    _ecartes=""
    _liste=$(LC_ALL=C awk '{ sub(/\r$/, ""); if ($0 ~ /^Mis à jour le /) next; gsub(/[.!?;] +/, "&\n"); print }') || return 3
    while IFS= read -r _l; do
        _k=$(categories "$_l") || return 3
        if [ -n "$_k" ]; then _ecartes="$_ecartes $_k"
        else printf '%s\n' "$_l"; fi
    done <<EOF_FILTRE || return 3
$_liste
EOF_FILTRE
    [ -n "$_ecartes" ] || return 0
    printf 'Écarté (valeurs non reproduites) : %s\n' "$(printf '%s\n' "$_ecartes" | tr ' ' '\n' | grep . | sort -u | tr '\n' ' ' | sed 's/ $//')"
    return 2
}

# Forme comparable d'une ligne : sans signe de mise en forme ni espaces multiples.
normaliser() {
    LC_ALL=C sed 's/[*`]//g; s/^[[:space:]]*//; s/^[+>][[:space:]]*//; s/^-[[:space:]]\{1,\}//; s/^#\{1,\}[[:space:]]*//; s/^[-][[:space:]]\{1,\}//; s/^[0-9]\{1,\}\.[[:space:]]\{1,\}//' |
        LC_ALL=C tr '\t' ' ' | LC_ALL=C tr -s ' ' | LC_ALL=C sed 's/ $//' | LC_ALL=C grep -v '^[[:space:]]*$' || true
}

# La présentation ne se vérifie que par les hooks du projet, que seul Claude Code
# exécute. Sous ce client, une protection absente interdit l'écriture : jamais de
# repli silencieux. Une ligne par cause sur la sortie standard, code 1 s'il y en a.
protections_absentes() {
    _a=""
    python3 -c 'import json' >/dev/null 2>&1 || jq -n 1 >/dev/null 2>&1 || _a="${_a}ni python3 ni jq : les hooks ne peuvent rien lire
"
    if [ ! -f "$P/.claude/settings.json" ]; then _a="${_a}.claude/settings.json absent : aucun hook déclaré
"
    else
        for _h in hook-pre-write hook-stop-progress; do
            grep -q "$_h" "$P/.claude/settings.json" || _a="${_a}$_h non déclaré dans .claude/settings.json
"
        done
    fi
    for _s in "$P/.claude/settings.json" "$P/.claude/settings.local.json"; do
        ! grep -Eq '"disableAllHooks"[[:space:]]*:[[:space:]]*true' "$_s" 2>/dev/null || _a="${_a}hooks désactivés (disableAllHooks) dans ${_s#"$P"/}
"
    done
    grep -q 'accord.sh' "$P/.claude/hooks/hook-stop-progress.sh" 2>/dev/null || _a="${_a}.claude/hooks/hook-stop-progress.sh absent ou ancien
"
    grep -q 'ANALYSE_ECRITURES' "$P/.claude/hooks/hook-pre-write.sh" 2>/dev/null || _a="${_a}.claude/hooks/hook-pre-write.sh absent ou ancien
"
    [ -f "$P/.claude/hooks/_lib.sh" ] || _a="${_a}.claude/hooks/_lib.sh absent
"
    [ -z "$_a" ] || { printf '%s' "$_a"; return 1; }
}
REPARER="Réparer les protections depuis un terminal normal : init-project.sh <projet> --update-method depuis le dépôt de la méthode. Un hook modifié dans le projet est conservé par cette commande : le comparer à scripts/hooks/ du dépôt et le rétablir à la main. Retirer disableAllHooks, installer python3 si la cause le dit. Rien n'est validé en mode dégradé."

relatif() {
    case "$1" in
        ''|/*|*..*|*'
'*) return 1 ;;
        .claude/*|.agents/*|.myprojectos/*|scripts/*|98_configuration/skills/*) return 1 ;;
    esac
    [ ! -L "$P/$1" ] || return 1
    # Le dossier existant le plus proche doit rester dans le projet.
    _d=$(dirname -- "$P/$1")
    while [ ! -d "$_d" ]; do _d=$(dirname -- "$_d"); done
    case "$(CDPATH='' cd -P -- "$_d" && pwd -P)/" in "$P"/*) return 0 ;; esac
    return 1
}

# Nom canonique : une fiche nommée sans dossier, ou sous 01_context/, est toujours
# 01_context/<fiche>.md. Un chemin passant par un autre dossier reste inchangé.
canonique() {
    _nom=$(printf '%s' "${1##*/}" | LC_ALL=C tr '[:upper:]' '[:lower:]')
    case "${_nom%.md}" in
        preferences|contexte|style-ecriture|identite-visuelle)
            case "$1" in
                01_[Cc]ontext/*/*) ;;
                01_[Cc]ontext/*) printf '01_context/%s.md' "${_nom%.md}"; return ;;
                */*) ;;
                *) printf '01_context/%s.md' "${_nom%.md}"; return ;;
            esac ;;
    esac
    printf '%s' "$1"
}

titre_fiche() {
    case "$1" in
        01_context/preferences.md) echo "# Préférences de dialogue" ;;
        01_context/contexte.md) echo "# Contexte du projet" ;;
        01_context/style-ecriture.md) echo "# Style d’écriture" ;;
        01_context/identite-visuelle.md) echo "# Identité visuelle" ;;
        *) return 1 ;;
    esac
}

# Une fiche n'est active que sous son titre exact et liée depuis PROJECT.md. Le lien
# manquant rejoint la même proposition : il est montré avec la fiche.
activer_fiches() {
    for _f in $(fichiers_prepares); do
        _t=$(titre_fiche "$_f") || continue
        a_ecrire "$_f" || continue
        grep -q '[^[:space:]]' "$ACCORD/brouillon/$_f" || continue
        [ "$(head -n 1 "$ACCORD/brouillon/$_f" | tr -d '\r' | sed "s/'/’/g; s/[[:space:]]*$//")" = "$_t" ] ||
            erreur "$_f ne serait pas reconnue : sa première ligne doit être « $_t ». Corriger la copie de travail, puis relancer montrer."
        _ou="$P/PROJECT.md"
        [ ! -f "$ACCORD/brouillon/PROJECT.md" ] || _ou="$ACCORD/brouillon/PROJECT.md"
        awk -v l="]($_f)" -v l2="](./$_f)" '/^## / { d = ($0 ~ /^## Références de personnalisation[[:space:]]*$/) }
            d && (index($0, l) || index($0, l2)) { vu = 1 } END { exit !vu }' "$_ou" && continue
        [ -f "$ACCORD/brouillon/PROJECT.md" ] || preparer_un PROJECT.md >/dev/null
        case "$_t" in
            "# Préférences de dialogue") _lien="- [Préférences de dialogue]($_f)" ;;
            "# Contexte du projet") _lien="- [Contexte du projet]($_f)" ;;
            "# Identité visuelle") _lien="- [Identité visuelle]($_f)" ;;
            *) _lien="- [Style d’écriture]($_f)" ;;
        esac
        _b="$ACCORD/brouillon/PROJECT.md"
        awk -v l="$_lien" '
            /^## Références de personnalisation[[:space:]]*$/ { print; d = 1; vu = 1; next }
            d && /^## / { print l; print ""; d = 0 }
            d && /^[[:space:]]*$/ { vide++; next }
            d { while (vide > 0) { print ""; vide-- } }
            { print }
            END { if (d) print l; if (!vu) printf "\n## Références de personnalisation\n\n%s\n", l }
        ' "$_b" > "$ACCORD/lien" && cat "$ACCORD/lien" > "$_b" && rm -f "$ACCORD/lien" || panne "lien de la fiche"
    done
}

fiches_regles() { case "$1" in 01_context/preferences.md|01_context/style-ecriture.md) return 0 ;; esac; return 1; }

# Sortie de diff dans $_diff. -a : aucun contenu n'est résumé en « fichiers binaires ».
differences() { # avant, après
    _diff=$(diff -a "$1" "$2")
    case $? in
        0) return 0 ;;
        1) printf '%s\n' "$_diff" | LC_ALL=C grep -q '^[<>]' ;;
        *) return 1 ;;
    esac
}

ajouts() { # avant, après : lignes ajoutées ou nouvelles
    differences "$1" "$2" || return 1
    printf '%s\n' "$_diff" | LC_ALL=C sed -n 's/^> //p'
}

a_ecrire() { # fichier préparé : vrai s'il diffère de son état de départ
    cmp -s "$(avant_de "$1")" "$ACCORD/brouillon/$1"
    case $? in 0) return 1 ;; 1) return 0 ;; *) panne "$1" ;; esac
}

# Un document neuf a sa place dans un dossier : posé à la racine, la reprise le
# cherche ailleurs et il s'en crée un second.
hors_racine() {
    case "$1" in */*|.*) return 0 ;; esac
    [ ! -e "$P/$1" ] || return 0
    case "${1%.md}" in
        PROJECT|PROGRESS|CHANGELOG|TASKS|DECISIONS|AGENTS|CLAUDE|PREUVES|ECHEANCES|CORRESPONDANCES|SUJETS|README|CONSTITUTION|STACK_VALIDATION|ARCHITECTURE|SPECS|TEST_PLAN|IMPACT_ANALYSIS|RELEASE) return 0 ;;
    esac
    erreur "Un document neuf ne se range pas à la racine ($1) : courrier sous 05_correspondances/$1, livrable sous 04_deliverables/$1, travail en cours sous 02_work/$1. Rien n'a été préparé."
}

preparer_un() {
    [ ! -f "$ACCORD/brouillon/$1" ] || { echo "Copie de travail déjà prête : .myprojectos/accord/brouillon/$1"; return 0; }
    mkdir -p "$ACCORD/brouillon/$(dirname -- "$1")" "$ACCORD/avant/$(dirname -- "$1")"
    if [ -f "$P/$1" ]; then
        cp "$P/$1" "$ACCORD/brouillon/$1"
        cp "$P/$1" "$ACCORD/avant/$1"
    else
        : > "$ACCORD/brouillon/$1"
        : > "$ACCORD/avant/$1.absent"
    fi
    echo "Copie de travail prête : .myprojectos/accord/brouillon/$1"
}

preparer() {
    [ "$#" -gt 0 ] || erreur "Nommer au moins un fichier."
    _noms=""
    for _f in "$@"; do
        _f=${_f#./}
        _c=$(canonique "$_f")
        if [ "$_c" != "$_f" ]; then
            case "$_f" in
                */*) ;;
                *) [ ! -f "$P/$_f" ] || erreur "$_f existe à la racine et porte le nom d'une fiche : la fiche est $_c. Le signaler à la personne avant de poursuivre." ;;
            esac
            echo "Fiche : chemin retenu $_c"
        fi
        relatif "$_c" || erreur "Fichier hors de ce que ce script écrit : $_c"
        hors_racine "$_c"
        _noms="$_noms$_c
"
    done
    # Une proposition présentée et non appliquée ne rejoint jamais la suivante à l'insu de la personne.
    if [ -f "$ACCORD/attendu-proposition" ]; then
        _reste=""
        for _f in $(fichiers_prepares); do
            printf '%s' "$_noms" | grep -Fxq -- "$_f" || _reste="$_reste $_f"
        done
        [ -z "$_reste" ] || erreur "Copies d'une proposition déjà composée et non appliquée :$_reste. Les retirer par sh scripts/accord.sh abandonner$_reste, ou les nommer dans preparer si la personne les attend toujours."
    fi
    for _f in $_noms; do preparer_un "$_f"; done
    echo "Modifier seulement ces copies, puis : sh scripts/accord.sh montrer"
}

fichiers_prepares() {
    [ -d "$ACCORD/brouillon" ] || return 0
    (cd "$ACCORD/brouillon" && find . -type f | sed 's#^\./##' | LC_ALL=C sort)
}

# Un fichier neuf se compare au témoin vide posé à la préparation : le bac à sable
# de Claude Code refuse à diff la lecture de /dev/null.
avant_de() { if [ -f "$ACCORD/avant/$1" ]; then printf '%s' "$ACCORD/avant/$1"; else printf '%s' "$ACCORD/avant/$1.absent"; fi; }

verifier_copies() {
    for _f in $(fichiers_prepares); do
        [ -f "$(avant_de "$_f")" ] && continue
        _c=$(canonique "$_f")
        [ "$_c" = "$_f" ] || erreur "La fiche s'écrit dans .myprojectos/accord/brouillon/$_c, pas sous $_f. Y porter le texte, puis sh scripts/accord.sh abandonner $_f."
        erreur "Copie de travail sans préparation : $_f. sh scripts/accord.sh abandonner, puis preparer."
    done
}

numero() {
    {
        fichiers_prepares | while IFS= read -r _f; do
            printf '%s ' "$_f"; cksum < "$ACCORD/brouillon/$_f"
            cksum < "$(avant_de "$_f")"
        done
        cat "$ACCORD/ecartes" 2>/dev/null
    } | cksum | awk '{ print $1 "-" $2 }'
}

verifier_exclusions() {
    for _f in $(fichiers_prepares); do
        fiches_regles "$_f" || continue
        _a=$(ajouts "$(avant_de "$_f")" "$ACCORD/brouillon/$_f") || panne "$_f"
        _r=$(printf '%s\n' "$_a" | filtrer)
        case $? in
            0) ;;
            2) _k=$(printf '%s\n' "$_r" | sed -n 's/^Écarté (valeurs non reproduites) : //p')
               erreur "Donnée exclue dans $_f : $_k. Aucune valeur n'est affichée ni écrite, quel que soit l'accord. Retirer ces phrases de la copie de travail (sh scripts/accord.sh filtrer donne les phrases retenues)." 2 ;;
            *) panne "$_f" ;;
        esac
    done
}

# Le journal ne dit fait que ce qui existe : un identifiant de tâche cité doit
# figurer dans une liste de tâches, copies de travail comprises. Signalé, pas
# bloqué : une entrée peut parler d'une tâche retirée.
# shellcheck disable=SC1112 # apostrophe typographique voulue
verifier_journal() {
    [ -f "$ACCORD/brouillon/CHANGELOG.md" ] || return 0
    _ids=$(ajouts "$(avant_de CHANGELOG.md)" "$ACCORD/brouillon/CHANGELOG.md" |
        LC_ALL=C grep -Eo 'T[0-9]+\.[0-9]+' | LC_ALL=C sort -u)
    [ -n "$_ids" ] || return 0
    _taches=$({ for _f in $(cd "$P" && find . -name TASKS.md ! -path './.myprojectos/*' ! -path './98_configuration/*' | sed 's#^\./##'); do
            if [ -f "$ACCORD/brouillon/$_f" ]; then cat "$ACCORD/brouillon/$_f"; else cat "$P/$_f"; fi
        done; } | LC_ALL=C grep -E '^[[:space:]]*- \[[ xX]\]')
    for _id in $_ids; do
        printf '%s\n' "$_taches" | LC_ALL=C grep -Eq "(^|[^0-9.])$(printf '%s' "$_id" | sed 's/\./\\./')([^0-9]|$)" ||
            printf 'ATTENTION : le journal cite %s, absente de TASKS.md. N’écrire que ce qui est fait : ajouter la tâche dans la même proposition, ou retirer la mention.\n' "$_id" >&2
    done
}

# Fichiers du projet nommés dans un texte, avec ou sans lien. Un nom sans dossier
# est cherché dans les dossiers de travail. Les fichiers de suivi ne comptent pas.
citer() {
    LC_ALL=C tr -c 'A-Za-z0-9_./\n-' '\n' | LC_ALL=C sed 's/^\.\///; s/\.*$//' |
        LC_ALL=C grep -Ei '\.(md|txt|docx|odt|rtf|pdf)$' | awk '!vu[$0]++' |
        while IFS= read -r _t; do
            case "${_t##*/}" in
                PROJECT.md|PROGRESS.md|CHANGELOG.md|TASKS.md|DECISIONS.md|AGENTS.md|CLAUDE.md|PREUVES.md|ECHEANCES.md|CORRESPONDANCES.md|SUJETS.md) continue ;;
            esac
            case "$_t" in /*|*..*|.*|scripts/*|98_configuration/*|97_gouvernance/*|01_context/*) continue ;; esac
            if [ -f "$P/$_t" ]; then printf '%s\n' "$_t"; continue; fi
            case "$_t" in */*) continue ;; esac
            for _d in 00_inbox 02_work 04_deliverables 05_correspondances; do
                [ ! -f "$P/$_d/$_t" ] || printf '%s\n' "$_d/$_t"
            done
        done
}

montrer() {
    _reperes=""
    mkdir -p "$ACCORD"
    rm -f "$ACCORD/attendu-proposition" "$ACCORD/presente-proposition"
    : > "$ACCORD/ecartes"
    while [ "$#" -gt 0 ]; do
        case "$1" in
            --repere) [ "$#" -ge 2 ] || erreur "--repere attend un texte."; _reperes="$_reperes$2
"; shift ;;
            --ecarte) [ "$#" -ge 2 ] || erreur "--ecarte attend un texte."; printf 'Non enregistré : %s\n' "$2" >> "$ACCORD/ecartes"; shift ;;
            *) erreur "Option inconnue : $1" ;;
        esac
        shift
    done
    [ -n "$(fichiers_prepares)" ] || erreur "Rien de préparé : sh scripts/accord.sh preparer <fichier>..."
    verifier_copies
    verifier_exclusions
    activer_fiches
    for _f in $(fichiers_prepares); do
        ! grep -Fqi -- "${_f##*/}" "$ACCORD/ecartes" ||
            erreur "$_f est préparé, donc serait écrit : --ecarte ne le retire pas. Pour l'exclure : sh scripts/accord.sh abandonner $_f, puis relancer montrer."
    done
    while IFS= read -r _r; do
        [ -n "$_r" ] || continue
        _vu=0
        for _f in $(fichiers_prepares); do
            grep -Fq -- "$_r" "$ACCORD/brouillon/$_f" && _vu=1
        done
        for _f in $SUIVI; do
            grep -Fq -- "$_r" "$P/$_f" 2>/dev/null && _vu=1
        done
        [ "$_vu" -eq 1 ] || erreur "Fait donné mais absent mot pour mot de la proposition : « $_r ». L'ajouter à une copie de travail, ou le déclarer par --ecarte."
    done <<EOF_REPERES || panne "repères"
$_reperes
EOF_REPERES
    _corps=""
    for _f in $(fichiers_prepares); do
        differences "$(avant_de "$_f")" "$ACCORD/brouillon/$_f" || panne "$_f"
        _d=$(printf '%s\n' "$_diff" | LC_ALL=C sed -n 's/^> /+ /p; s/^< /- /p') || panne "$_f"
        _d=$(printf '%s\n' "$_d" | LC_ALL=C grep -v '^[+-] [[:space:]]*$')
        [ $? -le 1 ] || panne "$_f"
        if [ -z "$_d" ]; then
            a_ecrire "$_f" || continue
            _d="(lignes vides seulement : aucune ligne de texte ne change)"
        fi
        _corps="${_corps}[$_f]
$_d
"
    done
    [ -n "$_corps" ] || erreur "Aucune différence entre les copies de travail et le projet."
    verifier_journal
    _n=$(numero)
    { echo "$_n"; { printf '%s' "$_corps" | sed 's/^[+-] //'; cat "$ACCORD/ecartes"; } | normaliser; } > "$ACCORD/attendu-proposition"
    if [ -n "${CLAUDECODE:-}" ]; then
        _m=$(protections_absentes) || printf 'ATTENTION : cette proposition ne pourra pas être appliquée.\n%s\n%s\n' "$_m" "$REPARER" >&2
    fi
    echo "PROPOSITION $_n — rien n’est écrit."
    echo "Recopier tout le bloc ci-dessous, mot pour mot, dans la réponse finale du tour, demander l'accord et s'arrêter."
    printf -- '--- bloc à montrer (+ ajouté, - retiré) ---\n%s' "$_corps"
    cat "$ACCORD/ecartes"
    echo "--- fin du bloc ---"
    echo "Après un accord donné ensuite, et seulement alors : sh scripts/accord.sh appliquer --attendu $_n"
}

appliquer() {
    [ "$#" -eq 2 ] && [ "$1" = --attendu ] || erreur "Usage : accord.sh appliquer --attendu <numéro>"
    verifier_copies
    [ -f "$ACCORD/attendu-proposition" ] && [ "$(head -n 1 "$ACCORD/attendu-proposition")" = "$2" ] &&
        [ "$(numero)" = "$2" ] || erreur "La proposition a changé ou n'a pas été montrée par ce numéro. Relancer montrer, présenter, redemander l'accord."
    if [ -n "${CLAUDECODE:-}" ]; then
        _m=$(protections_absentes) || erreur "Protections absentes, rien n'est écrit :
$_m
$REPARER"
        [ "$(cat "$ACCORD/presente-proposition" 2>/dev/null)" = "$2" ] ||
            erreur "Le bloc n'a pas figuré en entier dans une réponse terminée. Le recopier mot pour mot à la personne, demander l'accord, finir le tour. Si le bloc a bien été recopié et reste refusé, les hooks du projet ne tournent pas : dossier non approuvé ou hooks désactivés dans les réglages du client."
    else
        echo "Attention, mode assisté sans verrouillage technique : ce client n'exécute pas les hooks du projet. Rien ne prouve que la proposition a été montrée : l'avoir affichée et avoir reçu l'accord relève de l'assistant."
    fi
    verifier_exclusions
    for _f in $(fichiers_prepares); do
        relatif "$_f" || erreur "Fichier hors de ce que ce script écrit : $_f"
        if [ -f "$ACCORD/avant/$_f.absent" ]; then
            [ ! -e "$P/$_f" ] || erreur "$_f a été créé depuis la préparation : rien n'est écrit. Abandonner puis recommencer."
        else
            cmp -s "$ACCORD/avant/$_f" "$P/$_f" || erreur "$_f a changé depuis la préparation : rien n'est écrit. Abandonner puis recommencer."
        fi
    done
    # Toutes les comparaisons précèdent la première écriture, et chaque fichier à
    # écrire doit avoir son en-tête dans la proposition montrée.
    _ecrire=""
    for _f in $(fichiers_prepares); do
        a_ecrire "$_f" || continue
        grep -Fxq -- "$(printf '[%s]\n' "$_f" | normaliser)" "$ACCORD/attendu-proposition" ||
            erreur "$_f ne figure pas dans la proposition montrée : rien n'est écrit. Relancer montrer."
        [ ! -f "$ACCORD/connu" ] || ajouts "$(avant_de "$_f")" "$ACCORD/brouillon/$_f" >/dev/null || panne "$_f"
        _ecrire="$_ecrire$_f
"
    done
    # Tout préparer à côté avant de remplacer quoi que ce soit.
    for _f in $_ecrire; do
        mkdir -p "$P/$(dirname -- "$_f")" || erreur "Écriture impossible : $_f. Rien n'a été remplacé."
        { [ ! -f "$P/$_f" ] || cp -p "$P/$_f" "$P/$_f.accord.$$"; } &&
            cat "$ACCORD/brouillon/$_f" > "$P/$_f.accord.$$" || {
            find "$P" -name "*.accord.$$" -exec rm -f {} +
            erreur "Écriture impossible : $_f. Rien n'a été remplacé."
        }
    done
    for _f in $_ecrire; do
        [ ! -f "$ACCORD/connu" ] || ajouts "$(avant_de "$_f")" "$ACCORD/brouillon/$_f" >> "$ACCORD/connu"
        mv "$P/$_f.accord.$$" "$P/$_f" || erreur "Écriture interrompue sur $_f : relire les fichiers avant de continuer."
        echo "Écrit : $_f"
    done
    for _f in $_ecrire; do
        titre_fiche "$_f" >/dev/null && grep -q '[^[:space:]]' "$P/$_f" || continue
        if sh "$P/scripts/check-project.sh" --fiches "$P" 2>/dev/null | grep -Fqx -- "Fiche appliquée : $_f — lien présent"; then
            echo "Activée : $_f"
        else
            echo "ATTENTION : $_f est écrite mais n'est pas active. Le dire à la personne et lancer sh scripts/check-project.sh --fiches ."
        fi
    done
    abandonner
}

# Une fiche neuve retirée de la proposition emporte le lien qui l'annonçait.
delier() { # chemin de la fiche
    _b="$ACCORD/brouillon/PROJECT.md"
    [ -f "$_b" ] && [ ! -f "$P/$1" ] && titre_fiche "$1" >/dev/null || return 0
    _sec=0
    grep -q '^## Références de personnalisation' "$ACCORD/avant/PROJECT.md" && _sec=1
    awk -v l="]($1)" -v l2="](./$1)" -v sec="$_sec" '
        index($0, l) || index($0, l2) { next }
        { t[++n] = $0 }
        END {
            for (i = 1; i <= n; i++) {
                if (!sec && t[i] ~ /^## Références de personnalisation[[:space:]]*$/) {
                    for (j = i + 1; j <= n && t[j] ~ /^[[:space:]]*$/; j++) ;
                    if (j > n || t[j] ~ /^## /) {
                        if (m && o[m] ~ /^[[:space:]]*$/ && j > n) m--
                        i = j - 1; continue
                    }
                }
                o[++m] = t[i]
            }
            for (i = 1; i <= m; i++) print o[i]
        }' "$_b" > "$ACCORD/lien" && cat "$ACCORD/lien" > "$_b" && rm -f "$ACCORD/lien" || panne "retrait du lien de la fiche"
    if cmp -s "$_b" "$ACCORD/avant/PROJECT.md"; then
        rm -f "$_b" "$ACCORD/avant/PROJECT.md"
        echo "Retiré aussi : le lien ajouté dans PROJECT.md"
    fi
}

retirer() {
    for _f in "$@"; do
        _f=${_f#./}
        [ -f "$ACCORD/brouillon/$_f" ] || _f=$(canonique "$_f")
        relatif "$_f" && [ -f "$ACCORD/brouillon/$_f" ] || erreur "Aucune copie de travail à retirer : $_f"
        rm -f "$ACCORD/brouillon/$_f" "$ACCORD/avant/$_f" "$ACCORD/avant/$_f.absent"
        echo "Retiré de la proposition : $_f"
        delier "$_f"
    done
    rm -f "$ACCORD/attendu-proposition" "$ACCORD/presente-proposition" "$ACCORD/ecartes"
    echo "Le reste de la proposition est à montrer de nouveau."
}

abandonner() {
    rm -rf "$ACCORD/brouillon" "$ACCORD/avant" "$ACCORD/ecartes" "$ACCORD/attendu-proposition" "$ACCORD/presente-proposition"
}

entetes_entiers() { # attendu ; lit $_lignes
    for _h in $(LC_ALL=C grep -E '^\[[^] ][^]]*\]$' "$1"); do
        printf '%s\n' "$_lignes" | grep -Fxq -- "$_h" || return 1
    done
}

presenter() {
    [ -d "$ACCORD" ] || return 0
    _lignes=$(normaliser)
    _msg=$(printf '%s\n' "$_lignes" | tr '\n' ' ')
    for _sorte in proposition cloture; do
        _a="$ACCORD/attendu-$_sorte"
        [ -f "$_a" ] || continue
        # Dans l'ordre, et chaque occurrence du message ne compte qu'une fois.
        if MSG="$_msg" awk 'BEGIN { m = ENVIRON["MSG"] }
            NR > 1 { i = index(m, $0); if (!i) { ko = 1; exit } m = substr(m, i + length($0)) }
            END { exit ko }' "$_a"; then
            # L'en-tête d'un fichier occupe une ligne à lui seul : réétiqueté, il ne vaut pas.
            [ "$_sorte" = proposition ] && ! entetes_entiers "$_a" && continue
            head -n 1 "$_a" > "$ACCORD/presente-$_sorte"
        fi
    done
}

connaitre() {
    mkdir -p "$ACCORD"
    for _f in $SUIVI; do [ ! -f "$P/$_f" ] || cat "$P/$_f"; done > "$ACCORD/connu"
}

_cmd=${1:-}
[ "$#" -eq 0 ] || shift
case "$_cmd" in
    preparer|montrer|appliquer|connaitre) [ -f "$P/PROJECT.md" ] || erreur "Lancer depuis la racine d'un projet MyProjectOS."; "$_cmd" "$@" ;;
    protections) [ -z "${CLAUDECODE:-}" ] || protections_absentes ;;
    abandonner) if [ "$#" -gt 0 ]; then retirer "$@"; else abandonner; echo "Proposition abandonnée, projet inchangé."; fi ;;
    filtrer) filtrer ;;
    citer) citer ;;
    presenter) presenter ;;
    *) erreur "Usage : accord.sh preparer|montrer|appliquer|abandonner|filtrer|citer" ;;
esac
