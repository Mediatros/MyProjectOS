#!/bin/sh
# check-project.sh — vérifie la cohérence d'un projet MyProjectOS.
# Usage : check-project.sh [chemin-projet]   (défaut : dossier courant)
#         check-project.sh --accueil [chemin]      premier accueil ou reprise, en lecture seule
#         check-project.sh --socle [chemin]        contrôle rapide de la seule paire
#                                                  AGENTS.md + CLAUDE.md (rituel de reprise)
#         check-project.sh --socle-refus [chemin]  consigne le refus de l'alignement
#                                                  jusqu'à la prochaine version de la méthode
#         check-project.sh --progres [chemin]      contrôle rapide de PROGRESS.md seul :
#                                                  budget, lignes barrées, tâches closes citées
#         check-project.sh --sources [chemin]       liste les sources de personnalisation
#                                                   (lu par close-onboarding.sh)
#         check-project.sh --progres-refus [chemin] consigne le refus de la compaction
#                                                  jusqu'à la prochaine version de la méthode
#         check-project.sh --refus <objet> [chemin] consigne un refus propre au projet
#                                                  dans PROGRESS.md
#         check-project.sh --fiches [chemin]        état des fiches, sans leur contenu
#         check-project.sh --reglages [chemin]      règles enregistrées (contenu), liens
#                                                  et refus, relus après vérification ;
#                                                  consultation, ne modifie rien
#         check-project.sh --sans-lien [chemin]     fiches reconnues sans lien dans
#                                                  PROJECT.md (lu par close-onboarding.sh)
#         check-project.sh --perimetre [chemin]     aucun fichier de la méthode ne sort
#                                                  du projet (aucun contenu lu)
# Aucun fichier n'est ouvert avant d'avoir vérifié que son chemin réel, liens
# symboliques suivis, reste dans le projet (voir « dedans »).
# Signale sans bloquer : fichiers sacrés manquants, extensions incomplètes,
# PROGRESS périmé, placeholders non substitués, références DEC-/CHG- cassées.
# POSIX sh. Aucune dépendance obligatoire (git facultatif).
# Code de sortie : 0 si aucun problème, 1 si au moins un FAIL, 0 si seulement des WARN.
# En --socle et --progres : 0 conforme, 2 à proposer, 3 refusé pour la version
# courante (ne pas reproposer).

set -u

MODE=complet
REFUS_CLE=""
case "${1:-}" in
    --accueil) MODE=accueil; shift ;;
    --socle) MODE=socle; shift ;;
    --socle-refus) MODE=refus; REFUS_CLE=alignement-socle-agent; shift ;;
    --progres) MODE=progres; shift ;;
    --sources) MODE=sources; shift ;;
    --progres-refus) MODE=refus; REFUS_CLE=compaction-progres; shift ;;
    --reglages) MODE=reglages; shift ;;
    --fiches) MODE=fiches; shift ;;
    --sans-lien) MODE=sanslien; shift ;;
    --perimetre) MODE=perimetre; shift ;;
    --refus) MODE=refusprojet; OBJET=${2:-}; shift; [ "$#" -eq 0 ] || shift ;;
esac
TARGET=${1:-.}
STALE_DAYS=14
PROGRESS_MAX_OCTETS=20000
REPO=$(CDPATH='' cd -- "$(dirname -- "$0")/.." && pwd)

FAILS=0
WARNS=0

ok()   { printf '  [ok]   %s\n' "$1"; }
warn() { printf '  [!]    %s\n' "$1"; WARNS=$((WARNS + 1)); }
fail() { printf '  [X]    %s\n' "$1"; FAILS=$((FAILS + 1)); }

# Normalise un nom de dossier racine pour la détection de quasi-doublons :
# accents translittérés (si iconv présent), minuscules, tirets -> underscores,
# 's' final retiré. Même logique que normalize_root_name dans scripts/hooks/_lib.sh
# (dupliquée : ce script est copié seul dans les projets, sans les hooks).
norm_dirname() {
    _n=$1
    if command -v iconv >/dev/null 2>&1; then
        _n=$(printf '%s' "$_n" | iconv -f UTF-8 -t ASCII//TRANSLIT 2>/dev/null || printf '%s' "$_n")
    fi
    printf '%s' "$_n" | LC_ALL=C tr '[:upper:]' '[:lower:]' | tr '-' '_' | sed 's/s$//'
}

# fm_val <fichier> <clé> : valeur d'un champ du frontmatter (bloc --- initial),
# vide si absent ; un placeholder de gabarit (<...>) vaut vide. Même logique que
# scripts/sync-progress.sh (dupliquée : script autonome).
fm_val() {
    awk -v k="$2" '
        { sub(/\r$/, "") }
        NR == 1 { if ($0 != "---") exit; next }
        $0 == "---" { if (n == 1) print v; exit }
        index($0, k ":") == 1 {
            v = substr($0, length(k) + 2)
            sub(/^[[:space:]]+/, "", v); sub(/[[:space:]]+$/, "", v)
            if (v ~ /^<.*>$/) v = ""
            n++
        }' "$1"
}

# days_since <YYYY-MM-DD> : âge en jours (vide si la date est illisible).
days_since() {
    _ts=""
    if date -j -f "%Y-%m-%d" "$1" +%s >/dev/null 2>&1; then
        _ts=$(date -j -f "%Y-%m-%d" "$1" +%s)        # BSD / macOS
    elif date -d "$1" +%s >/dev/null 2>&1; then
        _ts=$(date -d "$1" +%s)                       # GNU / Linux
    fi
    [ -n "$_ts" ] && echo $(( ( $(date +%s) - _ts ) / 86400 ))
}

# Comparaison de versions X.Y.Z, portable. Échos : lt | eq | gt (pour $1 vs $2).
ver_cmp() {
    _i=1
    while [ "$_i" -le 3 ]; do
        _fa=$(printf '%s' "$1" | cut -d. -f"$_i" | tr -dc '0-9'); [ -n "$_fa" ] || _fa=0
        _fb=$(printf '%s' "$2" | cut -d. -f"$_i" | tr -dc '0-9'); [ -n "$_fb" ] || _fb=0
        if [ "$_fa" -lt "$_fb" ]; then echo lt; return; fi
        if [ "$_fa" -gt "$_fb" ]; then echo gt; return; fi
        _i=$((_i + 1))
    done
    echo eq
}

if [ ! -d "$TARGET" ]; then
    echo "Dossier introuvable : $TARGET" >&2
    exit 1
fi

if [ ! -f "$TARGET/PROJECT.md" ]; then
    echo "Pas de PROJECT.md dans '$TARGET' : ce n'est pas un projet MyProjectOS." >&2
    exit 1
fi

RACINE=$(CDPATH='' cd -P -- "$TARGET" && pwd -P) || exit 1
# Vrai si le chemin, liens symboliques suivis (dossiers parents compris), reste
# dans le projet. Ne lit aucun contenu. À appeler avant toute ouverture.
dedans() {
    _dp=$1
    _dk=0
    while [ -L "$_dp" ]; do
        _dk=$((_dk + 1))
        [ "$_dk" -le 20 ] || return 1
        _dl=$(readlink "$_dp") || return 1
        case "$_dl" in /*) _dp=$_dl ;; *) _dp=$(dirname -- "$_dp")/$_dl ;; esac
    done
    [ -d "$_dp" ] || _dp=$(dirname -- "$_dp")
    _dr=$(CDPATH='' cd -P -- "$_dp" 2>/dev/null && pwd -P) || return 1
    case "$_dr/" in "$RACINE"/*) return 0 ;; esac
    return 1
}
# Présent (lien cassé compris) et sortant du projet.
sortant() { { [ -e "$1" ] || [ -L "$1" ]; } && ! dedans "$1"; }

# Les fichiers que la méthode ouvre par leur nom : un seul qui sort du projet
# arrête tout, avant la première lecture.
for _f in PROJECT.md PROGRESS.md CHANGELOG.md TASKS.md DECISIONS.md PREUVES.md ECHEANCES.md \
    CORRESPONDANCES.md SUJETS.md AGENTS.md CLAUDE.md VERSION .myprojectos .myprojectos/preferences \
    .myprojectos/manifest .myprojectos/secrets-allow .myprojectos/cloture.encours .myprojectos/maj.encours \
    .myprojectos/accord .myprojectos/accord/connu \
    .myprojectos/cloture.encours/etat docs docs/INDEX.md docs/kb_governance.md .claude/settings.json; do
    if sortant "$TARGET/$_f"; then
        echo "À vérifier — $_f sort du projet (lien symbolique). Son contenu n'a pas été lu. Le remplacer par un fichier du projet." >&2
        exit 1
    fi
done
[ "$MODE" != perimetre ] || exit 0

# Une mise à jour ou une restauration non terminée : aucun diagnostic de
# cohérence n'est possible, les fichiers de la méthode sont de deux versions.
MAJ_INTERROMPUE=""
if [ -e "$TARGET/.myprojectos/maj.encours" ]; then
    _s=$(sed -n 's/^sauvegarde=//p' "$TARGET/.myprojectos/maj.encours")
    if [ "$(sed -n 's/^etat=//p' "$TARGET/.myprojectos/maj.encours")" = restauration ]; then
        MAJ_INTERROMPUE="restauration interrompue : projet incomplet. Terminer depuis un terminal normal : sh $_s/RESTAURATION.sh"
    else
        MAJ_INTERROMPUE="mise à jour interrompue : projet incomplet. Depuis un terminal normal : relancer --update-method, ou revenir à l'état d'avant par sh $_s/RESTAURATION.sh"
    fi
fi

# Seule la ligne réservée sous « Travail en cours » fait foi. Aucune
# déduction depuis des exemples, des outils absents ou le numéro de version.
ACCUEIL_DOC="$TARGET/98_configuration/skills/my-project-os/accueil.md"
accueil_etat() {
    _guide=0
    if [ -f "$ACCUEIL_DOC" ] || grep -Fqx '98_configuration/skills/my-project-os/accueil.md' "$TARGET/.myprojectos/manifest" 2>/dev/null; then
        _guide=1
    fi
    awk -v guide="$_guide" -v bilan="${1:-etat}" '
        BEGIN {
            # Reconnaître le gabarit avant de signaler des rubriques perdues.
            # Un ancien plan personnalisé ne reçoit pas neuf titres imposés.
            nbTitres = split("Objectif du projet|Contexte utile|État actuel|Décisions actées|Travail en cours|Problèmes ouverts / points de vigilance|Prochaines étapes|Références utiles|Contraintes importantes / À ne pas faire", titres, /[|]/)
        }
        { sub(/[[:space:]]+$/, "") }
        /^ *(```|~~~)/ {
            delimiter = substr($1, 1, 3)
            if (!exemple) exemple = delimiter
            else if (exemple == delimiter) exemple = ""
            next
        }
        exemple { next }
        /^<!-- sujets:debut/ { projection = 1 }
        /^## / {
            vus[substr($0,4)]++
            actif = ($0 == "## Travail en cours")
            next
        }
        /^- \*\*Accueil\*\* —/ { repere = 1 }
        actif && /^- \*\*Accueil\*\* —/ {
            n++
            sub(/^- \*\*Accueil\*\* — /, "")
            nb = split($0, champ, /[ ]*\|[ ]*/)
            if (champ[1] !~ /^(création|adoption)$/) next
            if (nb == 2 && champ[2] == "à choisir") etat = "choix"
            if (nb == 3 && champ[2] ~ /^(rapide|guidé)$/ && champ[3] ~ /[^[:space:]]/)
                etat = "reprise"
            ligne = $0
        }
        END {
            for (i=1; i<=nbTitres; i++) {
                if (vus[titres[i]]) reconnus++
                else manque = manque (manque ? ", " : "") titres[i]
            }
            standard = guide && projection && reconnus >= 5
            rubriques = vus["Travail en cours"]
            if (rubriques > 1 || (!rubriques && (standard || repere)))
                print "structure"
            else if (n && (n != 1 || !etat)) print "conflit"
            else if (standard && bilan == "complet" && manque) print "manque " manque
            else if (!n) print "normal"
            else print etat " " ligne
        }' "$TARGET/PROGRESS.md"
}

