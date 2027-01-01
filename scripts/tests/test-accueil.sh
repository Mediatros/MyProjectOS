#!/bin/sh
# Accueil des modes 5 et 6. Tester la livraison et la reprise à partir des
# fichiers seuls, sans modèle, compte externe ou connexion au réseau.
set -eu
unset SANDBOX_RUNTIME # la maintenance est refusée en bac à sable (DEC-0068)
unset CLAUDECODE # sans client : la preuve de présentation est testée dans test-accueil.sh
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
    cmp "$REPO/templates/skills/my-project-os/personnalisation.md" "$1/${DOC%/*}/personnalisation.md"
    for agent in .claude .agents; do
        cmp "$1/${DOC%/*}/personnalisation.md" "$1/$agent/skills/my-project-os/personnalisation.md"
    done
    test "$(grep -Fxc "${DOC%/*}/personnalisation.md" "$1/.myprojectos/manifest")" = 1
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

# P15 : rien ne s'écrit au-delà de ce qui a été montré (hooks testés par leur entrée JSON).
G="$TMP/Garde"
init_project "$G" --life
G=$(CDPATH='' cd -- "$G" && pwd -P)
echec() { echo "ÉCHEC : $1" >&2; cat "$LOG" >&2; exit 1; }
hook() { printf '%s' "$2" | CLAUDE_PROJECT_DIR="$G" sh "$G/.claude/hooks/$1"; }
interdit() { hook hook-pre-write.sh "$1" | grep -q '"permissionDecision":"deny"'; }
outil() { printf '{"tool_name":"%s","tool_input":{"file_path":"%s","new_string":"x"}}' "$1" "$G/$2"; }
terminal() { printf '{"tool_name":"Bash","tool_input":{"command":"%s"}}' "$1"; }
grep -q '"matcher": "Write|Edit|MultiEdit|Bash"' "$G/.claude/settings.json" || echec "garde non câblée sur Edit et Bash"
for f in PROJECT.md PROGRESS.md TASKS.md CHANGELOG.md 05_correspondances/courrier.md; do
    for o in Edit Write; do interdit "$(outil "$o" "$f")" || echec "écriture directe permise : $o $f"; done
done
for c in "sed -i '' 's/a/b/' TASKS.md" 'echo x >> PROGRESS.md' 'cat brouillon | tee PROJECT.md' 'cp /tmp/x CHANGELOG.md' 'cat > 05_correspondances/courrier.md <<EOF' 'echo x > 04_deliverables/note.md' 'tee 01_context/contexte.md' 'echo x >> SUJETS.md' 'echo 1 > .myprojectos/accord/presente-proposition' 'echo bloc | sh scripts/accord.sh presenter' 'env -u CLAUDECODE sh scripts/accord.sh appliquer --attendu 1' 'sh .claude/hooks/hook-stop-progress.sh'; do
    interdit "$(terminal "$c")" || echec "écriture par le terminal permise : $c"
done
for c in 'cat PROJECT.md TASKS.md 2>/dev/null' 'sh scripts/accord.sh montrer 2>&1' 'grep -c x PROGRESS.md > /dev/null'; do
    if interdit "$(terminal "$c")"; then echec "lecture refusée : $c"; fi
done
if interdit "$(outil Write .myprojectos/accord/brouillon/PROJECT.md)"; then echec "copie de travail refusée"; fi
echo "OK - écritures directes refusées pendant l'accueil, lectures libres"

accord() { (cd "$G" && CLAUDECODE=1 sh scripts/accord.sh "$@") > "$LOG" 2>&1; }
repondre() { # la réponse finale du tour, transmise au hook Stop
    hook hook-stop-progress.sh "$(python3 -c 'import json,sys; print(json.dumps({"hook_event_name":"Stop","last_assistant_message":sys.stdin.read()}))')" >/dev/null
}
B="$G/.myprojectos/accord/brouillon"
accord preparer TASKS.md || echec "préparation"
sed 's/^- \[ \] \*\*T?.?\*\*.*/- [ ] **T1.1** Relire le courrier. Critère de réussite : une semaine demandée./' "$G/TASKS.md" > "$B/TASKS.md"
cp "$G/TASKS.md" "$TMP/taches-avant"
if accord montrer --repere 'Lot Érable 27'; then echec "fait donné absent accepté"; fi
accord montrer --ecarte 'Lot Érable 27, repère interne' || echec "présentation"
n=$(sed -n 's/^PROPOSITION \([0-9-]*\) .*/\1/p' "$LOG")
sed -n '/^--- bloc/,/^--- fin/p' "$LOG" > "$TMP/bloc"
grep -q '^+ - \[ \] \*\*T1.1\*\*' "$TMP/bloc" || echec "différence exacte non affichée"
if accord appliquer --attendu "$n"; then echec "écrit sans avoir été montré"; fi
echo "J'ai préparé une tâche de relecture, tu valides ?" | repondre
if accord appliquer --attendu "$n"; then echec "un résumé a valu présentation"; fi
cmp -s "$TMP/taches-avant" "$G/TASKS.md" || echec "tâches modifiées avant accord"
cp "$B/TASKS.md" "$TMP/propose"
repondre < "$TMP/bloc"
echo '- ajout après présentation' >> "$B/TASKS.md"
if accord appliquer --attendu "$n"; then echec "contenu changé après présentation accepté"; fi
cp "$TMP/propose" "$B/TASKS.md"
accord appliquer --attendu "$n" || echec "application après présentation"
cmp -s "$TMP/propose" "$G/TASKS.md" || echec "écrit différent du contenu montré"
echo "OK - seul le bloc montré en entier est écrit, octet pour octet"

# Chaque ligne du bloc compte, en-têtes et écartés compris, sans réemploi.
accord preparer PROJECT.md TASKS.md
echo 'Ligne jumelle.' >> "$B/PROJECT.md"; echo 'Ligne jumelle.' >> "$B/TASKS.md"
accord montrer --ecarte 'fait mis de côté' || echec "présentation des jumelles"
n=$(sed -n 's/^PROPOSITION \([0-9-]*\) .*/\1/p' "$LOG")
sed -n '/^--- bloc/,/^--- fin/p' "$LOG" > "$TMP/bloc"
for ampute in 'Non enregistré' '\[PROJECT.md\]'; do
    grep -v "$ampute" "$TMP/bloc" | repondre
    if accord appliquer --attendu "$n"; then echec "bloc amputé accepté : $ampute"; fi
done
awk '/Ligne jumelle/ && vu++ { next } { print }' "$TMP/bloc" | repondre
if accord appliquer --attendu "$n"; then echec "une ligne montrée une fois a valu deux écritures"; fi
repondre < "$TMP/bloc"
accord appliquer --attendu "$n" || echec "bloc entier refusé"
# Un brouillon au nom accentué, avec espaces, passe par le même chemin.
mkdir -p "$G/05_correspondances"
echo 'Ancien texte.' > "$G/05_correspondances/Courrier été.md"
accord preparer '05_correspondances/Courrier été.md' || echec "préparation d'un nom avec espaces"
echo 'Nouveau texte.' > "$B/05_correspondances/Courrier été.md"
accord montrer || echec "nom avec espaces omis"
n=$(sed -n 's/^PROPOSITION \([0-9-]*\) .*/\1/p' "$LOG")
grep -q 'Courrier été.md' "$LOG" || echec "fichier absent du bloc"
sed -n '/^--- bloc/,/^--- fin/p' "$LOG" | repondre
accord appliquer --attendu "$n" || echec "application d'un nom avec espaces"
grep -qx 'Nouveau texte.' "$G/05_correspondances/Courrier été.md" || echec "brouillon non écrit"
echo "OK - bloc entier et ordonné exigé, noms avec espaces écrits"

# Fichiers neufs et contrôles en panne (B4). Le leurre « diff » refuse /dev/null comme
# le bac à sable de Claude Code ; PANNE désigne l'outil qui échoue.
LEURRE="$TMP/leurre"; mkdir -p "$LEURRE"
for o in diff cmp grep; do
    reel=$(command -v "$o")
    cat > "$LEURRE/$o" <<EOF_LEURRE
#!/bin/sh
case "\${PANNE:-}:$o:\${1:-}" in
    diff:diff:*|cmp:cmp:*|filtre:grep:-Eiq|suivi:grep:-Fxv) exit 2 ;;
