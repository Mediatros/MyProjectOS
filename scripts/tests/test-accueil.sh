#!/bin/sh
# Accueil des modes 5 et 6. Tester la livraison et la reprise à partir des
# fichiers seuls, sans modèle, compte externe ou connexion au réseau.
set -eu
REPO=$(CDPATH='' cd -- "$(dirname -- "$0")/../.." && pwd)
TMP=$(mktemp -d 2>/dev/null || mktemp -d -t myprojectos-accueil)
trap 'rm -rf "$TMP"' EXIT
trap 'exit 1' INT TERM
HOME="$TMP/home"
export HOME
mkdir "$HOME"
DOC=98_configuration/skills/my-project-os/accueil.md
P="$TMP/Nouveau dossier"
ETAT="$TMP/etat"
LOG="$TMP/installation"

# Les options personnelles ne font pas partie de la distribution.
test ! -e "$REPO/templates/skills/blue-app"
test ! -e "$REPO/templates/configuration/GOUVERNANCE_BLUE.md"
if grep -i 'blue' "$REPO/templates/skills/my-project-os/"*.md "$REPO/docs/OUTILS.md"; then
    echo "Une ancienne intégration est encore proposée par défaut." >&2
    exit 1
fi

init_project() {
    sh "$REPO/scripts/init-project.sh" "$@" </dev/null > "$LOG" 2>&1 || {
        cat "$LOG" >&2
        exit 1
    }
}

assert_bundle() {
    cmp "$REPO/templates/skills/my-project-os/accueil.md" "$1/$DOC"
    test "$(grep -Fxc "$DOC" "$1/.myprojectos/manifest")" = 1
    for agent in .claude .agents; do
        cmp "$1/$DOC" "$1/$agent/skills/my-project-os/accueil.md"
    done
    grep -q 'accueil.md' "$1/98_configuration/skills/my-project-os/SKILL.md"
    test "$(find "$1/98_configuration/skills" -name SKILL.md | wc -l | tr -d ' ')" = 1
    test ! -e "$1/98_configuration/GOUVERNANCE_BLUE.md"
}

# Chaque lecture est un nouveau processus qui ne reçoit que le dossier du projet.
state() {
    (cd "$1" && sh scripts/check-project.sh --accueil .) > "$ETAT" 2>&1
    grep -Fq "$2" "$ETAT" || { cat "$ETAT" >&2; exit 1; }
}

# Simuler l'édition de la ligne unique par l'assistant, le reste est conservé.
checkpoint() {
    awk -v ligne="$2" '/^- \*\*Accueil\*\* — / {if (ligne != "") print "- **Accueil** — " ligne; next} {print}' \
        "$1/PROGRESS.md" > "$TMP/progres"
    mv "$TMP/progres" "$1/PROGRESS.md"
}

init_project "$P" --life
grep -q 'Aide-moi à démarrer ce projet' "$LOG"
grep -q 'accueil.md' "$P/AGENTS.md"
grep -q '^prochaine_action: Choisir le parcours' "$P/PROGRESS.md"
grep -qx 'prochaine_echeance:' "$P/PROGRESS.md"
assert_bundle "$P"
state "$P" "À choisir — création"
grep -q 'Démarrage rapide' "$ETAT"
grep -q 'Parcours guidé complet' "$ETAT"
echo "OK - accueil à la création, choix et guide hors ligne"

# Deux entrées successives, puis reprise après déplacement du dossier.
checkpoint "$P" 'création | rapide | Confirmer le périmètre.'
state "$P" 'rapide | Confirmer le périmètre.'
printf '\nPublic validé par la personne.\n' >> "$P/PROJECT.md"
printf '\n- [ ] **T1.1** Retrouver la preuve du dépôt.\n' >> "$P/TASKS.md"
checkpoint "$P" 'création | guidé | Confirmer la date du courrier. Modèle reporté.'
mv "$P" "$TMP/Reprise"
P="$TMP/Reprise"
avant=$(cksum "$P/PROJECT.md" "$P/PROGRESS.md" "$P/TASKS.md")
state "$P" 'guidé | Confirmer la date du courrier. Modèle reporté.'
if grep -q 'Démarrage rapide' "$ETAT"; then exit 1; fi
test "$avant" = "$(cksum "$P/PROJECT.md" "$P/PROGRESS.md" "$P/TASKS.md")"
assert_bundle "$P"
echo "OK - passage rapide vers guidé, nouvelle lecture sans écriture ni répétition"

