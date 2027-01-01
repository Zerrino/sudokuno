"""Compare la note aux temps moyens de vrais joueurs.

Donnees (CC0) : https://github.com/synnwang/sudoku_dataset_difficulty, fichier sudoku_records_20250407.xls.
  python3 temps_humains.py preparer <fichier.xls> <grilles.txt>      (demande xlrd)
  niveaux noter <grilles.txt> > <notes.csv>
  python3 temps_humains.py comparer <fichier.xls> <notes.csv>        (demande xlrd)
Aucune dependance pour les statistiques : rho de Spearman ecrit ici.
"""
import sys
import xlrd

def lignes(xls):
    s = xlrd.open_workbook(xls).sheet_by_index(0)
    return [(int(r[0]), r[1], int(r[2]), r[3]) for r in map(s.row_values, range(s.nrows)) if len(str(r[1])) == 81]

def rangs(v):
    o = sorted(range(len(v)), key=v.__getitem__); out = [0.0] * len(v); i = 0
    while i < len(o):
        j = i
        while j + 1 < len(o) and v[o[j + 1]] == v[o[i]]: j += 1
        for k in range(i, j + 1): out[o[k]] = (i + j) / 2
        i = j + 1
    return out

def rho(a, b):
    a, b = rangs(a), rangs(b); n = len(a); ma, mb = sum(a) / n, sum(b) / n
    return sum((x - ma) * (y - mb) for x, y in zip(a, b)) / (sum((x - ma) ** 2 for x in a) * sum((y - mb) ** 2 for y in b)) ** .5

def mediane(v):
    v = sorted(v); n = len(v); return (v[(n - 1) // 2] + v[n // 2]) / 2

if sys.argv[1] == "preparer":
    with open(sys.argv[3], "w") as f:
        for i, g, _, _ in lignes(sys.argv[2]): f.write(f"H{i};{g}\n")
else:
    temps = {f"H{i}": t for i, _, _, t in lignes(sys.argv[2])}
    notes = [(l.split(";")[0], int(l.split(";")[1])) for l in open(sys.argv[3])]
    x, t = [n for _, n in notes], [temps[i] for i, _ in notes]
    print("grilles", len(x), "rho(note, temps) = %.3f" % rho(x, t))
    for lo, hi in [(10, 14), (14, 16), (16, 20), (20, 22), (22, 24), (24, 26), (26, 28), (28, 30), (30, 40), (40, 50), (50, 60), (60, 70)]:
        m = [b for a, b in zip(x, t) if lo <= a < hi]
        if m: print("note %.1f a %.1f : %4d grilles, temps median %4d s" % (lo / 10, (hi - 1) / 10, len(m), mediane(m)))
