#!/bin/sh
# init-project.sh — pose un nouveau projet MyProjectOS.
# Usage : init-project.sh <chemin-projet> [--life] [--code] [--knowledge] [--into-existing] [--update-method [--apercu]] [--sync]
#   (aucun flag = Core seul ; --life + --code = Hybrid ; --knowledge = extension documentaire transverse)
#   --into-existing : greffe sur un projet déjà peuplé (ne pose que les fichiers manquants, n'écrase rien)
#   --update-method : rafraîchit uniquement les artefacts méthode d'un projet existant (hooks, skill,
#                     check-project.sh, check-update.sh, VERSION, empreinte version_methode), avec
#                     sauvegarde préalable dans 99_archive/. Le contenu du projet n'est jamais touché.
#   --apercu        : avec --update-method (implicite), liste les changements sans rien écrire
#   --sync          : met à jour la copie locale de MyProjectOS depuis GitHub avant de poser les fichiers
# POSIX sh.

set -eu

REPO=$(CDPATH='' cd -- "$(dirname -- "$0")/.." && pwd)
TODAY=$(date +%Y-%m-%d)
OS_VERSION=$(head -n 1 "$REPO/VERSION" 2>/dev/null | tr -d '[:space:]')
[ -n "$OS_VERSION" ] || OS_VERSION="0.0.0"

# --- Arguments ---------------------------------------------------------------
TARGET=""
WANT_LIFE=0
WANT_CODE=0
WANT_KNOWLEDGE=0
WANT_MERGE=0
WANT_SYNC=0
WANT_UPDATE=0
WANT_APERCU=0
for arg in "$@"; do
    case "$arg" in
        --life) WANT_LIFE=1 ;;
        --code) WANT_CODE=1 ;;
        --knowledge) WANT_KNOWLEDGE=1 ;;
        --into-existing|--merge) WANT_MERGE=1 ;;
        --update-method) WANT_UPDATE=1 ;;
        --apercu) WANT_APERCU=1; WANT_UPDATE=1 ;;
        --sync) WANT_SYNC=1 ;;
        -*) echo "Option inconnue : $arg" >&2; exit 1 ;;
        *) TARGET=$arg ;;
    esac
done

if [ -z "$TARGET" ]; then
    echo "Usage : $0 <chemin-projet> [--life] [--code] [--knowledge] [--into-existing] [--update-method [--apercu]] [--sync]" >&2
    exit 1
fi

# Chemin absolu obligatoire : copy_tree fait un cd dans le gabarit avant d'écrire
# dans "$TARGET", un chemin relatif écrirait donc dans le dépôt méthode lui-même.
case "$TARGET" in
    /*) ;;
    *) TARGET="$(pwd)/$TARGET" ;;
esac

# Une greffe peut compléter les extensions déclarées, jamais changer le type
# à l'insu de l'utilisateur. Lire uniquement les en-têtes avant toute écriture.
has_frontmatter() {
    head -n 1 "$1" | tr -d '\r' | grep -qx -- '---'
}

read_project_type() {
    awk '
        { sub(/\r$/, "") }
        NR == 1 { if ($0 != "---") exit; next }
        $0 == "---" { if (n == 1) print t; exit }
        /^type:/ { n++; sub(/^type:[[:space:]]*/, ""); sub(/[[:space:]]+$/, ""); t = $0 }
    ' "$1"
}

merge_type_error() {
    echo "Greffe arrêtée avant toute écriture dans le projet. $1" >&2
    echo "Faire confirmer le type (Core, Life, Code ou Hybrid), aligner le champ type: des en-têtes de PROJECT.md et PROGRESS.md existants, puis relancer la greffe." >&2
    exit 1
}

DECLARED_TYPE=""
if [ "$WANT_MERGE" -eq 1 ] && [ "$WANT_UPDATE" -eq 0 ]; then
    for _doc in PROJECT.md PROGRESS.md; do
        [ -f "$TARGET/$_doc" ] || continue
        # Un ancien PROGRESS sans en-tête en reçoit un dans copy_template.
        if [ "$_doc" = PROGRESS.md ] && ! has_frontmatter "$TARGET/$_doc"; then
            continue
        fi
        _decl=$(read_project_type "$TARGET/$_doc")
        case "$_decl" in
            Core|Life|Code|Hybrid) ;;
            *) merge_type_error "$_doc : type absent ou invalide (${_decl:-non renseigné})." ;;
        esac
        if [ -n "$DECLARED_TYPE" ] && [ "$DECLARED_TYPE" != "$_decl" ]; then
            merge_type_error "PROJECT.md indique $DECLARED_TYPE et PROGRESS.md indique $_decl."
        fi
        DECLARED_TYPE=$_decl
    done
    case "$DECLARED_TYPE" in Life|Hybrid) WANT_LIFE=1 ;; esac
    case "$DECLARED_TYPE" in Code|Hybrid) WANT_CODE=1 ;; esac
fi

if [ "$WANT_LIFE" -eq 1 ] && [ "$WANT_CODE" -eq 1 ]; then
    TYPE="Hybrid"
elif [ "$WANT_LIFE" -eq 1 ]; then
    TYPE="Life"
elif [ "$WANT_CODE" -eq 1 ]; then
    TYPE="Code"
else
    TYPE="Core"
fi

if [ -n "$DECLARED_TYPE" ] && [ "$TYPE" != "$DECLARED_TYPE" ]; then
    merge_type_error "Type déclaré : $DECLARED_TYPE. Avec les extensions demandées, le type deviendrait $TYPE."
fi

NAME=$(basename -- "$TARGET")
# Nom littéral dans le remplacement sed, y compris « R&D » et « Dossier #1 ».
SED_NAME=$(printf '%s\n' "$NAME" | sed 's/[\\&#]/\\&/g')
# En YAML, un dièse précédé d’une espace introduit un commentaire.
case "$NAME" in
    *'#'*|*': '*|[\&\*]*) HEADER_NAME="'$(printf '%s' "$SED_NAME" | sed "s/'/''/g")'" ;;
    *) HEADER_NAME=$SED_NAME ;;
esac

if [ "$WANT_MERGE" -eq 0 ] && [ "$WANT_UPDATE" -eq 0 ] && [ -e "$TARGET" ] && [ -n "$(ls -A "$TARGET" 2>/dev/null)" ]; then
    echo "Le dossier '$TARGET' existe déjà et n'est pas vide. Arrêt par sécurité." >&2
    echo "Pour greffer MyProjectOS sur un projet existant, relance avec --into-existing." >&2
    echo "Pour rafraîchir les artefacts méthode d'un projet déjà créé, relance avec --update-method." >&2
    exit 1
fi

if [ "$WANT_SYNC" -eq 1 ]; then
    echo "Synchronisation de MyProjectOS depuis GitHub..."
    if git -C "$REPO" pull --ff-only >/dev/null 2>&1; then
        OS_VERSION=$(head -n 1 "$REPO/VERSION" 2>/dev/null | tr -d '[:space:]')
        [ -n "$OS_VERSION" ] || OS_VERSION="0.0.0"
        echo "  copie locale à jour (version $OS_VERSION)"
    else
        echo "  pull impossible (réseau, auth ou modifs locales) : on continue avec la copie locale telle quelle." >&2
    fi
fi

# --- Artefacts méthode et manifest --------------------------------------------
# Le manifest liste les fichiers qui appartiennent à la méthode (remplaçables par
# --update-method), par opposition au contenu du projet (jamais touché).
MANIFEST_REL=".myprojectos/manifest"
ARTEFACTS=".claude/hooks/_lib.sh
.claude/hooks/hook-pre-write.sh
.claude/hooks/hook-stop-progress.sh
.claude/hooks/hook-post-progress.sh
98_configuration/skills/my-project-os/SKILL.md
98_configuration/skills/my-project-os/accueil.md
98_configuration/skills/my-project-os/personnalisation.md
scripts/check-project.sh
scripts/check-secrets.sh
scripts/check-iteration.sh
scripts/check-update.sh
scripts/close-onboarding.sh
scripts/sync-progress.sh
scripts/sujet.sh
scripts/apercu-document.sh
scripts/accord.sh
VERSION"

# Version installée avant cette exécution.
OLD=""
if [ -f "$TARGET/$MANIFEST_REL" ]; then
    OLD=$(sed -n 's/^version=//p' "$TARGET/$MANIFEST_REL" | head -n 1 | tr -d '[:space:]')
fi
if [ -z "$OLD" ] && [ -f "$TARGET/PROJECT.md" ]; then
    OLD=$(sed -n 's/^version_methode:[[:space:]]*//p' "$TARGET/PROJECT.md" | head -n 1 | tr -d '[:space:]')