# La greffe doit respecter une personnalisation. La mise à jour doit la sauvegarder.
printf '\nPersonnalisation locale\n' >> "$P/$DOC"
init_project "$P" --into-existing
grep -q 'Personnalisation locale' "$P/$DOC"
if grep -q 'Aide-moi à démarrer' "$LOG"; then exit 1; fi
version=$(cat "$P/VERSION")
init_project "$P" --update-method
grep -q 'Personnalisation locale' "$P/99_archive/methode-avant-v$version/$DOC"
test "$avant" = "$(cksum "$P/PROJECT.md" "$P/PROGRESS.md" "$P/TASKS.md")"
state "$P" 'guidé | Confirmer la date'
assert_bundle "$P"
echo "OK - pause préservée par greffe et mise à jour, guide sauvegardé et rafraîchi"

checkpoint "$P" 'création | rapide | Relire le cadrage.'
state "$P" 'rapide | Relire le cadrage.'
checkpoint "$P" ''
sed '/^## Travail en cours$/a\
```markdown\
- **Accueil** — création | à choisir\
```
' "$P/PROGRESS.md" > "$TMP/exemple"
mv "$TMP/exemple" "$P/PROGRESS.md"
printf '\n## Exemple hors du travail en cours\n- **Accueil** — création | à choisir\n' >> "$P/PROGRESS.md"
state "$P" 'Aucun accueil en cours'
# Simuler une version antérieure à la livraison du compagnon.
mv "$P/$DOC" "$TMP/ancien-guide"
grep -Fvx "$DOC" "$P/.myprojectos/manifest" > "$TMP/manifest"
mv "$TMP/manifest" "$P/.myprojectos/manifest"
init_project "$P" --update-method
assert_bundle "$P"
state "$P" 'Aucun accueil en cours'
init_project "$P" --into-existing
state "$P" 'Aucun accueil en cours'
test "$(grep -c 'T1.1.*Retrouver' "$P/TASKS.md")" = 1
echo "OK - fin du parcours, projet ancien équipé sans relance ni doublon"

# Une clôture retire la ligne, jamais son titre. Les exemples sont inertes.
cp "$P/PROGRESS.md" "$TMP/progres-intact"
sed '/^## Travail en cours$/d' "$TMP/progres-intact" > "$P/PROGRESS.md"
printf '\n~~~markdown\n## Travail en cours\n~~~\n' >> "$P/PROGRESS.md"
if sh "$P/scripts/check-project.sh" --accueil "$P" > "$ETAT" 2>&1; then exit 1; fi
grep -q 'Travail en cours absente' "$ETAT"
sh "$P/scripts/check-project.sh" "$P" > "$ETAT"
grep -q '\[!\].*Travail en cours absente' "$ETAT"
sed '/^## Travail en cours$/p' "$TMP/progres-intact" > "$P/PROGRESS.md"
if sh "$P/scripts/check-project.sh" --accueil "$P" > "$ETAT" 2>&1; then exit 1; fi
grep -q 'Travail en cours.*double' "$ETAT"
sed '/^## Décisions actées$/d; /^## Références utiles$/d; /^## Objectif du projet$/d' "$TMP/progres-intact" > "$P/PROGRESS.md"
state "$P" 'Aucun accueil en cours'
sh "$P/scripts/check-project.sh" "$P" > "$ETAT"
grep -q '\[!\].*Objectif du projet.*Décisions actées.*Références utiles' "$ETAT"
sed '/^## /,$d' "$TMP/progres-intact" > "$P/PROGRESS.md"
printf '## Suivi personnalisé\nEn attente de réponse.\n' >> "$P/PROGRESS.md"
state "$P" 'Aucun accueil en cours'
mv "$TMP/progres-intact" "$P/PROGRESS.md"
echo "OK - rubriques perdues ou dupliquées, exemples et suivi personnalisé"

mkdir -p "$P/05_correspondances"
printf 'Signalement du 8 décembre 2025.\n' > "$P/05_correspondances/brouillon.md"
sh "$P/scripts/check-project.sh" "$P" > "$ETAT"
grep -q 'dates au format YYYY-MM-DD' "$ETAT"
printf '\nSignalement du 8 décembre 2025.\n' >> "$P/CORRESPONDANCES.md"
sh "$P/scripts/check-project.sh" "$P" > "$ETAT"
grep -q '\[!\].*1 date(s) en toutes lettres' "$ETAT"
echo "OK - date naturelle dans le courrier, date ISO exigée au registre"

# La mise à jour ne désinstalle pas une intégration ajoutée par le projet.
mkdir -p "$P/98_configuration/skills/blue-app"
printf 'Option locale\n' > "$P/98_configuration/skills/blue-app/SKILL.md"
printf 'Règles locales\n' > "$P/98_configuration/GOUVERNANCE_BLUE.md"
init_project "$P" --update-method
grep -qx 'Option locale' "$P/98_configuration/skills/blue-app/SKILL.md"
grep -qx 'Règles locales' "$P/98_configuration/GOUVERNANCE_BLUE.md"
echo "OK - intégration retirée du catalogue, contenus privés conservés"

