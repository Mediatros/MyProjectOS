#!/bin/sh
# Non-régression de la stabilisation 0.37.0 (DEC-0067) : catégories d'écriture,
# protections absentes, contournements par le terminal, cohérence du cadrage,
# accord caduc, restauration. Projets fictifs isolés, sans réseau.
# Les apostrophes typographiques des motifs sont voulues.
# shellcheck disable=SC1112
set -u
unset SANDBOX_RUNTIME # la maintenance est refusée en bac à sable (DEC-0068)
REPO=$(CDPATH='' cd -- "$(dirname -- "$0")/../.." && pwd)
TMP=$(mktemp -d)
TMP=$(CDPATH='' cd -- "$TMP" && pwd -P)
HOME="$TMP/home"
export HOME
unset CLAUDECODE CLAUDE_PROJECT_DIR
mkdir "$HOME"
LOG="$TMP/log"
echec() { echo "ÉCHEC : $1" >&2; [ ! -f "$LOG" ] || tail -n 20 "$LOG" >&2; exit 1; }
init() { sh "$REPO/scripts/init-project.sh" "$@" </dev/null > "$LOG" 2>&1 || echec "installation $1"; }
photo() {
    (cd "$1" && find . -path ./.myprojectos/accord -prune -o -print | LC_ALL=C sort | while IFS= read -r _p; do
        if [ -L "$_p" ]; then echo "L $_p"; elif [ -f "$_p" ]; then echo "F $_p $(cksum < "$_p")"; else echo "D $_p"; fi
    done)
}
json() { python3 -I -c 'import json,sys; print(json.dumps({"tool_name":sys.argv[1],"cwd":sys.argv[2],"tool_input":{sys.argv[3]:sys.argv[4]}}))' "$@"; }
hook() { # projet, outil, clé, valeur
    json "$2" "$1" "$3" "$4" | CLAUDE_PROJECT_DIR="$1" sh "$1/.claude/hooks/hook-pre-write.sh" > "$LOG" 2>&1
}
refuse() { hook "$P" "$@"; grep -q '"deny"' "$LOG" || echec "permis : $*"; }
permet() { hook "$P" "$@"; if grep -q '"deny"' "$LOG"; then echec "refusé à tort : $*"; fi; }
accord() { (cd "$P" && sh scripts/accord.sh "$@") > "$LOG" 2>&1; }
numero() { sed -n 's/^PROPOSITION \([0-9-]*\) .*/\1/p' "$LOG"; }

for t in Core Life Code Hybrid; do
    case "$t" in Core) set -- ;; Life) set -- --life ;; Code) set -- --code ;; Hybrid) set -- --life --code ;; esac
    P="$TMP/$t"
    init "$P" "$@"
    ln -s "$P" "$TMP/$t-lien"
    mkdir -p "$P/00_inbox" "$P/02_work" "$P/01_context"
    echo ancien > "$P/00_inbox/ancien.md"
    # M3 : formes ordinaires d'écriture et de suppression pendant l'accueil.
    for c in 'cd 01_context && echo a > contexte.md' 'python3 -c "open(\"TASKS.md\",\"w\").write(\"a\")"' \
        'f=TASKS.md; echo a > $f' 'echo a > $(echo TASKS.md)' 'rm TASKS.md' 'dd if=/dev/null of=TASKS.md' 'echo a > tasks.md' \
        'cd .myprojectos/accord && echo 1 > presente-proposition' "echo 1 > $TMP/$t-lien/TASKS.md" 'truncate -s 0 PROJECT.md' \
        'mv TASKS.md /tmp/x' 'bash -c "echo a > TASKS.md"' 'find . -name TASKS.md -delete' 'git checkout -- TASKS.md' \
        'rm *.md' 'echo a > note.md' 'echo a > 00_inbox/ancien.md' 'sh scripts/accord.sh presenter'; do
        refuse Bash command "$c"
    done
    for c in 'cat TASKS.md 2>/dev/null' 'sh scripts/accord.sh preparer TASKS.md' 'echo a > .myprojectos/accord/brouillon/TASKS.md' \
        'B=.myprojectos/accord/brouillon; cat > $B/TASKS.md <<EOF