fi
[ -n "$OLD" ] && [ "$OLD" != "<VERSION>" ] || OLD="inconnue"

# Le garde-fou Git n'est suivi que là où il est posé.
_pregit=".claude/hooks/hook-pre-git.sh"
if [ -e "$TARGET/$_pregit" ] || { [ "$WANT_UPDATE" -eq 0 ] && [ "$WANT_CODE" -eq 1 ]; }; then
    ARTEFACTS="$ARTEFACTS
$_pregit"
fi

# Un fichier du projet portant le même nom qu'un artefact reste le sien : ni
# remplacé, ni retiré, ni inscrit au manifest. L'artefact se reconnaît à son
# en-tête ; VERSION à la version installée. Un lien symbolique est au projet.
est_methode() {
    _f="$TARGET/$1"
    [ ! -L "$_f" ] || return 1
    [ -s "$_f" ] || return 0
    case "$1" in
        VERSION)
            _v=$(head -n 1 "$_f" | tr -d '[:space:]')
            [ "$(grep -c . "$_f")" -eq 1 ] && { [ "$_v" = "$OLD" ] || [ "$_v" = "$OS_VERSION" ]; } ;;
        *.sh) sed -n '2p' "$_f" | grep -q "^# ${1##*/} " ;;
        */SKILL.md) grep -q '^name:[[:space:]]*my-project-os[[:space:]]*$' "$_f" ;;
        */accueil.md) head -n 1 "$_f" | grep -q '^# Premier accueil' ;;
        */personnalisation.md) head -n 1 "$_f" | grep -q '^# Personnaliser un projet' ;;
    esac
}

CONSERVES=""
_tous=$ARTEFACTS
while IFS= read -r _a; do
    if [ -n "$_a" ] && ! est_methode "$_a"; then
        ARTEFACTS=$(printf '%s\n' "$ARTEFACTS" | grep -Fxv "$_a")
        CONSERVES="$CONSERVES $_a"
        case "$_a" in
            scripts/close-onboarding.sh) _reste="la commande de clôture de la méthode n'est pas installée" ;;
            scripts/apercu-document.sh) _reste="la commande d’aperçu de la méthode n'est pas installée" ;;
            scripts/accord.sh) _reste="la garde des écritures de la méthode n'est pas installée" ;;
            *) _reste="celui de la méthode n'est pas installé" ;;
        esac
        echo "  ! $_a : fichier local conservé, $_reste."
    fi
done <<EOF_LOCAUX
$_tous
EOF_LOCAUX

# Aucune écriture à travers un lien qui sort du projet.
dans_le_projet() {
    # dans_le_projet <chemin-relatif> : vrai si ce qui existe de ce chemin y reste.
    [ -d "$TARGET" ] || return 0
    _racine=$(CDPATH='' cd -P -- "$TARGET" && pwd -P)
    _p="$TARGET/$1"
    _n=0
    while [ -L "$_p" ] && [ "$_n" -lt 20 ]; do
        _l=$(readlink "$_p")
        case "$_l" in /*) _p=$_l ;; *) _p=$(dirname -- "$_p")/$_l ;; esac
        _n=$((_n + 1))
    done
    while [ ! -d "$_p" ]; do _p=$(dirname -- "$_p"); done
    _r=$(CDPATH='' cd -P -- "$_p" 2>/dev/null && pwd -P) || return 1
    case "$_r/" in "$_racine"/*) return 0 ;; esac
    return 1
}
verifier_perimetre() {
    _hors=""
    _liste="PROJECT.md PROGRESS.md $MANIFEST_REL .claude/settings.json 99_archive/."
    # Seulement ce qui sera écrit : la zone d'entrée à la pose, le README s'il manque.
    [ "$WANT_UPDATE" -eq 1 ] || _liste="$_liste 00_inbox/."
    [ -e "$TARGET/97_gouvernance/README.md" ] || _liste="$_liste 97_gouvernance/."
    for _c in $_liste; do
        dans_le_projet "$_c" || _hors="$_hors $_c"
    done
    while IFS= read -r _a; do
        [ -n "$_a" ] || continue
        dans_le_projet "$(dirname -- "$_a")/." || _hors="$_hors $_a"
    done <<EOF_PERIMETRE
$ARTEFACTS
EOF_PERIMETRE
    [ -z "$_hors" ] && return 0
    echo "Arrêt avant toute écriture : un lien symbolique fait sortir du projet :$_hors" >&2
    echo "Remplacer ce lien par un dossier ou un fichier du projet, puis relancer." >&2
    exit 1
}
# Vrai si un élément du chemin, sous la racine du projet, est un lien.
traverse_lien() {
    _p=$1
    while [ "$_p" != "." ] && [ "$_p" != "/" ]; do
        [ ! -L "$TARGET/$_p" ] || return 0
        _p=$(dirname -- "$_p")
    done
    return 1
}

manifest_contenu() {
    printf '%s\n' "# Manifest MyProjectOS : artefacts posés par la méthode, remplacés par init-project.sh --update-method."
    printf '%s\n' "# Ne pas éditer à la main. Le contenu du projet n'est jamais listé ici."
    printf 'version=%s\n' "$OS_VERSION"
    printf '%s\n' "$ARTEFACTS"
}
write_manifest() {
    mkdir -p "$TARGET/.myprojectos"
    manifest_contenu > "$TARGET/$MANIFEST_REL"
}

artefact_source() {
    # artefact_source <chemin-relatif-projet> : chemin du fichier source dans le repo méthode.
    case "$1" in
        .claude/hooks/*) printf '%s' "$REPO/scripts/hooks/${1##*/}" ;;
        98_configuration/skills/my-project-os/*.md)
            printf '%s' "$REPO/templates/skills/my-project-os/${1##*/}" ;;
        scripts/check-project.sh) printf '%s' "$REPO/scripts/check-project.sh" ;;
        scripts/check-secrets.sh) printf '%s' "$REPO/scripts/check-secrets.sh" ;;
        scripts/check-iteration.sh) printf '%s' "$REPO/scripts/check-iteration.sh" ;;
        scripts/check-update.sh) printf '%s' "$REPO/scripts/check-update.sh" ;;
        scripts/close-onboarding.sh) printf '%s' "$REPO/scripts/close-onboarding.sh" ;;
        scripts/sync-progress.sh) printf '%s' "$REPO/scripts/sync-progress.sh" ;;
        scripts/sujet.sh) printf '%s' "$REPO/scripts/sujet.sh" ;;
        scripts/apercu-document.sh) printf '%s' "$REPO/scripts/apercu-document.sh" ;;
        scripts/accord.sh) printf '%s' "$REPO/scripts/accord.sh" ;;
        VERSION) printf '%s' "$REPO/VERSION" ;;
    esac
}

# --- Câblage de .claude/settings.json ------------------------------------------
# Les hooks sont copiés dans le projet (.claude/hooks/) puis référencés via
# $CLAUDE_PROJECT_DIR : le projet reste autonome, insensible à un déplacement
# du dépôt MyProjectOS. Appelé à la création et par --update-method (un hook
# ajouté par une version doit aussi être câblé sur un projet existant, DEC-0053).
HOOKS_MERGE_PENDING=0
SETTINGS_A_COMPLETER=0
PRE_CMD='sh "$CLAUDE_PROJECT_DIR/.claude/hooks/hook-pre-write.sh"'
STOP_CMD='sh "$CLAUDE_PROJECT_DIR/.claude/hooks/hook-stop-progress.sh"'
POST_CMD='sh "$CLAUDE_PROJECT_DIR/.claude/hooks/hook-post-progress.sh"'
GIT_CMD='sh "$CLAUDE_PROJECT_DIR/.claude/hooks/hook-pre-git.sh"'

wire_settings() {
    # wire_settings <git:0|1> [check] : écrit un settings.json frais, ou fusionne les hooks
    # manquants dans celui qui existe (python3), sans jamais écraser le reste.
    _git=$1
    _settings="$TARGET/.claude/settings.json"
    # Vérifier la fusion avant de toucher au projet, puis relire à l’écriture.
    if [ "${2:-}" = check ]; then
        if [ ! -e "$_settings" ]; then
            SETTINGS_A_COMPLETER=1
            return 0
        fi
        if ! command -v python3 >/dev/null 2>&1; then
            for _h in hook-pre-write hook-post-progress hook-stop-progress; do
                grep -q "$_h" "$_settings" || SETTINGS_A_COMPLETER=1
            done
            return 0
        fi
    fi
    _git_line=""
    [ "$_git" -eq 1 ] && _git_line='      { "matcher": "Bash",
        "hooks": [{ "type": "command", "command": "sh \"$CLAUDE_PROJECT_DIR/.claude/hooks/hook-pre-git.sh\"" }] },
