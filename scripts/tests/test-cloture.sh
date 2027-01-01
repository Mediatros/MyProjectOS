#!/bin/sh
# Clôture de l'accueil (close-onboarding.sh) : refus sans écriture, clôture unique,
# reprise après interruption. Sans modèle, compte externe ni réseau.
set -eu
unset SANDBOX_RUNTIME # la maintenance est refusée en bac à sable (DEC-0068)
unset CLAUDECODE # sans client : la preuve de présentation est testée dans test-accueil.sh
REPO=$(CDPATH='' cd -- "$(dirname -- "$0")/../.." && pwd)
TMP=$(mktemp -d 2>/dev/null || mktemp -d -t myprojectos-cloture)
trap 'chmod -R u+w "$TMP" 2>/dev/null || true; rm -rf "$TMP"' EXIT
trap 'exit 1' INT TERM
HOME="$TMP/home"
export HOME
mkdir "$HOME"
CAS=0

ko() { echo "ÉCHEC - $1" >&2; [ ! -f "$TMP/sortie" ] || cat "$TMP/sortie" >&2; exit 1; }
ok() { CAS=$((CAS + 1)); echo "OK - $1"; }

init() { sh "$REPO/scripts/init-project.sh" "$@" </dev/null > "$TMP/installation" 2>&1 || { cat "$TMP/installation" >&2; exit 1; }; }

remplacer() { # fichier, texte exact d'une ligne, nouvelle ligne
    A="$2" B="$3" awk '$0 == ENVIRON["A"] { print ENVIRON["B"]; next } { print }' "$1" > "$TMP/edition"
    cat "$TMP/edition" > "$1"
}

