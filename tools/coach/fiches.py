#!/usr/bin/env python3
"""Fiches du Coach : écrit le code du moteur à partir des données françaises de ce dossier.

    python3 tools/coach/fiches.py             réécrit ios/…/Coach/TacticGuides.swift et android/…/coach/TacticGuides.kt
    python3 tools/coach/fiches.py --check     dit seulement si les deux fichiers sont à jour (code de sortie 1 sinon)
    python3 tools/coach/fiches.py --keys      liste les textes des fiches, un par ligne (pour le traducteur)

Sources (une technique ajoutée = un fichier déposé dans chaque dossier, rien d'autre à modifier) :
- textes   : `fiches.json` {technique: fiche}, puis `fiches/<technique>.json` (une fiche, il l'emporte) ;
- exemples : `exemples.json` [exemple], puis `exemples/<technique>.json` (un exemple, il l'emporte).
  `COACH_EXAMPLES=1 swift test …` en cherche un dans `grilles/<technique>.txt` (voir CoachTests.swift).

Les textes sortent en appels `Say("…")` littéraux : c'est la forme que `tools/translations.py` cherche dans les deux
moteurs. L'ordre et la liste des techniques viennent de `Tactic.swift` ; une fiche dont la technique n'y est pas encore
est signalée et laissée de côté.
"""
import glob, json, os, re, sys

HERE = os.path.dirname(os.path.abspath(__file__))
ENGINE = os.path.join(HERE, "..", "..", "ios", "Packages", "SudokuKit", "Sources", "SudokuKit", "Coach")
OUT = os.path.normpath(os.path.join(ENGINE, "TacticGuides.swift"))
OUT_KOTLIN = os.path.normpath(os.path.join(HERE, "..", "..", "android", "sudokukit", "src", "main", "kotlin", "com", "alexafer",
                                           "sudokuno", "kit", "coach", "TacticGuides.kt"))
FIELDS = ("idee", "quand", "reperer", "pourquoi", "piege")


def load(path):
    with open(path, encoding="utf-8") as fh:
        return json.load(fh)


def tactics():
    body = open(os.path.join(ENGINE, "Tactic.swift"), encoding="utf-8").read()
    body = body[body.index("enum Tactic"):body.index("enum Family")]
    return [n.strip() for line in re.findall(r"^\s*case (.+)$", body, re.M) for n in line.split(",")]


def read(kind, listed):
    data = {e["tactic"]: e for e in load(os.path.join(HERE, kind + ".json"))} if listed else load(os.path.join(HERE, kind + ".json"))
    for path in sorted(glob.glob(os.path.join(HERE, kind, "*.json"))):
        name, entry = os.path.splitext(os.path.basename(path))[0], load(path)
        data[name] = entry[name] if set(entry) == {name} else entry
    return data


def cells(candidates):
    """81 ensembles de candidats, deux signes chacun en base 32 (bit 0 = chiffre 1)."""
    digits = "0123456789abcdefghijklmnopqrstuv"
    assert len(candidates) == 81
    return "".join(digits[c >> 5] + digits[c & 31] for c in candidates)


def quoted(text, kotlin):
    assert text and text == text.strip() and not re.search(r'["\\%\n]', text), f"Texte refusé : {text}"
    return '"' + (text.replace("$", "\\$") if kotlin else text) + '"'


def build(kotlin):
    names, guides, examples = tactics(), read("fiches", False), read("exemples", True)
    unknown = sorted((set(guides) | set(examples)) - set(names))
    if unknown:
        print("Pas encore dans Tactic.swift, laissés de côté :", ", ".join(unknown), file=sys.stderr)
    for what, data in (("fiche", guides), ("exemple", examples)):
        missing = [n for n in names if n not in data]
        if missing:
            print(f"Sans {what} :", ", ".join(missing), file=sys.stderr)
    say = lambda t: f"Say({quoted(t, kotlin)})"
    sep = " = " if kotlin else ": "
    lines = []
    for n in names:
        if n not in guides:
            continue
        g = guides[n]
        assert all(g.get(f) for f in FIELDS), f"Champ manquant : {n}"
        steps = ",\n".join("                    " + say(t) for t in g["reperer"])
        opening, closing = ("listOf(", ")") if kotlin else ("[", "]")
        case = f'        "{n}" -> TacticGuide(' if kotlin else f"        case .{n}:\n            TacticGuide("
        lines.append(case)
        lines.append(f"                idea{sep}{say(g['idee'])},")
        lines.append(f"                whenToLook{sep}{say(g['quand'])},")
        lines.append(f"                spotting{sep}{opening}\n{steps},\n                {closing},")
        lines.append(f"                why{sep}{say(g['pourquoi'])},")
        lines.append(f"                trap{sep}{say(g['piege'])},")
        e = examples.get(n)
        if e:
            assert re.fullmatch(r"\d{81}", e["givens"]) and re.fullmatch(r"\d{81}", e["values"]), n
            lines.append(f"                example{sep}CoachExample(givens{sep}\"{e['givens']}\",")
            lines.append(f"                                      values{sep}\"{e['values']}\",")
            lines.append(f"                                      candidates{sep}\"{cells(e['candidates'])}\"))")
        else:
            lines.append(f"                example{sep}{'null' if kotlin else 'nil'})")
    body = "\n".join(lines)
    note = "Écrit par tools/coach/fiches.py à partir de tools/coach/fiches*.json et exemples*.json : ne pas modifier ici."
    if kotlin:
        return f"// {note}\npackage com.alexafer.sudokuno.kit.coach\n\ninternal fun writtenGuide(id: String): TacticGuide? =\n    when (id) {{\n{body}\n        else -> null\n    }}\n"
    return f"// {note}\nextension TacticGuide {{\n    static func written(_ tactic: Tactic) -> TacticGuide? {{\n        switch tactic {{\n{body}\n        default: nil\n        }}\n    }}\n}}\n"


def main():
    args = sys.argv[1:]
    if args[:1] == ["--keys"]:
        guides = read("fiches", False)
        seen = {}
        for n in tactics():
            for f in FIELDS:
                v = guides.get(n, {}).get(f, [])
                for t in v if isinstance(v, list) else [v]:
                    seen.setdefault(t, None)
        print("\n".join(seen))
    elif args[:1] == ["--check"]:
        for path in (OUT, OUT_KOTLIN):
            if not os.path.exists(path) or open(path, encoding="utf-8").read() != build(path == OUT_KOTLIN):
                sys.exit(f"{os.path.basename(path)} n'est pas à jour : python3 tools/coach/fiches.py")
        print("À jour.")
    else:
        for path in (OUT, OUT_KOTLIN):
            text = build(path == OUT_KOTLIN)
            with open(path, "w", encoding="utf-8") as fh:
                fh.write(text)
            print(f"{text.count('TacticGuide(')} fiches → {os.path.relpath(path)}")


if __name__ == "__main__":
    main()
