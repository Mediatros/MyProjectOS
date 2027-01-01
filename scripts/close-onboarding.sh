#!/bin/sh
# close-onboarding.sh — vérifie le cadrage et clôt l'accueil d'un projet MyProjectOS.
# Usage : close-onboarding.sh --check <projet>
#         close-onboarding.sh --apply --attendu <empreinte> <projet>
#         close-onboarding.sh --parcours rapide|guidé <projet>
#         close-onboarding.sh --pause <point de reprise> [--parcours rapide|guidé] <projet>
# --check ne modifie pas le projet (sous Claude Code, il note la synthèse attendue
# sous .myprojectos/accord/). --apply s'emploie seulement après l'accord explicite
# de la personne sur le cadrage relu : l'empreinte prouve que les fichiers n'ont pas
# changé depuis la relecture, elle ne prouve aucun accord.
# --parcours seul est une écriture technique : le parcours, rien d'autre.
# --pause n'écrit rien dans le projet : le point de reprise est un texte, il est
# préparé dans la copie de travail d'accord.sh pour être montré puis accepté.
# L'empreinte couvre aussi les fiches de personnalisation reconnues et les
# références directes de PROJECT.md.
# Première ligne : PRET | CLOTURE | DEJA_CLOTURE | PAUSE (0), A_COMPLETER (2),
# SANS_ACCUEIL (3), ERREUR (1). Seuls CLOTURE et DEJA_CLOTURE annoncent la fin.
# Écrit uniquement PROGRESS.md et CHANGELOG.md (--parcours : PROGRESS.md seul).
# POSIX sh, sans réseau.

set -u

usage() {
    printf 'ERREUR\nUsage : sh scripts/close-onboarding.sh --check <projet>\n        sh scripts/close-onboarding.sh --apply --attendu <empreinte> <projet>\n        sh scripts/close-onboarding.sh --parcours rapide|guidé <projet>\n       sh scripts/close-onboarding.sh --pause <point de reprise> [--parcours rapide|guidé] <projet>\n'
    exit 1
}

MODE=""
ATTENDU=""
CIBLE=""
NOTE_PAUSE=""
PARCOURS_DEMANDE=""
while [ "$#" -gt 0 ]; do
    case "$1" in
        --check) [ -z "$MODE" ] || usage; MODE=check ;;
        --apply) [ -z "$MODE" ] || usage; MODE=apply ;;
        --pause) [ -z "$MODE" ] && [ "$#" -ge 2 ] || usage; MODE=pause; NOTE_PAUSE=$2; shift ;;
        --parcours) [ "$#" -ge 2 ] && [ -z "$PARCOURS_DEMANDE" ] || usage; PARCOURS_DEMANDE=$2; shift ;;
        --attendu) [ "$#" -ge 2 ] && [ -z "$ATTENDU" ] || usage; ATTENDU=$2; shift ;;
        -*) usage ;;
        *) [ -z "$CIBLE" ] && [ -n "$1" ] || usage; CIBLE=$1 ;;
    esac
    shift
done
[ -n "$MODE" ] || [ -z "$PARCOURS_DEMANDE" ] || MODE=parcours
[ -n "$MODE" ] && [ -n "$CIBLE" ] || usage
if [ "$MODE" = apply ]; then [ -n "$ATTENDU" ] || usage; else [ -z "$ATTENDU" ] || usage; fi
case "$PARCOURS_DEMANDE" in '') ;; rapide|guidé) [ "$MODE" = pause ] || [ "$MODE" = parcours ] || usage ;; *) usage ;; esac