'
    _block=$(cat <<EOF
{
  "hooks": {
    "PreToolUse": [
${_git_line}      { "matcher": "Write|Edit|MultiEdit|Bash",
        "hooks": [{ "type": "command", "command": "sh \"\$CLAUDE_PROJECT_DIR/.claude/hooks/hook-pre-write.sh\"" }] }
    ],
    "PostToolUse": [
      { "matcher": "Write|Edit",
        "hooks": [{ "type": "command", "command": "sh \"\$CLAUDE_PROJECT_DIR/.claude/hooks/hook-post-progress.sh\"" }] }
    ],
    "Stop": [
      { "matcher": "",
        "hooks": [{ "type": "command", "command": "sh \"\$CLAUDE_PROJECT_DIR/.claude/hooks/hook-stop-progress.sh\"" }] }
    ]
  }
}
EOF
)
    if [ ! -e "$_settings" ]; then
        mkdir -p "$TARGET/.claude"
        printf '%s\n' "$_block" > "$_settings"
        echo "  + .claude/settings.json (hooks enforcement câblés)"
        return
    fi
    if command -v python3 >/dev/null 2>&1; then
        _rc=0
        python3 - "$_settings" "$PRE_CMD" "$STOP_CMD" "$POST_CMD" "$([ "$_git" -eq 1 ] && printf '%s' "$GIT_CMD")" "${2:-}" <<'PY' || _rc=$?
import json, sys
path, pre, stop, post = sys.argv[1], sys.argv[2], sys.argv[3], sys.argv[4]
git = sys.argv[5] if len(sys.argv) > 5 and sys.argv[5] else None
try:
    with open(path) as f:
        cfg = json.load(f)
except (OSError, ValueError) as err:
    sys.exit(f"Fusion impossible, {path} conservé. Vérifier le fichier JSON ({err}).")
if not isinstance(cfg, dict) or not isinstance(cfg.get("hooks", {}), dict):
    sys.exit(f"Fusion impossible, {path} conservé. Vérifier la structure de la configuration et des hooks.")
hooks = cfg.setdefault("hooks", {})
ajouts = []

def ensure(event, matcher, cmd):
    arr = hooks.setdefault(event, [])
    for grp in arr:
        for h in grp.get("hooks", []):
            if h.get("command") == cmd:
                # Ancien câblage limité à Write : élargir, sans toucher un réglage personnalisé.
                if cmd == pre and grp.get("matcher") == "Write" and len(grp["hooks"]) == 1:
                    grp["matcher"] = matcher
                    ajouts.append(cmd)
                return
    ajouts.append(cmd)
    arr.append({"matcher": matcher, "hooks": [{"type": "command", "command": cmd}]})

try:
    ensure("PreToolUse", "Write|Edit|MultiEdit|Bash", pre)
    ensure("PostToolUse", "Write|Edit", post)
    ensure("Stop", "", stop)
    if git:
        ensure("PreToolUse", "Bash", git)
except (TypeError, AttributeError):
    sys.exit(f"Fusion impossible, {path} conservé. Vérifier les listes de hooks.")
if sys.argv[6] == "check":
    sys.exit(10 if ajouts else 0)
with open(path, "w") as f:
    json.dump(cfg, f, indent=2, ensure_ascii=False)
    f.write("\n")
PY
        if [ "${2:-}" = check ] && [ "$_rc" -eq 10 ]; then
            SETTINGS_A_COMPLETER=1
            return 0
        fi
        [ "$_rc" -eq 0 ] || exit 1
        [ "${2:-}" != check ] || return 0
        echo "  ~ .claude/settings.json (hooks fusionnés sans écraser l'existant)"
    else
        HOOKS_MERGE_PENDING=1
        echo "" >&2
        echo "python3 absent : fusion automatique impossible. Colle ce bloc hooks à la main dans $_settings :" >&2
        echo "$_block" >&2
    fi
}

ver_lt() {
    # ver_lt <a> <b> : vrai (exit 0) si version X.Y.Z <a> < <b>, comparaison entière par composant.
    _i=1
    while [ "$_i" -le 3 ]; do
        _fa=$(printf '%s' "$1" | cut -d. -f"$_i" | tr -dc '0-9'); [ -n "$_fa" ] || _fa=0
        _fb=$(printf '%s' "$2" | cut -d. -f"$_i" | tr -dc '0-9'); [ -n "$_fb" ] || _fb=0
        if [ "$_fa" -lt "$_fb" ]; then return 0; fi
        if [ "$_fa" -gt "$_fb" ]; then return 1; fi
        _i=$((_i + 1))
    done
    return 1
}

# --- Skills du projet : source unique 98_configuration/skills/, liens par agent -
# Contrat d'un agent (DEC-0052, §1 du plan de consolidation) : la skill assistant
# n'est plus une copie physique dans le dossier d'un seul agent, mais un lien
# symbolique relatif vers la source unique du catalogue, posé pour tout agent
# connu, présent ou non.
link_skill_dir() {
    # link_skill_dir <chemin-relatif-du-lien> : idempotent.
    # Dossier réel vide (reliquat d'une ancienne copie déjà retirée) -> rmdir puis
    # lien. Lien déjà correct -> rien. Dossier réel non vide -> signalé, non touché.
    _rel=$1
    _full="$TARGET/$_rel"
    if ! dans_le_projet "$(dirname -- "$_rel")/."; then
        echo "  ! $_rel : son dossier parent sort du projet, lien non posé" >&2
        return
    fi
    if [ -L "$_full" ]; then
        if [ "$_full/SKILL.md" -ef "$TARGET/98_configuration/skills/my-project-os/SKILL.md" ]; then
            echo "  = $_rel (déjà présent, conservé)"
        else
            echo "  ! $_rel : lien conservé mais il ne mène pas à la source du projet ($(readlink "$_full"))"
        fi
        return
    fi
    if [ -d "$_full" ]; then
        if [ -z "$(ls -A "$_full" 2>/dev/null)" ]; then
            rmdir "$_full"
        else
            echo "  ! $_rel : dossier réel non vide, lien non posé (migration à finir à la main)" >&2
            return
        fi
    fi
    mkdir -p "$(dirname -- "$_full")"
    ln -s ../../98_configuration/skills/my-project-os "$_full"
    echo "  + $_rel -> 98_configuration/skills/my-project-os"
}

link_myprojectos_skill_dirs() {
    link_skill_dir ".claude/skills/my-project-os"
    link_skill_dir ".agents/skills/my-project-os"
}

migrate_old_skill_copy() {
    # --into-existing sur un projet où la skill assistant était une copie physique
    # (avant le lot 2 de T-PLAN-14) : même migration que --update-method, en une
    # fois, pour ne pas laisser le lien bloqué par un dossier réel non vide.
    [ "$WANT_MERGE" -eq 1 ] || return 0
    for _d in .claude/skills/my-project-os .agents/skills/my-project-os; do
        _f="$TARGET/$_d/SKILL.md"
        if [ -f "$_f" ] && [ ! -L "$TARGET/$_d" ]; then
            mkdir -p "$TARGET/99_archive/methode-avant-migration-skills/$_d"
            cp "$_f" "$TARGET/99_archive/methode-avant-migration-skills/$_d/SKILL.md"
            rm -f "$_f"
            echo "  - $_d/SKILL.md (ancienne copie, sauvegardée dans 99_archive/methode-avant-migration-skills/ puis retirée)"
        fi
    done
}

verify_assistant_sources() {
    for _file in SKILL.md accueil.md personnalisation.md; do
        if [ ! -s "$REPO/templates/skills/my-project-os/$_file" ]; then
            echo "Source de l’assistant absente ou vide : $_file. Vérifier la copie de MyProjectOS." >&2
            exit 1
        fi
    done
}

install_myprojectos_skill_source() {
    mkdir -p "$TARGET/98_configuration/skills/my-project-os"
    for _file in SKILL.md accueil.md personnalisation.md; do
        _rel="98_configuration/skills/my-project-os/$_file"
        if [ "$WANT_MERGE" -eq 1 ] && { [ -e "$TARGET/$_rel" ] || [ -L "$TARGET/$_rel" ]; }; then
            echo "  = $_rel (déjà présent, conservé)"
        else
            cp "$(artefact_source "$_rel")" "$TARGET/$_rel"
            echo "  + $_rel (skill assistant, source unique du catalogue)"
        fi
    done
}