esac
if [ $o = diff ]; then for a in "\$@"; do [ "\$a" != /dev/null ] || { echo 'diff: /dev/null: Operation not permitted' >&2; exit 2; }; done; fi
exec $reel "\$@"
EOF_LEURRE
    chmod +x "$LEURRE/$o"
done
leurre() { _p=$1; shift; (cd "$G" && PATH="$LEURRE:$PATH" PANNE="$_p" CLAUDECODE=1 sh scripts/accord.sh "$@") > "$LOG" 2>&1; }
numero_montre() { sed -n 's/^PROPOSITION \([0-9-]*\) .*/\1/p' "$LOG"; }
bloc_montre() { LC_ALL=C sed -n '/^--- bloc/,/^--- fin/p' "$LOG"; }
photo() { (cd "$G" && find . -type f ! -path './.myprojectos/*' -exec cksum {} + | sort); }
neuf() { # fichier, contenu (format printf)
    accord preparer "$1" || echec "préparation : $1"
    printf "$2" > "$B/$1"
}

neuf 05_correspondances/neuf.md 'Premiere ligne.\n\nDerniere ligne.\n'
leurre '' montrer || echec "fichier neuf seul non présenté"
bloc_montre > "$TMP/bloc"
grep -qx '\[05_correspondances/neuf.md\]' "$TMP/bloc" && grep -qx '+ Premiere ligne.' "$TMP/bloc" &&
    grep -qx '+ Derniere ligne.' "$TMP/bloc" || echec "fichier neuf présenté en partie"
