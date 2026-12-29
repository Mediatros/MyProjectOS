#!/bin/sh
# close-onboarding.sh — vérifie le cadrage et clôt l'accueil d'un projet MyProjectOS.
# Usage : close-onboarding.sh --check <projet>
#         close-onboarding.sh --apply --attendu <empreinte> <projet>
# --check est en lecture seule. --apply s'emploie seulement après l'accord explicite
# de la personne sur le cadrage relu : l'empreinte prouve que les fichiers n'ont pas
# changé depuis la relecture, elle ne prouve aucun accord.
# Première ligne : PRET | CLOTURE | DEJA_CLOTURE (0), A_COMPLETER (2),
# SANS_ACCUEIL (3), ERREUR (1). Seuls CLOTURE et DEJA_CLOTURE annoncent la fin.
# Écrit uniquement PROGRESS.md et CHANGELOG.md. POSIX sh, sans réseau.

set -u

usage() {
    printf 'ERREUR\nUsage : sh scripts/close-onboarding.sh --check <projet>\n        sh scripts/close-onboarding.sh --apply --attendu <empreinte> <projet>\n'
    exit 1
}

MODE=""
ATTENDU=""
CIBLE=""
while [ "$#" -gt 0 ]; do
    case "$1" in
        --check) [ -z "$MODE" ] || usage; MODE=check ;;
        --apply) [ -z "$MODE" ] || usage; MODE=apply ;;
        --attendu) [ "$#" -ge 2 ] && [ -z "$ATTENDU" ] || usage; ATTENDU=$2; shift ;;
        -*) usage ;;
        *) [ -z "$CIBLE" ] && [ -n "$1" ] || usage; CIBLE=$1 ;;
    esac
    shift
done
[ -n "$MODE" ] && [ -n "$CIBLE" ] || usage
if [ "$MODE" = apply ]; then [ -n "$ATTENDU" ] || usage; else [ -z "$ATTENDU" ] || usage; fi

