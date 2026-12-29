#!/bin/sh
# Clôture de l'accueil (close-onboarding.sh) : refus sans écriture, clôture unique,
# reprise après interruption. Sans modèle, compte externe ni réseau.
set -eu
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
# shellcheck disable=SC1112 # apostrophes typographiques voulues dans le texte français
cadrer() { # projet, ligne de tâche
    awk '/^## Pourquoi/ { print; print "\nDemander une semaine d’intervention au syndic."; saut = 1; next }
         /^## Périmètre/ { print; print "\n**Inclus**\n- Un courrier bref\n\n**Exclus**\n- Tout envoi"; saut = 1; next }
         /^## Critères de réussite/ { print; print "\nLe projet est réussi quand :\n1. Le courrier demande une semaine prévisionnelle."; saut = 1; next }
         /^## / { saut = 0; print ""; }
         !saut' "$1/PROJECT.md" > "$TMP/edition"
    cat "$TMP/edition" > "$1/PROJECT.md"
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

# Même coupure, puis correction humaine avant la reprise.
neuf "$P"; cadrer "$P" "$TACHE"
E=$(empreinte "$P")
rc=0; (cd "$P" && PATH="$TMP/bin:$PATH" sh scripts/close-onboarding.sh --apply --attendu "$E" .) > "$TMP/sortie" 2>&1 || rc=$?
printf '\nCorrection après coupure.\n' >> "$P/PROJECT.md"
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

echo "Clôture : $CAS cas passés."
