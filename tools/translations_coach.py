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
"Commence toujours par les lignes, colonnes et blocs presque pleins : s'il ne reste qu'une case, le chiffre manquant y va.": (
    "Always start with the rows, columns and boxes that are almost full: if only one cell is left, the missing number goes there.",
    "Begin altijd met de rijen, kolommen en blokken die bijna vol zijn: blijft er maar één vakje over, dan hoort het ontbrekende cijfer daar.",
    "Começa sempre pelas linhas, colunas e blocos quase cheios: se só sobrar uma casa, o número em falta vai para lá.",
    "总是先看快填满的行、列和宫：如果只剩一个格子，缺少的数字就填在那里。"),
"Cherche un X-Wing ou un Swordfish raté de peu : une ou deux places en trop, toutes dans le même bloc. Regarde alors les cases de ce bloc que le motif complet aurait nettoyées.": (
    "Look for an X-Wing or a Swordfish that just misses: one or two extra places, all in the same box. Then look at the cells of that box that the complete pattern would have cleared.",
    "Zoek een X-Wing of een Swordfish die net niet klopt: een of twee plaatsen te veel, allemaal in hetzelfde blok. Kijk dan naar de vakjes van dat blok die het volledige patroon zou hebben opgeruimd.",
    "Procura um X-Wing ou um Swordfish falhado por pouco: um ou dois lugares a mais, todos no mesmo bloco. Olha então para as casas desse bloco que o padrão completo teria limpado.",
    "找一个差一点就成立的 X-Wing 或 Swordfish：多出一两个位置，且都在同一个宫里。然后看这个宫中，原本会被完整模式清除的那些格子。"),
"Ne regarde qu'un chiffre. Repère deux zones où il n'a que deux places, puis cherche une place de l'une qui voit une place de l'autre. Les deux places restantes font alors le travail.": (
    "Look at a single number. Spot two areas where it has only two places, then look for a place in one that sees a place in the other. The two remaining places then do the work.",
    "Kijk naar één cijfer. Zoek twee zones waar het maar twee plaatsen heeft, en zoek dan een plaats in de ene die een plaats in de andere ziet. De twee overige plaatsen doen dan het werk.",
    "Olha para um só número. Identifica duas zonas onde ele só tem dois lugares, depois procura um lugar de uma que veja um lugar da outra. Os dois lugares restantes fazem então o trabalho.",
    "只看一个数字。找出它各只有两个位置的两个区域，再看其中一个区域的某个位置能否看到另一个区域的某个位置。剩下的两个位置就能派上用场。"),
"Repère deux cases éloignées qui ont exactement les deux mêmes candidats. Cherche ensuite une zone où l'un de ces chiffres n'a que deux places, chacune vue par une des deux cases.": (
    "Spot two cells far apart that have exactly the same two candidates. Then look for an area where one of those numbers has only two places, one seen by each of the two cells.",
    "Zoek twee vakjes ver uit elkaar met precies dezelfde twee kandidaten. Zoek dan een zone waar een van die cijfers maar twee plaatsen heeft: elk van de twee vakjes ziet er één.",
    "Identifica duas casas afastadas com exatamente os mesmos dois candidatos. Procura depois uma zona onde um desses números só tem dois lugares, cada um visto por uma das duas casas.",
    "找出相距较远、两个候选数完全相同的两个格子。再找一个区域，其中某个数字在那里只有两个位置，并且这两个格子各看到其中一个。"),
"Choisis un chiffre qui a souvent deux places seulement dans une zone, et colorie-les en alternant. Quand tu ne peux plus avancer, cherche une couleur qui se contredit, ou un candidat qui voit les deux.": (
    "Pick a number that often has only two places in an area, and colour them alternately. When you can't go any further, look for a colour that contradicts itself, or a candidate that sees both.",
    "Kies een cijfer dat vaak maar twee plaatsen in een zone heeft en kleur die om en om. Kom je niet verder, zoek dan een kleur die zichzelf tegenspreekt, of een kandidaat die beide kleuren ziet.",
    "Escolhe um número que tenha muitas vezes só dois lugares numa zona e pinta-os alternando as cores. Quando não puderes avançar mais, procura uma cor que se contradiga, ou um candidato que veja as duas.",
    "选一个在许多区域里都只有两个位置的数字，用两种颜色交替标记。无法继续时，找出自相矛盾的颜色，或同时看到两种颜色的候选数。"),
"Quand quatre cases ou plus ont les deux mêmes candidats, essaie de passer de l'une à l'autre. Après un nombre impair de pas, les deux bouts sont forcément différents.": (
    "When four or more cells have the same two candidates, try stepping from one to the next. After an odd number of steps, the two ends must be different.",
    "Hebben vier of meer vakjes dezelfde twee kandidaten, probeer dan van het ene naar het andere te gaan. Na een oneven aantal stappen zijn de twee uiteinden zeker verschillend.",
    "Quando quatro ou mais casas têm os mesmos dois candidatos, tenta passar de uma para outra. Após um número ímpar de passos, as duas pontas são forçosamente diferentes.",
    "当四个或更多格子有相同的两个候选数时，试着从一个走到另一个。走了奇数步之后，两端的数字必定不同。"),
"Repère deux cases à deux candidats identiques sur une même ligne ou colonne, puis cherche les mêmes chiffres en face, dans un seul autre bloc. Si le rectangle se ferme, une de ses cases doit casser le motif.": (
    "Spot two cells with the same two candidates in one row or column, then look for the same numbers opposite them, so that the four cells span exactly two boxes. If the rectangle closes, one of its cells must break the pattern.",
    "Zoek twee vakjes met dezelfde twee kandidaten in één rij of kolom, en zoek dan dezelfde cijfers ertegenover, zodat de vier vakjes samen precies twee blokken beslaan. Sluit de rechthoek zich, dan moet een van zijn vakjes het patroon doorbreken.",
    "Identifica duas casas com os mesmos dois candidatos numa linha ou coluna, depois procura os mesmos números em frente, de modo que as quatro casas ocupem exatamente dois blocos. Se o retângulo se fechar, uma das suas casas tem de quebrar o padrão.",
    "在同一行或同一列中找两个候选数相同的双候选数格子，再到对面找同样的数字，使四个格子恰好分布在两个宫里。如果矩形成形，其中必有一格要打破这个模式。"),
"En fin de grille, quand presque toutes les cases ont deux candidats, cherche la seule qui en a trois. Le bon chiffre est celui qui a trois places dans sa ligne, sa colonne et son bloc.": (
    "Near the end of a puzzle, when almost every cell has two candidates, look for the only one that has three. The right number is the one with three places in its row, in its column and in its box.",
    "Aan het eind van een puzzel, als bijna alle vakjes twee kandidaten hebben, zoek je het enige vakje met drie. Het juiste cijfer is dat met drie plaatsen in zijn rij, in zijn kolom en in zijn blok.",
    "No fim da grelha, quando quase todas as casas têm dois candidatos, procura a única que tem três. O número certo é o que tem três lugares na sua linha, na sua coluna e no seu bloco.",
    "在题目接近尾声、几乎所有格子都只剩两个候选数时，找出唯一有三个候选数的格子。正确的数字，就是在它所在的行、列、宫里各有三个位置的那个。"),
"Dans chaque zone, cherche de petits groupes de cases avec juste un chiffre de plus que de cases. Une case à deux candidats en est déjà un. Relie-les par un chiffre qui ne peut pas être dans les deux à la fois.": (
    "In each area, look for small groups of cells with just one more number than cells. A cell with two candidates is already one. Link two of them by a number that can't be in both at once.",
    "Zoek in elke zone kleine groepjes vakjes met precies één cijfer meer dan vakjes. Een vakje met twee kandidaten is er al een. Verbind er twee via een cijfer dat niet in allebei tegelijk kan staan.",
    "Em cada zona, procura pequenos grupos de casas com apenas um número a mais do que casas. Uma casa com dois candidatos já é um. Liga dois deles por um número que não possa estar em ambos ao mesmo tempo.",
    "在每个区域里，找数字恰好比格子多一个的小组。有两个候选数的格子本身就是一个。再用一个不能同时出现在两组中的数字把两组连起来。"),
"Prends une case à deux ou trois candidats, ou un chiffre qui a peu de places dans une zone. Suis les conséquences de chaque possibilité : si elles se rejoignent, la conclusion est sûre.": (
    "Take a cell with two or three candidates, or a number with few places in an area. Follow the consequences of each possibility: if they all meet, the conclusion is certain.",
    "Neem een vakje met twee of drie kandidaten, of een cijfer met weinig plaatsen in een zone. Volg de gevolgen van elke mogelijkheid: komen ze op hetzelfde uit, dan is de conclusie zeker.",
    "Toma uma casa com dois ou três candidatos, ou um número com poucos lugares numa zona. Segue as consequências de cada possibilidade: se todas se encontrarem, a conclusão é segura.",
    "选一个有两三个候选数的格子，或在某个区域里位置很少的数字。推演每一种可能的后果：如果它们殊途同归，结论就是确定的。"),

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
"Le %1$@ est déjà posé en %2$@ : il est donc exclu des cases vides que ces chiffres voient dans %3$@.": (
    "%1$@ is already placed in %2$@: so it is ruled out of the empty cells in %3$@ that are seen from there.",
    "De %1$@ staat al in %2$@: hij is dus uitgesloten in de lege vakjes van %3$@ die van daaruit te zien zijn.",
    "O %1$@ já está colocado em %2$@. Olha para %3$@: fica portanto excluído das casas vazias vistas a partir daí.",
    "%1$@ 已填在 %2$@：因此%3$@中能从那里看到的空格都不能再填它。"),
"Des étapes précédentes ont retiré le %1$@ d'autres cases dans %2$@.": (
    "Earlier steps removed %1$@ from other cells in %2$@.",
    "In eerdere stappen is de %1$@ uit andere vakjes in %2$@ verwijderd.",
    "%2$@ já perdeu o %1$@ noutras casas, em passos anteriores.",
    "前面的步骤已把 %1$@ 从%2$@的另一些格子中删除。"),
"Le %1$@ doit bien aller quelque part dans %2$@ : ce ne peut être qu'ici.": (
    "%1$@ has to go somewhere in %2$@: it can only be here.",
    "De %1$@ moet toch ergens in %2$@ staan: dat kan alleen hier.",
    "%2$@ tem de receber o %1$@ nalgum lugar: só pode ser aqui.",
    "%2$@中总得有一个 %1$@：只能填在这里。"),
"Regarde la case %1$@ : un seul chiffre y est encore possible, le %2$@.": (
    "Look at cell %1$@: only one number is still possible there, %2$@.",
    "Kijk naar vakje %1$@: daar is nog maar één cijfer mogelijk, de %2$@.",
    "Olha para a casa %1$@: só um número ainda é possível, o %2$@.",
    "看格子 %1$@：只剩一个可能的数字，%2$@。"),
"Sa ligne, sa colonne et son bloc contiennent déjà : %1$@.": (
    "Its row, column and box already contain: %1$@.",
    "Zijn rij, kolom en blok bevatten al: %1$@.",
    "A sua linha, coluna e bloco já contêm: %1$@.",
    "它所在的行、列、宫中已有：%1$@。"),
"Des étapes précédentes ont déjà retiré de cette case : %1$@.": (
    "Earlier steps already removed from this cell: %1$@.",
    "In eerdere stappen al uit dit vakje verwijderd: %1$@.",
    "Passos anteriores já retiraram desta casa: %1$@.",
    "前面的步骤已从这个格子中删除：%1$@。"),

# --- Intersections et sous-ensembles ---
"Dans %1$@, le %2$@ ne peut aller qu'en %3$@. Ces cases sont aussi toutes dans %4$@.": (
    "In %1$@, the only places for %2$@ are %3$@. These cells are also all in %4$@.",
    "In %1$@ kan de %2$@ alleen in %3$@. Die vakjes liggen ook allemaal in %4$@.",
    "%1$@ só tem lugar para o %2$@ em %3$@. Ora, %4$@ também contém todas estas casas.",
    "在%1$@中，%2$@ 只能填在 %3$@。这些格子也都在%4$@中。"),
"L'une d'elles contiendra le %1$@ : c'est obligatoire pour remplir %2$@. Ce %1$@ sera donc aussi celui qu'il faut dans %3$@, qui ne peut pas en recevoir un deuxième.": (
    "One of them will hold %1$@: that is required to fill %2$@. So this %1$@ will also be the one needed in %3$@, which can't take a second one.",
    "Een ervan krijgt de %1$@: dat moet om %2$@ te vullen. Die %1$@ is dus ook de %1$@ die nodig is in %3$@, waar geen tweede bij kan.",
    "Uma delas vai conter o %1$@: é obrigatório para preencher %2$@. Esse %1$@ serve portanto também para %3$@, que não pode receber um segundo.",
    "其中一格必为 %1$@，否则%2$@无法填满。因此这个 %1$@ 也就是%3$@所需要的那个，那里不能再有第二个。"),