# Fiche de personnalisation reconnue à son titre : lue à la demande seulement.
# Un fichier homonyme au contenu différent reste un document du projet.
fiche_reconnue() {
    case "$1" in
        01_context/preferences.md) _titre="# Préférences de dialogue" ;;
        01_context/contexte.md) _titre="# Contexte du projet" ;;
        01_context/style-ecriture.md) _titre="# Style d’écriture" ;;
        01_context/identite-visuelle.md) _titre="# Identité visuelle" ;;
        *) return 1 ;;
    esac
    dedans "$TARGET/$1" || return 1
    # L'apostrophe droite d'un titre saisi à la main vaut l'apostrophe courbe.
    [ "$(head -n 1 "$TARGET/$1" 2>/dev/null | tr -d '\r' | sed "s/'/’/g; s/[[:space:]]*$//")" = "$_titre" ]
}

# Cibles des liens Markdown locaux d'un fichier, hors blocs de code. Second
# argument : se limiter à la section « ## Titre ».
liens_locaux() {
    awk -v titre="${2:-}" '
        { sub(/\r$/, "") }
        /^ *(```|~~~)/ { d = substr($1, 1, 3); if (!code) code = d; else if (code == d) code = ""; next }
        code { next }
        /^## / { t = $0; sub(/^## /, "", t); sub(/[[:space:]]+$/, "", t); dans = (t == titre) }
        titre != "" && !dans { next }
        {
            s = $0
            while ((i = index(s, "](")) > 0) {
                s = substr(s, i + 2)
                j = index(s, ")")
                if (!j) break
                c = substr(s, 1, j - 1)
                gsub(/^<|>$/, "", c); sub(/#.*$/, "", c); gsub(/%20/, " ", c)
                if (c != "" && c !~ /^[A-Za-z][A-Za-z0-9+.-]*:/) print c
                s = substr(s, j + 1)
            }
        }' "$1"
}

# En adoption, les documents déjà présents sont des sources : les nommer pour que
# l'assistant les lise au lieu de repartir de zéro. Fichiers de la méthode exclus.
documents_existants() {
    _docs=$(cd "$TARGET" && find . \( -name '.?*' -o -name node_modules -o -name vendor -o -path ./98_configuration \
        -o -path ./97_gouvernance -o -path ./99_archive -o -path ./docs/plan/templates \) -prune -o -type f \
        \( -iname '*.md' -o -iname '*.txt' -o -iname '*.pdf' -o -iname '*.docx' -o -iname '*.odt' -o -iname '*.eml' \) -print 2>/dev/null |
        sed 's#^\./##' |
        grep -Ev '^(PROJECT|PROGRESS|CHANGELOG|TASKS|DECISIONS|AGENTS|CLAUDE|PREUVES|ECHEANCES|CORRESPONDANCES|SUJETS|CONSTITUTION|STACK_VALIDATION|ARCHITECTURE|SPECS|TEST_PLAN|IMPACT_ANALYSIS|RELEASE)\.md$|^docs/(INDEX|kb_governance)\.md$' |
        while IFS= read -r _doc; do
            fiche_reconnue "$_doc" || printf '%s\n' "$_doc"
        done | LC_ALL=C sort)
    [ -n "$_docs" ] || return 0
    echo
    echo "Pour l'assistant — documents déjà présents, à lire avant la prochaine question (dire ce qu'on y a trouvé) :"
    printf '%s\n' "$_docs" | head -n 20 | sed 's/^/- /'
    _n=$(printf '%s\n' "$_docs" | wc -l | tr -d ' ')
    [ "$_n" -le 20 ] || echo "- et $((_n - 20)) autre(s) document(s)"
}

# Fiches reconnues qu'aucun lien de la section dédiée ne désigne.
sans_lien() {
    _decl=$(liens_locaux "$TARGET/PROJECT.md" "Références de personnalisation" | sed 's#^\./##')
    for _sf in preferences contexte style-ecriture identite-visuelle; do
        fiche_reconnue "01_context/$_sf.md" || continue
        printf '%s\n' "$_decl" | grep -Fqx "01_context/$_sf.md" || echo "01_context/$_sf.md"
    done
}
lien_attendu() {
    case "$1" in
        */preferences.md) echo "- [Préférences de dialogue]($1)" ;;
        */contexte.md) echo "- [Contexte du projet]($1)" ;;
        */identite-visuelle.md) echo "- [Identité visuelle]($1)" ;;
        *) echo "- [Style d’écriture]($1)" ;;
    esac
}

# Sources de personnalisation à couvrir par la clôture : fiches reconnues (ou
# sortantes, cassées, illisibles, pour le signaler sans les lire) et liens directs
# de la section dédiée.
if [ "$MODE" = sources ]; then
    if sortant "$TARGET/01_context"; then
        echo "01_context"
    else
        for _f in preferences contexte style-ecriture identite-visuelle; do
            _f="01_context/$_f.md"
            if sortant "$TARGET/$_f" || { [ -L "$TARGET/$_f" ] && [ ! -e "$TARGET/$_f" ]; } \
                || fiche_reconnue "$_f" || { [ -e "$TARGET/$_f" ] && [ ! -r "$TARGET/$_f" ]; }; then
                echo "$_f"
            fi
        done
    fi
    liens_locaux "$TARGET/PROJECT.md" "Références de personnalisation"
    exit 0
fi

if [ "$MODE" = sanslien ]; then
    sans_lien
    exit 0
fi

# Relecture de ce qui est réellement enregistré : après une écriture, pour
# « mes réglages » et avant une pause.
if [ "$MODE" = reglages ] || [ "$MODE" = fiches ]; then
    if [ "$MODE" = fiches ]; then echo "Fiches de personnalisation (sans leur contenu) :"
    else echo "Réglages enregistrés (consultation seule, le projet n'est pas modifié ; rien hors du projet n'est ouvert) :"; fi
    _manquants=$(sans_lien)
    for _f in preferences contexte style-ecriture identite-visuelle; do
        _f="01_context/$_f.md"
        if sortant "$TARGET/01_context" || sortant "$TARGET/$_f"; then
            echo "Hors du projet, ni lu ni appliqué : $_f"
        elif fiche_reconnue "$_f"; then
            if printf '%s\n' "$_manquants" | grep -Fqx "$_f"; then
                echo "Fiche appliquée : $_f — LIEN ABSENT sous « Références de personnalisation » de PROJECT.md, à ajouter : $(lien_attendu "$_f")"
            else
                echo "Fiche appliquée : $_f — lien présent"
            fi
            if [ "$MODE" != fiches ]; then
                case "$_f" in
                    */preferences.md|*/style-ecriture.md)
                        if [ -f "$REPO/scripts/accord.sh" ]; then
                            while IFS= read -r _l; do
                                case "$_l" in
                                    'Mis à jour le '*) printf '  | %s\n' "$_l" ;;
                                    *) if _x=$(printf '%s\n' "$_l" | sh "$REPO/scripts/accord.sh" filtrer); then printf '  | %s\n' "$_l"
                                       else echo "  | (ligne masquée, $(printf '%s\n' "$_x" | sed -n 's/^Écarté (valeurs non reproduites) : //p') : donnée exclue, à retirer après accord)"; fi ;;
                                esac
                            done < "$TARGET/$_f"
                        else sed 's/^/  | /' "$TARGET/$_f"; fi ;;
                    *) sed 's/^/  | /' "$TARGET/$_f" ;;
                esac
            fi
            if [ "$MODE" != fiches ] && [ "$_f" = 01_context/identite-visuelle.md ]; then
                liens_locaux "$TARGET/$_f" | while IFS= read -r _c; do
                    case "$_c" in
                        /*) echo "Ressource INDISPONIBLE (chemin absolu) : $_c" ;;
                        *) { dedans "$TARGET/01_context/$_c" && [ -f "$TARGET/01_context/$_c" ] && [ -r "$TARGET/01_context/$_c" ] && [ -s "$TARGET/01_context/$_c" ]; } ||
                            echo "Ressource INDISPONIBLE (absente, illisible ou hors du projet) : $_c" ;;
                    esac
                done
            fi
        elif [ -e "$TARGET/$_f" ]; then
            echo "Document non reconnu comme fiche, non appliqué : $_f"
        fi
    done
    [ "$MODE" != fiches ] || exit 0
    liens_locaux "$TARGET/PROJECT.md" "Références de personnalisation" |
        grep -Ev '(^|/)01_context/(preferences|contexte|style-ecriture|identite-visuelle)\.md$' |
        while IFS= read -r _c; do
            if dedans "$TARGET/$_c" && [ -s "$TARGET/$_c" ]; then echo "Référence désignée : $_c"
            else echo "Référence désignée : $_c (INDISPONIBLE : absente, vide ou hors du projet)"
            fi
        done
    echo "Refus propres au projet (PROGRESS.md) :"
    _r=""
    [ -f "$TARGET/PROGRESS.md" ] && _r=$(grep -E '^[[:space:]]*[-*]? *Refus[[:space:]]*:' "$TARGET/PROGRESS.md")
    printf '%s\n' "${_r:-  aucun}"
    echo "Refus techniques liés à la version (.myprojectos/preferences) :"
    _r=$(grep -v '^#' "$TARGET/.myprojectos/preferences" 2>/dev/null)
    printf '%s\n' "${_r:-  aucun}"
    exit 0
fi

# Un refus propre au projet s'écrit toujours sous la même forme, au même endroit.
if [ "$MODE" = refusprojet ]; then
    case "$OBJET" in
        *'
'*|'') echo "Usage : check-project.sh --refus \"<objet du refus>\" [chemin]" >&2; exit 1 ;;
    esac
    # Une seule écriture pour le complément, celle que la mise à jour relit.
    case "$OBJET" in
        *[Cc]ompl*AGENTS*|*[Ff]ragment*AGENTS*|*AGENTS*compl[eé]ment*) OBJET="compléter AGENTS.md" ;;
    esac
    _ligne="- Refus : $OBJET pour ce projet."
    [ -f "$TARGET/PROGRESS.md" ] || { echo "PROGRESS.md manquant : rien n'a été écrit." >&2; exit 1; }
    if grep -Fqx -- "$_ligne" "$TARGET/PROGRESS.md"; then
        echo "Déjà consigné : $_ligne"
        exit 0
    fi
    # Un refus est un texte libre : préparé dans la copie de travail, montré, puis
    # écrit après accord. Rien n'est consigné ici (DEC-0067).
    _src="$TARGET/PROGRESS.md"; _np="$TARGET/PROGRESS.md.refus.$$"; _attente=0
    if [ -f "$TARGET/scripts/accord.sh" ]; then
        (cd "$TARGET" && sh scripts/accord.sh preparer PROGRESS.md) >/dev/null || { echo "Copie de travail impossible : rien n'a été écrit." >&2; exit 1; }
        _src="$TARGET/.myprojectos/accord/brouillon/PROGRESS.md"; _np="$_src.refus.$$"; _attente=1
        if grep -Fqx -- "$_ligne" "$_src"; then echo "Déjà préparé, à montrer : $_ligne"; exit 0; fi
    fi
    cp -p "$_src" "$_np" || exit 1
    if LIGNE=$_ligne JOUR=$(date +%F) awk '
        NR == 1 && $0 == "---" { fm = 1; print; next }
        fm && $0 == "---" { fm = 0; print; next }
        fm && /^derniere_maj:/ { print "derniere_maj: " ENVIRON["JOUR"]; next }
        attente && /^[[:space:]]*$/ { print; print ENVIRON["LIGNE"]; attente = 0; fait = 1; next }
        attente { print ""; print ENVIRON["LIGNE"]; attente = 0; fait = 1 }
        { print }
        !fait && /^## Contraintes importantes/ { attente = 1 }
        END { if (attente) { print ""; print ENVIRON["LIGNE"]; fait = 1 } exit !fait }
    ' "$_src" > "$_np"; then
        mv "$_np" "$_src" || exit 1
        if [ "$_attente" -eq 1 ]; then
            echo "Pas encore consigné : $_ligne"
            echo "Suite : sh scripts/accord.sh montrer, recopier tout le bloc, attendre l'accord, puis appliquer."
        else
            echo "Consigné dans PROGRESS.md, « Contraintes importantes » : $_ligne"
        fi
        exit 0
    fi
    rm -f "$_np"
    echo "Rubrique « Contraintes importantes » absente de PROGRESS.md : rien n'a été écrit." >&2
    exit 1
fi

if [ "$MODE" = accueil ]; then
    if [ -n "$MAJ_INTERROMPUE" ]; then
        echo "À vérifier — $MAJ_INTERROMPUE" >&2
        exit 1
    fi
    if [ ! -f "$TARGET/PROGRESS.md" ]; then
        echo "À vérifier — PROGRESS.md manquant. Examiner le dossier avant tout cadrage." >&2
        exit 1
    fi
    _type=$(fm_val "$TARGET/PROJECT.md" type)
    case "$_type" in
        Core|Life|Code|Hybrid) ;;
        *) echo "À vérifier — type invalide dans PROJECT.md." >&2; exit 1 ;;
    esac
    if [ "$_type" != "$(fm_val "$TARGET/PROGRESS.md" type)" ]; then
        echo "À vérifier — types différents dans PROJECT.md et PROGRESS.md." >&2
        exit 1
    fi
    _etat=$(accueil_etat) || exit 1
    # Verrou de close-onboarding.sh : présent seulement pendant une clôture ou après
    # son interruption. Le script lui-même demande l'état sans ce signal.
    _interrompue=0
    if [ -d "$TARGET/.myprojectos/cloture.encours" ] && [ -z "${CLOTURE_DIAGNOSTIC:-}" ]; then
        _interrompue=1
    fi
    case "$_etat" in
        normal)
            if [ "$_interrompue" -eq 1 ]; then
                echo "À vérifier — clôture interrompue. Lancer sh scripts/close-onboarding.sh --check . et suivre sa consigne." >&2
                exit 1
            fi
            echo "Aucun accueil en cours. Reprise normale du projet."; exit 0 ;;
        structure) echo "À vérifier — rubrique Travail en cours absente ou en double dans PROGRESS.md. Vérifier la structure avant de conclure." >&2; exit 1 ;;
        conflit) echo "À vérifier — ligne Accueil invalide ou en double dans PROGRESS.md." >&2; exit 1 ;;
    esac
    if sortant "$ACCUEIL_DOC"; then
        echo "À vérifier — accueil.md sort du projet (lien symbolique)." >&2
        exit 1
    fi
    if [ ! -s "$ACCUEIL_DOC" ]; then
        echo "À vérifier — accueil.md absent du dossier de la skill my-project-os." >&2
        exit 1
    fi
    case "$_etat" in
        choix\ *)
            _origine=${_etat#choix }
            _choix=$(awk '
                /^<!-- choix:debut -->$/ { ouvert=1; next }
                /^<!-- choix:fin -->$/ && ouvert { fini=1; exit }
                ouvert { texte = texte $0 ORS }
                END { if (!fini || !texte) exit 1; printf "%s", texte }
            ' "$ACCUEIL_DOC") || {
                echo "À vérifier — choix initial manquant dans accueil.md." >&2
                exit 1
            }
            printf 'À choisir — %s\n%s\n' "${_origine% | à choisir}" "$_choix"
            echo "Pour l'assistant — dès que le parcours est choisi, l'enregistrer : sh scripts/close-onboarding.sh --pause \"prochain point\" --parcours rapide . (ou --parcours guidé)."
            case "$_origine" in adoption*) documents_existants ;; esac ;;
        reprise\ *)
            echo "En cours — ${_etat#reprise }"
            if [ "$_interrompue" -eq 1 ]; then
                echo "Clôture interrompue à terminer : sh scripts/close-onboarding.sh --check ."
            elif grep -q '^# close-onboarding.sh — vérifie le cadrage' "$REPO/scripts/close-onboarding.sh" 2>/dev/null; then
                echo "L'accueil reste ouvert : le cadrage n'est pas clos tant que close-onboarding.sh n'a pas répondu CLOTURE."
            fi
            _note=${_etat##*|}
            # Une phrase qui reporte ou refuse un réglage ne rouvre pas le sujet.
            # Un choix à faire l'emporte sur « plus tard » : il reste ouvert.
            if printf '%s\n' "$_note" | awk '{ gsub(/\. +/, ".\n"); print }' |
                grep -Ei 'personnalisation|style|préférences|contexte|variantes' |
                awk 'tolower($0) ~ /choisir|trancher|variantes/ || tolower($0) !~ /report|refus|plus tard/ { n = 1 } END { exit !n }' &&
                [ -f "$TARGET/98_configuration/skills/my-project-os/personnalisation.md" ]; then
                echo "Guide à lire avant de répondre : 98_configuration/skills/my-project-os/personnalisation.md (reconstruire les propositions depuis le brouillon enregistré)."
            fi
            {
                printf '%s\n' "$_note" | liens_locaux -
                [ ! -f "$TARGET/scripts/accord.sh" ] || printf '%s\n' "$_note" | (cd "$TARGET" && sh scripts/accord.sh citer)
            } | awk '!vu[$0]++' | while IFS= read -r _c; do
                if dedans "$TARGET/$_c" && [ -f "$TARGET/$_c" ]; then
                    echo "À relire pour reprendre : $_c"
                else
                    echo "À vérifier : le point de reprise désigne un fichier absent ou hors du projet."
                fi
            done
            if printf '%s\n' "$_note" | grep -Eqi 'choisir|à trancher|variantes'; then
                echo "Choix encore ouvert : la personne n'a rien choisi. Reposer la question, n'inscrire ni décision ni tâche à partir d'une recommandation."
            fi
            case "$_etat" in reprise\ adoption*) documents_existants ;; esac ;;
    esac
    exit 0
fi

# Préférences de l'utilisateur sur les propositions de l'assistant (DEC-0056) :
# fichier lu par tout agent, pas une mémoire propre à l'un d'eux. Un refus vaut
# pour la version de la méthode où il a été donné ; --update-method change la
# version, la proposition revient.
PREFS="$TARGET/.myprojectos/preferences"
CUR=$(head -n 1 "$TARGET/VERSION" 2>/dev/null | tr -d '[:space:]')
# Un VERSION propre au projet n'est pas au manifest : la version installée y figure.
if [ -f "$TARGET/.myprojectos/manifest" ] && ! grep -Fxq VERSION "$TARGET/.myprojectos/manifest"; then
    CUR=$(sed -n 's/^version=//p' "$TARGET/.myprojectos/manifest" | head -n 1 | tr -d '[:space:]')
fi
SOCLE_VER=$CUR
# Projet ancien sans VERSION : dater uniquement le refus avec la méthode utilisée.
if [ -z "$SOCLE_VER" ]; then
    SOCLE_VER=$(head -n 1 "$REPO/VERSION" 2>/dev/null | tr -d '[:space:]')
fi
if [ "$MODE" = refus ]; then
    # Rien à refuser sur une paire conforme : répondre « consigné » ferait croire
    # que la proposition en cours (souvent le complément) est écartée.
    if [ "$REFUS_CLE" = alignement-socle-agent ] && sh "$0" --socle "$TARGET" >/dev/null 2>&1; then
        echo "REFUS NON CONSIGNÉ : la paire AGENTS.md + CLAUDE.md est conforme, aucun alignement n'est proposé." >&2
        echo "Pour écarter le complément d'AGENTS.md : sh scripts/check-project.sh --refus \"compléter AGENTS.md\" ." >&2
        exit 1
    fi
    mkdir -p "$TARGET/.myprojectos"
    {
        printf '%s\n' "# Préférences sur les propositions de l'assistant MyProjectOS : <clé>=<version de la méthode au refus>."
        printf '%s\n' "# Le refus tombe à la prochaine mise à jour de la méthode. Supprimer une ligne pour réactiver la proposition."
        grep -v '^#' "$PREFS" 2>/dev/null | grep -v "^$REFUS_CLE="
        printf '%s=%s\n' "$REFUS_CLE" "$SOCLE_VER"
    } > "$PREFS.tmp" && mv "$PREFS.tmp" "$PREFS"
    if [ "$REFUS_CLE" = compaction-progres ]; then
        echo "Refus consigné ($REFUS_CLE=$SOCLE_VER dans .myprojectos/preferences) : l'assistant ne reproposera plus la compaction de PROGRESS.md avant la prochaine mise à jour de la méthode."
    else
        echo "Refus consigné ($REFUS_CLE=$SOCLE_VER dans .myprojectos/preferences) : l'assistant ne reproposera plus l'alignement de la paire avant la prochaine mise à jour de la méthode."
        echo "Il ne couvre pas le complément d'AGENTS.md : sh scripts/check-project.sh --refus \"compléter AGENTS.md\" ."
    fi
    echo "Cette clé ne couvre que cette option. Tout autre refus (synchronisation, outil) s'écrit « Refus : … » sous « Contraintes importantes » de PROGRESS.md."
    exit 0
fi

# PROGRESS.md se remplace, il ne s'empile pas (DEC-0057). Trois signaux, jamais
# bloquants, valables avec ou sans sujets : budget en octets hors bloc projeté,
# lignes barrées, tâche cochée dans TASKS.md encore citée comme à faire.
controle_progres() {
    _pg_issue=0
    _pg="$TARGET/PROGRESS.md"
    [ -f "$_pg" ] || return 0
    _pg_hors=$(awk 'index($0, "<!-- sujets:debut") == 1 { b = 1; next } index($0, "<!-- sujets:fin") == 1 { b = 0; next } !b' "$_pg")
    _pg_oct=$(printf '%s\n' "$_pg_hors" | wc -c | tr -d ' ')
    if [ "$_pg_oct" -gt "$PROGRESS_MAX_OCTETS" ]; then
        warn "PROGRESS.md : $_pg_oct octets hors bloc projeté (budget $PROGRESS_MAX_OCTETS) : compaction à proposer (skill my-project-os)"
        _pg_issue=1
    fi
    _pg_barres=$(printf '%s\n' "$_pg_hors" | grep -c '~~')
    if [ "$_pg_barres" -gt 0 ]; then
        warn "PROGRESS.md : $_pg_barres ligne(s) barrée(s) : ce qui est fait sort du fichier à la clôture"
        _pg_issue=1
    fi
    if [ -f "$TARGET/TASKS.md" ]; then
        _pg_closes=$(LC_ALL=C awk '
            NR == FNR {
                if (match($0, /^[ \t]*- \[[xX]\] (\*\*)?T[-A-Za-z0-9.]*/)) {
                    t = substr($0, RSTART, RLENGTH); sub(/^.*\] (\*\*)?/, "", t); sub(/[.-]+$/, "", t)
                    closes[t] = 1
                }
                next
            }
            FNR == 1 && $0 == "---" { s = 1; fm = 1; next }
            fm && $0 == "---" { s = 0; fm = 0; next }
            /^## / { s = ($0 ~ /^## (Travail en cours|Prochaines étapes)/); next }
            s {
                n = split($0, m, /[^-A-Za-z0-9.]+/)
                for (i = 1; i <= n; i++) {
                    t = m[i]; sub(/[.-]+$/, "", t)
                    if ((t in closes) && !(t in vu)) { vu[t] = 1; l = l " " t }
                }
            }
            END { print l }' "$TARGET/TASKS.md" "$_pg")
        if [ -n "$_pg_closes" ]; then
            warn "PROGRESS.md : tâche(s) cochée(s) dans TASKS.md encore citée(s) dans l'en-tête, « Travail en cours » ou « Prochaines étapes », à vérifier :$_pg_closes"
            _pg_issue=1
        fi
    fi
    [ "$_pg_issue" -eq 0 ] && ok "PROGRESS.md compact ($_pg_oct octets hors bloc projeté, budget $PROGRESS_MAX_OCTETS), sans ligne barrée ni tâche close citée"
    _pg_refus=$(sed -n 's/^compaction-progres=//p' "$PREFS" 2>/dev/null | tail -n 1)
    return 0
}

if [ "$MODE" = progres ]; then
    echo "PROGRESS.md compact :"
    controle_progres
    [ "$_pg_issue" -eq 0 ] && exit 0
    if [ -n "$_pg_refus" ] && [ "$_pg_refus" = "$SOCLE_VER" ]; then
        echo "  Compaction refusée pour v$_pg_refus (.myprojectos/preferences) : ne pas la reproposer avant la prochaine mise à jour de la méthode."
        exit 3
    fi
    echo "  Compaction à proposer (skill my-project-os). Refus durable : sh scripts/check-project.sh --progres-refus ."
    exit 2
fi

# Type du projet, lu dans le frontmatter de PROJECT.md.
TYPE=$(fm_val "$TARGET/PROJECT.md" type)
case "$TYPE" in
    Core|Life|Code|Hybrid) ;;
    *) TYPE="(inconnu)" ;;
esac
echo "Projet : $(basename -- "$(cd "$TARGET" && pwd)")  —  type déclaré : $TYPE"

# Le repo méthode lui-même contient des gabarits (templates/), des exemples
# (examples/), des documents de travail (PLAN/) et une spec de formats
# (NAMING-CONVENTIONS.md) volontairement non conformes aux scans de contenu :
# on les exclut pour que le dogfooding reste propre. Un projet normal n'a pas
# ces dossiers, l'exclusion ne s'applique donc qu'au repo méthode.
# 99_archive/ est exclu depuis DEC-0041 : zone froide, consultée sur demande,
# dont les identifiants CHG-/DEC- ne doivent pas déclencher « cité non défini ».
# Exclusions valables pour TOUT projet : code tiers (un projet Code scannerait
# sinon ses dépendances : lenteur et faux positifs) et dossiers de skills, qui
# sont des instructions d'agent distribuées par le dépôt méthode, pas des
# documents du projet — leurs placeholders et leurs identifiants DEC-/CHG-
# appartiennent au registre du dépôt méthode, pas à celui du projet cible.
EXCLUDES="--exclude-dir=node_modules --exclude-dir=.venv --exclude-dir=vendor --exclude-dir=skills"
if [ -d "$TARGET/templates/core" ] && [ -f "$TARGET/structures/core-tree.md" ]; then
    EXCLUDES="$EXCLUDES --exclude-dir=templates --exclude-dir=examples --exclude-dir=PLAN --exclude-dir=99_archive --exclude=NAMING-CONVENTIONS.md"
    echo "  (repo méthode détecté : gabarits, exemples, PLAN/ et 99_archive/ exclus des scans de contenu)"
fi

# --- 0. Alignement avec la version de la méthode -----------------------------
# Contrôle PUREMENT LOCAL : il compare l'empreinte de PROJECT.md au fichier VERSION
# du projet, tous deux posés ensemble à l'installation puis rafraîchis ensemble par
# --update-method. Il détecte donc une mise à jour à moitié appliquée, PAS l'existence
# d'une version plus récente en amont : sans réseau, c'est impossible à savoir.
# Ne jamais formuler son verdict en « version courante », c'était le défaut corrigé
# par DEC-0039 (un projet à neuf versions de retard s'entendait répondre que tout allait
# bien). La détection amont est le rôle de check-update.sh, rappelé ici et déclenché
# au rituel de reprise par la skill assistant.
if [ "$MODE" = complet ]; then
echo "Version de la méthode :"
[ -z "$MAJ_INTERROMPUE" ] || fail "$MAJ_INTERROMPUE"
PRJ=$(sed -n 's/^version_methode:[[:space:]]*//p' "$TARGET/PROJECT.md" | head -n 1 | tr -d '[:space:]')
if [ -z "$CUR" ]; then
    warn "version installée introuvable ($TARGET/VERSION absent ou vide)"
elif [ -z "$PRJ" ] || [ "$PRJ" = "<VERSION>" ]; then
    warn "projet sans empreinte de version (créé avant le versionnement) ; version courante v$CUR"
else
    case "$(ver_cmp "$PRJ" "$CUR")" in
        eq) [ -n "$MAJ_INTERROMPUE" ] || ok "empreinte cohérente : projet installé en v$PRJ (contrôle local ; pour savoir si une version plus récente est publiée : sh scripts/check-update.sh)" ;;
        lt) warn "PROJECT.md déclare v$PRJ mais les artefacts installés sont en v$CUR : mise à jour à moitié appliquée, relancer --update-method" ;;
        gt) warn "PROJECT.md déclare v$PRJ, plus récent que les artefacts installés (v$CUR) : mise à jour à moitié appliquée, relancer --update-method" ;;
    esac
fi

# --- 1. Fichiers sacrés Core -------------------------------------------------
echo "Fichiers sacrés Core :"
for f in PROJECT PROGRESS CHANGELOG TASKS DECISIONS; do
    if [ -f "$TARGET/$f.md" ]; then ok "$f.md"; else fail "$f.md manquant"; fi
done
fi

# --- 1bis. Socle agent : paire AGENTS.md + CLAUDE.md, racine et zones ---------
# Règle de la paire (DEC-0055) : partout où vivent des instructions d'agent,
# AGENTS.md porte tout le contenu et CLAUDE.md ne contient que la ligne
# @AGENTS.md. Claude Code lit CLAUDE.md en priorité et ignore un AGENTS.md
# dès qu'un CLAUDE.md existe au-dessus : sans la paire, un fichier de zone est
# muet pour lui. Codex ne lit que AGENTS.md. Contrôle de dérive, avertissement
# seulement (le contenu appartient au projet).
echo "Socle agent (paire AGENTS.md + CLAUDE.md) :"
_socle_issue=0
# Hors périmètre : dépendances, archives, dossiers cachés, 98_configuration/
# (skills tierces). Dans l'atelier méthode, templates/ et examples/ sont des
# gabarits, pas des instructions actives.
_socle_skip=/dev/null/aucun
[ -d "$TARGET/.myprojectos/publish" ] && _socle_skip="$TARGET/templates"
_socle_skip2=/dev/null/aucun
[ -d "$TARGET/.myprojectos/publish" ] && _socle_skip2="$TARGET/examples"
_socle_dirs=$( { printf '%s\n' "$TARGET"; find "$TARGET" \( -name .git -o -name node_modules -o -name 99_archive -o -path "$TARGET/.*" \
    -o -path "$TARGET/98_configuration" -o -path "$_socle_skip" -o -path "$_socle_skip2" \) -prune \
    -o \( -name AGENTS.md -o -name CLAUDE.md \) -print 2>/dev/null | sed 's#/[^/]*$##'; } | sort -u)
_socle_ifs=$IFS
IFS='
'
for _d in $_socle_dirs; do
    IFS=$_socle_ifs
    _rel=${_d#"$TARGET"}; _rel=${_rel#/}
    _lbl=${_rel:-racine}
    _a="$_d/AGENTS.md"; _c="$_d/CLAUDE.md"
    if sortant "$_a" || sortant "$_c"; then
        warn "$_lbl : AGENTS.md ou CLAUDE.md sort du projet (lien symbolique), non lu"
        _socle_issue=1
        IFS='
'
        continue
    fi
    if [ ! -f "$_a" ] && [ ! -f "$_c" ]; then
        warn "$_lbl : aucune instruction d'agent (ni AGENTS.md ni CLAUDE.md) : poser la paire depuis templates/core/"
        _socle_issue=1
        IFS='
'
        continue
    fi
    if [ ! -f "$_a" ]; then
        warn "$_lbl : AGENTS.md manquant (Codex et Hermès sans instructions ; le CLAUDE.md doit le porter, puis se réduire à @AGENTS.md)"
        _socle_issue=1
    fi
    if [ ! -f "$_c" ]; then
        warn "$_lbl : CLAUDE.md manquant (paire incomplète : Claude Code ignore cet AGENTS.md dès qu'un CLAUDE.md existe au-dessus). Créer CLAUDE.md contenant @AGENTS.md"
        _socle_issue=1
    else
        _body=$(grep -v '^[[:space:]]*$' "$_c" | sed 's/^[[:space:]]*//;s/[[:space:]]*$//')
        if [ "$_body" != "@AGENTS.md" ]; then
            warn "$_lbl : CLAUDE.md porte autre chose que la ligne @AGENTS.md (dérive : le contenu va dans AGENTS.md)"
            _socle_issue=1
        fi
    fi
    if [ -z "$_rel" ] && [ -f "$_a" ] && ! grep -q '^## Rituels de session' "$_a"; then
        warn "racine : AGENTS.md sans la section « Rituels de session » de la méthode (y fusionner le gabarit templates/core/AGENTS.md du dépôt méthode)"
        _socle_issue=1
    fi
    if [ -f "$_a" ] && grep -qiE 'source (unique|de v[ée]rit[ée]).{0,40}CLAUDE\.md|lis(ez)?[^.]{0,40}CLAUDE\.md[^.]{0,20}(d.abord|en premier)' "$_a"; then
        warn "$_lbl : AGENTS.md désigne CLAUDE.md comme source (sens inversé)"
        _socle_issue=1
    fi
    if [ -n "$_rel" ]; then
        case "$_rel" in
            02_sujets) warn "02_sujets : pas de fichier d'instructions à ce niveau (zones = 02_sujets/Sxx_…/)"; _socle_issue=1 ;;
            */*/*) warn "$_rel : fichier d'instructions trop profond (une seule descente, racine + zone)"; _socle_issue=1 ;;
            */*) case "$_rel" in 02_sujets/*) : ;; *) warn "$_rel : fichier d'instructions trop profond (une seule descente, racine + zone)"; _socle_issue=1 ;; esac ;;
        esac
        if [ -f "$_a" ] && [ "$(wc -c < "$_a" | tr -d ' ')" -gt 8000 ]; then
            warn "$_rel/AGENTS.md : plus de 8 000 caractères (cible : découper la zone)"
            _socle_issue=1
        fi
    fi
    IFS='
'
done
IFS=$_socle_ifs
[ "$_socle_issue" -eq 0 ] && ok "paire AGENTS.md + CLAUDE.md conforme partout ($(printf '%s\n' "$_socle_dirs" | wc -l | tr -d ' ') emplacement(s))"
_socle_refus=$(sed -n 's/^alignement-socle-agent=//p' "$PREFS" 2>/dev/null | tail -n 1)
if [ "$_socle_issue" -eq 1 ]; then
    if [ -n "$_socle_refus" ] && [ "$_socle_refus" = "$SOCLE_VER" ]; then
        echo "  Alignement refusé pour v$_socle_refus (.myprojectos/preferences) : ne pas le reproposer avant la prochaine mise à jour de la méthode."
        [ "$MODE" = socle ] && exit 3
    else
        echo "  Alignement à proposer (skill my-project-os). Refus durable : sh scripts/check-project.sh --socle-refus ."
        [ "$MODE" = socle ] && exit 2
    fi
fi
[ "$MODE" = socle ] && exit 0

# --- 2. Extensions selon le type ---------------------------------------------
if [ "$TYPE" = "(inconnu)" ]; then
    warn "PROJECT.md : type absent ou invalide dans l'en-tête (Core, Life, Code ou Hybrid). Faire confirmer le type."
fi
if [ -f "$TARGET/PROGRESS.md" ]; then
    PROGRESS_TYPE=$(fm_val "$TARGET/PROGRESS.md" type)
    case "$PROGRESS_TYPE" in
        Core|Life|Code|Hybrid)
            if [ "$TYPE" != "(inconnu)" ] && [ "$TYPE" != "$PROGRESS_TYPE" ]; then
                warn "PROGRESS.md : type $PROGRESS_TYPE différent de PROJECT.md ($TYPE). Faire confirmer le type avant d'aligner les en-têtes."
            fi ;;
        *) warn "PROGRESS.md : type absent ou invalide dans l'en-tête. Vérifier avec l'utilisateur le type déclaré dans PROJECT.md ($TYPE)." ;;
    esac
fi

# Un ensemble complet peut révéler une ancienne greffe incohérente. Un fichier
# isolé (par exemple ARCHITECTURE.md) ne permet pas de conclure.
check_extension() {
    _extension=$1
    shift
    case "$TYPE" in
        "$_extension"|Hybrid)
            echo "Extension $_extension :"
            for f do
                if [ -f "$TARGET/$f.md" ]; then ok "$f.md"; else fail "$f.md manquant (type $TYPE)"; fi
            done ;;
        Core|Life|Code)
            for f do
                [ -f "$TARGET/$f.md" ] || return 0
            done
            warn "Tous les fichiers de l'extension $_extension sont présents mais le type déclaré est $TYPE. Faire confirmer le type du projet." ;;
    esac
}
check_extension Life PREUVES ECHEANCES CORRESPONDANCES
check_extension Code CONSTITUTION STACK_VALIDATION ARCHITECTURE SPECS TEST_PLAN IMPACT_ANALYSIS RELEASE

# --- 2ter. Life : organisation thématique (02_sujets/) -----------------------
# DEC-0032/DEC-0033 : au-delà de ~5 fichiers de travail thématiques (hors
# fichiers sacrés et extensions connues) à la racine, un projet Life gagne à
# ranger par sujet plutôt qu'à accumuler. 02_sujets/ est le nom SUGGÉRÉ par la
# méthode, pas imposé : un dossier 02_<autre-nom> (ex. 02_thematique/) choisi
# par l'utilisateur suffit à considérer le projet déjà organisé, sans re-nager
# à chaque fois (voir DECISIONS.md du projet pour la justification du nom).
# Avertissement, jamais bloquant : ranger reste un geste humain (voir
# le RETEX correspondant).
case "$TYPE" in
    *Life*|*Hybrid*)
        _slot02_used=0
        for _d in "$TARGET"/02_*/; do
            [ -d "$_d" ] || continue
            [ "$(basename -- "$_d")" = "02_work" ] && continue
            _slot02_used=1
        done
        if [ "$_slot02_used" -eq 0 ]; then
            _sacred="PROJECT PROGRESS CHANGELOG TASKS DECISIONS AGENTS CLAUDE PREUVES ECHEANCES CORRESPONDANCES SUJETS README CONSTITUTION STACK_VALIDATION ARCHITECTURE SPECS TEST_PLAN IMPACT_ANALYSIS RELEASE"
            _root_md_count=0
            for _f in "$TARGET"/*.md; do
                [ -f "$_f" ] || continue
                _base=$(basename -- "$_f" .md)
                case " $_sacred " in *" $_base "*) continue ;; esac
                _root_md_count=$((_root_md_count + 1))
            done
            if [ "$_root_md_count" -ge 5 ]; then
                warn "$_root_md_count fichiers .md thématiques à la racine, aucun dossier 02_* pour les ranger : envisager l'organisation par sujets (02_sujets/ suggéré, structures/life-tree.md)"
            fi
        fi
        ;;
esac

# --- 2quater. Progrès par sujet (02_*/Sxx_*/PROGRESS.md, DEC-0053) -----------
# Actif dès qu'un dossier de sujet existe, quel que soit le type déclaré. Le
# parent ne porte qu'une projection déterministe de l'en-tête de chaque progrès
# local (scripts/sync-progress.sh) : on vérifie ici les en-têtes, la fraîcheur
# des seuls sujets actifs (un sujet en pause peut légitimement dormir), l'âge
# des sujets clos (à archiver), la carte 02_sujets/INDEX.md et la
# synchronisation du parent. Avertissements uniquement : tenir un sujet reste
# un jugement, et un parent en retard se répare d'une commande.
_subj_seen=0
_subj_issue=0
_subj_dir=""
_subj_ids=""
CLOS_ARCHIVE_DAYS=30
for _sd in "$TARGET"/02_*/S[0-9][0-9]_*/; do
    [ -d "$_sd" ] || continue
    [ "$_subj_seen" -eq 0 ] && echo "Progrès par sujet :"
    _subj_seen=1
    _subj_dir=$(dirname -- "${_sd%/}")
    _srel=${_sd#"$TARGET"/}; _srel=${_srel%/}
    _sname=${_srel##*/}; _sid=${_sname%%_*}
    case " $_subj_ids " in
        *" $_sid "*) warn "$_srel/ : identifiant $_sid déjà porté par un autre dossier"; _subj_issue=1 ;;
    esac
    _subj_ids="$_subj_ids $_sid"
    _sp="${_sd}PROGRESS.md"
    if ! dedans "${_sd%/}" || sortant "$_sp"; then
        warn "$_srel/ : sort du projet (lien symbolique), non lu"
        _subj_issue=1
        continue
    fi
    if [ ! -f "$_sp" ]; then
        warn "$_srel/ sans PROGRESS.md : poser le gabarit (sh scripts/sujet.sh new, ou templates/extensions/life/02_sujets/). Exigé pour mettre à jour la méthode (DEC-0058)"
        _subj_issue=1
        continue
    fi
    _v=$(fm_val "$_sp" sujet)
    [ "$_v" = "$_sid" ] || { warn "$_srel/PROGRESS.md : champ sujet « $_v » différent du dossier ($_sid)"; _subj_issue=1; }
    _st=$(fm_val "$_sp" statut)
    case "$_st" in
        actif|"en pause"|clos) ;;
        *) warn "$_srel/PROGRESS.md : statut « $_st » hors actif / en pause / clos"; _subj_issue=1 ;;
    esac
    _maj=$(fm_val "$_sp" derniere_maj)
    _age=""
    case "$_maj" in
        [0-9][0-9][0-9][0-9]-[0-9][0-9]-[0-9][0-9]) _age=$(days_since "$_maj") ;;
        *) warn "$_srel/PROGRESS.md : derniere_maj absente ou hors YYYY-MM-DD"; _subj_issue=1 ;;
    esac
    if [ -n "$_age" ]; then
        if [ "$_st" = "actif" ] && [ "$_age" -gt "$STALE_DAYS" ]; then
            warn "$_srel/PROGRESS.md : sujet actif non mis à jour depuis $_age jours (seuil $STALE_DAYS) : le mettre à jour ou le passer en pause"
            _subj_issue=1
        elif [ "$_st" = "clos" ] && [ "$_age" -gt "$CLOS_ARCHIVE_DAYS" ]; then
            warn "$_srel/ : clos depuis $_age jours : à archiver (sh scripts/sujet.sh archive $_sid), décision humaine"
            _subj_issue=1
        fi
    fi
    for _pair in "etat:état" "prochaine_action:prochaine action"; do
        _key=${_pair%%:*}; _lbl=${_pair#*:}
        _val=$(fm_val "$_sp" "$_key")
        if [ -z "$_val" ]; then
            [ "$_st" = "clos" ] && [ "$_key" = "prochaine_action" ] && continue
            warn "$_srel/PROGRESS.md : $_lbl non renseigné(e) (champ $_key, c'est ce qui remonte dans le parent)"
            _subj_issue=1
        else
            _len=$(printf '%s' "$_val" | wc -m | tr -d ' ')
            if [ "${_len:-0}" -gt 200 ]; then
                warn "$_srel/PROGRESS.md : $_lbl de $_len caractères (> 200) : une phrase, le détail va dans le corps du fichier"
                _subj_issue=1
            fi
        fi
    done
    _idx="$_subj_dir/INDEX.md"
    if [ -f "$_idx" ] && dedans "$_idx"; then
        if ! grep -q "^| \`${_sid}_" "$_idx" 2>/dev/null; then
            warn "${_idx#"$TARGET"/} : aucune ligne pour $_sid (objet du sujet manquant dans la carte)"
            _subj_issue=1
        elif grep "^| \`${_sid}_" "$_idx" | grep -q '<à compléter'; then
            warn "${_idx#"$TARGET"/} : objet de $_sid resté « à compléter »"
            _subj_issue=1
        fi
    fi
done
if [ "$_subj_seen" -eq 1 ]; then
    _idx="$_subj_dir/INDEX.md"
    if sortant "$_idx"; then
        warn "${_idx#"$TARGET"/} sort du projet (lien symbolique), non lu"
        _subj_issue=1
    elif [ ! -f "$_idx" ]; then
        warn "${_subj_dir#"$TARGET"/}/INDEX.md absent : la carte des sujets (objet de chacun) manque (gabarit templates/extensions/life/02_sujets/INDEX.md)"
        _subj_issue=1
    else
        # Lignes de la carte vers un dossier disparu (archivé sans retirer la ligne).
        for _cited in $(grep -oE '^\| `S[0-9][0-9]_[^`]*`' "$_idx" 2>/dev/null | tr -d '|` '); do
            [ -d "$_subj_dir/$_cited" ] || { warn "${_idx#"$TARGET"/} cite $_cited/ qui n'existe plus (lien cassé)"; _subj_issue=1; }
        done
    fi
    if [ -f "$REPO/scripts/sync-progress.sh" ]; then
        _sync_out=$(sh "$REPO/scripts/sync-progress.sh" --check "$TARGET" 2>/dev/null)
        case $? in
            0) ;;
            1) warn "PROGRESS.md en retard sur les sujets : lancer sh scripts/sync-progress.sh (le hook et le rituel de clôture le font normalement seuls)"; _subj_issue=1 ;;
            2) warn "PROGRESS.md sans zone « sujets » : poser les marqueurs <!-- sujets:debut --> / <!-- sujets:fin --> dans « État actuel » (gabarit templates/core/PROGRESS.md), puis sh scripts/sync-progress.sh"; _subj_issue=1 ;;
        esac
    else
        warn "scripts/sync-progress.sh absent : projection du parent non vérifiable (relancer init-project.sh --update-method)"
        _subj_issue=1
    fi
    # Le parent hors bloc projeté reste court : le détail vit dans les sujets.
    if [ -f "$TARGET/PROGRESS.md" ]; then
        _outside=$(awk 'index($0, "<!-- sujets:debut") == 1 { inb = 1; next } index($0, "<!-- sujets:fin") == 1 { inb = 0; next } !inb { n++ } END { print n + 0 }' "$TARGET/PROGRESS.md")
        if [ "${_outside:-0}" -gt 120 ]; then
            warn "PROGRESS.md : $_outside lignes hors bloc projeté (> 120) : le détail d'une activité va dans le progrès de son sujet, ou dans un nouveau sujet"
            _subj_issue=1
        fi
    fi
    [ "$_subj_issue" -eq 0 ] && ok "progrès par sujet complets, carte alignée, parent synchronisé"
fi

if [ -f "$TARGET/docs/INDEX.md" ]; then
    echo "Extension Knowledge :"
    for f in docs/INDEX.md docs/kb_governance.md; do
        if [ -f "$TARGET/$f" ]; then ok "$f"; else warn "$f manquant alors que Knowledge semble actif"; fi
    done
    if [ -f "$TARGET/SUJETS.md" ]; then
        if grep -q '<sujet-canonique>' "$TARGET/SUJETS.md" 2>/dev/null; then
            warn "SUJETS.md présent mais resté en gabarit (<sujet-canonique>) : le remplir ou le retirer"
        else
            ok "SUJETS.md (routeur métier)"
        fi
    else
        warn "SUJETS.md absent : recommandé pour router les demandes métier (alias -> sujet -> source fraîche)"
    fi
fi

# --- 3. Fraîcheur de PROGRESS.md ---------------------------------------------
echo "Fraîcheur :"
if [ -f "$TARGET/PROGRESS.md" ]; then
    MAJ=$(sed -n 's/^derniere_maj:[[:space:]]*//p' "$TARGET/PROGRESS.md" | head -n 1)
    if [ -z "$MAJ" ] || [ "$MAJ" = "YYYY-MM-DD" ]; then
        warn "PROGRESS.md : champ derniere_maj absent ou non renseigné"
    else
        TS=""
        if date -j -f "%Y-%m-%d" "$MAJ" +%s >/dev/null 2>&1; then
            TS=$(date -j -f "%Y-%m-%d" "$MAJ" +%s)        # BSD / macOS
        elif date -d "$MAJ" +%s >/dev/null 2>&1; then
            TS=$(date -d "$MAJ" +%s)                       # GNU / Linux
        fi
        if [ -z "$TS" ]; then
            warn "PROGRESS.md : derniere_maj='$MAJ' illisible (format attendu YYYY-MM-DD)"
        else
            AGE=$(( ( $(date +%s) - TS ) / 86400 ))
            if [ "$AGE" -lt 0 ]; then
                warn "PROGRESS.md : derniere_maj='$MAJ' est dans le futur"
            elif [ "$AGE" -gt "$STALE_DAYS" ]; then
                warn "PROGRESS.md non mis à jour depuis $AGE jours (seuil $STALE_DAYS)"
            else
                ok "PROGRESS.md à jour ($AGE j)"
            fi
        fi
    fi
fi

# --- 3bis. PROGRESS.md compact (DEC-0057) --------------------------------------
echo "PROGRESS.md compact :"
controle_progres

if [ -f "$TARGET/PROGRESS.md" ]; then
    _structure=$(accueil_etat complet)
    case "$_structure" in
        structure) warn "PROGRESS.md : rubrique Travail en cours absente ou en double. Vérifier le point de reprise." ;;
        conflit) warn "PROGRESS.md : ligne Accueil invalide ou en double." ;;
        manque\ *) warn "PROGRESS.md : rubriques du gabarit absentes, vérifier la conservation du suivi — ${_structure#manque }" ;;
    esac
fi

# --- 3ter. Références de personnalisation --------------------------------------
# Les fiches sont facultatives : leur absence ne se signale jamais. Seul un lien
# qui les désigne et ne mène à aucun fichier du projet est signalé, sans afficher de contenu ni
# de chemin libre (il peut nommer une personne). Un refus ne porte pas de lien.
_perso_casses=""
noter_lien() {
    case " $_perso_casses " in *" $1 "*) ;; *) _perso_casses="$_perso_casses $1" ;; esac
}
# Vrai si le lien mène à un fichier non vide situé dans le projet : une fiche ne
# se partage pas entre projets.
fichier_du_projet() {
    dedans "$1" && [ -f "$1" ] && [ -s "$1" ]
}
controle_liens_perso() {
    # controle_liens_perso <fichier relatif> <section|""> <tous|fiches>
    [ -f "$TARGET/$1" ] && dedans "$TARGET/$1" || return 0
    _base=$(dirname -- "$TARGET/$1")
    _liens=$(liens_locaux "$TARGET/$1" "$2")
    while IFS= read -r _c; do
        [ -n "$_c" ] || continue
        _canon=""
        case "${_c##*/}" in
            preferences.md|contexte.md|style-ecriture.md|identite-visuelle.md)
                case "$_c" in
                    *01_context/*) _canon=${_c##*/} ;;
                    */*) ;;
                    *) case "$1" in 01_context/*) _canon=$_c ;; esac ;;
                esac ;;
        esac
        [ "$3" = tous ] || [ -n "$_canon" ] || continue
        case "$_c" in
            /*) noter_lien "$1(lien-absolu)" ;;
            *) fichier_du_projet "$_base/$_c" || noter_lien "$1${_canon:+($_canon)}" ;;
        esac
    done <<EOF_LIENS
$_liens
EOF_LIENS
}
controle_liens_perso PROJECT.md "Références de personnalisation" tous
controle_liens_perso PROJECT.md "" fiches
controle_liens_perso PROGRESS.md "" fiches
for _f in preferences contexte style-ecriture identite-visuelle; do
    fiche_reconnue "01_context/$_f.md" && controle_liens_perso "01_context/$_f.md" "" tous
done
for _l in $_perso_casses; do
    warn "référence de personnalisation introuvable ou hors du projet, dans ${_l} : rétablir la source ou retirer le lien"
done
for _l in $(sans_lien); do
    warn "$_l appliquée sans lien sous « Références de personnalisation » de PROJECT.md, à ajouter : $(lien_attendu "$_l")"
done

# --- 4. Placeholders résiduels -----------------------------------------------
echo "Substitution des gabarits :"
# NB : $EXCLUDES après --include (BSD grep applique la dernière option qui matche).
# shellcheck disable=SC2086 # EXCLUDES volontairement éclaté en mots
PH=$(grep -rl "<NomDuProjet>" "$TARGET" --include="*.md" $EXCLUDES 2>/dev/null)
if [ -n "$PH" ]; then
    # Boucle sans pipe : le compteur WARNS doit s'incrémenter dans le shell courant.
    while IFS= read -r p; do
        [ -n "$p" ] || continue
        warn "placeholder <NomDuProjet> dans ${p#"$TARGET"/}"
    done <<EOF_PH
$PH
EOF_PH
else
    ok "aucun <NomDuProjet> résiduel"
fi

# --- 5. Références croisées DEC- / CHG- --------------------------------------
echo "Références croisées :"
check_refs() {
    # check_refs <regex-id> <fichier-registre> <motif-définition>
    _re=$1; _reg=$2; _defprefix=$3
    [ -f "$TARGET/$_reg" ] || { warn "$_reg absent : références non vérifiables"; return; }
    _defined=$(grep -hoE "$_re" "$TARGET/$_reg" 2>/dev/null | sort -u)
    # RETEX/ est exclu des citations : un retour d'expérience relate ce qui s'est
    # passé ailleurs et cite légitimement des identifiants d'autres projets (ex.
    # CHG-20260714-1945, entrée du CHANGELOG de un projet Life). Son propre suivi de
    # clôture est contrôlé par la section 11, pas ici.
    # shellcheck disable=SC2086
    _cited=$(grep -rhoE "$_re" "$TARGET" --include="*.md" --exclude-dir=RETEX $EXCLUDES 2>/dev/null | sort -u)
    _missing=0
    for id in $_cited; do
        if ! printf '%s\n' "$_defined" | grep -qx "$id"; then
            warn "$id cité mais non défini dans $_reg"
            _missing=1
        fi
    done
    [ "$_missing" -eq 0 ] && ok "toutes les références $_defprefix pointent vers une entrée existante"
}
check_refs 'DEC-[0-9]{4}' DECISIONS.md DEC-
check_refs 'CHG-[0-9]{8}-[0-9]{4}' CHANGELOG.md CHG-

# --- 6. Format de date (convention YYYY-MM-DD) -------------------------------
echo "Format de date :"
_bad_date=0

# 6a. Champs de frontmatter datés : doivent être en YYYY-MM-DD.
for pair in "PROJECT.md:cree_le" "PROGRESS.md:derniere_maj" "PROGRESS.md:cree_le"; do
    _file=${pair%%:*}; _field=${pair#*:}
    [ -f "$TARGET/$_file" ] || continue
    _val=$(sed -n "s/^$_field:[[:space:]]*//p" "$TARGET/$_file" | head -n 1 | tr -d '[:space:]')
    [ -n "$_val" ] || continue
    case "$_val" in
        [0-9][0-9][0-9][0-9]-[0-9][0-9]-[0-9][0-9]|YYYY-MM-DD) : ;;
        *) warn "$_file : champ $_field='$_val' n'est pas au format YYYY-MM-DD"; _bad_date=1 ;;
    esac
done

# 6b. Dates JJ/MM/AAAA dans le contenu (format français).
# shellcheck disable=SC2086
_slash_n=$(grep -rhoE '[0-9]{1,2}/[0-9]{1,2}/20[0-9]{2}' "$TARGET" --include='*.md' $EXCLUDES 2>/dev/null | wc -l | tr -d ' ')
if [ "${_slash_n:-0}" -gt 0 ]; then
    warn "$_slash_n date(s) au format JJ/MM/AAAA (attendu YYYY-MM-DD), ex :"
    # shellcheck disable=SC2086
    grep -rnE '[0-9]{1,2}/[0-9]{1,2}/20[0-9]{2}' "$TARGET" --include='*.md' $EXCLUDES 2>/dev/null | head -n 3 |
        while IFS= read -r _l; do printf '           %s\n' "${_l#"$TARGET"/}"; done
    _bad_date=1
fi

# 6c. Un courrier peut garder les dates françaises. Le registre
# CORRESPONDANCES.md et les autres fichiers de suivi restent contrôlés.
_mois='janvier|février|fevrier|mars|avril|mai|juin|juillet|août|aout|septembre|octobre|novembre|décembre|decembre'
_dates_excludes=$EXCLUDES
case "$TYPE" in
    Life|Hybrid) _dates_excludes="$_dates_excludes --exclude-dir=05_correspondances" ;;
esac
# shellcheck disable=SC2086
_lit_n=$(grep -rhniE "[0-9]{1,2} ($_mois) 20[0-9]{2}" "$TARGET" --include='*.md' $_dates_excludes 2>/dev/null | wc -l | tr -d ' ')
if [ "${_lit_n:-0}" -gt 0 ]; then
    warn "$_lit_n date(s) en toutes lettres (mois en français), à passer en YYYY-MM-DD"
    _bad_date=1
fi

[ "$_bad_date" -eq 0 ] && ok "dates au format YYYY-MM-DD"

# --- 7. Taille des fichiers de contexte agent (limite de troncature Hermès) --
# Hermès Agent (Nous Research) charge AGENTS.md/CLAUDE.md/.hermes.md/SOUL.md/
# .cursorrules dans son prompt système, tronqués par défaut à 20 000 caractères
# (context_file_max_chars). Un fichier tronqué prive Hermès d'instructions en
# usage mobile, sans historique de conversation pour compenser. Voir DEC-0020.
echo "Taille des fichiers de contexte agent (limite Hermès) :"
HERMES_MAX_CHARS=20000
for f in AGENTS.md CLAUDE.md .hermes.md SOUL.md .cursorrules; do
    [ -f "$TARGET/$f" ] && dedans "$TARGET/$f" || continue
    _size=$(wc -c < "$TARGET/$f" | tr -d ' ')
    if [ "$_size" -gt "$HERMES_MAX_CHARS" ]; then
        warn "$f : $_size caractères (> $HERMES_MAX_CHARS) : Hermès Agent le tronque par défaut (context_file_max_chars)"
    else
        ok "$f : $_size caractères (sous la limite Hermès de $HERMES_MAX_CHARS)"
    fi
done

# --- 8. Navigation Knowledge : orphelins, liens cassés, budgets de taille -----
# Seuils indicatifs documentés dans kb_governance.md : niveau 1 <= 200 lignes,
# niveau 2 <= 300 lignes. Avertissements uniquement, jamais bloquant.
if [ -f "$TARGET/docs/INDEX.md" ]; then
    echo "Navigation Knowledge :"
    _kb_issue=0

    # 8a. Orphelins : document présent sur disque mais absent de docs/INDEX.md.
    for _dir in 01_global 02_domains 03_details runbooks; do
        [ -d "$TARGET/docs/$_dir" ] || continue
        for _f in "$TARGET/docs/$_dir"/*.md "$TARGET/docs/$_dir"/*/*.md; do
            [ -f "$_f" ] || continue
            _rel=${_f#"$TARGET"/docs/}
            if ! grep -qF "$_rel" "$TARGET/docs/INDEX.md" 2>/dev/null; then
                warn "docs/$_rel absent de docs/INDEX.md (document orphelin)"
                _kb_issue=1
            fi
        done
    done

    # 8b. Liens cassés : chemin cité dans docs/INDEX.md mais introuvable sur disque.
    _cited_paths=$(grep -oE '(0[123]_[a-z]+|runbooks|plan)/[A-Za-z0-9._/-]+\\.md' "$TARGET/docs/INDEX.md" 2>/dev/null | sort -u)
    if [ -n "$_cited_paths" ]; then
        while IFS= read -r _p; do
            [ -n "$_p" ] || continue
            if [ ! -f "$TARGET/docs/$_p" ]; then
                warn "docs/INDEX.md cite docs/$_p qui n'existe pas (lien cassé)"
                _kb_issue=1
            fi
        done <<EOF_KBLINKS
$_cited_paths
EOF_KBLINKS
    fi

    # 8b-bis. Liens cassés depuis SUJETS.md (routeur métier) : chemins .md cités mais introuvables.
    if [ -f "$TARGET/SUJETS.md" ]; then
        _sujets_paths=$(grep -oE '[A-Za-z0-9_./-]+\\.md' "$TARGET/SUJETS.md" 2>/dev/null | sort -u)
        if [ -n "$_sujets_paths" ]; then
            while IFS= read -r _p; do
                [ -n "$_p" ] || continue
                case "$_p" in
                    *.md) ;;
                    *) continue ;;
                esac
                if [ ! -f "$TARGET/$_p" ] && [ ! -f "$TARGET/docs/$_p" ]; then
                    warn "SUJETS.md cite $_p qui n'existe pas (lien cassé)"
                    _kb_issue=1
                fi
            done <<EOF_KBSJ
$_sujets_paths
EOF_KBSJ
        fi
    fi

    # 8c. Budgets de taille par niveau.
    # Sommaire : SUJETS.md + INDEX.md cumulés <= 200 lignes (coût permanent, jamais de substance).
    _carte_lines=0
    for _carte_f in "$TARGET/SUJETS.md" "$TARGET/docs/INDEX.md"; do
        [ -f "$_carte_f" ] && _carte_lines=$((_carte_lines + $(wc -l < "$_carte_f" | tr -d ' ')))
    done
    if [ "$_carte_lines" -gt 200 ]; then
        warn "sommaire (SUJETS.md + docs/INDEX.md) : $_carte_lines lignes cumulées (> 200) : le sommaire doit rester un sommaire (pointeurs uniquement)"
        _kb_issue=1
    fi
    for _f in "$TARGET/docs/01_global"/*.md; do
        [ -f "$_f" ] && dedans "$_f" || continue
        _n=$(wc -l < "$_f" | tr -d ' ')
        if [ "$_n" -gt 200 ]; then
            warn "${_f#"$TARGET"/} : $_n lignes (> 200) : envisager de scinder vers le niveau 2"
            _kb_issue=1
        fi
    done
    for _f in "$TARGET/docs/02_domains"/*.md "$TARGET/docs/02_domains"/*/*.md; do
        [ -f "$_f" ] && dedans "$_f" || continue
        _n=$(wc -l < "$_f" | tr -d ' ')
        if [ "$_n" -gt 300 ]; then
            warn "${_f#"$TARGET"/} : $_n lignes (> 300) : envisager de scinder vers le niveau 3"
            _kb_issue=1
        fi
    done

    # 8d. Sauvegardes .bak hors zone froide (violation de circulation documentée [chemin serveur]).
    while IFS= read -r _bak; do
        [ -n "$_bak" ] || continue
        case "$_bak" in
            *99_archive/*) continue ;;
        esac
        warn "${_bak#\"$TARGET\"/} : fichier .bak hors 99_archive/ (archiver ou supprimer)"
        _kb_issue=1
    done <<EOF_KBBK
$(find "$TARGET" -name '*.bak*' -not -path '*/99_archive/*' -not -path '*/.git/*' 2>/dev/null)
EOF_KBBK

    [ "$_kb_issue" -eq 0 ] && ok "index aligné avec le disque, budgets de taille respectés"
fi

# --- 9. Dossiers racine : quasi-doublons et collisions de préfixe -------------
# RETEX d'un projet Life (2026-07-09) : 99_archives/ a vécu deux jours à côté de
# 99_archive/ sans qu'aucun contrôle ne s'en aperçoive. On compare les dossiers
# de premier niveau après normalisation (norm_dirname). Pas de liste blanche :
# les projets étendent légitimement le canon. Avertissement, jamais bloquant.
echo "Dossiers racine :"
_root_issue=0
_root_pairs=""
for _d in "$TARGET"/*/; do
    [ -d "$_d" ] || continue
    _name=$(basename -- "$_d")
    case "$_name" in .*) continue ;; esac
    _root_pairs="${_root_pairs}$(norm_dirname "$_name")|${_name}
"
done

# 9a. Quasi-doublons : deux dossiers dont le nom normalisé est identique.
_dup_lines=$(printf '%s' "$_root_pairs" | sort |
    awk -F'|' 'BEGIN { p = ""; pn = "" } $1 != "" && $1 == p { print pn " / " $2 } { p = $1; pn = $2 }')
if [ -n "$_dup_lines" ]; then
    while IFS= read -r _l; do
        [ -n "$_l" ] || continue
        warn "dossiers racine quasi-doublons : $_l (noms équivalents après normalisation) : fusionner vers le nom canonique"
        _root_issue=1
    done <<EOF_ROOTDUP
$_dup_lines
EOF_ROOTDUP
fi

# 9b. Même préfixe numérique NN_ sur deux dossiers distincts : casse l'ordre
# de lecture, raison d'être du préfixe. (Les quasi-doublons du 9a sont exclus.)
_pref_lines=$(printf '%s' "$_root_pairs" |
    awk -F'|' '$2 ~ /^[0-9][0-9]_/ { print substr($2, 1, 2) "|" $1 "|" $2 }' | sort |
    awk -F'|' 'BEGIN { p = ""; pn = "" } ($1 "" == p "") && $2 != pn { print pd " / " $3 } { p = $1; pn = $2; pd = $3 }')
if [ -n "$_pref_lines" ]; then
    while IFS= read -r _l; do
        [ -n "$_l" ] || continue
        warn "dossiers racine avec le même préfixe numérique : $_l : renuméroter l'un des deux"
        _root_issue=1
    done <<EOF_ROOTPREF
$_pref_lines
EOF_ROOTPREF
fi

[ "$_root_issue" -eq 0 ] && ok "aucun quasi-doublon ni collision de préfixe parmi les dossiers de premier niveau"

# --- 10. Skills portables : liens symboliques --------------------------------
# DEC-0034 : Claude Code et Codex installent par lien symbolique relatif vers
# 98_configuration/skills/<skill>/ plutôt que par copie, pour éliminer toute
# dérive entre la source canonique et les copies installées. Un outil d'archive
# ou de transfert qui ne préserve pas les liens les casse silencieusement.
# Avertissement, jamais bloquant : recréer un lien cassé reste un geste humain.
# On scanne les dossiers d'installation eux-mêmes (pas la source), sinon un
# lien cassé par un renommage/déplacement de la source ne serait plus détecté.
if [ -d "$TARGET/.claude/skills" ] || [ -d "$TARGET/.agents/skills" ] || [ -d "$TARGET/98_configuration/skills" ] || [ -f "$TARGET/.myprojectos/manifest" ]; then
    echo "Skills portables :"
    _skill_issue=0
    if grep -Fqx '98_configuration/skills/my-project-os/accueil.md' "$TARGET/.myprojectos/manifest" 2>/dev/null && [ ! -s "$ACCUEIL_DOC" ]; then
        warn "accueil.md absent ou vide dans la skill my-project-os malgré le manifest. Vérifier la copie de la méthode."
        _skill_issue=1
    fi
    if grep -Fqx '98_configuration/skills/my-project-os/personnalisation.md' "$TARGET/.myprojectos/manifest" 2>/dev/null \
        && [ ! -s "$TARGET/98_configuration/skills/my-project-os/personnalisation.md" ]; then
        warn "personnalisation.md absent ou vide dans la skill my-project-os malgré le manifest. Vérifier la copie de la méthode."
        _skill_issue=1
    fi
    for _agentdir in .claude/skills .agents/skills; do
        [ -d "$TARGET/$_agentdir" ] || continue
        for _link in "$TARGET/$_agentdir"/*; do
            [ -e "$_link" ] || [ -L "$_link" ] || continue
            _sname=$(basename -- "$_link")
            if [ -L "$_link" ] && [ ! -e "$_link" ]; then
                warn "$_agentdir/$_sname : lien symbolique cassé (cible introuvable, vérifier après un transfert)"
                _skill_issue=1
            elif [ -L "$_link" ]; then
                case "$(readlink "$_link")" in
                    */98_configuration/skills/*) ;;
                    *) warn "$_agentdir/$_sname : lien vers une source hors 98_configuration/skills/ (canon rompu, cible : $(readlink "$_link"))"
                       _skill_issue=1 ;;
                esac
            elif [ -d "$_link" ] && [ -d "$TARGET/98_configuration/skills/$_sname" ]; then
                warn "$_agentdir/$_sname : dossier réel, masque la source canonique 98_configuration/skills/$_sname (attendu : lien symbolique)"
                _skill_issue=1
            fi
        done
    done
    if [ -d "$TARGET/98_configuration/skills" ]; then
        for _src in "$TARGET/98_configuration/skills"/*/; do
            [ -d "$_src" ] || continue
            _sname=$(basename -- "$_src")
            if [ -d "$HOME/.claude/skills/$_sname" ]; then
                # shellcheck disable=SC2088 # "~" littéral dans le message, pas une expansion
                warn "~/.claude/skills/$_sname : copie personnelle, masque la skill du projet pour Claude Code (priorité personnel > projet)"
                _skill_issue=1
            fi
        done
    fi
    [ "$_skill_issue" -eq 0 ] && ok "aucun lien symbolique cassé, dossier réel masquant ou copie personnelle sous .claude/skills ou .agents/skills"
fi

# --- 11. RETEX : statut de clôture -------------------------------------------
# DEC-0036 : un RETEX sans statut, ou déclaré fermé sans référence expliquant la
# clôture, est une impasse — plus personne ne sait si la leçon a été traitée ou
# oubliée. C'est le cas constaté le 2026-08-07 : trois RETEX portaient un statut
# faux ou jamais mis à jour. Avertissement, jamais bloquant : la tenue d'un
# registre de leçons relève du jugement, pas d'une règle mécanique.
# Le dossier RETEX/ n'est pas obligatoire ; la section ne s'affiche que s'il existe.
if [ -d "$TARGET/RETEX" ]; then
    echo "RETEX :"
    _retex_issue=0
    _retex_seen=0
    for _retex in "$TARGET"/RETEX/*.md; do
        [ -f "$_retex" ] && dedans "$_retex" || continue
        _retex_seen=1
        _retex_name=$(basename -- "$_retex")
        # Statut déclaré sur les 10 premières lignes, sous la forme « Statut : <valeur> ».
        _retex_line=$(head -n 10 "$_retex" | grep -i "statut *:" | head -n 1)
        if [ -z "$_retex_line" ]; then
            warn "$_retex_name : aucun statut déclaré (attendu : ouvert, en-cours, integre, rejete ou hors-canon)"
            _retex_issue=1
            continue
        fi
        _retex_statut=$(printf '%s' "$_retex_line" | sed 's/.*[Ss]tatut *: *//' | cut -c1-40 | tr 'A-Z' 'a-z')
        case "$_retex_statut" in
            ouvert*)      ;;
            en-cours*)    ;;
            integre*|intégré*|integré*|intégre*|hors-canon*|rejete*|rejeté*)
                # Statut fermé : une référence DEC-/CHG- doit justifier la clôture.
                if ! grep -q "DEC-[0-9]\{4\}\|CHG-[0-9]\{8\}-[0-9]\{4\}" "$_retex"; then
                    warn "$_retex_name : statut fermé sans référence DEC-/CHG- justifiant la clôture"
                    _retex_issue=1
                fi
                ;;
            *)
                warn "$_retex_name : statut « $(printf '%s' "$_retex_statut" | cut -c1-30) » hors des valeurs attendues (ouvert, en-cours, integre, rejete, hors-canon)"
                _retex_issue=1
                ;;
        esac
    done
    if [ "$_retex_seen" -eq 0 ]; then
        ok "dossier RETEX/ présent, aucun retour d'expérience à contrôler"
    elif [ "$_retex_issue" -eq 0 ]; then
        ok "tous les RETEX portent un statut valide, les statuts fermés sont référencés"
    fi
fi

# --- 12. Hooks : inventaire de la surface d'enforcement installée -------------
# A6 du plan Pro Workflow (CHG-20260822-2354) : rendre la surface d'enforcement
# lisible et auditable. Un hook câblé dans .claude/settings.json doit exister sur
# le disque ; un script présent dans .claude/hooks/ doit être câblé. Les écarts
# sont des avertissements, jamais des bloquants.
if [ -f "$TARGET/.claude/settings.json" ] || [ -d "$TARGET/.claude/hooks" ]; then
    echo "Hooks (enforcement installé) :"
    _hooks_issue=0
    _settings="$TARGET/.claude/settings.json"
    # Extraction des chemins de scripts référencés dans settings.json, sans
    # dépendance obligatoire (python3 ou jq si présents, sinon grep).
    _wired=""
    if [ -f "$_settings" ]; then
        if command -v python3 >/dev/null 2>&1; then
            _wired=$(python3 -c '
import json,sys,re
try:
    with open(sys.argv[1]) as f: s=json.load(f)
except Exception:
    sys.exit(0)
for ev in s.get("hooks",{}).values():
    for grp in ev:
        for h in grp.get("hooks",[]):
            c=h.get("command","")
            m=re.search(r"([A-Za-z0-9_/.-]+\.sh)",c)
            if m: print(m.group(1))
' "$_settings" 2>/dev/null)
        elif command -v jq >/dev/null 2>&1; then
            _wired=$(jq -r '.. | .command? // empty' "$_settings" 2>/dev/null | grep -oE '[A-Za-z0-9_/.-]+\.sh')
        else
            _wired=$(grep -oE '[A-Za-z0-9_/.-]+\.sh' "$_settings" 2>/dev/null | sort -u)
        fi
    fi
    for _h in $_wired; do
        # Normalisation : la regex d'extraction ampute le « $ » de
        # $CLAUDE_PROJECT_DIR ; retirer le préfixe restant s'il est présent.
        _h=$(printf '%s' "$_h" | sed 's#^\$*CLAUDE_PROJECT_DIR/##')
        case "$_h" in
            /*) ;;
            .claude/*) ;;
            *) _h=".claude/$_h" ;;
        esac
        if [ -f "$TARGET/$_h" ]; then
            ok "câblé + présent : $(basename -- "$_h")"
        else
            warn "câblé dans settings.json mais fichier absent : $_h"
            _hooks_issue=1
        fi
    done
    # Scripts hooks présents mais non référencés dans settings.json.
    # _lib.sh est une bibliothèque sourcée par les autres hooks, jamais câblée
    # directement : hors périmètre de l'inventaire.
    if [ -d "$TARGET/.claude/hooks" ]; then
        for _f in "$TARGET"/.claude/hooks/*.sh; do
            [ -f "$_f" ] || continue
            _bn=$(basename -- "$_f")
            [ "$_bn" = "_lib.sh" ] && continue
            printf '%s\n' $_wired | grep -qF "$_bn" || { warn "présent mais non câblé : .claude/hooks/$_bn"; _hooks_issue=1; }
        done
    fi
    # Garde-fou Git destructif (A1) : contrôle portable pour les agents sans
    # protocole PreToolUse (Hermès, Codex). On vérifie la présence du hook sur
    # un projet Code/Hybrid (et son absence ailleurs, sans avertissement).
    if [ -f "$TARGET/PROJECT.md" ]; then
        case "$TYPE" in
            Code|Hybrid)
                [ -f "$TARGET/.claude/hooks/hook-pre-git.sh" ] \
                    && ok "garde-fou Git destructif installé (Code/Hybrid)" \
                    || warn "projet $TYPE sans garde-fou Git destructif (hook-pre-git.sh) — prévu depuis la version qui l'introduit"
                ;;
        esac
    fi
    # La garde des écritures ne protège que si hook-pre-write couvre Edit et Bash.
    if [ -f "$TARGET/scripts/accord.sh" ] && [ -f "$_settings" ]; then
        _m=""
        if python3 -c 'import json' >/dev/null 2>&1; then
            _m=$(python3 -c '
import json,sys
with open(sys.argv[1]) as f: s=json.load(f)
print(" ".join(g.get("matcher","") for g in s.get("hooks",{}).get("PreToolUse",[]) if any("hook-pre-write" in h.get("command","") for h in g.get("hooks",[]))))
' "$_settings" 2>/dev/null)
        elif jq -n 1 >/dev/null 2>&1; then
            _m=$(jq -r '.hooks.PreToolUse[]? | select(any(.hooks[]?; .command | contains("hook-pre-write"))) | .matcher' "$_settings" 2>/dev/null | tr '\n' ' ')
        fi
        case "$_m" in
            *'*'*|*Edit*Bash*|*Bash*Edit*) ;;
            *) warn "garde des écritures incomplète : hook-pre-write doit couvrir « Write|Edit|MultiEdit|Bash » dans .claude/settings.json (python3 ou jq requis pour le vérifier)"; _hooks_issue=1 ;;
        esac
    fi
    [ "$_hooks_issue" -eq 0 ] && [ -n "$_wired" ] && ok "inventaire cohérent entre settings.json et .claude/hooks/"
fi

# --- 13. Secrets : détection locale (A2, DEC-0045) ----------------------------
# Le scanner autonome vit à côté du check (posé par init-project.sh). Si absent,
# la section est silencieuse : le contrôle se dégrade, il ne casse rien.
if [ -f "$TARGET/scripts/check-secrets.sh" ]; then
    echo "Secrets (scan local) :"
    _sec_out=$(sh "$TARGET/scripts/check-secrets.sh" "$TARGET" 2>/dev/null)
    _sec_code=$?
    printf '%s\n' "$_sec_out" | grep '^  \[' | sed 's/^/    /'
    case $_sec_code in
        1) fail "secret(s) certain(s) détecté(s) — ne pas committer" ;;
        0)
            if printf '%s\n' "$_sec_out" | grep -q 'à vérifier'; then
                warn "points sensibles à vérifier (voir ci-dessus)"
            else
                ok "aucun secret détecté"
            fi
            ;;
    esac
fi

# --- 14. Conflits de synchronisation (Syncthing) ------------------------------
# Deux machines qui modifient le même fichier au même moment produisent une
# copie « sync-conflict » à côté de l'original ; oubliée, elle traîne des
# semaines (un projet Life en comptait 5, DEC-0053). Silencieux s'il n'y en a
# pas ; avertissement sinon : comparer, fusionner, supprimer la copie.
_conf=$(find "$TARGET" -name '*sync-conflict*' -not -path '*/.git/*' -not -path '*/99_archive/*' 2>/dev/null | head -n 20)
if [ -n "$_conf" ]; then
    echo "Synchronisation :"
    while IFS= read -r _c; do
        [ -n "$_c" ] || continue
        warn "copie de conflit à traiter : ${_c#"$TARGET"/} (comparer avec l'original, fusionner, supprimer)"
    done <<EOF_CONF
$_conf
EOF_CONF
fi

# --- Bilan -------------------------------------------------------------------
echo ""
if [ "$FAILS" -eq 0 ] && [ "$WARNS" -eq 0 ]; then
    echo "Bilan : cohérent, aucun problème détecté."
    exit 0
fi
echo "Bilan : $FAILS bloquant(s), $WARNS avertissement(s)."
[ "$FAILS" -gt 0 ] && exit 1
exit 0
