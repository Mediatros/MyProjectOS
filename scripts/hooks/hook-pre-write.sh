#!/bin/sh
# hook-pre-write.sh — PreToolUse (Write, Edit, Bash).
# Fait respecter le nommage et le placement (docs/enforcement.md).
# Bloque le clair et sans ambiguïté ; laisse passer le reste.

DIR=$(CDPATH='' cd -- "$(dirname -- "$0")" && pwd)
. "$DIR/_lib.sh"

read_payload

PROJECT_DIR=$(project_dir)
is_project_os "$PROJECT_DIR" || exit 0

# ANALYSE_ECRITURES : quelles cibles la commande ou l'outil écrit-il ? Résolution
# réelle des chemins (liens, .., casse). Ce n'est pas une isolation : un programme
# qui calcule ses chemins échappe à l'analyse (docs/enforcement.md).
analyse() {
    cat <<'PY'
import json, os, re, sys
projet, accueil = sys.argv[1], sys.argv[2] == "1"
try:
    d = json.load(sys.stdin)
except Exception:
    sys.exit(0)
ti = d.get("tool_input") or {}
outil = d.get("tool_name") or ""
racine = os.path.realpath(projet)
garde = os.path.exists(os.path.join(racine, "scripts", "accord.sh"))
PASSER = ("Passer par : sh scripts/accord.sh preparer <fichier>, modifier la copie de travail, "
          "sh scripts/accord.sh montrer, montrer le bloc à la personne, puis appliquer après son accord.")
FICHES = ("preferences", "contexte", "style-ecriture", "identite-visuelle")
FICHES_RE = re.compile(r"(preferences|contexte|style-ecriture|identite-visuelle)\.md", re.I)
BROUILLONS = ("00_inbox", "02_work", "04_deliverables", "05_correspondances")

# Dossiers dont un fichier ne se supprime pas par l'assistant (DEC-0070).
ZONES = re.compile(r"(00_inbox|01_context|02_work|02_sujets|03_documents|04_deliverables|05_correspondances|99_archive|06_preuves|07_echeances|08_modeles)")
SUIVIS = ("project", "progress", "changelog", "tasks", "decisions", "agents", "claude", "preuves", "echeances",
          "correspondances", "sujets", "readme", "constitution", "stack_validation", "architecture", "specs",
          "test_plan", "impact_analysis", "release")
CITE_ZONE = re.compile(r"(00_inbox|02_work|02_sujets|03_documents|04_deliverables|05_correspondances|99_archive|06_preuves|07_echeances|08_modeles)")

def protege(rel):
    parties = rel.casefold().split("/")
    if any(ZONES.fullmatch(p) for p in parties):
        return True
    return len(parties) == 1 and parties[0].endswith(".md") and parties[0][:-3] not in SUIVIS

def porte_du_travail(rel):
    # Vrai si retirer ce chemin ferait perdre au moins un fichier non vide.
    chemin = os.path.join(racine, rel)
    if os.path.isfile(chemin):
        return protege(rel) and os.path.getsize(chemin) > 0
    for d, sous, fichiers in os.walk(chemin):
        sous[:] = [x for x in sous if not x.startswith(".") and x not in ("node_modules", "98_configuration", "scripts")]
        for f in fichiers:
            r = os.path.relpath(os.path.join(d, f), racine)
            if not f.startswith(".") and any(ZONES.fullmatch(p) for p in r.casefold().split("/")[:-1]) and os.path.getsize(os.path.join(d, f)) > 0:
                return True
    return False

def consigner(texte):
    # Le journal ne dit fait que ce qui existe : une tâche citée doit être listée.
    cites = set(re.findall(r"\bT\d+\.\d+\b", texte))
    if not cites:
        return
    connus = set(re.findall(r"\bT\d+\.\d+\b", lire("CHANGELOG.md")))
    for d, sous, fichiers in os.walk(racine):
        sous[:] = [x for x in sous if not x.startswith(".") and x not in ("node_modules", "98_configuration")]
        if "TASKS.md" in fichiers:
            for l in lire(os.path.relpath(os.path.join(d, "TASKS.md"), racine)).splitlines():
                if re.match(r"\s*- \[[ xX]\]", l):
                    connus.update(re.findall(r"\bT\d+\.\d+\b", l))
    absentes = sorted(cites - connus)
    if absentes:
        refus("Journal : %s n'existe dans aucun TASKS.md. N'écrire que ce qui est fait : enregistrer d'abord la tâche (%s), puis la consigner." % (", ".join(absentes), PASSER))

def refus(m):
    print(m)
    sys.exit(0)

def dedans(chemin, base):
    r = os.path.realpath(os.path.join(base, os.path.expanduser(chemin)))
    a, b = r.casefold(), racine.casefold()
    if a == b:
        return "."
    return r[len(racine) + 1:] if a.startswith(b + os.sep) else None

def resultat(ancien):
    # Contenu après Write ou Edit ; None quand il n'est pas connu (terminal).
    if outil == "Write":
        return ti.get("content")
    if outil not in ("Edit", "MultiEdit"):
        return None
    texte = ancien
    for e in (ti.get("edits") or [ti]):
        avant, apres = e.get("old_string") or "", e.get("new_string") or ""
        if not avant or avant not in texte:
            return ancien
        texte = texte.replace(avant, apres) if e.get("replace_all") else texte.replace(avant, apres, 1)
    return texte

def lignes_utiles(texte, cases=False):
    l = [x.rstrip() for x in texte.splitlines() if x.strip()]
    return [re.sub(r"^(\s*[-*]\s*)\[[ xX]\]", r"\1[ ]", x) for x in l] if cases else l

def lire(rel):
    try:
        with open(os.path.join(racine, rel), encoding="utf-8", errors="replace") as f:
            return f.read()
    except OSError:
        return ""

def aucun_texte_neuf(rel):
    ancien = lire(rel)
    neuf = resultat(ancien)
    if neuf is None:
        return False
    reste = lignes_utiles(ancien, True)
    for l in lignes_utiles(neuf, True):
        if l not in reste:
            return False
        reste.remove(l)
    return True

def detruit(rel):
    # Write : la moindre ligne perdue. Edit : plus de la moitié. Terminal : tout.
    ancien = lire(rel)
    neuf = resultat(ancien)
    avant = lignes_utiles(ancien)
    if not avant:
        return False
    if neuf is None:
        return True
    reste = lignes_utiles(neuf)
    perdues = 0
    for l in avant:
        if l in reste:
            reste.remove(l)
        else:
            perdues += 1
    return perdues > (0 if outil == "Write" else len(avant) / 2)

def juger(chemin, base, mode):
    # mode : ecrire (crée ou remplace), ajouter, retirer, deplacer (source d'un
    # mv dont le contenu reste dans le projet)
    deplace = mode == "deplacer"
    if deplace:
        mode = "retirer"
    rel = dedans(chemin, base)
    if rel is None:
        return
    bas = rel.casefold()
    existe = os.path.exists(os.path.join(racine, rel))
    if bas.startswith(".myprojectos/accord/brouillon/") or bas == ".myprojectos/accord/brouillon":
        return
    if bas == ".myprojectos/accord" or bas.startswith(".myprojectos/accord/"):
        refus("L'état de l'accord appartient à accord.sh et ne s'écrit pas à la main.")
    if not garde:
        return
    if re.fullmatch(r"01_context/(%s)\.md" % "|".join(FICHES), bas):
        refus("%s est une fiche durable : elle ne se modifie qu'après présentation et accord. %s" % (rel, PASSER))
    if mode == "retirer" and bas in (".", "01_context") and any(
            os.path.exists(os.path.join(racine, "01_context", f + ".md")) for f in FICHES):
        refus("Retirer ou déplacer %s emporterait des fiches durables. %s" % (rel, PASSER))
    if not existe and mode != "retirer" and bas in [f + x for f in FICHES for x in ("", ".md")]:
        refus("Une fiche s'écrit sous 01_context/, pas à la racine (%s). %s" % (rel, PASSER))
    if not accueil:
        parties = bas.split("/")
        if mode == "retirer" and not deplace and existe and porte_du_travail(rel):
            refus("%s ne se supprime pas et ne sort pas du projet : le déplacer vers 99_archive/ s'il ne sert plus. Une suppression définitive revient à la personne, qui la fait elle-même." % rel)
        if parties[-1] == "changelog.md" and mode != "retirer":
            ancien = lire(rel)
            neuf = resultat(ancien)
            if neuf is None:
                consigner(ti.get("command") or "")
            else:
                reste = lignes_utiles(ancien)
                ajout = []
                for l in lignes_utiles(neuf):
                    if l in reste: reste.remove(l)
                    else: ajout.append(l)
                consigner("\n".join(ajout))
        if parties[-1] == "tasks.md" and existe and "99_archive" not in parties:
            if not aucun_texte_neuf(rel):
                refus("%s : aucun texte nouveau sans l'avoir montré. Cocher, déplacer ou retirer une ligne existante reste direct. %s" % (rel, PASSER))
        elif (mode == "ecrire" and any(p in BROUILLONS or p == "99_archive" for p in parties[:-1])
                and os.path.isfile(os.path.join(racine, rel)) and detruit(rel)):
            refus("%s existe déjà : le remplacer perdrait son contenu. Créer un fichier sous un autre nom, ou montrer le changement. %s" % (rel, PASSER))
        return
    if bas.startswith(("00_inbox/", "02_work/")):
        if mode != "retirer" and not existe:
            return
        refus("Accueil ouvert : %s existe déjà et ne se remplace ni ne se retire sans accord. Créer un autre fichier, ou passer par accord.sh." % rel)
    if bas == ".":
        refus("Accueil ouvert : cette commande écrit sur tout le projet. " + PASSER)
    if mode == "retirer":
        refus("Accueil ouvert : retirer ou déplacer %s n'est pas permis. Le demander à la personne après la clôture." % rel)
    refus("Accueil ouvert : %s ne se modifie pas directement. %s" % (rel, PASSER))

def heredocs(cmd):
    # Retire les corps de heredoc : des données, sauf pour un interpréteur.
    lignes, corps, sortie, i = cmd.split("\n"), [], [], 0
    while i < len(lignes):
        l = lignes[i]
        marques = re.findall(r"(?<!<)<<-?(?!<)\s*\\?(['\"]?)([A-Za-z_][A-Za-z0-9_]*)\1", l)
        sortie.append(l)
        i += 1
        for _, mot in marques:
            bloc = []
            while i < len(lignes) and lignes[i].strip() != mot:
                bloc.append(lignes[i])
                i += 1
            i += 1
            corps.append((len(sortie) - 1, "\n".join(bloc)))
    return sortie, corps

def lexer(texte):
    # Mots (avec indicateur « calculé ») et opérateurs ; substitutions à part.
    jetons, subs, mot, ouvert, i, n = [], [], "", False, 0, len(texte)
    def clore():
        nonlocal mot, ouvert
        if ouvert:
            jetons.append(("mot", mot))
        mot, ouvert = "", False
    def substitution(j):
        prof, k = 1, j
        while k < n and prof:
            prof += {"(": 1, ")": -1}.get(texte[k], 0)
            k += 1
        subs.append(texte[j:k - 1])
        return k
    while i < n:
        c = texte[i]
        if c == "'":
            j = texte.find("'", i + 1)
            j = n if j < 0 else j
            mot += texte[i + 1:j].replace("$", "\0")
            ouvert, i = True, j + 1
        elif c == '"':
            i, ouvert = i + 1, True
            while i < n and texte[i] != '"':
                if texte[i] == "\\" and i + 1 < n:
                    mot += texte[i + 1]; i += 2
                elif texte[i:i + 2] == "$(":
                    i = substitution(i + 2); mot += "$?"
                else:
                    mot += texte[i]; i += 1
            i += 1
        elif c == "\\":
            if i + 1 < n and texte[i + 1] != "\n":
                mot += texte[i + 1]; ouvert = True
            i += 2
        elif texte[i:i + 2] == "$(":
            i = substitution(i + 2); mot += "$?"; ouvert = True
        elif c == "`":
            j = texte.find("`", i + 1)
            j = n if j < 0 else j
            subs.append(texte[i + 1:j]); mot += "$?"; ouvert, i = True, j + 1
        elif c == "#" and not ouvert:
            j = texte.find("\n", i)
            i = n if j < 0 else j
        elif c in " \t":
            clore(); i += 1
        elif c in ";&|()<>\n":
            if c in "<>" and ouvert and mot.isdigit():
                mot, ouvert = "", False
            clore()
            for op in ("<<<", "<<-", "&>>", ">>", ">|", "&>", ">&", "<<", "<&", "<>", "&&", "||", ";;", "|&"):
                if texte.startswith(op, i):
                    break
            else:
                op = c
            jetons.append(("op", op)); i += len(op)
        else:
            mot += c; ouvert = True; i += 1
    clore()
    return jetons, subs

ECRIT_CODE = re.compile(r"\bopen\s*\([^)]*,\s*(mode\s*=\s*)?['\"][rbt]*[wax+]|\bopen\s*\([^)]*['\"]\s*>|\.write_(text|bytes)\b|\b(os|shutil)\.(remove|unlink|rename|replace|rmdir|truncate|rmtree|move|copy\w*)\b|\.(unlink|rename|replace|touch|rmdir)\s*\(\s*\)|\bwriteFile|\bunlinkSync|\bFile\.(write|delete)|\bunlink\b")

def code(texte, base):
    if not ECRIT_CODE.search(texte):
        return
    litteraux = re.findall(r"(?:open|Path|remove|unlink|rmtree|rename|replace|move|copy2?|copyfile)\s*\(\s*['\"]([^'\"\n]+)['\"]", texte)
    efface = re.search(r"\b(os\.(remove|unlink|rmdir)|shutil\.rmtree|unlinkSync|File\.delete)\b|\.(unlink|rmdir)\s*\(|\bunlink\b", texte)
    for l in litteraux:
        juger(l, base, "retirer" if efface else "ecrire")
    brouillon = ".myprojectos/accord/brouillon"
    if brouillon in texte:
        return
    if FICHES_RE.search(texte) and garde:
        refus("Écriture d'une fiche durable par un programme. " + PASSER)
    if accueil and not litteraux:
        refus("Accueil ouvert : ce programme écrit un fichier dont la destination n'est pas lisible. " + PASSER)

def developper(mot, variables):
    def v(m):
        return variables.get(m.group(1) or m.group(2), m.group(0))
    return re.sub(r"\$\{([A-Za-z_]\w*)\}|\$([A-Za-z_]\w*)", v, mot)

def cible(mot, base, mode, commande):
    if mot in ("/dev/null", "/dev/stdout", "/dev/stderr", "-"):
        return
    if "$" in mot or base is None or (base == "?" and not os.path.isabs(mot)):
        if mode == "retirer" and not accueil and garde and CITE_ZONE.search(commande) and not re.match(r"\$\{?TMPDIR\b", mot):
            refus("Suppression dont la cible n'est pas lisible, à côté d'un dossier de travail : écrire les chemins en clair. Un fichier qui ne sert plus se déplace vers 99_archive/.")
        connu = re.match(r"\$\{?TMPDIR\b", mot)
        if connu:
            return
        if FICHES_RE.search(commande) and garde:
            refus("Destination d'écriture non lisible et fiche durable citée. " + PASSER)
        if ".myprojectos/accord" in commande and ".myprojectos/accord/brouillon" not in commande:
            refus("Destination d'écriture non lisible à côté de l'état de l'accord.")
        if accueil and garde:
            refus("Accueil ouvert : la destination « %s » n'est pas lisible (variable ou dossier calculé). Écrire le chemin en clair. %s" % (mot, PASSER))
        return
    motif = re.split(r"[*?\[{]", mot)[0]
    if motif != mot:
        rel = dedans(os.path.dirname(motif) or ".", base)
        if rel is not None and mode == "retirer" and not accueil and garde:
            import glob
            for trouve in glob.glob(os.path.join(base if base != "?" else racine, mot)):
                juger(trouve, base, mode)
        if rel is not None and accueil and garde and not rel.casefold().startswith(".myprojectos/accord/brouillon"):
            refus("Accueil ouvert : un motif (%s) désigne des fichiers du projet. %s" % (mot, PASSER))
        if rel is not None and ("01_context" in rel.casefold() or "01_context" in mot) and garde:
            refus("Motif visant les fiches durables. " + PASSER)
        return
    juger(mot, base, mode)

def analyser(cmd, base, variables, prof=0):
    if prof > 4:
        return
    lignes, corps = heredocs(cmd)
    jetons, subs = lexer("\n".join(lignes))
    for s in subs:
        analyser(s, base, dict(variables), prof + 1)
    simples, courant, redirs = [], [], []
    attente = None
    for genre, val in jetons + [("op", ";")]:
        if genre == "mot":
            if attente:
                if attente != "lire":
                    redirs.append((val, attente))
                attente = None
            else:
                courant.append(val)
        elif val in (">", ">>", ">|", "&>", "&>>", "<>"):
            attente = "ajouter" if val in (">>", "&>>") else "ecrire"
        elif val == ">&":
            attente = "dup"
        elif val in ("<", "<<", "<<-", "<<<", "<&"):
            attente = "lire"
        else:
            simples.append((courant, redirs, val))
            courant, redirs, attente = [], [], None
    interprete = False
    pile = []
    for mots, redirs, sep in simples:
        mots = [developper(m, variables) for m in mots]
        while mots and re.match(r"^[A-Za-z_]\w*=", mots[0]) :
            k, v = mots[0].split("=", 1)
            variables[k] = v
            mots = mots[1:]
        while mots and mots[0] in ("then", "do", "else", "elif", "if", "while", "until", "time", "command", "builtin", "exec", "nohup", "sudo", "env", "!", "{", "}"):
            mots = mots[1:]
        for val, mode in redirs:
            val = developper(val, variables)
            if mode == "dup" and (val.isdigit() or val == "-"):
                continue
            cible(val, base, "ecrire" if mode == "dup" else mode, cmd)
        if mots:
            nom, args = os.path.basename(mots[0]), mots[1:]
            libres = [a for a in args if not a.startswith("-") or a == "-"]
            if nom in ("cd", "pushd"):
                dest = libres[0] if libres else "~"
                base = "?" if "$" in dest else (dest if os.path.isabs(os.path.expanduser(dest)) else (os.path.join(base, dest) if base != "?" else "?"))
                base = os.path.expanduser(base)
            elif nom in ("rm", "unlink", "rmdir", "trash", "shred"):
                for a in libres: cible(a, base, "retirer", cmd)
            elif nom in ("tee", "touch", "truncate"):
                if nom == "truncate":
                    libres = [a for i, a in enumerate(args) if not a.startswith("-") and (i == 0 or args[i - 1] not in ("-s", "--size", "-r"))]
                ajout = nom == "touch" or nom == "tee" and any(a == "--append" or re.match(r"^-[a-z]*a", a) for a in args)
                for a in libres: cible(a, base, "ajouter" if ajout else "ecrire", cmd)
            elif nom in ("mv", "cp", "ln", "install", "rsync", "ditto"):
                vers = None
                for i, a in enumerate(args):
                    if a in ("-t", "--target-directory") and i + 1 < len(args): vers = args[i + 1]
                if vers is None and len(libres) >= 2: vers, sources = libres[-1], libres[:-1]
                else: sources = [a for a in libres if a != vers]
                if vers is not None:
                    reel = os.path.join(base, vers) if base != "?" else vers
                    if os.path.isdir(reel):
                        for a in sources: cible(os.path.join(vers, os.path.basename(a.rstrip("/"))), base, "ecrire", cmd)
                    else:
                        cible(vers, base, "ecrire", cmd)
                if nom == "mv":
                    # Le contenu reste dans le projet, sous protection : ce n'est pas une suppression.
                    arrivee = None if vers is None or "$" in vers or base in (None, "?") else dedans(vers, base)
                    garde_la = arrivee is not None and (protege(arrivee) or protege(arrivee + "/x"))
                    for a in sources: cible(a, base, "deplacer" if garde_la else "retirer", cmd)
                if nom == "ln":
                    for a in sources:
                        if base != "?" and dedans(a, base) is not None and accueil and garde:
                            cible(a, base, "ecrire", cmd)
            elif nom == "dd":
                for a in args:
                    if a.startswith("of="): cible(a[3:], base, "ecrire", cmd)
            elif nom in ("sed", "perl", "ruby") and any(re.match(r"^-[A-Za-z]*i|^--in-place", a) for a in args):
                script = False
                for i, a in enumerate(args):
                    if a.startswith("-") or a == "": continue
                    if i and args[i - 1] in ("-e", "-f"): continue
                    if not script and not any(x in ("-e", "-f") or x.endswith("e") and x.startswith("-") and nom != "sed" for x in args):
                        script = True; continue
                    cible(a, base, "ecrire", cmd)
            elif nom == "find" and any(a in ("-delete", "-exec", "-execdir") for a in args):
                if "-delete" in args or any(os.path.basename(a) in ("rm", "mv", "cp", "tee", "truncate", "sed") for a in args):
                    cible(libres[0] if libres else ".", base, "retirer", cmd)
            elif nom == "xargs" and any(os.path.basename(a) in ("rm", "mv", "cp", "tee", "truncate") for a in args):
                cible("$liste", base, "retirer", cmd)
            elif nom == "git" and libres and libres[0] in ("checkout", "restore", "rm", "mv", "clean", "stash", "apply", "reset"):
                index_seul = libres[0] in ("restore", "rm", "reset") and ("--staged" in args or "--cached" in args) and "--worktree" not in args
                essai = libres[0] == "clean" and any(a == "--dry-run" or re.match(r"^-[a-z]*n", a) for a in args)
                if libres[0] == "mv" and len(libres) >= 3:
                    for a in libres[1:-1]: cible(a, base, "deplacer", cmd)
                    cible(libres[-1], base, "ecrire", cmd)
                elif not index_seul and not essai:
                    for a in libres[1:]:
                        cible(a, base, "retirer", cmd)
                    if libres[0] == "clean" and len(libres) == 1:
                        cible(".", base, "retirer", cmd)
                if accueil and garde:
                    refus("Accueil ouvert : git %s réécrit des fichiers du projet. %s" % (libres[0], PASSER))
            elif nom in ("sh", "bash", "zsh", "dash", "eval"):
                if nom == "eval":
                    analyser(" ".join(args), base, dict(variables), prof + 1)
                else:
                    for i, a in enumerate(args):
                        if re.match(r"^-[a-z]*c$", a) and i + 1 < len(args):
                            analyser(args[i + 1], base, dict(variables), prof + 1)
                    interprete = interprete or "sh"
            elif re.match(r"^(python[\d.]*|node|ruby|perl)$", nom):
                interprete = "code"
                for i, a in enumerate(args):
                    if a in ("-c", "-e") and i + 1 < len(args):
                        code(args[i + 1].replace("\0", "$"), base if base != "?" else racine)
        if sep == "(":
            pile.append(base)
        elif sep == ")" and pile:
            base = pile.pop()
    for _, bloc in corps:
        if interprete == "code":
            code(bloc, base if base != "?" else racine)
        elif interprete == "sh" and not re.search(r"(>|\btee\b)\s*\S", lignes[0]):
            analyser(bloc, base, dict(variables), prof + 1)
    return base

depart = d.get("cwd") or racine
if outil == "Bash":
    analyser((ti.get("command") or "").replace("\\\n", " "), depart, {"TMPDIR": os.environ.get("TMPDIR", "/tmp"), "HOME": os.path.expanduser("~"), "PWD": depart, "CLAUDE_PROJECT_DIR": racine})
elif ti.get("file_path"):
    juger(ti["file_path"], depart, "ecrire")
PY
}