create_gouvernance_readme() {
    # 97_gouvernance/README.md : hors manifest, jamais recréé une fois supprimé
    # par l'utilisateur (Q7/Q9, DEC-0052) — appelant à ne l'invoquer que si le
    # dossier est absent.
    _dst="$TARGET/97_gouvernance/README.md"
    if [ -e "$_dst" ]; then
        echo "  = 97_gouvernance/README.md (déjà présent, conservé)"
        return
    fi
    mkdir -p "$TARGET/97_gouvernance"
    cp "$REPO/templates/configuration/README_GOUVERNANCE.md" "$_dst"
    echo "  + 97_gouvernance/README.md (droit local du projet, supprimable)"
}

# --- Mode mise à jour : rafraîchir les artefacts méthode, rien d'autre ---------
# Paire d'instructions (DEC-0055) : CLAUDE.md ne contient que la ligne @AGENTS.md.
claude_md_conforme() {
    [ "$(grep -v '^[[:space:]]*$' "$1" | sed 's/^[[:space:]]*//;s/[[:space:]]*$//')" = "@AGENTS.md" ]
}
# Ancien renvoi en prose du canon (avant v0.31.0), reconnu par sa phrase fixe :
# la seule forme que --update-method remplace sans arbitrage humain.
claude_md_ancien_renvoi() {
    [ "$(wc -c < "$1" | tr -d ' ')" -lt 600 ] \
        && grep -q "Ce fichier existe pour que Claude Code le charge automatiquement ; il ne duplique pas le contenu" "$1"
}
CLAUDE_MD_ALERTE="non conforme à la paire (contenu à fusionner dans AGENTS.md, puis CLAUDE.md réduit à la ligne @AGENTS.md ; voir la section « Socle agent » de check-project.sh)"
AGENTS_MD_ALERTE="sans les rituels de la méthode (section « Rituels de session » absente) : y fusionner le gabarit templates/core/AGENTS.md ; l'assistant le propose au démarrage"

MIGRATION_PROGRES_URL="https://raw.githubusercontent.com/Mediatros/MyProjectOS/main/docs/migration-progres-locaux.md"

rappel_sujets() {
    for _sd in "$TARGET"/02_*/S[0-9][0-9]_*/; do
        [ -d "$_sd" ] || continue
        if ! grep -q 'sujets:debut' "$TARGET/PROGRESS.md" 2>/dev/null; then
            echo "  3. relier le PROGRESS.md général aux sujets, après accord : poser ses marqueurs, puis sh scripts/sync-progress.sh ; voir $MIGRATION_PROGRES_URL"
        fi
        break
    done
}

if [ "$WANT_UPDATE" -eq 1 ]; then
    if [ ! -f "$TARGET/PROJECT.md" ]; then
        echo "Pas de PROJECT.md dans '$TARGET' : --update-method s'applique à un projet MyProjectOS existant." >&2
        exit 1
    fi
    # Mise à jour et retour arrière : terminal normal seulement (DEC-0068). Le bac à
    # sable de Claude Code ne protège que le .claude/ du dossier ouvert, les sondes
    # d'écriture ne suffisent donc pas. L'aperçu, qui n'écrit rien, reste permis.
    if [ "$WANT_APERCU" -eq 0 ] && [ "${SANDBOX_RUNTIME:-}" = 1 ]; then
        cat >&2 <<EOF_SANDBOX
Mise à jour refusée dans un bac à sable : aucun fichier n'a été modifié.
Ouvrir un terminal normal, puis lancer :
  curl -fsSL https://raw.githubusercontent.com/Mediatros/MyProjectOS/main/install.sh | sh -s -- '$(CDPATH='' cd -- "$TARGET" && pwd)' --update-method