rm PROJECT.md > TASKS.md
EOF' 'cd .myprojectos/accord/brouillon && sed -i "" s/a/b/ PROJECT.md' 'echo a > /tmp/x' 'sh scripts/close-onboarding.sh --check .'; do
        permet Bash command "$c"
    done
    refuse Write file_path "$TMP/$t-lien/TASKS.md"
    refuse Write file_path "$P/tasks.md"
    # B2 : brouillon neuf permis, jamais d'écrasement.
    permet Write file_path "$P/00_inbox/neuf.md"
    permet Bash command 'echo a > 02_work/neuf.md'
    refuse Write file_path "$P/00_inbox/ancien.md"
    refuse Edit file_path "$P/00_inbox/ancien.md"
    grep -q '^\*\*Trois sortes d’écriture\.\*\*' "$P/AGENTS.md" || echec "catégories absentes de AGENTS.md"
    # B1 : le parcours seul est technique ; aucun texte n'entre avec lui.
    cp "$P/PROGRESS.md" "$TMP/avant"
    (cd "$P" && sh scripts/close-onboarding.sh --parcours rapide .) > "$LOG" 2>&1 || echec "parcours"
    grep -q '^- \*\*Accueil\*\* — création | rapide | cadrage à poursuivre$' "$P/PROGRESS.md" || echec "ligne technique"
    [ "$(diff "$TMP/avant" "$P/PROGRESS.md" | grep -c '^>')" -le 2 ] || echec "plus que le parcours écrit"
    a=$(photo "$P")
    (cd "$P" && sh scripts/close-onboarding.sh --pause 'Préférence inventée : vouvoyer.' .) > "$LOG" 2>&1 || echec "préparation de la pause"
    [ "$a" = "$(photo "$P")" ] || echec "texte de pause écrit sans présentation"
    accord abandonner
    (cd "$P" && sh scripts/check-project.sh --refus 'synchronisation' .) > "$LOG" 2>&1 || echec "préparation du refus"
    [ "$a" = "$(photo "$P")" ] || echec "refus écrit sans présentation"
    accord abandonner
done
echo "OK - B1, B2, M3 sur Core, Life, Code et Hybrid"

# M6 : la cible change après la présentation, hors accueil aussi.
P="$TMP/Life"
grep -v '^- \*\*Accueil\*\* —' "$P/PROGRESS.md" > "$TMP/p" && cp "$TMP/p" "$P/PROGRESS.md"
refuse Bash command 'echo a >> TASKS.md' # DEC-0069
refuse Bash command 'echo a >> 01_context/contexte.md'
refuse Write file_path "$P/01_context/preferences.md"
refuse Write file_path "$P/01_context/identite-visuelle.md"
refuse Bash command 'echo 1 > .myprojectos/accord/presente-proposition'
printf '# Préférences de dialogue\n\n- Tutoyer.\n' > "$P/01_context/preferences.md"
# Le dossier des fiches et git ne contournent pas la protection ; le refus se montre.
for c in 'rm -r 01_context' 'mv 01_context x' 'git checkout -- 01_context/preferences.md' 'git restore .' \
    'env -i sh scripts/accord.sh appliquer --attendu 1' 'env --unset=CLAUDECODE sh scripts/accord.sh appliquer --attendu 1' \
    'env -uCLAUDECODE sh x' 'export -n CLAUDECODE'; do
    refuse Bash command "$c"
done
permet Bash command 'git checkout main'
a=$(photo "$P")
(cd "$P" && sh scripts/check-project.sh --refus 'texte libre' .) > "$LOG" 2>&1 || echec "refus hors accueil"
[ "$a" = "$(photo "$P")" ] || echec "refus écrit sans présentation hors accueil"
accord abandonner
accord preparer 01_context/preferences.md || echec "préparer"
printf -- '- Répondre court.\n' >> "$P/.myprojectos/accord/brouillon/01_context/preferences.md"
accord montrer || echec "montrer"
n=$(numero)
printf -- '- Changement concurrent.\n' >> "$P/01_context/preferences.md"
a=$(photo "$P")
if accord appliquer --attendu "$n"; then echec "accord caduc appliqué"; fi
[ "$a" = "$(photo "$P")" ] || echec "écriture malgré un accord caduc"
accord abandonner
echo "OK - M6 : accord caduc refusé, fiches protégées hors accueil"

