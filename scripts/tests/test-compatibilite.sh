#!/bin/sh
# Compatibilité des projets existants (lot 2.5) : projets fictifs générés par les
# anciennes versions tirées de l'historique Git, puis mis à jour. Vérifie des
# fichiers et des commandes, pas la conversation. Aucun réseau.
# Les titres de fiche portent l’apostrophe typographique, voulue ici.
# shellcheck disable=SC1112,SC2015
set -eu
unset SANDBOX_RUNTIME # la maintenance est refusée en bac à sable (DEC-0068)
unset CLAUDECODE # sans client : la preuve de présentation est testée dans test-accueil.sh
REPO=$(CDPATH='' cd -- "$(dirname -- "$0")/../.." && pwd)
TMP=$(mktemp -d 2>/dev/null || mktemp -d -t myprojectos-compatibilite)
trap 'rm -rf "$TMP"' EXIT
trap 'exit 1' INT TERM
HOME="$TMP/home"
export HOME
mkdir "$HOME"
LOG="$TMP/log"
NON_TESTES=""
SKILL=98_configuration/skills/my-project-os
VERSION=$(head -n 1 "$REPO/VERSION")

echec() { echo "ÉCHEC : $1" >&2; [ ! -f "$LOG" ] || cat "$LOG" >&2; exit 1; }
lancer() { RC=0; "$@" </dev/null > "$LOG" 2>&1 || RC=$?; }
ok() { lancer "$@"; [ "$RC" -eq 0 ] || echec "code $RC : $*"; }
maj() { ok sh "$REPO/scripts/init-project.sh" "$@" --update-method; }

# Ancienne version extraite de l'historique ; absente, le cas est déclaré non testé.
base() {
    B="$TMP/base-$1"
    [ -d "$B" ] && return 0
    if ! git -C "$REPO" rev-parse -q --verify "$1^{commit}" >/dev/null 2>&1; then
        NON_TESTES="$NON_TESTES $1"
        echo "NON TESTÉ - $1 absent de l'historique"
        return 1
    fi
    mkdir "$B"
    git -C "$REPO" archive "$1" | tar x -C "$B"
}
ancien() { # <ref> <dossier> [options]
    _ref=$1; _dir=$2; shift 2
    base "$_ref" || return 1
    ok sh "$TMP/base-$_ref/scripts/init-project.sh" "$_dir" "$@"
}

# Tout le dossier : contenu, droits, liens et dossiers. 99_archive à part.
photo() {
    (cd "$1" && find . -path ./99_archive -prune -o -print | LC_ALL=C sort | while IFS= read -r _f; do
        if [ -L "$_f" ]; then printf '%s -> %s\n' "$_f" "$(readlink "$_f")"
        elif [ -d "$_f" ]; then printf '%s/\n' "$_f"
        else printf '%s %s %s\n' "$_f" "$(cksum < "$_f")" "$(ls -l "$_f" | cut -c1-10)"
        fi
    done)
}
tout() { photo "$1"; [ ! -d "$1/99_archive" ] || photo "$1/99_archive"; }

donnees() { # contenu fictif de la personne, réglages et refus compris
    mkdir -p "$1/01_context" "$1/03_documents" "$1/98_configuration/skills/outil-local" "$1/.myprojectos"
    printf '# Préférences de dialogue\n\n- Tutoyer.\n' > "$1/01_context/preferences.md"
    printf '# Contexte du projet\n\n- Signature : SIGN-TEMOIN.\n' > "$1/01_context/contexte.md"
    printf '# Style d’écriture\n\n## Courriers\n- Vouvoyer le destinataire.\n' > "$1/01_context/style-ecriture.md"
    printf 'piece fictive\n' > "$1/03_documents/piece.txt"
    printf 'name: outil-local\n' > "$1/98_configuration/skills/outil-local/SKILL.md"
    printf '\n- Règle propre au projet.\n' >> "$1/AGENTS.md"
    printf '\n- Refus : tableau externe pour ce projet.\n' >> "$1/PROGRESS.md"
    printf '\n### DEC-9001 — Décision fictive\n' >> "$1/DECISIONS.md"
    printf 'compaction-progres=0.36.0\n' >> "$1/.myprojectos/preferences"
    python3 - "$1/.claude/settings.json" <<'PY'
import json, sys
p = sys.argv[1]
c = json.load(open(p))
c["cle_inconnue"] = {"propre": "au projet"}
c.setdefault("permissions", {})["allow"] = ["Bash(echo temoin:*)"]
c["hooks"].setdefault("Stop", []).append({"matcher": "", "hooks": [{"type": "command", "command": "sh mon-hook-temoin.sh"}]})
json.dump(c, open(p, "w"), indent=4)
PY
}
reglages_claude() { # réglages personnels toujours présents
    for _m in cle_inconnue 'echo temoin' mon-hook-temoin.sh; do
        grep -q "$_m" "$1/.claude/settings.json" || echec "$2 : réglage Claude perdu : $_m"
    done
}