ICI=$(CDPATH='' cd -- "$(dirname -- "$0")" && pwd)
CONTROLE="$ICI/check-project.sh"
P=$(CDPATH='' cd -- "$CIBLE" 2>/dev/null && pwd -P) || { printf 'ERREUR\nDossier introuvable ou inaccessible : %s\n' "$CIBLE"; exit 1; }
[ -f "$P/PROJECT.md" ] || { printf 'ERREUR\nPas de PROJECT.md dans %s : ce n'\''est pas un projet MyProjectOS.\n' "$P"; exit 1; }
[ -f "$CONTROLE" ] || { printf 'ERREUR\ncheck-project.sh absent à côté de ce script. Relancer la mise à jour de la méthode.\n'; exit 1; }
_hors=$(sh "$CONTROLE" --perimetre "$P" 2>&1) || { printf 'ERREUR\n%s\nRien n'\''a été modifié.\n' "$_hors"; exit 1; }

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
_base=${TMPDIR:-/tmp}
TMP=$(mktemp -d "${_base%/}/myprojectos-cloture.XXXXXXXX" 2>/dev/null) || { printf 'ERREUR\nDossier temporaire impossible à créer sous %s. Rien n'\''a été modifié.\n' "$_base"; exit 1; }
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
    _d=$(CDPATH='' cd -P -- "$(dirname -- "$_f")" 2>/dev/null && pwd -P) || return 1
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
    # Un fichier nommé sans lien, dans la tâche ou dans le point de reprise, est
    # un livrable comme un autre : son texte figure dans la synthèse.
    [ -f "$ICI/accord.sh" ] || return 0
    # Accueil clos : le point de reprise n'est plus que dans le journal.
    { cat "$TMP/tache"; grep '^- \*\*Accueil\*\* —' "$P/PROGRESS.md" ||
        awk 'index($0, "- Notes de reprise à la clôture : ") == 1 { print; exit }' "$P/CHANGELOG.md"; } |
        (cd "$P" && sh "$ICI/accord.sh" citer) > "$TMP/cites"
    while IFS= read -r _c; do
        _r=$(reel "$P/$_c") || continue
        case "$_r" in "$P"/*) ;; *) continue ;; esac
        [ -r "$P/$_c" ] && grep -q '[^[:space:]]' "$P/$_c" && ! grep -Fqx -- "$_c" "$LIVRABLES" && printf '%s\n' "$_c" >> "$LIVRABLES"
    done < "$TMP/cites"
}

# Brouillons enregistrés qu'aucun lien ne désigne : la personne doit les voir
# avant de valider une clôture « sans livrable ».
non_lies() {
    [ ! -s "$LIVRABLES" ] || return 0
    (cd "$P" && find 00_inbox 02_work 04_deliverables 05_correspondances -type f \( -name '*.md' -o -name '*.txt' -o -name '*.docx' \) ! -name README.md 2>/dev/null | LC_ALL=C sort)
}

# Sources de personnalisation : fiches reconnues et références directes. Remplit
# $TMP/sources (chemins réels, relatifs, triés) et $TMP/sources-ko. Relu à chaque
# appel : une fiche apparue ou disparue depuis l'aperçu doit se voir.
lister_sources() {
    : > "$TMP/sources"
    : > "$TMP/sources-ko"
    sh "$CONTROLE" --sources "$P" > "$TMP/declarees" 2>/dev/null || echo "liste des références illisible" >> "$TMP/sources-ko"
    while IFS= read -r _c; do
        case "$_c" in
            '') continue ;;
            /*) echo "une référence de personnalisation est un chemin absolu" >> "$TMP/sources-ko"; continue ;;
        esac
        _r=$(reel "$P/$_c") || _r=""
        case "$_r" in
            "$P"/*) ;;
            '') echo "une référence de personnalisation est introuvable ou n'est pas un fichier" >> "$TMP/sources-ko"; continue ;;
            *) echo "une référence de personnalisation sort du projet" >> "$TMP/sources-ko"; continue ;;
        esac
        if [ ! -f "$P/$_c" ]; then echo "une référence de personnalisation est introuvable ou n'est pas un fichier" >> "$TMP/sources-ko"; continue; fi
        if [ ! -r "$P/$_c" ]; then echo "une référence de personnalisation est illisible" >> "$TMP/sources-ko"
        elif ! grep -q '[^[:space:]]' "$P/$_c"; then echo "une référence de personnalisation est vide" >> "$TMP/sources-ko"
        else printf '%s\n' "${_r#"$P"/}" >> "$TMP/sources"
        fi
    done < "$TMP/declarees"
    LC_ALL=C sort -u "$TMP/sources" -o "$TMP/sources"
}

decisions() {
    awk '
        /^ *(```|~~~)/ { d = substr($1, 1, 3); if (!code) code = d; else if (code == d) code = ""; next }
        /<!--/ && !/-->/ { com = 1 } com { if (/-->/) com = 0; next }
        !code && /^### DEC-[0-9]/
    ' "$P/DECISIONS.md"
}

empreinte() {
    lister_sources
    {
        for _f in PROJECT.md PROGRESS.md TASKS.md; do printf '%s ' "$_f"; cksum < "$P/$_f"; done
        while IFS= read -r _f; do printf '%s ' "$_f"; cksum < "$P/$_f"; done < "$LIVRABLES"
        # Sans source, le flux reste celui d'un projet sans personnalisation.
        while IFS= read -r _f; do
            grep -Fqx -- "$_f" "$LIVRABLES" || { printf '%s ' "$_f"; cksum < "$P/$_f"; }
        done < "$TMP/sources"
        cat "$TMP/sources-ko"
        non_lies
        if [ -n "$(decisions)" ]; then printf 'DECISIONS.md '; cksum < "$P/DECISIONS.md"; fi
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
    # Accueil ouvert seulement : un projet déjà clos garde sa clôture.
    if [ "${ETAT:-}" = actif ]; then
        controle_sources
        controle_etat
        controle_coherence
    fi
}

# Tâches ouvertes autres que la tâche active, hors textes d'exemple.
taches_en_attente() {
    { section TASKS.md "À faire"; section TASKS.md "En cours"; } |
        grep -E '^[[:space:]]*- \[ \] ' | grep -v '<[^>]*>[[:space:]]*$' |
        grep -Fvx -f "$TMP/tache-ou-vide"
}

# Une action écartée du périmètre ne doit pas être demandée ailleurs. Seules
# les familles ci-dessous sont reconnues : ce n'est pas un contrôle du sens.
controle_coherence() {
    cat "$TMP/tache" > "$TMP/tache-ou-vide" 2>/dev/null || : > "$TMP/tache-ou-vide"
    section PROJECT.md "Périmètre" | awk '
        { l = $0; gsub(/[*_]/, "", l); sub(/^[[:space:]]*([-+]|[0-9]+\.)?[[:space:]]*/, "", l) }
        l ~ /^(Inclus|Dans le périmètre)/ { x = 0; print l > "/dev/stderr"; next }
        l ~ /^(Exclus|Exclu|Hors périmètre|Hors champ)/ { x = 1; print l; next }
        x { print l; next }
        { print l > "/dev/stderr" }
    ' > "$TMP/exclus" 2> "$TMP/inclus"
    {
        sed 's/^/périmètre : /' "$TMP/inclus"
        section PROJECT.md "Objectifs" | sed 's/^/objectifs : /'
        section PROJECT.md "Critères de réussite" | sed 's/^/critères de réussite : /'
        [ ! -f "$TMP/tache" ] || sed 's/^/tâche active : /' "$TMP/tache"
        taches_en_attente | sed 's/^/tâche en attente : /'
        printf 'prochaine_action : %s\n' "$(entete prochaine_action)"
        section PROGRESS.md "Prochaines étapes" | sed 's/^/prochaines étapes : /'
    } | sed "s/’/'/g" | tr '[:upper:]' '[:lower:]' > "$TMP/demandes"
    while IFS='|' read -r _nom _motif; do
        sed "s/’/'/g" "$TMP/exclus" | tr '[:upper:]' '[:lower:]' | grep -Eq -- "$_motif" || continue
        # Les tournures qui écartent l'action ne la demandent pas.
        _neutre="(sans|avant|non|aucune?|pas|ni|hors|jamais|prête? à( être)?)( de| d'| tout| toute| l'| la| le| les| son| sa| leur| mon| ma| ton| ce| cet| cette| chaque| pouvoir| être)* *($_motif)[^ .,;:)]*"
        _nie="(ne|n')( pas| rien| jamais)? [^.;,]{0,30}($_motif)[^ .,;:)]*"
        sed -E "s/$_neutre//g; s/$_nie//g; s/($_motif)[^ .,;:)]* (exclu|interdit|hors périmètre)[^ .,;]*//g" "$TMP/demandes" |
            grep -E -- "^[^:]+:.*($_motif)" | head -n 1 > "$TMP/contraire"
        [ ! -s "$TMP/contraire" ] ||
            obstacle PROJECT.md "le périmètre exclut « $_nom » mais le champ « $(sed 's/ :.*//' "$TMP/contraire") » le demande" "retirer cette demande, ou faire valider un périmètre qui l'inclut"
    done <<FAMILLES
envoi|envoi|envoy|enverr|transmettre|transmission|expédi
publication|publi(er|ez|cation)|mise en ligne|mettre en ligne|déplo(yer|yez|iement)
paiement|pai?yer|paiement|virement
signature|signer|signez|signature
suppression|supprimer|supprimez|suppression
FAMILLES
}