# M2 : sous Claude Code, chaque protection absente interdit d'écrire et de clore.
# Cadrage fictif complet, pour que seule la protection puisse refuser la clôture.
cadrer() {
    awk '/^## (Pourquoi|Périmètre|Critères de réussite|Objectifs)/ { print; print "\nDemander une semaine au syndic."; saut = 1; next }
         /^## |^<!-- / { if (saut) print ""; saut = 0 } !saut' "$1/PROJECT.md" > "$TMP/c" && cp "$TMP/c" "$1/PROJECT.md"
    awk '/^## (Objectif du projet|État actuel|Prochaines étapes)/ { print; print "\nCourrier à relire."; saut = 1; next }
         /^## / { saut = 0 } /^<!--/ { saut = 0 }
         /^prochaine_action:/ { print "prochaine_action: T1.1 relire le courrier."; next } !saut' "$1/PROGRESS.md" > "$TMP/c" && cp "$TMP/c" "$1/PROGRESS.md"
    awk '/^## En cours/ { print; print "\n- [ ] **T1.1** Relire le courrier. Critère : courrier relu."; saut = 1; next }
         /^## / { saut = 0 } !saut' "$1/TASKS.md" > "$TMP/c" && cp "$TMP/c" "$1/TASKS.md"
}
essai() { # libellé, sabotage
    rm -rf "$TMP/m2"; init "$TMP/m2"
    P="$TMP/m2"
    cadrer "$P"
    (cd "$P" && sh scripts/close-onboarding.sh --parcours rapide .) > "$LOG" 2>&1 || echec "parcours"
    (cd "$P" && sh scripts/close-onboarding.sh --check .) > "$LOG" 2>&1 || echec "cadrage fictif refusé"
    E=$(sed -n 's/.*--attendu \([^ ]*\) .*/\1/p' "$LOG")
    accord preparer TASKS.md || echec "préparer"
    printf '\n- Ligne.\n' >> "$P/.myprojectos/accord/brouillon/TASKS.md"
    (cd "$P" && eval "$2")
    accord montrer || echec "montrer ($1)"
    n=$(numero)
    a=$(photo "$P")
    if (cd "$P" && CLAUDECODE=1 sh scripts/accord.sh appliquer --attendu "$n") > "$LOG" 2>&1; then echec "écrit sans protection : $1"; fi
    grep -q 'Protections absentes' "$LOG" || echec "diagnostic absent : $1"
    [ "$a" = "$(photo "$P")" ] || echec "écriture partielle : $1"
    a=$(photo "$P")
    if (cd "$P" && CLAUDECODE=1 sh scripts/close-onboarding.sh --apply --attendu "$E" .) > "$LOG" 2>&1; then echec "clos sans protection : $1"; fi
    grep -q 'Protections absentes' "$LOG" || echec "clôture, diagnostic absent : $1"
    [ "$a" = "$(photo "$P")" ] || echec "clôture partielle : $1"
}
essai 'sans settings.json' 'mv .claude/settings.json .claude/settings.absent'
essai 'hook de fin non déclaré' 'grep -v hook-stop-progress .claude/settings.json > s && mv s .claude/settings.json'
essai 'hook de fin ancien' 'printf "#!/bin/sh\n" > .claude/hooks/hook-stop-progress.sh'
essai 'hook d écriture ancien' 'printf "#!/bin/sh\n" > .claude/hooks/hook-pre-write.sh'
essai 'hooks désactivés' 'printf "{\"disableAllHooks\": true}\n" > .claude/settings.local.json'
echo "OK - M2 : cinq installations dégradées refusées à l'application et à la clôture"

# Ni python3 ni jq : le hook refuse au lieu de laisser passer.
rm -rf "$TMP/m2"; init "$TMP/m2"; P="$TMP/m2"
mkdir "$TMP/nu"
for n in sh grep sed cat dirname head tr git; do ln -s "$(command -v $n)" "$TMP/nu/$n"; done
for c in 'echo a > TASKS.md' 'rm TASKS.md'; do
    json Bash "$P" command "$c" | PATH="$TMP/nu" CLAUDE_PROJECT_DIR="$P" "$TMP/nu/sh" "$P/.claude/hooks/hook-pre-write.sh" > "$LOG" 2>&1
    grep -q '"deny"' "$LOG" || echec "sans python3 ni jq : permis ($c)"
done
accord preparer TASKS.md || echec "préparer"
printf '\n- Ligne.\n' >> "$P/.myprojectos/accord/brouillon/TASKS.md"
accord montrer || echec "montrer"; n=$(numero)
mkdir "$TMP/nu2"
for o in sh grep sed cat dirname head tr git awk cksum cmp diff mkdir rm cp mv ls find sort wc date uname env basename touch; do ln -s "$(command -v $o)" "$TMP/nu2/$o"; done
a=$(photo "$P")
if (cd "$P" && PATH="$TMP/nu2" CLAUDECODE=1 "$TMP/nu2/sh" scripts/accord.sh appliquer --attendu "$n") > "$LOG" 2>&1; then echec "appliqué sans python3 ni jq"; fi
grep -q 'ni python3 ni jq' "$LOG" || echec "cause non dite"
[ "$a" = "$(photo "$P")" ] || echec "écriture sans python3 ni jq"
echo "OK - M2 : sans analyseur, écritures et application refusées"

# M5 : une action exclue du périmètre ne peut pas être demandée.
awk '/^taches_en_attente\(\) \{/,/^FAMILLES$/' "$REPO/scripts/close-onboarding.sh" > "$TMP/c.sh"
echo '}' >> "$TMP/c.sh"
cohere() { # périmètre, tâche ; code 0 si aucun obstacle
    printf '%s\n' "$1" > "$TMP/per"; printf '%s\n' "$2" > "$TMP/tache"
    r=$(TMP="$TMP" sh -c 'obstacle() { echo "$2"; }; section() { [ "$2" != Périmètre ] || cat "$TMP/per"; }; entete() { echo T1.1; }; . "$TMP/c.sh"; controle_coherence')
    [ -z "$r" ]
}
E='**Inclus**
- préparer la relance

**Exclus**
- l’envoi de la relance'
if cohere "$E" '- [ ] **T1.1** Relire, puis l’envoyer vous-même.'; then echec "D2 accepté"; fi
if cohere 'Exclus : l’envoi de la relance' '- [ ] **T1.1** Envoyer la relance.'; then echec "forme en ligne acceptée"; fi
cohere "$E" '- [ ] **T1.1** Relire le courrier avant envoi.' || echec "« avant envoi » refusé"
cohere "$E" '- [ ] **T1.1** Préparer sans transmission, non envoyé.' || echec "négation refusée"
cohere "$E" '- [ ] **T1.1** Ne pas l’envoyer, courrier prêt à envoyer.' || echec "« ne pas envoyer » refusé"
for l in 'Aucun envoi effectué.' 'Sans envoi.' 'Non envoyé.' 'Relire avant son envoi.'; do
    cohere "$E" "$l" || echec "cadrage correct refusé : $l"