# Seuls ces chemins peuvent différer après une mise à jour.
permis() {
    {
        grep -v -e '^#' -e '^version=' "$1/.myprojectos/manifest"
        printf '%s\n' .myprojectos/manifest .claude/settings.json CLAUDE.md PROJECT.md \
            97_gouvernance/README.md 97_gouvernance/ .myprojectos/ \
            .claude/skills/my-project-os .agents/skills/my-project-os \
            .claude/skills/my-project-os/ .claude/skills/my-project-os/SKILL.md \
            .agents/ .agents/skills/ .claude/skills/ "$SKILL/" 98_configuration/ 98_configuration/skills/ \
            scripts/ .claude/hooks/ .claude/
    } | sed 's#^#./#'
}
seuls_permis() { # <avant> <après> <projet> <libellé>
    diff "$1" "$2" | sed -n 's/^[<>] //p' | sed 's/ -> .*//; s/ [0-9][0-9]* [0-9][0-9]* .*//' | LC_ALL=C sort -u > "$TMP/changes"
    permis "$3" > "$TMP/permis"
    _hors=$(grep -Fxv -f "$TMP/permis" "$TMP/changes" || true)
    [ -z "$_hors" ] || echec "$4 : changement hors liste : $_hors"
}

fonctions() { # fonctions des lots 2.1 à 2.4 sur le projet mis à jour
    _p=$1
    ok sh -c "cd '$_p' && sh scripts/check-project.sh --reglages ."
    grep -q 'Signature : SIGN-TEMOIN' "$LOG" && grep -q 'Vouvoyer le destinataire' "$LOG" || echec "$2 : réglages non relus"
    grep -q 'tableau externe' "$LOG" || echec "$2 : refus du projet perdu"
    ok sh -c "cd '$_p' && sh scripts/check-project.sh --fiches ."
    grep -qi 'contexte' "$LOG" || echec "$2 : fiches non listées"
    ok sh -c "cd '$_p' && sh scripts/check-project.sh --refus 'essai fictif' ."
    # DEC-0067 : montrer puis appliquer.
    ok sh -c "cd '$_p' && sh scripts/accord.sh montrer"
    _n=$(sed -n 's/^PROPOSITION \([0-9-]*\) .*/\1/p' "$LOG")
    ok sh -c "cd '$_p' && env -u CLAUDECODE sh scripts/accord.sh appliquer --attendu $_n"
    grep -q '^- Refus : essai fictif pour ce projet' "$_p/PROGRESS.md" || echec "$2 : refus non écrit"
    printf 'Objet : Essai\n' > "$_p/essai.txt"
    ok sh -c "cd '$_p' && sh scripts/apercu-document.sh --source essai.txt --tout --sortie essai.html"
    grep -q 'Essai' "$_p/essai.html" || echec "$2 : aperçu vide"
    for _m in '^## Règles venues d’un autre projet' 'retir'; do
        grep -qi "$_m" "$_p/$SKILL/personnalisation.md" || echec "$2 : consigne « $_m » absente"
    done
    for _g in .claude .agents; do cmp -s "$_p/$_g/skills/my-project-os/SKILL.md" "$REPO/templates/skills/my-project-os/SKILL.md" || echec "$2 : skill $_g périmée"; done
}