# Une réparation isolée ne doit pas interpréter le projet comme neuf.
D="$TMP/Partiel"
mkdir "$D"
cp "$P/PROJECT.md" "$D/"
if sh "$P/scripts/check-project.sh" --accueil "$D" > "$ETAT" 2>&1; then exit 1; fi
grep -q 'PROGRESS.md manquant' "$ETAT"
init_project "$D" --into-existing
state "$D" 'Aucun accueil en cours'
echo "OK - diagnostic et réparation ciblée sans nouveau parcours"

# Le contrôle de l'atelier doit lire l'empreinte du projet examiné.
printf '0.1.0\n' > "$D/VERSION"
sh "$REPO/scripts/check-project.sh" "$D" > "$ETAT"
grep -q 'mise à jour à moitié appliquée' "$ETAT"
sed 's/^version_methode:.*/version_methode: 0.1.0/' "$D/PROJECT.md" > "$TMP/projet"
mv "$TMP/projet" "$D/PROJECT.md"
sh "$REPO/scripts/check-project.sh" "$D" > "$ETAT"
grep -q 'empreinte cohérente : projet installé en v0.1.0' "$ETAT"
echo "OK - contrôle depuis une autre version de la méthode"

A="$TMP/Adoption"
mkdir "$A"
printf '%s\n' 'Document existant' > "$A/notes.md"
init_project "$A" --into-existing --code --life --knowledge
assert_bundle "$A"
state "$A" 'À choisir — adoption'
grep -qx 'Document existant' "$A/notes.md"
cp "$A/$DOC" "$TMP/intact"
printf 'Guide incomplet\n' > "$A/$DOC"
if sh "$A/scripts/check-project.sh" --accueil "$A" > "$ETAT" 2>&1; then exit 1; fi
grep -q 'choix initial manquant' "$ETAT"
mv "$TMP/intact" "$A/$DOC"
checkpoint "$A" 'adoption | guidé | Vérifier les sources.'
state "$A" 'adoption | guidé | Vérifier les sources.'
echo "OK - adoption Hybrid et Knowledge, contenu conservé"

mv "$A/$DOC" "$TMP/guide"
if sh "$A/scripts/check-project.sh" --accueil "$A" > "$ETAT" 2>&1; then exit 1; fi
grep -q 'accueil.md absent' "$ETAT"
sh "$A/scripts/check-project.sh" "$A" > "$ETAT"
grep -q '\[!\].*accueil.md absent' "$ETAT"
init_project "$A" --into-existing
assert_bundle "$A"
state "$A" 'adoption | guidé'
checkpoint "$A" 'adoption | guidé'
if sh "$A/scripts/check-project.sh" --accueil "$A" > "$ETAT" 2>&1; then exit 1; fi
grep -q 'invalide' "$ETAT"
checkpoint "$A" 'adoption | rapide | Vérifier une date.'
sed '/^- \*\*Accueil\*\* — /p' "$A/PROGRESS.md" > "$TMP/deux"
mv "$TMP/deux" "$A/PROGRESS.md"
if sh "$A/scripts/check-project.sh" --accueil "$A" > "$ETAT" 2>&1; then exit 1; fi
grep -q 'double' "$ETAT"
echo "OK - guide manquant, réparation, ligne ambiguë ou dupliquée"

# Passage réel par le clone temporaire d'install.sh. Dépôt de test local
# comme dans test-progres-par-sujet.sh, sans toucher à l'historique de travail.
R="$TMP/source"
mkdir "$R"
mkdir "$R/scripts"
cp -R "$REPO/templates" "$REPO/VERSION" "$R/"
cp -R "$REPO/scripts/hooks" "$REPO/scripts/"*.sh "$R/scripts/"
# Reprendre l’identité de la révision testée, sans donnée personnelle en dur.
auteur=$(git -C "$REPO" log -1 --format=%an 2>/dev/null || git -C "$REPO" config user.name)
adresse=$(git -C "$REPO" log -1 --format=%ae 2>/dev/null || git -C "$REPO" config user.email)
(
    cd "$R"
    git init -q -b main
    git add -- templates scripts VERSION
    git -c user.name="$auteur" -c user.email="$adresse" commit -qm "test: source temporaire du parcours d’accueil"
)
I="$TMP/Installation autonome"
MYPROJECTOS_REPO_URL="file://$R" sh -s -- "$I" --code < "$REPO/install.sh" > "$LOG"
tail -1 "$LOG" | grep -q 'Aide-moi à démarrer ce projet'
assert_bundle "$I"
state "$I" 'À choisir — création'
checkpoint "$I" 'création | rapide | Valider les principes.'
MYPROJECTOS_REPO_URL="file://$R" sh -s -- "$I" --update-method < "$REPO/install.sh" > "$LOG"
if grep -q 'Aide-moi à démarrer' "$LOG"; then exit 1; fi
state "$I" 'rapide | Valider les principes.'
echo "OK - installation et mise à jour via install.sh sans interaction"