ICI=$(CDPATH='' cd -- "$(dirname -- "$0")" && pwd)
CONTROLE="$ICI/check-project.sh"
P=$(CDPATH='' cd -- "$CIBLE" 2>/dev/null && pwd -P) || { printf 'ERREUR\nDossier introuvable ou inaccessible : %s\n' "$CIBLE"; exit 1; }
[ -f "$P/PROJECT.md" ] || { printf 'ERREUR\nPas de PROJECT.md dans %s : ce n'\''est pas un projet MyProjectOS.\n' "$P"; exit 1; }
[ -f "$CONTROLE" ] || { printf 'ERREUR\ncheck-project.sh absent à côté de ce script. Relancer la mise à jour de la méthode.\n'; exit 1; }

VERROU="$P/.myprojectos/cloture.encours"
TMP=""
PRIS=0
GARDER=0
nettoyer() {
    [ -z "$TMP" ] || rm -rf "$TMP"
    rm -f "$P/PROGRESS.md.cloture.$$" "$P/CHANGELOG.md.cloture.$$"
    # Un verrou laissé en place signale une clôture interrompue à reprendre.
    if [ "$PRIS" -eq 1 ] && [ "$GARDER" -eq 0 ]; then rm -rf "$VERROU"; fi
}
trap nettoyer EXIT
trap 'exit 1' INT TERM HUP
TMP=$(mktemp -d 2>/dev/null || mktemp -d -t myprojectos-cloture) || { printf 'ERREUR\nDossier temporaire impossible à créer.\n'; exit 1; }
OBSTACLES="$TMP/obstacles"
: > "$OBSTACLES"

obstacle() { printf -- '- %s : %s. Correction : %s.\n' "$1" "$2" "$3" >> "$OBSTACLES"; }
sortir() { printf '%s\n' "$1"; shift; for _l in "$@"; do printf '%s\n' "$_l"; done; }
erreur() { sortir ERREUR "$@"; exit 1; }
a_completer() { sortir A_COMPLETER; cat "$OBSTACLES"; echo "Rien n'a été clôturé. Corriger, présenter la version corrigée, puis relancer --check."; exit 2; }

entete() {
    awk -v k="$1" '
        { sub(/\r$/, "") }
        NR == 1 { if ($0 != "---") exit; next }
        $0 == "---" { exit }
        index($0, k ":") == 1 { v = substr($0, length(k) + 2); sub(/^[[:space:]]+/, "", v); sub(/[[:space:]]+$/, "", v); print v; exit }
    ' "$P/PROGRESS.md"
}

# Lignes d'une section « ## Titre », hors blocs de code.
section() {
    awk -v titre="## $2" '
        { sub(/[[:space:]]+$/, "") }
        /^ *(```|~~~)/ { d = substr($1, 1, 3); if (!code) code = d; else if (code == d) code = ""; next }
        code { next }
        /^## / { dans = ($0 == titre); next }
        dans
    ' "$P/$1"
}
a_titre() {
    awk -v titre="## $2" '
        { sub(/[[:space:]]+$/, "") }
        /^ *(```|~~~)/ { d = substr($1, 1, 3); if (!code) code = d; else if (code == d) code = ""; next }
        !code && $0 == titre { vu = 1 }
        END { exit !vu }
    ' "$P/$1"
}

trace() { grep -E "^<!-- accueil:cloture tache=[^ ]+ empreinte=$1 chg=[^ ]+ -->\$" "$P/CHANGELOG.md" 2>/dev/null; }

# --- Cadrage : tâche, rubriques, livrables --------------------------------------
TACHE=""
LIVRABLES="$TMP/livrables"
: > "$LIVRABLES"

controle_tache() {
    section TASKS.md "En cours" > "$TMP/encours"
    _n=$(grep -c '^- \[ \] ' "$TMP/encours")
    if [ "$_n" -ne 1 ]; then
        obstacle TASKS.md "$_n tâche(s) ouverte(s) sous « En cours »" "garder une seule tâche active"
        return
    fi
    awk '/^- \[ \] / { dans = 1; print; next } /^- / { dans = 0 } dans' "$TMP/encours" > "$TMP/tache"
    TACHE=$(sed -n '1s/^- \[ \] \(\*\*\)\{0,1\}\(T[0-9-][A-Za-z0-9.-]*\).*/\2/p' "$TMP/tache" | sed 's/[.-]*$//')
    case "$TACHE" in *[0-9]*) ;; *) TACHE="" ;; esac
    [ -n "$TACHE" ] || obstacle TASKS.md "la tâche active n'a pas d'identifiant" "l'écrire « - [ ] **T1.1** action »"
    # « Critère : », « Critère de réussite — », « Critère d'acceptation : », espace insécable comprise.
    grep -Eqi 'crit(è|È|e)res?[^.]{0,40}(:|—|–| -)' "$TMP/tache" ||
        obstacle TASKS.md "la tâche active n'a pas de critère de réussite" "ajouter « Critère de réussite : … » dans la tâche"
    if grep -q '<[^>]*[[:space:]][^>]*>' "$TMP/tache" && ! grep -q '](<' "$TMP/tache"; then
        obstacle TASKS.md "la tâche active contient encore un texte d'exemple" "remplacer le texte entre chevrons"
    fi
    if [ -n "$TACHE" ]; then
        _action=$(entete prochaine_action)
        printf '%s\n' "$_action" | awk -v id="$TACHE" '
            { n = split($0, m, /[^A-Za-z0-9.-]+/); for (i = 1; i <= n; i++) { t = m[i]; sub(/[.-]+$/, "", t); if (t == id) ok = 1 } }
            END { exit !ok }' ||
            obstacle PROGRESS.md "prochaine_action ne cite pas $TACHE" "commencer prochaine_action par « $TACHE »"
    fi
}

