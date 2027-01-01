# Vérificateur indépendant des fichiers livrés : aucune aide du moteur Swift, pas même pour lire le format.
# python3 -I verifier_fichiers.py puzzle-bank.bin daily-puzzles.bin [part parts]
#   part parts : ne résout qu'une grille sur `parts` (pour couper le calcul) ; les doublons sont toujours cherchés partout.
import sys, collections, itertools
U = [[r*9+c for c in range(9)] for r in range(9)] + [[r*9+c for r in range(9)] for c in range(9)]
U += [[(b//3*3+k//3)*9 + b % 3*3 + k % 3 for k in range(9)] for b in range(9)]
P = [sorted({x for u in U if i in u for x in u} - {i}) for i in range(81)]
UC = [[u for u in U if i in u] for i in range(81)]
SEMAINE = [1, 2, 2, 3, 3, 4, 4]

def lire(chemin):
    o = open(chemin, 'rb').read()
    h = 0x811C9DC5
    for x in o[:-4]: h = (h ^ x) * 0x01000193 & 0xFFFFFFFF
    assert o[:4] == b'SKNB' and o[4] == 1 and h == int.from_bytes(o[-4:], 'big'), 'en-tête ou somme'
    pos, out = 8 + 3*o[7], []
    for k in range(o[7]):
        niveau, n = o[8+3*k], int.from_bytes(o[9+3*k:11+3*k], 'big')
        for j in range(n):
            note = o[pos]
            bits = ''.join(f'{x:08b}' for x in o[pos+1:pos+55])
            la = [i for i in range(81) if bits[i] == '1']
            g = [0]*81
            for m, i in enumerate(la): g[i] = int(bits[81+4*m:85+4*m], 2) + 1
            fin = 81 + 4*len(la)
            pos += 1 + (fin+7)//8
            assert max(g) <= 9 and '1' not in bits[fin:(fin+7)//8*8], 'bits'
            out.append((niveau or SEMAINE[j % 7], note, g))
    assert pos == len(o) - 4, 'longueur'
    return out

def candidats(g):
    return [0 if g[i] else 1022 & ~sum({1 << g[p] for p in P[i]}) for i in range(81)]

def solutions(g, limite=2):
    """Toutes les solutions, jusqu'à `limite`."""
    out = []
    def pose(ca, v, i, d):
        v[i], ca[i] = d, 0
        for p in P[i]: ca[p] &= ~(1 << d)
    def cherche(ca, v):
        best = None
        for i in range(81):
            if not v[i]:
                n = ca[i].bit_count()
                if n == 0: return
                if best is None or n < best[0]: best = (n, i)
                if n == 1: break
        if best is None: out.append(v); return
        for d in range(1, 10):
            if ca[best[1]] >> d & 1:
                c2, v2 = ca[:], v[:]
                pose(c2, v2, best[1], d); cherche(c2, v2)
                if len(out) >= limite: return
    for i in range(81):
        if g[i] and any(g[p] == g[i] for p in P[i]): return []
    cherche(candidats(g), g[:])
    return out

def singletons(g, nus):
    """Se résout-elle avec des singletons cachés seuls (et nus, si `nus`) ?"""
    v, ca = g[:], candidats(g)
    while True:
        coup = None
        for u in U:
            for d in range(1, 10):
                w = [i for i in u if ca[i] >> d & 1]
                if len(w) == 1: coup = (w[0], d); break
            if coup: break
        if not coup and nus: coup = next(((i, ca[i].bit_length()-1) for i in range(81) if ca[i].bit_count() == 1), None)
        if not coup: return 0 not in v
        i, d = coup
        v[i], ca[i] = d, 0
        for p in P[i]: ca[p] &= ~(1 << d)

def invariant(s):
    """Ne dépend pas de la présentation : longueurs des cycles entre les lignes de chaque bande et les colonnes de chaque pile."""
    def cycles(a, b):
        m, vu, out = dict(zip(a, b)), set(), []
        for x in a:
            n = 0
            while x not in vu: vu.add(x); x = m[x]; n += 1
            if n: out.append(n)
        return tuple(sorted(out))
    L = [s[9*r:9*r+9] for r in range(9)]; C = [s[c::9] for c in range(9)]
    cote = lambda X: tuple(sorted(tuple(sorted(cycles(X[3*b+i], X[3*b+j]) for i, j in ((0, 1), (0, 2), (1, 2)))) for b in range(3)))
    return tuple(sorted((cote(L), cote(C))))

ORDRES = [[3*s[k//3] + (a, b, c)[k//3][k % 3] for k in range(9)] for s in itertools.permutations(range(3)) for a in itertools.permutations(range(3)) for b in itertools.permutations(range(3)) for c in itertools.permutations(range(3))]
def equivalentes(s, t):
    """La solution `t` est-elle `s` présentée autrement ? Essaie chaque placement de la ligne 1 et des colonnes de `t` sur `s`."""
    t0 = [t[9*r:9*r+9] for r in range(9)]
    for base in (s, [s[9*c+r] for r in range(9) for c in range(9)]):
        for cols in ORDRES:
            for top in range(9):
                m = {base[9*top+cols[c]]: t0[0][c] for c in range(9)}
                lignes = {tuple(m[base[9*r+cols[c]]] for c in range(9)) for r in range(9)}
                if lignes == set(map(tuple, t0)): return True  # les blocs imposent alors les bandes
    return False

if __name__ == '__main__':
    part, parts = (int(sys.argv[3]), int(sys.argv[4])) if len(sys.argv) > 4 else (0, 1)
    fichiers = [lire(f) for f in sys.argv[1:3]]
    toutes = [(f, *x) for f, l in enumerate(fichiers) for x in l]
    defauts, n, sol = collections.Counter(), 0, {}
    for k, (f, niveau, note, g) in enumerate(toutes):
        if note // 10 != niveau: defauts['note'] += 1
        if any((g[i] == 0) != (g[80-i] == 0) for i in range(81)): defauts['symétrie'] += 1
        if k % parts != part and parts > 1: continue
        n += 1
        s = solutions(g)
        if len(s) != 1: defauts['solution pas unique'] += 1; continue
        sol[k] = s[0]
        if niveau == 1 and not singletons(g, False): defauts['Facile demande un singleton nu'] += 1
        if niveau == 2 and not singletons(g, True): defauts['Moyen pas en singletons'] += 1
        if niveau > 2 and singletons(g, True): defauts['trop facile'] += 1
    print(len(toutes), 'grilles lues,', n, 'résolues, défauts :', dict(defauts))
    for f, l in enumerate(fichiers):
        for v in range(1, 6):
            x = [(note, sum(map(bool, g))) for a, note, g in l if a == v]
            if x:
                d = sorted(b for _, b in x)
                print(' ', ['banque', 'du jour'][f], v, len(x), 'grilles, donnés %d à %d, médiane %d, notes' % (d[0], d[-1], d[len(d)//2]), dict(sorted(collections.Counter(a for a, _ in x).items())))
    if parts == 1:
        tas = collections.defaultdict(list)
        for k, s in sol.items(): tas[invariant(s)].append(k)
        paires = [p for l in tas.values() for p in itertools.combinations(l, 2)]
        memes = [p for p in paires if equivalentes(sol[p[0]], sol[p[1]])]
        print(' ', len(tas), 'empreintes différentes pour', len(sol), 'solutions ;', len(paires), 'paires comparées en entier, équivalentes :', len(memes))
        if memes: defauts['solution en double'] += len(memes)
    sys.exit(1 if defauts else 0)
