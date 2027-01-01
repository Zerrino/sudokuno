# Textes du Coach (explications du moteur, noms de techniques). Importé par translations.py.
# Clé : texte français exact. Colonnes : en, nl, pt-PT, zh-Hans.
#
# Une unité s'insère avec son article en portugais (« a linha 3 », « o bloco 5 ») : ne jamais la faire précéder de
# em, de, a ou por, qui se contracteraient (« na linha 3 »). Elle y est donc sujet ou complément direct.

COACH = {
# --- Mise en forme des morceaux ---
"%1$@ et %2$@": ("%1$@ and %2$@", "%1$@ en %2$@", "%1$@ e %2$@", "%1$@ 和 %2$@"),
"le %1$@ en %2$@": ("%1$@ in %2$@", "de %1$@ in %2$@", "o %1$@ em %2$@", "%2$@ 的 %1$@"),
"verte": ("green", "groene", "verde", "绿色"),
"bleue": ("blue", "blauwe", "azul", "蓝色"),
"Regarde": ("Look", "Kijk", "Olha", "观察"),
"Pourquoi": ("Why", "Waarom", "Porquê", "理由"),
"Donc": ("So", "Dus", "Logo", "结论"),

# --- Écran d'explication, réglages ---
"Explications": ("Explanations", "Uitleg", "Explicações", "讲解"),
"Moment précédent": ("Previous moment", "Vorig moment", "Momento anterior", "上一环节"),
"Moment suivant": ("Next moment", "Volgend moment", "Momento seguinte", "下一环节"),
"Montre ce moment du raisonnement sur la grille": (
    "Shows this moment of the reasoning on the grid",
    "Toont dit moment van de redenering op het rooster",
    "Mostra este momento do raciocínio na grelha",
    "在盘面上显示推理的这一环节"),
"Suivre le raisonnement sur la grille": (
    "Follow the reasoning on the grid",
    "Volg de redenering op het rooster",
    "Seguir o raciocínio na grelha",
    "在盘面上跟随推理"),
"Techniques de solution unique": ("Unique-solution techniques", "Technieken met unieke oplossing", "Técnicas de solução única", "唯一解技巧"),
"Les rectangles uniques et le BUG+1 s'appuient sur le fait qu'une grille n'a qu'une solution. Certains joueurs préfèrent s'en passer : l'explication prend alors un autre chemin.": (
    "Unique rectangles and BUG+1 rely on the fact that a puzzle has only one solution. Some players prefer to do without them: the explanation then takes another path.",
    "Unieke rechthoeken en BUG+1 steunen op het feit dat een puzzel maar één oplossing heeft. Sommige spelers gebruiken ze liever niet: de uitleg volgt dan een andere weg.",
    "Os retângulos únicos e o BUG+1 baseiam-se no facto de uma grelha só ter uma solução. Alguns jogadores preferem passar sem eles: a explicação segue então outro caminho.",
    "唯一矩形和 BUG+1 依据的是题目只有一个解。有些玩家不喜欢用它们：关闭后，讲解会改走另一条路。"),
"Vert : vrai. Bleu : faux. Rouge : retiré. Trait plein : si l'un est faux, l'autre est vrai. Pointillé : si l'un est vrai, l'autre est faux.": (
    "Green: true. Blue: false. Red: removed. Solid line: if one is false, the other is true. Dotted line: if one is true, the other is false.",
    "Groen: waar. Blauw: onwaar. Rood: verwijderd. Doorgetrokken lijn: als de ene onwaar is, is de andere waar. Stippellijn: als de ene waar is, is de andere onwaar.",
    "Verde: verdadeiro. Azul: falso. Vermelho: retirado. Linha contínua: se um é falso, o outro é verdadeiro. Linha pontilhada: se um é verdadeiro, o outro é falso.",
    "绿色：真。蓝色：假。红色：已删除。实线：一个为假，另一个必为真。虚线：一个为真，另一个必为假。"),

# --- Noms de techniques ---
"%@ (boucle)": ("%@ (loop)", "%@ (lus)", "%@ (anel)", "%@（环）"),
"%@ groupée": ("Grouped %@", "Gegroepeerde %@", "%@ agrupada", "分组 %@"),
"%@ sashimi": ("Sashimi %@", "Sashimi %@", "%@ sashimi", "退化鳍 %@"),
"%@ à nageoire": ("Finned %@", "%@ met vin", "%@ com barbatana", "带鳍 %@"),
"Dernière case": ("Full House", "Laatste vakje", "Última casa", "最后一格"),
"Singleton caché (bloc)": ("Hidden Single (box)", "Verborgen single (blok)", "Único escondido (bloco)", "隐性唯一（宫）"),
"Singleton caché (ligne ou colonne)": ("Hidden Single (row or column)", "Verborgen single (rij of kolom)", "Único escondido (linha ou coluna)", "隐性唯一（行或列）"),
"Paire verrouillée": ("Locked Pair", "Vergrendeld paar", "Par bloqueado", "锁定数对"),
"Triplet verrouillé": ("Locked Triple", "Vergrendeld drietal", "Trio bloqueado", "锁定三数组"),
"Quadruplet nu": ("Naked Quad", "Naakt viertal", "Quarteto nu", "显性四数组"),
"Quadruplet caché": ("Hidden Quad", "Verborgen viertal", "Quarteto escondido", "隐性四数组"),
"Poisson Franken": ("Franken Fish", "Franken-vis", "Peixe Franken", "Franken 鱼"),
"Gratte-ciel": ("Skyscraper", "Wolkenkrabber", "Arranha-céus", "摩天楼"),
"Cerf-volant à deux cordes": ("2-String Kite", "Vlieger met twee touwen", "Papagaio de duas cordas", "双线风筝"),
"Grue": ("Turbot Crane", "Hijskraan", "Grua", "多宝鱼"),
"Rectangle vide": ("Empty Rectangle", "Lege rechthoek", "Retângulo vazio", "空矩形"),
"Coloriage simple": ("Simple Colouring", "Eenvoudig kleuren", "Coloração simples", "简单染色"),
"Méduse 3D": ("3D Medusa", "3D-Medusa", "Medusa 3D", "3D 美杜莎"),
"Paires à distance": ("Remote Pairs", "Paren op afstand", "Pares remotos", "远程数对"),
"Rectangle unique, type %@": ("Unique Rectangle Type %@", "Unieke rechthoek, type %@", "Retângulo único, tipo %@", "唯一矩形（类型 %@）"),
"Rectangle caché": ("Hidden Rectangle", "Verborgen rechthoek", "Retângulo escondido", "隐性矩形"),
"Rectangle évitable": ("Avoidable Rectangle", "Vermijdbare rechthoek", "Retângulo evitável", "可规避矩形"),
"Chaîne d'ALS": ("ALS Chain", "ALS-ketting", "Cadeia de ALS", "ALS 链"),
"Chaîne d'inférences groupée": ("Grouped AIC", "Gegroepeerde AIC", "AIC agrupada", "分组 AIC"),
"Chaîne par rectangle unique": ("Unique Rectangle Chain", "Ketting via unieke rechthoek", "Cadeia por retângulo único", "唯一矩形链"),
"Chaîne forcée par une case": ("Cell Forcing Chain", "Geforceerde ketting vanuit een vakje", "Cadeia forçada por uma casa", "单元格强制链"),
"Chaîne forcée par une zone": ("Unit Forcing Chain", "Geforceerde ketting vanuit een zone", "Cadeia forçada por uma zona", "区域强制链"),
"Chaîne de contradiction": ("Contradiction Chain", "Tegenspraakketting", "Cadeia de contradição", "矛盾链"),
"Preuve par l'absurde": ("Proof by Contradiction", "Bewijs uit het ongerijmde", "Prova por absurdo", "反证法"),

# --- Comment le repérer ---

# --- Singletons ---
"Dans %1$@, il ne reste qu'une case vide : %2$@.": (
    "In %1$@, only one empty cell is left: %2$@.",
    "In %1$@ is nog maar één vakje leeg: %2$@.",
    "%1$@ só tem uma casa vazia: %2$@.",
    "在%1$@中，只剩一个空格：%2$@。"),
"Une ligne, une colonne ou un bloc contient chaque chiffre de 1 à 9 une seule fois. Il ne manque ici que le %1$@.": (
    "A row, column or box contains each number from 1 to 9 exactly once. Only %1$@ is missing here.",
    "Een rij, kolom of blok bevat elk cijfer van 1 tot 9 precies één keer. Hier ontbreekt alleen de %1$@.",
    "Uma linha, coluna ou bloco contém cada número de 1 a 9 uma só vez. Aqui só falta o %1$@.",
    "每一行、每一列、每一宫中，1 到 9 各出现一次。这里只缺 %1$@。"),
"Cherche la place du %1$@ dans %2$@ : il n'y en a qu'une, %3$@.": (
    "Look for the place of %1$@ in %2$@: there is only one, %3$@.",
    "Zoek de plaats van de %1$@ in %2$@: er is er maar één, %3$@.",
    "Procura o lugar do %1$@: %2$@ só tem um, %3$@.",
    "在%2$@中找 %1$@ 的位置：只有一个，%3$@。"),
"Regarde la case %1$@ : un seul chiffre y est encore possible, le %2$@.": (
    "Look at cell %1$@: only one number is still possible there, %2$@.",
    "Kijk naar vakje %1$@: daar is nog maar één cijfer mogelijk, de %2$@.",
    "Olha para a casa %1$@: só um número ainda é possível, o %2$@.",
    "看格子 %1$@：只剩一个可能的数字，%2$@。"),
"Des étapes précédentes ont déjà retiré de cette case : %1$@.": (
    "Earlier steps already removed from this cell: %1$@.",
    "In eerdere stappen al uit dit vakje verwijderd: %1$@.",
    "Passos anteriores já retiraram desta casa: %1$@.",
    "前面的步骤已从这个格子中删除：%1$@。"),

# --- Intersections et sous-ensembles ---
"Les cases %1$@ ne contiennent à elles toutes que les chiffres %2$@. Elles sont à la fois dans %3$@ et dans %4$@.": (
    "Between them, cells %1$@ hold only the numbers %2$@. They are in both %3$@ and %4$@.",
    "De vakjes %1$@ bevatten samen alleen de cijfers %2$@. Ze liggen zowel in %3$@ als in %4$@.",
    "As casas %1$@ contêm em conjunto apenas os números %2$@. Tanto %3$@ como %4$@ as contêm.",
    "格子 %1$@ 合起来只含数字 %2$@。它们同时在%3$@和%4$@中。"),
"Dans %1$@, les %2$@ cases %3$@ ne contiennent à elles toutes que les chiffres %4$@.": (
    "In %1$@, the %2$@ cells %3$@ hold only the numbers %4$@ between them.",
    "In %1$@ bevatten de %2$@ vakjes %3$@ samen alleen de cijfers %4$@.",
    "Olha para %1$@: as %2$@ casas %3$@ contêm em conjunto apenas os números %4$@.",
    "在%1$@中，%2$@ 个格子 %3$@ 合起来只含数字 %4$@。"),
"Dans %1$@, les chiffres %2$@ n'ont de place que dans les %3$@ cases %4$@.": (
    "In %1$@, the numbers %2$@ only fit in the %3$@ cells %4$@.",
    "In %1$@ passen de cijfers %2$@ alleen in de %3$@ vakjes %4$@.",
    "%1$@ só tem lugar para os números %2$@ nas %3$@ casas %4$@.",
    "在%1$@中，数字 %2$@ 只能填在 %3$@ 个格子 %4$@。"),

# --- Poissons ---

# --- Ailes ---
"Si %1$@ contient le %2$@, alors %3$@ ne peut plus l'avoir et prend le %4$@.": (
    "If %1$@ holds %2$@, then %3$@ can no longer have it and takes %4$@.",
    "Als %1$@ de %2$@ bevat, kan %3$@ hem niet meer hebben en krijgt dat vakje de %4$@.",
    "Se %1$@ contém o %2$@, então %3$@ já não o pode ter e fica com o %4$@.",
    "如果 %1$@ 是 %2$@，那么 %3$@ 就不能再是它，只能是 %4$@。"),
"Les cases %1$@ et %2$@ ont les deux mêmes candidats : %3$@.": (
    "Cells %1$@ and %2$@ have the same two candidates: %3$@.",
    "De vakjes %1$@ en %2$@ hebben dezelfde twee kandidaten: %3$@.",
    "As casas %1$@ e %2$@ têm os mesmos dois candidatos: %3$@.",
    "格子 %1$@ 和 %2$@ 有相同的两个候选数：%3$@。"),

# --- Coloriage, paires à distance ---
"Mais %1$@ et %2$@ se voient et portent la même couleur : le %3$@ ne peut pas être dans les deux. La couleur %4$@ est donc fausse partout.": (
    "But %1$@ and %2$@ see each other and have the same colour: %3$@ can't be in both. So the %4$@ colour is wrong everywhere.",
    "Maar %1$@ en %2$@ zien elkaar en hebben dezelfde kleur: de %3$@ kan niet in allebei staan. De %4$@ kleur is dus overal onjuist.",
    "Mas %1$@ e %2$@ veem-se e têm a mesma cor: o %3$@ não pode estar nas duas. A cor %4$@ está portanto errada em todo o lado.",
    "但 %1$@ 和 %2$@ 互相看到，颜色又相同：%3$@ 不可能同时在这两格。所以%4$@全部错误。"),
"Les cases %1$@ ont toutes les deux mêmes candidats, %2$@, et chacune voit la suivante.": (
    "Cells %1$@ all have the same two candidates, %2$@, and each one sees the next.",
    "De vakjes %1$@ hebben allemaal dezelfde twee kandidaten, %2$@, en elk vakje ziet het volgende.",
    "As casas %1$@ têm todas os mesmos dois candidatos, %2$@, e cada uma vê a seguinte.",
    "格子 %1$@ 都有相同的两个候选数 %2$@，而且每一格都看到下一格。"),

# --- Sue de Coq, SK-Loop, preuve ---

# --- Solution unique ---
"Toutes les cases vides ont exactement deux candidats, sauf %1$@ qui en a trois : %2$@.": (
    "Every empty cell has exactly two candidates, except %1$@, which has three: %2$@.",
    "Alle lege vakjes hebben precies twee kandidaten, behalve %1$@, dat er drie heeft: %2$@.",
    "Todas as casas vazias têm exatamente dois candidatos, exceto %1$@, que tem três: %2$@.",
    "所有空格都恰好有两个候选数，只有 %1$@ 有三个：%2$@。"),

# --- Chaînes : ce qu'il faut repérer ---

# --- Chaînes : une phrase par lien ---
"Sans le %1$@, la case %2$@ n'a plus qu'un candidat : elle prend le %3$@.": (
    "Without %1$@, cell %2$@ has only one candidate left: it takes %3$@.",
    "Zonder de %1$@ heeft vakje %2$@ nog maar één kandidaat: het krijgt de %3$@.",
    "Sem o %1$@, a casa %2$@ só tem um candidato: fica com o %3$@.",
    "没有 %1$@，格子 %2$@ 就只剩一个候选数：它是 %3$@。"),
"La case %1$@ est donc prise par le %2$@ : le %3$@ n'y est pas.": (
    "So cell %1$@ is taken by %2$@: %3$@ is not there.",
    "Vakje %1$@ is dus bezet door de %2$@: de %3$@ staat er niet.",
    "A casa %1$@ fica portanto ocupada pelo %2$@: o %3$@ não está lá.",
    "因此格子 %1$@ 被 %2$@ 占据：它不是 %3$@。"),
"Il ne peut pas y avoir deux %1$@ dans %2$@ : %3$@ est donc faux.": (
    "There can't be two %1$@s in %2$@: so %3$@ is false.",
    "De %1$@ kan maar één keer in %2$@ staan: %3$@ is dus onwaar.",
    "%2$@ não pode ter dois %1$@: %3$@ é portanto falso.",
    "%2$@中不能有两个 %1$@：所以 %3$@ 为假。"),
"%1$@ voit %2$@ : le %3$@ ne peut pas être aux deux endroits, donc %2$@ est faux.": (
    "%1$@ sees %2$@: %3$@ can't be in both places, so %2$@ is false.",
    "%1$@ ziet %2$@: de %3$@ kan niet op beide plaatsen staan, dus %2$@ is onwaar.",
    "%1$@ vê %2$@: o %3$@ não pode estar nos dois lugares, portanto %2$@ é falso.",
    "%1$@ 看到 %2$@：%3$@ 不能同时在两处，所以 %2$@ 为假。"),

# --- Chaînes : conclusion ---
"La case %1$@ prendra donc l'un de ces deux chiffres : ses autres candidats sont impossibles.": (
    "So cell %1$@ will take one of these two numbers: its other candidates are impossible.",
    "Vakje %1$@ krijgt dus een van deze twee cijfers: zijn andere kandidaten zijn onmogelijk.",
    "A casa %1$@ ficará portanto com um destes dois números: os seus outros candidatos são impossíveis.",
    "因此格子 %1$@ 必为这两个数字之一：它的其他候选数都不可能。"),
"En %1$@, le %2$@ est donc impossible : soit la case est prise par le %3$@, soit %4$@ l'exclut.": (
    "So in %1$@, %2$@ is impossible: either the cell is taken by %3$@, or %4$@ rules it out.",
    "In %1$@ is de %2$@ dus onmogelijk: ofwel is het vakje bezet door de %3$@, ofwel sluit %4$@ hem uit.",
    "Em %1$@, o %2$@ é portanto impossível: ou a casa está ocupada pelo %3$@, ou %4$@ exclui-o.",
    "因此 %1$@ 不可能是 %2$@：要么这一格被 %3$@ 占据，要么 %4$@ 将它排除。"),

# --- Chaînes forcées ---
"Première conséquence, si %1$@ est vrai :": (
    "First consequence, if %1$@ is true:",
    "Eerste gevolg, als %1$@ waar is:",
    "Primeira consequência, se %1$@ for verdadeiro:",
    "如果 %1$@ 为真，第一个后果："),
"Seconde conséquence, toujours si %1$@ est vrai :": (
    "Second consequence, still if %1$@ is true:",
    "Tweede gevolg, nog steeds als %1$@ waar is:",
    "Segunda consequência, ainda se %1$@ for verdadeiro:",
    "同样如果 %1$@ 为真，第二个后果："),
"La case %1$@ contient forcément l'un de ces chiffres : %2$@. Essaie-les tous.": (
    "Cell %1$@ must hold one of these numbers: %2$@. Try them all.",
    "Vakje %1$@ bevat zeker een van deze cijfers: %2$@. Probeer ze allemaal.",
    "A casa %1$@ contém forçosamente um destes números: %2$@. Experimenta-os todos.",
    "格子 %1$@ 必为这些数字之一：%2$@。逐个试一遍。"),
"Dans %1$@, le %2$@ est forcément dans l'une de ces cases : %3$@. Essaie-les toutes.": (
    "In %1$@, one of these cells must hold %2$@: %3$@. Try them all.",
    "In %1$@ staat de %2$@ zeker in een van deze vakjes: %3$@. Probeer ze allemaal.",
    "%1$@ tem forçosamente o %2$@ numa destas casas: %3$@. Experimenta-as todas.",
    "在%1$@中，%2$@ 必在这些格子之一：%3$@。逐个试一遍。"),
"Si %1$@ est vrai :": ("If %1$@ is true:", "Als %1$@ waar is:", "Se %1$@ for verdadeiro:", "如果 %1$@ 为真："),
"Toutes les possibilités mènent à la même conclusion : %1$@ est vrai.": (
    "Every possibility leads to the same conclusion: %1$@ is true.",
    "Alle mogelijkheden leiden tot dezelfde conclusie: %1$@ is waar.",
    "Todas as possibilidades levam à mesma conclusão: %1$@ é verdadeiro.",
    "所有可能都得出同一个结论：%1$@ 为真。"),
"Toutes les possibilités mènent à la même conclusion : %1$@ est faux.": (
    "Every possibility leads to the same conclusion: %1$@ is false.",
    "Alle mogelijkheden leiden tot dezelfde conclusie: %1$@ is onwaar.",
    "Todas as possibilidades levam à mesma conclusão: %1$@ é falso.",
    "所有可能都得出同一个结论：%1$@ 为假。"),
"On retire le %1$@ de %2$@.": (
    "Remove %1$@ from %2$@.",
    "Verwijder de %1$@ uit %2$@.",
    "Retira-se o %1$@ de %2$@.",
    "从 %2$@ 中删除 %1$@。"),

# --- Grilles extrêmes : noms de techniques ---
"Rectangle unique étendu": ("Extended Unique Rectangle", "Uitgebreide unieke rechthoek", "Retângulo único alargado", "扩展唯一矩形"),
"Feu d'artifice triple": ("Triple Firework", "Drievoudig vuurwerk", "Fogo de artifício triplo", "烟花三数组"),
"Feu d'artifice quadruple": ("Quadruple Firework", "Viervoudig vuurwerk", "Fogo de artifício quádruplo", "烟花四数组"),
"Exclusion par paire": ("Aligned Pair Exclusion", "Paaruitsluiting", "Exclusão por par", "数对排除"),
"Oddagone à deux chiffres": ("Bivalue Oddagon", "Oddagon met twee cijfers", "Oddágono de dois números", "双值奇数环"),
"Poisson mutant": ("Mutant Fish", "Mutant-vis", "Peixe mutante", "Mutant 鱼"),
"Poisson Kraken": ("Kraken Fish", "Kraken-vis", "Peixe Kraken", "Kraken 鱼"),
"Tridagone": ("Tridagon", "Tridagon", "Tridágono", "三值死锁"),
"Chaîne par tridagone": ("Tridagon Chain", "Ketting via tridagon", "Cadeia por tridágono", "三值死锁链"),
"Ensemble multi-secteurs (MSLS)": ("Multi-Sector Locked Set (MSLS)", "Multisectorgroep (MSLS)", "Conjunto multissetorial (MSLS)", "多扇区数组（MSLS）"),
"Filet forcé par une case": ("Cell Forcing Net", "Geforceerd net vanuit een vakje", "Rede forçada por uma casa", "单元格强制网"),
"Filet forcé par une zone": ("Region Forcing Net", "Geforceerd net vanuit een zone", "Rede forçada por uma zona", "区域强制网"),

# --- Grilles extrêmes : comment le repérer ---

# --- Feux d'artifice ---
"Regarde la croix formée par %1$@ et %2$@, qui se coupent en %3$@.": (
    "Look at the cross formed by %1$@ and %2$@, which meet at %3$@.",
    "Kijk naar het kruis van %1$@ en %2$@, die elkaar snijden in %3$@.",
    "Olha para a cruz que %1$@ e %2$@ formam: cruzam-se em %3$@.",
    "看%1$@和%2$@构成的十字，它们相交于 %3$@。"),
"Les cases %1$@ forment un rectangle sur quatre blocs.": (
    "Cells %1$@ form a rectangle across four boxes.",
    "De vakjes %1$@ vormen een rechthoek over vier blokken.",
    "As casas %1$@ formam um retângulo sobre quatro blocos.",
    "格子 %1$@ 在四个宫上构成一个矩形。"),

# --- Exclusion par paire ---

# --- Rectangle étendu, oddagone, tridagone ---
"Seule %1$@ peut éviter cela : elle prend forcément un de ses autres candidats, %2$@.": (
    "Only %1$@ can prevent this: it must take one of its other candidates: %2$@.",
    "Alleen %1$@ kan dit voorkomen: dat vakje krijgt zeker een van zijn andere kandidaten: %2$@.",
    "Só %1$@ pode evitar isto: fica forçosamente com um dos seus outros candidatos: %2$@.",
    "只有 %1$@ 能避免这种情况：它必须填它的其他候选数之一：%2$@。"),

# --- Exocet ---

# --- Ensemble multi-secteurs ---

# --- Poisson Kraken, filets forcés ---
"%1$@ prend le %2$@ : c'est son seul candidat restant.": (
    "%1$@ takes %2$@: it is its only candidate left.",
    "%1$@ krijgt de %2$@: dat is de enige kandidaat die overblijft.",
    "%1$@ fica com o %2$@: é o seu único candidato restante.",
    "%1$@ 是 %2$@：这是它仅剩的候选数。"),
"%1$@ prend le %2$@ : c'est sa seule place dans %3$@.": (
    "%1$@ takes %2$@: it is the only place for it in %3$@.",
    "%1$@ krijgt de %2$@: dat is zijn enige plaats in %3$@.",
    "%1$@ fica com o %2$@: %3$@ não tem outro lugar para ele.",
    "%1$@ 是 %2$@：这是它在%3$@中唯一的位置。"),
}
