# Glossaire du Coach

Le nom employé pour chaque technique et chaque terme, dans les quatre langues. À lire avant d'ajouter un texte à
`traductions.json` ou à `translations_coach.py`. Les noms déjà traduits n'ont pas été changés.

Une source est donnée quand le nom a été retrouvé chez des joueurs. « Forme choisie » veut dire : aucun nom établi
trouvé, traduction claire choisie ici.

## Mots de tous les jours

| Français | English | Nederlands | Português (PT) | 简体中文 |
|---|---|---|---|---|
| chiffre | number | cijfer | número | 数字 |
| case | cell | vakje | casa | 格子 |
| ligne, colonne, bloc | row, column, box | rij, kolom, blok | linha, coluna, bloco | 行、列、宫 |
| zone (ligne, colonne ou bloc) | area | zone | zona | 区域 |
| bande (trois blocs alignés) | band | band | banda | 大行列 |
| rangée (trois cases alignées d'un bloc) | line | rijtje, lijn | fila | 排 |
| grille (le jeu à résoudre / le dessin) | puzzle / grid | puzzel / rooster | grelha | 题目 / 盘面 |
| chiffre de départ | given number | gegeven cijfer | número dado | 题目数字 |
| candidat | candidate | kandidaat | candidato | 候选数 |
| candidat en plus | extra candidate | extra kandidaat | candidato a mais | 多出的候选数 |
| effacer un candidat | remove | verwijderen | apagar | 删除 |
| vrai / faux | true / false | waar / onwaar | verdadeiro / falso | 真 / 假 |
| voir (même ligne, colonne ou bloc) | see | zien | ver | 看到 |
| supposition | assumption | aanname | suposição | 假设 |

## Termes de raisonnement

| Français | English | Nederlands | Português (PT) | 简体中文 | Remarque |
|---|---|---|---|---|---|
| gardien | guardian | bewaker | guardião | 守护者 | en : Sudopedia, sudokuwiki « Guardians » ; zh : kazusa [1] |
| motif mortel (interdit) | deadly pattern | dodelijk patroon | padrão mortal | 致命结构 | zh : kazusa [1] |
| motif impossible | impossible pattern | onmogelijk patroon | padrão impossível | 无解结构 | en : forum Enjoy Sudoku [2] ; les autres : forme choisie |
| boucle | loop | lus | anel | 环 | |
| anneau | ring | ring | anel | 环 | |
| chaîne, chaîne forcée | chain, forcing chain | ketting, geforceerde ketting | cadeia, cadeia forçada | 链、强制链 | noms déjà dans l'app |
| filet, réseau | net | net | rede | 网 | |
| bout, extrémité | end | uiteinde | ponta | 端 | |
| pas, étape | step | stap | passo | 步 | |
| ensemble presque verrouillé (ALS) | almost locked set | bijna vergrendelde groep | conjunto quase bloqueado | 待定数组 | zh : kazusa [1] |
| zones de départ / d'arrivée (poissons) | starting / cover areas | startzones / dekzones | zonas de partida / de cobertura | 起始区域 / 覆盖区域 | « base » est réservé à l'Exocet |
| nageoire | fin | vin | barbatana | 鳍 | |
| base (Exocet) | base | basis | base | 基格 | forme choisie en zh |
| cible (Exocet) | target | doelvakje | alvo | 目标格 | zh : kazusa [1] |
| compagne (Exocet) | companion cell | partnervakje | companheira | 伴随格 | en : forum Enjoy Sudoku, « companion cell » [3] ; les autres : forme choisie |
| miroir (Exocet) | mirror | spiegel | espelho | 镜面格 | zh : kazusa [1] |
| tresse | braid | vlecht | trança | 编织 | en : Sudopedia, « Braid Analysis » [4] |
| partenaire (symétrie) | partner | partner | parceiro | 搭档 | |
| tige / pétale (Fleur mortelle) | stem / petal | stengel / bloemblaadje | caule / pétala | 花茎 / 花瓣 | |
| gabarit | template | sjabloon | molde | 模板 | |

Le mot « temps » n'est un terme technique dans aucun texte actuel : aucun nom n'a donc été fixé.

## Noms de techniques ajoutés

| Français | English | Nederlands | Português (PT) | 简体中文 |
|---|---|---|---|---|
| Rectangle incomplet | Incomplete Unique Rectangle | Onvolledige rechthoek | Retângulo incompleto | 残缺唯一矩形 |
| Rectangle évitable, type %@ | Avoidable Rectangle Type %@ | Vermijdbare rechthoek, type %@ | Retângulo evitável, tipo %@ | 可规避矩形（类型 %@） |
| Rectangle unique étendu, type %@ | Extended Unique Rectangle Type %@ | Uitgebreide unieke rechthoek, type %@ | Retângulo único alargado, tipo %@ | 扩展唯一矩形（类型 %@） |
| Grand rectangle étendu | Large Extended Rectangle | Grote uitgebreide rechthoek | Grande retângulo alargado | 大型扩展矩形 |
| Boucle unique | Unique Loop | Unieke lus | Anel único | 唯一环 |
| Paire presque verrouillée | Almost Locked Pair | Bijna vergrendeld paar | Par quase bloqueado | 欠一数对 |
| Triplet presque verrouillé | Almost Locked Triple | Bijna vergrendeld drietal | Trio quase bloqueado | 欠一三数组 |
| Paires à distance dans une bande | Chute Remote Pairs | Paren op afstand in een band | Pares remotos numa banda | 大行列远程数对 |
| Paire et rectangle vide (ERIP) | Empty Rectangle Intersection Pair | Paar met lege rechthoek (ERIP) | Par e retângulo vazio (ERIP) | 对交空矩形（ERIP） |
| Anneau XYZ | XYZ-Ring | XYZ-ring | Anel XYZ | XYZ 环 |
| Ensemble réparti | Distributed Disjoint Subset | Verdeelde groep | Conjunto repartido | 跨区数组 |
| Comptage de sous-ensemble | Subset Counting | Deelgroeptelling | Contagem de subconjunto | 数组计数 |
| Grand anneau (Fat Ring) | Fat Ring | Grote ring (Fat Ring) | Anel grande (Fat Ring) | 胖姨环（Fat Ring） |
| Deux indices dans une bande | Uniqueness Clue Cover | Twee gegeven cijfers in een band | Dois números dados numa banda | 唯一性提示数覆盖 |
| Symétrie de Gurth | Gurth's Symmetrical Placement | Symmetrie van Gurth | Simetria de Gurth | 宇宙法（Gurth 对称） |
| Symétrie impossible | Anti-Gurth Symmetry | Onmogelijke symmetrie | Simetria impossível | 宇宙法反演 |
| BUG inversé léger | Reverse BUG Lite | Omgekeerde BUG Lite | BUG Lite invertido | 反转 BUG Lite |
| BUG inversé | Reverse BUG | Omgekeerde BUG | BUG invertido | 反转 BUG |
| Aile brisée | Broken Wing | Gebroken vleugel | Asa quebrada | 守护者 |
| Gabarits à un chiffre | Single-Digit Templates | Sjablonen voor één cijfer | Moldes de um só número | 单数字模板 |
| Jellyfish Franken | Franken Jellyfish | Franken-Jellyfish | Jellyfish Franken | Franken Jellyfish |
| Jellyfish mutant | Mutant Jellyfish | Mutant-Jellyfish | Jellyfish mutante | Mutant Jellyfish |
| Jellyfish Kraken | Kraken Jellyfish | Kraken-Jellyfish | Jellyfish Kraken | Kraken Jellyfish |
| Motif impossible à trois chiffres | Three-Digit Impossible Pattern | Onmogelijk patroon met drie cijfers | Padrão impossível de três números | 三数无解结构 |
| Motif impossible à quatre chiffres | Four-Digit Impossible Pattern | Onmogelijk patroon met vier cijfers | Padrão impossível de quatro números | 四数无解结构 |
| Motif de Borescoper | Borescoper's Deadly Pattern | Borescoper-patroon | Padrão de Borescoper | 探长致命结构 |
| Matrice unique | Unique Matrix | Unieke matrix | Matriz única | 唯一矩阵 |
| Matrice moins une case | Rotating Deadly Pattern | Matrix min één vakje | Matriz menos uma casa | 旋转致命结构 |
| Motif de Qiu | Qiu's Deadly Pattern | Qiu-patroon | Padrão de Qiu | 淑芬致命结构 |
| Analyse des tresses | Braid Analysis | Vlechtanalyse | Análise das tranças | 编织分析 |
| Exclusion par trois | Aligned Triple Exclusion | Drietaluitsluiting | Exclusão por trio | 三数组排除 |
| Égalité d'ensembles | Set Equivalence (SET) | Gelijke verzamelingen (SET) | Igualdade de conjuntos (SET) | 集合等价（SET） |
| Boucle à fleur | Blossom Loop | Bloesemlus | Anel em flor | 绽放环 |
| Chaîne par motif d'unicité | Deadly Pattern Chain | Ketting via dodelijk patroon | Cadeia por padrão mortal | 致命结构链 |
| Chaîne par motif impossible | Impossible Pattern Chain | Ketting via onmogelijk patroon | Cadeia por padrão impossível | 无解结构链 |
| Presque Exocet | Almost Exocet | Bijna-Exocet | Quase Exocet | 待定飞鱼（Exocet） |
| Exocet à cibles alignées | Aligned Exocet | Exocet met uitgelijnde doelen | Exocet de alvos alinhados | 同线飞鱼（Exocet） |
| Exocet à une cible | Single-Target Exocet | Exocet met één doel | Exocet de um só alvo | 单目标飞鱼（Exocet） |
| Exocet Senior | Senior Exocet | Senior Exocet | Exocet Sénior | 高级飞鱼（Exocet） |
| Double Exocet | Double Exocet | Dubbele Exocet | Exocet duplo | 双飞鱼（Exocet） |

### D'où viennent ces noms

- **Anglais.** Retrouvés tels quels dans les ressources de Sudoku Studio [5] : Almost Locked Pair / Triple, Unique Loop,
  Avoidable Rectangle, Empty Rectangle Intersection Pair, XYZ-Ring, Fat Ring, Uniqueness Clue Cover, Gurth's Symmetrical
  Placement, Franken / Mutant Jellyfish, Borescoper's / Qiu's / Rotating Deadly Pattern, Unique Matrix, Braid Analysis,
  Aligned Triple Exclusion, Blossom Loop, Senior Exocet, Double Exocet. Ailleurs : Broken Wing (forum Enjoy Sudoku [6]),
  Chute Remote Pairs [7], Reverse BUG (Sudopedia [8]), Subset Counting (Sudopedia Mirror [9]), Set Equivalence Theory [10],
  Extended Unique Rectangle (sudokuwiki [11]). « Anti-Gurth Symmetry » : le forum dit « Anti-GSP » [12] ; le nom en
  toutes lettres se comprend sans connaître le sigle.
- **Anglais, formes choisies.** Incomplete Unique Rectangle, Large Extended Rectangle, Deadly / Impossible Pattern Chain,
  Single-Target Exocet, Three- / Four-Digit Impossible Pattern. « Aligned Exocet » vient de la demande ; il n'a été
  retrouvé sur aucune page lue. « Almost Exocet » se dit chez les joueurs, mais sans définition unique.
- **Néerlandais et portugais.** Peu de noms existent au-delà des techniques de base : les joueurs gardent le nom anglais.
  Les noms propres (Exocet, Jellyfish, Swordfish, Kraken, Franken, BUG) restent, le reste est traduit mot à mot comme
  dans les noms déjà présents.
- **Chinois.** Du tutoriel de Kazusa [1] et de Sudoku Studio [5] : 唯一环, 可规避矩形, 残缺唯一矩形, 欠一数对, 欠一三数组,
  对交空矩形, XYZ 环, 跨区数组, 胖姨环, 唯一性提示数覆盖, 宇宙法, 宇宙法反演, 守护者, 探长致命结构, 唯一矩阵, 旋转致命结构,
  淑芬致命结构, 绽放环, 飞鱼 (高级, 双). Les autres sont des formes choisies, dont 集合等价, 编织分析 et 单数字模板.

### Écarts voulus avec le nom des joueurs

- **Franken, mutant, Kraken Jellyfish en chinois** : on trouve 宫内四阶鱼 et 交叉四阶鱼 [5], mais l'app écrit déjà
  « Franken 鱼 », « Mutant 鱼 » et « Jellyfish ». Un seul système de noms vaut mieux.
- **Exclusion par trois en chinois** : 均衡三数组 existe [5] ; gardé 三数组排除, parallèle à 数对排除, déjà dans l'app.
- **Analyse des tresses en chinois** : Sudoku Studio dit 并排宫线股分析, trop technique ; 编织分析 traduit « braid ».
- **Aile brisée en chinois** : 守护者 (« gardien »), car c'est le nom de la technique dans le tutoriel [1].
- **« Exocet » reste entre parenthèses en chinois** : 飞鱼 seul se confond avec les poissons (鱼).

## Noms de techniques déjà traduits

| Français | English | Nederlands | Português (PT) | 简体中文 |
|---|---|---|---|---|
| Dernière case | Full House | Laatste vakje | Última casa | 最后一格 |
| Singleton caché (bloc) | Hidden Single (box) | Verborgen single (blok) | Único escondido (bloco) | 隐性唯一（宫） |
| Singleton caché (ligne ou colonne) | Hidden Single (row or column) | Verborgen single (rij of kolom) | Único escondido (linha ou coluna) | 隐性唯一（行或列） |
| Singleton nu | Naked single | Naakte single | Único nu | 唯一候选数 |
| Pointage | Pointing | Wijzende kandidaten | Apontamento | 区块摒除 |
| Réduction bloc-ligne | Box/line reduction | Blok-lijnreductie | Redução bloco-linha | 行列区块摒除 |
| Paire verrouillée | Locked Pair | Vergrendeld paar | Par bloqueado | 锁定数对 |
| Paire nue | Naked pair | Naakt paar | Par nu | 显性数对 |
| Paire cachée | Hidden pair | Verborgen paar | Par escondido | 隐性数对 |
| Triplet verrouillé | Locked Triple | Vergrendeld drietal | Trio bloqueado | 锁定三数组 |
| Triplet nu | Naked triple | Naakt drietal | Trio nu | 显性三数组 |
| Triplet caché | Hidden triple | Verborgen drietal | Trio escondido | 隐性三数组 |
| Quadruplet nu | Naked Quad | Naakt viertal | Quarteto nu | 显性四数组 |
| Quadruplet caché | Hidden Quad | Verborgen viertal | Quarteto escondido | 隐性四数组 |
| %@ à nageoire | Finned %@ | %@ met vin | %@ com barbatana | 带鳍 %@ |
| %@ sashimi | Sashimi %@ | Sashimi %@ | %@ sashimi | 退化鳍 %@ |
| Poisson Franken | Franken Fish | Franken-vis | Peixe Franken | Franken 鱼 |
| Gratte-ciel | Skyscraper | Wolkenkrabber | Arranha-céus | 摩天楼 |
| Cerf-volant à deux cordes | 2-String Kite | Vlieger met twee touwen | Papagaio de duas cordas | 双线风筝 |
| Grue | Turbot Crane | Hijskraan | Grua | 多宝鱼 |
| Rectangle vide | Empty Rectangle | Lege rechthoek | Retângulo vazio | 空矩形 |
| Coloriage simple | Simple Colouring | Eenvoudig kleuren | Coloração simples | 简单染色 |
| Méduse 3D | 3D Medusa | 3D-Medusa | Medusa 3D | 3D 美杜莎 |
| Paires à distance | Remote Pairs | Paren op afstand | Pares remotos | 远程数对 |
| Rectangle unique, type %@ | Unique Rectangle Type %@ | Unieke rechthoek, type %@ | Retângulo único, tipo %@ | 唯一矩形（类型 %@） |
| Rectangle caché | Hidden Rectangle | Verborgen rechthoek | Retângulo escondido | 隐性矩形 |
| Rectangle évitable | Avoidable Rectangle | Vermijdbare rechthoek | Retângulo evitável | 可规避矩形 |
| Rectangle unique étendu | Extended Unique Rectangle | Uitgebreide unieke rechthoek | Retângulo único alargado | 扩展唯一矩形 |
| Feu d'artifice triple | Triple Firework | Drievoudig vuurwerk | Fogo de artifício triplo | 烟花三数组 |
| Feu d'artifice quadruple | Quadruple Firework | Viervoudig vuurwerk | Fogo de artifício quádruplo | 烟花四数组 |
| Exclusion par paire | Aligned Pair Exclusion | Paaruitsluiting | Exclusão por par | 数对排除 |
| Oddagone à deux chiffres | Bivalue Oddagon | Oddagon met twee cijfers | Oddágono de dois números | 双值奇数环 |
| Poisson mutant | Mutant Fish | Mutant-vis | Peixe mutante | Mutant 鱼 |
| Poisson Kraken | Kraken Fish | Kraken-vis | Peixe Kraken | Kraken 鱼 |
| Tridagone | Tridagon | Tridagon | Tridágono | 三值死锁 |
| Chaîne par tridagone | Tridagon Chain | Ketting via tridagon | Cadeia por tridágono | 三值死锁链 |
| Ensemble multi-secteurs (MSLS) | Multi-Sector Locked Set (MSLS) | Multisectorgroep (MSLS) | Conjunto multissetorial (MSLS) | 多扇区数组（MSLS） |
| Filet forcé par une case | Cell Forcing Net | Geforceerd net vanuit een vakje | Rede forçada por uma casa | 单元格强制网 |
| Filet forcé par une zone | Region Forcing Net | Geforceerd net vanuit een zone | Rede forçada por uma zona | 区域强制网 |
| Chaîne d'ALS | ALS Chain | ALS-ketting | Cadeia de ALS | ALS 链 |
| %@ groupée | Grouped %@ | Gegroepeerde %@ | %@ agrupada | 分组 %@ |
| Chaîne d'inférences (AIC) | Alternating inference chain (AIC) | Alternerende inferentieketen (AIC) | Cadeia de inferências alternadas (AIC) | 交替推理链（AIC） |
| Chaîne d'inférences groupée | Grouped AIC | Gegroepeerde AIC | AIC agrupada | 分组 AIC |
| Chaîne par rectangle unique | Unique Rectangle Chain | Ketting via unieke rechthoek | Cadeia por retângulo único | 唯一矩形链 |
| Chaîne forcée par une case | Cell Forcing Chain | Geforceerde ketting vanuit een vakje | Cadeia forçada por uma casa | 单元格强制链 |
| Chaîne forcée par une zone | Unit Forcing Chain | Geforceerde ketting vanuit een zone | Cadeia forçada por uma zona | 区域强制链 |
| Chaîne de contradiction | Contradiction Chain | Tegenspraakketting | Cadeia de contradição | 矛盾链 |
| Preuve par l'absurde | Proof by Contradiction | Bewijs uit het ongerijmde | Prova por absurdo | 反证法 |
| Réseau forcé | Forcing net | Geforceerd net | Rede forçada | 强制网 |

## Sources

Seuls les noms ont été repris, aucune explication.

1. Tutoriel de Kazusa : https://sudoku.kazusa.tech/llms.txt (sommaire), https://sudoku.kazusa.tech/exocet,
   https://sudoku.kazusa.tech/rank-theory/03-triplet/04-examples-using-link-triplet (胖姨环)
2. http://forum.enjoysudoku.com/max-size-of-impossible-3-digit-pattern-t41045.html
3. http://forum.enjoysudoku.com/jexocet-pattern-definition-t31133.html
4. http://sudopedia.enjoysudoku.com/Braid_Analysis.html
5. Ressources anglaises et chinoises de https://github.com/kyoyama-kazusa/Sudoku
6. http://forum.enjoysudoku.com/broken-wwing-a-new-use-for-the-turbot-fi-t2666.html ; http://www.sudokuwiki.org/Guardians
7. https://pure-sudoku.app/docs/en/tech/chute-remote-pairs.html
8. https://sudopedia.org/wiki/Reverse_BUG ; http://forum.enjoysudoku.com/the-reverse-bug-t4431.html
9. http://sudopedia.enjoysudoku.com/Subset_Counting.html
10. https://logic-wiz.com/strategies/set-equivalence
11. https://sudokuwiki.org/Extended_Unique_Rectangles
12. http://forum.enjoysudoku.com/anti-gsp-t40571.html

La page 3, les ressources 5 et le sommaire de 1 ont été consultés. Pour les autres, seuls le titre et l'extrait donnés par la recherche.