# --- Matrice : versions × types × Knowledge -----------------------------------
cas() { # <ref> <nom> <fiches:1|0> [options]
    ref=$1; nom=$2; avec=$3; shift 3
    P="$TMP/m/$ref-$nom"
    ancien "$ref" "$P" "$@" || return 0
    if [ "$avec" -eq 1 ]; then donnees "$P"; fi
    cp -RP "$P" "$TMP/avant"
    photo "$P" > "$TMP/a"; tout "$P" > "$TMP/ta"
    ok sh "$REPO/scripts/init-project.sh" "$P" --apercu
    tout "$P" | cmp -s - "$TMP/ta" || echec "$ref $nom : l'aperçu a écrit"
    grep -q "rien n'est écrit" "$LOG" || echec "$ref $nom : aperçu non annoncé"
    maj "$P"
    photo "$P" > "$TMP/b"
    seuls_permis "$TMP/a" "$TMP/b" "$P" "$ref $nom"
    grep -v '^version_methode:' "$TMP/avant/PROJECT.md" | cmp -s - "$(grep -v '^version_methode:' "$P/PROJECT.md" > "$TMP/pm"; echo "$TMP/pm")" || echec "$ref $nom : PROJECT.md modifié au-delà de la version"

    # Comparaison avec un projet neuf du même type.
    N="$TMP/neuf/$ref-$nom"
    ok sh "$REPO/scripts/init-project.sh" "$N" "$@"
    for _a in $(grep -v -e '^#' -e '^version=' "$N/.myprojectos/manifest"); do
        # Le garde-fou Git n'est pas ajouté à un projet qui ne l'avait pas.
        if [ "$_a" = .claude/hooks/hook-pre-git.sh ] && [ ! -e "$TMP/avant/$_a" ]; then continue; fi
        cmp -s "$N/$_a" "$P/$_a" || echec "$ref $nom : $_a diffère du projet neuf"
        grep -Fxq "$_a" "$P/.myprojectos/manifest" || echec "$ref $nom : $_a hors manifest"
    done

    # Seconde mise à jour : aucun effet, sauvegarde comprise.
    tout "$P" > "$TMP/c"
    maj "$P"
    grep -q 'déjà à jour' "$LOG" || echec "$ref $nom : seconde passe non reconnue"
    tout "$P" | cmp -s - "$TMP/c" || echec "$ref $nom : seconde passe avec effet"

    # Retour arrière réel, puis nouvelle mise à jour.
    _s=$(ls -d "$P"/99_archive/methode-avant-v*)
    ok sh -c "cd '$P' && sh '${_s#"$P"/}/RESTAURATION.sh'"
    photo "$P" | cmp -s - "$TMP/a" || { photo "$P" | diff "$TMP/a" - >&2 || true; echec "$ref $nom : retour arrière incomplet"; }
    maj "$P"

    if [ "$avec" -eq 1 ]; then reglages_claude "$P" "$ref $nom"; fi
    lancer sh "$P/scripts/check-project.sh" "$P"
    [ "$RC" -eq 0 ] || echec "$ref $nom : bloquant après mise à jour"
    if [ "$avec" -eq 1 ]; then
        fonctions "$P" "$ref $nom"
    else
        if grep -qi 'personnalisation introuvable\|01_context' "$LOG"; then echec "$ref $nom : fiche absente signalée"; fi
        [ ! -d "$P/01_context" ] || echec "$ref $nom : 01_context créé d'office"
    fi
    rm -rf "$TMP/avant"
    echo "OK - $ref $nom"
}
mkdir "$TMP/m" "$TMP/neuf"
for k in '' --knowledge; do
    cas v0.36.0 "Core$k" 1 $k
    cas v0.36.0 "Life$k" 1 --life $k
    cas v0.36.0 "Code$k" 1 --code $k
    cas v0.36.0 "Hybrid$k" 1 --life --code $k
