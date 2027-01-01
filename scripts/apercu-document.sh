#!/bin/sh
# apercu-document.sh — aperçu HTML local d'un texte figé, sans le réécrire.
# Usage : apercu-document.sh --source <fichier> --sortie <fichier.html> [options] [chemin-projet]
#   Partie présentée : les lignes entre « <!-- document:debut --> » et
#   « <!-- document:fin --> », ou --lignes N-M, ou --tout (le fichier est le document).
#   --logo <png>                 logo PNG du projet
#   --couleur-titre '#RRGGBB'    couleur de la ligne « Objet : »
#   --couleur-accent '#RRGGBB'   couleur du filet d'en-tête
#   Garder les guillemets : sans eux, le shell lit « # » comme un commentaire.
#   Exemple : sh scripts/apercu-document.sh --source offre.md --sortie offre.html \
#             --tout --couleur-titre '#1F3A5F' --couleur-accent '#B03A2E' .
#   --police <nom>               police souhaitée (utilisée seulement avec son fichier)
#   --police-fichier <fichier>   TTF, OTF, WOFF ou WOFF2 du projet, embarqué
#   --repli serif|sans-serif|monospace
# Les chemins sont relatifs au projet. La sortie n'est jamais écrasée.
# Aucun fichier n'est lu avant d'avoir vérifié que son chemin réel reste dans le projet.
# Fins de ligne : BOM retiré, CRLF lu comme LF, lignes vides finales non reprises.
# POSIX sh, sans réseau. Code : 0 aperçu créé, 1 refus sans aucun fichier.
# shellcheck disable=SC1112 # apostrophes typographiques voulues

set -u

echec() { printf 'ERREUR\n%s\nAucun aperçu n’a été créé.\n' "$1" >&2; exit 1; }
usage() { echec "Usage : sh scripts/apercu-document.sh --source <fichier> --sortie <fichier.html> [--lignes N-M | --tout] [--logo <png>] [--couleur-titre '#RRGGBB'] [--couleur-accent '#RRGGBB'] [--police <nom>] [--police-fichier <fichier>] [--repli serif|sans-serif|monospace] [chemin-projet]"; }

SOURCE=""; SORTIE=""; LOGO=""; TITRE=""; ACCENT=""; POLICE=""; FICHIER_POLICE=""; REPLI=""
PLAGE=""; TOUT=0; PROJET=""
while [ "$#" -gt 0 ]; do
    case "$1" in
        --source|--sortie|--logo|--couleur-titre|--couleur-accent|--police|--police-fichier|--repli|--lignes)
            [ "$#" -ge 2 ] && [ -n "$2" ] || usage
            case "$1" in
                --source) [ -z "$SOURCE" ] || usage; SOURCE=$2 ;;
                --sortie) [ -z "$SORTIE" ] || usage; SORTIE=$2 ;;
                --logo) [ -z "$LOGO" ] || usage; LOGO=$2 ;;
                --couleur-titre) [ -z "$TITRE" ] || usage; TITRE=$2 ;;
                --couleur-accent) [ -z "$ACCENT" ] || usage; ACCENT=$2 ;;
                --police) [ -z "$POLICE" ] || usage; POLICE=$2 ;;
                --police-fichier) [ -z "$FICHIER_POLICE" ] || usage; FICHIER_POLICE=$2 ;;
                --repli) [ -z "$REPLI" ] || usage; REPLI=$2 ;;
                --lignes) [ -z "$PLAGE" ] || usage; PLAGE=$2 ;;
            esac
            shift ;;
        --tout) TOUT=1 ;;
        -*) usage ;;
        *) [ -z "$PROJET" ] && [ -n "$1" ] || usage; PROJET=$1 ;;
    esac
    shift
done
[ -n "$SOURCE" ] && [ -n "$SORTIE" ] || usage
[ -z "$PLAGE" ] || [ "$TOUT" -eq 0 ] || usage

hexa='[0-9A-Fa-f]'
# shellcheck disable=SC2254 # classe hexadécimale volontairement interprétée
for _c in "$TITRE" "$ACCENT"; do
    case "$_c" in
        ''|\#$hexa$hexa$hexa$hexa$hexa$hexa) ;;
        *) echec "Couleur refusée : écrire '#RRGGBB' entre guillemets (six chiffres hexadécimaux)." ;;
    esac