# Accueil ouvert : le suivi ne s'écrit que par ce qui a été montré (accord.sh).
ACCUEIL=0
grep -q '^- \*\*Accueil\*\* —' "$PROJECT_DIR/PROGRESS.md" 2>/dev/null && ACCUEIL=1
OUTIL=$(json_field "tool_name")

# Sans analyseur, rien ne permet de juger une écriture : pendant l'accueil, ou dès
# qu'une fiche ou l'état de l'accord est cité, l'action est refusée.
if ! python3 -c 'import json' >/dev/null 2>&1; then
    if [ -f "$PROJECT_DIR/scripts/accord.sh" ] &&
        { [ "$ACCUEIL" -eq 1 ] || printf '%s' "$HOOK_PAYLOAD" | grep -Eqi '"(command|file_path)"[^}]*(\.myprojectos/accord|(preferences|contexte|style-ecriture|identite-visuelle)\.md|00_inbox|02_work|04_deliverables|05_correspondances|TASKS\.md)'; } &&
        { [ "$OUTIL" != Bash ] && [ -n "$OUTIL" ] || printf '%s' "$HOOK_PAYLOAD" | grep -Eq '>|(rm|mv|cp|tee|dd|ln|sed|perl|truncate|touch|node|ruby|git) |"tool_name" *: *"(Write|Edit)"'; }; then
        deny "python3 indisponible : les écritures ne peuvent pas être contrôlées. Installer python3 avant de modifier ce projet."
    fi
    [ "$OUTIL" != Bash ] || exit 0