done
if cohere "$E" 'Envoyer la relance.'; then echec "majuscule non reconnue"; fi
rm -rf "$TMP/m5"; init "$TMP/m5"; P="$TMP/m5"; cadrer "$P"
(cd "$P" && sh scripts/close-onboarding.sh --parcours rapide .) > "$LOG" 2>&1 || echec "parcours"
awk '/^## Périmètre/ { print; print "\n**Exclus**\n- l’envoi de la relance"; next } { print }' "$P/PROJECT.md" > "$TMP/c" && cp "$TMP/c" "$P/PROJECT.md"
(cd "$P" && sh scripts/close-onboarding.sh --check .) > "$LOG" 2>&1 || echec "D2 : cadrage cohérent refusé"
sed 's/Relire le courrier\. Critère/Relire le courrier au syndic, puis l’envoyer vous-même. Critère/' "$P/TASKS.md" > "$TMP/c" && cp "$TMP/c" "$P/TASKS.md"
if (cd "$P" && sh scripts/close-onboarding.sh --check .) > "$LOG" 2>&1; then echec "D2 accepté par la clôture"; fi
grep -q 'exclut « envoi »' "$LOG" || echec "D2 : motif absent"
echo "OK - M5 : contradictions d'envoi bloquées, formulations d'exclusion permises"

# DEC-0069 : brouillons, fiches, copies résiduelles, tâches, tâches en attente.
dire() { json "$1" "$P" "$2" "$3" | python3 -I -c 'import json,sys; d=json.load(sys.stdin); d["tool_input"].update(json.loads(sys.argv[1] or "{}")); print(json.dumps(d))' "${4:-}" |
    CLAUDE_PROJECT_DIR="$P" sh "$P/.claude/hooks/hook-pre-write.sh" > "$LOG" 2>&1; }
non() { dire "$@"; grep -q '"deny"' "$LOG" || echec "permis : $*"; }
oui() { dire "$@"; if grep -q '"deny"' "$LOG"; then echec "refusé à tort : $*"; fi; }
j() { python3 -I -c 'import json,sys; print(json.dumps(dict(zip(sys.argv[1::2], sys.argv[2::2]))))' "$@"; }
hors_accueil() { grep -v '^- \*\*Accueil\*\* —' "$P/PROGRESS.md" > "$TMP/p" && cp "$TMP/p" "$P/PROGRESS.md"; }

for t in Core Life Code Hybrid; do
    case "$t" in Core) set -- ;; Life) set -- --life ;; Code) set -- --code ;; Hybrid) set -- --life --code ;; esac
    P="$TMP/g-$t"; init "$P" "$@"; hors_accueil
    for d in 00_inbox 02_work 04_deliverables 05_correspondances 02_sujets/S01_x/05_correspondances; do
        mkdir -p "$P/$d"; printf 'Titre\nUn\nDeux\n' > "$P/$d/a.md"
        non Write file_path "$P/$d/a.md" "$(j content neuf)"
        oui Write file_path "$P/$d/a.md" "$(j content "$(printf 'Titre\nUn\nDeux\nTrois')")"
        non Edit file_path "$P/$d/a.md" "$(j old_string "$(printf 'Titre\nUn\nDeux')" new_string neuf)"
        oui Edit file_path "$P/$d/a.md" "$(j old_string Deux new_string Deuxieme)"
        non Bash command "echo neuf > $d/a.md"
        non Bash command "rm $d/a.md && echo neuf > $d/a.md"
        non Bash command "cp PROJECT.md $d/a.md"
        non Bash command "echo neuf | tee $d/a.md"
        non Bash command "sed -i '' s/a/b/ $d/a.md"
        non Bash command "python3 -c 'open(\"$d/a.md\",\"w\").write(\"x\")'"
        oui Bash command "echo plus >> $d/a.md"
        oui Bash command "echo plus | tee -a $d/a.md"
        oui Bash command "echo neuf > $d/b.md"
    done
    printf 'x\n' > "$P/00_inbox/piece.md"
    oui Bash command 'mv 00_inbox/piece.md 03_documents/piece.md'
    # Fiches : jamais à la racine, ni par le script ni directement.
    for f in preferences preferences.md contexte.md style-ecriture identite-visuelle.md; do
        non Write file_path "$P/$f" "$(j content x)"
    done
    # Tâches : aucun texte neuf sans présentation ; cocher et retirer restent directs.
    printf '# TASKS\n\n## En cours\n\n- [ ] **T1.1** Appeler.\n\n## Terminé\n' > "$P/TASKS.md"
    non Write file_path "$P/TASKS.md" "$(j content "$(cat "$P/TASKS.md"; echo '- [ ] **T1.2** Lundi 4 janvier.')")"
    non Edit file_path "$P/TASKS.md" "$(j old_string Appeler. new_string 'Appeler lundi.')"
    oui Edit file_path "$P/TASKS.md" "$(j old_string '- [ ] **T1.1**' new_string '- [x] **T1.1**')"
    oui Write file_path "$P/TASKS.md" "$(j content "$(printf '# TASKS\n\n## En cours\n\n## Terminé\n\n- [x] **T1.1** Appeler.')")"
    non Bash command 'echo "- [ ] x" >> TASKS.md'
    non Bash command "sed -i '' s/Appeler/Ecrire/ TASKS.md"
    non Bash command 'rm TASKS.md'
    oui Bash command 'grep T1 TASKS.md'