(depuis un clone de la méthode : sh scripts/init-project.sh '$(CDPATH='' cd -- "$TARGET" && pwd)' --update-method)
EOF_SANDBOX
        exit 1
    fi
    # Progrès locaux exigés (DEC-0058) : un sujet sans PROGRESS.md arrête la mise à
    # jour avant toute écriture, sans option de contournement. Le message s'adresse
    # à l'agent, car la skill du projet peut être trop ancienne pour connaître la règle.
    _sans_progres=""
    for _sd in "$TARGET"/02_*/S[0-9][0-9]_*/; do
        [ -d "$_sd" ] || continue
        [ -f "${_sd}PROGRESS.md" ] && continue
        _srel=${_sd#"$TARGET"/}
        _sans_progres="$_sans_progres
  - $_srel"
    done
    if [ -n "$_sans_progres" ]; then
        cat >&2 <<EOF_PROGRES
Mise à jour arrêtée : aucun fichier n'a été modifié.
Ce projet a des sujets sans PROGRESS.md local :$_sans_progres

CONSIGNE POUR L'AGENT : ne crée rien à ce stade et ne contourne pas ce contrôle.
1. Explique l'avantage à l'utilisateur : un suivi par sujet, une ligne par sujet dans le PROGRESS.md général, des reprises moins coûteuses.
2. Demande-lui : « Je crée les progrès locaux à partir des fichiers du projet ? » (oui ou non).
3. Sur non : la mise à jour ne se fait pas, y compris les correctifs. Dis-lui pourquoi et arrête-toi.
4. Sur oui : lis et suis la procédure : $MIGRATION_PROGRES_URL
EOF_PROGRES
        exit 3
    fi
    verify_assistant_sources
    verifier_perimetre
    _git_present=0
    [ -f "$TARGET/$_pregit" ] && _git_present=1
    wire_settings "$_git_present" check

    # 1. Plan : rien n'est écrit. L'aperçu et l'application partagent ces listes.
    AJOUTS=""; REMPLACES=""; RETIRES=""; LIENS=""; ALERTES=""
    alerte() { ALERTES="$ALERTES  ! $1
"; }
    while IFS= read -r _a; do
        [ -n "$_a" ] || continue
        _srcf=$(artefact_source "$_a")
        [ -f "$_srcf" ] || continue
        if [ ! -e "$TARGET/$_a" ]; then
            AJOUTS="$AJOUTS $_a"
        elif ! cmp -s "$_srcf" "$TARGET/$_a"; then
            REMPLACES="$REMPLACES $_a"
        fi
    done <<EOF_PLAN
$ARTEFACTS
EOF_PLAN
    # Retirés de la méthode : listés par l'ancien manifest, plus par le nouveau.
    # Jamais à travers un lien : l'ancien chemin désignerait la source actuelle.
    if [ -f "$TARGET/$MANIFEST_REL" ]; then
        while IFS= read -r _o; do
            case "$_o" in ''|'#'*|version=*|/*|*..*) continue ;; esac
            printf '%s\n' "$_tous" | grep -Fxq "$_o" && continue
            [ -f "$TARGET/$_o" ] && ! traverse_lien "$_o" || continue
            RETIRES="$RETIRES $_o"
        done < "$TARGET/$MANIFEST_REL"
    fi
    # Ancienne copie physique de la skill assistant, qui masquerait la source.
    for _d in .claude/skills/my-project-os .agents/skills/my-project-os; do
        dans_le_projet "$(dirname -- "$_d")/." || { alerte "$_d : son dossier parent sort du projet, lien non posé"; continue; }
        if [ -L "$TARGET/$_d" ]; then
            [ "$TARGET/$_d/SKILL.md" -ef "$TARGET/98_configuration/skills/my-project-os/SKILL.md" ] ||
                alerte "$_d : lien conservé mais il ne mène pas à la source du projet ($(readlink "$TARGET/$_d"))"
            continue
        fi
        if [ -d "$TARGET/$_d" ] && [ -n "$(ls -A "$TARGET/$_d")" ]; then
            if [ "$(ls -A "$TARGET/$_d")" = SKILL.md ] && [ ! -L "$TARGET/$_d/SKILL.md" ] &&
                grep -q '^name:[[:space:]]*my-project-os[[:space:]]*$' "$TARGET/$_d/SKILL.md"; then
                case " $RETIRES " in *" $_d/SKILL.md "*) ;; *) RETIRES="$RETIRES $_d/SKILL.md" ;; esac
            else
                alerte "$_d : dossier réel non vide, lien non posé (migration à finir à la main)"
                continue
            fi
        elif [ -e "$TARGET/$_d" ] && [ ! -d "$TARGET/$_d" ]; then
            alerte "$_d : fichier du projet conservé, lien non posé"
            continue
        fi
        LIENS="$LIENS $_d"
    done
    CLAUDE_ACTION=""
    if [ -L "$TARGET/CLAUDE.md" ]; then
        claude_md_conforme "$TARGET/CLAUDE.md" 2>/dev/null || alerte "CLAUDE.md est un lien symbolique, conservé tel quel"
    elif [ -f "$TARGET/CLAUDE.md" ] && claude_md_conforme "$TARGET/CLAUDE.md"; then
        :
    elif [ -f "$TARGET/CLAUDE.md" ] && [ -f "$TARGET/AGENTS.md" ] && claude_md_ancien_renvoi "$TARGET/CLAUDE.md"; then
        CLAUDE_ACTION=remplacer
    elif [ -f "$TARGET/CLAUDE.md" ] && [ ! -f "$TARGET/AGENTS.md" ]; then
        alerte "AGENTS.md absent et CLAUDE.md porte les instructions : Codex et Hermès n'ont aucune règle. Contenu à déplacer dans AGENTS.md, puis CLAUDE.md réduit à la ligne @AGENTS.md"
    elif [ -f "$TARGET/CLAUDE.md" ]; then
        alerte "CLAUDE.md $CLAUDE_MD_ALERTE"
    elif [ -f "$TARGET/AGENTS.md" ]; then
        CLAUDE_ACTION=creer
    else
        alerte "ni AGENTS.md ni CLAUDE.md : poser la paire depuis templates/core/ du dépôt méthode"
    fi
    if [ -f "$TARGET/AGENTS.md" ] && ! grep -q '^## Rituels de session' "$TARGET/AGENTS.md"; then
        alerte "AGENTS.md $AGENTS_MD_ALERTE"
    fi
    # 97_gouvernance/ : migration unique par seuil de version (Q9, DEC-0052).
    # Un projet déjà en 0.29.0 ou plus a connu le dossier ; son absence ensuite
    # est un choix de l'utilisateur, jamais recréé.
    GOUV=0
    if ver_lt "$OLD" "0.29.0" && [ ! -e "$TARGET/97_gouvernance/README.md" ]; then GOUV=1; fi
    PROJ=0
    _v=$(sed -n 's/^version_methode:[[:space:]]*//p' "$TARGET/PROJECT.md" | head -n 1 | tr -d '[:space:]')
    if grep -q '^version_methode:' "$TARGET/PROJECT.md" && [ "$_v" != "$OS_VERSION" ]; then PROJ=1; fi
    MANIF=0
    [ -f "$TARGET/$MANIFEST_REL" ] && [ "$(manifest_contenu)" = "$(cat "$TARGET/$MANIFEST_REL")" ] || MANIF=1

    # AGENTS.md appartient au projet : l'écart est montré, jamais appliqué.
    complement_agents() {
        [ -f "$TARGET/AGENTS.md" ] && grep -q '^## Rituels de session' "$TARGET/AGENTS.md" || return 0
        _perso=0; _acc=0; _pref=0
        grep -q '^@01_context/preferences\.md' "$TARGET/AGENTS.md" || _pref=1
        grep -q -e '--reglages' "$TARGET/AGENTS.md" || _perso=1
        grep -q -e '--pause' "$TARGET/AGENTS.md" || _acc=1
        [ "$_perso$_acc$_pref" != 000 ] || return 0
        if grep -Eq '^[[:space:]]*[-*]? *Refus[[:space:]]*:[[:space:]]*compléter AGENTS\.md' "$TARGET/PROGRESS.md" 2>/dev/null; then
            echo "  = AGENTS.md : complément refusé pour ce projet, non reproposé."
            return 0
        fi
        echo "  ! AGENTS.md antérieur à cette version, conservé. À proposer, après accord, sans toucher aux règles du projet :"
        if [ "$_acc" -eq 1 ]; then
            echo "--- paragraphe à placer sous « Rituels de session » (remplace un ancien « Premier accueil ») ---"
            grep '^\*\*Premier accueil\*\*' "$REPO/templates/core/AGENTS.md"
        fi
        if [ "$_perso" -eq 1 ]; then
            echo "--- section à ajouter ---"
            awk '/^## /{ on = ($0 == "## Personnalisation (facultative)") } on' "$REPO/templates/core/AGENTS.md"
        elif [ "$_pref" -eq 1 ]; then
            echo "--- lignes à ajouter sous « Personnalisation » (chargement des préférences dès le démarrage) ---"
            grep -A2 '^Les préférences de dialogue enregistrées sont chargées' "$REPO/templates/core/AGENTS.md"
        fi
        echo "--- fin du fragment. Refus durable : sh scripts/check-project.sh --refus \"compléter AGENTS.md\" . ---"
    }
    afficher_alertes() {
        [ -z "$ALERTES" ] || printf 'Points à voir :\n%s' "$ALERTES"
        complement_agents
    }
    lister() {
        for _e in $2; do echo "  $1 $_e"; done
    }

    # Marque d'une mise à jour ou d'une restauration non terminée.
    MARQUE_REL=".myprojectos/maj.encours"
    REPRISE=""
    if [ -e "$TARGET/$MARQUE_REL" ]; then
        _etat=$(sed -n 's/^etat=//p' "$TARGET/$MARQUE_REL")
        _vers=$(sed -n 's/^vers=//p' "$TARGET/$MARQUE_REL")
        REPRISE=$(sed -n 's/^sauvegarde=//p' "$TARGET/$MARQUE_REL")
        case "$REPRISE" in 99_archive/methode-avant-v*) ;; *) REPRISE="" ;; esac
        if [ -z "$REPRISE" ] || [ ! -f "$TARGET/$REPRISE/RESTAURATION.sh" ]; then
            echo "Arrêt : $MARQUE_REL signale une opération interrompue, mais sa sauvegarde est introuvable. Aucun fichier modifié." >&2
            exit 1
        fi
        if [ "$_etat" != maj ] || [ "$_vers" != "$OS_VERSION" ]; then
            echo "Arrêt : une opération interrompue est à terminer d'abord. Dans un terminal normal, depuis la racine du projet : sh $REPRISE/RESTAURATION.sh" >&2
            echo "Aucun fichier modifié." >&2
            exit 1
        fi
        alerte "mise à jour interrompue : relancer --update-method la termine, sh $REPRISE/RESTAURATION.sh revient à l'état d'avant"
    fi

    RIEN=0
    if [ -z "$REPRISE$AJOUTS$REMPLACES$RETIRES$LIENS$CLAUDE_ACTION" ] &&
        [ "$GOUV$PROJ$MANIF$SETTINGS_A_COMPLETER" = 0000 ]; then
        RIEN=1
    fi
    if [ "$RIEN" -eq 1 ]; then
        echo "Projet déjà à jour (v$OS_VERSION) : aucun fichier modifié."
        if [ -f "$TARGET/CLAUDE.md" ] && claude_md_conforme "$TARGET/CLAUDE.md"; then
            echo "  = CLAUDE.md (déjà réduit à @AGENTS.md)"
        fi
        rappel_sujets
        afficher_alertes
        exit 0
    fi
    if [ "$WANT_APERCU" -eq 1 ]; then
        echo "Aperçu de la mise à jour v$OLD -> v$OS_VERSION : rien n'est écrit."
        lister "ajout       " "$AJOUTS"
        lister "remplacement" "$REMPLACES"
        lister "retrait     " "$RETIRES"
        lister "lien        " "$LIENS"
        lister "conservé    " "$CONSERVES"
        [ -z "$CLAUDE_ACTION" ] || echo "  $CLAUDE_ACTION : CLAUDE.md (ligne @AGENTS.md)"
        [ "$GOUV" -eq 0 ] || echo "  ajout        97_gouvernance/README.md"
        [ "$SETTINGS_A_COMPLETER" -eq 0 ] || echo "  complément   .claude/settings.json (hooks manquants, réglages conservés)"
        [ "$PROJ" -eq 0 ] || echo "  ligne        PROJECT.md (version_methode: $OS_VERSION)"
        [ "$MANIF" -eq 0 ] || echo "  écriture     $MANIFEST_REL"
        echo "Les fichiers remplacés ou retirés seront sauvegardés dans 99_archive/."
        afficher_alertes
        exit 0
    fi

    # Chaque destination est essayée avant la première écriture : un fichier
    # verrouillé ou un dossier protégé arrête tout, projet inchangé.
    BLOQUES=""
    sonder() { # chemin relatif d'un fichier à créer, remplacer ou retirer
        _s="$TARGET/$1"
        if [ -f "$_s" ] && ! (: >> "$_s") 2>/dev/null; then BLOQUES="$BLOQUES $1"; return; fi
        _sd=$(dirname -- "$_s")
        while [ ! -d "$_sd" ]; do _sd=$(dirname -- "$_sd"); done
        if (: > "$_sd/.sonde-maj.$$") 2>/dev/null; then rm -f "$_sd/.sonde-maj.$$"
        else BLOQUES="$BLOQUES $1"; fi
    }
    for _a in $AJOUTS $REMPLACES $RETIRES $LIENS $MARQUE_REL 99_archive/sauvegarde; do sonder "$_a"; done
    [ -z "$CLAUDE_ACTION" ] || sonder CLAUDE.md
    [ "$GOUV" -eq 0 ] || sonder 97_gouvernance/README.md
    [ "$SETTINGS_A_COMPLETER" -eq 0 ] || sonder .claude/settings.json
    [ "$PROJ" -eq 0 ] || sonder PROJECT.md
    [ "$MANIF" -eq 0 ] || sonder "$MANIFEST_REL"
    if [ -n "$BLOQUES" ]; then
        echo "Mise à jour arrêtée avant toute écriture. Écriture impossible :$BLOQUES" >&2
        echo "Rétablir les droits (ou lancer hors du bac à sable du client), puis relancer." >&2
        exit 1
    fi

    # 2. Sauvegarde. Une sauvegarde existante n'est jamais réécrite.
    if [ -n "$REPRISE" ]; then
        BACKUP_REL=$REPRISE
        echo "Reprise de la mise à jour interrompue, sauvegarde d'origine conservée : $BACKUP_REL/"
    else
    BACKUP_REL="99_archive/methode-avant-v$OLD"
    _n=2
    while [ -e "$TARGET/$BACKUP_REL" ] || [ -L "$TARGET/$BACKUP_REL" ]; do
        BACKUP_REL="99_archive/methode-avant-v$OLD-$_n"
        _n=$((_n + 1))
    done
    echo "Mise à jour des artefacts méthode : v$OLD -> v$OS_VERSION"
    echo "Sauvegarde dans $BACKUP_REL/ :"
    mkdir -p "$TARGET/$BACKUP_REL"
    A_RETIRER="$AJOUTS $LIENS"
    A_REMETTRE="$REMPLACES $RETIRES"
    # Les artefacts inchangés sont sauvegardés aussi : la sauvegarde est complète.
    for _a in $ARTEFACTS; do
        [ -f "$TARGET/$_a" ] || continue
        case " $REMPLACES " in *" $_a "*) ;; *) A_REMETTRE="$A_REMETTRE $_a" ;; esac
    done
    _sauver() {
        if [ -f "$TARGET/$1" ]; then A_REMETTRE="$A_REMETTRE $1"; else A_RETIRER="$A_RETIRER $1"; fi
    }
    [ -z "$CLAUDE_ACTION" ] || _sauver CLAUDE.md
    [ "$GOUV" -eq 0 ] || _sauver 97_gouvernance/README.md
    [ "$SETTINGS_A_COMPLETER" -eq 0 ] || _sauver .claude/settings.json
    [ "$MANIF" -eq 0 ] || _sauver "$MANIFEST_REL"
    for _a in $A_REMETTRE; do
        mkdir -p "$TARGET/$BACKUP_REL/$(dirname -- "$_a")"
        cp -p "$TARGET/$_a" "$TARGET/$BACKUP_REL/$_a"
        echo "  > $_a"
    done
    # Dossiers que la mise à jour va créer, du plus profond au moins profond.
    DOSSIERS=$(for _a in $A_RETIRER; do
        _p=$(dirname -- "$_a")
        while [ "$_p" != . ] && [ ! -d "$TARGET/$_p" ]; do echo "$_p"; _p=$(dirname -- "$_p"); done
    done | LC_ALL=C sort -ru)
    ecrire_restauration() {
        echo '#!/bin/sh'
        echo "# Retour à l'état d'avant la mise à jour v$OLD -> v$OS_VERSION."
        echo "# Depuis la racine du projet, dans un terminal normal : sh $BACKUP_REL/RESTAURATION.sh"
        echo "# L'état courant des fichiers concernés est d'abord copié dans avant-restauration/."
        echo "# S'il existe des sauvegardes plus récentes, les restaurer d'abord."
        echo 'set -eu'
        echo "S='$BACKUP_REL'"
        echo '[ -f PROJECT.md ] && [ -f "$S/RESTAURATION.sh" ] || { echo "À lancer depuis la racine du projet." >&2; exit 1; }'
        echo 'if [ "${SANDBOX_RUNTIME:-}" = 1 ]; then echo "Retour arrière refusé dans un bac à sable : aucun fichier n'\''a été modifié." >&2; echo "Ouvrir un terminal normal, puis lancer : cd '\''$(pwd)'\'' && sh $S/RESTAURATION.sh" >&2; exit 1; fi'
        echo 'C="$S/avant-restauration"'
        echo '[ ! -e "$C" ] || C="$C-$(date +%Y%m%d%H%M%S)"'
        echo 'garder() { if [ -f "$1" ]; then mkdir -p "$C/$(dirname -- "$1")"; cp -p "$1" "$C/$1"; fi; }'
        echo 'retirer() { if [ -L "$1" ]; then rm -f "$1"; else garder "$1"; rm -f "$1"; fi; }'
        echo 'remettre() { [ -f "$S/$1" ] || return 0; if [ -f "$1" ] && cmp -s "$S/$1" "$1"; then return 0; fi; garder "$1"; mkdir -p "$(dirname -- "$1")"; rm -f "$1"; cp -p "$S/$1" "$1"; }'
        # Toutes les destinations à modifier sont essayées avant la marque et la
        # première écriture : un dossier protégé arrête tout, projet tel quel.
        echo 'bloques=""'
        echo 'sonder() { d=$(dirname -- "$1"); if [ -f "$1" ] && [ ! -L "$1" ] && ! (: >> "$1") 2>/dev/null; then bloques="$bloques $1"; return 0; fi; while [ ! -d "$d" ]; do d=$(dirname -- "$d"); done; if (: > "$d/.sonde-maj.$$") 2>/dev/null; then rm -f "$d/.sonde-maj.$$"; else bloques="$bloques $1"; fi; }'
        echo 'sr() { if [ -e "$1" ] || [ -L "$1" ]; then sonder "$1"; fi; }'
        echo 'sm() { [ -f "$S/$1" ] || return 0; if [ -f "$1" ] && cmp -s "$S/$1" "$1"; then return 0; fi; sonder "$1"; }'
        for _a in $A_RETIRER; do echo "sr '$_a'"; done
        for _a in $A_REMETTRE; do echo "sm '$_a'"; done
        [ "$PROJ" -eq 0 ] || echo "sonder PROJECT.md"
        echo "sonder $MARQUE_REL"
        echo 'sonder "$S/avant-restauration"'
        echo 'if [ -n "$bloques" ]; then echo "Restauration arrêtée avant toute écriture, projet laissé tel quel. Écriture impossible :$bloques" >&2; echo "La lancer depuis un terminal normal, hors du bac à sable du client : sh $S/RESTAURATION.sh" >&2; exit 1; fi'
        echo "mkdir -p .myprojectos && printf 'etat=restauration\nsauvegarde=%s\n' \"\$S\" > $MARQUE_REL"
        # Le contrôle qui sait lire la marque est remis en dernier.
        _derniers=""
        for _a in $A_RETIRER; do
            case "$_a" in scripts/check-*) _derniers="$_derniers retirer:$_a" ;; *) echo "retirer '$_a'" ;; esac
        done
        for _a in $A_REMETTRE; do
            case "$_a" in scripts/check-*) _derniers="$_derniers remettre:$_a" ;; *) echo "remettre '$_a'" ;; esac
        done
        if [ "$PROJ" -eq 1 ]; then
            echo "garder PROJECT.md"
            echo "sed 's#^version_methode:.*#version_methode: $(printf '%s' "$_v" | tr -dc '0-9A-Za-z.<>_-')#' PROJECT.md > PROJECT.md.tmp"
            echo "mv PROJECT.md.tmp PROJECT.md"
        fi
        for _a in $_derniers; do echo "${_a%%:*} '${_a#*:}'"; done
        echo "rm -f $MARQUE_REL"
        for _a in $DOSSIERS; do echo "rmdir '$_a' 2>/dev/null || true"; done
        echo "rmdir .myprojectos 2>/dev/null || true"
        echo 'echo "Restauration terminée."'
    }
    ecrire_restauration > "$TARGET/$BACKUP_REL/RESTAURATION.sh"
    fi

    # 3. Application. La marque reste jusqu'au dernier fichier ; le contrôle qui
    # sait la lire est posé en premier, VERSION en dernier.
    mkdir -p "$TARGET/.myprojectos"
    printf 'etat=maj\nde=%s\nvers=%s\nsauvegarde=%s\n' "$OLD" "$OS_VERSION" "$BACKUP_REL" > "$TARGET/$MARQUE_REL"
    echo "Artefacts rafraîchis :"
    ORDRE=""
    for _a in scripts/check-project.sh scripts/check-update.sh $AJOUTS $REMPLACES VERSION; do
        case " $AJOUTS $REMPLACES " in *" $_a "*) ;; *) continue ;; esac
        case " $ORDRE " in *" $_a "*) continue ;; esac
        ORDRE="$ORDRE $_a"
    done
    case " $ORDRE " in *" VERSION "*) ORDRE="$(printf '%s\n' $ORDRE | grep -Fxv VERSION | tr '\n' ' ')VERSION" ;; esac
    for _a in $ORDRE; do
        mkdir -p "$TARGET/$(dirname -- "$_a")"
        cp "$(artefact_source "$_a")" "$TARGET/$_a"
        case "$_a" in *.sh) chmod +x "$TARGET/$_a" ;; esac
        echo "  ~ $_a"
    done
    for _a in $RETIRES; do
        rm -f "$TARGET/$_a"
        echo "  - $_a (retiré de la méthode, sauvegardé puis supprimé)"
    done
    echo "Paire d'instructions (AGENTS.md + CLAUDE.md) :"
    case "$CLAUDE_ACTION" in
        remplacer) printf '%s\n' "@AGENTS.md" > "$TARGET/CLAUDE.md"
            echo "  ~ CLAUDE.md (ancien renvoi en prose remplacé par @AGENTS.md, sauvegardé)" ;;
        creer) printf '%s\n' "@AGENTS.md" > "$TARGET/CLAUDE.md"
            echo "  + CLAUDE.md (@AGENTS.md : Claude Code charge désormais AGENTS.md)" ;;
        *) if [ -f "$TARGET/CLAUDE.md" ] && claude_md_conforme "$TARGET/CLAUDE.md"; then
                echo "  = CLAUDE.md (déjà réduit à @AGENTS.md)"
            else
                echo "  = aucune modification"
            fi ;;
    esac
    echo "Skills du projet (source unique + liens par agent) :"
    for _d in $LIENS; do link_skill_dir "$_d"; done
    [ "$GOUV" -eq 0 ] || create_gouvernance_readme
    # Un hook arrivé avec une version doit être câblé sur le projet existant, pas
    # seulement copié (sinon check-project le signale « présent mais non câblé »).
    echo "Câblage des hooks :"
    if [ "$SETTINGS_A_COMPLETER" -eq 1 ]; then wire_settings "$_git_present"; else echo "  = .claude/settings.json (déjà câblé)"; fi
    if [ "$PROJ" -eq 1 ]; then
        sed "s#^version_methode:.*#version_methode: $OS_VERSION#" "$TARGET/PROJECT.md" > "$TARGET/PROJECT.md.tmp"
        mv "$TARGET/PROJECT.md.tmp" "$TARGET/PROJECT.md"
        echo "  ~ PROJECT.md (version_methode: $OS_VERSION)"
    fi
    if [ "$MANIF" -eq 1 ]; then write_manifest; echo "  ~ $MANIFEST_REL"; fi
    rm -f "$TARGET/$MARQUE_REL"
    echo ""
    afficher_alertes
    echo "Fait. Aucun fichier de contenu touché. Retour arrière (terminal normal) : sh $BACKUP_REL/RESTAURATION.sh"
    echo "À faire ensuite :"
    echo "  1. consigner la migration dans le CHANGELOG.md du projet (entrée CHG-) ;"
    echo "  2. lancer sh scripts/check-project.sh pour vérifier la cohérence."
    rappel_sujets
    [ "$HOOKS_MERGE_PENDING" -eq 0 ] || exit 1
    exit 0