controle_sources() {
    sh "$CONTROLE" --sans-lien "$P" > "$TMP/sans-lien" 2>/dev/null || true
    while IFS= read -r _l; do
        obstacle PROJECT.md "$_l s'applique sans lien sous « Références de personnalisation »" "après accord, ajouter sous ce titre un lien relatif vers $_l"
    done < "$TMP/sans-lien"
    lister_sources
    while IFS= read -r _l; do
        obstacle PROJECT.md "$_l" "corriger le lien sous « Références de personnalisation » ou la fiche, puis relire"
    done < "$TMP/sources-ko"
}

# Plan standard : aucun texte d'exemple ni attente de validation encore active.
# Les passages sont montrés, jamais réécrits.
controle_etat() {
    if a_titre PROJECT.md "Type et extensions" &&
        ! section PROJECT.md "Type et extensions" | grep -q 'Extensions activées'; then
        obstacle PROJECT.md "ligne « Extensions activées » absente" "la rétablir sous « Type et extensions » (« aucune » si le projet n'en a pas)"
    fi
    for _c in "PROJECT.md|Objectifs" "PROGRESS.md|Objectif du projet" "PROGRESS.md|État actuel"; do
        _f=${_c%%|*}; _s=${_c#*|}
        if section "$_f" "$_s" | grep -Eq '^[[:space:]]*([-*]|[0-9]+\.)?[[:space:]]*<[^!>][^>]*>[[:space:]]*$'; then
            obstacle "$_f" "texte d'exemple restant sous « $_s »" "le remplacer par un fait validé ou retirer la ligne inutile"
        fi
    done
    {
        printf 'prochaine_action : %s\n' "$(entete prochaine_action)"
        section PROGRESS.md "État actuel" |
            awk '/^<!-- sujets:debut/ { b = 1 } !b { print } /^<!-- sujets:fin/ { b = 0 }' | sed 's/^/État actuel : /'
        section PROGRESS.md "Prochaines étapes" | sed 's/^/Prochaines étapes : /'
    } > "$TMP/suivi"
    # Bloquant seulement quand l'attente porte directement sur le cadrage.
    _attente='cadrage (est )?(toujours |encore )?(en cours|pas (encore )?valid|non valid|à (faire )?valider|reste à valider|en attente)|valider (le |ce )?cadrage'
    grep -Ei "$_attente" "$TMP/suivi" > "$TMP/attentes" || true
    grep -Evi "$_attente" "$TMP/suivi" | grep -Ei 'cadrage.*(en cours|à (faire )?valider|en attente|pas (encore )?valid)' |
        sed 's/^/À relire (attente possible du cadrage) : /' >> "$TMP/notes" || true
    while IFS= read -r _l; do
        obstacle PROGRESS.md "le suivi attend encore la validation du cadrage (« $_l »)" "écrire ce qui sera vrai après la clôture, par exemple « courrier à relire avant envoi », sans annoncer le cadrage validé"
    done < "$TMP/attentes"
}

resumer_selection() {
    printf 'Tâche : %s\n' "$(sed -n '1s/^- \[ \] //p' "$TMP/tache")"
    if [ -s "$LIVRABLES" ]; then
        echo "Livrables liés :"
        sed 's/^/- /' "$LIVRABLES"
    else
        echo "Livrables liés : aucun livrable lié. Si la suite demande de relire un texte, le lier dans la tâche."
        non_lies | sed 's/^/Brouillon enregistré mais non lié : /'
    fi
    if [ -s "$TMP/sources" ]; then
        # shellcheck disable=SC1112 # apostrophe typographique voulue
        _cat=$(awk '
            $0 == "01_context/preferences.md" { print "préférences de dialogue"; next }
            $0 == "01_context/contexte.md" { print "contexte"; next }
            $0 == "01_context/style-ecriture.md" { print "style d’écriture"; next }
            $0 == "01_context/identite-visuelle.md" { print "identité visuelle"; next }
            { n++ }
            END { if (n) print n " référence(s) désignée(s)" }' "$TMP/sources" | awk '{ if (NR > 1) printf ", "; printf "%s", $0 }')
        echo "Personnalisation couverte par l'empreinte : $_cat."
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
    echo "Synthèse à présenter à la personne (chaque rubrique, sans rien ajouter ni omettre) :"
    for _t in "PROJECT.md|Pourquoi ce projet existe" "PROJECT.md|Périmètre" "PROJECT.md|Objectifs" "PROJECT.md|Critères de réussite" "PROGRESS.md|Objectif du projet"; do
        _f=${_t%%|*}; _s=${_t#*|}
        section "$_f" "$_s" | grep -v '^[[:space:]]*$' | grep -v '<[^>]*>[[:space:]]*$' > "$TMP/extrait" || true
        [ -s "$TMP/extrait" ] || continue
        printf '[%s, %s]\n' "$_f" "$_s"
        sed 's/^/  /' "$TMP/extrait"
    done
    printf '[TASKS.md, tâche active]\n'
    sed 's/^/  /' "$TMP/tache"
    cat "$TMP/tache" > "$TMP/tache-ou-vide"
    taches_en_attente > "$TMP/attente"
    if [ -s "$TMP/attente" ]; then
        printf '[TASKS.md, à faire]\n'
        sed 's/^/  /' "$TMP/attente"
    fi
    while IFS= read -r _f; do
        printf '[%s]\n' "$_f"
        case "$_f" in
            *.md|*.txt)
                grep -v '^[[:space:]]*$' "$P/$_f" > "$TMP/texte" || true
                head -n 30 "$TMP/texte" | sed 's/^/  /'
                _n=$(wc -l < "$TMP/texte" | tr -d ' ')
                [ "$_n" -le 30 ] || echo "  (coupé : $((_n - 30)) ligne(s) de plus, à ouvrir et à montrer)"
                ;;
            *) echo "  (à ouvrir : contenu non affiché)" ;;
        esac
    done < "$LIVRABLES"
    non_lies > "$TMP/non-lies"
    if [ -s "$TMP/non-lies" ]; then
        echo "[Brouillons enregistrés, non liés à la tâche]"
        sed 's/^/  /' "$TMP/non-lies"
    fi
    decisions > "$TMP/decisions"
    if [ -s "$TMP/decisions" ]; then
        printf '[DECISIONS.md, décisions que la personne doit avoir prises elle-même]\n'
        sed 's/^### /  /' "$TMP/decisions"
    fi
    _o=$(outils "$1")
    case "$1" in
        ?*) printf '[Note de reprise, recopiée au journal à la clôture]\n  %s\n' "$1" ;;
    esac
    hors_proposition > "$TMP/hors"
    if [ -s "$TMP/hors" ]; then
        echo "[Lignes présentes dans le suivi sans avoir été montrées]"
        sed 's/^/  /' "$TMP/hors"
    fi
    printf 'Outils : %s\n' "${_o:-aucun report ni refus repéré dans le suivi}"
}