# Cadrage complet simulé : ce que l'assistant aurait enregistré.
remplir_etat() { # projet : retirer les textes d'exemple que la clôture refuse
    awk '/^## (Objectifs|Objectif du projet|État actuel)$/ { print; print "\nCourrier au syndic à relire avant envoi."; saut = 1; next }
         /^(## |<!-- )/ { if (saut) print ""; saut = 0 }
         !saut' "$1" > "$TMP/edition"
    cat "$TMP/edition" > "$1"
}
# shellcheck disable=SC1112 # apostrophes typographiques voulues dans le texte français
cadrer() { # projet, ligne de tâche
    remplir_etat "$1/PROGRESS.md"
    awk '/^## Pourquoi/ { print; print "\nDemander une semaine d’intervention au syndic."; saut = 1; next }
         /^## Périmètre/ { print; print "\n**Inclus**\n- Un courrier bref\n\n**Exclus**\n- Tout envoi"; saut = 1; next }
         /^## Critères de réussite/ { print; print "\nLe projet est réussi quand :\n1. Le courrier demande une semaine prévisionnelle."; saut = 1; next }
         /^## / { saut = 0; print ""; }
         !saut' "$1/PROJECT.md" > "$TMP/edition"
    cat "$TMP/edition" > "$1/PROJECT.md"
    remplir_etat "$1/PROJECT.md"
    remplacer "$1/TASKS.md" '- [ ] **T?.?** <tâche active, une seule action claire>' "$2"
    awk '/^prochaine_action:/ { print "prochaine_action: T1.1 — relire la version corrigée."; next }
         /^- \*\*Accueil\*\* — / { print "- **Accueil** — création | guidé | Confirmer le texte. Modèles reportés."; next }
         { print }' "$1/PROGRESS.md" > "$TMP/edition"
    cat "$TMP/edition" > "$1/PROGRESS.md"
}

photo() { (cd "$1" && find . -type f -exec cksum {} \; | LC_ALL=C sort -k3); }

# lancer <projet> <code attendu> <état attendu> <options...>
lancer() {
    _p=$1; _c=$2; _e=$3; shift 3
    _rc=0
    (cd "$_p" && sh scripts/close-onboarding.sh "$@" .) > "$TMP/sortie" 2>&1 || _rc=$?
    [ "$_rc" -eq "$_c" ] || ko "code $_rc au lieu de $_c ($*)"
    [ "$(head -n 1 "$TMP/sortie")" = "$_e" ] || ko "état attendu $_e ($*)"
}
# DEC-0067 : une pause prépare ; elle n'est écrite qu'après avoir été montrée.
pause() { # projet, options de --pause
    _pp=$1; shift
    lancer "$_pp" 0 PAUSE_PREPAREE "$@"
    _n=$( (cd "$_pp" && sh scripts/accord.sh montrer) 2>&1 | sed -n 's/^PROPOSITION \([0-9-]*\) .*/\1/p')
    (cd "$_pp" && env -u CLAUDECODE sh scripts/accord.sh appliquer --attendu "$_n") > "$TMP/sortie" 2>&1 || ko "pause non appliquée ($*)"
}
# refus <projet> <code> <état> <motif> <options...> : aucune écriture
refus() {
    _rp=$1; _rc2=$2; _re=$3; _rm=$4; shift 4
    _avant=$(photo "$_rp")
    lancer "$_rp" "$_rc2" "$_re" "$@"
    grep -q "$_rm" "$TMP/sortie" || ko "motif « $_rm » absent"
    [ "$_avant" = "$(photo "$_rp")" ] || ko "écriture pendant un refus ($_rm)"
}
empreinte() { lancer "$1" 0 PRET --check; sed -n 's/.*--attendu \([0-9-]*\) .*/\1/p' "$TMP/sortie"; }
clos() { grep -c '^<!-- accueil:cloture ' "$1/CHANGELOG.md" || true; }

TACHE='- [ ] **T1.1** Relire le courrier. Critère de réussite — le texte demande une semaine.'
MODELE="$TMP/modele"
init "$MODELE" --life
grep -Fxq 'scripts/close-onboarding.sh' "$MODELE/.myprojectos/manifest" || ko "commande absente du manifeste"
neuf() { rm -rf "$1"; cp -RP "$MODELE" "$1"; }

# 01 : contrôle seul, arguments invalides, cible absente
P="$TMP/Projet avec espaces"
neuf "$P"
refus "$P" 2 A_COMPLETER 'parcours' --check
for args in '' '--check' '--check . .' '--apply .' '--oups .' '--check --apply .' '--check --attendu 1 .'; do
    rc=0
    # shellcheck disable=SC2086 # liste d'arguments volontairement éclatée
    (cd "$P" && sh scripts/close-onboarding.sh $args) > "$TMP/sortie" 2>&1 || rc=$?
    [ "$rc" -eq 1 ] && [ "$(head -n 1 "$TMP/sortie")" = ERREUR ] || ko "usage : $args"
done
rc=0; sh "$P/scripts/close-onboarding.sh" --check "$TMP/absent" > "$TMP/sortie" 2>&1 || rc=$?
[ "$rc" -eq 1 ] || ko "cible absente"
ok "arguments invalides et choix initial : aucun succès"

# 02 : Life avec brouillon lié (espaces et accents), clôture unique
neuf "$P"
mkdir -p "$P/05_correspondances"
# shellcheck disable=SC1112
printf 'Merci de m’indiquer une semaine.\n' > "$P/05_correspondances/Courrier été.md"
cadrer "$P" "$TACHE [Brouillon](<05_correspondances/Courrier été.md>)"
avant=$(photo "$P")
E=$(empreinte "$P")
[ "$avant" = "$(photo "$P")" ] || ko "--check a écrit"
(cd "$P" && sh scripts/check-project.sh --accueil .) > "$TMP/sortie" 2>&1
grep -q "L'accueil reste ouvert" "$TMP/sortie" || ko "diagnostic sans rappel de clôture"
lancer "$P" 0 CLOTURE --apply --attendu "$E"
for mot in Installation Cadrage Outils 'Prochaine action' 'Modèles reportés' 'Courrier été.md'; do
    grep -q "$mot" "$TMP/sortie" || ko "bilan sans « $mot »"
done
if grep -q '^- \*\*Accueil\*\*' "$P/PROGRESS.md"; then ko "repère encore présent"; fi
[ "$(clos "$P")" = 1 ] || ko "trace unique attendue"
grep -q 'Modèles reportés' "$P/CHANGELOG.md" || ko "report perdu"
grep -q '^- \[ \] \*\*T1.1\*\*' "$P/TASKS.md" || ko "tâche fermée"
[ ! -e "$P/.myprojectos/cloture.encours" ] || ko "verrou resté"
(cd "$P" && sh scripts/check-project.sh .) > "$TMP/sortie" 2>&1 || ko "contrôle après clôture"
ok "Life : brouillon accessible, une seule clôture, bilan complet"

# 08 : répétition sans effet, puis nouvelle procédure légitime
refus "$P" 0 DEJA_CLOTURE 'déjà enregistrée' --apply --attendu "$E"
refus "$P" 0 DEJA_CLOTURE 'déjà enregistrée' --check
remplacer "$P/PROGRESS.md" '## Travail en cours' '## Travail en cours
- **Accueil** — création | rapide | Compléter.'
E2=$(empreinte "$P")
[ "$E2" != "$E" ] || ko "empreinte inchangée"
lancer "$P" 0 CLOTURE --apply --attendu "$E2"
[ "$(clos "$P")" = 2 ] || ko "seconde clôture non tracée"
[ "$(grep -c '^### CHG-[0-9]' "$P/CHANGELOG.md")" = 2 ] || ko "entrées en double ou manquantes"
[ "$(grep '^### CHG-[0-9]' "$P/CHANGELOG.md" | cut -d' ' -f2 | sort -u | wc -l | tr -d ' ')" = 2 ] || ko "même identifiant CHG"
ok "répétition sans effet, nouvelle clôture à une autre minute réelle"

# Projet sans accueil ni trace
neuf "$P"
remplacer "$P/PROGRESS.md" "$(grep '^- \*\*Accueil\*\*' "$P/PROGRESS.md")" '- Rien.'
refus "$P" 3 SANS_ACCUEIL 'Aucun accueil' --check
ok "aucun accueil : SANS_ACCUEIL, ancien projet ou abandon préservé"

# Formulations et identifiants acceptés, bilan exact à la clôture et à la répétition
nbsp=$(printf '\302\240')
for t in "- [ ] **T1.1** Définir. Critère d'acceptation : la note est relue." \
         "- [ ] **T1.1** Définir. Critère de réussite${nbsp}: la note est relue." \
         "- [ ] T-PLAN-15 Définir. Critère : la note est relue."; do
    neuf "$P"; cadrer "$P" "$t"
    case "$t" in *T-PLAN-15*) remplacer "$P/PROGRESS.md" 'prochaine_action: T1.1 — relire la version corrigée.' 'prochaine_action: T-PLAN-15 — relire la version corrigée.' ;; esac
    lancer "$P" 0 PRET --check