"Les cases %1$@ ne contiennent à elles toutes que les chiffres %2$@. Elles sont à la fois dans %3$@ et dans %4$@.": (
    "Between them, cells %1$@ hold only the numbers %2$@. They are in both %3$@ and %4$@.",
    "De vakjes %1$@ bevatten samen alleen de cijfers %2$@. Ze liggen zowel in %3$@ als in %4$@.",
    "As casas %1$@ contêm em conjunto apenas os números %2$@. Tanto %3$@ como %4$@ as contêm.",
    "格子 %1$@ 合起来只含数字 %2$@。它们同时在%3$@和%4$@中。"),
"Il y a autant de chiffres que de cases : ces chiffres les occupent toutes, dans un ordre encore inconnu. Ils ne peuvent plus aller ailleurs, ni dans %1$@, ni dans %2$@.": (
    "There are as many numbers as cells: these numbers take all of them, in an order still unknown. They can't go anywhere else, neither in %1$@ nor in %2$@.",
    "Er zijn evenveel cijfers als vakjes: deze cijfers bezetten ze allemaal, in een nog onbekende volgorde. Ze kunnen nergens anders meer staan, niet in %1$@ en niet in %2$@.",
    "Há tantos números como casas: estes números ocupam-nas todas, numa ordem ainda desconhecida. Já não podem ir para outro lado: nem %1$@ nem %2$@ os podem receber noutra casa.",
    "数字和格子一样多：这些数字会占满这些格子，只是顺序未知。无论在%1$@还是%2$@中，它们都不能再填到别处。"),
"Dans %1$@, les %2$@ cases %3$@ ne contiennent à elles toutes que les chiffres %4$@.": (
    "In %1$@, the %2$@ cells %3$@ hold only the numbers %4$@ between them.",
    "In %1$@ bevatten de %2$@ vakjes %3$@ samen alleen de cijfers %4$@.",
    "Olha para %1$@: as %2$@ casas %3$@ contêm em conjunto apenas os números %4$@.",
    "在%1$@中，%2$@ 个格子 %3$@ 合起来只含数字 %4$@。"),
"Il y a autant de chiffres que de cases : ces chiffres les occupent toutes, dans un ordre encore inconnu. Aucune autre case dans %1$@ ne peut donc les recevoir.": (
    "There are as many numbers as cells: these numbers take all of them, in an order still unknown. So no other cell in %1$@ can take them.",
    "Er zijn evenveel cijfers als vakjes: deze cijfers bezetten ze allemaal, in een nog onbekende volgorde. Geen enkel ander vakje in %1$@ kan ze dus krijgen.",
    "Há tantos números como casas: estes números ocupam-nas todas, numa ordem ainda desconhecida. Portanto, %1$@ não os pode receber em mais nenhuma casa.",
    "数字和格子一样多：这些数字会占满这些格子，只是顺序未知。因此%1$@的其他格子都不能再填它们。"),
"Dans %1$@, les chiffres %2$@ n'ont de place que dans les %3$@ cases %4$@.": (
    "In %1$@, the numbers %2$@ only fit in the %3$@ cells %4$@.",
    "In %1$@ passen de cijfers %2$@ alleen in de %3$@ vakjes %4$@.",
    "%1$@ só tem lugar para os números %2$@ nas %3$@ casas %4$@.",
    "在%1$@中，数字 %2$@ 只能填在 %3$@ 个格子 %4$@。"),
"Chacun de ces chiffres doit aller quelque part, et il y a exactement autant de cases que de chiffres : ces cases leur sont réservées. Tout autre candidat y est impossible.": (
    "Each of these numbers has to go somewhere, and there are exactly as many cells as numbers: these cells are reserved for them. Any other candidate is impossible there.",
    "Elk van deze cijfers moet ergens staan, en er zijn precies evenveel vakjes als cijfers: deze vakjes zijn voor hen gereserveerd. Elke andere kandidaat is daar onmogelijk.",
    "Cada um destes números tem de ir para algum lugar, e há exatamente tantas casas como números: estas casas estão-lhes reservadas. Qualquer outro candidato é impossível nelas.",
    "这些数字每个都必须有位置，而格子和数字恰好一样多：这些格子归它们所有。其中任何其他候选数都不可能。"),

# --- Poissons ---
"Ne regarde que le %1$@. Dans %2$@, toutes ses places tombent dans %3$@.": (
    "Look only at %1$@. In %2$@, all its places fall in %3$@.",
    "Kijk alleen naar de %1$@. In %2$@ vallen al zijn plaatsen in %3$@.",
    "Olha só para o %1$@. Considera %2$@: %3$@ contêm todos os lugares que ele aí tem.",
    "只看 %1$@。在%2$@中，它的所有位置都落在%3$@。"),
"Il faut %1$@ fois le %2$@ dans %3$@ : une fois dans chacune. Deux %2$@ ne peuvent partager ni une ligne ni une colonne, donc %4$@ reçoivent chacune un de ces %2$@ et n'en acceptent pas d'autre.": (
    "%2$@ is needed %1$@ times in %3$@: once in each. Two %2$@s can't share a row or a column, so %4$@ each take one of these %2$@s and accept no other.",
    "In %3$@ is de %2$@ in totaal %1$@ keer nodig: één keer in elk. De %2$@ kan nooit twee keer in dezelfde rij of kolom staan, dus %4$@ krijgen er elk één van en verder geen andere.",
    "%3$@ precisam de um %2$@ cada uma, ou seja, %1$@ no total. Dois %2$@ não podem partilhar nem uma linha nem uma coluna, portanto %4$@ recebem cada uma um desses %2$@ e não aceitam mais nenhum.",
    "在%3$@中，%2$@ 共需出现 %1$@ 次：各一次。两个 %2$@ 不能同行，也不能同列，所以%4$@各得到其中一个 %2$@，不能再有别的。"),
"Ne regarde que le %1$@. Dans %2$@, presque toutes ses places tombent dans %3$@.": (
    "Look only at %1$@. In %2$@, almost all its places fall in %3$@.",
    "Kijk alleen naar de %1$@. In %2$@ vallen bijna al zijn plaatsen in %3$@.",
    "Olha só para o %1$@. Considera %2$@: %3$@ contêm quase todos os lugares que ele aí tem.",
    "只看 %1$@。在%2$@中，它的位置几乎都落在%3$@。"),
"Seule exception, la nageoire : %1$@.": (
    "The only exception is the fin: %1$@.",
    "De enige uitzondering is de vin: %1$@.",
    "Única exceção, a barbatana: %1$@.",
    "唯一的例外是鳍：%1$@。"),
"Une des unités de départ n'y a plus qu'une seule place : c'est la forme dite sashimi. Le raisonnement ne change pas.": (
    "At least one of the starting units has only one place left there: this is the form known as sashimi. The reasoning stays the same.",
    "Minstens een van de begineenheden heeft daar nog maar één plaats: dat is de zogenoemde sashimi-vorm. De redenering blijft gelijk.",
    "Pelo menos uma das unidades de partida já só tem aí um lugar: é a forma chamada sashimi. O raciocínio não muda.",
    "起始单元中至少有一个在那里只剩一个位置：这就是所谓的“退化”形态（Sashimi）。推理过程不变。"),
"Premier cas : le %1$@ n'est pas dans la nageoire. Le motif est alors complet, et le %1$@ disparaît des autres cases dans %2$@.": (
    "First case: %1$@ is not in the fin. The pattern is then complete, and %1$@ disappears from the other cells in %2$@.",
    "Eerste geval: de %1$@ staat niet in de vin. Het patroon is dan volledig en de %1$@ verdwijnt uit de andere vakjes in %2$@.",
    "Primeiro caso: o %1$@ não está na barbatana. O padrão fica então completo, e %2$@ perdem o %1$@ nas outras casas.",
    "第一种情况：%1$@ 不在鳍中。此时模式完整，%1$@ 从%2$@的其他格子中消失。"),
"Second cas : le %1$@ est dans la nageoire. Il disparaît alors de toutes les cases que la nageoire voit.": (
    "Second case: %1$@ is in the fin. It then disappears from every cell that sees the whole fin.",
    "Tweede geval: de %1$@ staat in de vin. Hij verdwijnt dan uit alle vakjes die de hele vin zien.",
    "Segundo caso: o %1$@ está na barbatana. Desaparece então de todas as casas que veem a barbatana inteira.",
    "第二种情况：%1$@ 在鳍中。此时它从所有能看到整个鳍的格子中消失。"),
"Une case concernée dans les deux cas perd le %1$@ quoi qu'il arrive.": (
    "A cell affected in both cases loses %1$@ whatever happens.",
    "Een vakje dat in beide gevallen geraakt wordt, verliest de %1$@ hoe dan ook.",
    "Uma casa afetada nos dois casos perde o %1$@ aconteça o que acontecer.",
    "两种情况下都受影响的格子，无论如何都会失去 %1$@。"),
"Ne regarde que le %1$@, dans %2$@ zones sans case commune : %3$@. Ses places tombent dans %2$@ autres zones : %4$@.": (
    "Look only at %1$@, in %2$@ areas that share no place for it: %3$@. Its places fall in %2$@ other areas: %4$@.",
    "Kijk alleen naar de %1$@, in %2$@ zones die geen plaats voor hem delen: %3$@. Zijn plaatsen vallen in %2$@ andere zones: %4$@.",
    "Olha só para o %1$@, em %2$@ zonas que não partilham nenhum lugar para ele: %3$@. Os seus lugares caem noutras %2$@ zonas: %4$@.",
    "只看 %1$@，在 %2$@ 个区域中（它在这些区域里没有共同的位置）：%3$@。它的位置都落在另外 %2$@ 个区域：%4$@。"),
"Ces %1$@ zones demandent chacune un %2$@, et chaque zone qui les couvre ne peut en recevoir qu'un. Celles-ci ont donc toutes le leur, et n'en acceptent pas d'autre.": (
    "These %1$@ areas each need a %2$@, and each area that covers them can take only one. So the covering areas all get theirs here, and accept no other.",
    "Deze %1$@ zones hebben elk een %2$@ nodig, en elke zone die ze afdekt kan er maar één krijgen. De afdekkende zones krijgen hier dus allemaal de hunne en accepteren geen andere.",
    "Estas %1$@ zonas precisam de um %2$@ cada, e cada zona que as cobre só pode receber um. As zonas que cobrem ficam portanto todas com o seu, e não aceitam mais nenhum.",
    "这 %1$@ 个区域各需要一个 %2$@，而每个覆盖区域只能容纳一个。因此覆盖区域的 %2$@ 都已在这里，不能再有别的。"),
"Si le %1$@ est plutôt dans la nageoire, il disparaît des cases qu'elle voit. Une case concernée dans les deux cas perd le %1$@ quoi qu'il arrive.": (
    "If %1$@ is in the fin instead, it disappears from the cells that see the whole fin. A cell affected in both cases loses %1$@ whatever happens.",
    "Staat de %1$@ juist in de vin, dan verdwijnt hij uit de vakjes die de hele vin zien. Een vakje dat in beide gevallen geraakt wordt, verliest de %1$@ hoe dan ook.",
    "Se o %1$@ estiver antes na barbatana, desaparece das casas que a veem inteira. Uma casa afetada nos dois casos perde o %1$@ aconteça o que acontecer.",
    "如果 %1$@ 反而在鳍中，它就从能看到整个鳍的格子中消失。两种情况下都受影响的格子，无论如何都会失去 %1$@。"),

# --- Ailes ---
"Trois cases à deux candidats. Le pivot %1$@ (%2$@) voit les deux ailes : %3$@ (%4$@) et %5$@ (%6$@).": (
    "Three cells with two candidates. The pivot %1$@ (%2$@) sees both wings: %3$@ (%4$@) and %5$@ (%6$@).",
    "Drie vakjes met twee kandidaten. De spil %1$@ (%2$@) ziet beide vleugels: %3$@ (%4$@) en %5$@ (%6$@).",
    "Três casas com dois candidatos. O pivô %1$@ (%2$@) vê as duas asas: %3$@ (%4$@) e %5$@ (%6$@).",
    "三个双候选数格子。枢纽格 %1$@（%2$@）看到两个翼格：%3$@（%4$@）和 %5$@（%6$@）。"),
"Si %1$@ contient le %2$@, alors %3$@ ne peut plus l'avoir et prend le %4$@.": (
    "If %1$@ holds %2$@, then %3$@ can no longer have it and takes %4$@.",
    "Als %1$@ de %2$@ bevat, kan %3$@ hem niet meer hebben en krijgt dat vakje de %4$@.",
    "Se %1$@ contém o %2$@, então %3$@ já não o pode ter e fica com o %4$@.",
    "如果 %1$@ 是 %2$@，那么 %3$@ 就不能再是它，只能是 %4$@。"),
