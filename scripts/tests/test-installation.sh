#!/bin/sh
# Créations et greffes dans des dossiers jetables, sans accès réseau.
set -eu
unset SANDBOX_RUNTIME # la maintenance est refusée en bac à sable (DEC-0068)
unset CLAUDECODE # sans client : la preuve de présentation est testée dans test-accueil.sh
REPO=$(CDPATH='' cd -- "$(dirname -- "$0")/../.." && pwd)
TMP=$(mktemp -d 2>/dev/null || mktemp -d -t myprojectos-installation)
trap 'rm -rf "$TMP"' EXIT
trap 'exit 1' INT TERM
# Une copie de skill personnelle sur la machine de test ne doit pas fausser les résultats.
HOME="$TMP/home"
mkdir "$HOME"
export HOME

init_project() {
    sh "$REPO/scripts/init-project.sh" "$@" > "$TMP/init.log" 2>&1 || {
        cat "$TMP/init.log" >&2
        exit 1
    }
}

assert_type() {
    for doc in PROJECT PROGRESS; do
        awk -v t="$2" 'NR == 1 {next} /^---$/ {exit} /^type:/ {n++; if ($0 == "type: " t) ok++}
            END {exit !(n == 1 && ok == 1)}' "$1/$doc.md" || {
            echo "ÉCHEC : $doc.md, type attendu $2" >&2
            exit 1
        }
    done
    sh "$1/scripts/check-project.sh" "$1" > "$TMP/check.log" || { cat "$TMP/check.log"; exit 1; }
    if grep -F '[!]' "$TMP/check.log" | grep -v 'SUJETS.md présent mais resté en gabarit'; then
        exit 1
    fi
    echo "OK - $(basename "$1") : $2"
}

snapshot() {
    (cd "$1" && find . -print && find . -type f -exec cksum {} +) | LC_ALL=C sort
}

refuse_merge() {
    snapshot "$1" > "$TMP/before"
    rc=0
    sh "$REPO/scripts/init-project.sh" "$@" --into-existing > "$TMP/init.log" 2>&1 || rc=$?
    snapshot "$1" > "$TMP/after"
    test "$rc" -eq 1 && grep -q 'Greffe arrêtée' "$TMP/init.log" && cmp "$TMP/before" "$TMP/after" || {
        cat "$TMP/init.log" >&2
        exit 1
    }
    echo "OK - refus avant écriture ($*)"
}

for t in Core Life Code Hybrid; do
    case "$t" in
        Core) set -- ;;
        Life) set -- --life ;;
        Code) set -- --code ;;
        Hybrid) set -- --life --code --knowledge ;;
    esac
    init_project "$TMP/$t" "$@"
    assert_type "$TMP/$t" "$t"
done
test -f "$TMP/Hybrid/docs/INDEX.md"

p="$TMP/Dossier existant"
mkdir "$p"
printf 'note privée\n' > "$p/notes.md"
init_project "$p" --into-existing --life
assert_type "$p" Life
grep -qx 'note privée' "$p/notes.md"

p="$TMP/Core"
refuse_merge "$p" --life
grep -q Core "$TMP/init.log" && grep -q Life "$TMP/init.log" || exit 1
refuse_merge "$TMP/Life" --code
grep -q Hybrid "$TMP/init.log"
refuse_merge "$TMP/Code" --life

# Après validation du changement de type par le porteur du projet.
for doc in PROJECT PROGRESS; do
    sed 's/^type: Core$/type: Life/' "$p/$doc.md" > "$TMP/new"
    mv "$TMP/new" "$p/$doc.md"
done
printf 'Texte à conserver\n' >> "$p/PROGRESS.md"
init_project "$p" --into-existing --life
assert_type "$p" Life
grep -qx 'Texte à conserver' "$p/PROGRESS.md"
test -f "$p/PREUVES.md"

# Ancien PROGRESS sans en-tête, type hérité et aucune confusion avec le corps.
printf '# Notes\ntype: Code\n' > "$p/PROGRESS.md"
init_project "$p" --into-existing
assert_type "$p" Life
grep -qx 'type: Code' "$p/PROGRESS.md"
cp "$p/PROGRESS.md" "$TMP/valid"
for t in 'Core | Life | Code | Hybrid' 'Code' ''; do
    sed "1,8s/^type: Life$/type: $t/" "$TMP/valid" > "$p/PROGRESS.md"
    sh "$p/scripts/check-project.sh" "$p" > "$TMP/check.log"
    grep -q '\[!\].*PROGRESS.md.*type' "$TMP/check.log"
    refuse_merge "$p" --life