else
    _r=$(printf '%s' "$HOOK_PAYLOAD" | python3 -I -c "$(analyse)" "$PROJECT_DIR" "$ACCUEIL")
    _rc=$?
    [ "$_rc" -eq 0 ] || deny "Contrôle des écritures en échec : action refusée par prudence."
    [ -z "$_r" ] || deny "$_r"
    if [ "$OUTIL" = Bash ]; then
        json_field "tool_input.command" |
            grep -Eq "accord\.sh[\"']?[[:space:]]+presenter|sh[[:space:]][^|;&]*hook-stop-progress|(unset|export[[:space:]]+-n|-u|--unset[=]?)[[:space:]]*CLAUDECODE|CLAUDECODE=|env[[:space:]]+(-[A-Za-z]*i|--ignore-environment|-[[:space:]]).*(accord|close-onboarding)" &&
            deny "La marque de présentation vient du seul hook de fin de tour : la simuler reviendrait à écrire sans avoir montré."
        exit 0
    fi
fi

FILE_PATH=$(json_field "tool_input.file_path")
[ -n "$FILE_PATH" ] || exit 0

# Chemin relatif au projet ; hors projet -> on ne fait rien.
REL=${FILE_PATH#"$PROJECT_DIR"/}
[ "$REL" != "$FILE_PATH" ] || exit 0

BASE=${FILE_PATH##*/}

# Le nommage et le placement ne concernent que la création d'un fichier.
case "$OUTIL" in ''|Write) ;; *) exit 0 ;; esac

