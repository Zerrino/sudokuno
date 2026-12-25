"""Construit l'accueil du site (site/index.html en anglais, site/fr/index.html en français) et site/style.css.

    python3 site-src/build.py

Sources : page.html (un seul gabarit), text.json (textes FR et EN), base.css. Les couleurs des thèmes viennent de
ios/Sudokuno/DesignSystem/Theme.swift, les symboles du catalogue d'assets de l'app : rien n'est recopié à la main.
"""
import html
import json
import re
import shutil
from pathlib import Path

HERE = Path(__file__).parent
ROOT = HERE.parent
SITE = ROOT / "site"
SYMBOLS = ROOT / "ios/Sudokuno/Assets.xcassets/Symbols"
THEMES = ["indigo", "ocean", "forest", "sand", "rose", "graphite"]

# Grilles produites par SudokuKit (PuzzleFactory.make) : le code rouvre exactement la même grille dans l'app.
HERO = ("SKN1-F-0000-0000-001Z-A4", "065908002408603500000002010206007035003000900710309608650100000000006459900835260")
LEVELS = [
    ("easy", "SKN1-F-0000-0000-0016-96", "604708032370020640092360000203040000060200010000600407700006890549830070800901004"),
    ("medium", "SKN1-M-0000-0000-001Z-AB", "367080500000500036150230008083000250040000090002000460200041080090002000008090620"),
    ("hard", "SKN1-D-0000-0000-0016-9M", "000080000030005678080706030100000460074000580062000007020801050846500020000060000"),
    ("expert", "SKN1-E-0000-0000-001Z-AS", "000081070030200800800950400540000091007000520210000006005064002004009050090530000"),
    ("diabolical", "SKN1-Z-0000-0000-0000-96", "001056000354002006090070500400009050008000400060700002009030080200900145000210300"),
    ("legend", "SKN1-C-GMJ4-S1J4-HGH0-9092-0D0G-QGN2-2G1R-N681-PC89",
     "100007090030020008009600500005300900010080002600004000300000010040000007007000300"),
]


def theme_css():
    src = (ROOT / "ios/Sudokuno/DesignSystem/Theme.swift").read_text()
    light_src, dark_src = src.split("var light: ThemeColors", 1)[1].split("var dark: ThemeColors", 1)
    fixed = dict(re.findall(r"static let (\w+) = Color\(light: 0x(\w{6}, dark: 0x\w{6})\)", src))
    fixed = {k: re.findall(r"[0-9A-F]{6}", v) for k, v in fixed.items()}
    error = re.search(r"static let error: .*?0x(\w{6}), 0x(\w{6})", src).groups()
    fill = re.search(r"static let errorFill: .*?0x(\w{6}), 0x(\w{6})", src).groups()

    def block(text, name):
        body = re.search(rf"case \.{name}: ThemeColors\((.*?)\)", text, re.S).group(1)
        found = re.findall(r"(\w+): 0x(\w{6})", body)
        assert len(found) == 14, name
        return "".join(f"--{k}:#{v};" for k, v in found)

    def shared(i):
        return (f"--hintRegion:#{fixed['hintRegion'][i]};--hintCell:#{fixed['hintCell'][i]};"
                f"--error:#{error[i]};--errorFill:#{fill[i]};--success:#{fixed['success'][i]};")

    def sheet(text, i):
        out = [f":root{{{shared(i)}{block(text, 'indigo')}}}"]
        out += [f":root[data-theme={t}]{{{block(text, t)}}}" for t in THEMES[1:]]
        return "\n".join(out)

    # Pastilles de choix : la couleur pleine de chaque thème, quel que soit le thème actif.
    def swatches(text):
        rows = []
        for t in THEMES:
            c = re.search(r"accentStrong:#(\w{6})", block(text, t)).group(1)
            rows.append(f".swatch[data-set-theme={t}] i{{background:#{c}}}")
        return "\n".join(rows)

    return (f"{sheet(light_src, 0)}\n{swatches(light_src)}\n@media (prefers-color-scheme: dark){{\n"
            f"{sheet(dark_src, 1)}\n{swatches(dark_src)}\n}}\n")


def symbol_css():
    out = []
    (SITE / "sym").mkdir(exist_ok=True)
    for name in ("shapes", "cats"):
        for d in range(1, 10):
            shutil.copy(SYMBOLS / f"sym-{name}-{d}.imageset/sym-{name}-{d}.svg", SITE / f"sym/{name}-{d}.svg")
            url = f"url(sym/{name}-{d}.svg)"
            prop = f"-webkit-mask-image:{url};mask-image:{url}" if name == "shapes" else f"background-image:{url}"
            out.append(f":root[data-sym={name}] .g[data-d='{d}']{{{prop}}}")
    return "\n".join(out) + "\n"