"Dans les deux cas, l'une des ailes contient le %1$@ : une case qui voit les deux ailes ne peut pas l'avoir.": (
    "In both cases, one of the wings holds %1$@: a cell that sees both wings can't have it.",
    "In beide gevallen bevat een van de vleugels de %1$@: een vakje dat beide vleugels ziet, kan hem niet hebben.",
    "Nos dois casos, uma das asas contém o %1$@: uma casa que vê as duas asas não o pode ter.",
    "两种情况下，总有一个翼格是 %1$@：同时看到两个翼格的格子不可能是它。"),
"Le pivot %1$@ (%2$@) voit deux ailes : %3$@ (%4$@) et %5$@ (%6$@). Les trois cases ont le %7$@ en commun.": (
    "The pivot %1$@ (%2$@) sees two wings: %3$@ (%4$@) and %5$@ (%6$@). All three cells have %7$@ in common.",
    "De spil %1$@ (%2$@) ziet twee vleugels: %3$@ (%4$@) en %5$@ (%6$@). De drie vakjes hebben de %7$@ gemeen.",
    "O pivô %1$@ (%2$@) vê duas asas: %3$@ (%4$@) e %5$@ (%6$@). As três casas têm o %7$@ em comum.",
    "枢纽格 %1$@（%2$@）看到两个翼格：%3$@（%4$@）和 %5$@（%6$@）。三格都含有 %7$@。"),
"Sinon, %1$@ contient lui-même le %2$@. L'une des trois cases a donc toujours le %2$@ : une case qui voit les trois ne peut pas l'avoir.": (
    "Otherwise, %1$@ itself holds %2$@. So one of the three cells always has %2$@: a cell that sees all three can't have it.",
    "Anders bevat %1$@ zelf de %2$@. Een van de drie vakjes heeft dus altijd de %2$@: een vakje dat alle drie ziet, kan hem niet hebben.",
    "Senão, é a própria casa %1$@ que contém o %2$@. Uma das três casas tem portanto sempre o %2$@: uma casa que vê as três não o pode ter.",
    "否则，%1$@ 自己就是 %2$@。因此三格中总有一格是 %2$@：同时看到这三格的格子不可能是它。"),
"Les cases %1$@ et %2$@ ont les deux mêmes candidats : %3$@.": (
    "Cells %1$@ and %2$@ have the same two candidates: %3$@.",
    "De vakjes %1$@ en %2$@ hebben dezelfde twee kandidaten: %3$@.",
    "As casas %1$@ e %2$@ têm os mesmos dois candidatos: %3$@.",
    "格子 %1$@ 和 %2$@ 有相同的两个候选数：%3$@。"),
"Dans %1$@, le %2$@ n'a que deux places : %3$@, vue par %4$@, et %5$@, vue par %6$@.": (
    "In %1$@, there are only two places for %2$@: %3$@, seen by %4$@, and %5$@, seen by %6$@.",
    "In %1$@ heeft de %2$@ maar twee plaatsen: %3$@, gezien door %4$@, en %5$@, gezien door %6$@.",
    "%1$@ só tem dois lugares para o %2$@: %3$@, vista por %4$@, e %5$@, vista por %6$@.",
    "在%1$@中，%2$@ 只有两个位置：%4$@ 能看到的 %3$@，以及 %6$@ 能看到的 %5$@。"),
"Le %1$@ est forcément en %2$@ ou en %3$@. Il interdit alors le %1$@ à %4$@ ou à %5$@, et cette case prend le %6$@.": (
    "%1$@ must be in %2$@ or in %3$@. It then keeps %1$@ out of %4$@ or out of %5$@, and that cell takes %6$@.",
    "De %1$@ staat zeker in %2$@ of in %3$@. Daardoor kan de %1$@ niet meer in %4$@ of niet meer in %5$@, en dat vakje krijgt de %6$@.",
    "O %1$@ está forçosamente em %2$@ ou em %3$@. Proíbe então o %1$@ em %4$@ ou em %5$@, e essa casa fica com o %6$@.",
    "%1$@ 必在 %2$@ 或 %3$@。于是 %4$@ 或 %5$@ 就不能是 %1$@，那一格只能是 %6$@。"),
"L'une des deux cases contient donc toujours le %1$@ : une case qui voit les deux ne peut pas l'avoir.": (
    "So one of the two cells always holds %1$@: a cell that sees both can't have it.",
    "Een van de twee vakjes bevat dus altijd de %1$@: een vakje dat ze allebei ziet, kan hem niet hebben.",
    "Uma das duas casas contém portanto sempre o %1$@: uma casa que vê as duas não o pode ter.",
    "因此这两格中总有一格是 %1$@：同时看到这两格的格子不可能是它。"),

# --- Coloriage, paires à distance ---
"Colorie les candidats de proche en proche, en alternant deux couleurs : d'une place à l'autre quand un chiffre n'en a que deux dans une ligne, une colonne ou un bloc, et d'un candidat à l'autre quand une case n'en a que deux.": (
    "Colour the candidates step by step, alternating two colours: from one place to the other when a number has only two in a row, column or box, and from one candidate to the other when a cell has only two.",
    "Kleur de kandidaten stap voor stap, om en om in twee kleuren: van de ene plaats naar de andere als een cijfer er maar twee heeft in een rij, kolom of blok, en van de ene kandidaat naar de andere als een vakje er maar twee heeft.",
    "Pinta os candidatos passo a passo, alternando duas cores: de um lugar para o outro quando um número só tem dois numa linha, coluna ou bloco, e de um candidato para o outro quando uma casa só tem dois.",
    "用两种颜色一步步交替标记候选数：某数字在一行、一列或一宫里只有两个位置时，从一个位置到另一个；某格只有两个候选数时，从一个候选数到另一个。"),
"Ne regarde que le %1$@. Quand il n'a que deux places dans une ligne, une colonne ou un bloc, l'une est bonne et l'autre non : colorie-les de deux couleurs, de proche en proche.": (
    "Look only at %1$@. When it has only two places in a row, column or box, one is right and the other isn't: give them two different colours, step by step.",
    "Kijk alleen naar de %1$@. Heeft hij maar twee plaatsen in een rij, kolom of blok, dan is de ene goed en de andere niet: geef ze twee verschillende kleuren, stap voor stap.",
    "Olha só para o %1$@. Quando só tem dois lugares numa linha, coluna ou bloco, um está certo e o outro não: pinta-os de duas cores, passo a passo.",
    "只看 %1$@。当它在一行、一列或一宫里只有两个位置时，一个对，另一个错：用两种颜色一步步标记它们。"),
"Une des deux couleurs est entièrement juste, et l'autre entièrement fausse.": (
    "One of the two colours is entirely right, and the other entirely wrong.",
    "Een van de twee kleuren is helemaal juist en de andere helemaal onjuist.",
    "Uma das duas cores está toda certa, e a outra toda errada.",
    "两种颜色中，一种全部正确，另一种全部错误。"),
"Mais la case %1$@ porte deux fois la même couleur, sur le %2$@ et sur le %3$@ : elle ne peut pas contenir les deux. La couleur %4$@ est donc fausse partout.": (
    "But cell %1$@ has the same colour twice, on %2$@ and on %3$@: it can't hold both. So the %4$@ colour is wrong everywhere.",
    "Maar vakje %1$@ heeft twee keer dezelfde kleur, op de %2$@ en op de %3$@: het kan ze niet allebei bevatten. De %4$@ kleur is dus overal onjuist.",
    "Mas a casa %1$@ tem duas vezes a mesma cor, no %2$@ e no %3$@: não pode conter os dois. A cor %4$@ está portanto errada em todo o lado.",
    "但格子 %1$@ 中有两处同色，分别在 %2$@ 和 %3$@ 上：它不可能同时是这两个数字。所以%4$@全部错误。"),
"Mais %1$@ et %2$@ se voient et portent la même couleur : le %3$@ ne peut pas être dans les deux. La couleur %4$@ est donc fausse partout.": (
    "But %1$@ and %2$@ see each other and have the same colour: %3$@ can't be in both. So the %4$@ colour is wrong everywhere.",
    "Maar %1$@ en %2$@ zien elkaar en hebben dezelfde kleur: de %3$@ kan niet in allebei staan. De %4$@ kleur is dus overal onjuist.",
    "Mas %1$@ e %2$@ veem-se e têm a mesma cor: o %3$@ não pode estar nas duas. A cor %4$@ está portanto errada em todo o lado.",
    "但 %1$@ 和 %2$@ 互相看到，颜色又相同：%3$@ 不可能同时在这两格。所以%4$@全部错误。"),
"Mais si la couleur %2$@ était juste, la case %1$@ perdrait tous ses candidats. Cette couleur est donc fausse partout.": (
    "But if the %2$@ colour were right, cell %1$@ would lose all its candidates. So that colour is wrong everywhere.",
    "Maar als de %2$@ kleur juist was, zou vakje %1$@ al zijn kandidaten verliezen. Die kleur is dus overal onjuist.",
    "Mas se a cor %2$@ estivesse certa, a casa %1$@ perderia todos os seus candidatos. Essa cor está portanto errada em todo o lado.",
    "但如果%2$@正确，格子 %1$@ 就会失去所有候选数。所以这种颜色全部错误。"),
"Un candidat qui voit le même chiffre dans les deux couleurs est donc impossible : quelle que soit la bonne couleur, il est exclu.": (
    "So a candidate that sees the same number in both colours is impossible: whichever colour is right, it is ruled out.",
    "Een kandidaat die hetzelfde cijfer in beide kleuren ziet, is dus onmogelijk: welke kleur ook juist is, hij is uitgesloten.",
    "Um candidato que vê o mesmo número nas duas cores é portanto impossível: seja qual for a cor certa, está excluído.",
    "因此，能看到两种颜色的同一数字的候选数不可能成立：无论哪种颜色正确，它都会被排除。"),
"De même, dans une case déjà coloriée, la couleur occupe la case si elle est juste ; si c'est l'autre qui est juste, elle exclut aussi ce candidat.": (
    "Likewise, in a cell that already has a colour, that colour takes the cell if it is right; if the other one is right, it rules this candidate out too.",
    "Net zo in een vakje dat al een kleur heeft: is die kleur juist, dan bezet ze het vakje; is de andere juist, dan sluit die deze kandidaat ook uit.",
    "Do mesmo modo, numa casa já pintada, a cor ocupa a casa se estiver certa; se for a outra que está certa, também ela exclui este candidato.",
    "同样，在已经标了颜色的格子里：如果这种颜色正确，它就占据该格；如果另一种颜色正确，它也会排除这个候选数。"),
"Les cases %1$@ ont toutes les deux mêmes candidats, %2$@, et chacune voit la suivante.": (
    "Cells %1$@ all have the same two candidates, %2$@, and each one sees the next.",
    "De vakjes %1$@ hebben allemaal dezelfde twee kandidaten, %2$@, en elk vakje ziet het volgende.",
    "As casas %1$@ têm todas os mesmos dois candidatos, %2$@, e cada uma vê a seguinte.",
    "格子 %1$@ 都有相同的两个候选数 %2$@，而且每一格都看到下一格。"),
"Deux cases voisines dans cette suite ont forcément des chiffres différents : ils alternent d'un bout à l'autre.": (
    "Two neighbouring cells in this sequence must have different numbers: they alternate from one end to the other.",
    "Twee opeenvolgende vakjes in deze reeks hebben zeker verschillende cijfers: ze wisselen elkaar af van het ene uiteinde tot het andere.",
    "Duas casas seguidas nesta sequência têm forçosamente números diferentes: eles alternam de uma ponta à outra.",
    "在这个序列中，相邻两格的数字必定不同：它们从一端到另一端交替出现。"),
"Les deux bouts, %1$@ et %2$@, sont donc différents : à eux deux, ils prennent le %3$@ et le %4$@. Une case qui les voit tous les deux ne peut avoir ni l'un ni l'autre.": (
    "So the two ends, %1$@ and %2$@, are different: between them, they take %3$@ and %4$@. A cell that sees both ends can have neither number.",
    "De twee uiteinden, %1$@ en %2$@, zijn dus verschillend: samen krijgen ze de %3$@ en de %4$@. Een vakje dat beide uiteinden ziet, kan geen van beide cijfers hebben.",
    "As duas pontas, %1$@ e %2$@, são portanto diferentes: entre as duas, ficam com o %3$@ e o %4$@. Uma casa que vê as duas pontas não pode ter nenhum destes números.",
    "因此两端 %1$@ 和 %2$@ 的数字不同：它们分别占用 %3$@ 和 %4$@。同时看到两端的格子，这两个数字都不能填。"),

# --- Sue de Coq, SK-Loop, preuve ---
"Prends les cases %3$@, communes à deux zones : %1$@ et %2$@. Ajoute %4$@ pour la première, et %5$@ pour la seconde.": (
    "Take cells %3$@, shared by two areas: %1$@ and %2$@. Add %4$@ for the first, and %5$@ for the second.",
    "Neem de vakjes %3$@, die in twee zones tegelijk liggen: %1$@ en %2$@. Voeg %4$@ toe voor de eerste en %5$@ voor de tweede.",
    "Toma as casas %3$@, comuns a duas zonas: %1$@ e %2$@. Junta %4$@ para a primeira e %5$@ para a segunda.",
    "取两个区域共有的格子 %3$@：%1$@和%2$@。为前者加上 %4$@，为后者加上 %5$@。"),