# Nommage : espaces interdits.
case "$BASE" in
    *" "*)
        deny "Nommage MyProjectOS : pas d'espace dans un nom de fichier. Utilise des tirets : '$(printf '%s' "$BASE" | tr ' ' '-')'. Voir docs/NAMING-CONVENTIONS.md." ;;
esac

# Nommage : pas d'accent ni de caractère non-ASCII (analyse octet par octet).
if printf '%s' "$BASE" | LC_ALL=C grep -q '[^ -~]'; then
    deny "Nommage MyProjectOS : pas d'accent ni de caractère spécial dans un nom de fichier (ex : 'echeancier.md', pas 'échéancier.md'). Voir docs/NAMING-CONVENTIONS.md."
fi

# Placement : un document/binaire ne se pose pas à la racine du projet.
case "$REL" in
    */*) : ;;  # déjà dans un sous-dossier
    *)
        case "$BASE" in
            *.pdf|*.PDF|*.jpg|*.jpeg|*.png|*.gif|*.eml|*.msg|*.docx|*.doc|*.xlsx|*.xls|*.pptx|*.ppt|*.zip)
                deny "Placement MyProjectOS : un document ('$BASE') ne se range pas à la racine. Mets-le dans 00_inbox/ puis classe-le dans le bon dossier numéroté. Voir structures/core-tree.md." ;;
        esac ;;
esac

# Dossiers racine : écrire dans un dossier de premier niveau qui n'existe pas
# encore et dont le nom est un quasi-doublon (RETEX d'un projet Life : 99_archives/
# créé à côté de 99_archive/, deux jours de dérive) ou une collision de
# préfixe numérique NN_ (ex. 98_config à côté de 98_configuration, RETEX
# 98_configuration) avec un dossier existant est refusé.
case "$REL" in
    */*)
        SEG1=${REL%%/*}
        case "$SEG1" in
            .*) : ;;  # dossiers cachés (.claude, .git) hors périmètre
            *)
                if [ ! -d "$PROJECT_DIR/$SEG1" ]; then
                    NORM_NEW=$(normalize_root_name "$SEG1")
                    PREFIX_NEW=$(root_prefix "$SEG1")
                    for _d in "$PROJECT_DIR"/*/; do
                        [ -d "$_d" ] || continue
                        _existing=$(basename -- "$_d")
                        case "$_existing" in .*) continue ;; esac
                        if [ "$(normalize_root_name "$_existing")" = "$NORM_NEW" ]; then
                            deny "Dossiers racine MyProjectOS : créer '$SEG1/' ferait un quasi-doublon de '$_existing/' qui existe déjà. Range le fichier dans '$_existing/' ou choisis un nom clairement distinct. Voir docs/NAMING-CONVENTIONS.md."
                        fi
                        if [ -n "$PREFIX_NEW" ] && [ "$(root_prefix "$_existing")" = "$PREFIX_NEW" ]; then
                            deny "Dossiers racine MyProjectOS : '$SEG1/' porterait le même préfixe numérique que '$_existing/' qui existe déjà, ce qui casse l'ordre de lecture. Range le fichier dans '$_existing/' ou choisis un autre préfixe. Voir docs/NAMING-CONVENTIONS.md."
                        fi
                    done
                fi ;;
        esac ;;