def mini(givens, label):
    """Vignette d'une grille : chiffres de départ et traits, en SVG."""
    digits = "".join(f'<text x="{i % 9 * 10 + 5}" y="{i // 9 * 10 + 7.9}">{v}</text>'
                     for i, v in enumerate(givens) if v != "0")
    thin = "".join(f"M{k * 10} 0V90M0 {k * 10}H90" for k in range(1, 9) if k % 3)
    bold = "".join(f"M{k * 10} 0V90M0 {k * 10}H90" for k in (3, 6))
    return (f'<svg class="mini" viewBox="-1 -1 92 92" role="img" aria-label="{html.escape(label)}">'
            f'<rect class="paper" width="90" height="90" rx="3.5"/><path class="thin" d="{thin}"/>'
            f'<path class="bold" d="{bold}"/><rect class="frame" width="90" height="90" rx="3.5"/>{digits}</svg>')


def board(givens, t):
    """Grille de départ, avec la zone du premier indice déjà colorée (site.js recalcule la même chose)."""
    def peers(i):
        r, c = divmod(i, 9)
        return [j for j in range(81) if j // 9 == r or j % 9 == c or (j // 27 == i // 27 and j % 9 // 3 == c // 3)]
    first = next(i for i in range(81) if givens[i] == "0" and len({givens[j] for j in peers(i)} - {"0"}) == 8)
    box = first // 27 * 3 + first % 9 // 3
    rows = []
    for r in range(9):
        cells = []
        for c in range(9):
            i = r * 9 + c
            v = givens[i]
            cls = "cell" + (" given" if v != "0" else "") + (" region" if i // 27 * 3 + c // 3 == box else "")
            state = t["js"]["given"].replace("%s", v) if v != "0" else t["js"]["empty"]
            label = t["js"]["cell"].replace("%r", str(r + 1)).replace("%c", str(c + 1)) + ", " + state
            glyph = f'<span class="g" data-d="{v}">{v}</span>' if v != "0" else ""
            cells.append(f'<button type="button" role="gridcell" class="{cls}" tabindex="{0 if i == 0 else -1}" '
                         f'aria-label="{html.escape(label)}">{glyph}</button>')
        rows.append(f'<div role="row">{"".join(cells)}</div>')
    return "\n".join(rows), t["js"]["look"].replace("%s", str(box + 1))


def build(lang, t):
    base = "" if lang == "en" else "../"
    grid, look = board(HERO[1], t)
    levels = "\n".join(
        f'<li><a href="{base}p/?c={code}">{mini(g, t["miniAlt"].replace("%s", t["levels"][key]["name"]))}'
        f'<strong>{t["levels"][key]["name"]}</strong></a><p>{t["levels"][key]["text"]}</p></li>'
        for key, code, g in LEVELS)
    faq = "\n".join(f"<details><summary>{q}</summary><p>{a}</p></details>" for q, a in t["faq"])
    themes = "".join(f'<button type="button" class="swatch" data-set-theme="{k}" aria-pressed="{str(k == "indigo").lower()}">'
                     f"<i></i>{t['themes'][k]}</button>" for k in THEMES)
    values = {k: v for k, v in t.items() if isinstance(v, str)}
    values.update(lang=lang, base=base, board=grid, look=look, levels=levels, faq=faq, themes=themes,
                  heroCode=HERO[0], heroGivens=HERO[1],
                  tiles="".join(f'<span class="tile"><span class="g" data-d="{d}">{d}</span></span>' for d in range(1, 10)),
                  keys="".join(f'<button type="button" data-key="{d}" aria-label="{d}"><span class="g" data-d="{d}">{d}</span></button>'
                               for d in range(1, 10)),
                  strings=html.escape(json.dumps(t["js"], ensure_ascii=False)),
                  url="https://sudokuno.app/" + ("" if lang == "en" else "fr/"),
                  other="fr/" if lang == "en" else "../?en")
    page = re.sub(r"\{\{(\w+)\}\}", lambda m: values[m.group(1)], (HERE / "page.html").read_text())
    out = SITE / ("index.html" if lang == "en" else "fr/index.html")
    out.parent.mkdir(exist_ok=True)
    out.write_text(page)


texts = json.loads((HERE / "text.json").read_text())


def shape(v):
    return {k: shape(x) for k, x in v.items()} if isinstance(v, dict) else len(v) if isinstance(v, list) else 0


assert shape(texts["en"]) == shape(texts["fr"]), "textes FR et EN différents"
for code, content in texts.items():
    build(code, content)
(SITE / "style.css").write_text("/* Fichier généré par site-src/build.py : modifier site-src/base.css. */\n"
                                + theme_css() + (HERE / "base.css").read_text() + symbol_css())
print("site/index.html, site/fr/index.html, site/style.css")
