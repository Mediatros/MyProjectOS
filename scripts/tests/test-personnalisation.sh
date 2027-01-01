#!/bin/sh
# Personnalisation facultative (lots 2.1 et 2.2) : livraison des guides, fiches
# préservées, références signalées, limite de la clôture. Vérifie des fichiers,
# pas la conversation. Aucun modèle, compte externe ni réseau.
# Les titres de fiche portent l’apostrophe typographique, voulue ici.
# shellcheck disable=SC1112
set -eu
unset SANDBOX_RUNTIME # la maintenance est refusée en bac à sable (DEC-0068)
unset CLAUDECODE # sans client : la preuve de présentation est testée dans test-accueil.sh
REPO=$(CDPATH='' cd -- "$(dirname -- "$0")/../.." && pwd)
TMP=$(mktemp -d 2>/dev/null || mktemp -d -t myprojectos-personnalisation)
trap 'rm -rf "$TMP"' EXIT
trap 'exit 1' INT TERM
HOME="$TMP/home"
export HOME
mkdir "$HOME"
SKILL=98_configuration/skills/my-project-os
GUIDE="$SKILL/personnalisation.md"
LOG="$TMP/log"

init_project() {
    sh "$REPO/scripts/init-project.sh" "$@" </dev/null > "$LOG" 2>&1 || {
        cat "$LOG" >&2
        exit 1
    }
}
echec() { echo "ÉCHEC : $1" >&2; [ ! -f "$LOG" ] || cat "$LOG" >&2; exit 1; }
controle() { sh "$1/scripts/check-project.sh" "$1" > "$LOG" 2>&1 || true; }
sans_fiche() {
    for _f in preferences contexte style-ecriture identite-visuelle; do
        [ ! -e "$1/01_context/$_f.md" ] || echec "fiche $_f créée d'office dans $1"
    done
    [ ! -d "$1/01_context" ] || echec "01_context créé d'office dans $1"
    if grep -q '01_context' "$1/.myprojectos/manifest"; then echec "fiche au manifeste"; fi
}
empreintes() {
    # La mise à jour réécrit seulement version_methode dans PROJECT.md.
    (cd "$1" && cksum 01_context/*.md PROGRESS.md TASKS.md && grep -v '^version_methode:' PROJECT.md | cksum)
}
fiches() {
    mkdir -p "$1/01_context"
    printf '# Préférences de dialogue\n\nMis à jour le 2026-12-30\n\n- Tutoyer.\n' > "$1/01_context/preferences.md"
    printf '# Contexte du projet\n\nMis à jour le 2026-12-30\n\n- Signature : SIGN-TEMOIN.\n' > "$1/01_context/contexte.md"
    printf '# Style d’écriture\n\nMis à jour le 2026-12-30\n\n## Courriers\n- Vouvoyer le destinataire.\n' > "$1/01_context/style-ecriture.md"
}

# --- Livraison sur les quatre types, sans aucune fiche ------------------------
for t in Core Life Code Hybrid; do
    case "$t" in
        Core) set -- ;;
        Life) set -- --life ;;
        Code) set -- --code ;;
        Hybrid) set -- --life --code --knowledge ;;
    esac
    P="$TMP/$t"
    init_project "$P" "$@"
    cmp "$REPO/templates/skills/my-project-os/personnalisation.md" "$P/$GUIDE"
    for agent in .claude .agents; do cmp "$P/$GUIDE" "$P/$agent/skills/my-project-os/personnalisation.md"; done
    sans_fiche "$P"
    controle "$P"
    if grep -qi 'personnalisation introuvable\|01_context' "$LOG"; then echec "absence de fiche signalée ($t)"; fi
    grep -q '^## Personnalisation' "$P/AGENTS.md" || echec "rappel absent de AGENTS.md ($t)"
    for m in 'Montre-moi mes réglages' 'check-project.sh --reglages' 'le projet n’est pas modifié' \
        'aucune configuration du client, du compte ou du système' 'supports concernés' 'points à confirmer'; do
        grep -q "$m" "$P/AGENTS.md" || echec "AGENTS.md sans « $m » ($t)"
        [ "$m" = 'points à confirmer' ] || [ "$m" = 'supports concernés' ] ||
            grep -q "$m" "$P/$SKILL/SKILL.md" || echec "SKILL.md sans « $m » ($t)"
    done
done
grep -q 'personnalisation.md' "$TMP/Core/$SKILL/SKILL.md"
grep -q 'personnalisation.md' "$TMP/Core/$SKILL/accueil.md"
grep -q '<!-- rubriques:debut -->' "$TMP/Core/$GUIDE"
grep -q '^## Mon style d’écriture' "$TMP/Core/$GUIDE"
grep -q '^3. Mon style d’écriture' "$TMP/Core/$GUIDE"
grep -q '^4. Mon identité visuelle' "$TMP/Core/$GUIDE"
grep -q '^5. Rien pour le moment' "$TMP/Core/$GUIDE"
grep -q '^## Mon identité visuelle' "$TMP/Core/$GUIDE"
test -x "$TMP/Core/scripts/apercu-document.sh" || echec "aperçu visuel non livré"
# Périmètre livré du lot 2.4 : présence des consignes, pas comportement d'un modèle.
# DEC-0067 : la reprise de règles d'un autre projet est retirée de la 0.37.0.
for m in '^## Règles venues d’un autre projet' 'pas disponible dans cette version' 'ne pas ouvrir la source' \
    'quel que soit l’accord' 'n’est pas un retrait' 'ne s’écrit que par ce qui a été montré'; do
    grep -q "$m" "$TMP/Core/$GUIDE" || echec "guide sans « $m »"
done
if grep -q 'Importer des règles' "$TMP/Core/$GUIDE" "$TMP/Core/$SKILL/SKILL.md" "$TMP/Core/AGENTS.md"; then echec "parcours d'import encore offert"; fi
grep -q 'importe cette règle » (non disponible' "$TMP/Core/$SKILL/SKILL.md" || echec "aiguillage sans indisponibilité"
echo "OK - guide livré sur quatre types et Knowledge, aucune fiche créée"

# --- Références : seul un lien mort est signalé, sans contenu -----------------
P="$TMP/Life"
printf '\n- Personnalisation : ne me le propose plus ici.\n' >> "$P/PROGRESS.md"
printf '\nVoir 01_context/preferences.md (mention sans lien).\n```markdown\n[exemple](01_context/contexte.md)\n```\n' >> "$P/PROJECT.md"
controle "$P"
if grep -q 'personnalisation introuvable' "$LOG"; then echec "refus, mention ou exemple signalé"; fi
printf '\n## Références de personnalisation\n\n- [Préférences](01_context/preferences.md)\n- [Modèle](03_documents/modele-Dupont.md)\n' >> "$P/PROJECT.md"
controle "$P"
grep -q '\[!\].*personnalisation introuvable.*PROJECT.md(preferences.md)' "$LOG" || echec "fiche liée absente non signalée"
if grep -q 'Dupont' "$LOG"; then echec "chemin libre affiché"; fi
if grep -q '\[X\]' "$LOG"; then echec "référence absente bloquante"; fi
fiches "$P"
mkdir -p "$P/03_documents"
echo "Modèle" > "$P/03_documents/modele-Dupont.md"
controle "$P"
if grep -q 'personnalisation introuvable' "$LOG"; then cat "$LOG"; echec "références présentes signalées"; fi
if grep -q 'SIGN-TEMOIN' "$LOG"; then echec "contenu privé affiché"; fi
printf -- '- [Signature](signature.md)\n' >> "$P/01_context/contexte.md"
controle "$P"
grep -q 'personnalisation introuvable.*01_context/contexte.md' "$LOG" || echec "lien mort d'une fiche non signalé"
sed '/Signature](signature.md)/d' "$P/01_context/contexte.md" > "$TMP/c" && mv "$TMP/c" "$P/01_context/contexte.md"
rm "$P/01_context/style-ecriture.md"
printf -- '- [Style](01_context/style-ecriture.md)\n' >> "$P/PROGRESS.md"
controle "$P"
grep -q 'personnalisation introuvable.*PROGRESS.md(style-ecriture.md)' "$LOG" || echec "fiche de style liée absente non signalée"
sed '/Style](01_context/d' "$P/PROGRESS.md" > "$TMP/c" && mv "$TMP/c" "$P/PROGRESS.md"
fiches "$P"
echo "OK - référence morte signalée, refus, mention et absence ignorés, rien de privé affiché"

# Un lien qui sort du projet est signalé, même si sa cible existe.
cp "$P/PROJECT.md" "$TMP/projet-intact"
printf -- '- [Voisin](../Core/AGENTS.md)\n' >> "$P/PROJECT.md"
controle "$P"
grep -q 'personnalisation introuvable ou hors du projet' "$LOG" || echec "lien vers un autre projet accepté"
cp "$TMP/projet-intact" "$P/PROJECT.md"
ln -s ../../Core/AGENTS.md "$P/03_documents/lien.md"
printf -- '- [Lien](03_documents/lien.md)\n' >> "$P/PROJECT.md"
controle "$P"
grep -q 'personnalisation introuvable ou hors du projet' "$LOG" || echec "lien symbolique sortant accepté"
rm "$P/03_documents/lien.md"
cp "$TMP/projet-intact" "$P/PROJECT.md"
printf -- '- [Dossier](03_documents)\n' >> "$P/PROJECT.md"
controle "$P"
grep -q 'personnalisation introuvable' "$LOG" || echec "dossier accepté comme référence"
cp "$TMP/projet-intact" "$P/PROJECT.md"
cp "$P/01_context/contexte.md" "$TMP/contexte-intact"
printf -- '- [Modèle](../03_documents/modele-Dupont.md)\n' >> "$P/01_context/contexte.md"
controle "$P"
if grep -q 'personnalisation introuvable' "$LOG"; then echec "lien interne depuis une fiche refusé"; fi
cp "$TMP/contexte-intact" "$P/01_context/contexte.md"
echo "OK - lien sortant ou vers un dossier signalé, lien interne d’une fiche accepté"

# --- Greffe et mise à jour : fiches intactes ----------------------------------
avant=$(empreintes "$P")
init_project "$P" --into-existing
test "$avant" = "$(empreintes "$P")" || echec "greffe a modifié les fiches"
init_project "$P" --update-method
test "$avant" = "$(empreintes "$P")" || echec "mise à jour a modifié les fiches"
echo "OK - greffe et mise à jour sans toucher aux fiches"

# --- Mise à jour depuis la base 0.36.0, accueil en pause ----------------------
BASE="$TMP/base"
mkdir "$BASE"
if git -C "$REPO" rev-parse -q --verify 'v0.36.0^{commit}' >/dev/null 2>&1; then
    git -C "$REPO" archive v0.36.0 | tar x -C "$BASE"
    origine="base v0.36.0 du tag"
else
    # Clone sans tags : simuler l'ancienne livraison à partir de la candidate.
    cp -R "$REPO/templates" "$REPO/scripts" "$REPO/VERSION" "$BASE/"
    origine="base simulée (tag absent)"
    sed '/my-project-os\/personnalisation.md$/d; s/accueil.md personnalisation.md/accueil.md/' \
        "$REPO/scripts/init-project.sh" > "$BASE/scripts/init-project.sh"
fi
O="$TMP/Ancien"
sh "$BASE/scripts/init-project.sh" "$O" --life </dev/null > "$LOG" 2>&1 || echec "création avec la base"
test ! -e "$O/$GUIDE" || echec "la base livre déjà le guide"
fiches "$O"
printf '# Notes libres\n\nÀ moi.\n' > "$O/01_context/notes.md"
sed 's/^- \*\*Accueil\*\* — .*/- **Accueil** — création | guidé | Personnalisation : préférences à choisir./' \
    "$O/PROGRESS.md" > "$TMP/p" && mv "$TMP/p" "$O/PROGRESS.md"
cp "$O/AGENTS.md" "$TMP/agents-avant"
avant=$(empreintes "$O")
init_project "$O" --update-method
test "$avant" = "$(empreintes "$O")" || echec "mise à jour depuis la base a modifié le projet"
cmp "$TMP/agents-avant" "$O/AGENTS.md" || echec "AGENTS.md du projet réécrit"
cmp "$REPO/templates/skills/my-project-os/personnalisation.md" "$O/$GUIDE"
(cd "$O" && sh scripts/check-project.sh --accueil .) > "$LOG" 2>&1
grep -q 'guidé | Personnalisation : préférences à choisir' "$LOG" || echec "reprise perdue"
controle "$O"
if grep -q '\[X\]\|personnalisation introuvable' "$LOG"; then echec "projet à jour signalé"; fi
rm "$O/$GUIDE"
controle "$O"
grep -q '\[!\].*personnalisation.md absent' "$LOG" || echec "guide manquant non signalé"
echo "OK - mise à jour ($origine) : trois fiches, notes libres, accueil en pause préservés"

# --- Adoption : les fiches ne sont pas des documents à lire d'office ----------
A="$TMP/Adoption"
mkdir -p "$A/01_context"
fiches "$A"
printf '# Notes libres\n' > "$A/01_context/style-ecriture.md"
echo "Lisez-moi" > "$A/README.md"
init_project "$A" --into-existing --life
(cd "$A" && sh scripts/check-project.sh --accueil .) > "$LOG" 2>&1
grep -q '^- README.md' "$LOG" || echec "README non listé"
grep -q '01_context/style-ecriture.md' "$LOG" || echec "homonyme non reconnu masqué"
if grep -q '01_context/preferences.md\|01_context/contexte.md' "$LOG"; then echec "fiche listée à lire d'office"; fi
printf '# Style d\047écriture\n' > "$A/01_context/style-ecriture.md"
(cd "$A" && sh scripts/check-project.sh --accueil .) > "$LOG" 2>&1
if grep -q '01_context/style-ecriture.md' "$LOG"; then echec "fiche de style à apostrophe droite listée"; fi
echo "OK - adoption : fiches reconnues lues à la demande, homonyme signalé comme document"

# --- Copie personnelle de la skill --------------------------------------------
mkdir -p "$HOME/.claude/skills/my-project-os"
controle "$TMP/Core"
grep -q '\[!\].*my-project-os : copie personnelle' "$LOG" || echec "copie masquante non signalée"
rm -rf "$HOME/.claude/skills/my-project-os"
echo "OK - copie personnelle masquante signalée"

# --- Clôture : les fiches et références directes sont dans l'empreinte ---------
M="$TMP/Modele-cloture"
init_project "$M"
sed -e 's/^- \*\*Accueil\*\* — .*/- **Accueil** — création | rapide | Relire le cadrage./' \
    -e 's/^prochaine_action: .*/prochaine_action: T1.1 relire le courrier./' "$M/PROGRESS.md" |
    awk '/^## (Objectif du projet|État actuel)$/ { print; print "\nCourrier à relire avant envoi."; saut = 1; next }
         /^(## |<!-- )/ { if (saut) print ""; saut = 0 }
         !saut' > "$TMP/p" && mv "$TMP/p" "$M/PROGRESS.md"
printf -- '---\nprojet: Cloture\ntype: Core\nversion_methode: %s\n---\n\n## Pourquoi ce projet existe\nObtenir une réponse du syndic.\n\n## Périmètre\nUn courrier.\n\n## Critères de réussite\nLa demande porte sur une semaine.\n' "$(cat "$REPO/VERSION")" > "$M/PROJECT.md"
printf '# TASKS\n\n## En cours\n\n- [ ] **T1.1** Relire le courrier. Critère de réussite : la demande porte sur une semaine.\n' > "$M/TASKS.md"
C="$TMP/Cloture"
neuf() { rm -rf "$C"; cp -RP "$M" "$C"; }
lancer() { RC=0; sh "$C/scripts/close-onboarding.sh" "$@" "$C" > "$LOG" 2>&1 || RC=$?; }
empreinte_de() { lancer --check; [ "$RC" -eq 0 ] || echec "--check"; sed -n 's/.*--attendu \([^ ]*\) .*/\1/p' "$LOG"; }
photo() { (cd "$C" && find . -type f -exec cksum {} \; | LC_ALL=C sort -k3); }
refus() { # empreinte, libellé
    _a=$(photo); lancer --apply --attendu "$1"
    [ "$RC" -eq 2 ] || echec "$2 : code $RC au lieu de 2"
    [ "$_a" = "$(photo)" ] || echec "$2 : écriture pendant un refus"
}

lier() { # les fiches désignées comme le guide le prescrit
    printf '\n## Références de personnalisation\n\n' >> "$C/PROJECT.md"
    for _f in preferences contexte style-ecriture; do
        printf -- '- [%s](01_context/%s.md)\n' "$_f" "$_f" >> "$C/PROJECT.md"
    done
}

# Témoin sans fiche : un document non désigné ne change rien.
neuf; e0=$(empreinte_de)
mkdir -p "$C/01_context"; printf '# Notes libres\n\nSignature : SIGN-TEMOIN.\n' > "$C/01_context/preferences.md"
test "$e0" = "$(empreinte_de)" || echec "un homonyme non reconnu entre dans l'empreinte"
if grep -q 'Personnalisation couverte\|SIGN-TEMOIN' "$LOG"; then echec "homonyme annoncé ou affiché"; fi

# Modification, disparition, apparition.
neuf; fiches "$C"; lier; e1=$(empreinte_de)
grep -q 'contexte, préférences de dialogue, style d’écriture' "$LOG" || echec "catégories couvertes absentes"
if grep -q 'SIGN-TEMOIN' "$LOG"; then echec "contenu privé affiché"; fi
printf -- '- Deux phrases maximum.\n' >> "$C/01_context/style-ecriture.md"
refus "$e1" "fiche modifiée"
e2=$(empreinte_de); rm "$C/01_context/contexte.md"; refus "$e2" "fiche disparue"
neuf; e3=$(empreinte_de); fiches "$C"; refus "$e3" "fiche apparue"

# Référence équivalente désignée, déplacement, lien sortant, référence vide.
neuf; mkdir -p "$C/03_documents"; echo "Vouvoyer." > "$C/03_documents/charte.md"
printf '\n## Références de personnalisation\n\n- [Charte](03_documents/charte.md)\n- [Charte encore](./03_documents/charte.md)\n' >> "$C/PROJECT.md"
e4=$(empreinte_de)
grep -q '1 référence(s) désignée(s)' "$LOG" || echec "référence non dédupliquée"
echo "Tutoyer." >> "$C/03_documents/charte.md"; refus "$e4" "référence modifiée"
e5=$(empreinte_de); mv "$C/03_documents/charte.md" "$C/03_documents/autre.md"; refus "$e5" "référence déplacée"
lancer --check; [ "$RC" -eq 2 ] && grep -q 'introuvable' "$LOG" || echec "référence absente acceptée"
echo "Voisin." > "$TMP/voisin.md"; ln -s "$TMP/voisin.md" "$C/03_documents/charte.md"
lancer --check; [ "$RC" -eq 2 ] && grep -q 'sort du projet' "$LOG" || echec "lien sortant accepté"
rm "$C/03_documents/charte.md"; : > "$C/03_documents/charte.md"
lancer --check; [ "$RC" -eq 2 ] && grep -q 'est vide' "$LOG" || echec "référence vide acceptée"
echo "OK - fiche ou référence modifiée, apparue, disparue, déplacée ou sortante : ancien accord refusé"

# Texte inchangé : clôture, puis une fiche supprimée ne rouvre rien.
neuf; fiches "$C"; lier
printf '\n- Refus : ne plus proposer la personnalisation ici.\n' >> "$C/PROGRESS.md"
e6=$(empreinte_de); lancer --apply --attendu "$e6"
[ "$RC" -eq 0 ] && grep -q '^CLOTURE' "$LOG" || echec "clôture avec fiches inchangées"
grep -q 'ne plus proposer la personnalisation' "$LOG" || echec "refus absent du bilan"
rm "$C/01_context/style-ecriture.md"
lancer --apply --attendu "$e6"; grep -q '^DEJA_CLOTURE' "$LOG" || echec "seconde clôture après retrait de fiche"
echo "OK - clôture inchangée, refus restitué, projet clos non rouvert par une fiche"

# Dossier temporaire interdit : échec propre, aucune écriture.
neuf; a=$(photo); RC=0
TMPDIR="$TMP/interdit" sh "$C/scripts/close-onboarding.sh" --check "$C" > "$LOG" 2>&1 || RC=$?
[ "$RC" -eq 1 ] && grep -q '^ERREUR' "$LOG" && [ "$a" = "$(photo)" ] || echec "dossier temporaire interdit"

# Attente de validation encore active : refusée. Histoire et prix : permis.
neuf; sed 's/^prochaine_action: .*/prochaine_action: T1.1 relire le courrier et valider le cadrage./' "$C/PROGRESS.md" > "$TMP/p" && mv "$TMP/p" "$C/PROGRESS.md"
lancer --check; [ "$RC" -eq 2 ] && grep -q 'attend encore la validation' "$LOG" || echec "attente de cadrage acceptée"
neuf; awk '{ print } /^## État actuel$/ { print "\nCadrage en cours, pas encore validé." }' "$C/PROGRESS.md" > "$TMP/p" && mv "$TMP/p" "$C/PROGRESS.md"
lancer --check; [ "$RC" -eq 2 ] || echec "état périmé accepté"
neuf; awk '{ print } /^## État actuel$/ { print "\nLe cadrage validé en 2025 reste en place ; faire valider le prix." }' "$C/PROGRESS.md" > "$TMP/p" && mv "$TMP/p" "$C/PROGRESS.md"
lancer --check; [ "$RC" -eq 0 ] || echec "mention historique ou prix refusés"
echo "OK - état en attente refusé avant PRET, mentions légitimes permises"

for phrase in 'Cadrage enregistré, courrier à valider avant envoi.' 'Cadrage terminé, courrier en cours de relecture.' 'Cadrage fait, faire valider le prix.'; do
    neuf; PH="$phrase" awk '{ print } /^## État actuel$/ { print "\n" ENVIRON["PH"] }' "$C/PROGRESS.md" > "$TMP/p" && mv "$TMP/p" "$C/PROGRESS.md"
    lancer --check; [ "$RC" -eq 0 ] || echec "état légitime refusé : $phrase"
done
printf 'Consigne locale.\n' >> "$C/CLAUDE.md" # un écart réel, sinon rien à refuser
sh "$C/scripts/check-project.sh" --socle-refus "$C" > "$LOG" 2>&1
grep -q 'ne couvre que cette option' "$LOG" || echec "portée du refus technique non dite"

# Pause : une seule ligne ciblée, origine et parcours conservés.
neuf; cp "$C/PROGRESS.md" "$TMP/avant-pause"
# DEC-0067 : la pause prépare, seule l'application après présentation écrit.
accepter() {
    _n=$( (cd "$C" && sh scripts/accord.sh montrer) 2>&1 | sed -n 's/^PROPOSITION \([0-9-]*\) .*/\1/p')
    (cd "$C" && env -u CLAUDECODE sh scripts/accord.sh appliquer --attendu "$_n") > "$LOG" 2>&1 || echec "pause non appliquée"
}
lancer --pause 'Style des courriers : choisir entre direct et posé.'
[ "$RC" -eq 0 ] && grep -q '^PAUSE_PREPAREE' "$LOG" || echec "pause"
cmp -s "$TMP/avant-pause" "$C/PROGRESS.md" || echec "pause écrite sans présentation"
accepter
grep -qx -- '- \*\*Accueil\*\* — création | rapide | Style des courriers : choisir entre direct et posé.' "$C/PROGRESS.md" || echec "ligne de reprise"
[ "$(diff "$TMP/avant-pause" "$C/PROGRESS.md" | grep -c '^>')" -le 2 ] || echec "pause : plus que le repère et la date"
(cd "$C" && sh scripts/check-project.sh --accueil .) > "$LOG" 2>&1
grep -q 'Guide à lire avant de répondre' "$LOG" || echec "guide de style non indiqué à la reprise"
lancer --pause 'Comparer les deux variantes.' --parcours guidé
accepter
grep -qx -- '- \*\*Accueil\*\* — création | guidé | Comparer les deux variantes.' "$C/PROGRESS.md" || echec "changement de parcours"
[ "$(grep -c '^- \*\*Accueil\*\*' "$C/PROGRESS.md")" = 1 ] || echec "pause répétée : repère doublé"
for mauvais in 'a | b' '   '; do
    a=$(photo); lancer --pause "$mauvais"
    [ "$RC" -eq 1 ] && [ "$a" = "$(photo)" ] || echec "note invalide acceptée : $mauvais"
done
neuf; sed 's/^- \*\*Accueil\*\* — .*/- **Accueil** — création | à choisir/' "$C/PROGRESS.md" > "$TMP/p" && mv "$TMP/p" "$C/PROGRESS.md"
a=$(photo); lancer --pause 'Plus tard.'; [ "$RC" -eq 1 ] && [ "$a" = "$(photo)" ] || echec "parcours deviné"
lancer --pause 'Plus tard.' --parcours rapide; [ "$RC" -eq 0 ] || echec "parcours précisé"
neuf; sed 's/^- \*\*Accueil\*\* — .*/- **Accueil** — cassé/' "$C/PROGRESS.md" > "$TMP/p" && mv "$TMP/p" "$C/PROGRESS.md"
a=$(photo); lancer --pause 'Plus tard.' --parcours rapide; [ "$RC" -eq 1 ] && [ "$a" = "$(photo)" ] || echec "ligne endommagée réécrite"
[ "$(head -n 1 "$LOG")" = ERREUR ] || echec "première ligne du refus de pause"
echo "OK - pause ciblée, reprise indiquée, note, parcours ou ligne invalides refusés sans écriture"
# --- Règle locale : ajout, retrait, isolation entre deux projets fictifs ------
LIFE="$TMP/loc-life"
PRO="$TMP/source-retiree"
init_project "$LIFE" --life
init_project "$PRO"
mkdir -p "$LIFE/01_context" "$PRO/01_context"
printf '# Style d’écriture\n\nMis à jour le 2026-12-30\n\n## Courriers\n- Viser trois phrases au maximum.\n' > "$LIFE/01_context/style-ecriture.md"
printf '# Contexte du projet\n\nMis à jour le 2026-12-30\n\n- Signature : SIGN-B.\n' > "$PRO/01_context/contexte.md"
printf '\n## Références de personnalisation\n\n- [Style](01_context/style-ecriture.md)\n' >> "$LIFE/PROJECT.md"
reglages() { sh "$1/scripts/check-project.sh" --reglages "$1" | sed 's/Mis à jour le .*/Mis à jour le DATE/'; }
avant=$(reglages "$LIFE")
printf -- '- Commencer par la demande.\n' >> "$LIFE/01_context/style-ecriture.md"
reglages "$LIFE" > "$LOG"; grep -q 'Commencer par la demande' "$LOG" || echec "règle locale non relue"
sed '/Commencer par la demande./d' "$LIFE/01_context/style-ecriture.md" > "$TMP/c"
cat "$TMP/c" > "$LIFE/01_context/style-ecriture.md"
[ "$avant" = "$(reglages "$LIFE")" ] || echec "retrait incomplet"
echo "OK - règle locale ajoutée puis retirée, état antérieur retrouvé"
# Une fiche qui n'est qu'un lien vers un autre projet n'est ni lue ni appliquée.
ln -s "$TMP/source-retiree/01_context/contexte.md" "$LIFE/01_context/contexte.md"
reglages "$LIFE" > "$LOG"
grep -q 'Hors du projet, ni lu ni appliqué : 01_context/contexte.md' "$LOG" || echec "fiche liée à un autre projet lue"
if grep -q 'SIGN-B' "$LOG"; then echec "contenu d'un autre projet affiché"; fi
echo "OK - lien vers un autre projet refusé"
# Fiches de règles : signature et données privées exclues (défense secondaire).
I="$TMP/Import"
init_project "$I" --life
I=$(CDPATH='' cd -- "$I" && pwd -P)
printf 'Répondre en listes courtes. Signer les réponses SIGN-B.\n' | sh "$I/scripts/accord.sh" filtrer > "$LOG" 2>&1 && echec "signature non détectée"
grep -qx 'Répondre en listes courtes. *' "$LOG" || echec "règle utile perdue"
grep -q 'Écarté (valeurs non reproduites) : signature' "$LOG" || echec "catégorie non dite"
if grep -q 'SIGN-B' "$LOG"; then echec "valeur exclue réaffichée"; fi
for r in 'Écrire à jean@exemple.fr.' 'Rappeler au 06 12 34 56 78.' 'Facturer 450 € la journée.' 'Rappeler le rendez-vous du 8 décembre.' 'Lire ../autre/fiche.md avant.' 'Voir https://exemple.fr ensuite.'; do
    printf '%s\n' "$r" | sh "$I/scripts/accord.sh" filtrer > "$LOG" 2>&1 && echec "non écartée : $r"
done
for r in 'Signaler les réserves en premier.' 'Désigner le lot par son nom.' 'Tutoyer.' 'Trois phrases au plus, et/ou une liste.'; do
    printf '%s\n' "$r" | sh "$I/scripts/accord.sh" filtrer > "$LOG" 2>&1 || echec "règle légitime écartée : $r"
done
fiche="$I/01_context/preferences.md"
h() { printf '%s' "$1" | CLAUDE_PROJECT_DIR="$I" sh "$I/.claude/hooks/hook-pre-write.sh" > "$LOG"; }
h "{\"tool_name\":\"Write\",\"tool_input\":{\"file_path\":\"$fiche\",\"content\":\"# Préférences de dialogue\\n\\n- Signer les réponses SIGN-B.\"}}"
grep -q '"deny"' "$LOG" || echec "écriture directe d'une signature permise"
if grep -q 'SIGN-B' "$LOG"; then echec "valeur dans le refus"; fi
h '{"tool_name":"Bash","tool_input":{"command":"echo - Signer SIGN-B >> 01_context/preferences.md"}}'
grep -q '"deny"' "$LOG" || echec "écriture par le terminal permise"
(cd "$I" && sh scripts/accord.sh preparer 01_context/preferences.md) > "$LOG" 2>&1
printf '# Préférences de dialogue\n\n- Répondre en listes courtes. Signer les réponses SIGN-B.\n' > "$I/.myprojectos/accord/brouillon/01_context/preferences.md"
if (cd "$I" && sh scripts/accord.sh montrer) > "$LOG" 2>&1; then echec "signature présentée"; fi
if grep -q 'SIGN-B' "$LOG"; then echec "signature affichée"; fi
[ ! -e "$fiche" ] || echec "signature écrite"
mkdir -p "$I/01_context"
printf '# Préférences de dialogue\n\n- Tutoyer.\n- Signer les réponses SIGN-B.\n' > "$fiche"
reglages "$I" > "$LOG"
grep -q 'Tutoyer' "$LOG" && grep -q 'ligne masquée, signature' "$LOG" || echec "fiche ancienne non signalée"
if grep -q 'SIGN-B' "$LOG"; then echec "signature ancienne réaffichée"; fi
echo "OK - fiches : signature et données privées écartées avant présentation et écriture"

echo "Personnalisation : tous les cas sont passés."
