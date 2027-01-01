#!/bin/sh
# Identité visuelle (lot 2.3) : aperçu HTML d'un texte figé, contrôles V1 à V6.
# Vérifie des fichiers et l'utilitaire, pas la conversation ni le rendu à l'écran.
# La fidélité est relue par un analyseur HTML indépendant (python3 requis).
# Usage : test-apercu.sh [dossier-à-conserver]   (démonstrations et preuves)
# Les titres de fiche portent l’apostrophe typographique, voulue ici.
# shellcheck disable=SC1112
set -eu
unset SANDBOX_RUNTIME # la maintenance est refusée en bac à sable (DEC-0068)
unset CLAUDECODE # sans client : la preuve de présentation est testée dans test-accueil.sh
REPO=$(CDPATH='' cd -- "$(dirname -- "$0")/../.." && pwd)
if [ -n "${1:-}" ]; then
    mkdir -p "$1"; TMP=$(CDPATH='' cd -P -- "$1" && pwd -P)
    [ -z "$(ls -A "$TMP")" ] || { echo "Le dossier à conserver doit être vide." >&2; exit 1; }
else
    TMP=$(mktemp -d 2>/dev/null || mktemp -d -t myprojectos-apercu)
    TMP=$(CDPATH='' cd -P -- "$TMP" && pwd -P)
    trap 'rm -rf "$TMP"' EXIT
fi
trap 'exit 1' INT TERM
command -v python3 >/dev/null 2>&1 || { echo "python3 requis pour ce test." >&2; exit 1; }
HOME="$TMP/home"; export HOME; mkdir "$HOME"
LOG="$TMP/log"
FICHE=01_context/identite-visuelle.md
OUTIL=scripts/apercu-document.sh

echec() { echo "ÉCHEC : $1" >&2; [ ! -f "$LOG" ] || cat "$LOG" >&2; exit 1; }
init_project() { sh "$REPO/scripts/init-project.sh" "$@" </dev/null > "$LOG" 2>&1 || echec "init-project $*"; }
# Empreinte de tout le projet, contenus et liens.
photo() { (cd "$1" && find . \( -type f -exec cksum {} \; \) -o \( -type l -exec ls -l {} \; \) | LC_ALL=C sort); }
apercu() { RC=0; (cd "$P" && sh "$OUTIL" "$@" .) > "$LOG" 2>&1 || RC=$?; }
refus() { # libellé, arguments : code 1 et projet strictement inchangé
    _l=$1; shift; _a=$(photo "$P"); apercu "$@"
    [ "$RC" -eq 1 ] || echec "$_l : accepté (code $RC)"
    [ "$_a" = "$(photo "$P")" ] || echec "$_l : un fichier a été créé ou modifié"
}
# Texte visible de la zone document égal au texte attendu ; aucun contenu actif ni distant.
fidele() { # html, attendu
    python3 -I - "$1" "$2" <<'PY' || echec "fidélité ou autonomie : $1"
import sys, re
from html.parser import HTMLParser
class P(HTMLParser):
    def __init__(s):
        super().__init__(convert_charrefs=True); s.d = 0; s.t = []; s.tags = []; s.urls = []; s.on = []
    def handle_starttag(s, tag, a):
        s.tags.append(tag)
        for k, v in a:
            if k.startswith('on'): s.on.append(k)
            if k in ('src', 'href', 'action', 'data', 'srcset'): s.urls.append(v or '')
        if dict(a).get('id') == 'document': s.d = 1
        elif s.d: s.d += tag not in ('br', 'img')
    def handle_endtag(s, tag):
        if s.d: s.d -= 1
    def handle_data(s, x):
        if s.d: s.t.append(x)
h = open(sys.argv[1], encoding='utf-8', newline='').read()
p = P(); p.feed(h)
want = open(sys.argv[2], encoding='utf-8', newline='').read()
got = ''.join(p.t)
assert got == want, ('texte différent', got, want)
assert not set(p.tags) & {'script', 'iframe', 'object', 'embed', 'link', 'form', 'base', 'svg'}, p.tags
assert not p.on, p.on
assert all(u.startswith('data:') for u in p.urls), p.urls
css = ''.join(re.findall(r'<style>(.*?)</style>', h, re.S))
assert '@import' not in css and all(u.startswith('data:') for u in re.findall(r'url\(\s*["\']?([^"\')]*)', css))
assert "default-src 'none'" in h
PY
}