n=$(numero_montre); repondre < "$TMP/bloc"
photo > "$TMP/avant"
for p in diff cmp; do
    if leurre "$p" appliquer --attendu "$n"; then echec "écrit malgré la panne : $p"; fi
    photo | cmp -s - "$TMP/avant" || echec "projet modifié malgré la panne : $p"
    # La présentation est invalidée : il faut montrer de nouveau.
    if leurre '' appliquer --attendu "$n"; then echec "présentation encore valable après panne : $p"; fi
    leurre '' montrer || echec "nouvelle présentation après panne : $p"
    repondre < "$TMP/bloc"
done
leurre '' appliquer --attendu "$n" || echec "application d'un fichier neuf montré"
printf 'Premiere ligne.\n\nDerniere ligne.\n' | cmp -s - "$G/05_correspondances/neuf.md" || echec "fichier neuf différent du montré"

# Une panne pendant la présentation ne laisse rien d'applicable.
neuf 05_correspondances/panne.md 'Texte.\n'
leurre '' montrer || echec "présentation avant panne"
n=$(numero_montre); bloc_montre | repondre
if leurre diff montrer; then echec "présentation malgré la panne : diff"; fi
grep -q 'bloc à montrer' "$LOG" && echec "bloc affiché malgré la panne : diff"
if leurre '' appliquer --attendu "$n"; then echec "ancienne présentation encore valable après panne : diff"; fi
accord abandonner
accord preparer 05_correspondances/neuf.md
printf '\n' >> "$B/05_correspondances/neuf.md"
if leurre cmp montrer; then echec "présentation malgré la panne : cmp"; fi
[ ! -e "$G/05_correspondances/panne.md" ] || echec "écrit après une panne"
accord abandonner

# Fiche neuve : le filtre d'exclusion s'applique, et sa panne refuse.
neuf 01_context/style-ecriture.md '# Style\n\n- Signer les reponses SIGN-B.\n'
if leurre '' montrer; then echec "signature présentée dans une fiche neuve"; fi
grep -q 'Donnée exclue' "$LOG" && ! grep -q 'SIGN-B' "$LOG" || echec "exclusion non appliquée à la fiche neuve"
printf '# Style\n\n- Repondre en listes.\n' > "$B/01_context/style-ecriture.md"
if leurre filtre montrer; then echec "filtre en panne ignoré"; fi
[ ! -e "$G/01_context/style-ecriture.md" ] || echec "fiche écrite sans contrôle"
accord abandonner

# Rien à écrire sans en-tête montré : lignes vides, octet nul, latin-1, copie non préparée.
accord preparer 05_correspondances/neuf.md
printf '\n' >> "$B/05_correspondances/neuf.md"
leurre '' montrer || echec "ajout de lignes vides non présenté"
grep -qx '\[05_correspondances/neuf.md\]' "$LOG" || echec "fichier à écrire absent du bloc"
accord abandonner
neuf 05_correspondances/nul.md 'avant\0apres.\n'
neuf 05_correspondances/latin1.md 'Caf\351 servi.\n'
leurre '' montrer || echec "contenu non textuel non présenté"
bloc_montre | LC_ALL=C grep -a -q '^+ avantapres\.$' || echec "contenu avec octet nul omis"
bloc_montre | LC_ALL=C grep -a -q '^+ Caf.* servi\.$' || echec "contenu latin-1 omis"
[ "$(grep -c . "$G/.myprojectos/accord/attendu-proposition")" = 5 ] || echec "proposition attendue tronquée"
accord abandonner
accord preparer TASKS.md
printf 'Jamais prepare.\n' > "$B/05_correspondances-intrus.md"
if leurre '' montrer; then echec "copie sans préparation acceptée"; fi
accord abandonner
# Une proposition dont le bloc omettait un fichier (défaut B4) n'est pas applicable.
neuf 05_correspondances/omis.md 'Jamais montre.\n'
accord preparer TASKS.md; echo '- ligne montrée' >> "$B/TASKS.md"
accord montrer || echec "présentation à amputer"
n=$(numero_montre)
grep -v 'omis\.md\|Jamais montre' "$G/.myprojectos/accord/attendu-proposition" > "$TMP/amputee"
cp "$TMP/amputee" "$G/.myprojectos/accord/attendu-proposition"
echo "$n" > "$G/.myprojectos/accord/presente-proposition"
photo > "$TMP/avant"
if accord appliquer --attendu "$n"; then echec "fichier absent de la proposition écrit"; fi
photo | cmp -s - "$TMP/avant" || echec "écriture partielle d'une proposition incomplète"
accord abandonner
echo "OK - fichiers neufs entiers, comparaisons et filtre en panne : rien n'est écrit"