done

# Cas historique où le contrôle voyait Core malgré un jeu complet de registres.
for doc in PROJECT PROGRESS; do
    cp "$TMP/Life/$doc.md" "$p/$doc.md"
    sed 's/^type: Life$/type: Core/' "$p/$doc.md" > "$TMP/new"
    mv "$TMP/new" "$p/$doc.md"
done
sh "$p/scripts/check-project.sh" "$p" > "$TMP/check.log"
grep -q '\[!\].*Life.*Core' "$TMP/check.log"
echo "OK - registres Life présents sous Core"

# Le type de PROJECT.md doit être lu dans son en-tête, jamais dans le texte.
printf '%s\n' '---' 'projet: Ancien' '---' 'type: Hybrid' > "$p/PROJECT.md"
sh "$p/scripts/check-project.sh" "$p" > "$TMP/check.log"
grep -q '\[!\].*PROJECT.md.*type' "$TMP/check.log"
refuse_merge "$p" --life

# Knowledge seul conserve le type du dossier, les flags ne retirent aucune extension.
init_project "$TMP/Code" --into-existing --knowledge
assert_type "$TMP/Code" Code
init_project "$TMP/Hybrid" --into-existing --life
assert_type "$TMP/Hybrid" Hybrid

# Les caractères spéciaux ne doivent pas être interprétés par sed.
p="$TMP/L'atelier R&D #1"
init_project "$p"
assert_type "$p" Core
grep -Fxq "projet: 'L''atelier R&D #1'" "$p/PROGRESS.md"
grep -Fxq "# PROJECT.md — L'atelier R&D #1" "$p/PROJECT.md"

# Une configuration illisible doit rester intacte, en greffe comme en mise à jour.
if command -v python3 >/dev/null 2>&1; then
    for invalid in '{"incomplet":' '[]' '{"hooks":{"PreToolUse":42}}'; do
        printf '%s\n' "$invalid" > "$p/.claude/settings.json"
        snapshot "$p" > "$TMP/before"
        for mode in --into-existing --update-method; do
            rc=0
            sh "$REPO/scripts/init-project.sh" "$p" "$mode" > "$TMP/init.log" 2>&1 || rc=$?
            test "$rc" -eq 1
            grep -q 'Fusion impossible' "$TMP/init.log"
            snapshot "$p" > "$TMP/after"
            cmp "$TMP/before" "$TMP/after"
        done
    done
    echo "OK - configuration invalide préservée"
fi
# Le contrôle distingue une installation de projet d’une copie personnelle masquante.
p="$TMP/Utilitaires"
init_project "$p"
for outil in redaction-humaine-fr courrier-manuscrit; do
    cp -R "$REPO/templates/skills/$outil" "$p/98_configuration/skills/"
    for agent in .claude .agents; do
        ln -s "../../98_configuration/skills/$outil" "$p/$agent/skills/$outil"
    done
    grep -q 'skills.external_dirs' "$p/98_configuration/skills/$outil/INSTALL.md"
    if grep -Fq '.codex/skills/' "$p/98_configuration/skills/$outil/INSTALL.md"; then exit 1; fi
done
assert_type "$p" Core
mkdir -p "$HOME/.claude/skills/courrier-manuscrit"
sh "$p/scripts/check-project.sh" "$p" > "$TMP/check.log"
grep -q '\[!\].*courrier-manuscrit.*copie personnelle' "$TMP/check.log"
# Mise à jour interrompue : jamais « cohérent », reprise ou retour sans perte.
M="$TMP/Maj"
init_project "$M"
M=$(CDPATH='' cd -- "$M" && pwd -P)
vieillir() {
    for f in .claude/hooks/hook-stop-progress.sh 98_configuration/skills/my-project-os/SKILL.md scripts/sujet.sh scripts/check-project.sh; do
        printf '\n# ancienne version\n' >> "$M/$f"
    done
    printf '0.36.0\n' > "$M/VERSION"
    sed 's/^version=.*/version=0.36.0/' "$M/.myprojectos/manifest" > "$TMP/m" && cp "$TMP/m" "$M/.myprojectos/manifest"
    sed 's/^version_methode:.*/version_methode: 0.36.0/' "$M/PROJECT.md" > "$TMP/m" && cp "$TMP/m" "$M/PROJECT.md"
}
etat() { (cd "$M" && find . -path ./99_archive -prune -o -type f -exec cksum {} + && find . -type l) | LC_ALL=C sort -k3; }
maj() { sh "$REPO/scripts/init-project.sh" "$M" --update-method > "$TMP/maj.log" 2>&1; }
echec() { echo "ÉCHEC : $1" >&2; cat "$TMP/maj.log" "$TMP/check.log" >&2; exit 1; }
vieillir
etat > "$TMP/avant"
for bloque in .claude/hooks/hook-stop-progress.sh .claude/hooks PROJECT.md; do
    droits=u+w
    chmod a-w "$M/$bloque"
    if maj; then echec "mise à jour malgré $bloque verrouillé"; fi
    chmod "$droits" "$M/$bloque"
    etat | cmp -s - "$TMP/avant" || echec "écriture avant l'arrêt ($bloque)"