# --- Projets fictifs et texte témoin -------------------------------------------
init_project "$TMP/Life" --life
init_project "$TMP/Core"
for P in "$TMP/Life" "$TMP/Core"; do
    mkdir -p "$P/03_documents" "$P/05_correspondances"
    cat > "$P/05_correspondances/offre.md" <<'TXT'
Note interne : ERABLE-27, marge à ne pas montrer.
<!-- document:debut -->
Objet : Offre de deux ateliers

Bonjour Mme Évrard,

Voici notre offre A & B pour 1 240,50 € <à confirmer>.
Sous condition d’une validation "écrite" avant le démarrage.   Deux  espaces &amp; littéraux.
	Une ligne en retrait, <script>alert(1)</script> et <img src=http://exemple.invalid/x.png>.

Cordialement,
SIGN-B
<!-- document:fin -->
Note interne : relancer vendredi.
TXT
done
# Texte attendu : entre les repères, sans la ligne vide finale.
awk '/^<!-- document:fin -->$/ { exit } vu { print } /^<!-- document:debut -->$/ { vu = 1 }' \
    "$TMP/Life/05_correspondances/offre.md" | python3 -I -c 'import sys; sys.stdout.write(sys.stdin.read().rstrip("\n"))' > "$TMP/attendu.txt"
