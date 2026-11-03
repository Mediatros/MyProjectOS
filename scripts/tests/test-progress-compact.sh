#!/bin/sh
# test-progress-compact.sh — teste les contrôles de PROGRESS.md compact (DEC-0057) :
# budget en octets hors bloc projeté, lignes barrées, tâche cochée encore citée,
# mode rapide --progres et refus, consignation par CHANGELOG.md dans check-iteration.sh.
# POSIX sh. Rejoué en CI.
# shellcheck disable=SC2034 # $OUT est lu dans la chaîne évaluée par check.
set -u

REPO=$(CDPATH='' cd -- "$(dirname -- "$0")/../.." && pwd)
TMPDIR=$(mktemp -d 2>/dev/null || mktemp -d -t myprojectos-progres)
cleanup() { rm -rf "$TMPDIR"; }
trap cleanup EXIT INT TERM

P="$TMPDIR/p-progres"
TOTAL=0
FAIL=0

check() {
    # check <libellé> <commande shell évaluée>
    TOTAL=$((TOTAL + 1))
    if eval "$2" >/dev/null 2>&1; then
        echo "OK - $1"
    else
        echo "ECHEC - $1"
        FAIL=$((FAIL + 1))
    fi
}

progres() { sh "$P/scripts/check-project.sh" --progres "$P" 2>/dev/null; }
code() { progres >/dev/null; echo $?; }
ecrit() {
    # ecrit <contenu de Travail en cours> : PROGRESS.md minimal, frontmatter à jour.
    {
        printf -- '---\nderniere_maj: %s\nprochaine_action: suite\n---\n\n# PROGRESS.md\n\n## Travail en cours\n\n' "$(date +%Y-%m-%d)"
        printf '%s\n' "$1"
        printf '\n## Références utiles\n\n- T2.2 citée ici, hors section contrôlée\n'
    } > "$P/PROGRESS.md"
}
remplit() {
    # remplit <fichier> <octets> : ajoute des lignes jusqu'à la taille demandée.
    awk -v n="$2" 'BEGIN { for (i = 0; i < n; i += 100) printf "%099d\n", i }' >> "$1"
}

sh "$REPO/scripts/init-project.sh" "$P" >/dev/null 2>&1

check "projet neuf : --progres rend 0" "test \"\$(code)\" = 0"
check "projet neuf : contrôle complet sans avertissement de cette section" "! sh '$P/scripts/check-project.sh' '$P' 2>/dev/null | awk '/^PROGRESS.md compact/{s=1;next} /^[^ ]/{s=0} s' | grep -q '\[!\]'"

ecrit "- rien"
remplit "$P/PROGRESS.md" 19000
check "19 Ko : sous le budget, code 0" "test \"\$(code)\" = 0"
remplit "$P/PROGRESS.md" 2000
check "21 Ko sans sujets : budget signalé, code 2" "test \"\$(code)\" = 2 && progres | grep -q 'budget 20000'"
sh "$P/scripts/check-project.sh" "$P" >"$TMPDIR/complet.txt" 2>/dev/null
RC=$?
check "contrôle complet : le budget reste un avertissement" "grep -q 'budget 20000' '$TMPDIR/complet.txt' && ! grep -q '\[X\].*PROGRESS' '$TMPDIR/complet.txt'"
check "contrôle complet : code de sortie inchangé (rc=$RC, pas de bloquant ajouté)" "test '$RC' = 0"

ecrit "- rien"
{
    echo "<!-- sujets:debut -->"
    remplit /dev/stdout 30000
    echo "<!-- sujets:fin -->"
} >> "$P/PROGRESS.md"
check "bloc projeté exclu du budget" "test \"\$(code)\" = 0"

ecrit "- ~~fait~~"
check "ligne barrée signalée" "test \"\$(code)\" = 2 && progres | grep -q 'barrée'"

cat > "$P/TASKS.md" <<'EOF'
# TASKS.md
- [x] **T-CLOSE-1** finie
- [x] **T2.2** finie
- [ ] **T2.23** ouverte
  - [X] T3.1 finie, sans gras