done
echo "OK - brouillons, fiches à la racine et tâches, hors accueil, sur les quatre types"

P="$TMP/g-Life"
present() { n=$(numero); sed -n '/^--- bloc à montrer/,/^--- fin du bloc/p' "$LOG" > "$TMP/bloc"; (cd "$P" && sh scripts/accord.sh presenter < "$TMP/bloc"); }
claude() { (cd "$P" && CLAUDECODE=1 sh scripts/accord.sh "$@") > "$LOG" 2>&1; }
# Fiches : nom canonique, titre exact, lien montré, activation annoncée.
accord preparer preferences || echec "préparer la fiche au nom court"
grep -q 'chemin retenu 01_context/preferences.md' "$LOG" || echec "chemin canonique non annoncé"
printf -- '- Court.\n' > "$P/.myprojectos/accord/brouillon/01_context/preferences.md"
if accord montrer; then echec "fiche sans titre présentée"; fi
printf '# Préférences de dialogue\n\n- Court.\n' > "$P/.myprojectos/accord/brouillon/preferences.md"
if accord montrer; then echec "copie au nom court acceptée"; fi
grep -q 'brouillon/01_context/preferences.md' "$LOG" || echec "chemin à utiliser non dit"
accord abandonner preferences.md || echec "retirer la copie égarée"
cp "$P/.myprojectos/accord/brouillon/01_context/preferences.md" "$TMP/sans-titre"
printf '# Préférences de dialogue\n\n- Court.\n' > "$P/.myprojectos/accord/brouillon/01_context/preferences.md"
accord montrer || echec "montrer la fiche"
grep -qx '\[PROJECT.md\]' "$LOG" && grep -q '+ - \[Préférences de dialogue\](01_context/preferences.md)' "$LOG" || echec "lien non montré avec la fiche"
n=$(numero)
sed 's/^\[01_context\/preferences.md\]$/[01_context\/preferences.md] (nouveau fichier)/; s/^\[PROJECT.md\]$/[ailleurs.md]/' "$LOG" > "$TMP/faux"
(cd "$P" && sh scripts/accord.sh presenter < "$TMP/faux")
[ ! -f "$P/.myprojectos/accord/presente-proposition" ] || echec "en-tête réétiqueté accepté"
if claude appliquer --attendu "$n"; then echec "appliqué sans présentation exacte"; fi
accord montrer || echec "remontrer"; present; claude appliquer --attendu "$n" || echec "appliquer la fiche"
grep -q '^Activée : 01_context/preferences.md$' "$LOG" || echec "activation non constatée"
(cd "$P" && sh scripts/check-project.sh --fiches .) > "$LOG" 2>&1
grep -qx 'Fiche appliquée : 01_context/preferences.md — lien présent' "$LOG" || echec "fiche inactive"
[ ! -e "$P/preferences.md" ] || echec "fiche à la racine"
echo "OK - fiche enregistrée sous 01_context, montrée avec son lien, active"

# Copie résiduelle et exclusion annoncée.
a=$(photo "$P")
accord preparer PROJECT.md || echec "préparer"
printf '\nAjout jamais accepté.\n' >> "$P/.myprojectos/accord/brouillon/PROJECT.md"
claude montrer || echec "montrer"; present
if claude preparer PROGRESS.md; then echec "copie présentée reprise à l'insu"; fi
grep -q 'abandonner PROJECT.md' "$LOG" || echec "issue non dite"
claude preparer PROGRESS.md PROJECT.md || echec "copie nommée refusée"
printf '\n- Demandé.\n' >> "$P/.myprojectos/accord/brouillon/PROGRESS.md"
if claude montrer --ecarte 'PROJECT.md'; then echec "fichier annoncé exclu mais préparé"; fi
claude abandonner PROJECT.md || echec "retirer une copie"
claude montrer || echec "montrer sans PROJECT.md"; present; n=$(numero)
grep -q 'PROJECT.md' "$TMP/bloc" && echec "PROJECT.md encore dans le bloc"
claude appliquer --attendu "$n" || echec "appliquer"
if grep -q 'Ajout jamais accepté' "$P/PROJECT.md"; then echec "fichier exclu écrit"; fi
[ "$a" != "$(photo "$P")" ] || echec "rien d'écrit"
echo "OK - copie résiduelle refusée, exclusion réelle, rien d'autre écrit"