# Lignes apparues depuis le début de l'accueil hors de accord.sh, quel qu'en
# soit l'auteur (terminal, éditeur, personne). Montrées, jamais retirées.
hors_proposition() {
    [ -f "$P/.myprojectos/accord/connu" ] || return 0
    for _f in PROJECT PROGRESS CHANGELOG TASKS DECISIONS PREUVES ECHEANCES CORRESPONDANCES; do
        [ -f "$P/$_f.md" ] || continue
        awk '/^<!-- sujets:debut/ { b = 1 } !b { print } /^<!-- sujets:fin/ { b = 0 }' "$P/$_f.md"
    done | grep -Ev '^[[:space:]]*$|^- \*\*Accueil\*\*|^derniere_maj:' > "$TMP/suivi-lu"
    grep -Fxv -f "$P/.myprojectos/accord/connu" "$TMP/suivi-lu"
    if [ $? -gt 1 ]; then
        printf 'ERREUR\nComparaison avec le suivi de départ impossible : rien n'\''a été clôturé.\n' >&2
        exit 1
    fi
}

# La clôture exige que la synthèse ait figuré dans une réponse terminée, là où
# les hooks du projet peuvent le constater (Claude Code). Sous ce client, une
# protection absente interdit de clore.
preuve_requise() { [ -n "${CLAUDECODE:-}" ]; }
protections() {
    [ -f "$ICI/accord.sh" ] || { echo "accord.sh absent à côté de ce script"; return 1; }
    (cd "$P" && sh "$ICI/accord.sh" protections)
}
noter_synthese() { # empreinte, synthèse affichée
    preuve_requise && [ -f "$ICI/accord.sh" ] || return 0
    _m=$(protections) || printf 'ATTENTION : la clôture sera refusée tant que les protections sont absentes.\n%s\n' "$_m" >&2
    mkdir -p "$P/.myprojectos/accord"
    {
        echo "$1"
        sed -n 's/^  //p' "$2" | grep -v '^(coupé\|^(à ouvrir' |
            sed 's/[*`]//g; s/^[[:space:]]*//; s/^[+>][[:space:]]*//; s/^-[[:space:]]\{1,\}//; s/^#\{1,\}[[:space:]]*//; s/^[-][[:space:]]\{1,\}//; s/^[0-9]\{1,\}\.[[:space:]]\{1,\}//' |
            tr '\t' ' ' | tr -s ' ' | sed 's/ $//' | grep -v '^[[:space:]]*$'
    } > "$P/.myprojectos/accord/attendu-cloture"
    [ "$(cat "$P/.myprojectos/accord/presente-cloture" 2>/dev/null)" = "$1" ] || rm -f "$P/.myprojectos/accord/presente-cloture"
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

# --- Parcours (technique) et pause (à montrer) : la seule ligne Accueil ----------
if [ "$MODE" = pause ] || [ "$MODE" = parcours ]; then
    [ -z "$INTERROMPUE$CHG_PRECEDENT" ] && [ ! -d "$VERROU" ] || erreur "Une clôture interrompue est à terminer avant toute pause. Lancer --check."
    case "$ETAT" in
        ambigu) sortir ERREUR "Ligne Accueil ou structure à vérifier avec la personne. Rien n'a été modifié."; sed 's/^/- /' "$TMP/etat"; exit 1 ;;
        normal) sortir SANS_ACCUEIL "Aucun accueil en cours : aucun repère à écrire."; exit 3 ;;
    esac
    if [ "$MODE" = pause ]; then
    case "$NOTE_PAUSE" in
        *'|'*|*'