"Ces %1$@ cases ne contiennent à elles toutes que %1$@ chiffres : %2$@.": (
    "Between them, these %1$@ cells hold only %1$@ numbers: %2$@.",
    "Deze %1$@ vakjes bevatten samen maar %1$@ cijfers: %2$@.",
    "Estas %1$@ casas contêm em conjunto apenas %1$@ números: %2$@.",
    "这 %1$@ 个格子合起来只含 %1$@ 个数字：%2$@。"),
"Aucun de ces chiffres ne peut y figurer deux fois : les cases ajoutées de part et d'autre (%1$@ d'un côté, %2$@ de l'autre) n'ont aucun chiffre en commun. Chaque chiffre est donc utilisé exactement une fois.": (
    "None of these numbers can appear there twice: the cells added on each side (%1$@ on one side, %2$@ on the other) have no number in common. So each number is used exactly once.",
    "Geen van deze cijfers kan er twee keer in staan: de vakjes die aan weerszijden zijn toegevoegd (%1$@ aan de ene kant, %2$@ aan de andere) hebben geen cijfer gemeen. Elk cijfer wordt dus precies één keer gebruikt.",
    "Nenhum destes números pode aparecer aí duas vezes: as casas acrescentadas de cada lado (%1$@ de um lado, %2$@ do outro) não têm nenhum número em comum. Cada número é portanto usado exatamente uma vez.",
    "这些数字都不可能在其中出现两次：两边加上的格子（一边是 %1$@，另一边是 %2$@）没有共同的数字。因此每个数字恰好用一次。"),
"Ceux qui tombent forcément dans %1$@ y sont exclus des autres cases. Même chose dans %2$@.": (
    "Those that must fall in %1$@ are ruled out of its other cells. The same goes for %2$@.",
    "De cijfers die zeker in %1$@ vallen, zijn daar uitgesloten in de andere vakjes. Hetzelfde geldt in %2$@.",
    "Considera %1$@: os números que ficam forçosamente aí são excluídos das outras casas. O mesmo vale para %2$@.",
    "必定落在%1$@中的数字，可从那里的其他格子中排除。%2$@也是如此。"),
"Les quatre cases %1$@ forment un rectangle sur quatre blocs. Autour d'elles, %2$@ cases vides voisines forment une boucle fermée.": (
    "The four cells %1$@ form a rectangle across four boxes. Around them, %2$@ neighbouring empty cells form a closed loop.",
    "De vier vakjes %1$@ vormen een rechthoek over vier blokken. Daaromheen vormen %2$@ aangrenzende lege vakjes een gesloten lus.",
    "As quatro casas %1$@ formam um retângulo sobre quatro blocos. À volta delas, %2$@ casas vazias vizinhas formam um anel fechado.",
    "四个格子 %1$@ 在四个宫上构成一个矩形。它们周围相邻的 %2$@ 个空格形成一个闭合的环。"),
"Dans %1$@, la boucle partage les chiffres %2$@.": (
    "In %1$@, the cells of the loop share the numbers %2$@.",
    "In %1$@ delen de vakjes van de lus de cijfers %2$@.",
    "Olha para %1$@: as casas do anel partilham aí os números %2$@.",
    "在%1$@中，环上的格子共用数字 %2$@。"),
"Compte : la boucle a %1$@ cases et ne dispose que de %1$@ chiffres en tout. Chaque lien doit donc utiliser tous les siens, sinon une case resterait vide.": (
    "Count: the loop has %1$@ cells and only %1$@ numbers available in total. So each link must use all of its own, otherwise a cell would stay empty.",
    "Tel maar: de lus heeft %1$@ vakjes en in totaal maar %1$@ beschikbare cijfers. Elke schakel moet dus al zijn cijfers gebruiken, anders blijft er een vakje leeg.",
    "Conta: o anel tem %1$@ casas e só dispõe de %1$@ números no total. Cada elo tem portanto de usar todos os seus, senão uma casa ficaria vazia.",
    "数一数：环上有 %1$@ 个格子，总共也只有 %1$@ 个数字可用。因此每一段都必须用上它的全部数字，否则就会有格子空着。"),
"Les chiffres de chaque lien sont ainsi réservés à la boucle, dans leur ligne, leur colonne ou leur bloc.": (
    "The numbers of each link are therefore reserved for the loop, in their row, column or box.",
    "De cijfers van elke schakel zijn zo voor de lus gereserveerd, in hun rij, kolom of blok.",
    "Os números de cada elo ficam assim reservados ao anel, na sua linha, coluna ou bloco.",
    "这样，每一段的数字在它所在的行、列或宫中就归这个环所有。"),
"Aucun motif ne suffit ici : on raisonne par l'absurde. Suppose que %1$@ contienne le %2$@.": (
    "No pattern is enough here: we reason by contradiction. Suppose %1$@ holds %2$@.",
    "Geen enkel patroon volstaat hier: we redeneren uit het ongerijmde. Stel dat %1$@ de %2$@ bevat.",
    "Nenhum padrão chega aqui: raciocinamos por absurdo. Supõe que %1$@ contém o %2$@.",
    "这里没有任何模式够用：我们用反证法。假设 %1$@ 是 %2$@。"),
"Déroule les conséquences obligatoires, coup après coup : on arrive à une impossibilité. L'hypothèse était donc fausse.": (
    "Work out the forced consequences, move after move: we reach an impossibility. So the assumption was false.",
    "Werk de gedwongen gevolgen uit, zet na zet: we komen op iets onmogelijks uit. De aanname was dus onjuist.",
    "Desenrola as consequências obrigatórias, jogada após jogada: chegamos a uma impossibilidade. A hipótese era portanto falsa.",
    "一步步推演必然的后果：最后得出不可能的局面。所以假设不成立。"),

# --- Solution unique ---
"Les quatre cases %1$@ forment un rectangle sur deux blocs, et le %2$@ et le %3$@ sont possibles dans chacune.": (
    "The four cells %1$@ form a rectangle across two boxes, and %2$@ and %3$@ are possible in each of them.",
    "De vier vakjes %1$@ vormen een rechthoek over twee blokken, en de %2$@ en de %3$@ zijn in elk ervan mogelijk.",
    "As quatro casas %1$@ formam um retângulo sobre dois blocos, e o %2$@ e o %3$@ são possíveis em cada uma.",
    "四个格子 %1$@ 在两个宫上构成一个矩形，%2$@ 和 %3$@ 在每一格中都有可能。"),
"Si elles ne contenaient que le %1$@ et le %2$@, on pourrait échanger ces deux chiffres sans gêner le reste : la grille aurait deux solutions. Or elle n'en a qu'une, donc ce cas est impossible.": (
    "If they held only %1$@ and %2$@, these two numbers could be swapped without disturbing the rest: the puzzle would have two solutions. But it has only one, so this case is impossible.",
    "Als ze alleen de %1$@ en de %2$@ bevatten, kon je die twee cijfers verwisselen zonder de rest te storen: de puzzel zou twee oplossingen hebben. Maar hij heeft er maar één, dus dit geval is onmogelijk.",
    "Se só contivessem o %1$@ e o %2$@, seria possível trocar estes dois números sem perturbar o resto: a grelha teria duas soluções. Ora, só tem uma, portanto este caso é impossível.",
    "如果它们只含 %1$@ 和 %2$@，就可以对调这两个数字而不影响其他格子：题目就会有两个解。但它只有一个解，所以这种情况不可能。"),
"Trois des cases n'ont que ces deux chiffres. La quatrième, %1$@, doit donc prendre un de ses autres candidats : %2$@.": (
    "Three of the cells have only these two numbers. So the fourth, %1$@, must take another of its candidates: %2$@.",
    "Drie van de vakjes hebben alleen deze twee cijfers. Het vierde, %1$@, moet dus een andere kandidaat krijgen: %2$@.",
    "Três das casas só têm estes dois números. A quarta, %1$@, tem portanto de ficar com outro dos seus candidatos: %2$@.",
    "其中三格只有这两个数字。因此第四格 %1$@ 必须填它的其他候选数：%2$@。"),
"Le seul candidat en plus est le %1$@, en %2$@. L'une de ces cases doit donc le contenir : une case qui les voit toutes ne peut pas l'avoir.": (
    "The only extra candidate is %1$@, in %2$@. So one of these cells must hold it: a cell that sees them all can't have it.",
    "De enige extra kandidaat is de %1$@, in %2$@. Een van deze vakjes moet hem dus bevatten: een vakje dat ze allemaal ziet, kan hem niet hebben.",
    "O único candidato a mais é o %1$@, em %2$@. Uma destas casas tem portanto de o conter: uma casa que as vê todas não o pode ter.",
    "唯一多出的候选数是 %1$@，在 %2$@。因此这些格子中必有一格是它：能看到所有这些格子的格子不可能是它。"),
"L'une des cases %1$@ doit donc prendre un de ses candidats en plus : %2$@. Traite-les comme une seule case qui n'aurait que ceux-là.": (
    "So one of the cells %1$@ must take one of its extra candidates: %2$@. Treat them as a single cell that has only those.",
    "Een van de vakjes %1$@ moet dus een van zijn extra kandidaten krijgen: %2$@. Behandel ze als één vakje dat alleen die kandidaten heeft.",
    "Uma das casas %1$@ tem portanto de ficar com um dos seus candidatos a mais: %2$@. Trata-as como uma só casa que tivesse apenas esses.",
    "因此格子 %1$@ 中必有一格要填多出的候选数之一：%2$@。把它们当作只含这些候选数的一个格子。"),
"Avec %1$@, cela fait %2$@ cases pour les %2$@ chiffres %3$@ dans %4$@ : ils leur sont réservés, comme dans un ensemble nu.": (
    "Together with %1$@, that makes %2$@ cells for the %2$@ numbers %3$@ in %4$@: those numbers are reserved for them, as in a naked set.",
    "Samen met %1$@ zijn dat %2$@ vakjes voor de %2$@ cijfers %3$@ in %4$@: die cijfers zijn voor hen gereserveerd, zoals bij een naakte groep.",
    "Olha para %4$@: com %1$@, são %2$@ casas para os %2$@ números %3$@. Esses números estão-lhes reservados, como num conjunto nu.",
    "加上 %1$@，在%4$@中就是 %2$@ 个格子对应 %2$@ 个数字 %3$@：这些数字归它们所有，和显性数组一样。"),
"Dans %1$@, le %2$@ n'a de place qu'en %3$@ : l'une des deux le contient.": (
    "In %1$@, the only places for %2$@ are %3$@: one of the two holds it.",
    "In %1$@ past de %2$@ alleen in %3$@: een van de twee bevat hem.",
    "%1$@ só tem lugar para o %2$@ em %3$@: uma das duas contém-no.",
    "在%1$@中，%2$@ 只能填在 %3$@：两格之一必是它。"),
"Si l'autre prenait le %1$@, le rectangle serait complet. Aucune des deux ne peut donc contenir le %1$@.": (
    "If the other one took %1$@, the rectangle would be complete. So neither of them can hold %1$@.",
    "Als het andere de %1$@ kreeg, zou de rechthoek volledig zijn. Geen van beide kan dus de %1$@ bevatten.",
    "Se a outra ficasse com o %1$@, o retângulo estaria completo. Nenhuma das duas pode portanto conter o %1$@.",
    "如果另一格是 %1$@，矩形就完整了。因此这两格都不可能是 %1$@。"),
"Dans %1$@, le %2$@ n'a de place que dans le rectangle : il en occupe une diagonale entière.": (
    "The only places for %2$@ in %1$@ are inside the rectangle: it takes up one whole diagonal of it.",
    "In %1$@ past de %2$@ alleen in de rechthoek: hij bezet er een hele diagonaal van.",
    "%1$@ só têm lugar para o %2$@ dentro do retângulo: ele ocupa uma diagonal inteira.",
    "在%1$@中，%2$@ 只能填在矩形里：它占据矩形的一整条对角线。"),
"S'il occupait %1$@, les deux autres cases prendraient l'autre chiffre et le rectangle serait complet. Le %2$@ est donc sur l'autre diagonale.": (
    "If it took %1$@, the two other cells would take the other number and the rectangle would be complete. So %2$@ is on the other diagonal.",
    "Als hij %1$@ bezette, kregen de twee andere vakjes het andere cijfer en was de rechthoek volledig. De %2$@ staat dus op de andere diagonaal.",
    "Se ocupasse %1$@, as outras duas casas ficariam com o outro número e o retângulo estaria completo. O %2$@ está portanto na outra diagonal.",
    "如果它占据 %1$@，另外两格就会是另一个数字，矩形就完整了。所以 %2$@ 在另一条对角线上。"),
