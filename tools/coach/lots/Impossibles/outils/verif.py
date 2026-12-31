# Vérification à part de la liste : coloriage par essai simple, minimalité, distinction par invariant et isomorphisme.
import sys, itertools, collections
K=int(sys.argv[2]) if len(sys.argv)>2 else 3
def sees(a,b): return a!=b and (a//9==b//9 or a%9==b%9 or (a//27==b//27 and a%9//3==b%9//3))
def fill(cells):
    adj={c:[d for d in cells if sees(c,d)] for c in cells}; v={}
    def go():
        best=None
        for c in cells:
            if c in v: continue
            free=[k for k in range(K) if all(v.get(d)!=k for d in adj[c])]
            if best is None or len(free)<len(best[1]): best=(c,free)
        if best is None: return True
        m=max(v.values(),default=-1)
        for k in best[1]:
            if k>m+1: break
            v[best[0]]=k
            if go(): return True
            del v[best[0]]
        return False
    return go()
n=collections.Counter(); bad=0; perms=list(itertools.permutations(range(3))); seen=set()
def canon(cells):
    best=None
    for s in perms:
        for q in itertools.product(perms,repeat=3):
            m=[s[c//3]*3+q[c//3][c%3] for c in range(9)]
            rows=[0]*6
            for c in cells: rows[c//9]|=1<<m[c%9]
            t=tuple(sorted([tuple(sorted(rows[:3])),tuple(sorted(rows[3:]))]))
            if best is None or t<best: best=t
    return best
for l in open(sys.argv[1]):
    p,_=l.split(); cells=[i for i in range(54) if p[i]=='*']; n[len(cells)]+=1
    if fill(cells) or not all(fill([d for d in cells if d!=c]) for c in cells): bad+=1
    seen.add(canon(cells))
print(dict(n),'fautes',bad,'classes distinctes',len(seen))