EOF
ecrit "- T2.23 en cours"
check "tâche ouverte citée, identifiant proche d'une close : silence (T2.2 / T2.23)" "test \"\$(code)\" = 0"
ecrit "- **T-CLOSE-1** : à arbitrer."
check "tâche close citée sous Travail en cours : signalée" "progres | grep -q 'T-CLOSE-1'"
ecrit "- suite de T3.1, puis T2.2."
check "tâche close sans gras et point final : signalées" "progres | grep -q 'T3.1' && progres | grep -q 'T2.2'"
ecrit "- rien"
check "tâche close citée hors section contrôlée : silence" "test \"\$(code)\" = 0"

ecrit "- rien"
awk '$0 == "prochaine_action: suite" { print "prochaine_action:"; print "  - \"T-CLOSE-1 : à traiter\""; next } { print }' "$P/PROGRESS.md" > "$P/P.tmp" && mv "$P/P.tmp" "$P/PROGRESS.md"
check "tâche close citée dans un en-tête en liste : signalée" "progres | grep -q 'T-CLOSE-1'"

ecrit "- ~~fait~~"
sh "$P/scripts/check-project.sh" --progres-refus "$P" >/dev/null 2>&1
check "--progres-refus : code 3 à la version installée" "test \"\$(code)\" = 3"
echo "alignement-socle-agent=0.0.1" >> "$P/.myprojectos/preferences"
sh "$P/scripts/check-project.sh" --progres-refus "$P" >/dev/null 2>&1
check "--progres-refus répété : une seule ligne, autres préférences gardées" "test \"\$(grep -c '^compaction-progres=' '$P/.myprojectos/preferences')\" = 1 && grep -q '^alignement-socle-agent=0.0.1' '$P/.myprojectos/preferences'"
sed -i.bak 's/^compaction-progres=.*/compaction-progres=0.0.1/' "$P/.myprojectos/preferences"
check "refus d'une version antérieure : la proposition revient, code 2" "test \"\$(code)\" = 2"

# check-iteration.sh : la consignation par CHANGELOG.md suffit.
I="$TMPDIR/p-iter"
sh "$REPO/scripts/init-project.sh" "$I" >/dev/null 2>&1
git -C "$I" init -q 2>/dev/null
git -C "$I" add -A >/dev/null 2>&1
git -C "$I" -c user.name=t -c user.email=t@example.invalid commit -qm "init" >/dev/null 2>&1
sed "s/^derniere_maj:.*/derniere_maj: $(date +%Y-%m-%d)/" "$I/PROGRESS.md" > "$I/P.tmp" && mv "$I/P.tmp" "$I/PROGRESS.md"
git -C "$I" add PROGRESS.md >/dev/null 2>&1
git -C "$I" -c user.name=t -c user.email=t@example.invalid commit -qm "maj" >/dev/null 2>&1
echo "v1" > "$I/ancien.txt"
echo "- ancien.txt créé" >> "$I/CHANGELOG.md"
git -C "$I" add -A >/dev/null 2>&1
git -C "$I" -c user.name=t -c user.email=t@example.invalid commit -qm "ancien" >/dev/null 2>&1
echo "v2" > "$I/ancien.txt"
check "check-iteration : mention ancienne dans CHANGELOG.md, le changement reste bloquant" "sh '$I/scripts/check-iteration.sh' '$I' | grep -q 'ancien.txt modifié'"
git -C "$I" checkout -q -- ancien.txt
echo "x" > "$I/fichier-nouveau.txt"
check "check-iteration : fichier cité nulle part, bloquant" "! sh '$I/scripts/check-iteration.sh' '$I'"
echo "- fichier-nouveau.txt ajouté" >> "$I/CHANGELOG.md"
OUT=$(sh "$I/scripts/check-iteration.sh" "$I" 2>/dev/null)
check "check-iteration : fichier consigné dans CHANGELOG.md, plus de blocage sur lui" "! printf '%s' \"\$OUT\" | grep -q 'fichier-nouveau.txt modifié'"

echo ""
echo "$((TOTAL - FAIL))/$TOTAL cas passés"
[ "$FAIL" -eq 0 ]