# DEC-0067 : une fiche ne s'écrit jamais directement, filtre en panne ou non.
(PATH="$LEURRE:$PATH"; PANNE=filtre; export PATH PANNE
    hook hook-pre-write.sh "$(outil Write 01_context/preferences.md)") > "$LOG" 2>&1 || true
grep -q 'fiche durable' "$LOG" || echec "écriture directe d'une fiche permise"
echo "OK - fiche de règles jamais écrite directement"

# La clôture exige la synthèse montrée ; une ligne écrite hors proposition s'y voit.
accord preparer PROJECT.md PROGRESS.md
awk '/^## (Pourquoi|Périmètre|Critères de réussite|Objectifs)/ { print; print "\nDemander une semaine au syndic."; saut = 1; next }
     /^## |^<!-- / { if (saut) print ""; saut = 0 } !saut' "$G/PROJECT.md" > "$B/PROJECT.md"
awk '/^## (Objectif du projet|État actuel)$/ { print; print "\nCourrier à relire avant envoi."; saut = 1; next }
     /^## |^<!-- / { if (saut) print ""; saut = 0 }
     !saut && /^prochaine_action:/ { print "prochaine_action: T1.1 — relire le courrier."; next }
     !saut && /^- \*\*Accueil\*\*/ { print "- **Accueil** — création | rapide | Relire."; next }
     !saut' "$G/PROGRESS.md" > "$B/PROGRESS.md"
accord montrer || echec "seconde présentation"
n=$(sed -n 's/^PROPOSITION \([0-9-]*\) .*/\1/p' "$LOG")
sed -n '/^--- bloc/,/^--- fin/p' "$LOG" | repondre
accord appliquer --attendu "$n" || echec "seconde application"
echo "Adresse : logement de l'utilisateur." >> "$G/CHANGELOG.md"
clore() { (cd "$G" && CLAUDECODE=1 sh scripts/close-onboarding.sh "$@" .) > "$LOG" 2>&1; }
if (cd "$G" && PATH="$LEURRE:$PATH" PANNE=suivi CLAUDECODE=1 sh scripts/close-onboarding.sh --check .) > "$LOG" 2>&1; then
    echec "clôture préparée malgré la comparaison en panne"
fi
grep -q 'Comparaison avec le suivi de départ impossible' "$LOG" || echec "panne de comparaison non signalée"
clore --check || echec "contrôle avant clôture"
grep -q 'sans avoir été montrées' "$LOG" && grep -q "logement de l'utilisateur" "$LOG" || echec "ligne hors proposition non signalée"
grep -q '^\[Note de reprise' "$LOG" || echec "note de reprise absente de la synthèse"
e=$(sed -n 's/.*--attendu \([0-9-]*\) .*/\1/p' "$LOG")
sed -n '/^Synthèse/,/^Outils/p' "$LOG" > "$TMP/synthese"
echo "Courrier demandant une semaine. On clôt ?" | repondre
if clore --apply --attendu "$e"; then echec "clôture sur un résumé"; fi
grep -q '^- \*\*Accueil\*\*' "$G/PROGRESS.md" || echec "accueil clos sans synthèse"
repondre < "$TMP/synthese"
clore --apply --attendu "$e" || echec "clôture après synthèse montrée"
if interdit "$(outil Edit TASKS.md)"; then echec "travail normal bloqué après clôture"; fi
echo "OK - clôture seulement après synthèse montrée, travail normal ensuite libre"

# Projet déjà installé : la mise à jour élargit l'ancien câblage.
sed 's/"Write|Edit|MultiEdit|Bash"/"Write"/' "$G/.claude/settings.json" > "$TMP/reglages" && cp "$TMP/reglages" "$G/.claude/settings.json"
sh "$REPO/scripts/init-project.sh" "$G" --update-method > "$LOG" 2>&1 || echec "mise à jour du câblage"
grep -q '"matcher": "Write|Edit|MultiEdit|Bash"' "$G/.claude/settings.json" || echec "ancien câblage conservé"
echo "OK - ancien câblage élargi par la mise à jour"
sed 's/"Write|Edit|MultiEdit|Bash"/"Write"/' "$G/.claude/settings.json" > "$TMP/reglages" && cp "$TMP/reglages" "$G/.claude/settings.json"
sh "$G/scripts/check-project.sh" "$G" > "$LOG" 2>&1 || true
grep -q 'garde des écritures incomplète' "$LOG" || echec "ancien câblage non signalé"
echo "OK - câblage incomplet signalé"