fi

# --- Substitution portable (sans sed -i) -------------------------------------
subst() {
    # subst <fichier> : remplace placeholders et frontmatter.
    _f=$1
    sed \
        -e "s#^projet: <NomDuProjet>\$#projet: $HEADER_NAME#" \
        -e "s#<NomDuProjet>#$SED_NAME#g" \
        -e "s#^type: Life | Code | Hybrid\$#type: $TYPE#" \
        -e "s#^type: Core | Life | Code | Hybrid\$#type: $TYPE#" \
        -e "s#^- \\*\\*Type\\*\\* : <Life | Code | Hybrid>\$#- **Type** : $TYPE#" \
        -e "s#^statut: actif | en pause | clôturé\$#statut: actif#" \
        -e "s#^derniere_maj: YYYY-MM-DD\$#derniere_maj: $TODAY#" \
        -e "s#^cree_le: YYYY-MM-DD\$#cree_le: $TODAY#" \
        -e "s#^version_methode: <VERSION>\$#version_methode: $OS_VERSION#" \
        "$_f" > "$_f.tmp" && mv "$_f.tmp" "$_f"
}

# Compteurs pour le résumé du mode greffe.
CREATED=""
KEPT=""

migrate_progress_frontmatter() {
    # migrate_progress_frontmatter <src> <dst> : préfixe le frontmatter du template
    # au PROGRESS.md existant qui n'en a pas, sans toucher au contenu.
    _src=$1
    _dst=$2
    awk 'NR==1{print;next} {print; if($0=="---") exit}' "$_src" > "$_dst.fm"
    subst "$_dst.fm"
    { cat "$_dst.fm"; printf '\n'; cat "$_dst"; } > "$_dst.tmp"
    mv "$_dst.tmp" "$_dst"
    rm -f "$_dst.fm"
}

