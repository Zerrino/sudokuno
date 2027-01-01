# Verificateur independant de la banque : aucune aide du moteur Swift.
import sys,collections
U=[[r*9+c for c in range(9)] for r in range(9)]+[[r*9+c for r in range(9)] for c in range(9)]+[[(b//3*3+k//3)*9+b%3*3+k%3 for k in range(9)] for b in range(9)]
P=[set(x for u in U if i in u for x in u)-{i} for i in range(81)]
def cand(g,i): return [d for d in '123456789' if all(g[p]!=d for p in P[i])]
def count(g,lim=2):
    best=None
    for i in range(81):
        if g[i]=='.':
            c=cand(g,i)
            if best is None or len(c)<len(best[1]): best=(i,c)
            if len(c)<2: break
    if best is None: return [''.join(g)]
    out=[]
    for d in best[1]:
        g[best[0]]=d; out+=count(g,lim-len(out)); g[best[0]]='.'
        if len(out)>=lim: break
    return out
def singles(g,nu):
    g=list(g)
    while '.' in g:
        ca={i:cand(g,i) for i in range(81) if g[i]=='.'}; hit=None
        for u in U:
            for d in '123456789':
                w=[i for i in u if i in ca and d in ca[i]]
                if len(w)==1: hit=(w[0],d)
        if not hit and nu: hit=next(((i,c[0]) for i,c in ca.items() if len(c)==1),None)
        if not hit: return False
        g[hit[0]]=hit[1]
    return True
B=[l.strip().split(';') for l in open(sys.argv[1])]; bad=collections.Counter(); sol=collections.defaultdict(set)
for b in B:
    n,g,s=int(b[0]),b[7],b[8]; sol[n].add(s)
    if count(list(g))!=[s]: bad['solution']+=1
    if any((g[i]=='.')!=(g[80-i]=='.') for i in range(81)): bad['symetrie']+=1
    if 81-g.count('.')!=int(b[5]): bad['donnes']+=1
    if int(b[1])//10!=n: bad['note']+=1
    if n==1 and not singles(g,False): bad['n1 demande un singleton nu']+=1
    if n==2 and not singles(g,True): bad['n2 pas en singletons']+=1
    if n>2 and singles(g,True): bad['n>2 en singletons']+=1
print(len(B),'grilles, defauts:',dict(bad)); 
import statistics as S
for n in sorted(sol):
    x=[b for b in B if int(b[0])==n]; d=[int(b[5]) for b in x]; t=[int(b[1]) for b in x]
    print(n,len(x),'solutions',len(sol[n]),'donnes %d-%d med %g'%(min(d),max(d),S.median(d)),'note %d-%d med %g'%(min(t),max(t),S.median(t)),'passages med',S.median(int(b[3]) for b in x),'du niveau',S.median(int(b[4]) for b in x),collections.Counter(b[2] for b in x).most_common(5))