# Une fiche écartée n'est ni écrite ni annoncée par un lien ; une seconde fiche
# rejoint la section existante.
a=$(photo "$P")
accord preparer contexte.md TASKS.md || echec "préparer contexte"
printf '# Contexte du projet\n\n- Fait.\n' > "$P/.myprojectos/accord/brouillon/01_context/contexte.md"
printf -- '- y\n' >> "$P/.myprojectos/accord/brouillon/TASKS.md"
accord montrer || echec "montrer contexte"
grep -q '+ - \[Contexte du projet\](01_context/contexte.md)' "$LOG" || echec "lien de la seconde fiche"
accord abandonner contexte.md || echec "retirer la fiche"
accord montrer || echec "montrer sans la fiche"
if grep -q 'contexte.md\|^\[PROJECT.md\]' "$LOG"; then echec "lien orphelin"; fi
accord abandonner
accord preparer contexte.md || echec "préparer"
printf '# Contexte du projet\n\n- Fait.\n' > "$P/.myprojectos/accord/brouillon/01_context/contexte.md"
accord montrer || echec "montrer"; n=$(numero)
accord appliquer --attendu "$n" || echec "appliquer la seconde fiche"
(cd "$P" && sh scripts/check-project.sh --fiches .) > "$LOG" 2>&1
[ "$(grep -c 'lien présent' "$LOG")" -eq 2 ] || echec "les deux fiches ne sont pas actives"
[ "$(grep -c '^## Références de personnalisation' "$P/PROJECT.md")" -eq 1 ] || echec "section doublée"
rm -rf "$TMP/o"; init "$TMP/o" --life; P="$TMP/o"; hors_accueil
accord preparer preferences.md TASKS.md || echec "préparer"
printf '# Préférences de dialogue\n\n- Court.\n' > "$P/.myprojectos/accord/brouillon/01_context/preferences.md"
printf -- '- y\n' >> "$P/.myprojectos/accord/brouillon/TASKS.md"
accord montrer || echec "montrer"
accord abandonner preferences.md || echec "retirer"
accord montrer || echec "montrer sans la fiche"
if grep -q 'preferences\|Références\|^\[PROJECT.md\]' "$LOG"; then echec "section orpheline"; fi
accord abandonner
# Formes d'écrasement d'un brouillon par déplacement ou copie.
mkdir -p "$P/00_inbox" "$P/02_work"; printf 'a\n' > "$P/00_inbox/a.md"; printf 'z\n' > "$P/02_work/a.md"
for c in 'mv 02_work/a.md 00_inbox/a.md' 'cp 02_work/a.md 00_inbox/' 'cp 02_work/a.md 00_inbox' 'mv 02_work/a.md 00_inbox/' 'rsync 02_work/a.md 00_inbox/a.md'; do
    refuse Bash command "$c"
done
permet Bash command 'mv 00_inbox/a.md 03_documents/'
echo "OK - fiche écartée sans lien orphelin, seconde fiche active, déplacements et copies"

# Cadrage : une tâche en attente compte comme la tâche active.
rm -rf "$TMP/m5"; init "$TMP/m5" --life; P="$TMP/m5"; cadrer "$P"
(cd "$P" && sh scripts/close-onboarding.sh --parcours rapide .) > "$LOG" 2>&1 || echec "parcours"
cp "$P/PROJECT.md" "$TMP/projet-m5"; cp "$P/TASKS.md" "$TMP/taches-m5"
attendre() { awk -v t="$1" '/^## À faire/ { print; print ""; print t; next } { print }' "$TMP/taches-m5" > "$P/TASKS.md"; }
exclure() { awk -v t="$1" '/^## Périmètre/ { print; print "\n**Exclus**\n- " t; next } { print }' "$TMP/projet-m5" > "$P/PROJECT.md"; }
controler() { (cd "$P" && sh scripts/close-onboarding.sh --check .) > "$LOG" 2>&1; }
for x in 'Tout envoi.' 'Tout envoi tant que la personne ne l’a pas décidé.'; do
    exclure "$x"; attendre '- [ ] **T1.2** Envoyer le courrier.'
    if controler; then echec "tâche en attente contraire acceptée : $x"; fi
    grep -q 'tâche en attente' "$LOG" || echec "champ non nommé"
done
exclure 'Tout envoi.'; attendre '- [ ] **T1.2** Relire avant envoi.'
controler || echec "« relire avant envoi » refusé"
grep -q '^\[TASKS.md, à faire\]$' "$LOG" || echec "tâche en attente absente de la synthèse"
attendre '- [x] **T1.2** Envoyer le courrier.'
controler || echec "tâche cochée retenue"
echo "OK - tâches en attente comparées au périmètre et montrées"