copy_template() {
    # copy_template <src> <dst> : pose le fichier ; en mode greffe, n'écrase jamais un existant.
    _src=$1
    _dst=$2
    _base=$(basename -- "$_dst")
    if [ "$WANT_MERGE" -eq 1 ] && [ -e "$_dst" ]; then
        if [ "$_base" = "PROGRESS.md" ] && ! has_frontmatter "$_dst"; then
            migrate_progress_frontmatter "$_src" "$_dst"
            echo "  ~ $_base (frontmatter ajouté, contenu conservé)"
        elif [ "$_base" = "CLAUDE.md" ] && ! claude_md_conforme "$_dst"; then
            echo "  ! $_base (déjà présent, conservé) : $CLAUDE_MD_ALERTE"
        elif [ "$_base" = "AGENTS.md" ] && ! grep -q '^## Rituels de session' "$_dst"; then
            echo "  ! $_base (déjà présent, conservé) : $AGENTS_MD_ALERTE"
        else
            echo "  = $_base (déjà présent, conservé)"
        fi
        KEPT="$KEPT $_base"
        return
    fi
    cp "$_src" "$_dst"
    subst "$_dst"
    echo "  + $_base"
    CREATED="$CREATED $_base"
}

append_code_agents() {
    # append_code_agents <src> <dst> : ajoute la section Code à AGENTS.md, une seule fois.
    _src=$1
    _dst=$2
    if [ -e "$_dst" ] && grep -q '^## Extension Code$' "$_dst" 2>/dev/null; then
        echo "  = AGENTS.md (section Extension Code déjà présente, conservée)"
        return
    fi
    _tmp="$_dst.append"
    cp "$_src" "$_tmp"
    subst "$_tmp"
    { printf '\n'; cat "$_tmp"; } >> "$_dst"
    rm -f "$_tmp"
    echo "  ~ AGENTS.md (section Extension Code ajoutée)"
}