done
cas v0.36.0 "Core-vierge" 0
cas v0.36.0 "Hybrid-vierge" 0 --life --code --knowledge
# 63e65a5 = 0.35.0, 58c0699 = 0.34.1 ; v0.4.0 précède le manifest.
for ref in 63e65a5 58c0699 v0.34.0 v0.28.0 v0.4.0; do
    cas "$ref" Core 0
    cas "$ref" Hybrid 1 --life --code --knowledge
done

# --- Configuration partielle : une seule fiche --------------------------------
if ancien v0.36.0 "$TMP/Partiel" --life; then
    P="$TMP/Partiel"; mkdir -p "$P/01_context"
    printf '# Préférences de dialogue\n\n- Tutoyer.\n' > "$P/01_context/preferences.md"
    a=$(cksum < "$P/01_context/preferences.md")
    maj "$P"
    [ "$a" = "$(cksum < "$P/01_context/preferences.md")" ] || echec "partiel : fiche modifiée"
    [ "$(ls -A "$P/01_context")" = preferences.md ] || echec "partiel : fiche créée d'office"
    ok sh -c "cd '$P' && sh scripts/check-project.sh --reglages ."
    grep -q 'Tutoyer' "$LOG" || echec "partiel : réglage non relu"
    lancer sh "$P/scripts/check-project.sh" "$P"
    [ "$RC" -eq 0 ] || echec "partiel : bloquant"
    if grep -Eq '(contexte|style-ecriture|identite-visuelle)\.md|personnalisation introuvable' "$LOG"; then echec "partiel : fiche absente signalée"; fi
    echo "OK - une seule fiche : les autres ni créées ni signalées"
fi

# --- Aperçu par install.sh, comme le prescrit la skill ------------------------
if ancien v0.36.0 "$TMP/Distant"; then
    D="$TMP/depot"; mkdir "$D"
    cp -R "$REPO/VERSION" "$REPO/install.sh" "$REPO/scripts" "$REPO/templates" "$D/"
    (cd "$D" && git init -q && git add -A && git -c user.name=essai -c user.email=essai@exemple.invalid commit -qm essai)
    tout "$TMP/Distant" > "$TMP/a"
    RC=0; MYPROJECTOS_REPO_URL="file://$D" sh -s -- "$TMP/Distant" --apercu < "$REPO/install.sh" > "$LOG" 2>&1 || RC=$?
    [ "$RC" -eq 0 ] || echec "install.sh --apercu : code $RC"
    tout "$TMP/Distant" | cmp -s - "$TMP/a" || echec "install.sh --apercu a écrit"
    grep -q "rien n'est écrit" "$LOG" || echec "install.sh --apercu : aperçu absent"
    if grep -q 'MyProjectOS installé\|^Fait\.\|Greffe terminée' "$LOG"; then echec "install.sh --apercu annonce une installation"; fi
    echo "OK - install.sh --apercu : code 0, rien d'écrit, aucune installation annoncée"
fi