"Dans %1$@ comme dans %2$@, le %3$@ n'a de place que dans le rectangle.": (
    "The number %3$@ only fits inside the rectangle, both in %1$@ and in %2$@.",
    "Zowel in %1$@ als in %2$@ past de %3$@ alleen in de rechthoek.",
    "Tanto %1$@ como %2$@ só têm lugar para o %3$@ dentro do retângulo.",
    "在%1$@和%2$@中，%3$@ 都只能填在矩形里。"),
"Si %1$@ contenait le %2$@, le %3$@ irait donc dans ses deux voisines du rectangle, et %4$@ prendrait le %2$@ : le rectangle serait complet.": (
    "So if %1$@ held %2$@, its two neighbours in the rectangle would take %3$@, and %4$@ would take %2$@: the rectangle would be complete.",
    "Als %1$@ de %2$@ bevatte, zou de %3$@ dus in zijn twee buren in de rechthoek komen, en %4$@ zou de %2$@ krijgen: de rechthoek zou volledig zijn.",
    "Se %1$@ contivesse o %2$@, o %3$@ iria portanto para as suas duas vizinhas no retângulo, e %4$@ ficaria com o %2$@: o retângulo estaria completo.",
    "因此，如果 %1$@ 是 %2$@，%3$@ 就会填在矩形中与它相邻的两格，而 %4$@ 就会是 %2$@：矩形就完整了。"),
"Les cases %1$@ forment un rectangle sur deux blocs. Trois sont déjà remplies, avec le %2$@ et le %3$@, et aucune n'est un chiffre de départ.": (
    "Cells %1$@ form a rectangle across two boxes. Three are already filled, with %2$@ and %3$@, and none of them is a given number.",
    "De vakjes %1$@ vormen een rechthoek over twee blokken. Drie zijn al gevuld, met de %2$@ en de %3$@, en geen daarvan is een gegeven cijfer.",
    "As casas %1$@ formam um retângulo sobre dois blocos. Três já estão preenchidas, com o %2$@ e o %3$@, e nenhuma é um número dado.",
    "格子 %1$@ 在两个宫上构成一个矩形。其中三格已填好，用的是 %2$@ 和 %3$@，而且都不是题目数字。"),
"Si %1$@ contenait le %2$@, on pourrait échanger le %2$@ et le %3$@ dans ces quatre cases : la grille aurait deux solutions. Or elle n'en a qu'une.": (
    "If %1$@ held %2$@, we could swap %2$@ and %3$@ in these four cells: the puzzle would have two solutions. But it has only one.",
    "Als %1$@ de %2$@ bevatte, kon je de %2$@ en de %3$@ in deze vier vakjes verwisselen: de puzzel zou twee oplossingen hebben. Maar hij heeft er maar één.",
    "Se %1$@ contivesse o %2$@, seria possível trocar o %2$@ e o %3$@ nestas quatro casas: a grelha teria duas soluções. Ora, só tem uma.",
    "如果 %1$@ 是 %2$@，就可以在这四格中对调 %2$@ 和 %3$@：题目就会有两个解。但它只有一个解。"),
"Toutes les cases vides ont exactement deux candidats, sauf %1$@ qui en a trois : %2$@.": (
    "Every empty cell has exactly two candidates, except %1$@, which has three: %2$@.",
    "Alle lege vakjes hebben precies twee kandidaten, behalve %1$@, dat er drie heeft: %2$@.",
    "Todas as casas vazias têm exatamente dois candidatos, exceto %1$@, que tem três: %2$@.",
    "所有空格都恰好有两个候选数，只有 %1$@ 有三个：%2$@。"),
"Dans sa ligne, sa colonne et son bloc, le %1$@ a trois places. Tous les autres chiffres en ont deux.": (
    "In its row, in its column and in its box, %1$@ has three places each time. All the other numbers have two.",
    "In zijn rij, in zijn kolom en in zijn blok heeft de %1$@ telkens drie plaatsen. Alle andere cijfers hebben er twee.",
    "Na sua linha, na sua coluna e no seu bloco, o %1$@ tem sempre três lugares. Todos os outros números têm dois.",
    "在它所在的行、列、宫中，%1$@ 各有三个位置。其他数字都只有两个。"),
"Sans le %1$@ dans cette case, chaque chiffre restant aurait exactement deux places partout. Une telle grille ne peut pas avoir une solution unique. Or celle-ci en a une : la case contient donc le %1$@.": (
    "Without %1$@ in this cell, each remaining number would have exactly two places everywhere. Such a puzzle can't have a unique solution. But this one does: so the cell holds %1$@.",
    "Zonder de %1$@ in dit vakje zou elk overgebleven cijfer overal precies twee plaatsen hebben. Zo'n puzzel kan geen unieke oplossing hebben. Deze heeft die wel: het vakje bevat dus de %1$@.",
    "Sem o %1$@ nesta casa, cada número restante teria exatamente dois lugares em todo o lado. Uma grelha assim não pode ter solução única. Ora, esta tem: a casa contém portanto o %1$@.",
    "如果这一格没有 %1$@，剩下的每个数字在各处都恰好有两个位置。这样的题目不可能有唯一解。而这道题有唯一解：所以这一格是 %1$@。"),

# --- Chaînes : ce qu'il faut repérer ---
"Ne regarde que le %1$@. Il n'a que deux places dans %2$@, et deux de ces places sont alignées : c'est la base du gratte-ciel.": (
    "Look only at %1$@. In %2$@, it has only two places each time, and one place from each is in line with the other: that is the base of the skyscraper.",
    "Kijk alleen naar de %1$@. In %2$@ heeft hij telkens maar twee plaatsen, en van elk ligt er één op één lijn met de andere: dat is de basis van de wolkenkrabber.",
    "Olha só para o %1$@. Considera %2$@: ele tem de cada vez só dois lugares, e um lugar de cada lado está alinhado com o outro. É a base do arranha-céus.",
    "只看 %1$@。在%2$@中，它各只有两个位置，而且两边各有一个位置对齐：这就是摩天楼的底座。"),
"Ne regarde que le %1$@. Il n'a que deux places dans %2$@, et une place de chaque se retrouve dans le même bloc : ce sont les deux cordes du cerf-volant.": (
    "Look only at %1$@. In %2$@, it has only two places each time, and one place from each lies in the same box: these are the two strings of the kite.",
    "Kijk alleen naar de %1$@. In %2$@ heeft hij telkens maar twee plaatsen, en van elk ligt er één in hetzelfde blok: dat zijn de twee touwen van de vlieger.",
    "Olha só para o %1$@. Considera %2$@: ele tem de cada vez só dois lugares, e um lugar de cada lado fica no mesmo bloco. São as duas cordas do papagaio.",
    "只看 %1$@。在%2$@中，它各只有两个位置，而且两边各有一个位置在同一宫里：这就是风筝的两根线。"),
"Ne regarde que le %1$@. Il n'a que deux places dans %2$@, et deux de ces places se voient.": (
    "Look only at %1$@. In %2$@, it has only two places each time, and one place from each sees the other.",
    "Kijk alleen naar de %1$@. In %2$@ heeft hij telkens maar twee plaatsen, en van elk is er één die de andere ziet.",
    "Olha só para o %1$@. Considera %2$@: ele tem de cada vez só dois lugares, e um lugar de cada lado vê o outro.",
    "只看 %1$@。在%2$@中，它各只有两个位置，而且两边各有一个位置互相看到。"),
"Ne regarde que le %1$@. Dans un des blocs, ses places tiennent sur une ligne et une colonne qui se croisent. Regarde %2$@.": (
    "Look only at %1$@. In one of the boxes, its places all fit on one row and one column that cross. Look at %2$@.",
    "Kijk alleen naar de %1$@. In een van de blokken liggen al zijn plaatsen op één rij en één kolom die elkaar kruisen. Kijk naar %2$@.",
    "Olha só para o %1$@. Num dos blocos, todos os seus lugares cabem numa linha e numa coluna que se cruzam. Olha para %2$@.",
    "只看 %1$@。在其中一个宫里，它的位置都在相交的一行和一列上。看看%2$@。"),
"Ne regarde que le %1$@, et suis les lignes, colonnes et blocs où il n'a que deux places.": (
    "Look only at %1$@, and follow the rows, columns and boxes where it has only two places.",
    "Kijk alleen naar de %1$@ en volg de rijen, kolommen en blokken waar hij maar twee plaatsen heeft.",
    "Olha só para o %1$@, e segue as linhas, colunas e blocos onde ele só tem dois lugares.",
    "只看 %1$@，沿着它只有两个位置的行、列和宫走。"),
"Ne regarde que le %1$@. Ses places peuvent aller par groupes de deux ou trois cases alignées dans un bloc : on les traite comme une seule.": (
    "Look only at %1$@. Its places can form groups of two or three cells in line in a box: each group is treated as a single place.",
    "Kijk alleen naar de %1$@. Zijn plaatsen kunnen groepjes vormen van twee of drie vakjes op één lijn in een blok: elk groepje telt als één plaats.",
    "Olha só para o %1$@. Os seus lugares podem formar grupos de duas ou três casas alinhadas num bloco: cada grupo é tratado como um só lugar.",
    "只看 %1$@。它的位置可以由同一宫内排成一线的两三个格子组成一组：每组当作一个位置处理。"),
"Suis des cases à deux candidats : chacune partage un chiffre avec la suivante, et la voit.": (
    "Follow cells with two candidates: each one shares a number with the next, and sees it.",
    "Volg vakjes met twee kandidaten: elk vakje deelt een cijfer met het volgende en ziet het.",
    "Segue casas com dois candidatos: cada uma partilha um número com a seguinte, e vê-a.",
    "沿着双候选数格子走：每一格都与下一格共有一个数字，并且看到它。"),
"Repère deux ensembles de cases où il y a juste un chiffre de plus que de cases. On les appelle « presque verrouillés » : retire un chiffre, et tous les autres sont fixés.": (
    "Spot two sets of cells with just one more number than cells. They are called “almost locked”: take one number away, and all the others are locked in.",
    "Zoek twee groepen vakjes met precies één cijfer meer dan vakjes. Ze heten ‘bijna vergrendeld’: haal één cijfer weg, en alle andere liggen erin vast.",
    "Identifica dois conjuntos de casas com apenas um número a mais do que casas. Chamam-se «quase bloqueados»: retira um número, e todos os outros ficam lá fixos.",
    "找出两组格子，每组的数字恰好比格子多一个。它们叫作“待定数组”：去掉一个数字，其余数字就全部锁定在组内。"),
"Suis des ensembles « presque verrouillés » : des cases avec juste un chiffre de plus que de cases. Retire un chiffre à l'un, et tous ses autres chiffres sont fixés.": (
    "Follow “almost locked” sets: cells with just one more number than cells. Take one number away from a set, and all its other numbers are locked in.",
    "Volg ‘bijna vergrendelde’ groepen: vakjes met precies één cijfer meer dan vakjes. Haal één cijfer uit een groep weg, en al zijn andere cijfers liggen erin vast.",
    "Segue conjuntos «quase bloqueados»: casas com apenas um número a mais do que casas. Retira um número a um deles, e todos os seus outros números ficam lá fixos.",
    "沿着“待定数组”走：数字恰好比格子多一个的一组格子。从一组中去掉一个数字，它的其余数字就全部锁定在组内。"),
"Suis une chaîne qui passe par un ensemble « presque verrouillé » : des cases avec juste un chiffre de plus que de cases.": (
    "Follow a chain that goes through an “almost locked” set: cells with just one more number than cells.",
    "Volg een ketting die door een ‘bijna vergrendelde’ groep loopt: vakjes met precies één cijfer meer dan vakjes.",
    "Segue uma cadeia que passa por um conjunto «quase bloqueado»: casas com apenas um número a mais do que casas.",
    "沿着一条经过“待定数组”的链走：待定数组是数字恰好比格子多一个的一组格子。"),
"Suis une chaîne qui passe par un rectangle : ses quatre cases ne peuvent pas contenir seulement deux chiffres, car la grille n'a qu'une solution.": (
    "Follow a chain that goes through a rectangle: its four cells can't hold only two numbers, because the puzzle has only one solution.",
    "Volg een ketting die door een rechthoek loopt: zijn vier vakjes kunnen niet alleen twee cijfers bevatten, want de puzzel heeft maar één oplossing.",
    "Segue uma cadeia que passa por um retângulo: as suas quatro casas não podem conter apenas dois números, porque a grelha só tem uma solução.",
    "沿着一条经过矩形的链走：矩形的四格不能只含两个数字，因为题目只有一个解。"),
"Suis une chaîne de « soit l'un, soit l'autre ». Un maillon peut être un groupe de cases alignées dans un bloc.": (
    "Follow a chain of “either this or that”. One end of a link can be a group of cells in line in a box.",
    "Volg een ketting van ‘het ene of het andere’. Een uiteinde van een schakel kan een groep vakjes op één lijn in een blok zijn.",
    "Segue uma cadeia de «ou um, ou outro». Um elo pode ser um grupo de casas alinhadas num bloco.",
    "沿着一条“非此即彼”的链走。一个节点可以是同一宫内排成一线的一组格子。"),