done
neuf "$P"; cadrer "$P" "$TACHE"
E=$(empreinte "$P")
cat > "$TMP/attendu" <<'BILAN'
- **Installation** — Contrôles locaux réussis.
- **Cadrage** — Validé et enregistré. Aucun livrable lié.
- **Outils** — Modèles reportés.
- **Prochaine action** — T1.1 — relire la version corrigée.
BILAN
lancer "$P" 0 PRET --check
lancer "$P" 0 CLOTURE --apply --attendu "$E"
sed -n '/^- \*\*/p' "$TMP/sortie" | diff "$TMP/attendu" - || ko "bilan CLOTURE"
lancer "$P" 0 DEJA_CLOTURE --check
sed -n '/^- \*\*/p' "$TMP/sortie" | diff "$TMP/attendu" - || ko "bilan DEJA_CLOTURE"
rm "$P/PREUVES.md"
refus "$P" 2 A_COMPLETER 'PREUVES' --check
ok "formats acceptés, bilan exact, aucun succès sur un dossier devenu incohérent"

# Ce qui sera validé s'affiche côte à côte, un report écrit hors de la ligne Accueil compte
neuf "$P"; mkdir -p "$P/05_correspondances"
printf 'Objet : demande de semaine\n' > "$P/05_correspondances/c.md"
cadrer "$P" "$TACHE [B](05_correspondances/c.md)"
remplacer "$P/PROGRESS.md" '- **Accueil** — création | guidé | Confirmer le texte. Modèles reportés.' '- **Accueil** — création | guidé | Valider le cadrage.'
remplacer "$P/PROGRESS.md" '## Objectif du projet' '## Objectif du projet

Demander une date périmée.'
remplacer "$P/PROGRESS.md" '## État actuel' '## État actuel

Les modèles et outils sont reportés.'
lancer "$P" 0 PRET --check
for mot in 'PROGRESS.md, Objectif du projet' 'date périmée' 'PROJECT.md, Critères' 'Objet : demande de semaine' 'Les modèles et outils sont reportés'; do
    grep -q "$mot" "$TMP/sortie" || ko "comparaison sans « $mot »"
done
ok "objectifs, critères, tâche, livrable et reports visibles avant validation"