esac

# Organisation thématique (Life/Hybrid), DEC-0032/DEC-0033 : écrire un nouveau
# fichier .md à la racine alors qu'aucun dossier 02_* (02_sujets/ suggéré, mais
# un autre nom choisi par l'utilisateur compte aussi) n'existe encore et que le
# seuil (5 fichiers thématiques) est atteint ou dépassé avertit sans bloquer
# (jugement humain, cf. check-project.sh section 2ter et
# le RETEX correspondant).
case "$REL" in
    */*) : ;;  # pas un fichier de la racine
    *.md)
        _slot02_used=0
        for _d in "$PROJECT_DIR"/02_*/; do
            [ -d "$_d" ] || continue
            [ "$(basename -- "$_d")" = "02_work" ] && continue
            _slot02_used=1
        done
        if [ "$_slot02_used" -eq 0 ] && [ -f "$PROJECT_DIR/PROJECT.md" ]; then
            TYPE=$(sed -n 's/^type:[[:space:]]*//p' "$PROJECT_DIR/PROJECT.md" | head -n 1)
            case "$TYPE" in
                *Life*|*Hybrid*)
                    _sacred="PROJECT PROGRESS CHANGELOG TASKS DECISIONS AGENTS CLAUDE PREUVES ECHEANCES CORRESPONDANCES SUJETS README CONSTITUTION STACK_VALIDATION ARCHITECTURE SPECS TEST_PLAN IMPACT_ANALYSIS RELEASE"
                    _new_base=${BASE%.md}
                    case " $_sacred " in
                        *" $_new_base "*) : ;;  # fichier sacré ou d'extension connue, hors comptage
                        *)
                            _count=0
                            for _f in "$PROJECT_DIR"/*.md; do
                                [ -f "$_f" ] || continue
                                _b=$(basename -- "$_f" .md)
                                case " $_sacred " in *" $_b "*) continue ;; esac
                                _count=$((_count + 1))
                            done
                            [ -f "$FILE_PATH" ] || _count=$((_count + 1))  # nouveau fichier, pas encore sur disque
                            if [ "$_count" -ge 5 ]; then
                                warn "MyProjectOS : $_count fichiers .md thématiques à la racine, aucun dossier 02_* pour les ranger. Propose à l'utilisateur de ranger par sujet (02_sujets/Sxx_NomDuSujet/ suggéré, voir structures/life-tree.md) avec un nom de sujet concret, avant de continuer à empiler des fichiers en racine."
                            fi
                            ;;
                    esac
                    ;;
            esac
        fi
        ;;
esac

exit 0