"Suis une chaîne de « soit l'un, soit l'autre » : un chiffre qui n'a que deux places dans une ligne, une colonne ou un bloc, ou une case à deux candidats.": (
    "Follow a chain of “either this or that”: a number with only two places in a row, column or box, or a cell with two candidates.",
    "Volg een ketting van ‘het ene of het andere’: een cijfer met maar twee plaatsen in een rij, kolom of blok, of een vakje met twee kandidaten.",
    "Segue uma cadeia de «ou um, ou outro»: um número com apenas dois lugares numa linha, coluna ou bloco, ou uma casa com dois candidatos.",
    "沿着一条“非此即彼”的链走：某数字在一行、一列或一宫里只有两个位置，或某格只有两个候选数。"),
"Pars de ce point : que se passe-t-il si %1$@ est faux ?": (
    "Start here: what happens if %1$@ is false?",
    "Begin hier: wat gebeurt er als %1$@ onwaar is?",
    "Parte deste ponto: o que acontece se %1$@ for falso?",
    "从这里出发：如果 %1$@ 为假，会怎样？"),

# --- Chaînes : une phrase par lien ---
"Sans le %1$@, la case %2$@ n'a plus qu'un candidat : elle prend le %3$@.": (
    "Without %1$@, cell %2$@ has only one candidate left: it takes %3$@.",
    "Zonder de %1$@ heeft vakje %2$@ nog maar één kandidaat: het krijgt de %3$@.",
    "Sem o %1$@, a casa %2$@ só tem um candidato: fica com o %3$@.",
    "没有 %1$@，格子 %2$@ 就只剩一个候选数：它是 %3$@。"),
"Dans %2$@, le %1$@ n'a alors plus qu'un endroit possible : %3$@ est vrai.": (
    "There is then only one possible place left for %1$@ in %2$@: %3$@ is true.",
    "In %2$@ heeft de %1$@ dan nog maar één mogelijke plaats: %3$@ is waar.",
    "%2$@ fica então só com um lugar possível para o %1$@: %3$@ é verdadeiro.",
    "这时在%2$@中，%1$@ 只剩一个可能的位置：%3$@ 为真。"),
"Les %1$@ cases %2$@ se partagent les chiffres %3$@. Sans le %4$@, il reste autant de chiffres que de cases : elles les prennent tous, donc aussi le %5$@.": (
    "The %1$@ cells %2$@ share the numbers %3$@. Without %4$@, there are as many numbers left as cells: they take them all, so %5$@ too.",
    "De %1$@ vakjes %2$@ delen de cijfers %3$@. Zonder de %4$@ blijven er evenveel cijfers als vakjes over: ze krijgen ze allemaal, dus ook de %5$@.",
    "As %1$@ casas %2$@ partilham os números %3$@. Sem o %4$@, restam tantos números como casas: ficam com todos, portanto também com o %5$@.",
    "%1$@ 个格子 %2$@ 共用数字 %3$@。没有 %4$@，剩下的数字就和格子一样多：全部都要用上，所以 %5$@ 也在其中。"),
"Le rectangle %1$@ ne doit pas contenir seulement %2$@, sinon la grille aurait deux solutions. Sans le %3$@, c'est donc que %4$@ est vrai.": (
    "The rectangle %1$@ must not hold only %2$@, otherwise the puzzle would have two solutions. So without %3$@, it must be that %4$@ is true.",
    "De rechthoek %1$@ mag niet alleen %2$@ bevatten, anders zou de puzzel twee oplossingen hebben. Zonder de %3$@ moet dus wel gelden: %4$@ is waar.",
    "O retângulo %1$@ não pode conter apenas %2$@, senão a grelha teria duas soluções. Portanto, sem o %3$@, %4$@ é forçosamente verdadeiro.",
    "矩形 %1$@ 不能只含 %2$@，否则题目会有两个解。因此没有 %3$@ 时，%4$@ 必为真。"),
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
"La chaîne revient à son point de départ : c'est une boucle. Dans chaque lien, exactement un des deux maillons est vrai, même si on ne sait pas encore lequel.": (
    "The chain comes back to its starting point: it is a loop. In each link, exactly one of the two ends is true, even if we don't know which one yet.",
    "De ketting komt terug bij zijn beginpunt: het is een lus. Van elke schakel is precies een van de twee uiteinden waar, ook al weten we nog niet welk.",
    "A cadeia volta ao seu ponto de partida: é um anel. Em cada ligação, exatamente um dos dois elos é verdadeiro, mesmo que ainda não se saiba qual.",
    "这条链回到了起点：它是一个环。每一段的两个节点中恰好有一个为真，只是还不知道是哪个。"),
"Tout candidat qui gêne les deux maillons d'un même lien est donc impossible.": (
    "So any candidate that clashes with both ends of the same link is impossible.",
    "Elke kandidaat die met beide uiteinden van dezelfde schakel botst, is dus onmogelijk.",
    "Qualquer candidato incompatível com os dois elos de uma mesma ligação é portanto impossível.",
    "因此，与同一段的两个节点都冲突的候选数不可能成立。"),
"Les ensembles traversés gardent aussi tous leurs autres chiffres : ces chiffres sont exclus des cases qui voient toutes leurs places.": (
    "The sets the chain goes through also keep all their other numbers: each of those numbers is ruled out of the cells that see all its places in the set.",
    "De groepen waar de ketting doorheen loopt, houden ook al hun andere cijfers: elk van die cijfers is uitgesloten in de vakjes die al zijn plaatsen in de groep zien.",
    "Os conjuntos atravessados mantêm também todos os seus outros números: cada um deles fica excluído das casas que veem todos os seus lugares no conjunto.",
    "链所经过的数组也保留其余的全部数字：能看到某个数字在数组中所有位置的格子，都要排除这个数字。"),
"Supposer que %1$@ est faux oblige à ce qu'il soit vrai : c'est impossible, donc il est vrai.": (
    "Assuming that %1$@ is false forces it to be true: that is impossible, so it is true.",
    "Aannemen dat %1$@ onwaar is, dwingt af dat dit toch waar is: dat is onmogelijk, dus het is waar.",
    "Supor que %1$@ é falso obriga a que seja verdadeiro: é impossível, portanto é verdadeiro.",
    "假设 %1$@ 为假，却会推出它必为真：这不可能，所以它为真。"),
"Donc si %1$@ est faux, %2$@ est vrai : l'un des deux est toujours vrai.": (
    "So if %1$@ is false, %2$@ is true: at least one of the two is always true.",
    "Dus als %1$@ onwaar is, is %2$@ waar: minstens een van de twee is altijd waar.",
    "Portanto, se %1$@ é falso, %2$@ é verdadeiro: pelo menos um dos dois é sempre verdadeiro.",
    "所以如果 %1$@ 为假，%2$@ 就为真：两者中总有至少一个为真。"),
"Une case qui voit ces deux endroits à la fois ne peut donc pas contenir le %1$@.": (
    "So a cell that sees both of these places at once can't hold %1$@.",
    "Een vakje dat deze twee plaatsen tegelijk ziet, kan dus geen %1$@ bevatten.",
    "Uma casa que vê estes dois lugares ao mesmo tempo não pode portanto conter o %1$@.",
    "因此同时看到这两处的格子不可能是 %1$@。"),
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
"Essaie %1$@ : on va montrer que c'est impossible.": (
    "Try %1$@: we'll show that it's impossible.",
    "Probeer %1$@: we laten zien dat dit onmogelijk is.",
    "Experimenta %1$@: vamos mostrar que é impossível.",
    "试试 %1$@：我们将证明这不可能。"),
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
"%1$@ serait à la fois vrai et faux : c'est impossible. L'hypothèse de départ est donc fausse.": (
    "%1$@ would be both true and false: that is impossible. So the starting assumption is false.",
    "%1$@ zou tegelijk waar en onwaar zijn: dat is onmogelijk. De beginaanname is dus onjuist.",
    "%1$@ seria ao mesmo tempo verdadeiro e falso: é impossível. A hipótese de partida é portanto falsa.",
    "%1$@ 会既为真又为假：这不可能。所以最初的假设不成立。"),
"La case %1$@ est la tige : ses candidats sont %2$@. Chacun d'eux touche un ensemble « presque verrouillé », un pétale.": (
    "Cell %1$@ is the stem: its candidates are %2$@. Each of them touches an “almost locked” set, a petal.",
    "Vakje %1$@ is de stengel: zijn kandidaten zijn %2$@. Elk daarvan raakt een ‘bijna vergrendelde’ groep, een bloemblaadje.",
    "A casa %1$@ é o caule: os seus candidatos são %2$@. Cada um deles toca num conjunto «quase bloqueado», uma pétala.",
    "格子 %1$@ 是花茎：它的候选数是 %2$@。每个候选数都连着一个“待定数组”，也就是一片花瓣。"),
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
"C'est directement la conclusion.": ("That is the conclusion itself.", "Dat is meteen de conclusie.", "É diretamente a conclusão.", "这本身就是结论。"),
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
"Choisis une ligne et une colonne qui se coupent. Hors du bloc du croisement, cherche des chiffres qui n'y ont chacun qu'une place, toujours les deux mêmes. Avec trois chiffres dans ce cas, le motif est complet.": (
    "Pick a row and a column that cross. Outside the box where they cross, look for numbers that have only one place in the row and one in the column, always the same two cells. With three numbers like this, the pattern is complete.",
    "Kies een rij en een kolom die elkaar kruisen. Zoek buiten het blok van het kruispunt cijfers die maar één plaats in de rij en één in de kolom hebben, steeds dezelfde twee vakjes. Met drie van zulke cijfers is het patroon volledig.",
    "Escolhe uma linha e uma coluna que se cruzam. Fora do bloco do cruzamento, procura números que só tenham um lugar na linha e um na coluna, sempre as mesmas duas casas. Com três números assim, o padrão está completo.",
    "选相交的一行和一列。在交叉格所在的宫以外，找出在这一行和这一列上各只有一个位置的数字，而且总是同样的两格。有三个这样的数字，模式就完整了。"),
"Prends deux cases entourées de petits groupes presque verrouillés. Pour un chiffre de la première, essaie chaque chiffre de la seconde : si toutes les paires cassent un groupe, ce chiffre tombe.": (
    "Take two cells surrounded by small almost locked groups. For a number in the first, try each number in the second: if every pair breaks a group, that number goes.",
    "Neem twee vakjes met kleine, bijna vergrendelde groepjes eromheen. Probeer bij een cijfer van het eerste elk cijfer van het tweede: breekt elk paar een groepje, dan valt dat cijfer af.",
    "Toma duas casas rodeadas de pequenos grupos quase bloqueados. Para um número da primeira, experimenta cada número da segunda: se todos os pares quebrarem um grupo, esse número cai.",
    "取两个周围有小型待定数组的格子。对第一格的某个数字，逐个试第二格的数字：如果每一对都会破坏某个数组，这个数字就可以删除。"),
"Quand les deux mêmes candidats reviennent dans beaucoup de cases, cherche une boucle de cinq ou sept cases qui se voient de proche en proche. Repère ensuite celles qui ont un candidat en plus.": (
    "When the same two candidates keep coming back in many cells, look for a loop of five or seven cells where each one sees the next. Then spot the ones that have an extra candidate.",
    "Komen dezelfde twee kandidaten in veel vakjes terug, zoek dan een lus van vijf of zeven vakjes waarin elk vakje het volgende ziet. Kijk daarna welke een extra kandidaat hebben.",
    "Quando os mesmos dois candidatos aparecem em muitas casas, procura um anel de cinco ou sete casas em que cada uma veja a seguinte. Identifica depois as que têm um candidato a mais.",
    "当同样的两个候选数出现在许多格子里时，找一个由五格或七格组成、每一格都看到下一格的环。然后找出其中有多余候选数的格子。"),
"Repère trois chiffres absents de quatre blocs en rectangle. Si les trois mêmes candidats y remplissent trois cases par bloc, une par ligne et par colonne, regarde les rares cases qui ont autre chose.": (
    "Spot three numbers missing from four boxes that form a rectangle. If these same three candidates fill three cells in each box, one per row and per column, look at the few cells that have something else.",
    "Zoek drie cijfers die ontbreken in vier blokken die een rechthoek vormen. Vullen diezelfde drie kandidaten in elk blok drie vakjes, één per rij en per kolom, kijk dan naar de paar vakjes waar nog iets anders in kan.",
    "Identifica três números ausentes de quatro blocos em retângulo. Se esses mesmos três candidatos preencherem três casas em cada bloco, uma por linha e por coluna, olha para as poucas casas que têm outra coisa.",
    "在构成矩形的四个宫里，找出三个都还没填的数字。如果这三个候选数在每个宫里占满三格，每行每列各一格，就看看少数还有其他候选数的格子。"),