# --- Accueil et clôture depuis la 0.36.0 --------------------------------------
cadrer() {
    sed -e 's/^- \*\*Accueil\*\* — .*/- **Accueil** — création | rapide | Relire le cadrage./' \
        -e 's/^prochaine_action: .*/prochaine_action: T1.1 relire le courrier./' "$1/PROGRESS.md" |
        awk '/^## (Objectif du projet|État actuel)$/ { print; print "\nCourrier à relire avant envoi."; saut = 1; next }
             /^(## |<!-- )/ { if (saut) print ""; saut = 0 }
             !saut' > "$TMP/p" && cat "$TMP/p" > "$1/PROGRESS.md"
    printf -- '---\nprojet: Cloture\ntype: Core\nversion_methode: 0.36.0\n---\n\n## Pourquoi ce projet existe\nObtenir une réponse.\n\n## Périmètre\nUn courrier.\n\n## Critères de réussite\nLa demande est claire.\n' > "$1/PROJECT.md"
    printf '# TASKS\n\n## En cours\n\n- [ ] **T1.1** Relire le courrier. Critère de réussite : la demande est claire.\n' > "$1/TASKS.md"
}
clore() { _p=$1; shift; lancer sh "$_p/scripts/close-onboarding.sh" "$@" "$_p"; }
empreinte() { sed -n 's/.*--attendu \([^ ]*\) .*/\1/p' "$LOG"; }
if ancien v0.36.0 "$TMP/Accueil"; then
    A="$TMP/Accueil"; cadrer "$A"
    cp -RP "$A" "$TMP/Termine"; cp -RP "$A" "$TMP/Accord"; cp -RP "$A" "$TMP/Modifie"
    maj "$A"
    clore "$A" --check; [ "$RC" -eq 0 ] || echec "accueil en cours : --check"
    clore "$A" --pause "Relire le courrier."; [ "$RC" -eq 0 ] || echec "accueil en cours : pause"
    # DEC-0067 : préparée, montrée, puis appliquée.
    _n=$( (cd "$A" && sh scripts/accord.sh montrer) 2>&1 | sed -n 's/^PROPOSITION \([0-9-]*\) .*/\1/p')
    (cd "$A" && env -u CLAUDECODE sh scripts/accord.sh appliquer --attendu "$_n") > "$LOG" 2>&1 || echec "accueil en cours : pause non appliquée"
    maj "$A"
    grep -q '^- \*\*Accueil\*\* — création | rapide | Relire le courrier\.' "$A/PROGRESS.md" || echec "pause perdue"

    T="$TMP/Termine"
    clore "$T" --check; clore "$T" --apply --attendu "$(empreinte)"; [ "$RC" -eq 0 ] || echec "clôture en 0.36.0"
    a=$(cksum < "$T/PROGRESS.md"; cksum < "$T/CHANGELOG.md")
    maj "$T"
    [ "$a" = "$(cksum < "$T/PROGRESS.md"; cksum < "$T/CHANGELOG.md")" ] || echec "accueil terminé rouvert"
    clore "$T" --check
    [ "$RC" -eq 3 ] || grep -q '^DEJA_CLOTURE' "$LOG" || echec "accueil terminé non reconnu"
    [ "$a" = "$(cksum < "$T/PROGRESS.md"; cksum < "$T/CHANGELOG.md")" ] || echec "accueil terminé modifié"

    # Accord donné sous l'ancienne version, fichiers modifiés depuis : refusé.
    C="$TMP/Modifie"
    clore "$C" --check; e=$(empreinte)
    maj "$C"
    printf '\n## Références de personnalisation\n\n- [Contexte](01_context/contexte.md)\n' >> "$C/PROJECT.md"
    mkdir -p "$C/01_context"; printf '# Contexte du projet\n\n- Rôle : témoin.\n' > "$C/01_context/contexte.md"
    clore "$C" --apply --attendu "$e"; [ "$RC" -eq 2 ] || echec "ancien accord accepté après ajout d'une fiche"
    # Sans autre modification, la ligne version_methode change l'empreinte :
    # un accord antérieur à la mise à jour ne passe pas, il faut relire.
    C="$TMP/Accord"
    clore "$C" --check; e=$(empreinte)
    maj "$C"
    clore "$C" --apply --attendu "$e"; [ "$RC" -eq 2 ] || echec "accord antérieur à la mise à jour accepté"
    cp -RP "$C" "$TMP/Accord-controle"
    clore "$C" --check; clore "$C" --apply --attendu "$(empreinte)"; [ "$RC" -eq 0 ] || echec "clôture après relecture"
    C="$TMP/Accord-controle"
    sed 's/^Courrier à relire avant envoi\./Cadrage en attente de validation./' "$C/PROGRESS.md" > "$TMP/p" && cat "$TMP/p" > "$C/PROGRESS.md"
    clore "$C" --check; [ "$RC" -eq 2 ] || echec "nouveaux contrôles non appliqués"
    echo "OK - accueil en cours, en pause, terminé ; ancien accord"
fi

# --- AGENTS.md antérieur ------------------------------------------------------
if ancien v0.36.0 "$TMP/Agents"; then
    P="$TMP/Agents"
    a=$(cksum < "$P/AGENTS.md")
    ok sh "$REPO/scripts/init-project.sh" "$P" --apercu
    grep -q '^## Personnalisation (facultative)' "$LOG" && grep -q '^\*\*Premier accueil\*\*.*--pause' "$LOG" || echec "fragment non proposé"
    cp -RP "$P" "$TMP/Agents-refus"
    maj "$P"
    [ "$a" = "$(cksum < "$P/AGENTS.md")" ] || echec "AGENTS.md réécrit"
    # Fragment ajouté (après accord) : plus rien à proposer.
    sed -n '/^--- paragraphe/,/^--- fin du fragment/p' "$LOG" | grep -v '^--- ' >> "$P/AGENTS.md"
    maj "$P"
    if grep -q 'AGENTS.md antérieur' "$LOG"; then echec "fragment reproposé après ajout"; fi
    R="$TMP/Agents-refus"
    ok sh -c "cd '$R' && sh '$REPO/scripts/check-project.sh' --refus 'compléter AGENTS.md' ."
    maj "$R"
    grep -q 'complément refusé' "$LOG" || echec "refus non respecté"
    if grep -q '^## Personnalisation' "$LOG"; then echec "fragment affiché malgré le refus"; fi
    echo "OK - AGENTS.md antérieur signalé, fragment exact, refus respecté"
fi

# --- Fichiers propres au projet, homonymes ------------------------------------
LOCAUX="VERSION scripts/sujet.sh scripts/sync-progress.sh scripts/check-secrets.sh scripts/close-onboarding.sh scripts/apercu-document.sh .claude/hooks/hook-pre-git.sh $SKILL/accueil.md $SKILL/personnalisation.md"
if ancien v0.36.0 "$TMP/Homonymes" --code; then
    P="$TMP/Homonymes"
    mkdir -p "$P/$SKILL"
    for f in $LOCAUX; do printf 'contenu propre au projet\n' > "$P/$f"; done
    for f in $LOCAUX; do cksum "$P/$f"; done > "$TMP/h"
    for m in --apercu --update-method --into-existing --update-method; do
        ok sh "$REPO/scripts/init-project.sh" "$P" --code "$m"
        for f in $LOCAUX; do cksum "$P/$f"; done | cmp -s - "$TMP/h" || echec "homonyme modifié ($m)"
    done
    for f in $LOCAUX; do
        if grep -Fxq "$f" "$P/.myprojectos/manifest"; then echec "homonyme au manifest : $f"; fi
    done
    lancer sh "$P/scripts/check-project.sh" "$P"
    if grep -q 'version_methode\|VERSION' "$LOG" && grep -q '\[!\].*VERSION' "$LOG"; then echec "VERSION du projet signalé"; fi
    echo "OK - homonymes conservés, hors manifest"
fi

# --- Liens symboliques --------------------------------------------------------
if ancien v0.36.0 "$TMP/Liens"; then
    mkdir "$TMP/dehors"
    printf 'fichier voisin\n' > "$TMP/dehors/sujet.sh"
    cp -RP "$TMP/Liens" "$TMP/Lien-fichier"
    ln -sf "$TMP/dehors/sujet.sh" "$TMP/Lien-fichier/scripts/sujet.sh"
    maj "$TMP/Lien-fichier"
    [ "$(cat "$TMP/dehors/sujet.sh")" = 'fichier voisin' ] && [ -L "$TMP/Lien-fichier/scripts/sujet.sh" ] || echec "écriture à travers un lien de fichier"
    for d in scripts .claude/hooks "$SKILL" .myprojectos 99_archive; do
        P="$TMP/Lien-dossier"; rm -rf "$P" "$TMP/dehors/d"; cp -RP "$TMP/Liens" "$P"
        mkdir -p "$P/$d"; mv "$P/$d" "$TMP/dehors/d"; ln -s "$TMP/dehors/d" "$P/$d"
        tout "$P" > "$TMP/a"; photo "$TMP/dehors/d" > "$TMP/d"
        lancer sh "$REPO/scripts/init-project.sh" "$P" --update-method
        [ "$RC" -eq 1 ] || echec "lien sortant $d : code $RC"
        tout "$P" | cmp -s - "$TMP/a" && photo "$TMP/dehors/d" | cmp -s - "$TMP/d" || echec "lien sortant $d : écriture"
    done
    # Lien de skill dirigé ailleurs : conservé et signalé.
    P="$TMP/Lien-skill"; cp -RP "$TMP/Liens" "$P"
    rm "$P/.claude/skills/my-project-os"; ln -s "$TMP/dehors" "$P/.claude/skills/my-project-os"
    maj "$P"
    [ "$(readlink "$P/.claude/skills/my-project-os")" = "$TMP/dehors" ] || echec "lien de skill remplacé"
    grep -q 'ne mène pas à la source' "$LOG" || echec "lien de skill non signalé"
    echo "OK - liens : rien d'écrit hors du projet"
fi

# --- Interruption et sauvegardes ----------------------------------------------
if ancien v0.28.0 "$TMP/Interrompu"; then
    P="$TMP/Interrompu"
    # Lien déjà posé, ancien manifest encore là.
    mkdir -p "$P/$SKILL"; cp "$REPO/templates/skills/my-project-os/SKILL.md" "$P/$SKILL/"
    rm -rf "$P/.claude/skills/my-project-os"; ln -s "../../$SKILL" "$P/.claude/skills/my-project-os"
    cp "$P/.myprojectos/manifest" "$TMP/manifest"; cp "$P/scripts/check-project.sh" "$TMP/original"
    maj "$P"
    [ -s "$P/$SKILL/SKILL.md" ] || echec "source de la skill supprimée à travers le lien"
    cp "$TMP/manifest" "$P/.myprojectos/manifest"
    maj "$P"
    cmp -s "$TMP/original" "$P/99_archive/methode-avant-v0.28.0/scripts/check-project.sh" || echec "première sauvegarde réécrite"
    [ -d "$P/99_archive/methode-avant-v0.28.0-2" ] || echec "pas de seconde sauvegarde"
    echo "OK - relance après interruption, sauvegarde intacte"
fi

# --- Ancienne copie de skill modifiée, garde-fou Git, refus lié à la version ---
if ancien v0.4.0 "$TMP/Copie"; then
    P="$TMP/Copie"; printf '\nAjout personnel.\n' >> "$P/.claude/skills/my-project-os/SKILL.md"
    ok sh "$REPO/scripts/init-project.sh" "$P" --apercu
    grep -q 'retrait *.claude/skills/my-project-os/SKILL.md' "$LOG" || echec "retrait non annoncé"
    maj "$P"
    grep -q 'Ajout personnel' "$P/99_archive/methode-avant-v0.4.0/.claude/skills/my-project-os/SKILL.md" || echec "copie personnalisée non sauvegardée"
    [ -L "$P/.claude/skills/my-project-os" ] || echec "copie masquante laissée"
    echo "OK - ancienne copie de skill sauvegardée puis remplacée par le lien"
fi
if ancien v0.36.0 "$TMP/Git" --code; then
    P="$TMP/Git"; printf '# ancienne logique\n' >> "$P/.claude/hooks/hook-pre-git.sh"
    printf 'contenu propre\n' > "$P/CLAUDE.md"
    ok sh -c "cd '$P' && sh scripts/check-project.sh --socle-refus ."
    lancer sh "$P/scripts/check-project.sh" --socle "$P"; [ "$RC" -eq 3 ] || echec "refus lié à la version non posé"
    maj "$P"
    cmp -s "$REPO/scripts/hooks/hook-pre-git.sh" "$P/.claude/hooks/hook-pre-git.sh" || echec "garde-fou Git non rafraîchi"
    lancer sh "$P/scripts/check-project.sh" --socle "$P"; [ "$RC" -eq 2 ] || echec "refus d'une ancienne version encore actif"
    [ "$(cat "$P/CLAUDE.md")" = 'contenu propre' ] || echec "CLAUDE.md réécrit"
    echo "OK - garde-fou Git rafraîchi, refus lié à la version expiré"
fi

if [ -n "$NON_TESTES" ]; then
    echo "Compatibilité v$VERSION : cas exécutés réussis, NON TESTÉ :$NON_TESTES"
    exit 1
fi
echo "Compatibilité v$VERSION : tous les cas sont passés."