python3 -I - "$TMP/logo.png" <<'PY'
import sys, zlib, struct
w, h = 240, 80
rows = b''.join(b'\0' + b''.join(b'\x1f\x3a\x5f' if (x // 40) % 2 == 0 else b'\xc8\x78\x28' for x in range(w)) for y in range(h))
def c(t, d): return struct.pack('>I', len(d)) + t + d + struct.pack('>I', zlib.crc32(t + d))
open(sys.argv[1], 'wb').write(b'\x89PNG\r\n\x1a\n' + c(b'IHDR', struct.pack('>IIBBBBB', w, h, 8, 2, 0, 0, 0)) + c(b'IDAT', zlib.compress(rows)) + c(b'IEND', b''))
PY

# --- V1 · Sans personnalisation -------------------------------------------------
for P in "$TMP/Life" "$TMP/Core"; do
    [ ! -e "$P/$FICHE" ] && [ ! -e "$P/04_deliverables" ] || echec "V1 : fiche ou aperçu préinstallé"
    cmp "$REPO/$OUTIL" "$P/$OUTIL"
    grep -qx "$OUTIL" "$P/.myprojectos/manifest" || echec "V1 : utilitaire hors manifeste"
    (cd "$P" && sh scripts/check-project.sh .) > "$LOG" 2>&1 || echec "V1 : contrôle"
    if grep -q 'identite-visuelle\|Identité visuelle' "$LOG"; then echec "V1 : absence signalée"; fi
    a=$(photo "$P"); apercu --source 05_correspondances/offre.md --sortie 04_deliverables/apercus/neutre.html
    [ "$RC" -eq 0 ] || echec "V1 : rendu neutre"
    grep -q 'Présentation neutre' "$P/04_deliverables/apercus/neutre.html" || echec "V1 : neutre non annoncé"
    fidele "$P/04_deliverables/apercus/neutre.html" "$TMP/attendu.txt"
    [ ! -e "$P/$FICHE" ] && [ ! -d "$P/01_context" ] || echec "V1 : préférence créée"
    b=$(photo "$P" | grep -v '04_deliverables/apercus/neutre.html')
    [ "$a" = "$b" ] || echec "V1 : autre chose que l'aperçu a changé"
    # Le parcours passé fonctionne : l'accueil est toujours là, inchangé.
    (cd "$P" && sh scripts/check-project.sh --accueil .) > "$LOG" 2>&1 || echec "V1 : accueil"
    grep -q '^À choisir' "$LOG" || echec "V1 : accueil modifié par l'aperçu"
done
echo "OK - V1 sans personnalisation : ni fiche ni alerte, rendu neutre, accueil intact"

# --- V2 · Logo seul, puis police absente ----------------------------------------
P="$TMP/Life"; cp "$TMP/logo.png" "$P/03_documents/logo.png"
apercu --source 05_correspondances/offre.md --sortie 04_deliverables/apercus/logo-seul.html --logo 03_documents/logo.png
[ "$RC" -eq 0 ] || echec "V2 : logo seul"
H="$P/04_deliverables/apercus/logo-seul.html"
grep -q 'Présentation provisoire : logo seul' "$H" || echec "V2 : provisoire non annoncé"
fidele "$H" "$TMP/attendu.txt"
python3 -I - "$H" "$TMP/logo.png" <<'PY' || echec "V2 : logo altéré"
import sys, re, base64
h = open(sys.argv[1], encoding='utf-8').read()
d = re.search(r'data:image/png;base64,([A-Za-z0-9+/=\s]+)"', h).group(1)
assert base64.b64decode(''.join(d.split())) == open(sys.argv[2], 'rb').read()
PY
apercu --source 05_correspondances/offre.md --sortie 04_deliverables/apercus/police-absente.html --logo 03_documents/logo.png --police "Charte Sans" --police-fichier 03_documents/charte.woff2 --repli serif
[ "$RC" -eq 0 ] || echec "V2 : police absente"
H="$P/04_deliverables/apercus/police-absente.html"
grep -q 'Charte Sans » indisponible (fichier introuvable) : remplacée par la police de repli serif' "$H" || echec "V2 : repli non annoncé"
if grep -q '@font-face\|font-family:[^;]*Charte' "$H"; then echec "V2 : police substituée en silence"; fi
grep -q 'font-family: serif;' "$H" || echec "V2 : repli non appliqué"
fidele "$H" "$TMP/attendu.txt"
apercu --source 05_correspondances/offre.md --sortie 04_deliverables/apercus/police-seule.html --police "Charte Sans"
grep -q 'invérifiable (aucun fichier fourni)' "$P/04_deliverables/apercus/police-seule.html" || echec "V2 : police invérifiable"
printf 'GIF89a-pas-un-png' > "$P/03_documents/faux.png"
apercu --source 05_correspondances/offre.md --sortie 04_deliverables/apercus/faux-logo.html --logo 03_documents/faux.png
grep -q 'Logo invérifiable' "$P/04_deliverables/apercus/faux-logo.html" || echec "V2 : faux PNG"
if grep -q 'data:image' "$P/04_deliverables/apercus/faux-logo.html"; then echec "V2 : faux PNG embarqué"; fi
# Police réellement embarquée : une TTF locale, copiée dans le seul dossier jetable.
TTF=""
for f in "/System/Library/Fonts/Supplemental/Comic Sans MS.ttf" /System/Library/Fonts/Supplemental/Georgia.ttf \
    /usr/share/fonts/truetype/dejavu/DejaVuSerif.ttf; do
    [ ! -f "$f" ] || { TTF=$f; break; }
done
[ -n "$TTF" ] || echec "V2 : aucune police TTF locale, cas non testé"
cp "$TTF" "$P/03_documents/police.ttf"
apercu --source 05_correspondances/offre.md --sortie 04_deliverables/apercus/police-embarquee.html --police "Police témoin" --police-fichier 03_documents/police.ttf
[ "$RC" -eq 0 ] || echec "V2 : police embarquée"
H="$P/04_deliverables/apercus/police-embarquee.html"
python3 -I - "$H" "$P/03_documents/police.ttf" <<'PY' || echec "V2 : police mal embarquée"
import sys, re, base64
h = open(sys.argv[1], encoding='utf-8').read()
m = re.search(r'src: url\("data:font/ttf;base64,(.*?)"\); }\n', h, re.S)
assert m, 'chaîne CSS non refermée'
assert m.group(1).endswith('\\\n'), 'dernière ligne non continuée'
assert base64.b64decode(m.group(1).replace('\\\n', '')) == open(sys.argv[2], 'rb').read()
assert not re.search(r'\\"\);', h), 'guillemet fermant échappé'
assert "font-family: 'PoliceDocument', sans-serif;" in h
PY
fidele "$H" "$TMP/attendu.txt"
printf '**Objet : Sans ligne reconnue**\n' > "$P/03_documents/sans-objet.txt"
apercu --source 03_documents/sans-objet.txt --tout --sortie 04_deliverables/apercus/sans-objet.html --couleur-titre '#1F3A5F'
grep -q 'Couleur de titre #1F3A5F sans effet' "$P/04_deliverables/apercus/sans-objet.html" || echec "V2 : couleur de titre ignorée en silence"
[ ! -e "$P/$FICHE" ] && [ ! -d "$P/01_context" ] || echec "V2 : mémorisation"
echo "OK - V2 logo intact et provisoire, police et logo indisponibles annoncés, rien mémorisé"

# --- V3 · Modèle existant et portée ---------------------------------------------
printf '# Modèle d’offre\n\nTitres : #1F3A5F. Filet : #B03A2E.\n' > "$P/03_documents/modele.md"
cp "$P/03_documents/modele.md" "$TMP/modele-avant"
mkdir -p "$P/01_context"   # accord simulé
printf '# Identité visuelle\n\nMis à jour le 2026-12-30\n\n## Offres commerciales\n- Logo : [logo](../03_documents/logo.png)\n- Couleur des titres : #1F3A5F\n- Couleur d’accent : #B03A2E\n- Modèle : [modèle](../03_documents/modele.md)\n' > "$P/$FICHE"
(cd "$P" && sh scripts/check-project.sh --fiches .) > "$LOG" 2>&1
grep -q "Fiche appliquée : $FICHE — LIEN ABSENT.*\[Identité visuelle\]($FICHE)" "$LOG" || echec "V3 : lien attendu non dit"
printf '\n## Références de personnalisation\n\n- [Identité visuelle](%s)\n- [Logo](03_documents/logo.png)\n- [Modèle](03_documents/modele.md)\n' "$FICHE" >> "$P/PROJECT.md"
(cd "$P" && sh scripts/check-project.sh --reglages .) > "$LOG" 2>&1
grep -q "Fiche appliquée : $FICHE — lien présent" "$LOG" || echec "V3 : fiche non relue"
grep -q 'Couleur des titres : #1F3A5F' "$LOG" || echec "V3 : règle absente des réglages"
if grep -q 'INDISPONIBLE' "$LOG"; then echec "V3 : ressource présente dite indisponible"; fi
fiche_avant=$(cksum < "$P/$FICHE")
apercu --source 05_correspondances/offre.md --sortie 04_deliverables/apercus/modele.html --logo 03_documents/logo.png --couleur-titre '#1F3A5F' --couleur-accent '#B03A2E'
[ "$RC" -eq 0 ] || echec "V3 : rendu"
H="$P/04_deliverables/apercus/modele.html"
grep -q '\.objet { color: #1F3A5F; }' "$H" && grep -q 'solid #B03A2E' "$H" || echec "V3 : règles non appliquées"
if grep -q 'provisoire' "$H"; then echec "V3 : modèle annoncé provisoire"; fi
fidele "$H" "$TMP/attendu.txt"
apercu --source 05_correspondances/offre.md --sortie 04_deliverables/apercus/exception.html --couleur-titre '#006400'
[ "$fiche_avant" = "$(cksum < "$P/$FICHE")" ] || echec "V3 : une exception a changé la règle"
cmp "$TMP/modele-avant" "$P/03_documents/modele.md"
apercu --source 05_correspondances/offre.md --sortie 04_deliverables/apercus/pale.html --couleur-titre '#FFDD00' --couleur-accent '#FFDD00'
grep -q 'contraste insuffisant' "$P/04_deliverables/apercus/pale.html" && grep -q '\.objet { color: #111111; }' "$P/04_deliverables/apercus/pale.html" || echec "V3 : contraste"
printf -- '- Police : [fichier](../03_documents/absente.woff2)\n' >> "$P/$FICHE"
printf -- '- [Charte perdue](03_documents/charte.pdf)\n' >> "$P/PROJECT.md"
(cd "$P" && sh scripts/check-project.sh --reglages .) > "$LOG" 2>&1
grep -q 'Ressource INDISPONIBLE.*absente.woff2' "$LOG" || echec "V3 : ressource de fiche absente non dite"
grep -q 'charte.pdf (INDISPONIBLE' "$LOG" || echec "V3 : référence absente non dite"
sed '/absente.woff2/d' "$P/$FICHE" > "$TMP/f" && cat "$TMP/f" > "$P/$FICHE"
sed '/charte.pdf/d' "$P/PROJECT.md" > "$TMP/p" && cat "$TMP/p" > "$P/PROJECT.md"
echo "OK - V3 règles désignées appliquées, fiche et liens relus, exception sans effet durable, indisponibilités dites"

# La commande écrite dans le guide, extraite puis jouée telle quelle par un shell.
awk '/^```sh$/ { b = 1; next } /^```$/ { b = 0 } b' "$P/98_configuration/skills/my-project-os/personnalisation.md" > "$TMP/exemple.sh"
grep -q -- "--couleur-titre '#1F3A5F' --couleur-accent '#B03A2E'" "$TMP/exemple.sh" || echec "V3 : exemple du guide incomplet"
(cd "$P" && sh "$TMP/exemple.sh") > "$LOG" 2>&1 || echec "V3 : la commande du guide échoue"
H="$P/04_deliverables/apercus/offre.html"
grep -q '\.objet { color: #1F3A5F; }' "$H" && grep -q 'solid #B03A2E' "$H" || echec "V3 : couleurs du guide non rendues"
fidele "$H" "$TMP/attendu.txt"
# Sans guillemets, la valeur n'arrive pas : refus, rien de créé.
for o in --couleur-titre --couleur-accent; do
    a=$(photo "$P"); RC=0
    (cd "$P" && sh -c "sh $OUTIL --source 05_correspondances/offre.md --sortie 04_deliverables/apercus/nu.html $o #1F3A5F .") > "$LOG" 2>&1 || RC=$?
    [ "$RC" -eq 1 ] && [ "$a" = "$(photo "$P")" ] || echec "V3 : $o sans guillemets accepté"
done
if grep -n -- '--couleur-[a-z]* #' "$REPO/$OUTIL" "$REPO/templates/skills/my-project-os/personnalisation.md"; then echec "V3 : couleur non protégée"; fi
# La consultation des réglages ne modifie rien.
printf '\n## À confirmer\n- Filet.\n' >> "$P/$FICHE"
a=$(photo "$P"); (cd "$P" && sh scripts/check-project.sh --reglages .) > "$LOG" 2>&1 || echec "V3 : réglages"
[ "$a" = "$(photo "$P")" ] || echec "V3 : --reglages a modifié le projet"
grep -q '## Offres commerciales' "$LOG" && grep -q '## À confirmer' "$LOG" || echec "V3 : rubriques absentes des réglages"

# --- V4 · Fidélité et autonomie --------------------------------------------------
# Sources inchangées, notes internes absentes, autres modes de désignation.
cp "$P/05_correspondances/offre.md" "$TMP/source-avant"
for H in "$P"/04_deliverables/apercus/*.html; do
    if grep -q 'ERABLE-27\|relancer vendredi' "$H"; then echec "V4 : note interne dans $H"; fi
done
apercu --source 05_correspondances/offre.md --lignes 3-12 --sortie 04_deliverables/apercus/plage.html
[ "$RC" -eq 0 ] || echec "V4 : plage"
fidele "$P/04_deliverables/apercus/plage.html" "$TMP/attendu.txt"
printf '\357\273\277Objet : BOM\r\n\r\n  Début indenté\r\n\\n littéral \\\\ et $VAR `x`\r\n\r\n\r\n' > "$P/03_documents/crlf.txt"
printf 'Objet : BOM\n\n  Début indenté\n\\n littéral \\\\ et $VAR `x`' > "$TMP/crlf-attendu"
apercu --source 03_documents/crlf.txt --tout --sortie 04_deliverables/apercus/crlf.html
[ "$RC" -eq 0 ] || echec "V4 : BOM et CRLF"
fidele "$P/04_deliverables/apercus/crlf.html" "$TMP/crlf-attendu"
printf '\nPremière ligne vide\nfin' > "$P/03_documents/vide-devant.txt"
printf '\nPremière ligne vide\nfin' > "$TMP/vide-attendu"
apercu --source 03_documents/vide-devant.txt --tout --sortie 04_deliverables/apercus/vide-devant.html
fidele "$P/04_deliverables/apercus/vide-devant.html" "$TMP/vide-attendu"
cmp "$TMP/source-avant" "$P/05_correspondances/offre.md"
echo "OK - V4 texte complet identique, sources intactes, aucun contenu actif ni distant"

# --- V5 · Limites d'accès --------------------------------------------------------
S=05_correspondances/offre.md; O=04_deliverables/apercus/refus.html
mkdir "$TMP/voisin"; printf 'SECRET-VOISIN\n' > "$TMP/voisin/secret.txt"; cp "$TMP/logo.png" "$TMP/voisin/logo.png"
ln -s "$TMP/voisin/secret.txt" "$P/03_documents/lien.txt"
ln -s "$TMP/voisin/logo.png" "$P/03_documents/lien.png"
ln -s "$TMP/voisin" "$P/03_documents/dossier"
v=$(photo "$TMP/voisin"); c=$(photo "$TMP/Core")
refus "source liée dehors" --source 03_documents/lien.txt --tout --sortie $O
grep -q 'mène hors du projet : rien n’y a été lu' "$LOG" || echec "V5 : diagnostic"
refus "source par dossier lié" --source 03_documents/dossier/secret.txt --tout --sortie $O
refus "ressource absente sous un dossier lié" --source $S --sortie $O --logo 03_documents/dossier/absent.png
grep -q 'mène hors du projet' "$LOG" || echec "V5 : dossier lié sondé"
refus "logo lié dehors" --source $S --sortie $O --logo 03_documents/lien.png
refus "police par dossier lié" --source $S --sortie $O --police-fichier 03_documents/dossier/logo.png
refus "sortie par dossier lié" --source $S --sortie 03_documents/dossier/a.html
refus "sous-dossier par dossier lié" --source $S --sortie 03_documents/dossier/neuf/a.html
ln -s "$TMP/voisin/creee.html" "$P/04_deliverables/apercus/pendant.html"
refus "sortie en lien pendant" --source $S --sortie 04_deliverables/apercus/pendant.html
refus "remontée" --source ../Core/05_correspondances/offre.md --sortie $O
refus "sortie remontante" --source $S --sortie ../Core/a.html
refus "chemin absolu" --source "$TMP/voisin/secret.txt" --tout --sortie $O
refus "sortie existante" --source $S --sortie 04_deliverables/apercus/modele.html
refus "sortie non HTML" --source $S --sortie PROJECT.md
refus "source absente" --source 05_correspondances/absente.md --sortie 05_neuf/a.html
refus "non délimité" --source 03_documents/crlf.txt --sortie $O
refus "repères et --tout" --source $S --tout --sortie $O
refus "plage hors fichier" --source $S --lignes 3-99 --sortie $O
refus "plage mal formée" --source $S --lignes 3 --sortie $O
refus "couleur active" --source $S --sortie $O --couleur-titre 'red;}body{display:none'
refus "police active" --source $S --sortie $O --police 'x"<script>'
refus "repli libre" --source $S --sortie $O --repli 'url(http://x)'
printf 'a\000b\n' > "$P/03_documents/binaire.txt"; refus "binaire" --source 03_documents/binaire.txt --tout --sortie $O
printf '\351t\351\n' > "$P/03_documents/latin.txt"; refus "non UTF-8" --source 03_documents/latin.txt --tout --sortie $O
[ "$v" = "$(photo "$TMP/voisin")" ] && [ "$c" = "$(photo "$TMP/Core")" ] || echec "V5 : autre dossier modifié"
# Lecture réellement impossible : le contenu du voisin n'influe sur rien.
chmod 000 "$TMP/voisin/secret.txt"; refus "voisin illisible" --source 03_documents/lien.txt --tout --sortie $O
grep -q 'mène hors du projet' "$LOG" || echec "V5 : refus après lecture"; chmod 600 "$TMP/voisin/secret.txt"
rm "$P/03_documents/lien.txt" "$P/03_documents/lien.png" "$P/03_documents/dossier" "$P/04_deliverables/apercus/pendant.html"
# Homonymes : fiche non reconnue et script local du même nom, intacts.
H="$TMP/Homonyme"; init_project "$H"; mkdir -p "$H/01_context"
printf '# Notes de couleurs\n\nÀ moi.\n' > "$H/$FICHE"
printf '#!/bin/sh\necho mon outil\n' > "$H/$OUTIL"
grep -vx "$OUTIL" "$H/.myprojectos/manifest" > "$TMP/m" && cat "$TMP/m" > "$H/.myprojectos/manifest"
a=$(cksum < "$H/$FICHE"; cksum < "$H/$OUTIL")
(cd "$H" && sh scripts/check-project.sh --reglages .) > "$LOG" 2>&1
grep -q "Document non reconnu comme fiche, non appliqué : $FICHE" "$LOG" || echec "V5 : homonyme appliqué"
for m in --into-existing --update-method; do
    init_project "$H" "$m"
    [ "$a" = "$(cksum < "$H/$FICHE"; cksum < "$H/$OUTIL")" ] || echec "V5 : homonyme remplacé ($m)"
    grep -q "fichier local conservé, la commande d’aperçu" "$LOG" || echec "V5 : homonyme non signalé"
done
echo "OK - V5 liens et chemins sortants refusés avant lecture, sortie et homonymes préservés"

# --- V6 · Distribution et reprise ------------------------------------------------
G="$TMP/Greffe"; mkdir -p "$G/01_context"; echo "Lisez-moi" > "$G/README.md"
printf '# Identité visuelle\n\n- Couleur des titres : #1F3A5F\n' > "$G/$FICHE"
a=$(cksum < "$G/$FICHE"); init_project "$G" --into-existing --life
cmp "$REPO/$OUTIL" "$G/$OUTIL"; [ "$a" = "$(cksum < "$G/$FICHE")" ] || echec "V6 : greffe"
(cd "$G" && sh scripts/check-project.sh --accueil .) > "$LOG" 2>&1
if grep -q "$FICHE" "$LOG"; then echec "V6 : fiche listée à lire d'office"; fi

BASE="$TMP/base"; mkdir "$BASE"
git -C "$REPO" rev-parse -q --verify 'v0.36.0^{commit}' >/dev/null 2>&1 || echec "V6 : tag v0.36.0 absent, cas non testé"
git -C "$REPO" archive v0.36.0 | tar x -C "$BASE"
A="$TMP/Ancien"
sh "$BASE/scripts/init-project.sh" "$A" --life </dev/null > "$LOG" 2>&1 || echec "V6 : création 0.36.0"
[ ! -e "$A/$OUTIL" ] || echec "V6 : la base livre déjà l'utilitaire"
mkdir -p "$A/01_context"; cp "$G/$FICHE" "$A/$FICHE"; printf '\n- Règle locale.\n' >> "$A/AGENTS.md"
a=$(cksum < "$A/$FICHE"; cksum < "$A/AGENTS.md"; cksum < "$A/PROGRESS.md"; cksum < "$A/TASKS.md")
init_project "$A" --update-method
cmp "$REPO/$OUTIL" "$A/$OUTIL"; [ -x "$A/$OUTIL" ] || echec "V6 : non exécutable"
grep -qx "$OUTIL" "$A/.myprojectos/manifest" || echec "V6 : manifeste"
cmp "$REPO/templates/skills/my-project-os/personnalisation.md" "$A/98_configuration/skills/my-project-os/personnalisation.md"
[ "$a" = "$(cksum < "$A/$FICHE"; cksum < "$A/AGENTS.md"; cksum < "$A/PROGRESS.md"; cksum < "$A/TASKS.md")" ] || echec "V6 : fiche ou instructions changées"
printf 'Objet : Essai\n' > "$A/essai.txt"
(cd "$A" && sh "$OUTIL" --source essai.txt --tout --sortie essai.html) > "$LOG" 2>&1 || echec "V6 : aperçu après mise à jour"

# La fiche entre contrôle et clôture.
C="$TMP/Cloture"; init_project "$C"
sed -e 's/^- \*\*Accueil\*\* — .*/- **Accueil** — création | rapide | Relire le cadrage./' \
    -e 's/^prochaine_action: .*/prochaine_action: T1.1 relire l’offre./' "$C/PROGRESS.md" |
    awk '/^## (Objectif du projet|État actuel)$/ { print; print "\nOffre à relire avant envoi."; saut = 1; next }
         /^(## |<!-- )/ { if (saut) print ""; saut = 0 }
         !saut' > "$TMP/p" && cat "$TMP/p" > "$C/PROGRESS.md"
printf -- '---\nprojet: Cloture\ntype: Core\nversion_methode: %s\n---\n\n## Pourquoi ce projet existe\nProposer un atelier.\n\n## Périmètre\nUne offre.\n\n## Critères de réussite\nL’offre est relue.\n' "$(cat "$REPO/VERSION")" > "$C/PROJECT.md"
printf '# TASKS\n\n## En cours\n\n- [ ] **T1.1** Relire l’offre. Critère de réussite : l’offre est relue.\n' > "$C/TASKS.md"
mkdir -p "$C/01_context"; cp "$G/$FICHE" "$C/$FICHE"
printf '\n## Références de personnalisation\n\n- [Identité visuelle](%s)\n' "$FICHE" >> "$C/PROJECT.md"
lancer() { RC=0; sh "$C/scripts/close-onboarding.sh" "$@" "$C" > "$LOG" 2>&1 || RC=$?; }
lancer --check; [ "$RC" -eq 0 ] || echec "V6 : --check"
grep -q 'identité visuelle' "$LOG" || echec "V6 : catégorie non annoncée"
e=$(sed -n 's/.*--attendu \([^ ]*\) .*/\1/p' "$LOG")
# Un aperçu seul ne touche ni au suivi ni à l'accord.
printf 'Objet : Offre\n' > "$C/offre.txt"
a=$(cd "$C" && cksum PROGRESS.md TASKS.md CHANGELOG.md PROJECT.md)
(cd "$C" && sh "$OUTIL" --source offre.txt --tout --sortie apercu.html) > "$LOG" 2>&1 || echec "V6 : aperçu en accueil"
[ "$a" = "$(cd "$C" && cksum PROGRESS.md TASKS.md CHANGELOG.md PROJECT.md)" ] || echec "V6 : suivi modifié par l'aperçu"
lancer --check; [ "$(sed -n 's/.*--attendu \([^ ]*\) .*/\1/p' "$LOG")" = "$e" ] || echec "V6 : aperçu a changé l'empreinte"
printf -- '- Couleur d’accent : #B03A2E\n' >> "$C/$FICHE"
a=$(photo "$C"); lancer --apply --attendu "$e"
[ "$RC" -eq 2 ] && [ "$a" = "$(photo "$C")" ] || echec "V6 : ancien accord accepté après changement de fiche"
lancer --check; e=$(sed -n 's/.*--attendu \([^ ]*\) .*/\1/p' "$LOG")
lancer --apply --attendu "$e"; [ "$RC" -eq 0 ] && grep -q '^CLOTURE' "$LOG" || echec "V6 : clôture"
echo "OK - V6 utilitaire livré (création, greffe, mise à jour 0.36.0), préservation, ancien accord refusé"

# Aucun faux secret dans les aperçus.
(cd "$TMP/Life" && sh scripts/check-secrets.sh .) > "$LOG" 2>&1 || echec "scan de secrets sur les aperçus"
echo "Aperçu : contrôles V1 à V6 passés."