# M1 : restauration impossible sur un dossier protégé, arrêt avant toute écriture ;
# puis restauration complète, y compris après une interruption.
P="$TMP/m1"
init "$P"
printf '0.36.0\n' > "$P/VERSION"
sed 's/^version=.*/version=0.36.0/' "$P/.myprojectos/manifest" > "$TMP/man" && cp "$TMP/man" "$P/.myprojectos/manifest"
avant=$(photo "$P" | grep -v '99_archive')
sh "$REPO/scripts/init-project.sh" "$P" --update-method </dev/null > "$LOG" 2>&1 || echec "mise à jour"
R=$(cd "$P" && ls -d 99_archive/methode-avant-v*)
printf '# écart à restaurer\n' >> "$P/.claude/hooks/_lib.sh"
chmod a-w "$P/.claude/hooks/_lib.sh" "$P/.claude/hooks"
a=$(photo "$P")
if (cd "$P" && sh "$R/RESTAURATION.sh") > "$LOG" 2>&1; then echec "restauration annoncée sur dossier protégé"; fi
grep -q 'arrêtée avant toute écriture' "$LOG" || echec "arrêt non expliqué"
[ "$a" = "$(photo "$P")" ] || echec "projet modifié par une restauration impossible"
[ ! -e "$P/.myprojectos/maj.encours" ] || echec "marque posée malgré l'arrêt"
chmod u+w "$P/.claude/hooks" "$P/.claude/hooks/_lib.sh"
# Interruption après la première remise, puis nouvelle tentative.
awk '/^remettre / && !fait { print; print "exit 9"; fait = 1; next } { print }' "$P/$R/RESTAURATION.sh" > "$TMP/coupe.sh"
if (cd "$P" && sh "$TMP/coupe.sh") > "$LOG" 2>&1; then echec "interruption non provoquée"; fi
(cd "$P" && sh "$R/RESTAURATION.sh") > "$LOG" 2>&1 || echec "reprise de la restauration"
apres=$(photo "$P" | grep -v '99_archive')
[ "$avant" = "$apres" ] || { echo "$avant" > "$TMP/e1"; echo "$apres" > "$TMP/e2"; diff "$TMP/e1" "$TMP/e2" > "$LOG"; echec "état d'avant non retrouvé"; }
# kill -9 à chaque étape d'écriture de la restauration, puis nouvelle tentative.
rm -rf "$TMP/base"; init "$TMP/base"
printf '0.36.0\n' > "$TMP/base/VERSION"
sed 's/^version=.*/version=0.36.0/' "$TMP/base/.myprojectos/manifest" > "$TMP/man" && cp "$TMP/man" "$TMP/base/.myprojectos/manifest"
for h in _lib.sh hook-stop-progress.sh; do printf '# ancien\n' >> "$TMP/base/.claude/hooks/$h"; done
printf '# ancien\n' >> "$TMP/base/scripts/sujet.sh"
reference=$(photo "$TMP/base" | grep -v '99_archive')
etapes=0
for n in 1 2 3 4 5 6 7 8 9 10 11 12; do
    rm -rf "$TMP/k"; cp -Rp "$TMP/base" "$TMP/k"
    sh "$REPO/scripts/init-project.sh" "$TMP/k" --update-method </dev/null > "$LOG" 2>&1 || echec "mise à jour"
    R=$(cd "$TMP/k" && ls -d 99_archive/methode-avant-v*)
    awk -v n="$n" '/^(remettre|retirer|garder|mv |sed |rm -f \.myprojectos)/ { i++; if (i == n) print "kill -9 $$" } { print }' "$TMP/k/$R/RESTAURATION.sh" > "$TMP/coupe.sh"
    if (cd "$TMP/k" && sh "$TMP/coupe.sh") > "$LOG" 2>&1; then continue; fi
    etapes=$((etapes + 1))
    (cd "$TMP/k" && sh "$R/RESTAURATION.sh") > "$LOG" 2>&1 || echec "reprise après coupure $n"
    [ "$reference" = "$(photo "$TMP/k" | grep -v '99_archive')" ] || echec "état d'avant non retrouvé après coupure $n"