controle_projet() {
    _reconnus=0
    for _t in "Pourquoi ce projet existe" "Périmètre" "Critères de réussite"; do
        if a_titre PROJECT.md "$_t"; then _reconnus=$((_reconnus + 1)); fi
    done
    # Un plan personnalisé ne reçoit pas de rubriques imposées.
    [ "$_reconnus" -ge 2 ] || { echo "Note : PROJECT.md a un plan personnalisé, ses rubriques sont à relire sans contrôle automatique." >> "$TMP/notes"; return; }
    for _t in "Pourquoi ce projet existe" "Périmètre" "Critères de réussite"; do
        if ! a_titre PROJECT.md "$_t"; then
            obstacle PROJECT.md "rubrique « $_t » absente" "la rétablir avec les faits validés"
            continue
        fi
        section PROJECT.md "$_t" > "$TMP/rubrique"
        if grep -Eq '^[[:space:]]*([-*]|[0-9]+\.)?[[:space:]]*<[^>]+>[[:space:]]*$' "$TMP/rubrique"; then
            obstacle PROJECT.md "texte d'exemple restant sous « $_t »" "le remplacer par un fait validé ou retirer la ligne inutile"
        elif ! grep -Ev '^[[:space:]]*$|^\*\*(Inclus|Exclus)\*\*[[:space:]]*$|^Le projet est réussi quand[[:space:]]*:?[[:space:]]*$' "$TMP/rubrique" | grep -q .; then
            obstacle PROJECT.md "rubrique « $_t » vide" "la remplir avec les faits validés"
        fi
    done
}

# Chemin réel d'un fichier, liens symboliques suivis.
reel() {
    _f=$1
    _k=0
    while [ -L "$_f" ]; do
        _k=$((_k + 1))
        [ "$_k" -le 20 ] || return 1
        _l=$(readlink "$_f") || return 1
        case "$_l" in /*) _f=$_l ;; *) _f=$(dirname -- "$_f")/$_l ;; esac
    done
    _d=$(CDPATH='' cd -- "$(dirname -- "$_f")" 2>/dev/null && pwd -P) || return 1
    printf '%s/%s' "$_d" "$(basename -- "$_f")"
}

controle_livrables() {
    [ -f "$TMP/tache" ] || return 0
    # Cibles des liens Markdown : [texte](cible) et [texte](<cible avec espaces>).
    awk '{
        s = $0
        while ((i = index(s, "](")) > 0) {
            s = substr(s, i + 2)
            if (substr(s, 1, 1) == "<") { j = index(s, ">"); if (j) print substr(s, 2, j - 2) }
            else {
                p = 0
                for (j = 1; j <= length(s); j++) {
                    c = substr(s, j, 1)
                    if (c == "(") p++
                    else if (c == ")") { if (!p) break; p-- }
                }
                if (j <= length(s)) print substr(s, 1, j - 1)
            }
        }
    }' "$TMP/tache" > "$TMP/liens"
    while IFS= read -r _c; do
        case "$_c" in ''|'#'*|*://*|mailto:*) continue ;; esac
        _c=${_c%%#*}
        _c=$(printf '%s' "$_c" | sed 's/%20/ /g')
        case "$_c" in
            /*) obstacle TASKS.md "lien absolu « $_c »" "utiliser un chemin relatif au projet"; continue ;;
        esac
        if [ ! -f "$P/$_c" ]; then
            obstacle TASKS.md "livrable introuvable « $_c »" "enregistrer le fichier ou corriger le lien"
            continue
        fi
        _r=$(reel "$P/$_c") || _r=""
        case "$_r" in
            "$P"/*) ;;
            *) obstacle TASKS.md "le livrable « $_c » sort du projet" "le ranger dans le projet"; continue ;;
        esac
        if [ ! -r "$P/$_c" ]; then
            obstacle "$_c" "livrable illisible" "rétablir le droit de lecture"
        elif ! grep -q '[^[:space:]]' "$P/$_c"; then
            obstacle "$_c" "livrable vide" "y enregistrer le contenu relu"
        else
            printf '%s\n' "$_c" >> "$LIVRABLES"
        fi
    done < "$TMP/liens"
}

empreinte() {
    {
        for _f in PROJECT.md PROGRESS.md TASKS.md; do printf '%s ' "$_f"; cksum < "$P/$_f"; done
        while IFS= read -r _f; do printf '%s ' "$_f"; cksum < "$P/$_f"; done < "$LIVRABLES"
    } | cksum | awk '{ print $1 "-" $2 }'
}

controle_complet() {
    : > "$OBSTACLES"
    : > "$TMP/notes"
    : > "$LIVRABLES"
    rm -f "$TMP/tache"
    TACHE=""
    for _f in PROJECT PROGRESS CHANGELOG TASKS DECISIONS; do
        [ -f "$P/$_f.md" ] && [ -r "$P/$_f.md" ] || obstacle "$_f.md" "fichier absent ou illisible" "le rétablir"
    done
    [ -s "$OBSTACLES" ] && return
    sh "$CONTROLE" "$P" > "$TMP/controle" 2>&1 || true
    grep -q '^Bilan :' "$TMP/controle" || obstacle check-project.sh "le contrôle du projet ne s'est pas terminé" "l'exécuter seul et lire son message"
    sed -n 's/^ *\[X\] *//p' "$TMP/controle" | while IFS= read -r _l; do obstacle check-project.sh "$_l" "corriger ce point bloquant"; done
    controle_projet
    controle_tache
    controle_livrables
}