"Sur une grille extrême, cherche dans un bloc deux cases alignées qui n'ont que trois ou quatre candidats en tout. Regarde ensuite dans les deux blocs voisins si ces chiffres n'ont qu'une case possible par colonne.": (
    "On an extreme puzzle, look in a box for two cells in line that have only three or four candidates in total. Then check in the two neighbouring boxes whether these numbers have only one possible cell per column.",
    "Zoek bij een extreme puzzel in een blok twee vakjes op één lijn met samen maar drie of vier kandidaten. Kijk dan in de twee aangrenzende blokken of die cijfers per kolom maar één mogelijk vakje hebben.",
    "Numa grelha extrema, procura num bloco duas casas alinhadas que só tenham três ou quatro candidatos no total. Vê depois, nos dois blocos vizinhos, se esses números só têm uma casa possível por coluna.",
    "遇到极难的题目，在一个宫里找排成一线、合起来只有三四个候选数的两格。然后看相邻的两个宫里，这些数字在每一列是否只有一个可能的格子。"),
"Sépare les chiffres en deux groupes. Prends quelques lignes et colonnes, puis compte un groupe par ligne et l'autre par colonne. S'il y a autant de chiffres comptés que de cases vides, le motif est là.": (
    "Split the numbers into two groups. Take a few rows and columns, then count one group by row and the other by column. If there are as many counted numbers as empty cells, the pattern is there.",
    "Verdeel de cijfers in twee groepen. Neem een paar rijen en kolommen en tel dan de ene groep per rij en de andere per kolom. Zijn er evenveel getelde cijfers als lege vakjes, dan heb je het patroon.",
    "Separa os números em dois grupos. Toma algumas linhas e colunas, depois conta um grupo por linha e o outro por coluna. Se houver tantos números contados como casas vazias, o padrão está lá.",
    "把数字分成两组。取几行几列，一组按行计数，另一组按列计数。如果计入的数字和空格一样多，模式就成立。"),

# --- Feux d'artifice ---
"Regarde la croix formée par %1$@ et %2$@, qui se coupent en %3$@.": (
    "Look at the cross formed by %1$@ and %2$@, which meet at %3$@.",
    "Kijk naar het kruis van %1$@ en %2$@, die elkaar snijden in %3$@.",
    "Olha para a cruz que %1$@ e %2$@ formam: cruzam-se em %3$@.",
    "看%1$@和%2$@构成的十字，它们相交于 %3$@。"),
"Hors de %1$@, les chiffres %2$@ n'y ont que deux places possibles : %3$@ et %4$@.": (
    "Outside %1$@, the numbers %2$@ have only two possible places there: %3$@ and %4$@.",
    "Buiten %1$@ hebben de cijfers %2$@ daar maar twee mogelijke plaatsen: %3$@ en %4$@.",
    "Sem contar %1$@, os números %2$@ só têm aí dois lugares possíveis: %3$@ e %4$@.",
    "除%1$@以外，数字 %2$@ 在十字上只有两个可能的位置：%3$@ 和 %4$@。"),
"Prends l'un de ces chiffres. S'il n'est ni en %1$@ ni en %2$@, il est dans %3$@ à la fois pour %4$@ et pour %5$@ : c'est donc leur croisement, %6$@.": (
    "Take one of these numbers. If it is in neither %1$@ nor %2$@, it is in %3$@ for both %4$@ and %5$@: so it is where they cross, %6$@.",
    "Neem een van deze cijfers. Staat het niet in %1$@ en ook niet in %2$@, dan staat het in %3$@, zowel voor %4$@ als voor %5$@: dus op hun kruispunt, %6$@.",
    "Toma um destes números. Se não estiver em %1$@ nem em %2$@, então %3$@ contém-no, tanto para %4$@ como para %5$@: está portanto no cruzamento das duas, %6$@.",
    "取其中一个数字。如果它既不在 %1$@，也不在 %2$@，那么对%4$@和%5$@来说，它都在%3$@里：也就是在两者的交叉格 %6$@。"),
"Chacun des trois chiffres occupe ainsi au moins une des trois cases : ils les remplissent toutes, et chacun n'y va qu'une fois.": (
    "So each of the three numbers takes at least one of the three cells: they fill them all, and each goes there only once.",
    "Zo bezet elk van de drie cijfers minstens een van de drie vakjes: ze vullen ze allemaal, en elk cijfer staat er maar één keer.",
    "Assim, cada um dos três números ocupa pelo menos uma das três casas: preenchem-nas todas, e cada um só vai para lá uma vez.",
    "这样，三个数字各自至少占据三格中的一格：它们会填满这三格，而且每个数字只出现一次。"),
"Ailleurs dans %1$@, hors de la croix, un de ces chiffres devrait aller en %2$@ et en %3$@ à la fois : c'est exclu aussi.": (
    "If one of these numbers were elsewhere in %1$@, outside the cross, it would have to go in both %2$@ and %3$@: that is ruled out too.",
    "Stond een van deze cijfers elders in %1$@, buiten het kruis, dan moest het in %2$@ en in %3$@ tegelijk staan: ook dat is uitgesloten.",
    "Olha para %1$@: noutra casa, fora da cruz, um destes números teria de ir para %2$@ e para %3$@ ao mesmo tempo. Também fica excluído.",
    "如果其中一个数字在%1$@的其他格子里、不在十字上，它就得同时填在 %2$@ 和 %3$@：这也要排除。"),
"Les cases %1$@ forment un rectangle sur quatre blocs.": (
    "Cells %1$@ form a rectangle across four boxes.",
    "De vakjes %1$@ vormen een rechthoek over vier blokken.",
    "As casas %1$@ formam um retângulo sobre quatro blocos.",
    "格子 %1$@ 在四个宫上构成一个矩形。"),
"Sur la ligne et la colonne de %1$@, les chiffres %2$@ n'ont hors de son bloc que les places %3$@ et %4$@.": (
    "In the row and column of %1$@, the only places for the numbers %2$@ outside its box are %3$@ and %4$@.",
    "In de rij en de kolom van %1$@ hebben de cijfers %2$@ buiten zijn blok alleen de plaatsen %3$@ en %4$@.",
    "Na linha e na coluna de %1$@, os números %2$@ só têm, fora do seu bloco, os lugares %3$@ e %4$@.",
    "在 %1$@ 所在的行和列上，数字 %2$@ 在它的宫以外只有 %3$@ 和 %4$@ 这两个位置。"),
"Un de ces chiffres absent des deux ailes %1$@ et %2$@ va forcément au croisement de sa ligne et de sa colonne.": (
    "If one of these numbers is in neither of the two wings %1$@ and %2$@, it must go where its row and its column cross.",
    "Staat een van deze cijfers in geen van beide vleugels %1$@ en %2$@, dan staat het zeker op het kruispunt van zijn rij en zijn kolom.",
    "Se um destes números não estiver em nenhuma das duas asas %1$@ e %2$@, vai forçosamente para o cruzamento da sua linha com a sua coluna.",
    "如果其中一个数字不在 %1$@ 和 %2$@ 这两个翼格里，它必定在它的行与列的交叉格。"),
"Quatre chiffres occupent donc chacun au moins une des quatre cases : ils les remplissent toutes, et %1$@ ne garde que %2$@, %3$@ que %4$@.": (
    "So four numbers each take at least one of the four cells: they fill them all, and %1$@ keeps only %2$@, while %3$@ keeps only %4$@.",
    "Vier cijfers bezetten dus elk minstens een van de vier vakjes: ze vullen ze allemaal, en %1$@ houdt alleen %2$@ over, %3$@ alleen %4$@.",
    "Quatro números ocupam portanto, cada um, pelo menos uma das quatro casas: preenchem-nas todas, e %1$@ só mantém %2$@, e %3$@ só %4$@.",
    "因此四个数字各自至少占据四格中的一格：它们会填满这四格，%1$@ 只保留 %2$@，%3$@ 只保留 %4$@。"),
"Ailleurs dans le bloc d'un croisement, hors de la croix, son chiffre devrait aller aux deux ailes à la fois : c'est exclu aussi.": (
    "If a number of one crossing cell were elsewhere in that cell's box, outside the cross, it would have to go in both wings at once: that is ruled out too.",
    "Stond een cijfer van een kruispunt elders in het blok van dat kruispunt, buiten het kruis, dan moest het in beide vleugels tegelijk staan: ook dat is uitgesloten.",
    "Noutra casa do bloco de um cruzamento, fora da cruz, um número desse cruzamento teria de ir para as duas asas ao mesmo tempo: também fica excluído.",
    "如果某个交叉格的数字在该宫的其他格子里、不在十字上，它就得同时填在两个翼格：这也要排除。"),

# --- Exclusion par paire ---
"Prends ensemble les cases %1$@ et %2$@, et essaie le %3$@ en %1$@.": (
    "Take cells %1$@ and %2$@ together, and try %3$@ in %1$@.",
    "Neem de vakjes %1$@ en %2$@ samen en probeer de %3$@ in %1$@.",
    "Toma em conjunto as casas %1$@ e %2$@, e experimenta o %3$@ em %1$@.",
    "把格子 %1$@ 和 %2$@ 放在一起看，试着在 %1$@ 填 %3$@。"),
"Avec le %1$@ aussi en %2$@ : les deux cases se voient, c'est impossible.": (
    "With %1$@ in %2$@ too: the two cells see each other, so that is impossible.",
    "Met de %1$@ ook in %2$@: de twee vakjes zien elkaar, dat is onmogelijk.",
    "Com o %1$@ também em %2$@: as duas casas veem-se, é impossível.",
    "如果 %2$@ 也是 %1$@：两格互相看到，不可能。"),
"Avec le %1$@ en %2$@ : la case %3$@ perdrait ses deux candidats.": (
    "With %1$@ in %2$@: cell %3$@ would lose both its candidates.",
    "Met de %1$@ in %2$@: vakje %3$@ zou zijn twee kandidaten verliezen.",
    "Com o %1$@ em %2$@: a casa %3$@ perderia os seus dois candidatos.",
    "如果 %2$@ 是 %1$@：格子 %3$@ 就会失去它的两个候选数。"),
"Avec le %1$@ en %2$@ : les %3$@ cases %4$@ n'auraient plus que %5$@ chiffres.": (
    "With %1$@ in %2$@: the %3$@ cells %4$@ would have too few numbers left: %5$@.",
    "Met de %1$@ in %2$@: de %3$@ vakjes %4$@ zouden te weinig cijfers overhouden: %5$@.",
    "Com o %1$@ em %2$@: as %3$@ casas %4$@ ficariam com números a menos: só %5$@.",
    "如果 %2$@ 是 %1$@：%3$@ 个格子 %4$@ 就只剩 %5$@ 个数字。"),
"Aucune possibilité ne reste en %1$@ : le %2$@ n'est donc pas en %3$@.": (
    "No possibility is left in %1$@: so %2$@ is not in %3$@.",
    "In %1$@ blijft geen enkele mogelijkheid over: de %2$@ staat dus niet in %3$@.",
    "Não resta nenhuma possibilidade em %1$@: o %2$@ não está portanto em %3$@.",
    "%1$@ 没有任何可能了：所以 %3$@ 不是 %2$@。"),

# --- Rectangle étendu, oddagone, tridagone ---
"Les six cases %1$@ sont sur deux lignes ou colonnes et trois blocs. Hormis %2$@, elles ne contiennent que les chiffres %3$@.": (
    "The six cells %1$@ lie in two rows or columns and three boxes. Apart from %2$@, they hold only the numbers %3$@.",
    "De zes vakjes %1$@ liggen in twee rijen of kolommen en drie blokken. Afgezien van %2$@ bevatten ze alleen de cijfers %3$@.",
    "As seis casas %1$@ ficam em duas linhas ou colunas e três blocos. Exceto %2$@, só contêm os números %3$@.",
    "六个格子 %1$@ 位于两行（或两列）、三个宫中。除 %2$@ 以外，它们只含数字 %3$@。"),
"Si toutes ne contenaient que ces trois chiffres, on pourrait échanger les deux rangées sans gêner le reste : la grille aurait deux solutions. Or elle n'en a qu'une.": (
    "If they all held only these three numbers, the two rows or columns could be swapped in these cells without disturbing the rest: the puzzle would have two solutions. But it has only one.",
    "Als ze allemaal alleen deze drie cijfers bevatten, kon je de twee rijen of kolommen in deze vakjes verwisselen zonder de rest te storen: de puzzel zou twee oplossingen hebben. Maar hij heeft er maar één.",
    "Se todas só contivessem estes três números, seria possível trocar as duas linhas ou colunas nestas casas sem perturbar o resto: a grelha teria duas soluções. Ora, só tem uma.",
    "如果它们全都只含这三个数字，就可以在这些格子中对调这两行（或两列），而不影响其他格子：题目就会有两个解。但它只有一个解。"),
"Seule %1$@ peut éviter cela : elle prend forcément un de ses autres candidats, %2$@.": (
    "Only %1$@ can prevent this: it must take one of its other candidates: %2$@.",
    "Alleen %1$@ kan dit voorkomen: dat vakje krijgt zeker een van zijn andere kandidaten: %2$@.",
    "Só %1$@ pode evitar isto: fica forçosamente com um dos seus outros candidatos: %2$@.",
    "只有 %1$@ 能避免这种情况：它必须填它的其他候选数之一：%2$@。"),