copy_tree() {
    # copy_tree <src-dir> <dst-dir> : copie récursive puis substitue les fichiers Markdown.
    # En mode greffe, n'écrase jamais un fichier déjà présent.
    _src=$1
    _dst=$2
    case "$_dst" in
        "$REPO/templates"|"$REPO/templates/"*) echo "Refus : cible $_dst dans les gabarits de la méthode." >&2; exit 1 ;;
        /*) ;;
        *) echo "Refus : cible relative $_dst (chemin absolu requis)." >&2; exit 1 ;;
    esac
    # Un fichier non suivi dans le gabarit serait copié dans chaque nouveau projet.
    if git -C "$REPO" rev-parse --is-inside-work-tree >/dev/null 2>&1 \
        && [ -n "$(git -C "$REPO" ls-files --others --exclude-standard -- "$_src")" ]; then
        echo "Refus : fichiers non suivis par git dans $_src (gabarit pollué) :" >&2
        git -C "$REPO" ls-files --others --exclude-standard -- "$_src" | head -n 5 >&2
        exit 1
    fi
    mkdir -p "$_dst"
    (cd "$_src" && find . -type d -exec mkdir -p "$_dst/{}" \;)
    (cd "$_src" && find . -type f | while IFS= read -r _file; do
        if [ "$WANT_MERGE" -eq 1 ] && [ -e "$_dst/$_file" ]; then
            continue
        fi
        cp "$_src/$_file" "$_dst/$_file"
        case "$_file" in
            *.md) subst "$_dst/$_file" ;;
        esac
    done)
}

# --- Création ----------------------------------------------------------------
verify_assistant_sources
verifier_perimetre
# Une réparation ou une greffe sur un projet déjà suivi ne relance pas l'accueil.
ACCUEIL=""
if [ ! -e "$TARGET/PROJECT.md" ] && [ ! -e "$TARGET/PROGRESS.md" ]; then
    ACCUEIL="création"
    [ "$WANT_MERGE" -eq 0 ] || ACCUEIL="adoption"
fi
wire_settings "$WANT_CODE" check
mkdir -p "$TARGET"
if [ "$WANT_MERGE" -eq 1 ]; then
    echo "Greffe MyProjectOS (type : $TYPE) sur le projet existant $TARGET"
else
    echo "Projet '$NAME' (type : $TYPE) dans $TARGET"
fi

echo "Fichiers sacrés Core :"
for f in PROJECT PROGRESS CHANGELOG TASKS DECISIONS; do
    copy_template "$REPO/templates/core/$f.md" "$TARGET/$f.md"
done

if [ -n "$ACCUEIL" ]; then
    # Conserver les gabarits inertes et ne toucher qu’au progrès racine neuf.
    sed -e "s/^-[[:space:]]*<ce qui est activement en train d'être fait>\$/- **Accueil** — $ACCUEIL | à choisir/" \
        -e 's/^prochaine_action: .*/prochaine_action: Choisir le parcours de démarrage./' \
        -e 's/^prochaine_echeance: .*/prochaine_echeance:/' \
        "$TARGET/PROGRESS.md" > "$TARGET/PROGRESS.md.tmp"
    mv "$TARGET/PROGRESS.md.tmp" "$TARGET/PROGRESS.md"
fi

echo "Instructions agent :"
copy_template "$REPO/templates/core/AGENTS.md" "$TARGET/AGENTS.md"
copy_template "$REPO/templates/core/CLAUDE.md" "$TARGET/CLAUDE.md"

if [ "$WANT_LIFE" -eq 1 ]; then
    echo "Extension Life :"
    for f in PREUVES ECHEANCES CORRESPONDANCES; do
        copy_template "$REPO/templates/extensions/life/$f.md" "$TARGET/$f.md"
    done
fi

if [ "$WANT_CODE" -eq 1 ]; then
    echo "Extension Code :"
    for f in CONSTITUTION STACK_VALIDATION ARCHITECTURE SPECS TEST_PLAN IMPACT_ANALYSIS RELEASE; do
        copy_template "$REPO/templates/extensions/code/$f.md" "$TARGET/$f.md"
    done
    append_code_agents "$REPO/templates/extensions/code/AGENTS.md" "$TARGET/AGENTS.md"
fi

if [ "$WANT_KNOWLEDGE" -eq 1 ]; then
    echo "Extension Knowledge :"
    copy_tree "$REPO/templates/extensions/knowledge" "$TARGET"
    echo "  + docs/ (INDEX, kb_governance, niveaux, runbooks, plans)"
fi

# Zone d'entrée. Les autres dossiers numérotés sont créés à la demande.
mkdir -p "$TARGET/00_inbox"
[ -e "$TARGET/00_inbox/.gitkeep" ] || : > "$TARGET/00_inbox/.gitkeep"
echo "  + 00_inbox/ (les autres dossiers numérotés se créent à la demande)"

# --- Auto-vérification, sans dépendre du repo MyProjectOS --------------------
# check-project.sh lit VERSION à côté de lui (dirname/..) : les deux sont copiés
# ensemble pour que le projet reste vérifiable même si MyProjectOS a disparu
# (install.sh en mode jetable). VERSION est une empreinte figée à la création ;
# check-update.sh compare cette empreinte à la dernière version publiée.
mkdir -p "$TARGET/scripts"
for _s in check-project.sh check-update.sh check-secrets.sh check-iteration.sh sync-progress.sh sujet.sh close-onboarding.sh apercu-document.sh accord.sh; do
    if [ "$WANT_MERGE" -eq 1 ] && { [ -e "$TARGET/scripts/$_s" ] || [ -L "$TARGET/scripts/$_s" ]; }; then
        echo "  = scripts/$_s (déjà présent, conservé ; --update-method pour rafraîchir)"
    else
        cp "$REPO/scripts/$_s" "$TARGET/scripts/$_s"
        chmod +x "$TARGET/scripts/$_s"
        echo "  + scripts/$_s"
    fi
done
if [ "$WANT_MERGE" -eq 1 ] && { [ -e "$TARGET/VERSION" ] || [ -L "$TARGET/VERSION" ]; }; then
    echo "  = VERSION (déjà présente, conservée)"
else
    printf '%s\n' "$OS_VERSION" > "$TARGET/VERSION"
    echo "  + VERSION (empreinte $OS_VERSION, projet auto-vérifiable)"
fi
if [ "$WANT_MERGE" -eq 1 ] && [ -e "$TARGET/$MANIFEST_REL" ]; then
    echo "  = $MANIFEST_REL (déjà présent, conservé)"
else
    write_manifest
    echo "  + $MANIFEST_REL (liste des artefacts méthode, base de --update-method)"
fi

# --- Copie des hooks (câblage : wire_settings, plus bas) ---------------------
# Pour mettre à jour les hooks, relancer l'init avec --update-method.
mkdir -p "$TARGET/.claude/hooks"
for _h in _lib.sh hook-pre-write.sh hook-stop-progress.sh hook-post-progress.sh; do
    if [ "$WANT_MERGE" -eq 1 ] && { [ -e "$TARGET/.claude/hooks/$_h" ] || [ -L "$TARGET/.claude/hooks/$_h" ]; }; then
        echo "  = .claude/hooks/$_h (déjà présent, conservé ; --update-method pour rafraîchir)"
        continue
    fi
    cp "$REPO/scripts/hooks/$_h" "$TARGET/.claude/hooks/$_h"
    chmod +x "$TARGET/.claude/hooks/$_h"
    echo "  + .claude/hooks/$_h"
done

# Garde-fou Git destructif (A1) : optionnel, projets Code/Hybrid uniquement.
GIT_HOOK_WIRED=0
if [ "$TYPE" = "Code" ] || [ "$TYPE" = "Hybrid" ]; then
    GIT_HOOK_WIRED=1
    if [ "$WANT_MERGE" -eq 1 ] && [ -e "$TARGET/.claude/hooks/hook-pre-git.sh" ]; then
        echo "  = .claude/hooks/hook-pre-git.sh (déjà présent, conservé ; --update-method pour rafraîchir)"
    else
        cp "$REPO/scripts/hooks/hook-pre-git.sh" "$TARGET/.claude/hooks/hook-pre-git.sh"
        chmod +x "$TARGET/.claude/hooks/hook-pre-git.sh"
        echo "  + .claude/hooks/hook-pre-git.sh (garde-fou Git destructif, Code/Hybrid)"
    fi
fi

# --- Skills du projet : source unique 98_configuration/skills/, liens par agent
# Contrat d'un agent (DEC-0052) : toutes les skills du projet, la skill assistant
# comprise, vivent en 98_configuration/skills/<skill>/ ; Claude Code et Codex y
# accèdent par lien symbolique relatif, posé pour tout agent connu.
migrate_old_skill_copy
install_myprojectos_skill_source
link_myprojectos_skill_dirs

# --- 97_gouvernance/ : droit local du projet, présent dès la création (Q7) ----
create_gouvernance_readme

wire_settings "$GIT_HOOK_WIRED"

# État de départ de l'accueil : ce qui s'ajoutera sans avoir été montré se verra.
[ -z "$ACCUEIL" ] || (cd "$TARGET" && sh "$REPO/scripts/accord.sh" connaitre)

if [ "$WANT_MERGE" -eq 1 ]; then
    echo ""
    echo "Résumé de la greffe :"
    [ -n "$CREATED" ] && echo "  créés :$CREATED"
    [ -n "$KEPT" ] && echo "  conservés (à relire pour cohérence) :$KEPT"
fi

echo ""
if [ "$HOOKS_MERGE_PENDING" -eq 1 ]; then
    exit 1
fi

if [ -n "$ACCUEIL" ]; then
    echo "MyProjectOS installé. Les fichiers du projet sont prêts pour le cadrage."
    echo "Ouvre ce dossier avec ton assistant et dis « Aide-moi à démarrer ce projet »."
else
    echo "Greffe terminée. Vérifier le projet avec sh scripts/check-project.sh . depuis sa racine."
fi