done
[ ! -d "$M/99_archive" ] || echec "sauvegarde créée malgré le refus"
echo "OK - fichier ou dossier protégé : arrêt avant toute écriture"

# Coupures en cours d'application, simulées par cp ou mv défaillant.
mkdir "$TMP/panne"
for c in cp mv; do
    printf '#!/bin/sh\nfor a; do d=$a; done\n[ "$d" != "$PANNE" ] || exit 1\nexec %s "$@"\n' "$(command -v $c)" > "$TMP/panne/$c"
    chmod +x "$TMP/panne/$c"
done
cp -Rp "$M" "$TMP/Maj-origine"
for point in 98_configuration/skills/my-project-os/SKILL.md .claude/hooks/hook-stop-progress.sh VERSION PROJECT.md; do
    for issue in reprise retour; do
        rm -rf "$M"; cp -Rp "$TMP/Maj-origine" "$M"
        if (PANNE="$M/$point" PATH="$TMP/panne:$PATH" maj); then echec "coupure non simulée ($point)"; fi
        if sh "$M/scripts/check-project.sh" "$M" > "$TMP/check.log" 2>&1; then echec "état incomplet déclaré valide ($point)"; fi
        grep -q 'mise à jour interrompue' "$TMP/check.log" || echec "interruption non dite ($point)"
        if grep -q 'empreinte cohérente\|projet cohérent\|: cohérent' "$TMP/check.log"; then echec "diagnostic cohérent ($point)"; fi
        sauvegarde=$(sed -n 's/^sauvegarde=//p' "$M/.myprojectos/maj.encours")
        if [ "$issue" = reprise ]; then
            maj || echec "reprise ($point)"
            [ ! -e "$M/.myprojectos/maj.encours" ] || echec "marque restée"
            [ "$(find "$M/99_archive" -maxdepth 1 -name 'methode-avant-*' | wc -l | tr -d ' ')" = 1 ] || echec "seconde sauvegarde : retour vers un état incomplet"
            sh "$M/scripts/check-project.sh" "$M" > "$TMP/check.log" 2>&1 || echec "contrôle après reprise"
        fi
        (cd "$M" && sh "$sauvegarde/RESTAURATION.sh") > "$TMP/maj.log" 2>&1 || echec "retour ($point, $issue)"
        etat | cmp -s - "$TMP/avant" || echec "état initial non retrouvé ($point, $issue)"
    done
done
echo "OK - coupure à quatre points : détectée, reprise et retour à l'identique"

rm -rf "$M"; cp -Rp "$TMP/Maj-origine" "$M"
maj || echec "mise à jour"
sauvegarde=$(cd "$M" && ls -d 99_archive/methode-avant-v0.36.0)
if (cd "$M" && PANNE="VERSION" PATH="$TMP/panne:$PATH" sh "$sauvegarde/RESTAURATION.sh") > "$TMP/maj.log" 2>&1; then echec "coupure de restauration non simulée"; fi
if sh "$M/scripts/check-project.sh" "$M" > "$TMP/check.log" 2>&1; then echec "restauration incomplète déclarée valide"; fi
grep -q 'restauration interrompue' "$TMP/check.log" || echec "restauration interrompue non dite"
if maj; then echec "mise à jour sur restauration interrompue"; fi
(cd "$M" && sh "$sauvegarde/RESTAURATION.sh") > "$TMP/maj.log" 2>&1 || echec "restauration relancée"
etat | cmp -s - "$TMP/avant" || echec "état initial après restauration relancée"
echo "OK - restauration interrompue : détectée puis terminée"
echo "Installation : tous les cas sont passés."