'*) erreur "Le point de reprise tient sur une ligne, sans barre verticale." ;;
    esac
    printf '%s' "$NOTE_PAUSE" | grep -q '[^[:space:]]' || erreur "Point de reprise vide."
    printf '%s\n' "$NOTE_PAUSE" | awk '{ s = $0; while ((i = index(s, "](")) > 0) { s = substr(s, i + 2); j = index(s, ")"); if (!j) break; c = substr(s, 1, j - 1); gsub(/^<|>$/, "", c); sub(/#.*$/, "", c); gsub(/%20/, " ", c); if (c != "" && c !~ /^[A-Za-z][A-Za-z0-9+.-]*:/) print c; s = substr(s, j + 1) } }' > "$TMP/liens-pause"
    while IFS= read -r _c; do
        _r=$(reel "$P/$_c") || _r=""
        case "$_r" in "$P"/*) [ -f "$P/$_c" ] && continue ;; esac
        erreur "Le point de reprise désigne un fichier absent ou hors du projet. L'enregistrer d'abord (après accord). Rien n'a été modifié."
    done < "$TMP/liens-pause"
    if [ -f "$ICI/accord.sh" ]; then
        printf '%s\n' "$NOTE_PAUSE" | (cd "$P" && sh "$ICI/accord.sh" citer) > "$TMP/cites-pause"
        while IFS= read -r _c; do
            case "$NOTE_PAUSE" in *"]($_c)"*|*"](<$_c>)"*|*"](./$_c)"*) continue ;; esac
            erreur "Le point de reprise nomme un fichier sans le lier : écrire [brouillon]($_c), sinon la reprise le cherche au mauvais endroit. Rien n'a été modifié."
        done < "$TMP/cites-pause"
    fi
    fi
    _ligne=$(awk '
        { sub(/[[:space:]]+$/, "") }
        /^ *(```|~~~)/ { d = substr($1, 1, 3); if (!code) code = d; else if (code == d) code = ""; next }
        !code && /^## / { actif = ($0 == "## Travail en cours") }
        !code && actif && /^- \*\*Accueil\*\* —/ { sub(/^- \*\*Accueil\*\* — /, ""); print; exit }
    ' "$P/PROGRESS.md")
    ORIGINE=${_ligne%% |*}
    _reste=${_ligne#* | }
    PARCOURS=$PARCOURS_DEMANDE
    if [ -z "$PARCOURS" ]; then
        PARCOURS=${_reste%% |*}
        case "$PARCOURS" in rapide|guidé) ;; *) erreur "Parcours non choisi : faire préciser, puis ajouter --parcours rapide ou --parcours guidé." ;; esac
    fi
    if [ "$MODE" = parcours ]; then
        case "$PARCOURS_DEMANDE" in rapide|guidé) ;; *) erreur "Parcours attendu : rapide ou guidé." ;; esac
        [ ! -f "$P/.myprojectos/accord/brouillon/PROGRESS.md" ] || erreur "Une proposition porte déjà sur PROGRESS.md : inscrire le parcours dans sa copie de travail, ou l'appliquer ou l'abandonner d'abord."
        # Le point de reprise déjà accepté est conservé ; sinon un libellé technique fixe.
        case "$_reste" in
            *' | '*) NOTE_PAUSE=${_reste#* | } ;;
            *) NOTE_PAUSE="cadrage à poursuivre" ;;
        esac
    fi
    REECRIRE='
        { brut = $0; sub(/[[:space:]]+$/, "") }
        NR == 1 && $0 == "---" { fm = 1; print brut; next }
        fm && $0 == "---" { fm = 0; print brut; next }
        fm && /^derniere_maj:/ { print "derniere_maj: " ENVIRON["JOUR"]; next }
        /^ *(```|~~~)/ { d = substr($1, 1, 3); if (!code) code = d; else if (code == d) code = "" }
        !code && /^## / { actif = ($0 == "## Travail en cours") }
        !code && actif && /^- \*\*Accueil\*\* —/ { print ENVIRON["LIGNE_NEUVE"]; next }
        { print brut }
    '
    if [ "$MODE" = pause ]; then
        [ -f "$ICI/accord.sh" ] || erreur "accord.sh absent : relancer la mise à jour de la méthode."
        (cd "$P" && sh "$ICI/accord.sh" preparer PROGRESS.md) > "$TMP/prep" 2>&1 || { cat "$TMP/prep"; erreur "Copie de travail impossible. Rien n'a été modifié."; }
        _copie="$P/.myprojectos/accord/brouillon/PROGRESS.md"
        cp "$_copie" "$TMP/copie-lue" || erreur "Copie de travail illisible."
        LIGNE_NEUVE="- **Accueil** — $ORIGINE | $PARCOURS | $NOTE_PAUSE" JOUR=$(date +%F) awk "$REECRIRE" "$TMP/copie-lue" > "$_copie" || erreur "Copie de travail impossible à écrire."
        sortir PAUSE_PREPAREE "Rien n'est enregistré : le point de reprise est un texte, à montrer puis à faire accepter." \
            "Suite : sh scripts/accord.sh montrer, recopier tout le bloc, attendre l'accord, puis appliquer."
        exit 0
    fi
    mkdir -p "$P/.myprojectos" 2>/dev/null || erreur "Impossible d'écrire dans le projet."
    mkdir "$VERROU" 2>/dev/null || erreur "Projet occupé ou non accessible en écriture."
    PRIS=1
    printf 'pid=%s\nhote=%s\n' "$$" "$(uname -n)" > "$VERROU/etat"
    NP="$P/PROGRESS.md.cloture.$$"
    cp "$P/PROGRESS.md" "$TMP/progres-lu"
    cp -p "$P/PROGRESS.md" "$NP" 2>/dev/null || erreur "Impossible de préparer l'écriture."
    LIGNE_NEUVE="- **Accueil** — $ORIGINE | $PARCOURS | $NOTE_PAUSE" JOUR=$(date +%F) awk "$REECRIRE" "$TMP/progres-lu" > "$NP"
    cmp -s "$TMP/progres-lu" "$P/PROGRESS.md" || erreur "PROGRESS.md a changé pendant l'écriture. Relancer."
    mv "$NP" "$P/PROGRESS.md" || erreur "Écriture de PROGRESS.md impossible."
    lire_etat
    [ "$ETAT" = actif ] || erreur "Le repère écrit n'est pas relu comme une reprise. Vérifier PROGRESS.md."
    sortir PARCOURS "Parcours enregistré, cadrage non clos."
    cat "$TMP/etat"
    exit 0
fi

case "$ETAT" in
    ambigu) sed 's/^/- /' "$TMP/etat" >> "$OBSTACLES"; a_completer ;;
    choix) obstacle PROGRESS.md "le parcours n'est pas encore choisi" "poser le choix rapide ou guidé ; s'il est déjà donné, l'enregistrer avec --pause \"prochain point\" --parcours rapide (ou guidé)"; a_completer ;;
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
    comparer "$NOTE" > "$TMP/synthese"
    cat "$TMP/synthese"
    noter_synthese "$E" "$TMP/synthese"
    echo
    echo "Comparer les faits, le résultat et l'objet, montrer cette synthèse, puis demander l'accord et s'arrêter."
    echo "Seul un accord donné après cette présentation compte : un « on clôt » ou un « oui » antérieur ne vaut pas."
    echo "Après accord explicite seulement : sh scripts/close-onboarding.sh --apply --attendu $E ."
    exit 0
fi

changement() {
    sortir A_COMPLETER "Les fichiers ont changé depuis la relecture : rien n'a été clôturé." \
        "Relancer --check, présenter la différence et redemander l'accord."
    exit 2
}
[ "$E" = "$ATTENDU" ] || changement
if preuve_requise && ! _m=$(protections); then
    sortir A_COMPLETER "Protections absentes : rien n'a été clôturé."
    printf '%s\nRéparer depuis un terminal normal : init-project.sh <projet> --update-method depuis le dépôt de la méthode. Un hook modifié dans le projet y est conservé : le rétablir à la main depuis scripts/hooks/.\n' "$_m"
    exit 2
fi
if preuve_requise && [ "$(cat "$P/.myprojectos/accord/presente-cloture" 2>/dev/null)" != "$E" ]; then
    sortir A_COMPLETER "La synthèse n'a pas figuré en entier dans une réponse terminée : rien n'a été clôturé." \
        "Relancer --check, recopier la synthèse mot pour mot, finir le tour et attendre l'accord." \
        "Si la synthèse a bien été recopiée et reste refusée, les hooks du projet ne tournent pas : dossier non approuvé ou hooks désactivés dans le client."
    exit 2
fi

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
rm -f "$P/.myprojectos/accord/attendu-cloture" "$P/.myprojectos/accord/presente-cloture" "$P/.myprojectos/accord/connu"
sortir CLOTURE "Cadrage validé, accueil clos ($CHG)."
bilan "$NOTE"