done
[ "$etapes" -ge 3 ] || echec "trop peu de coupures jouées ($etapes)"
echo "OK - M1 : $etapes coupures brutales de la restauration reprises à l'identique"
echo "OK - M1 : arrêt propre sur dossier protégé, restauration complète après interruption"
# DEC-0068 : en bac à sable, mise à jour et retour arrière refusés sans rien changer,
# depuis la racine du projet comme depuis un dossier parent.
rm -rf "$TMP/sb"; cp -Rp "$TMP/base" "$TMP/sb"
refus_sb() { # dossier de lancement, commande
    a=$(photo "$TMP/sb")
    if (cd "$1" && SANDBOX_RUNTIME=1 eval "$2") > "$LOG" 2>&1; then echec "bac à sable accepté : $2"; fi
    grep -q 'refusé' "$LOG" && grep -q 'terminal normal' "$LOG" || echec "procédure non dite : $2"
    [ "$a" = "$(photo "$TMP/sb")" ] || echec "projet modifié en bac à sable : $2"
}
refus_sb "$TMP/sb" "sh '$REPO/scripts/init-project.sh' . --update-method </dev/null"
refus_sb "$TMP" "sh '$REPO/scripts/init-project.sh' sb --update-method </dev/null"
(cd "$TMP/sb" && SANDBOX_RUNTIME=1 sh "$REPO/scripts/init-project.sh" . --apercu </dev/null) > "$LOG" 2>&1 || echec "aperçu refusé"
sh "$REPO/scripts/init-project.sh" "$TMP/sb" --update-method </dev/null > "$LOG" 2>&1 || echec "mise à jour hors bac à sable"
R=$(cd "$TMP/sb" && ls -d 99_archive/methode-avant-v*)
refus_sb "$TMP/sb" "sh '$R/RESTAURATION.sh'"
echo "OK - bac à sable : mise à jour et retour refusés, aperçu permis"
# RC1 (DEC-0070) : suppressions, journal, documents à la racine, fichiers cités sans lien.
P="$TMP/rc1"
init "$P" --life
grep -v '^- \*\*Accueil\*\* —' "$P/PROGRESS.md" > "$TMP/p" && cp "$TMP/p" "$P/PROGRESS.md"
mkdir -p "$P/00_inbox" "$P/02_work" "$P/05_correspondances" "$P/99_archive" "$P/tmp"
for f in 00_inbox/a.md 02_work/b.md 05_correspondances/c.md 99_archive/d.md note.md; do echo texte > "$P/$f"; done
echo jetable > "$P/tmp/x.log"
: > "$P/02_work/vide.md"
for c in 'rm 00_inbox/a.md' 'rm -f 05_correspondances/c.md' 'rm -r 02_work' 'rm 02_work/*' 'rm 99_archive/d.md' 'rm note.md' \
    'unlink 00_inbox/a.md' 'find 00_inbox -name "*.md" -delete' 'mv 00_inbox/a.md /tmp/a.md' 'mv 05_correspondances/c.md tmp/c.md' \
    'f=$(ls 00_inbox); rm "00_inbox/$f"' 'ls 00_inbox | xargs rm' 'git rm 02_work/b.md' 'git clean -fd' 'mv 02_work/b.md 99_archive/d.md' \
    'python3 -c "import os; os.remove(\"00_inbox/a.md\")"' 'rm 00_inbox/a.md && echo neuf > 00_inbox/a.md'; do
    refuse Bash command "$c"
done
for c in 'rm tmp/x.log' 'rm 02_work/vide.md' 'mv 00_inbox/a.md 05_correspondances/a.md' 'mv 00_inbox/a.md 99_archive/' \
    'mv note.md 02_work/note.md' 'git mv 02_work/b.md 99_archive/b.md' 'git rm --cached 02_work/b.md' 'git clean -n' 'rm "$TMPDIR/x"'; do
    permet Bash command "$c"
done
echo "OK - RC1 : suppressions refusées, archivage et classement permis"
refuse Bash command 'printf "### CHG\n\n- Ajout de la tâche T1.7.\n" >> CHANGELOG.md'
printf '%s\n' '- [ ] **T1.7** Réserver la salle' >> "$P/TASKS.md"
permet Bash command 'printf "### CHG\n\n- Ajout de la tâche T1.7.\n" >> CHANGELOG.md'
echo "OK - RC1 : tâche inexistante refusée au journal"
if accord preparer relance.md; then echec "document neuf préparé à la racine"; fi
accord preparer 05_correspondances/relance.md || echec "préparation d'un courrier"
accord abandonner
printf '%s\n' 'Relire (05_correspondances/c.md) puis c.md. Voir PROJECT.md et http://x.fr/a.pdf' |
    (cd "$P" && sh scripts/accord.sh citer) > "$LOG" 2>&1
[ "$(sort -u "$LOG")" = 05_correspondances/c.md ] || echec "fichiers cités mal reconnus"
echo "OK - RC1 : racine refusée, fichiers cités reconnus"
grep -qx '@01_context/preferences.md' "$P/AGENTS.md" || echec "import des préférences absent"
printf '\n- T1.9 ajoutée.\n' > "$TMP/entree"
accord preparer CHANGELOG.md; cat "$TMP/entree" >> "$P/.myprojectos/accord/brouillon/CHANGELOG.md"
accord montrer; grep -q 'le journal cite T1.9' "$LOG" || echec "tâche absente non signalée par montrer"
accord preparer CHANGELOG.md TASKS.md
printf '%s\n' '- [ ] **T1.9** Appeler' >> "$P/.myprojectos/accord/brouillon/TASKS.md"
accord montrer; if grep -q 'le journal cite' "$LOG"; then echec "tâche de la même proposition signalée"; fi
accord abandonner
grep -v '^@01_context/preferences.md$' "$P/AGENTS.md" > "$TMP/a" && cp "$TMP/a" "$P/AGENTS.md"
sh "$REPO/scripts/init-project.sh" "$P" --update-method </dev/null > "$LOG" 2>&1 || echec "mise à jour RC1"
grep -qx '@01_context/preferences.md' "$LOG" || echec "fragment d'import non proposé"
echo "OK - RC1 : import généré et proposé, journal signalé par montrer"
echo "Écritures : tous les cas sont passés."