"Pour l'éviter, le %1$@ est forcément dans l'une de ces cases : %2$@. Une case qui les voit toutes ne peut pas l'avoir.": (
    "To avoid this, %1$@ must be in at least one of these cells: %2$@. A cell that sees them all can't have it.",
    "Om dit te voorkomen staat de %1$@ zeker in minstens een van deze vakjes: %2$@. Een vakje dat ze allemaal ziet, kan hem niet hebben.",
    "Para o evitar, o %1$@ está forçosamente em pelo menos uma destas casas: %2$@. Uma casa que as vê todas não o pode ter.",
    "要避免这种情况，这些格子中必有至少一格是 %1$@：%2$@。能看到所有这些格子的格子不可能是它。"),
"Suis la boucle %1$@ : chaque case voit la suivante, la dernière voit la première, et toutes peuvent contenir le %2$@ et le %3$@.": (
    "Follow the loop %1$@: each cell sees the next, the last sees the first, and %2$@ and %3$@ are possible in all of them.",
    "Volg de lus %1$@: elk vakje ziet het volgende, het laatste ziet het eerste, en de %2$@ en de %3$@ zijn in elk ervan mogelijk.",
    "Segue o anel %1$@: cada casa vê a seguinte, a última vê a primeira, e o %2$@ e o %3$@ são possíveis em todas.",
    "沿着环 %1$@ 走：每一格都看到下一格，最后一格看到第一格，而且 %2$@ 和 %3$@ 在每一格中都有可能。"),
"Avec ces deux chiffres seulement, il faudrait les alterner d'une case à l'autre. Sur une boucle de %1$@ cases, un nombre impair, on finit toujours avec deux voisines identiques : c'est impossible.": (
    "With only these two numbers, they would have to alternate from one cell to the next. In a loop of %1$@ cells, an odd number, you always end up with two identical neighbours: that is impossible.",
    "Met alleen deze twee cijfers zouden ze elkaar van vakje tot vakje moeten afwisselen. In een lus van %1$@ vakjes, een oneven aantal, krijg je altijd twee gelijke buren: dat is onmogelijk.",
    "Só com estes dois números, seria preciso alterná-los de uma casa para a outra. Num anel de %1$@ casas, um número ímpar, acaba-se sempre com duas vizinhas iguais: é impossível.",
    "如果只有这两个数字，它们就得逐格交替。环上有 %1$@ 格，是奇数，最后总会有相邻两格相同：这不可能。"),
"Quatre blocs en rectangle ont chacun trois cases, une par ligne et une par colonne : %1$@.": (
    "Four boxes that form a rectangle have three cells each, one per row and one per column: %1$@.",
    "Vier blokken die een rechthoek vormen, hebben elk drie vakjes, één per rij en één per kolom: %1$@.",
    "Quatro blocos em retângulo têm três casas cada um, uma por linha e uma por coluna: %1$@.",
    "在构成矩形的四个宫里，各取三格，每行一格、每列一格：%1$@。"),
"Hormis %1$@, ces douze cases ne contiennent que les chiffres %2$@.": (
    "Apart from %1$@, these twelve cells hold only the numbers %2$@.",
    "Afgezien van %1$@ bevatten deze twaalf vakjes alleen de cijfers %2$@.",
    "Exceto %1$@, estas doze casas só contêm os números %2$@.",
    "除 %1$@ 以外，这十二格只含数字 %2$@。"),
"Remplir ces douze cases avec ces trois chiffres seulement est impossible : dans cette disposition, tous les essais finissent avec deux chiffres identiques sur une même ligne ou colonne.": (
    "Filling these twelve cells with only these three numbers is impossible: in this layout, every attempt ends with the same number twice in a row or column.",
    "Deze twaalf vakjes met alleen deze drie cijfers vullen is onmogelijk: in deze opstelling eindigt elke poging met twee gelijke cijfers in dezelfde rij of kolom.",
    "Preencher estas doze casas só com estes três números é impossível: nesta disposição, todas as tentativas acabam com dois números iguais na mesma linha ou coluna.",
    "只用这三个数字填满这十二格是不可能的：在这种布局下，无论怎么试，最后总有同一行或同一列出现两个相同的数字。"),
"L'un des candidats en plus est donc vrai. Essaie-les tous.": (
    "So at least one of the extra candidates is true. Try them all.",
    "Minstens een van de extra kandidaten is dus waar. Probeer ze allemaal.",
    "Pelo menos um dos candidatos a mais é portanto verdadeiro. Experimenta-os todos.",
    "因此多出的候选数中至少有一个为真。逐个试一遍。"),

# --- Exocet ---
"La base : %1$@, avec les seuls candidats %2$@.": (
    "The base: %1$@, with only the candidates %2$@.",
    "De basis: %1$@, met alleen de kandidaten %2$@.",
    "A base: %1$@, apenas com os candidatos %2$@.",
    "基格：%1$@，只有候选数 %2$@。"),
"Les cibles : %1$@ et %2$@, dans les deux blocs voisins. Leurs compagnes %3$@ n'ont aucun de ces chiffres.": (
    "The targets: %1$@ and %2$@, in the two neighbouring boxes. Their companion cells %3$@ have none of these numbers.",
    "De doelvakjes: %1$@ en %2$@, in de twee aangrenzende blokken. Hun partnervakjes %3$@ hebben geen van deze cijfers.",
    "Os alvos: %1$@ e %2$@, nos dois blocos vizinhos. As suas casas companheiras %3$@ não têm nenhum destes números.",
    "目标格：%1$@ 和 %2$@，在相邻的两个宫里。它们的伴随格 %3$@ 不含这些数字中的任何一个。"),
"Prends un chiffre vrai de la base. Dans ces trois blocs, il ne peut croiser %1$@ que dans une cible : partout ailleurs, la base ou les compagnes l'excluent.": (
    "Take a number that is true in the base. In these three boxes, it can only meet %1$@ in a target: everywhere else, the base or the companion cells rule it out.",
    "Neem een cijfer dat in de basis waar is. In deze drie blokken kan het %1$@ alleen in een doelvakje kruisen: overal elders sluiten de basis of de partnervakjes het uit.",
    "Toma um número verdadeiro da base. Nestes três blocos, só pode cruzar %1$@ num alvo: em todo o resto, a base ou as casas companheiras excluem-no.",
    "取基格中一个为真的数字。在这三个宫里，它在%1$@上只能填在目标格：其他地方都被基格或伴随格排除。"),
"Il lui faut une place sur chacune des trois, et hors de ces blocs il n'en a que deux au plus. Il occupe donc une des cibles.": (
    "It needs a place in each of these three rows or columns, and outside these boxes it has two at most. So it takes at least one of the targets.",
    "Het heeft in elk van deze drie rijen of kolommen een plaats nodig, en buiten deze blokken heeft het er hooguit twee. Het bezet dus minstens een van de doelvakjes.",
    "Precisa de um lugar em cada uma destas três linhas ou colunas, e fora destes blocos só tem dois, no máximo. Ocupa portanto pelo menos um dos alvos.",
    "它在这三列（或三行）上各需要一个位置，而在这些宫以外最多只有两个。因此它至少占据一个目标格。"),
"La base a deux chiffres et il y a deux cibles : elles prennent exactement les deux chiffres de la base, un chacune. Tout autre candidat y est impossible.": (
    "The base has two numbers and there are two targets: they take exactly the two numbers of the base, one each. Any other candidate is impossible there.",
    "De basis heeft twee cijfers en er zijn twee doelvakjes: die krijgen precies de twee cijfers van de basis, elk één. Elke andere kandidaat is daar onmogelijk.",
    "A base tem dois números e há dois alvos: ficam exatamente com os dois números da base, um cada. Qualquer outro candidato é impossível neles.",
    "基格有两个数字，目标格也有两个：它们恰好填入基格的那两个数字，各一个。其中任何其他候选数都不可能。"),
"Si la cible prenait un chiffre dont les autres places dépendent de sa propre rangée (%1$@), il lui manquerait une place : exclu.": (
    "If a target took a number whose other places depend on that target's own row or column (%1$@), that number would be one place short: ruled out.",
    "Kreeg een doelvakje een cijfer waarvan de andere plaatsen van de eigen rij of kolom van dat doelvakje afhangen (%1$@), dan kwam dat cijfer een plaats tekort: uitgesloten.",
    "Se um alvo ficasse com um número cujos outros lugares dependem da própria linha ou coluna desse alvo (%1$@), faltaria um lugar a esse número: excluído.",
    "如果某个目标格填入的数字，其余位置要依靠该目标格自己所在的行或列（%1$@），这个数字就会少一个位置：排除。"),
"Le chiffre d'une cible doit aussi trouver place à côté de l'autre cible. Ce n'est pas possible ici pour : %1$@.": (
    "The number in one target must also find a place next to the other target. For at least one of the targets, that is not possible here with: %1$@.",
    "Het cijfer van het ene doelvakje moet ook een plaats vinden naast het andere. Voor minstens een van de doelvakjes kan dat hier niet met: %1$@.",
    "O número de um alvo tem também de encontrar lugar ao lado do outro alvo. Para pelo menos um dos alvos, isso não é possível aqui com: %1$@.",
    "一个目标格的数字，在另一个目标格旁边也必须有位置。至少对其中一个目标格来说，以下数字在这里做不到：%1$@。"),
"Un chiffre qui ne peut aller dans aucune cible n'est pas non plus dans la base : %1$@.": (
    "A number that can't go in either target isn't in the base either: %1$@.",
    "Een cijfer dat in geen van beide doelvakjes kan, staat ook niet in de basis: %1$@.",
    "Um número que não pode ir para nenhum dos alvos também não está na base: %1$@.",
    "两个目标格都不能填的数字，也不在基格中：%1$@。"),

# --- Ensemble multi-secteurs ---
"Prends les %1$@ cases vides au croisement de %2$@ et de %3$@.": (
    "Take the %1$@ empty cells where %2$@ cross %3$@.",
    "Neem de %1$@ lege vakjes waar %2$@ en %3$@ elkaar kruisen.",
    "Toma as %1$@ casas vazias onde %2$@ cruzam %3$@.",
    "取%2$@与%3$@相交处的 %1$@ 个空格。"),
"Compte dans %1$@ : %2$@.": (
    "Count in %1$@: %2$@.",
    "Tel in %1$@: %2$@.",
    "Olha para %1$@ e conta: %2$@.",
    "在%1$@中计入：%2$@。"),
"Cela fait %1$@ chiffres comptés, pour %1$@ cases. Chaque case en utilise un, et un même compte ne sert qu'une fois : ils servent donc tous.": (
    "That makes %1$@ counted numbers for %1$@ cells. Each cell uses one, and each counted number can be used only once: so they are all used.",
    "Dat zijn %1$@ getelde cijfers voor %1$@ vakjes. Elk vakje gebruikt er één, en elk geteld cijfer dient maar één keer: ze worden dus allemaal gebruikt.",
    "São %1$@ números contados para %1$@ casas. Cada casa usa um, e cada número contado só serve uma vez: são portanto todos usados.",
    "这样共计入 %1$@ 个数字，对应 %1$@ 个格子。每格用掉一个，而每个计入的数字只能用一次：所以它们全都会用上。"),
"Chaque chiffre compté est ainsi placé dans le groupe : il disparaît du reste de sa ligne ou de sa colonne.": (
    "So each counted number is placed inside the group: it disappears from the rest of the row or column it was counted in.",
    "Elk geteld cijfer staat zo binnen de groep: het verdwijnt uit de rest van de rij of kolom waarin het geteld is.",
    "Cada número contado fica assim colocado dentro do grupo: desaparece do resto da linha ou coluna em que foi contado.",
    "这样，每个计入的数字都填在这组格子里：它从计入它的那一行或那一列的其余格子中消失。"),

# --- Poisson Kraken, filets forcés ---
"Sans la nageoire, le motif est complet et retire le %1$@ de %2$@. Reste à voir ce que donne la nageoire.": (
    "Without the fin, the pattern is complete and removes %1$@ from %2$@. It remains to be seen what the fin gives.",
    "Zonder de vin is het patroon volledig en verwijdert het de %1$@ uit %2$@. Nu nog kijken wat de vin oplevert.",
    "Sem a barbatana, o padrão está completo e retira o %1$@ de %2$@. Falta ver o que dá a barbatana.",
    "没有鳍时，模式完整，会把 %1$@ 从 %2$@ 中删除。接下来看鳍会带来什么结果。"),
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
"Donc %1$@ est vrai.": ("So %1$@ is true.", "Dus %1$@ is waar.", "Logo, %1$@ é verdadeiro.", "所以 %1$@ 为真。"),
"Donc %1$@ est faux.": ("So %1$@ is false.", "Dus %1$@ is onwaar.", "Logo, %1$@ é falso.", "所以 %1$@ 为假。"),
}