done
case "$REPLI" in '') REPLI=sans-serif ;; serif|sans-serif|monospace) ;; *) echec "Repli refusé : serif, sans-serif ou monospace." ;; esac
if [ -n "$POLICE" ]; then
    [ "$(printf '%s' "$POLICE" | LC_ALL=C tr -d '\000-\037\177<>&"')" = "$POLICE" ] || echec "Nom de police refusé."
fi

P=$(CDPATH='' cd -P -- "${PROJET:-.}" 2>/dev/null && pwd -P) || echec "Dossier de projet introuvable."
[ -f "$P/PROJECT.md" ] || echec "Pas de PROJECT.md : ce n’est pas un projet MyProjectOS."

# Vrai si le chemin, liens symboliques suivis, reste dans le projet.
dedans() {
    _dp=$1; _dk=0
    while [ -L "$_dp" ]; do
        _dk=$((_dk + 1)); [ "$_dk" -le 20 ] || return 1
        _dl=$(readlink "$_dp") || return 1
        case "$_dl" in /*) _dp=$_dl ;; *) _dp=$(dirname -- "$_dp")/$_dl ;; esac
    done
    [ -d "$_dp" ] || _dp=$(dirname -- "$_dp")
    _dr=$(CDPATH='' cd -P -- "$_dp" 2>/dev/null && pwd -P) || return 1
    case "$_dr/" in "$P"/*) return 0 ;; esac
    return 1
}
# Chemin relatif au projet, sans remontée. $2 : nom de l'argument.
relatif() {
    case "$1" in
        /*|..|../*|*/..|*/../*) echec "$2 : donner un chemin relatif au projet, sans « .. »." ;;
    esac
    [ "$(printf '%s' "$1" | LC_ALL=C tr -d '\000-\037')" = "$1" ] || echec "$2 : chemin refusé."
}
# Présent ou lien, et menant hors du projet : refus avant toute lecture.
hors() {
    _h=$P/$1
    while [ ! -e "$_h" ] && [ ! -L "$_h" ]; do _h=$(dirname -- "$_h"); done
    if ! dedans "$_h"; then
        echec "$2 mène hors du projet : rien n’y a été lu."
    fi
}

relatif "$SOURCE" "Source"
relatif "$SORTIE" "Sortie"
[ -z "$LOGO" ] || relatif "$LOGO" "Logo"
[ -z "$FICHIER_POLICE" ] || relatif "$FICHIER_POLICE" "Police"
hors "$SOURCE" "La source"
[ -z "$LOGO" ] || hors "$LOGO" "Le logo"
[ -z "$FICHIER_POLICE" ] || hors "$FICHIER_POLICE" "Le fichier de police"

case "$SORTIE" in *.html) ;; *) echec "La sortie doit se terminer par .html." ;; esac
if [ -e "$P/$SORTIE" ] || [ -L "$P/$SORTIE" ]; then
    echec "La sortie existe déjà : elle n’est pas écrasée. Choisir un autre nom."
fi
# Premier dossier existant au-dessus de la sortie : il doit être dans le projet.
_d=$(dirname -- "$P/$SORTIE")
while [ ! -e "$_d" ] && [ ! -L "$_d" ]; do _d=$(dirname -- "$_d"); done
[ -d "$_d" ] && dedans "$_d" || echec "Le dossier de sortie n’est pas sûr (hors du projet ou pas un dossier)."

[ -f "$P/$SOURCE" ] && [ -r "$P/$SOURCE" ] || echec "Source texte absente ou illisible."

_base=${TMPDIR:-/tmp}
TMP=$(mktemp -d "${_base%/}/myprojectos-apercu.XXXXXXXX" 2>/dev/null) || echec "Dossier temporaire impossible à créer."
trap 'rm -rf "$TMP"' EXIT
trap 'exit 1' INT TERM HUP

cp "$P/$SOURCE" "$TMP/source" || echec "Source texte illisible."
if command -v iconv >/dev/null 2>&1; then
    iconv -f UTF-8 -t UTF-8 "$TMP/source" >/dev/null 2>&1 || echec "La source n’est pas un texte UTF-8."
fi
[ "$(LC_ALL=C tr -d '\011\012\015\040-\377' < "$TMP/source" | wc -c | tr -d ' ')" = 0 ] ||
    echec "La source contient des caractères de contrôle : ce n’est pas un texte simple."

# BOM et fins de ligne CRLF.
LC_ALL=C awk '
    NR == 1 { sub(/^\357\273\277/, "") }
    { sub(/\r$/, ""); if (index($0, "\r")) exit 3; print }
' "$TMP/source" > "$TMP/lignes" || echec "La source contient des retours chariot isolés."

_debut='<!-- document:debut -->'
_fin='<!-- document:fin -->'
_nd=$(grep -Fxc -e "$_debut" "$TMP/lignes")
_nf=$(grep -Fxc -e "$_fin" "$TMP/lignes")
DE=""; A=""
if [ -n "$PLAGE" ]; then
    case "$PLAGE" in *[!0-9-]*|-*|*-|*-*-*) echec "--lignes attend N-M, par exemple 5-18." ;; *-*) ;; *) echec "--lignes attend N-M, par exemple 5-18." ;; esac
    DE=${PLAGE%-*}; A=${PLAGE#*-}
    _total=$(awk 'END { print NR }' "$TMP/lignes")
    [ "$DE" -ge 1 ] && [ "$DE" -le "$A" ] && [ "$A" -le "$_total" ] || echec "Plage de lignes hors du fichier ($_total lignes)."
elif [ "$TOUT" -eq 1 ]; then
    [ "$((_nd + _nf))" -eq 0 ] || echec "La source porte des repères de document : retirer --tout."
    DE=1; A=$(awk 'END { print NR }' "$TMP/lignes")
else
    [ "$_nd" -eq 1 ] && [ "$_nf" -eq 1 ] ||
        echec "Partie à présenter non délimitée. Préciser --lignes N-M, ou --tout si le fichier ne contient que le document."
    DE=$(($(grep -Fxn -e "$_debut" "$TMP/lignes" | cut -d: -f1) + 1))
    A=$(($(grep -Fxn -e "$_fin" "$TMP/lignes" | cut -d: -f1) - 1))
    [ "$DE" -le "$A" ] || echec "Repères de document vides ou inversés."
fi

# Texte attendu : les lignes choisies, sans lignes vides finales ni saut final.
LC_ALL=C awk -v de="$DE" -v a="$A" '
    NR >= de && NR <= a { l[++n] = $0 }
    END {
        while (n && l[n] == "") n--
        for (i = 1; i <= n; i++) printf "%s%s", (i > 1 ? "\n" : ""), l[i]
    }
' "$TMP/lignes" > "$TMP/attendu"
grep -q '[^[:space:]]' "$TMP/attendu" || echec "Le texte à présenter est vide."

echapper() { LC_ALL=C sed 's/&/\&amp;/g; s/</\&lt;/g; s/>/\&gt;/g; s/"/\&quot;/g'; }

# Texte échappé ; la première ligne « Objet : » est seulement mise en évidence.
echapper < "$TMP/attendu" | LC_ALL=C awk '
    !vu && /^Objet[^:]*:/ && index($0, ":") <= 10 { $0 = "<strong class=\"objet\">" $0 "</strong>"; vu = 1 }
    { printf "%s%s", (NR > 1 ? "\n" : ""), $0 }
' > "$TMP/corps"

: > "$TMP/avis"
avis() { printf '%s\n' "$1" >> "$TMP/avis"; }

# Signature binaire d'un fichier, en hexadécimal.
octets() { od -An -tx1 -N "$2" "$1" 2>/dev/null | tr -d ' \n'; }
base64_court() { base64 < "$1" | tr -d '\n\r' | fold -w 32; }
# Ressource utilisable : présente, lisible, de taille raisonnable.
utilisable() {
    if [ ! -f "$P/$1" ]; then echo "fichier introuvable"
    elif [ ! -r "$P/$1" ]; then echo "fichier inaccessible"
    elif [ "$(wc -c < "$P/$1" | tr -d ' ')" -gt 3145728 ]; then echo "fichier de plus de 3 Mo"
    else return 1
    fi
}

LOGO_OK=0
if [ -n "$LOGO" ]; then
    if _r=$(utilisable "$LOGO"); then
        avis "Logo indisponible ($_r) : présentation sans logo."
    elif [ "$(octets "$P/$LOGO" 8)" != 89504e470d0a1a0a ] ||
        [ "$(tail -c 8 "$P/$LOGO" | od -An -tx1 | tr -d ' \n')" != 49454e44ae426082 ]; then
        avis "Logo invérifiable (pas une image PNG complète) : présentation sans logo."
    else
        base64_court "$P/$LOGO" > "$TMP/logo"
        LOGO_OK=1
    fi
fi

POLICE_OK=0
if [ -n "$FICHIER_POLICE" ]; then
    if _r=$(utilisable "$FICHIER_POLICE"); then
        avis "Police${POLICE:+ « $POLICE »} indisponible ($_r) : remplacée par la police de repli $REPLI."
    else
        case "$(octets "$P/$FICHIER_POLICE" 4)" in
            774f4632) MIME=font/woff2 ;;
            774f4646) MIME=font/woff ;;
            4f54544f) MIME=font/otf ;;
            00010000|74727565) MIME=font/ttf ;;
            *) MIME="" ;;
        esac
        if [ -n "$MIME" ]; then
            { base64_court "$P/$FICHIER_POLICE"; echo; } | sed '/^$/d; s/$/\\/' > "$TMP/police"
            POLICE_OK=1
        else
            avis "Police${POLICE:+ « $POLICE »} invérifiable (format non reconnu) : remplacée par la police de repli $REPLI."
        fi
    fi
elif [ -n "$POLICE" ]; then
    avis "Police « $POLICE » invérifiable (aucun fichier fourni) : remplacée par la police de repli $REPLI."
fi

# Contraste d'une couleur sur fond blanc, au moins 4,5.
lisible() {
    awk -v c="$1" '
        function hx(s) { return (index("0123456789abcdef", substr(s, 1, 1)) - 1) * 16 + index("0123456789abcdef", substr(s, 2, 1)) - 1 }
        function lin(v) { v /= 255; return v <= 0.03928 ? v / 12.92 : ((v + 0.055) / 1.055) ^ 2.4 }
        BEGIN {
            c = tolower(substr(c, 2))
            l = 0.2126 * lin(hx(substr(c, 1, 2))) + 0.7152 * lin(hx(substr(c, 3, 2))) + 0.0722 * lin(hx(substr(c, 5, 2)))
            exit !(1.05 / (l + 0.05) >= 4.5)
        }'
}
COULEUR_TEXTE=${TITRE:-#111111}
if [ -n "$TITRE" ] && ! lisible "$TITRE"; then
    avis "Couleur de titre $TITRE non appliquée au texte (contraste insuffisant sur blanc) : objet en noir."
    COULEUR_TEXTE='#111111'
fi
if [ -n "$TITRE" ] && ! grep -q 'class="objet"' "$TMP/corps"; then
    avis "Couleur de titre $TITRE sans effet : le texte n’a pas de ligne « Objet : »."
fi

if [ -z "$TITRE$ACCENT" ] && [ "$POLICE_OK" -eq 0 ]; then
    if [ "$LOGO_OK" -eq 1 ]; then
        avis "Présentation provisoire : logo seul, sans charte ni modèle. Couleurs et typographie neutres, non officielles."
    else
        avis "Présentation neutre : aucune règle graphique appliquée."
    fi
elif [ -s "$TMP/avis" ]; then
    avis "Présentation provisoire tant que les points ci-dessus ne sont pas réglés."
fi

FAMILLE=$REPLI
[ "$POLICE_OK" -eq 0 ] || FAMILLE="'PoliceDocument', $REPLI"

{
    cat <<EOF
<!DOCTYPE html>
<html lang="fr">
<head>
<meta charset="utf-8">
<meta http-equiv="Content-Security-Policy" content="default-src 'none'; style-src 'unsafe-inline'; img-src data:; font-src data:">
<meta name="referrer" content="no-referrer">
<meta name="viewport" content="width=device-width, initial-scale=1">
<title>Aperçu du document</title>
<style>
EOF
    if [ "$POLICE_OK" -eq 1 ]; then
        printf '@font-face { font-family: "PoliceDocument"; src: url("data:%s;base64,\\\n' "$MIME"
        cat "$TMP/police"
        printf '"); }\n'
    fi
    cat <<EOF
body { margin: 0; background: #ffffff; color: #111111; }
.avis { max-width: 170mm; margin: 12px auto; padding: 10px 14px; box-sizing: border-box; border: 1px dashed #666666; background: #f2f2f2; font: 13px/1.45 sans-serif; }
.avis p { margin: 2px 0; }
.page { max-width: 170mm; margin: 0 auto; padding: 14mm 8mm; box-sizing: border-box; font-family: $FAMILLE; font-size: 11.5pt; line-height: 1.55; }
header { border-bottom: 2px solid ${ACCENT:-#bbbbbb}; padding-bottom: 6mm; margin-bottom: 8mm; }
header img { display: block; width: auto; height: auto; max-width: min(45mm, 100%); max-height: 25mm; }
.texte { white-space: pre-wrap; overflow-wrap: anywhere; tab-size: 4; }
.objet { color: $COULEUR_TEXTE; }
@media (max-width: 480px) { .page { padding: 16px; } .avis { margin: 8px; } header img { max-width: 60%; } }
@page { size: A4; margin: 18mm; }
@media print { .page { max-width: none; padding: 0; } .avis { margin: 0 0 8mm; max-width: none; } }
</style>
</head>
<body>
<aside class="avis">
<p><strong>Aperçu local.</strong> Texte repris tel quel, ni envoyé ni validé.</p>
EOF
    echapper < "$TMP/avis" | sed 's/^/<p>/; s/$/<\/p>/'
    printf '</aside>\n<main class="page">\n'
    if [ "$LOGO_OK" -eq 1 ]; then
        printf '<header><img alt="Logo" src="data:image/png;base64,\n'
        cat "$TMP/logo"
        printf '"></header>\n'
    else
        printf '<header></header>\n'
    fi
    printf '<div class="texte" id="document">'
    cat "$TMP/corps"
    printf '</div><!--/document-->\n</main>\n</body>\n</html>\n'
} > "$TMP/apercu.html"

# Relecture du document produit : le texte visible doit redonner la source.
LC_ALL=C awk '
    !dans && (i = index($0, "<div class=\"texte\" id=\"document\">")) { $0 = substr($0, i + length("<div class=\"texte\" id=\"document\">")); dans = 1; n = 0 }
    !dans { next }
    { fin = index($0, "</div><!--/document-->"); if (fin) $0 = substr($0, 1, fin - 1) }
    { printf "%s%s", (n++ ? "\n" : ""), $0 }
    fin { exit }
' "$TMP/apercu.html" |
    LC_ALL=C sed 's/<strong class="objet">//; s/<\/strong>//; s/&lt;/</g; s/&gt;/>/g; s/&quot;/"/g; s/&amp;/\&/g' > "$TMP/relu"
# sed peut ajouter un saut final : comparer à saut final égal.
[ "$(cat "$TMP/relu"; echo .)" = "$(cat "$TMP/attendu"; echo .)" ] ||
    [ "$(cat "$TMP/relu"; echo .)" = "$(cat "$TMP/attendu"; printf '\n.')" ] ||
    echec "Le texte du document ne correspond pas à la source."
cmp -s "$TMP/source" "$P/$SOURCE" || echec "La source a changé pendant la préparation. Relancer."

mkdir -p "$(dirname -- "$P/$SORTIE")" 2>/dev/null || echec "Dossier de sortie impossible à créer."
dedans "$(dirname -- "$P/$SORTIE")" || echec "Le dossier de sortie n’est pas sûr."
( set -C; : > "$P/$SORTIE" ) 2>/dev/null || echec "La sortie existe déjà ou n’est pas accessible en écriture."
cat "$TMP/apercu.html" >| "$P/$SORTIE" || { rm -f "$P/$SORTIE"; echec "Écriture de l’aperçu impossible."; }

printf 'APERCU\nFichier : %s\n' "$SORTIE"
printf 'Texte : identique aux lignes %s à %s de %s (source non modifiée).\n' "$DE" "$A" "$SOURCE"
if [ -s "$TMP/avis" ]; then
    echo "Avertissements affichés dans l’aperçu :"
    sed 's/^/- /' "$TMP/avis"
fi
exit 0
