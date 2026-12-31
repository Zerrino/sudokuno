// Tous les motifs de deux bandes (6 blocs) qu'on ne peut pas remplir avec K chiffres, minimaux (chaque case compte),
// sans zone de plus de K cases, a une symetrie pres (lignes, colonnes, blocs, bandes : 93312).
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <stdint.h>
typedef uint32_t u32; typedef uint64_t u64;
static int K=3;
static int P3[6][3]={{0,1,2},{0,2,1},{1,0,2},{1,2,0},{2,0,1},{2,1,0}};
static int colp[1296][9];
static u32 permCols(u32 m,int*p){u32 o=0;for(u32 x=m;x;x&=x-1){int c=__builtin_ctz(x);o|=1u<<(c/9*9+p[c%9]);}return o;}
static u32 swapRows(u32 m,int*p){u32 o=0;for(int r=0;r<3;r++)o|=((m>>(9*r))&511)<<(9*p[r]);return o;}
static u32 sortRows(u32 m){u32 a=m&511,b=m>>9&511,c=m>>18&511,t;if(a>b){t=a;a=b;b=t;}if(b>c){t=b;b=c;c=t;}if(a>b){t=a;a=b;b=t;}return a|b<<9|c<<18;}
static u32 boxm[3],rowm[3];
typedef struct{int n;u64*p;}Col;
// coloriages projetes : 9 colonnes x K bits
static u64 buf[2000000];static int nb;
static void color(u32 m,int*rowu,int*boxu,u64 colu){
  if(!m){for(int i=0;i<nb;i++)if(buf[i]==colu)return;buf[nb++]=colu;return;}
  int c=__builtin_ctz(m),r=c/9,k=c%9,b=k/3;
  for(int d=0;d<K;d++){int t=1<<d;u64 cu=(u64)t<<(K*k);if(rowu[r]&t||boxu[b]&t||colu&cu)continue;
    rowu[r]|=t;boxu[b]|=t;color(m&(m-1),rowu,boxu,colu|cu);rowu[r]&=~t;boxu[b]&=~t;}
}
static u32 *keys;static Col*vals;static u32 cap=1<<21;
static Col get(u32 m){u32 h=(m*2654435761u)>>11&(cap-1);while(keys[h]!=0xffffffff&&keys[h]!=m)h=(h+1)&(cap-1);
  if(keys[h]==m)return vals[h];
  int a[3]={0},b[3]={0};nb=0;color(m,a,b,0);
  // ne garder que les ensembles minimaux
  int n=0;static u64 q[2000000];for(int i=0;i<nb;i++){int ok=1;for(int j=0;j<nb&&ok;j++)if(j!=i&&(buf[j]&~buf[i])==0)ok=0;if(ok)q[n++]=buf[i];}
  Col c;c.n=n;c.p=malloc(8*(n+1));memcpy(c.p,q,8*n);keys[h]=m;vals[h]=c;return c;}
static int colorable(u32 a,u32 b){Col x=get(a),y=get(b);for(int i=0;i<x.n;i++)for(int j=0;j<y.n;j++)if(!(x.p[i]&y.p[j]))return 1;return 0;}
static int deg(u32 m){ // ajoute degres dans la bande
  return 0;}
static u32 nbr[27];static u64 seen[1<<20];static int ns;
static int cmp32(const void*a,const void*b){u32 x=*(u32*)a,y=*(u32*)b;return x<y?-1:x>y;}
static u64 canon(u32 a,u32 b){u64 best=~0ull;for(int i=0;i<1296;i++){u32 x=sortRows(permCols(a,colp[i])),y=sortRows(permCols(b,colp[i]));u64 v=x<y?(u64)x<<27|y:(u64)y<<27|x;if(v<best)best=v;}return best;}
int main(int ac,char**av){if(ac>1)K=atoi(av[1]);FILE*f=fopen(ac>2?av[2]:"liste6.txt","w");
  int n=0;for(int s=0;s<6;s++)for(int i=0;i<6;i++)for(int j=0;j<6;j++)for(int k=0;k<6;k++){int*q[3]={P3[i],P3[j],P3[k]};for(int c=0;c<9;c++)colp[n][c]=P3[s][c/3]*3+q[c/3][c%3];n++;}
  keys=malloc(4*cap);memset(keys,255,4*cap);vals=malloc(sizeof(Col)*cap);
  for(int c=0;c<27;c++){nbr[c]=0;for(int d=0;d<27;d++)if(d!=c&&(d/9==c/9||d%9==c%9||d%9/3==c%9/3))nbr[c]|=1u<<d;}
  // configurations d'une bande
  static u32 rows[512];int nr=0;for(int r=0;r<512;r++)if(__builtin_popcount(r)<=K)rows[nr++]=r;
  u32*B=malloc(4*30000000);int nB=0;
  for(int i=0;i<nr;i++)for(int j=i;j<nr;j++)for(int k=j;k<nr;k++){u32 m=rows[i]|rows[j]<<9|rows[k]<<18;int ok=1;for(int b=0;b<3;b++)if(__builtin_popcount(m&(0x7u*(1|1<<9|1<<18))<<(3*b))>K)ok=0;if(!ok)continue;B[nB++]=m;}
  // classes pour la premiere bande
  u32*A=malloc(4*2000000);int nA=0;
  for(int i=0;i<nB;i++){int ok=1;for(int p=1;p<1296&&ok;p++)if(sortRows(permCols(B[i],colp[p]))<B[i])ok=0;if(ok)A[nA++]=B[i];}
  fprintf(stderr,"bandes %d classes %d\n",nB,nA);
  static int tot[55];u64 tested=0;
  // par motif de colonnes de la seconde bande
  for(int i=0;i<nA;i++){u32 a=A[i];int ca=__builtin_popcount(a);
    int da[27];for(int c=0;c<27;c++)da[c]=__builtin_popcount(a&nbr[c]);
    for(int j=0;j<nB;j++){u32 b=B[j];int cb=__builtin_popcount(b);if(cb>ca)continue;
      // degre >= K partout
      int ok=1;for(u32 x=a;x&&ok;x&=x-1){int c=__builtin_ctz(x),k=c%9;if(da[c]+__builtin_popcount(b&(0x40201u<<k))<K)ok=0;}
      for(u32 x=b;x&&ok;x&=x-1){int c=__builtin_ctz(x),k=c%9;if(__builtin_popcount(b&nbr[c])+__builtin_popcount(a&(0x40201u<<k))<K)ok=0;}
      if(!ok||!(a|b))continue;tested++;
      if(colorable(a,b))continue;
      for(u32 x=a;x&&ok;x&=x-1)if(!colorable(a&~(x&-x),b))ok=0;
      for(u32 x=b;x&&ok;x&=x-1)if(!colorable(a,b&~(x&-x)))ok=0;
      if(!ok)continue;
      u64 v=canon(a,b);int dup=0;for(int s=0;s<ns&&!dup;s++)dup=seen[s]==v;if(dup)continue;seen[ns++]=v;tot[ca+cb]++;
      u32 x=v>>27,y=v&((1<<27)-1);for(int q=0;q<54;q++)fputc((q<27?x>>q:y>>(q-27))&1?'*':'.',f);fprintf(f," %d\n",ca+cb);}
    if(i%50==0){fprintf(stderr,"%d/%d essais %llu motifs %d\n",i,nA,(unsigned long long)tested,ns);fflush(f);}
  }
  fclose(f);printf("K=%d total %d :",K,ns);for(int i=0;i<55;i++)if(tot[i])printf(" %d:%d",i,tot[i]);puts("");}