resumer_selection() {
    printf 'Tâche : %s\n' "$(sed -n '1s/^- \[ \] //p' "$TMP/tache")"
    if [ -s "$LIVRABLES" ]; then
        echo "Livrables liés :"
        sed 's/^/- /' "$LIVRABLES"
    else
        echo "Livrables liés : aucun livrable lié. Si la suite demande de relire un texte, le lier dans la tâche."
    fi
    cat "$TMP/notes"
    sed -n 's/^ *\[!\] */Avertissement : /p' "$TMP/controle"
}

# Notes de reprise consignées avec la clôture portant cette empreinte.
notes_tracees() {
    awk -v m=" empreinte=$1 " '
        /^### / { note = "" }
        index($0, "- Notes de reprise à la clôture : ") == 1 { note = $0; sub(/^- Notes de reprise à la clôture : /, "", note) }
        index($0, "<!-- accueil:cloture ") == 1 && index($0, m) { print note; exit }
    ' "$P/CHANGELOG.md"
}

# Reports et refus : notes d'accueil et tout le corps de PROGRESS.md (hors en-tête,
# citations du gabarit, exemples et commentaires).
outils() {
    {
        printf '%s\n' "$1"
        awk '
            NR == 1 && $0 == "---" { fm = 1; next }
            fm { if ($0 == "---") fm = 0; next }
            /^ *(```|~~~)/ { d = substr($1, 1, 3); if (!code) code = d; else if (code == d) code = ""; next }
            code || /^(>|#|<!--)/ || /\*\*Accueil\*\*/ { next }
            { print }
        ' "$P/PROGRESS.md" | sed 's/^[[:space:]]*\([-*]\|[0-9]*\.\) //;s/^[[:space:]]*[-*] //' | grep -v '^<.*>[[:space:]]*$'
    } | awk '{ gsub(/\. +/, ".\n"); print }' |
        grep -Ei 'report|refus|plus tard|différ|synchro|ne (pas|plus) (me )?propos' |
        sed 's/^[[:space:]]*//;s/[.[:space:]]*$//' | awk '!vu[$0]++ { if (n++) printf " ; "; printf "%s", $0 }'
}

# Ce que la personne va valider, côte à côte : l'écart entre deux fichiers doit se voir.
comparer() {
    echo "À comparer avant de demander l'accord :"
    for _t in "PROJECT.md|Pourquoi ce projet existe" "PROJECT.md|Objectifs" "PROJECT.md|Critères de réussite" "PROGRESS.md|Objectif du projet"; do
        _f=${_t%%|*}; _s=${_t#*|}
        section "$_f" "$_s" | grep -v '^[[:space:]]*$' | grep -v '<[^>]*>[[:space:]]*$' > "$TMP/extrait" || true
        [ -s "$TMP/extrait" ] || continue
        printf '[%s, %s]\n' "$_f" "$_s"
        sed 's/^/  /' "$TMP/extrait"
    done
    printf '[TASKS.md, tâche active]\n'
    sed 's/^/  /' "$TMP/tache"
    while IFS= read -r _f; do
        printf '[%s]\n' "$_f"
        case "$_f" in
            *.md|*.txt) grep -v '^[[:space:]]*$' "$P/$_f" | head -n 30 | sed 's/^/  /' ;;
            *) echo "  (à ouvrir : contenu non affiché)" ;;
        esac
    done < "$LIVRABLES"
    _o=$(outils "$1")
    printf 'Outils : %s\n' "${_o:-aucun report ni refus repéré dans le suivi}"
}

bilan() {
    _w=$(grep -c '^ *\[!\]' "$TMP/controle")
    echo
    echo "Bilan à restituer tel quel :"
    if [ "$_w" -eq 0 ]; then echo "- **Installation** — Contrôles locaux réussis."
    else echo "- **Installation** — Contrôles locaux réussis, avec $_w avertissement(s)."; fi
    if [ -s "$LIVRABLES" ]; then
        printf -- '- **Cadrage** — Validé et enregistré. Livrable : %s\n' "$(awk 'NR > 1 { printf " " } { printf "[%s](<%s>)", $0, $0 }' "$LIVRABLES")"
    else
        echo "- **Cadrage** — Validé et enregistré. Aucun livrable lié."
    fi
    _o=$(outils "$1")
    printf -- '- **Outils** — %s.\n' "${_o:-Aucun report ni refus repéré dans le suivi}"
    printf -- '- **Prochaine action** — %s\n' "$(entete prochaine_action)"
}

# --- État de l'accueil -----------------------------------------------------------
lire_etat() {
    _rc=0
    CLOTURE_DIAGNOSTIC=1 sh "$CONTROLE" --accueil "$P" > "$TMP/etat" 2>&1 || _rc=$?
    _p=$(head -n 1 "$TMP/etat")
    case "$_p" in
        "Aucun accueil en cours."*) ETAT=normal ;;
        "En cours — "*) ETAT=actif; LIGNE=${_p#En cours — } ;;
        "À choisir — "*) ETAT=choix ;;
        *) ETAT=ambigu ;;
    esac
}

# Verrou présent : une autre clôture tourne, ou une précédente a été interrompue.
INTERROMPUE=""
CHG_PRECEDENT=""
if [ -d "$VERROU" ]; then
    _pid=$(sed -n 's/^pid=//p' "$VERROU/etat" 2>/dev/null)
    _hote=$(sed -n 's/^hote=//p' "$VERROU/etat" 2>/dev/null)
    if [ -z "$_pid" ]; then
        # Verrou tout juste créé, ou interrompu avant d'avoir noté son processus.
        sleep 2
        _pid=$(sed -n 's/^pid=//p' "$VERROU/etat" 2>/dev/null)
        _hote=$(sed -n 's/^hote=//p' "$VERROU/etat" 2>/dev/null)
    fi
    if [ -n "$_pid" ] && { [ "$_hote" != "$(uname -n)" ] || kill -0 "$_pid" 2>/dev/null; }; then
        erreur "Une clôture est en cours (processus $_pid sur $_hote). Attendre puis relancer." \
            "Si ce processus n'existe plus, supprimer le dossier .myprojectos/cloture.encours après vérification."
    fi
    INTERROMPUE=$(sed -n 's/^empreinte=//p' "$VERROU/etat" 2>/dev/null)
    CHG_PRECEDENT=$(sed -n 's/^chg=//p' "$VERROU/etat" 2>/dev/null)
fi

lire_etat
case "$ETAT" in
    ambigu) sed 's/^/- /' "$TMP/etat" >> "$OBSTACLES"; a_completer ;;
    choix) obstacle PROGRESS.md "le parcours n'est pas encore choisi" "poser le choix rapide ou guidé"; a_completer ;;
    normal)
        if [ -n "$INTERROMPUE" ]; then
            if [ "$MODE" = check ] || [ "$ATTENDU" != "$INTERROMPUE" ]; then
                erreur "Clôture interrompue après le retrait de la ligne Accueil." \
                    "Reprendre avec : sh scripts/close-onboarding.sh --apply --attendu $INTERROMPUE ."
            fi
            # Reprise : ne reste qu'à vérifier la trace puis lever le verrou.
            PRIS=1
            GARDER=1
            trace "$INTERROMPUE" >/dev/null || erreur "La trace de clôture manque dans CHANGELOG.md." \
                "Vérifier PROGRESS.md et CHANGELOG.md avec la personne, puis supprimer .myprojectos/cloture.encours."
            controle_complet
            [ -s "$OBSTACLES" ] && { sortir ERREUR "Clôture écrite mais contrôles en échec :"; cat "$OBSTACLES"; exit 1; }
            GARDER=0
            sortir CLOTURE "Clôture interrompue terminée."
            bilan "$(notes_tracees "$INTERROMPUE")"
            exit 0
        fi
        if [ "$MODE" = apply ]; then _trace=$(trace "$ATTENDU"); else _trace=$(trace '[^ ]+'); fi
        [ -n "$_trace" ] || { sortir SANS_ACCUEIL "Aucun accueil en cours, aucune clôture à faire. Reprise normale du projet."; exit 3; }
        controle_complet
        if [ -s "$OBSTACLES" ]; then
            echo "A_COMPLETER"
            echo "La clôture est enregistrée, mais le dossier a changé depuis et ne passe plus les contrôles :"
            cat "$OBSTACLES"
            exit 2
        fi
        _trace=$(printf '%s\n' "$_trace" | tail -n 1 | sed 's/.* empreinte=\([^ ]*\) .*/\1/')
        sortir DEJA_CLOTURE "Cette clôture est déjà enregistrée. Rien n'a été modifié."
        bilan "$(notes_tracees "$_trace")"
        exit 0 ;;
esac

# --- Accueil ouvert --------------------------------------------------------------
controle_complet
[ -s "$OBSTACLES" ] && a_completer
E=$(empreinte)
ORIGINE=${LIGNE%% |*}
_reste=${LIGNE#* | }
PARCOURS=${_reste%% |*}
NOTE=${_reste#* | }

if [ "$MODE" = check ]; then
    sortir PRET "L'accueil est encore ouvert. Aucune écriture."
    [ -z "$INTERROMPUE" ] || echo "Une clôture précédente a été interrompue : la commande ci-dessous la termine."
    resumer_selection
    echo
    comparer "$NOTE"
    echo
    echo "Relire PROJECT.md, la tâche et les livrables, comparer les faits, le résultat et l'objet, puis demander l'accord."
    echo "Après accord explicite seulement : sh scripts/close-onboarding.sh --apply --attendu $E ."
    exit 0
fi

changement() {
    sortir A_COMPLETER "Les fichiers ont changé depuis la relecture : rien n'a été clôturé." \
        "Relancer --check, présenter la différence et redemander l'accord."
    exit 2
}
[ "$E" = "$ATTENDU" ] || changement

mkdir -p "$P/.myprojectos" 2>/dev/null || erreur "Impossible d'écrire dans le projet."
if [ -n "$INTERROMPUE$CHG_PRECEDENT" ] || [ -d "$VERROU" ]; then
    mv "$VERROU" "$TMP/ancien-verrou" 2>/dev/null || erreur "Une autre clôture vient de reprendre la main. Relancer --check."
fi
mkdir "$VERROU" 2>/dev/null || erreur "Une autre clôture est en cours, ou le projet n'est pas accessible en écriture. Relancer --check."
PRIS=1
noter_verrou() {
    printf 'pid=%s\nhote=%s\nempreinte=%s\nchg=%s\n' "$$" "$(uname -n)" "$E" "$1" > "$VERROU/etat"
}
noter_verrou "$CHG_PRECEDENT"

# Une entrée déjà écrite par la clôture interrompue est reprise, jamais doublée.
DEJA_ECRITE=0
if [ -n "$CHG_PRECEDENT" ] && grep -Eq "^<!-- accueil:cloture .* chg=$CHG_PRECEDENT -->\$" "$P/CHANGELOG.md"; then
    DEJA_ECRITE=1
    CHG=$CHG_PRECEDENT
else
    # Heure réelle : si la minute est déjà prise, attendre la suivante.
    while :; do
        CHG=$(date '+CHG-%Y%m%d-%H%M')
        grep -q "^### $CHG " "$P/CHANGELOG.md" || break
        sleep 5
    done
fi
noter_verrou "$CHG"
# L'entrée existe déjà : garder le verrou pour ne jamais la doubler.
[ "$DEJA_ECRITE" -eq 0 ] || GARDER=1

controle_complet
[ -s "$OBSTACLES" ] && a_completer
[ "$(empreinte)" = "$ATTENDU" ] || changement

# Préparer les deux fichiers avant de remplacer quoi que ce soit.
NC="$P/CHANGELOG.md.cloture.$$"
NP="$P/PROGRESS.md.cloture.$$"
cp -p "$P/CHANGELOG.md" "$NC" 2>/dev/null && cp -p "$P/PROGRESS.md" "$NP" 2>/dev/null || erreur "Impossible de préparer les écritures (droits ou espace disque)."
cp "$P/CHANGELOG.md" "$TMP/journal-lu"
MARQUE="<!-- accueil:cloture tache=$TACHE empreinte=$E chg=$CHG -->"
if [ "$DEJA_ECRITE" -eq 1 ]; then
    awk -v c=" chg=$CHG -->" -v m="$MARQUE" 'index($0, "<!-- accueil:cloture ") == 1 && index($0, c) { print m; next } { print }' "$TMP/journal-lu" > "$NC"
else
    {
        printf '### %s — Cadrage validé et accueil clos\n\n' "$CHG"
        printf -- '- Origine : %s. Parcours : %s. Tâche active : %s.\n' "$ORIGINE" "$PARCOURS" "$TACHE"
        printf -- '- Notes de reprise à la clôture : %s\n' "$NOTE"
        printf '%s\n\n' "$MARQUE"
    } > "$TMP/entree"
    # Avant la première entrée réelle, hors blocs de code ; sinon à la fin.
    awk -v entree="$TMP/entree" '
        function poser(   l) { while ((getline l < entree) > 0) print l; fait = 1 }
        /^ *(```|~~~)/ { d = substr($1, 1, 3); if (!code) code = d; else if (code == d) code = "" }
        !code && !fait && /^### CHG-/ { poser() }
        { print }
        END { if (!fait) { print ""; poser() } }
    ' "$TMP/journal-lu" > "$NC"
fi
awk -v jour="$(date +%F)" '
    { brut = $0; sub(/[[:space:]]+$/, "") }
    NR == 1 && $0 == "---" { fm = 1; print brut; next }
    fm && $0 == "---" { fm = 0; print brut; next }
    fm && /^derniere_maj:/ { print "derniere_maj: " jour; next }
    /^ *(```|~~~)/ { d = substr($1, 1, 3); if (!code) code = d; else if (code == d) code = "" }
    !code && /^## / { actif = ($0 == "## Travail en cours") }
    !code && actif && /^- \*\*Accueil\*\* —/ { next }
    { print brut }
' "$P/PROGRESS.md" > "$NP"

# Ne jamais écraser une édition concurrente.
[ "$(empreinte)" = "$ATTENDU" ] && cmp -s "$TMP/journal-lu" "$P/CHANGELOG.md" || changement
GARDER=1
mv "$NC" "$P/CHANGELOG.md" || erreur "Écriture de CHANGELOG.md impossible. Relancer la même commande."
mv "$NP" "$P/PROGRESS.md" || erreur "Écriture de PROGRESS.md impossible. L'accueil reste ouvert, relancer la même commande."

lire_etat
[ "$ETAT" = normal ] || erreur "La ligne Accueil est encore présente après écriture. Relancer --check."
[ "$(trace "$E" | wc -l | tr -d ' ')" = 1 ] || erreur "Trace de clôture absente ou en double dans CHANGELOG.md."
controle_complet
[ -s "$OBSTACLES" ] && { sortir ERREUR "Clôture écrite mais contrôles en échec. Corriger puis relancer : sh scripts/close-onboarding.sh --apply --attendu $E ."; cat "$OBSTACLES"; exit 1; }
GARDER=0
sortir CLOTURE "Cadrage validé, accueil clos ($CHG)."
bilan "$NOTE"