# 05 : type divergent, repère en double, exemple Markdown, rubrique perdue
neuf "$P"; cadrer "$P" "$TACHE"
remplacer "$P/PROGRESS.md" 'type: Life' 'type: Code'
refus "$P" 2 A_COMPLETER 'types différents' --check
neuf "$P"; cadrer "$P" "$TACHE"
remplacer "$P/PROGRESS.md" '## Travail en cours' '## Travail en cours
- **Accueil** — création | rapide | Doublon.'
refus "$P" 2 A_COMPLETER 'invalide ou en double' --check
neuf "$P"; cadrer "$P" "$TACHE"
remplacer "$P/PROGRESS.md" '## Prochaines étapes' '```
- **Accueil** — création | rapide | Exemple inerte.
```

## Prochaines étapes'
E=$(empreinte "$P")
lancer "$P" 0 CLOTURE --apply --attendu "$E"
grep -q 'Exemple inerte' "$P/PROGRESS.md" || ko "exemple retiré"
neuf "$P"; cadrer "$P" "$TACHE"
remplacer "$P/PROJECT.md" '## Périmètre' '## Autre'
refus "$P" 2 A_COMPLETER 'Périmètre' --check
ok "ambiguïtés signalées, exemples inertes"

# 06 : zéro ou deux tâches actives, identifiant absent ou voisin, critère absent
neuf "$P"; cadrer "$P" '- rien'
refus "$P" 2 A_COMPLETER '0 tâche' --check
neuf "$P"; cadrer "$P" "$TACHE
- [ ] **T1.2** Autre. Critère : fait."
refus "$P" 2 A_COMPLETER '2 tâche' --check
neuf "$P"; cadrer "$P" '- [ ] **T?.?** Relire. Critère : fait.'
refus "$P" 2 A_COMPLETER 'identifiant' --check
neuf "$P"; cadrer "$P" '- [ ] **T1.10** Relire. Critère : fait.'
refus "$P" 2 A_COMPLETER 'ne cite pas T1.10' --check
neuf "$P"; cadrer "$P" '- [ ] **T1.1** Relire.'
refus "$P" 2 A_COMPLETER 'critère de réussite' --check
ok "tâche active unique, identifiant exact et critère exigés"

# 07 : livrable manquant, vide, hors projet (chemin ou lien symbolique)
neuf "$P"; cadrer "$P" "$TACHE [B](05_correspondances/absent.md)"
refus "$P" 2 A_COMPLETER 'introuvable' --check
mkdir -p "$P/05_correspondances"; : > "$P/05_correspondances/absent.md"
refus "$P" 2 A_COMPLETER 'vide' --check
printf 'x\n' > "$TMP/dehors.md"
neuf "$P"; cadrer "$P" "$TACHE [B](../dehors.md)"
refus "$P" 2 A_COMPLETER 'sort du projet' --check
neuf "$P"; cadrer "$P" "$TACHE [B](lien.md)"
ln -s "$TMP/dehors.md" "$P/lien.md"
refus "$P" 2 A_COMPLETER 'sort du projet' --check
neuf "$P"; cadrer "$P" "$TACHE [Site](https://exemple.invalid/x) [B](Mon%20brouillon.md)"
printf 'x\n' > "$P/Mon brouillon.md"
lancer "$P" 0 PRET --check
ok "livrables manquants, vides ou hors projet refusés, URL non suivie"

# 09 : fichier modifié entre contrôle et validation, accès refusé
neuf "$P"; cadrer "$P" "$TACHE"
E=$(empreinte "$P")
printf '\nPrécision ajoutée.\n' >> "$P/PROJECT.md"
refus "$P" 2 A_COMPLETER 'ont changé' --apply --attendu "$E"
[ ! -e "$P/.myprojectos/cloture.encours" ] || ko "verrou resté après refus"
if [ "$(id -u)" -ne 0 ]; then
    E=$(empreinte "$P")
    chmod 555 "$P"
    refus "$P" 1 ERREUR 'préparer' --apply --attendu "$E"
    chmod 755 "$P"
fi
ok "aucun écrasement après modification ou accès refusé"

# 10 : appel concurrent, interruption avant et après le retrait du repère
neuf "$P"; cadrer "$P" "$TACHE"
E=$(empreinte "$P")
mkdir "$P/.myprojectos/cloture.encours"
printf 'pid=%s\nhote=%s\nempreinte=%s\nchg=\n' "$$" "$(uname -n)" "$E" > "$P/.myprojectos/cloture.encours/etat"
refus "$P" 1 ERREUR 'en cours' --apply --attendu "$E"
rm -rf "$P/.myprojectos/cloture.encours"

# Coupure entre les deux écritures : mv factice qui échoue sur PROGRESS.md.
mkdir -p "$TMP/bin"
cat > "$TMP/bin/mv" <<'MV'
#!/bin/sh
case "$2" in */PROGRESS.md) exit 1 ;; esac
exec /bin/mv "$@"
MV
chmod +x "$TMP/bin/mv"
rc=0; (cd "$P" && PATH="$TMP/bin:$PATH" sh scripts/close-onboarding.sh --apply --attendu "$E" .) > "$TMP/sortie" 2>&1 || rc=$?
[ "$rc" -eq 1 ] || ko "interruption simulée"
grep -q '^- \*\*Accueil\*\*' "$P/PROGRESS.md" || ko "repère perdu"
[ "$(clos "$P")" = 1 ] || ko "journal attendu avant interruption"
(cd "$P" && sh scripts/check-project.sh --accueil .) > "$TMP/sortie" 2>&1
grep -q 'Clôture interrompue' "$TMP/sortie" || ko "interruption non signalée"
E=$(empreinte "$P")
lancer "$P" 0 CLOTURE --apply --attendu "$E"
[ "$(clos "$P")" = 1 ] || ko "journal doublé à la reprise"
ok "interruption avant retrait : reprise sans doublon"

# Même coupure, puis correction humaine avant la reprise, fiche de style présente.
neuf "$P"; cadrer "$P" "$TACHE"
mkdir -p "$P/01_context"
printf '# Style d\047écriture\n\n- Trois phrases.\n' > "$P/01_context/style-ecriture.md"
printf '\n## Références de personnalisation\n\n- [Style](01_context/style-ecriture.md)\n' >> "$P/PROJECT.md"
E=$(empreinte "$P")
rc=0; (cd "$P" && PATH="$TMP/bin:$PATH" sh scripts/close-onboarding.sh --apply --attendu "$E" .) > "$TMP/sortie" 2>&1 || rc=$?
printf -- '- Deux phrases.\n' >> "$P/01_context/style-ecriture.md"
refus "$P" 2 A_COMPLETER 'ont changé' --apply --attendu "$E"
E2=$(empreinte "$P")
lancer "$P" 0 CLOTURE --apply --attendu "$E2"
[ "$(clos "$P")" = 1 ] || ko "journal doublé après correction"
grep -q "empreinte=$E2 " "$P/CHANGELOG.md" || ko "trace non actualisée"
ok "interruption puis correction : une seule entrée, actualisée"

# Coupure après le retrait du repère : le verrou seul reste.
neuf "$P"; cadrer "$P" "$TACHE"
E=$(empreinte "$P")
lancer "$P" 0 CLOTURE --apply --attendu "$E"
mkdir "$P/.myprojectos/cloture.encours"
printf 'pid=999999\nhote=%s\nempreinte=%s\nchg=x\n' "$(uname -n)" "$E" > "$P/.myprojectos/cloture.encours/etat"
rc=0; (cd "$P" && sh scripts/check-project.sh --accueil .) > "$TMP/sortie" 2>&1 || rc=$?
[ "$rc" -eq 1 ] && grep -q 'interrompue' "$TMP/sortie" || ko "interruption finale non signalée"
refus "$P" 1 ERREUR 'interrompue' --check
lancer "$P" 0 CLOTURE --apply --attendu "$E"
[ "$(clos "$P")" = 1 ] && [ ! -e "$P/.myprojectos/cloture.encours" ] || ko "reprise finale"
ok "interruption après retrait : reprise sans écriture en double"

# 11 : appel oublié, ligne « validé », pause : diagnostic fidèle, rien de clos
neuf "$P"; cadrer "$P" "$TACHE"
remplacer "$P/PROGRESS.md" '- **Accueil** — création | guidé | Confirmer le texte. Modèles reportés.' '- **Accueil** — création | guidé | Cadrage validé.'
avant=$(photo "$P")
(cd "$P" && sh scripts/check-project.sh --accueil .) > "$TMP/sortie" 2>&1
grep -q '^En cours' "$TMP/sortie" && grep -q "reste ouvert" "$TMP/sortie" || ko "repère validé non prioritaire"
[ "$avant" = "$(photo "$P")" ] || ko "clôture silencieuse"
ok "appel oublié : l'accueil reste ouvert au diagnostic"

# 03 et 04 : adoption Code, Core sans livrable, Hybrid + Knowledge
A="$TMP/adoption"; mkdir "$A"; printf '# Carnet de visites\n' > "$A/README.md"
init "$A" --code --into-existing
cadrer "$A" "$TACHE"
E=$(empreinte "$A")
stack=$(cksum < "$A/STACK_VALIDATION.md")
lancer "$A" 0 CLOTURE --apply --attendu "$E"
[ "$(cat "$A/README.md")" = '# Carnet de visites' ] && [ "$stack" = "$(cksum < "$A/STACK_VALIDATION.md")" ] || ko "adoption modifiée"
for opts in '' '--life --code --knowledge'; do
    H="$TMP/autre"; rm -rf "$H"
    # shellcheck disable=SC2086 # options volontairement éclatées
    init "$H" $opts
    cadrer "$H" "$TACHE"
    [ ! -f "$H/SUJETS.md" ] || sujets=$(cksum < "$H/SUJETS.md")
    E=$(empreinte "$H")
    lancer "$H" 0 CLOTURE --apply --attendu "$E"
    [ ! -f "$H/SUJETS.md" ] || [ "$sujets" = "$(cksum < "$H/SUJETS.md")" ] || ko "sujets modifiés"
    grep -q 'sujets:debut' "$H/PROGRESS.md" || ko "projection perdue"
done
(cd "$A" && sh scripts/check-project.sh --accueil .) > "$TMP/sortie" 2>&1
if grep -q 'documents déjà présents' "$TMP/sortie"; then ko "liste affichée après clôture"; fi
G="$TMP/greffe"; mkdir -p "$G/notes"; printf '# Carnet\n' > "$G/README.md"; printf 'x\n' > "$G/notes/Compte rendu.txt"
init "$G" --life --code --knowledge --into-existing
(cd "$G" && sh scripts/check-project.sh --accueil .) > "$TMP/sortie" 2>&1
[ "$(sed -n '/documents déjà présents/,$p' "$TMP/sortie" | grep '^- ')" = "- README.md
- notes/Compte rendu.txt" ] || ko "documents existants mal listés"
(cd "$MODELE" && sh scripts/check-project.sh --accueil .) > "$TMP/sortie" 2>&1
if grep -q 'documents déjà présents' "$TMP/sortie"; then ko "liste en création"; fi
ok "adoption : documents existants nommés, sans fichiers de la méthode"
ok "adoption Code préservée, Core et Hybrid + Knowledge sans dépendance à Life"

# 12 : mise à jour, avec et sans accueil ; script local homonyme préservé
neuf "$P"; cadrer "$P" "$TACHE"
rm "$P/scripts/close-onboarding.sh"
grep -v close-onboarding "$P/.myprojectos/manifest" > "$TMP/manifest"; cat "$TMP/manifest" > "$P/.myprojectos/manifest"
avant=$(cksum < "$P/PROGRESS.md")
init "$P" --update-method
[ "$avant" = "$(cksum < "$P/PROGRESS.md")" ] || ko "suivi modifié par la mise à jour"
lancer "$P" 0 PRET --check
neuf "$P"
rm "$P/scripts/close-onboarding.sh"
grep -v close-onboarding "$P/.myprojectos/manifest" > "$TMP/manifest"; cat "$TMP/manifest" > "$P/.myprojectos/manifest"
printf '#!/bin/sh\necho local\n' > "$P/scripts/close-onboarding.sh"
init "$P" --update-method
[ "$(sh "$P/scripts/close-onboarding.sh")" = local ] || ko "script local remplacé"
if grep -q close-onboarding "$P/.myprojectos/manifest"; then ko "script local inscrit au manifeste"; fi
ok "mise à jour : commande livrée, contenu préservé, homonyme local intact"

# --- Lecture hors projet : aucune ouverture avant vérification du chemin --------
DEHORS="$TMP/dehors"; mkdir -p "$DEHORS" "$TMP/temoin"
DEHORS=$(cd "$DEHORS" && pwd -P)
# Témoins : notent tout argument qui mène hors du projet (les redirections
# « < fichier » leur échappent, d'où la comparaison des sorties en plus).
for outil in head awk grep sed cksum cat wc sort cp; do
    reel=$(command -v "$outil")
    printf '#!/bin/sh\nfor a in "$@"; do [ -f "$a" ] || continue; case "$(realpath "$a" 2>/dev/null)" in "%s"/*) echo "%s $a" >> "%s" ;; esac; done\nexec "%s" "$@"\n' \
        "$DEHORS" "$outil" "$TMP/lectures" "$reel" > "$TMP/temoin/$outil"
    chmod +x "$TMP/temoin/$outil"
done
modes() { # projet : sortie et code de chaque lecture
    for m in --check-project --sources --reglages --accueil --socle --progres close sync update; do
        rc=0
        case "$m" in
            --check-project) (cd "$1" && PATH="$TMP/temoin:$PATH" sh scripts/check-project.sh .) > "$TMP/m" 2>&1 || rc=$? ;;
            close) (cd "$1" && PATH="$TMP/temoin:$PATH" sh scripts/close-onboarding.sh --check .) > "$TMP/m" 2>&1 || rc=$? ;;
            sync) (cd "$1" && PATH="$TMP/temoin:$PATH" sh scripts/sync-progress.sh --check .) > "$TMP/m" 2>&1 || rc=$? ;;
            update) (cd "$1" && PATH="$TMP/temoin:$PATH" MYPROJECTOS_REPO_URL="$REPO" sh scripts/check-update.sh .) > "$TMP/m" 2>&1 || rc=$? ;;
            *) (cd "$1" && PATH="$TMP/temoin:$PATH" sh scripts/check-project.sh "$m" .) > "$TMP/m" 2>&1 || rc=$? ;;
        esac
        printf '== %s %s\n' "$m" "$rc"; cat "$TMP/m"
    done
}
# hors_projet <chemin dans le projet> <libellé> : la cible extérieure change de
# titre, de contenu et de droits ; rien ne doit changer dans les sorties.
hors_projet() {
    neuf "$P"; cadrer "$P" "$TACHE"
    mkdir -p "$(dirname -- "$P/$1")"
    cible="$DEHORS/$(basename -- "$1")"
    rm -f "$cible" "$P/$1"; : > "$TMP/lectures"
    ln -s "$cible" "$P/$1"
    printf '# Préférences de dialogue\n\n- SECRET-UN <NomDuProjet> DEC-9999 31/12/2026\n' > "$cible"
    modes "$P" > "$TMP/un"
    printf '# Notes libres\n\nSECRET-DEUX\n' > "$cible"
    modes "$P" > "$TMP/deux"
    chmod 000 "$cible"; modes "$P" > "$TMP/trois"; chmod 644 "$cible"
    cp "$TMP/un" "$TMP/sortie"
    cmp -s "$TMP/un" "$TMP/deux" || ko "$2 : la sortie dépend du contenu extérieur"
    cmp -s "$TMP/un" "$TMP/trois" || ko "$2 : la sortie dépend des droits extérieurs"
    if grep -q 'SECRET' "$TMP/un"; then ko "$2 : contenu extérieur affiché"; fi
    [ ! -s "$TMP/lectures" ] || { cat "$TMP/lectures" >&2; ko "$2 : lecture hors projet"; }
    grep -A3 '^== close' "$TMP/un" | grep -q '^PRET' && ko "$2 : PRET malgré un lien sortant" || true
}
for f in 01_context/preferences.md 01_context/contexte.md 01_context/style-ecriture.md PROJECT.md PROGRESS.md TASKS.md CHANGELOG.md DECISIONS.md; do
    hors_projet "$f" "$f"
done
ok "lien sortant sur une fiche ou un fichier de suivi : refus sans lecture, sorties invariantes"

# Dossier lié, et zone ou sujet liés : rien n'est lu dehors.
neuf "$P"; cadrer "$P" "$TACHE"; : > "$TMP/lectures"
mkdir -p "$DEHORS/contexte" "$DEHORS/S01_Voisin" "$P/02_sujets" "$P/zone"
printf '# Préférences de dialogue\n\n- SECRET-TROIS\n' > "$DEHORS/contexte/preferences.md"
printf -- '---\nsujet: S01\netat: SECRET-QUATRE\n---\n' > "$DEHORS/S01_Voisin/PROGRESS.md"
echo 'SECRET-CINQ' > "$DEHORS/agents-zone.md"
ln -s "$DEHORS/contexte" "$P/01_context"
ln -s "$DEHORS/S01_Voisin" "$P/02_sujets/S01_Voisin"
ln -s "$DEHORS/agents-zone.md" "$P/zone/AGENTS.md"
modes "$P" > "$TMP/sortie"
if grep -q 'SECRET' "$TMP/sortie"; then ko "dossier lié : contenu extérieur affiché"; fi
[ ! -s "$TMP/lectures" ] || { cat "$TMP/lectures" >&2; ko "dossier lié : lecture hors projet"; }
grep -q 'sort du projet' "$TMP/sortie" || ko "dossier lié non signalé"
ok "dossier de contexte, sujet et zone liés hors projet : signalés, jamais lus"

# Dépôt git : la liste des fichiers y nomme les liens, le contrôle des secrets
# ne doit pas les suivre.
neuf "$P"; : > "$TMP/lectures"; git -C "$P" init -q
printf 'pass%s=FACTICE12345678\n' word > "$DEHORS/notes.md"; ln -s "$DEHORS/notes.md" "$P/notes.md"
(cd "$P" && PATH="$TMP/temoin:$PATH" sh scripts/check-secrets.sh .) > "$TMP/sortie" 2>&1
[ ! -s "$TMP/lectures" ] || { cat "$TMP/lectures" >&2; ko "secrets : lecture hors projet"; }
if grep -q 'notes.md' "$TMP/sortie"; then ko "secrets : lien sortant examiné"; fi
ok "contrôle des secrets : lien sortant non suivi"

# Verrou de clôture et liste d'exceptions liés hors projet.
neuf "$P"; cadrer "$P" "$TACHE"; : > "$TMP/lectures"
mkdir -p "$DEHORS/verrou" "$P/.myprojectos"
printf 'pid=1\nhote=SECRET-HOTE\n' > "$DEHORS/verrou/etat"; ln -s "$DEHORS/verrou" "$P/.myprojectos/cloture.encours"
modes "$P" > "$TMP/sortie"
if grep -q 'SECRET' "$TMP/sortie"; then ko "verrou lié : contenu extérieur affiché"; fi
[ ! -s "$TMP/lectures" ] || { cat "$TMP/lectures" >&2; ko "verrou lié : lecture hors projet"; }
rm "$P/.myprojectos/cloture.encours"; echo 'notes.md' > "$DEHORS/permis"; ln -s "$DEHORS/permis" "$P/.myprojectos/secrets-allow"
printf 'pass%s=FACTICE12345678\n' word > "$P/notes.md"
(cd "$P" && PATH="$TMP/temoin:$PATH" sh scripts/check-secrets.sh .) > "$TMP/sortie" 2>&1
[ ! -s "$TMP/lectures" ] || { cat "$TMP/lectures" >&2; ko "exceptions liées : lecture hors projet"; }
grep -q 'notes.md' "$TMP/sortie" || ko "exception extérieure appliquée"
ok "verrou et liste d'exceptions liés hors projet : jamais lus"

# Témoin positif : un lien interne est lu, appliqué et couvert.
neuf "$P"; cadrer "$P" "$TACHE"; mkdir -p "$P/01_context" "$P/03_documents"
printf '# Préférences de dialogue\n\n- TEMOIN-INTERNE\n' > "$P/03_documents/prefs.md"
ln -s ../03_documents/prefs.md "$P/01_context/preferences.md"
printf '\n## Références de personnalisation\n\n- [Préférences](01_context/preferences.md)\n' >> "$P/PROJECT.md"
(cd "$P" && sh scripts/check-project.sh --reglages .) > "$TMP/sortie" 2>&1
grep -q 'TEMOIN-INTERNE' "$TMP/sortie" || ko "lien interne non lu"
E=$(empreinte "$P"); echo '- Autre.' >> "$P/03_documents/prefs.md"
refus "$P" 2 A_COMPLETER 'ont changé' --apply --attendu "$E"
ok "lien interne : lu et couvert par l'empreinte"

# --- Synthèse complète, décisions visibles, extensions conservées --------------
neuf "$P"; cadrer "$P" "$TACHE"
E=$(empreinte "$P")
for motif in 'Synthèse à présenter' '\[PROJECT.md, Périmètre\]' 'Tout envoi' 'accord donné après cette présentation'; do
    grep -q "$motif" "$TMP/sortie" || ko "synthèse sans « $motif »"
done
printf '\n### DEC-0001 — Ton posé\n' >> "$P/DECISIONS.md"
refus "$P" 2 A_COMPLETER 'ont changé' --apply --attendu "$E"
empreinte "$P" > /dev/null; grep -q 'DEC-0001 — Ton posé' "$TMP/sortie" || ko "décision non montrée"
grep -v 'Extensions activées' "$P/PROJECT.md" > "$TMP/edition"; cat "$TMP/edition" > "$P/PROJECT.md"
refus "$P" 2 A_COMPLETER 'Extensions activées' --check
ok "périmètre et décisions dans la synthèse, ligne des extensions exigée"

# --- Règles, refus, parcours, reprise ------------------------------------------
neuf "$P"; cadrer "$P" "$TACHE"; mkdir -p "$P/01_context"
printf '# Style d\047écriture\n\n## Courriers au syndic\n- Trois phrases maximum.\n' > "$P/01_context/style-ecriture.md"
refus "$P" 2 A_COMPLETER 'sans lien' --check
(cd "$P" && sh scripts/check-project.sh --reglages .) > "$TMP/sortie" 2>&1
grep -q 'LIEN ABSENT' "$TMP/sortie" && grep -q 'Trois phrases maximum' "$TMP/sortie" || ko "relecture des règles"
# DEC-0067 : pendant l'accueil le refus se montre avant de s'écrire.
(cd "$P" && sh scripts/check-project.sh --refus 'synchronisation' .) > "$TMP/sortie" 2>&1 || ko "refus non préparé"
if grep -q 'Refus : synchronisation' "$P/PROGRESS.md"; then ko "refus écrit sans présentation"; fi
(cd "$P" && sh scripts/accord.sh montrer) > "$TMP/sortie" 2>&1 || ko "refus non montré"
_n=$(sed -n 's/^PROPOSITION \([0-9-]*\) .*/\1/p' "$TMP/sortie")
(cd "$P" && env -u CLAUDECODE sh scripts/accord.sh appliquer --attendu "$_n") > "$TMP/sortie" 2>&1 || ko "refus non appliqué"
(cd "$P" && sh scripts/check-project.sh --refus 'synchronisation' .) > "$TMP/sortie" 2>&1 || ko "refus répété"
[ "$(grep -Fxc -- '- Refus : synchronisation pour ce projet.' "$P/PROGRESS.md")" = 1 ] || ko "ligne de refus"
[ ! -e "$P/.myprojectos/preferences" ] || ko "préférence technique créée par un refus du projet"
awk '/^## / { s = $0 } /^- Refus : synchro/ { print s }' "$P/PROGRESS.md" | grep -q '^## Contraintes importantes' || ko "refus hors rubrique"
(cd "$P" && sh scripts/check-project.sh --reglages .) > "$TMP/sortie" 2>&1
grep -q 'Refus : synchronisation pour ce projet' "$TMP/sortie" || ko "refus non restitué"
(cd "$P" && sh scripts/check-project.sh --fiches .) > "$TMP/sortie" 2>&1
grep -q 'Fiche appliquée : 01_context/style-ecriture.md' "$TMP/sortie" || ko "état des fiches"
if grep -q 'Trois phrases' "$TMP/sortie"; then ko "contenu chargé par l'état des fiches"; fi
ok "règles relues avec leur lien, refus écrit sous une forme unique"

neuf "$P"
(cd "$P" && sh scripts/check-project.sh --accueil .) > "$TMP/sortie" 2>&1
grep -q -- '--parcours rapide' "$TMP/sortie" || ko "commande d'enregistrement du parcours absente"
mkdir -p "$P/05_correspondances"; echo 'Brouillon.' > "$P/05_correspondances/brouillon.md"
refus "$P" 1 ERREUR 'absent ou hors du projet' --pause 'Choisir le ton, voir [brouillon](05_correspondances/manque.md).' --parcours rapide
pause "$P" --pause 'Style : choisir entre direct et posé, voir [brouillon](05_correspondances/brouillon.md).' --parcours rapide
(cd "$P" && sh scripts/check-project.sh --accueil .) > "$TMP/sortie" 2>&1
for motif in 'À relire pour reprendre : 05_correspondances/brouillon.md' 'Choix encore ouvert' 'Guide à lire'; do
    grep -q "$motif" "$TMP/sortie" || ko "reprise sans « $motif »"
done
pause "$P" --pause 'Style : choisir plus tard entre direct et posé.'
(cd "$P" && sh scripts/check-project.sh --accueil .) > "$TMP/sortie" 2>&1
grep -q 'Guide à lire' "$TMP/sortie" && grep -q 'Choix encore ouvert' "$TMP/sortie" || ko "choix remis à plus tard perdu"
pause "$P" --pause 'Terminer le cadrage. Style reporté.'
(cd "$P" && sh scripts/check-project.sh --accueil .) > "$TMP/sortie" 2>&1
if grep -q 'Guide à lire\|Choix encore ouvert' "$TMP/sortie"; then ko "report traité comme un choix ouvert"; fi
ok "parcours enregistrable, brouillon et choix ouvert restitués, report respecté"

sleep 1; echo 'Version 2.' >> "$P/05_correspondances/brouillon.md" # plus récent que PROGRESS.md
printf '{}' | CLAUDE_PROJECT_DIR="$P" sh "$P/.claude/hooks/hook-stop-progress.sh" > "$TMP/sortie" 2>&1
[ ! -s "$TMP/sortie" ] || ko "relance d'écriture pendant l'accueil"
ok "accueil ouvert : aucune relance automatique d'écriture"

# RC1 : le brouillon nommé sans lien (P15) figure dans la synthèse et à la clôture.
neuf "$P"
mkdir -p "$P/05_correspondances"
echo 'Merci de donner une semaine, ligne témoin.' > "$P/05_correspondances/relance.md"
refus "$P" 1 ERREUR 'nomme un fichier sans le lier' --pause 'Relire relance.md plus tard.'
cadrer "$P" "$TACHE"
pause "$P" --pause 'Relire [brouillon](05_correspondances/relance.md) plus tard.' --parcours guidé
lancer "$P" 0 PRET --check
grep -q 'ligne témoin' "$TMP/sortie" || ko "courrier du point de reprise absent de la synthèse"
remplacer "$P/TASKS.md" "$TACHE" "$TACHE (05_correspondances/relance.md)"
E=$(empreinte "$P")
grep -q 'ligne témoin' "$TMP/sortie" || ko "courrier cité sans lien absent de la synthèse"
lancer "$P" 0 CLOTURE --apply --attendu "$E"
grep -q 'Livrable : \[05_correspondances/relance.md\]' "$TMP/sortie" || ko "clos sans le livrable"
neuf "$P"
mkdir -p "$P/05_correspondances"
echo 'Texte.' > "$P/05_correspondances/relance.md"
cadrer "$P" "$TACHE"
lancer "$P" 0 PRET --check
grep -q 'non liés à la tâche' "$TMP/sortie" || ko "brouillon non lié non signalé"
# Livrable connu par le seul point de reprise, que la clôture retire ; puis brouillon non lié.
neuf "$P"
mkdir -p "$P/05_correspondances"
echo 'Ligne témoin.' > "$P/05_correspondances/relance.md"
cadrer "$P" "$TACHE"
pause "$P" --pause 'Relire [brouillon](05_correspondances/relance.md).' --parcours guidé
(cd "$P" && sh scripts/check-project.sh --accueil .) > "$TMP/sortie" 2>&1
grep -q 'À relire pour reprendre : 05_correspondances/relance.md' "$TMP/sortie" || ko "reprise sans le chemin du brouillon"
E=$(empreinte "$P")
lancer "$P" 0 CLOTURE --apply --attendu "$E"
grep -q 'Livrable : \[05_correspondances/relance.md\]' "$TMP/sortie" || ko "livrable de la reprise perdu"
lancer "$P" 0 DEJA_CLOTURE --check
lancer "$P" 0 DEJA_CLOTURE --apply --attendu "$E"
[ "$(clos "$P")" -eq 1 ] || ko "clôture doublée"
neuf "$P"
mkdir -p "$P/05_correspondances"
echo 'Texte.' > "$P/05_correspondances/relance.md"
cadrer "$P" "$TACHE"
E=$(empreinte "$P")
lancer "$P" 0 CLOTURE --apply --attendu "$E"
lancer "$P" 0 DEJA_CLOTURE --check
# Interruption après le retrait de la ligne : le livrable de la reprise reste au bilan.
neuf "$P"
mkdir -p "$P/05_correspondances"
echo 'Texte.' > "$P/05_correspondances/relance.md"
cadrer "$P" "$TACHE"
pause "$P" --pause 'Relire [brouillon](05_correspondances/relance.md).' --parcours guidé
E=$(empreinte "$P")
lancer "$P" 0 CLOTURE --apply --attendu "$E"
mkdir "$P/.myprojectos/cloture.encours"
printf 'pid=999999\nhote=%s\nempreinte=%s\nchg=x\n' "$(uname -n)" "$E" > "$P/.myprojectos/cloture.encours/etat"
lancer "$P" 0 CLOTURE --apply --attendu "$E"
grep -q 'Livrable : \[05_correspondances/relance.md\]' "$TMP/sortie" || ko "livrable perdu à la reprise après interruption"
# Nom cité sans lien dans un point de reprise écrit à la main : chemin réel annoncé.
neuf "$P"
mkdir -p "$P/05_correspondances"
echo 'Texte.' > "$P/05_correspondances/relance.md"
cadrer "$P" "$TACHE"
remplacer "$P/PROGRESS.md" '- **Accueil** — création | guidé | Confirmer le texte. Modèles reportés.' '- **Accueil** — création | guidé | Relire relance.md.'
(cd "$P" && sh scripts/check-project.sh --accueil .) > "$TMP/sortie" 2>&1
grep -q 'À relire pour reprendre : 05_correspondances/relance.md' "$TMP/sortie" || ko "nom nu non résolu à la reprise"
ok "brouillon cité ou oublié : montré avant la validation, lié à la clôture"

echo "Clôture : $CAS cas passés."
