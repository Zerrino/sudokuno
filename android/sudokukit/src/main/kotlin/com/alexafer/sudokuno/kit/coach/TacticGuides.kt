// Écrit par tools/coach/fiches.py à partir de tools/coach/fiches*.json et exemples*.json : ne pas modifier ici.
package com.alexafer.sudokuno.kit.coach

internal fun writtenGuide(id: String): TacticGuide? =
    when (id) {
        "fullHouse" -> TacticGuide(
                idea = Say("Quand il ne reste qu'une case vide dans une ligne, une colonne ou un bloc, elle reçoit le seul chiffre qui manque."),
                whenToLook = Say("Tout le temps. Chaque chiffre posé peut presque remplir sa ligne, sa colonne ou son bloc : regarde-les aussitôt."),
                spotting = listOf(
                    Say("Cherche une ligne, une colonne ou un bloc qui n'a plus qu'une case vide."),
                    Say("Compte de 1 à 9 en pointant les chiffres déjà posés."),
                    Say("Le chiffre que tu n'as pas trouvé va dans la case vide."),
                ),
                why = Say("Une ligne, une colonne ou un bloc contient chaque chiffre de 1 à 9 une seule fois. Huit chiffres y sont déjà : la dernière case prend le neuvième."),
                trap = Say("Vérifie qu'il n'y a bien qu'une case vide. S'il en reste deux, il manque deux chiffres, et cette règle ne dit pas lequel va où."),
                example = CoachExample(givens = "004690003067301085008700160009160050000452007050987400000009300020006540900034208",
                                      values = "004690003067301085008700160009160050000452007050987400000009300020006540900034208",
                                      candidates = "0j010000004g202200020000000a008000000m8400000a0g00008a6e6c00000004400002554515000000d085001700170000000007137p691h4i230000211165000540210000008100211h0g0000002100"))
        "hiddenSingleBox" -> TacticGuide(
                idea = Say("Dans un bloc, un chiffre n'a plus qu'une case possible : il y va."),
                whenToLook = Say("Dès le début de la grille, surtout avec les chiffres déjà posés cinq fois ou plus."),
                spotting = listOf(
                    Say("Choisis un chiffre et un bloc où il manque."),
                    Say("Repère ce chiffre dans les blocs voisins, puis barre du regard les lignes et les colonnes où il est déjà."),
                    Say("Regarde les cases vides du bloc qui ne sont pas barrées. S'il n'en reste qu'une, le chiffre y va."),
                ),
                why = Say("Le bloc doit contenir ce chiffre. Toutes ses cases sont exclues sauf une, il est donc dans celle-là."),
                trap = Say("La case accepte peut-être encore d'autres chiffres. C'est normal : c'est le chiffre qui n'a qu'une place, pas la case qui n'a qu'un chiffre."),
                example = CoachExample(givens = "003001008000408732000307004304070620250060007016230809900586070807013000105000900",
                                      values = "003001008000408732000307004304070620250060007016230809900586070807013000105000900",
                                      candidates = "3oba00908i000g9g001g9081008g000000001gd2c3008i000h9h0000c000c1008g00000h0000c0c100880d090020000000000o000o00000e020000000f0005001a008000000q1o1g001e00200a0a005814"))
        "hiddenSingleLine" -> TacticGuide(
                idea = Say("Dans une ligne ou une colonne, un chiffre n'a plus qu'une case possible : il y va."),
                whenToLook = Say("Quand la recherche bloc par bloc ne donne plus rien, sur les lignes et les colonnes qui ont peu de cases vides."),
                spotting = listOf(
                    Say("Choisis une ligne ou une colonne avec deux à cinq cases vides, et liste les chiffres qui manquent."),
                    Say("Prends un de ces chiffres. Pour chaque case vide d'une ligne, regarde s'il est déjà dans la colonne ou dans le bloc de cette case. Pour une colonne, regarde la ligne et le bloc."),
                    Say("S'il ne reste qu'une case où il n'est pas exclu, pose-le là."),
                ),
                why = Say("La ligne ou la colonne doit contenir ce chiffre. Il est exclu de toutes ses cases vides sauf une, il est donc dans celle-là."),
                trap = Say("N'oublie pas le bloc. Une case peut sembler libre dans sa colonne alors que son bloc contient déjà le chiffre."),
                example = CoachExample(givens = "041600800080000931200980650002090000090502316050070200037268005810700420009000760",
                                      values = "941635872685427931273981654062090507790502316050076209437268195816759423529000768",
                                      candidates = "00000000000000000000000000000000000000000000000000000005000045000c00480000004800080000000005004845000000480000000000000000000000000000000000000000000005090c000000"))
        "nakedSingle" -> TacticGuide(
                idea = Say("Une case où huit chiffres sont exclus ne peut contenir que le neuvième."),
                whenToLook = Say("Quand une case se trouve au croisement d'une ligne, d'une colonne et d'un bloc déjà bien remplis."),
                spotting = listOf(
                    Say("Choisis une case vide entourée de beaucoup de chiffres."),
                    Say("Récite de 1 à 9 et saute chaque chiffre déjà présent dans sa ligne, sa colonne ou son bloc."),
                    Say("S'il ne reste qu'un chiffre, pose-le. S'il en reste deux ou trois, note-les : ce sont les candidats de la case, les chiffres encore possibles."),
                ),
                why = Say("La case ne peut répéter aucun chiffre de sa ligne, de sa colonne ou de son bloc. Il ne reste qu'un chiffre permis, et elle doit en recevoir un."),
                trap = Say("Compte les trois zones à la fois : la ligne, la colonne et le bloc. Oublier l'une des trois fait croire qu'il reste plusieurs chiffres."),
                example = CoachExample(givens = "040900005180200000050700000008400003000020780900580040000050020037004800004000000",
                                      values = "740908005180205007350706008628479513415623789973581642861357924237194856594862371",
                                      candidates = "000012000500031400000090000c000894000000820009000b8000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000"))
        "pointing" -> TacticGuide(
                idea = Say("Dans un bloc, toutes les places d'un chiffre sont sur une même ligne ou colonne : ce chiffre disparaît du reste de cette ligne ou colonne."),
                whenToLook = Say("Dès que tu as noté les candidats, c'est-à-dire les chiffres encore possibles dans chaque case. C'est le premier contrôle à faire quand plus rien ne se pose."),
                spotting = listOf(
                    Say("Choisis un bloc et un chiffre qui y manque."),
                    Say("Regarde les cases du bloc où ce chiffre est encore candidat."),
                    Say("Si elles sont toutes sur la même ligne ou la même colonne, suis cette ligne ou cette colonne hors du bloc."),
                    Say("Efface ce chiffre des cases que tu y rencontres."),
                ),
                why = Say("Le bloc doit contenir ce chiffre, donc l'une de ces cases l'aura. La ligne ou la colonne commune aura alors déjà ce chiffre : il ne peut pas y être une seconde fois, hors du bloc."),
                trap = Say("On efface hors du bloc, jamais dedans. Et il faut toutes les places du bloc : une seule place hors de l'alignement annule tout."),
                example = CoachExample(givens = "860200500050603100002050080000800004000092070600000090000060010000000000030401200",
                                      values = "861240530054683120302150486020816354483592671615734892240060010106020040530471260",
                                      candidates = "0000000000a00000a0a000000000000000a000a0000000a0000000a000a00000000000000000000000000000000000000000000000000000e084004ga000ck00a00084004ga000ck0000c00000000000c0"))
        "claiming" -> TacticGuide(
                idea = Say("Sur une ligne ou une colonne, toutes les places d'un chiffre sont dans un même bloc : ce chiffre disparaît des autres cases de ce bloc."),
                whenToLook = Say("Juste après le pointage. C'est le même contrôle dans l'autre sens : on part de la ligne et on nettoie le bloc."),
                spotting = listOf(
                    Say("Choisis une ligne ou une colonne et un chiffre qui y manque."),
                    Say("Regarde ses cases encore possibles sur cette ligne ou cette colonne."),
                    Say("Si elles sont toutes dans le même bloc, regarde les autres cases de ce bloc."),
                    Say("Efface-y ce chiffre."),
                ),
                why = Say("La ligne ou la colonne doit contenir ce chiffre, donc l'une de ces cases l'aura. Elle est dans ce bloc : le bloc a son exemplaire, et ses autres cases ne peuvent pas l'avoir."),
                trap = Say("On efface dans le bloc, hors de la ligne de départ. Beaucoup de joueurs effacent sur la ligne, comme pour le pointage : il n'y a rien à y effacer."),
                example = CoachExample(givens = "501400908900008002000100500018000009006000250000020084600080000107004000020609000",
                                      values = "501402908943508012802190540218045009496800250735926184659080420187204090324609870",
                                      candidates = "003000003400001400000000003000300000003000000024000034000000240000341400000000000525000024000000000000000000000000240025000005000000000k0014001k000000000h0000000h"))
        "lockedPair" -> TacticGuide(
                idea = Say("Deux cases voisines d'un même bloc et d'une même ligne ou colonne n'ont que les deux mêmes candidats : elles se réservent ces chiffres dans les deux zones."),
                whenToLook = Say("Quand tu trouves une paire nue, regarde toujours si ses deux cases sont dans le même bloc. Tu peux alors effacer deux fois."),
                spotting = listOf(
                    Say("Cherche dans un bloc deux cases alignées qui n'ont que deux candidats, les mêmes."),
                    Say("Efface ces deux chiffres des autres cases du bloc."),
                    Say("Efface-les aussi du reste de la ligne ou de la colonne."),
                ),
                why = Say("Deux cases doivent se partager deux chiffres : l'une prend l'un, l'autre prend l'autre. Le bloc et la ligne (ou la colonne) ont donc déjà ces deux chiffres, et leurs autres cases ne peuvent pas les avoir."),
                trap = Say("Ne t'arrête pas au bloc. L'erreur courante est d'oublier la moitié des effacements, sur la ligne ou la colonne."),
                example = CoachExample(givens = "002000000500019700036007014085600300000030000003004560760900200009170005000000600",
                                      values = "172468953548319726936007814485601300697030140213704560764900201029176405051040600",
                                      candidates = "0000000000000000000000000000000000000000000i0i0000000000000000820000a0a20000004i000i00004200000000c0000000c0000000004g0k00440044000000000000440044000042000600e4a0"))
        "nakedPair" -> TacticGuide(
                idea = Say("Deux cases d'une même ligne, colonne ou bloc n'ont que les deux mêmes candidats : ces deux chiffres sont pour elles, et pour personne d'autre dans cette zone."),
                whenToLook = Say("Dès que plusieurs cases n'ont plus que deux candidats."),
                spotting = listOf(
                    Say("Repère une case qui n'a que deux candidats, par exemple 1 et 8."),
                    Say("Cherche sa jumelle, avec exactement les deux mêmes candidats, dans sa ligne, sa colonne ou son bloc."),
                    Say("Efface ces deux chiffres de toutes les autres cases de la zone qu'elles partagent."),
                ),
                why = Say("Ces deux cases ne peuvent prendre que ces deux chiffres, et pas le même. Elles les utilisent donc tous les deux, dans un ordre encore inconnu, et aucune autre case de la zone ne peut les avoir."),
                trap = Say("Une case avec 1, 8 et 5 ne fait pas partie de la paire. Il faut deux cases limitées à ces deux chiffres."),
                example = CoachExample(givens = "005000040001030650090062030006013000029000360000620500070350020063040700010000400",
                                      values = "635187040281934657090562030056013000129075360340629500070350026063240705512796483",
                                      candidates = "000000000000820082000000000000000000280028000000410041600000480000c2a0ca000000480000000048000060000000002141c80048000041810000c00000000041008100000000000000000000"))
        "hiddenPair" -> TacticGuide(
                idea = Say("Dans une zone, deux chiffres n'ont que les deux mêmes cases possibles : ces cases sont pour eux, et leurs autres candidats s'effacent."),
                whenToLook = Say("Quand les cases ont encore beaucoup de candidats et que les paires nues ne se voient pas. Une zone est une ligne, une colonne ou un bloc."),
                spotting = listOf(
                    Say("Dans une zone, compte les places de chaque chiffre qui manque."),
                    Say("Garde ceux qui n'ont que deux places."),
                    Say("Si deux de ces chiffres ont exactement les deux mêmes cases, efface tous les autres candidats de ces deux cases."),
                ),
                why = Say("Chacun des deux chiffres doit aller dans une de ces deux cases, et ils ne peuvent pas aller dans la même. Ils les remplissent donc toutes les deux : aucun autre chiffre n'y a de place."),
                trap = Say("On efface dans les deux cases de la paire, pas autour. C'est l'inverse de la paire nue."),
                example = CoachExample(givens = "070502000430009700000000009000000902003700680520006070068000100200000000000105000",
                                      values = "079532010435019720012000539786351942193724685524006371068200150251000000047105200",
                                      candidates = "500000000000480018000000500000000050500000183860000000000000000000000000000000000000000000000000c0c00000000084000000882400002c00000098286448902484000000d000009044"))
        "lockedTriple" -> TacticGuide(
                idea = Say("Les trois cases où un bloc croise une ligne ou une colonne se partagent trois chiffres : ces chiffres disparaissent du reste du bloc et du reste de la ligne ou de la colonne."),
                whenToLook = Say("Quand les trois cases d'un croisement entre un bloc et une ligne sont encore vides et ont peu de candidats."),
                spotting = listOf(
                    Say("Regarde trois cases vides alignées dans un même bloc."),
                    Say("Liste tous leurs candidats ensemble. S'il n'y a que trois chiffres différents, le triplet est là."),
                    Say("Efface ces trois chiffres des autres cases du bloc, puis du reste de la ligne ou de la colonne."),
                ),
                why = Say("Trois cases ne disposent que de trois chiffres, et ne peuvent pas en répéter un. Elles les utilisent donc tous les trois, et les deux zones qui les contiennent ont déjà ces chiffres."),
                trap = Say("Les trois cases n'ont pas besoin d'avoir chacune les trois chiffres. 1 et 5, 5 et 8, 1 et 8 suffisent : c'est le total qui compte."),
                example = CoachExample(givens = "000402300034870002200030000010900260600000008042006090000090005700058140003104000",
                                      values = "000402300034870602200030000010900260690000008042006090461090805729058140003104000",
                                      candidates = "816g5g001100004ha181000000008h000h00006g5g1g008ha84ha94k006g00482k00002c00002g2i0b2l2o25004k00002k41002g00250000002600240006000000001400000000144g4g00001200a02290"))
        "nakedTriple" -> TacticGuide(
                idea = Say("Trois cases d'une même zone n'ont que trois chiffres différents à elles trois : ces chiffres disparaissent des autres cases de la zone."),
                whenToLook = Say("Quand tu ne trouves plus de paires, dans une ligne, une colonne ou un bloc (une zone) qui a au moins quatre cases vides."),
                spotting = listOf(
                    Say("Dans une zone, garde les cases qui ont deux ou trois candidats."),
                    Say("Prends-en trois et liste leurs candidats ensemble, sans répétition."),
                    Say("Si la liste n'a que trois chiffres, efface-les des autres cases de la zone."),
                ),
                why = Say("Trois cases ne disposent que de trois chiffres, et aucune ne répète le chiffre d'une autre. Les trois chiffres sont donc tous utilisés dans ces trois cases."),
                trap = Say("Tu cherches trois cases identiques et tu n'en vois pas ? C'est normal. Le triplet le plus courant est 6 et 8, 8 et 9, 6 et 9 : aucune case n'a les trois chiffres."),
                example = CoachExample(givens = "801000000247000006030200000060007940000006800980002650300900120002480000000000000",
                                      values = "801604200247310506030200400165837942724596800983142657378965124012483700400721300",
                                      candidates = "008g00002g0000a4840000000000c000c0001g0090002gc000e1c10000000000000000000000000000000005050000000000000000000000000000000000001g000000000000908g008g9000000000504g"))
        "hiddenTriple" -> TacticGuide(
                idea = Say("Dans une zone, trois chiffres n'ont de place que dans trois cases : ces cases sont pour eux, et leurs autres candidats s'effacent."),
                whenToLook = Say("Quand une ligne, une colonne ou un bloc (une zone) a beaucoup de cases vides et beaucoup de candidats, là où un triplet nu serait difficile à voir."),
                spotting = listOf(
                    Say("Dans une zone, compte les places de chaque chiffre qui manque."),
                    Say("Garde les chiffres qui n'ont que deux ou trois places."),
                    Say("Cherche trois de ces chiffres dont toutes les places tiennent dans les trois mêmes cases."),
                    Say("Efface tous les autres candidats de ces trois cases."),
                ),
                why = Say("Chacun des trois chiffres doit aller dans une de ces trois cases, et une case n'en reçoit qu'un. Ils les remplissent donc toutes les trois."),
                trap = Say("Un des trois chiffres peut n'avoir que deux places. Ne demande pas que les trois soient possibles dans chaque case."),
                example = CoachExample(givens = "000700000200513000000420098700000263020000040946000000370068000000345001050001030",
                                      values = "004789000200513070007426098705094263023657049946032007371068000000345701450071030",
                                      candidates = "1h15000000000l0j0i00c0c00000001800180h05000000000l00000041004100000000004100000000004100000000004100004h4h000000008200008o0i0q50d0c2000000004200000042820000d00012"))
        "almostLockedPair" -> TacticGuide(
                idea = Say("Une ligne et un bloc se croisent. Une case à deux candidats d'un côté, une seule case pour ces deux chiffres de l'autre : le croisement prend exactement un des deux."),
                whenToLook = Say("Quand une case à deux candidats est sur une ligne ou une colonne, et que ces deux chiffres ont peu de places dans un bloc traversé par cette ligne. Pense-y après les paires et les triplets."),
                spotting = listOf(
                    Say("Prends une case à deux candidats, par exemple 2 et 7. Regarde sa ligne, puis un bloc que cette ligne traverse et où la case n'est pas."),
                    Say("Dans ce bloc, en dehors de la ligne, cherche les places du 2 et du 7."),
                    Say("Si ces deux chiffres n'y ont à eux deux qu'une seule case, le motif est là."),
                    Say("Efface le 2 et le 7 des autres cases de la ligne, en dehors du bloc."),
                    Say("Dans la case trouvée dans le bloc, garde seulement le 2 et le 7."),
                    Say("Essaie aussi avec une colonne, et dans l'autre sens : la case à deux candidats dans le bloc, la case unique sur la ligne."),
                ),
                why = Say("La case à deux candidats prend le 2 ou le 7 : il en reste au plus un pour le croisement. Dans le bloc, la case unique en prend au plus un : il en reste au moins un pour le croisement. Il en a donc exactement un, et tous les 2 et les 7 des deux zones ont leur place."),
                trap = Say("Les cases du croisement gardent leurs candidats. On n'efface que dans le reste de la zone de la case à deux candidats, et dans la case unique."),
                example = CoachExample(givens = "500009000170000003008050600900000000000502000040030000003900200410027900600000801",
                                      values = "530009028170200593298053610950000362360592080842030059783900245415827936629345871",
                                      candidates = "000018393100280000000018005058000000000000280000000028000021296149000000000021000000290028000000310011210000000000001111000000000000000000000000000000000000000000"))
        "almostLockedTriple" -> TacticGuide(
                idea = Say("La même idée que la paire presque verrouillée, avec trois chiffres : deux cases d'un côté, deux cases de l'autre, et le croisement prend exactement un des trois chiffres."),
                whenToLook = Say("Quand deux cases d'une ligne n'ont à elles deux que trois chiffres, et que ces chiffres ont peu de places dans un bloc traversé par la ligne."),
                spotting = listOf(
                    Say("Trouve sur une ligne deux cases qui n'ont à elles deux que trois chiffres, par exemple 1, 4 et 5."),
                    Say("Regarde un bloc traversé par cette ligne, qui ne contient aucune des deux cases."),
                    Say("Dans ce bloc, en dehors de la ligne, vérifie que le 1, le 4 et le 5 n'ont à eux trois que deux cases."),
                    Say("Efface ces trois chiffres des autres cases de la ligne, en dehors du bloc."),
                    Say("Dans les deux cases du bloc, garde seulement ces trois chiffres."),
                    Say("Essaie aussi avec une colonne, et en échangeant les rôles du bloc et de la ligne."),
                ),
                why = Say("Les deux cases de la ligne prennent deux des trois chiffres : il en reste au plus un pour le croisement. Dans le bloc, deux cases en prennent au plus deux : il en reste au moins un pour le croisement. Il en a donc exactement un, et toutes les places de ces chiffres sont connues."),
                trap = Say("Compte les chiffres, pas les candidats de chaque case : 1 et 4 dans l'une, 4 et 5 dans l'autre, cela fait bien trois chiffres. Avec un quatrième, le compte ne tombe plus juste."),
                example = CoachExample(givens = "030900000512000308000000501000000005000004060700500003047030000009250000060108000",
                                      values = "438915006512476398976000541600000005850004060700560083147639852389257614265148030",
                                      candidates = "00000000000022220000000000000000000000000044420600000000820d64c207ab2200000005248200a300a00082090000038b0000000000000000000000000000000000000000000000000000a000a0"))
        "xWing" -> TacticGuide(
                idea = Say("Sur deux lignes, un chiffre n'a de place que dans les deux mêmes colonnes : il disparaît du reste de ces deux colonnes. Cela marche aussi en échangeant lignes et colonnes."),
                whenToLook = Say("Quand les groupes de cases ne donnent plus rien. Passe les chiffres un par un, en commençant par ceux qui sont posés quatre à six fois."),
                spotting = listOf(
                    Say("Choisis un chiffre et cherche une ligne où il n'a que deux places."),
                    Say("Cherche une autre ligne où il n'a que deux places, dans les deux mêmes colonnes."),
                    Say("Efface ce chiffre des autres cases de ces deux colonnes."),
                    Say("Recommence en partant des colonnes et en effaçant sur les lignes."),
                ),
                why = Say("Chacune des deux lignes doit recevoir le chiffre, dans l'une de ces deux colonnes. Les deux lignes ne peuvent pas prendre la même colonne : chaque colonne reçoit donc le sien sur une de ces lignes, et ses autres cases ne peuvent pas l'avoir."),
                trap = Say("Il faut que le chiffre n'ait aucune autre place sur les deux lignes de départ. S'il a d'autres places dans les colonnes, c'est justement ce qu'on efface."),
                example = CoachExample(givens = "009008005007001000040000080000600042800020090306000000050003160002800500600400000",
                                      values = "269708015587001020143502080915607042874025090326004050458273169792816534631459278",
                                      candidates = "000000000c000c0000000000849c009c0014000000009000b0003000000000440044000000000005000014001500000081c000600021000000000000000000000000000000000000000000000000000000"))
        "skyscraper" -> TacticGuide(
                idea = Say("Deux lignes où un chiffre n'a que deux places, avec une place de chacune dans la même colonne : au moins une des deux autres places a le chiffre."),
                whenToLook = Say("Quand un X-Wing échoue parce que deux coins ne sont pas alignés. C'est l'un des motifs avancés les plus fréquents."),
                spotting = listOf(
                    Say("Choisis un chiffre et deux lignes où il n'a que deux places."),
                    Say("Vérifie qu'une place de chaque ligne est dans la même colonne : c'est la base."),
                    Say("Les deux autres places sont les toits."),
                    Say("Efface le chiffre des cases qui voient les deux toits. Essaie aussi en échangeant lignes et colonnes."),
                ),
                why = Say("Les deux places de la base sont dans la même colonne : une au plus a le chiffre. Une des deux lignes au moins a donc le chiffre sur son toit. Une case qui voit les deux toits ne peut pas l'avoir."),
                trap = Say("Les deux toits peuvent avoir le chiffre en même temps. N'en déduis pas que si l'un l'a, l'autre ne l'a pas."),
                example = CoachExample(givens = "069000050000070800000659300096005004080706030700480160007901003003020000040000570",
                                      values = "069000457501074896478659312096005784184796235705480169857941623613527948942060571",
                                      candidates = "060000430542000000000600060000000000000000000000000000060000030500000000000000000000000000000600000006000000000000000000000000000000000000000000000000440044000000"))
        "twoStringKite" -> TacticGuide(
                idea = Say("Une ligne et une colonne où un chiffre n'a que deux places, reliées par un même bloc : au moins un des deux bouts libres a le chiffre."),
                whenToLook = Say("Juste après les gratte-ciel, pour les chiffres qui ont souvent deux places seulement."),
                spotting = listOf(
                    Say("Choisis un chiffre, une ligne où il n'a que deux places et une colonne où il n'a que deux places."),
                    Say("Cherche une place de la ligne et une place de la colonne qui sont dans le même bloc, dans deux cases différentes."),
                    Say("Regarde les deux autres places : ce sont les bouts des cordes."),
                    Say("Efface le chiffre de la case située au croisement de ces deux bouts, celle qui les voit tous les deux."),
                ),
                why = Say("Les deux places du bloc ne peuvent pas avoir le chiffre toutes les deux. La ligne ou la colonne le met donc à son bout libre, au moins une des deux. La case qui voit les deux bouts ne peut pas l'avoir."),
                trap = Say("Si la ligne et la colonne partagent la même case dans le bloc, le raisonnement tombe : cette case suffirait aux deux."),
                example = CoachExample(givens = "004002000002700640380010000800300000510000096000068003000090324041003900000200100",
                                      values = "004082031102730648380014209800350402513427896420068003008090324241873965935246187",
                                      candidates = "308g009g00002g0000008g0000008g0000000000301g0000002g000030b00000810021000000000000000000000000a08100002g2h003030000h000h000000000000000000000000000000000000000000"))
        "crane" -> TacticGuide(
                idea = Say("Deux zones où un chiffre n'a que deux places, avec une place de l'une qui voit une place de l'autre : au moins une des deux places restantes a le chiffre."),
                whenToLook = Say("Quand il n'y a ni gratte-ciel ni cerf-volant. Souvent l'une des deux zones est un bloc."),
                spotting = listOf(
                    Say("Choisis un chiffre et cherche un bloc où il n'a que deux places."),
                    Say("Cherche une ligne ou une colonne où il n'a que deux places, dont l'une voit une des places du bloc."),
                    Say("Regarde les deux places qui restent, une par zone."),
                    Say("Efface le chiffre des cases qui voient ces deux places."),
                ),
                why = Say("Les deux places qui se voient ne peuvent pas avoir le chiffre toutes les deux. Une des deux zones au moins l'a donc à son autre place. Une case qui voit les deux places restantes ne peut pas l'avoir."),
                trap = Say("Chaque zone doit avoir exactement deux places pour ce chiffre. Avec trois places, on ne sait plus où il va quand une place tombe."),
                example = CoachExample(givens = "400009600020000050307040008004800090005900206000070000600005000070030002009000000",
                                      values = "458129600126387459397546128064850091005914206910670000600095010571438962009061000",
                                      candidates = "0000000000000024240000000000000000000000000000000000002200000000062400006044000000000024000000060000064g480o004806220000640028000000000000000000424c002200000k482k"))
        "emptyRectangle" -> TacticGuide(
                idea = Say("Dans un bloc, les places d'un chiffre forment une croix. Avec une ligne ou une colonne où il n'a que deux places, cela suffit à effacer une case."),
                whenToLook = Say("Quand un chiffre a trois places ou plus dans un bloc, mais bien rangées. Le nom vient des cases du bloc qui n'ont pas ce chiffre."),
                spotting = listOf(
                    Say("Choisis un chiffre et un bloc où toutes ses places sont sur une ligne et une colonne qui se croisent."),
                    Say("Cherche hors du bloc une ligne ou une colonne où il n'a que deux places, dont l'une est dans le prolongement d'un bras de la croix."),
                    Say("Suis l'autre bras depuis le bloc, et l'autre place depuis sa case : ils se croisent en une case."),
                    Say("Efface le chiffre de cette case."),
                ),
                why = Say("Dans le bloc, le chiffre est sur l'un des deux bras au moins. S'il est sur le bras aligné avec la case à nettoyer, elle le perd. Sinon il est sur l'autre bras : une des deux places de la ligne extérieure tombe, l'autre prend le chiffre, et la case à nettoyer la voit."),
                trap = Say("Une seule place du chiffre hors de la croix, dans le bloc, et tout tombe. Vérifie les neuf cases."),
                example = CoachExample(givens = "300000805060700000050000040700000590000003600096000004800906000003040020070008000",
                                      values = "320000875468750039057000046730000592080093617096075384842906750613547928070028460",
                                      candidates = "0000811811890000000000000000030300008100004444820300000000095050090000000i000o0a00000000000300000300000000000000000005000000050000000000000000008g008g050000000005"))
        "xyWing" -> TacticGuide(
                idea = Say("Une case à deux candidats, le pivot, voit deux autres cases à deux candidats, les ailes : quel que soit le chiffre du pivot, au moins une aile prend le même troisième chiffre."),
                whenToLook = Say("Quand la grille a beaucoup de cases à deux candidats. C'est souvent la première technique à trois cases que l'on repère."),
                spotting = listOf(
                    Say("Prends comme pivot une case à deux candidats, par exemple 3 et 8."),
                    Say("Cherche une case qu'elle voit avec 3 et un autre chiffre, par exemple 3 et 9."),
                    Say("Cherche une autre case qu'elle voit avec 8 et ce même chiffre : 8 et 9."),
                    Say("Efface le 9 des cases qui voient les deux ailes."),
                ),
                why = Say("Si le pivot vaut 3, la première aile perd le 3 et vaut 9. S'il vaut 8, la seconde aile perd le 8 et vaut 9. Au moins une aile vaut donc 9, et une case qui voit les deux ailes ne peut pas l'avoir."),
                trap = Say("Les ailes n'ont pas besoin de se voir, mais le pivot doit voir les deux. On efface le chiffre que le pivot n'a pas."),
                example = CoachExample(givens = "000703000400800005007000006006028700040000200000056030010007000020100080500090600",
                                      values = "251763090469812375007549126106028750045071260702056031913687542624135987578294613",
                                      candidates = "0000000000004800480000000000000000004444000000000000000084008c00000000884400008400000000c000c000880000480000000000000000000000000000000000000000000000000000000000"))
        "wWing" -> TacticGuide(
                idea = Say("Deux cases éloignées ont les deux mêmes candidats. Si un chiffre les relie, au moins une des deux prend l'autre chiffre."),
                whenToLook = Say("Quand tu vois deux cases identiques à deux candidats qui ne se voient pas : une paire nue ratée."),
                spotting = listOf(
                    Say("Repère deux cases avec les deux mêmes candidats, par exemple 7 et 8."),
                    Say("Cherche une ligne, une colonne ou un bloc où le 7 n'a que deux places."),
                    Say("Vérifie que l'une de ces places voit la première case et que l'autre voit la seconde."),
                    Say("Efface le 8 des cases qui voient les deux cases de départ. Essaie aussi en échangeant les deux chiffres."),
                ),
                why = Say("Le 7 va dans l'une des deux places de la zone. La case de départ que cette place voit perd le 7 et prend le 8. Au moins une des deux cases de départ vaut donc 8."),
                trap = Say("Le chiffre qui relie n'est pas celui que l'on efface. Si le 7 fait le lien, c'est le 8 qui disparaît."),
                example = CoachExample(givens = "300076000010000078200300001004000590000000030000405102060000000001000040050037209",
                                      values = "389176425516040378247358961124003590895001034673495182062014053031500040458637219",
                                      candidates = "000000000000000000000000820082000000000000000000000000000000605000000030000000221200300000000000000000000000a00000c00000600000a00000004282700030000000000000000000"))
        "chuteRemotePair" -> TacticGuide(
                idea = Say("Deux cases ont les deux mêmes candidats, dans deux blocs alignés. Trois cases du troisième bloc disent si l'une des deux prend forcément un chiffre donné."),
                whenToLook = Say("Quand deux cases jumelles à deux candidats sont dans la même bande (trois blocs alignés) sans se voir. C'est très rapide à vérifier."),
                spotting = listOf(
                    Say("Trouve deux cases avec les deux mêmes candidats, par exemple 4 et 9, dans deux blocs alignés et sur deux lignes différentes."),
                    Say("Va dans le troisième bloc de cette bande. Regarde ses trois cases sur la ligne qui reste, celle où il n'y a aucune des deux jumelles."),
                    Say("Si le 9 n'est ni posé ni possible dans ces trois cases, efface le 4 des cases qui voient les deux jumelles."),
                    Say("Si le 4 n'y est pas non plus, efface les deux chiffres partout ailleurs sur les deux lignes des jumelles, en dehors du troisième bloc."),
                    Say("Fais la même recherche avec des colonnes et trois blocs empilés."),
                ),
                why = Say("Dans le troisième bloc, le 9 est forcément sur la ligne de l'une des deux jumelles. Cette jumelle perd le 9 et vaut 4. Au moins une des deux vaut donc 4. Si le 4 est dans le même cas, les deux jumelles ont des chiffres différents, et les deux chiffres sont placés sur leurs deux lignes."),
                trap = Say("Le chiffre absent des trois cases n'est pas celui que l'on efface. Si le 9 manque, c'est le 4 qui disparaît. Et un 9 déjà posé dans ces trois cases compte comme présent."),
                example = CoachExample(givens = "010000380040080760000000010008020603034070900000400000763005000000001000500097000",
                                      values = "010050380340182760800030010178529643234678951000413000763045100400061000501097406",
                                      candidates = "9000b2a0001800008a00008g00000000008g008ibia000180i008q000000000000000000000000000000000000908g9g0000004222620000004200000082c200c2824600004ia6ei004200460000000600"))
        "erip" -> TacticGuide(
                idea = Say("Deux cases jumelles à deux candidats regardent un même bloc, l'une par une ligne, l'autre par une colonne. Si un de leurs chiffres n'a dans ce bloc que des places en croix, il relie les deux cases."),
                whenToLook = Say("Quand deux cases ont les deux mêmes candidats sans se voir, et qu'un bloc est traversé par la ligne de l'une et par la colonne de l'autre. ERIP veut dire paire au croisement d'un rectangle vide."),
                spotting = listOf(
                    Say("Trouve deux cases avec les deux mêmes candidats, par exemple 4 et 6."),
                    Say("Cherche un bloc traversé par la ligne de l'une et par la colonne de l'autre. Elles y dessinent une croix."),
                    Say("Regarde les quatre cases du bloc en dehors de la croix. Si le 4 n'y est ni posé ni possible, efface le 6 des cases qui voient les deux jumelles."),
                    Say("Si le 6 n'y est pas non plus, efface les deux chiffres du reste de la ligne et de la colonne, en dehors du bloc, et de la case où elles se croisent. Efface-les aussi des cases qui voient les deux jumelles."),
                ),
                why = Say("Dans le bloc, le 4 est sur la ligne d'une jumelle ou sur la colonne de l'autre. La jumelle qu'il voit perd le 4 et vaut 6 : au moins une des deux vaut 6. Si les deux chiffres sont en croix, les jumelles ne peuvent pas être égales : ce chiffre n'aurait plus de place dans le bloc."),
                trap = Say("Vérifie bien les quatre cases en dehors de la croix. Un seul 4 possible dans l'une d'elles, et la conclusion tombe."),
                example = CoachExample(givens = "109000006064530010080600400000080005000450060000002300007203000000100900040006070",
                                      values = "109724006064538019080619400406380095000450060800962340007243600608175904040896070",
                                      candidates = "000k000000004g4k0022000000000022000026000m000000000i2600220000002123000084a207000021430043002h0h0000000000218g8100000000004g410006000000000006000i00070000000h0006"))
        "xyzWing" -> TacticGuide(
                idea = Say("Un pivot à trois candidats voit deux ailes à deux candidats, faites de ses chiffres : au moins une des trois cases prend le chiffre qu'elles ont toutes."),
                whenToLook = Say("Quand un XY-Wing échoue parce que la case du milieu a un troisième candidat."),
                spotting = listOf(
                    Say("Prends une case à trois candidats, par exemple 2, 3 et 9 : c'est le pivot."),
                    Say("Cherche deux cases à deux candidats qu'elle voit, par exemple 2 et 9, puis 2 et 3."),
                    Say("Note le chiffre présent dans les trois cases : ici le 2."),
                    Say("Efface-le des cases qui voient les trois à la fois."),
                ),
                why = Say("Le pivot vaut 9, 3 ou 2. S'il vaut 9 ou 3, l'aile qui a ce chiffre le perd et vaut 2 ; sinon il vaut 2 lui-même. Au moins une des trois cases vaut donc 2."),
                trap = Say("La case à nettoyer doit voir aussi le pivot, pas seulement les ailes. En pratique, elle est dans le bloc du pivot."),
                example = CoachExample(givens = "100780000004069005009005070002004061000000000980100500030600900600340700000092003",
                                      values = "105783400074269105009415070752934861416508000983106500231657900698341752547892613",
                                      candidates = "0012000000000082904400000000000044004412000000000600500000000000000000000000000022000686a0000000002200000a28000000000000004848000000000000000000000000000000000000"))
        "xyzRing" -> TacticGuide(
                idea = Say("Une aile XY ou XYZ dont le chiffre commun ne peut servir qu'une fois, car une zone en a besoin ailleurs. Les trois cases contiennent alors leurs trois chiffres, une fois chacun."),
                whenToLook = Say("Quand tu as trouvé une aile XY ou XYZ. Avant de passer à la suite, cherche si elle se referme : elle retire alors bien plus de candidats."),
                spotting = listOf(
                    Say("Prends une aile : trois cases, trois chiffres. Un pivot voit les deux autres cases, qui ne se voient pas."),
                    Say("Cherche le chiffre z présent dans les deux ailes. Chacun des deux autres chiffres doit tenir dans une seule zone."),
                    Say("Trouve une ligne, une colonne ou un bloc où chaque place de z est vue par une des deux ailes. C'est l'appui."),
                    Say("Chaque chiffre sert alors exactement une fois : retire-le des cases qui voient toutes ses places dans l'aile."),
                    Say("Pour z, essaie ses places dans l'aile une par une. Retire z des cases que l'aile ou l'appui voit à chaque essai."),
                ),
                why = Say("Si z était dans les deux ailes, la zone d'appui n'aurait plus aucune place pour lui. Il ne sert donc qu'une fois. Trois cases à remplir, trois chiffres qui servent une fois au plus : ils servent tous."),
                trap = Say("Toutes les places de z dans la zone d'appui doivent être vues. S'il en reste une seule, l'anneau ne se ferme pas et tu n'as qu'une aile."),
                example = CoachExample(givens = "000004000090000050810009000000400700000205109063000008040003000907006000000800035",
                                      values = "375004000496002051812059070159468723784235169263001548548023607937506000621807035",
                                      candidates = "000000114100c2c0120000002460004400000000001400000c0018000000000000000000000000000000000000000000a0a0000000000000008100000081000000000009004a410a000000008800880000"))
        "swordfish" -> TacticGuide(
                idea = Say("Sur trois lignes, un chiffre n'a de place que dans trois colonnes : il disparaît du reste de ces trois colonnes. Cela marche aussi en échangeant lignes et colonnes."),
                whenToLook = Say("Quand un X-Wing échoue de peu, pour un chiffre dont les places tombent souvent dans les mêmes colonnes."),
                spotting = listOf(
                    Say("Choisis un chiffre et garde les lignes où il a deux ou trois places."),
                    Say("Prends-en trois et note toutes les colonnes qu'elles utilisent."),
                    Say("S'il n'y a que trois colonnes en tout, efface le chiffre des autres cases de ces colonnes."),
                    Say("Refais la recherche en partant des colonnes."),
                ),
                why = Say("Il faut placer ce chiffre une fois sur chacune des trois lignes, donc trois fois. Une colonne n'en accepte qu'un, et il n'y a que trois colonnes : chacune reçoit le sien sur une de ces lignes, et ses autres cases ne peuvent pas l'avoir."),
                trap = Say("Le motif n'a pas besoin de ses neuf cases. Avec deux places par ligne, il n'en a que six : ne l'écarte pas parce qu'il a des trous."),
                example = CoachExample(givens = "000300680040860029000000000020000490600000001700020000000700000875900030001080540",
                                      values = "000300680040860029086090010020100496600000271714629853432700968875946132961283547",
                                      candidates = "0j8ga000212a00000o0h002400000h2400000600000o002224000o0k0044002k60000000008gc40o0k48000000000000000000000000000000000h0h000000000000000000000000000000000000000000"))
        "nakedQuad" -> TacticGuide(
                idea = Say("Quatre cases d'une même zone n'ont que quatre chiffres différents à elles quatre : ces chiffres disparaissent des autres cases de la zone."),
                whenToLook = Say("Rarement, et seulement dans une ligne, une colonne ou un bloc (une zone) qui a au moins cinq cases vides. Cherche d'abord les paires et les triplets."),
                spotting = listOf(
                    Say("Dans une zone, écarte les cases qui ont plus de quatre candidats."),
                    Say("Pars d'une case à trois ou quatre candidats et ajoute les cases qui n'apportent presque aucun chiffre nouveau."),
                    Say("Quand tu as quatre cases pour quatre chiffres en tout, efface ces chiffres du reste de la zone."),
                ),
                why = Say("Quatre cases ne disposent que de quatre chiffres, et ne peuvent pas en répéter un. Elles les utilisent donc tous, et le reste de la zone ne peut pas les avoir."),
                trap = Say("Compte aussi les cases restantes. Avec huit cases vides, quatre cases nues laissent quatre chiffres dans les quatre autres : ce quadruplet caché est parfois plus facile à voir."),
                example = CoachExample(givens = "000200100000740530000010000000006300006050000050800009701003200690000000038600004",
                                      values = "003260100000740530000310000000006305306950001050830609741503200690000003038600004",
                                      candidates = "8o600000008g0088608313820000c0000052co122q0000cgc8d832c823a8092200006a0000620000002a486a0003002800002b00220000000000c00000d05000000i09622b600h000i000000a223a00h00"))
        "simpleColoring" -> TacticGuide(
                idea = Say("Pour un seul chiffre, colorie en deux couleurs les places qui vont par deux : une couleur est toute juste, l'autre toute fausse."),
                whenToLook = Say("Quand un chiffre a souvent deux places seulement dans une ligne, une colonne ou un bloc (une zone)."),
                spotting = listOf(
                    Say("Choisis un chiffre et une zone où il n'a que deux places. Colorie l'une en vert, l'autre en bleu."),
                    Say("Depuis une place coloriée, cherche une autre zone où elle fait partie de deux places seulement, et donne l'autre couleur à sa voisine."),
                    Say("Continue tant que tu peux."),
                    Say("Efface une place non coloriée qui voit du vert et du bleu. Si deux places de même couleur se voient, efface toute cette couleur."),
                ),
                why = Say("Quand un chiffre n'a que deux places dans une zone, exactement une des deux est juste : les couleurs alternent donc entre juste et faux. Une place qui voit les deux couleurs voit forcément une place juste. Deux places justes ne peuvent pas se voir, donc une couleur qui le fait est fausse."),
                trap = Say("Ne relie jamais deux places d'une zone qui en a trois. Le coloriage n'est sûr que si les deux places sont les seules."),
                example = CoachExample(givens = "100600070080040200704050000050080407306009000040500000500200301009000700000003802",
                                      values = "100608074680040200704050000952080407306409000840500000508204391239815746400003852",
                                      candidates = "00820k0086008g000000000ka5002100058k0082008500039155440000000500110015000021000022000h434g000021000633911784003000003000000000000000000000000000001121a09000000000"))
        "remotePair" -> TacticGuide(
                idea = Say("Une suite de quatre cases ou plus avec les deux mêmes candidats, chacune voyant la suivante : les deux bouts ont des chiffres différents."),
                whenToLook = Say("Quand les deux mêmes candidats reviennent dans au moins quatre cases de la grille."),
                spotting = listOf(
                    Say("Repère toutes les cases qui ont exactement ces deux candidats."),
                    Say("Relie-les en suite : chaque case doit voir la suivante."),
                    Say("Prends deux cases de la suite séparées par un nombre impair de pas, trois au moins."),
                    Say("Efface les deux chiffres des cases qui voient ces deux bouts."),
                ),
                why = Say("Deux cases voisines dans la suite se voient et n'ont que ces deux chiffres : elles alternent. Après un nombre impair de pas, les deux bouts sont différents, donc à eux deux ils ont les deux chiffres."),
                trap = Say("Compte les pas, pas les cases. Avec un nombre pair de pas, les deux bouts sont égaux et on ne peut rien effacer ainsi."),
                example = CoachExample(givens = "060000000000000280005602009000010720500000000000938000900146000320500000800000100",
                                      values = "263890000000350286085672309600415720500267900002938000957146832321589000846723195",
                                      candidates = "0000000000090o2p2929a1880000090000000900000000000009000084c000000000004400054800000000094d2921000000001o1p09000000000000000000000000000000183828000000000000000000"))
        "uniqueRectangle1" -> TacticGuide(
                idea = Say("Quatre cases en rectangle, dont trois n'ont que les deux mêmes candidats : la quatrième ne peut avoir aucun de ces deux chiffres."),
                whenToLook = Say("Quand tu vois trois cases avec la même paire de candidats aux coins d'un rectangle. À n'utiliser que si la grille a une seule solution."),
                spotting = listOf(
                    Say("Cherche deux cases identiques à deux candidats sur une même ligne ou une même colonne."),
                    Say("Cherche une troisième case identique qui forme un angle droit avec elles."),
                    Say("Regarde le quatrième coin. Le rectangle doit tenir dans deux blocs exactement."),
                    Say("Si ce coin a aussi ces deux chiffres et d'autres candidats, efface-y les deux chiffres."),
                ),
                why = Say("Si le quatrième coin prenait l'un des deux chiffres, le rectangle n'aurait que ces deux chiffres, en diagonale. On pourrait les échanger sans rien changer aux lignes, aux colonnes et aux blocs : la grille aurait deux solutions."),
                trap = Say("Compte les blocs. Un rectangle posé sur quatre blocs ne prouve rien, car l'échange changerait le contenu des blocs."),
                example = CoachExample(givens = "801002000000000047040306000000007010103050000590003008006000000000000865000028000",
                                      values = "871942356630581047045376080468297513123854679597163428086015000010039865050628000",
                                      candidates = "00000000000000000000008200000082000082000000000083000300000000000000000000000000000000000000000000000000000084000028000022840a22000a280000000000a40088000000218409"))
        "uniqueRectangle2" -> TacticGuide(
                idea = Say("Deux coins voisins d'un rectangle ont le même candidat en plus : au moins un des deux le prend, et il disparaît des cases qui les voient."),
                whenToLook = Say("Quand deux coins d'un côté ont la même paire, et que les deux coins d'en face ont cette paire plus un chiffre, le même. Seulement si la grille a une seule solution."),
                spotting = listOf(
                    Say("Repère deux cases à deux candidats identiques sur une ligne ou une colonne, par exemple 2 et 8."),
                    Say("En face, cherche deux cases avec 2, 8 et un même chiffre en plus, par exemple 7."),
                    Say("Vérifie que les quatre cases tiennent dans deux blocs."),
                    Say("Efface le 7 des cases qui voient ces deux derniers coins."),
                ),
                why = Say("Si aucun des deux coins n'avait le 7, le rectangle n'aurait que 2 et 8, et on pourrait les échanger : deux solutions. L'un des deux coins vaut donc 7, et comme ils se voient, un seul."),
                trap = Say("On n'efface rien dans le rectangle. Le chiffre en plus disparaît autour, dans les zones que les deux coins partagent."),
                example = CoachExample(givens = "800200609070900080109005000030000040080107000050060003004810007760000100000020460",
                                      values = "840270609070940080129685004030590040480137900950460003094816007760354190010729460",
                                      candidates = "00000k000005000h001k001k0000050i000j000000000000242400120021000042620011000012000000000i1i0000210000426223000i00000000000m06000000420000000000420k004k00000000004g"))
        "uniqueRectangle4" -> TacticGuide(
                idea = Say("Deux coins voisins d'un rectangle sont les seules places d'un des deux chiffres : l'autre chiffre disparaît de ces deux coins."),
                whenToLook = Say("Quand deux coins ont des candidats en plus et que les types 1 et 2 ne donnent rien. Seulement si la grille a une seule solution."),
                spotting = listOf(
                    Say("Repère un rectangle sur deux blocs, par exemple avec 2 et 7, dont deux coins voisins n'ont que 2 et 7."),
                    Say("Regarde les deux autres coins et la ligne, la colonne ou le bloc qui les contient tous les deux."),
                    Say("Si le 7 n'a pas d'autre place dans cette zone, efface le 2 de ces deux coins."),
                ),
                why = Say("Dans cette zone, exactement un des deux coins vaut 7. Si l'autre valait 2, le rectangle n'aurait que 2 et 7 et la grille aurait deux solutions : aucun des deux ne vaut donc 2."),
                trap = Say("On garde le chiffre qui n'a que ces deux places et on efface l'autre. L'inverse est une faute."),
                example = CoachExample(givens = "004080306000000000507300900000107684000040001900000000050760000000005000010000409",
                                      values = "004580376003076005567320908005197684678243591941658030050760000000015060716832459",
                                      candidates = "03820000008100000041c000880000030b000000000000090009000606000000000000000000000000000000000000000000002200224c00820000884303064c4482880000620026000000000000000000"))
        "uniqueRectangle5" -> TacticGuide(
                idea = Say("Deux coins en diagonale, ou trois coins, ont le même candidat en plus : au moins un d'eux le prend."),
                whenToLook = Say("Quand un rectangle ressemble au type 2, mais que les coins avec le chiffre en plus ne sont pas côte à côte. Seulement si la grille a une seule solution."),
                spotting = listOf(
                    Say("Repère un rectangle sur deux blocs dont les quatre coins ont les deux mêmes chiffres."),
                    Say("Vérifie qu'il n'y a qu'un seul chiffre en plus dans tout le rectangle, sur deux coins en diagonale ou sur trois coins."),
                    Say("Cherche les cases qui voient tous ces coins."),
                    Say("Efface-y le chiffre en plus."),
                ),
                why = Say("Si aucun de ces coins n'avait le chiffre en plus, le rectangle n'aurait que deux chiffres et la grille aurait deux solutions. Au moins un coin l'a donc, et une case qui les voit tous ne peut pas l'avoir."),
                trap = Say("Deux coins en diagonale peuvent avoir tous les deux le chiffre en plus. Ne place rien, efface seulement."),
                example = CoachExample(givens = "000049003080000010109008260020000801806000020500000000071600090000032006000000700",
                                      values = "060149583080000010109008260020000801806000025500000600071600090008732106600000700",
                                      candidates = "2200220000000000000c000s0m323k8800a8000s000k2g00000028ac002c8s9g1s002c00008d008ca1258c0000008d2c42420d0024880e0000004g0o0c0042888o00000000000o00000s0uc8c109000s42"))
        "uniqueRectangle6" -> TacticGuide(
                idea = Say("Un des deux chiffres du rectangle est forcé sur une diagonale : il disparaît de l'autre, celle des coins qui ont des candidats en plus."),
                whenToLook = Say("Quand les candidats en plus sont sur deux coins en diagonale. Seulement si la grille a une seule solution."),
                spotting = listOf(
                    Say("Repère un rectangle sur deux blocs, par exemple avec 8 et 9, où deux coins en diagonale n'ont que 8 et 9."),
                    Say("Regarde les deux lignes du rectangle, puis ses deux colonnes."),
                    Say("Si le 8 n'a pas d'autre place que le rectangle sur les deux lignes, ou sur les deux colonnes, efface-le des deux coins qui ont des candidats en plus."),
                ),
                why = Say("Le 8 est alors une fois sur chaque ligne du rectangle et une fois au plus par colonne : il occupe une diagonale entière. S'il était sur les coins aux candidats en plus, les deux autres coins vaudraient 9 et la grille aurait deux solutions. Il est donc sur l'autre diagonale."),
                trap = Say("Une seule ligne ne suffit pas. Il faut les deux lignes, ou les deux colonnes, sans autre place pour ce chiffre."),
                example = CoachExample(givens = "004000000005064000903000100400026000310700000670008000800007920000030065000000704",
                                      values = "024803000085064230963572148450026300310705000670308000841657923297431865536289714",
                                      candidates = "2100000081001gagb02100008100000000a00000000000000000000000c081000000e0a10000c200880018c0920000820089000o8g83000000000000000000000000000000000000000000000000000000"))
        "uniqueRectangle3" -> TacticGuide(
                idea = Say("Deux coins voisins d'un rectangle ont des candidats en plus : ensemble ils comptent comme une seule case, qui complète une paire ou un triplet avec leurs voisines."),
                whenToLook = Say("Quand un rectangle de type 2 échoue parce que les candidats en plus sont différents. Seulement si la grille a une seule solution."),
                spotting = listOf(
                    Say("Repère un rectangle sur deux blocs dont deux coins voisins n'ont que deux candidats, les mêmes."),
                    Say("Liste les candidats en plus des deux autres coins, par exemple 4 et 6."),
                    Say("Dans une ligne, une colonne ou un bloc qui contient ces deux coins, cherche des cases qui n'ont que ces chiffres, par exemple une case 4 et 6."),
                    Say("S'il y a une case de moins que de chiffres, efface ces chiffres du reste de cette zone."),
                ),
                why = Say("Au moins un des deux coins prend un de ses candidats en plus, sinon la grille aurait deux solutions. Ce coin et les cases trouvées font autant de cases que de chiffres : ces chiffres sont tous pris là, et aucune autre case de la zone ne peut les avoir."),
                trap = Say("Les deux coins comptent pour une seule case, pas pour deux. Et on n'efface pas les chiffres dans ces deux coins."),
                example = CoachExample(givens = "034750000010000060000020000008070020020000900000480070001037800800000006200800405",
                                      values = "034750280012048060080020000008070020020000908000482070001537892800204706270800405",
                                      candidates = "900000000091000081ag00008400000k00a4bg00301100950l0oad15180094008k1l000d3c003g15110k000o00058g9g0000001g0005181800000000000000008g8k008100000500000084009111000500"))
        "hiddenRectangle" -> TacticGuide(
                idea = Say("Un seul coin n'a que deux candidats, mais un chiffre est bloqué sur les deux côtés d'en face : l'autre chiffre disparaît du coin opposé."),
                whenToLook = Say("Quand un rectangle a trop de candidats en plus pour les autres types. Seulement si la grille a une seule solution."),
                spotting = listOf(
                    Say("Repère un rectangle sur deux blocs dont les quatre coins ont les deux mêmes chiffres, par exemple 4 et 6, et un coin qui n'a que ces deux-là."),
                    Say("Va au coin opposé en diagonale. Regarde sa ligne et sa colonne."),
                    Say("Si le 6 n'a pas d'autre place que le rectangle sur cette ligne et sur cette colonne, efface le 4 de ce coin opposé."),
                ),
                why = Say("Si le coin opposé valait 4, le 6 de sa ligne et celui de sa colonne iraient dans les deux coins voisins. Le coin de départ, qui voit ces deux 6, vaudrait 4. Le rectangle n'aurait que 4 et 6, et la grille deux solutions."),
                trap = Say("Il faut vérifier la ligne et la colonne du coin opposé, pas celles du coin à deux candidats."),
                example = CoachExample(givens = "080002067570306090000000008001073000000900000002000400000000950190200000008105000",
                                      values = "389412567574386192216759348001573000800924015052861400020608951195207000008195000",
                                      candidates = "000000000000000000000000000000000000000000000000000000981800000000424290001424000000300000a00000000000002484280024000c00000000000000000c0050441c181c0000000022220c"))
        "avoidableRectangle" -> TacticGuide(
                idea = Say("Trois coins d'un rectangle sont remplis par toi avec deux chiffres : le quatrième ne peut pas fermer le motif."),
                whenToLook = Say("En cours de résolution, en regardant les chiffres que tu as posés, jamais ceux du départ. Seulement si la grille a une seule solution."),
                spotting = listOf(
                    Say("Cherche deux coins en diagonale remplis avec le même chiffre, par exemple 7, et un troisième coin rempli avec 8."),
                    Say("Vérifie qu'aucun de ces trois chiffres n'était donné au départ, et que le rectangle tient dans deux blocs."),
                    Say("Regarde le quatrième coin, en face du 8."),
                    Say("Efface-y le 8."),
                ),
                why = Say("Avec le 8 au quatrième coin, le rectangle n'aurait que 7 et 8, sans aucun chiffre de départ. On pourrait les échanger partout et respecter quand même la grille donnée : elle aurait deux solutions."),
                trap = Say("Un seul chiffre de départ parmi les quatre coins et la règle ne vaut plus : ce chiffre empêche l'échange."),
                example = CoachExample(givens = "010003000800700060000528400000000097703000604950000000005934000060007003000200050",
                                      values = "510643900800719065090528401001380597703195604950470000075934806069857043000261759",
                                      candidates = "000022000000006242000e0a000000060000140030000000002400180a000000120000000042000000000042000000520000120505420300000000000003000300000000000300000c4c48000000000000"))
        "bugPlusOne" -> TacticGuide(
                idea = Say("Toutes les cases vides ont deux candidats, sauf une qui en a trois : cette case prend le chiffre présent une fois de trop."),
                whenToLook = Say("Tout à la fin d'une grille, quand il ne reste presque que des cases à deux candidats. Seulement si la grille a une seule solution."),
                spotting = listOf(
                    Say("Vérifie que toutes les cases vides ont exactement deux candidats, sauf une qui en a trois."),
                    Say("Pour chacun de ses trois chiffres, compte ses places dans sa ligne, sa colonne et son bloc."),
                    Say("Le bon est celui qui a trois places dans chacune des trois. Les deux autres en ont deux."),
                    Say("Pose-le dans cette case."),
                ),
                why = Say("Sans ce chiffre dans la case, chaque case vide aurait deux candidats et chaque chiffre deux places dans chaque zone où il manque. Une grille dans cet état a zéro solution, ou au moins deux, jamais une seule. La case prend donc ce chiffre."),
                trap = Say("Une deuxième case à trois candidats suffit pour que la règle ne s'applique plus. Compte-les toutes, et vérifie que tes candidats sont à jour."),
                example = CoachExample(givens = "009850070000420030050000001510003049064000000000070000030000000040206008100008000",
                                      values = "329851674671429835458367921517683249964512080283974006830105000745206008190708000",
                                      candidates = "0000000000000000000000000000000000000000000000000000000000000000000000000000000000002400240000000000000h0h00000012008800289022000000008400058100000012000c000s1g06"))
        "extendedRectangle" -> TacticGuide(
                idea = Say("Six cases, sur deux rangées et trois blocs, ne peuvent pas contenir seulement trois chiffres : un candidat en plus est forcément juste."),
                whenToLook = Say("Quand trois chiffres reviennent ensemble dans deux lignes voisines d'une même rangée de blocs, ou dans deux colonnes voisines. Seulement si la grille a une seule solution."),
                spotting = listOf(
                    Say("Choisis deux lignes d'une même rangée de trois blocs, et une colonne dans chacun de ces blocs. Tu as six cases. Fais aussi l'essai avec deux colonnes et trois lignes."),
                    Say("Vérifie qu'elles sont vides et n'ont que trois chiffres, à part quelques candidats en plus."),
                    Say("Si une seule case a des candidats en plus, efface-y les trois chiffres."),
                    Say("Si plusieurs cases ont le même chiffre en plus et rien d'autre, efface-le des cases qui les voient toutes."),
                ),
                why = Say("Avec trois chiffres seulement, chaque ligne aurait les trois, dans un certain ordre. On pourrait échanger les deux lignes dans ces six cases sans changer les colonnes ni les blocs : la grille aurait deux solutions. Au moins un candidat en plus est donc juste."),
                trap = Say("Il n'est pas question ici de deux chiffres ni de quatre coins. Les deux rangées doivent traverser les trois mêmes blocs."),
                example = CoachExample(givens = "580000100700000008090000430009830002056002000800409001100098000960000000000075040",
                                      values = "580000106700060008690080430419836002356712984800459361100698003960000810238175649",
                                      candidates = "000006820a2c00a200000a0f8m00050i8g000000030i002100002g0000000000002g2g0000000000000000000000222200000000000000282o0000002i220000002g060a0c00002g000000000000000000"))
        "incompleteRectangle" -> TacticGuide(
                idea = Say("Quatre cases en rectangle sur deux blocs, deux chiffres, et un candidat déjà effacé quelque part : le rectangle interdit marche quand même."),
                whenToLook = Say("Quand tu as presque un rectangle unique, mais qu'un des deux chiffres manque dans un ou deux coins. À n'utiliser que si la grille a une seule solution."),
                spotting = listOf(
                    Say("Cherche quatre cases vides aux coins d'un rectangle qui tient dans deux blocs exactement."),
                    Say("Choisis deux chiffres, par exemple 4 et 7. Chaque coin doit encore avoir le 4 ou le 7."),
                    Say("Vérifie que le rectangle peut encore se remplir avec 4 et 7 seulement : le 4 sur une diagonale, le 7 sur l'autre."),
                    Say("Applique alors les règles des rectangles uniques. Par exemple, si un seul coin a d'autres candidats, efface-y le 4 et le 7."),
                ),
                why = Say("Si les quatre coins ne recevaient que 4 et 7, on pourrait les échanger sans changer les chiffres d'une ligne, d'une colonne ou d'un bloc. La grille aurait deux solutions. L'échange doit respecter les règles du sudoku, pas les candidats que tu as effacés."),
                trap = Say("Un coin qui n'a plus ni le 4 ni le 7 casse le motif : il ne prouve plus rien."),
                example = CoachExample(givens = "000000901800070000000000000430500000000080570010000600000309000500000020000100000",
                                      values = "000030901801970430309010000438567219900481573715293600100309000593740120000100390",
                                      candidates = "123q3a50000q005g00001i0000000i00001i001q0050000q605g7i000000000000000000001212000000000000000000000000004848007a3a000i00605o7o000000000050000050127a3a000i5000006o"))
        "avoidableRectangle2" -> TacticGuide(
                idea = Say("Un ou deux coins d'un rectangle sont remplis par toi. Les coins vides ont tous le même candidat en plus : au moins un d'eux le prend."),
                whenToLook = Say("En cours de résolution, avec des chiffres que tu as posés, jamais ceux du départ. Seulement si la grille a une seule solution."),
                spotting = listOf(
                    Say("Cherche deux cases que tu as remplies, par exemple un 3 et un 7 sur la même ligne, dans deux colonnes."),
                    Say("Trouve une autre ligne où ces deux colonnes ont des cases vides, avec le 7 possible sous le 3 et le 3 possible sous le 7. Le rectangle doit tenir dans deux blocs."),
                    Say("Vérifie que chacune des deux cases vides a un seul candidat en plus, le même, par exemple 9."),
                    Say("Efface le 9 des cases qui voient ces deux cases à la fois."),
                ),
                why = Say("Sans le 9, les quatre coins n'auraient que 3 et 7, tous posés par toi. On pourrait les échanger en gardant la grille de départ : elle aurait deux solutions. Au moins une des deux cases vaut donc 9."),
                trap = Say("Vérifie que les coins remplis ne sont pas des chiffres de départ. Un seul chiffre de départ empêche l'échange."),
                example = CoachExample(givens = "000000031096000702500000000000000800709400000000032900000008005032050010001009087",
                                      values = "000000531096000742500000698000000800709400103000032900900128365832050419651349287",
                                      candidates = "0a6a68b2b0380000000500004g410l000000002b2c22212d0000000f1b0sbgb13h002i1800520000501g000i0009594o7g0000002g18002828000000000000000000300030000000000000000000000000"))
        "avoidableRectangle3" -> TacticGuide(
                idea = Say("Deux coins d'un rectangle sont remplis par toi. Les candidats en plus des deux coins vides forment un ensemble avec d'autres cases de la même zone."),
                whenToLook = Say("Quand un rectangle évitable a plusieurs chiffres en plus au lieu d'un seul. Seulement si la grille a une seule solution."),
                spotting = listOf(
                    Say("Trouve un rectangle sur deux blocs avec deux coins voisins remplis par toi, par exemple 3 et 7, et deux coins vides qui attendent 7 et 3."),
                    Say("Note les candidats en plus des deux coins vides, par exemple 5 et 9."),
                    Say("Dans la ligne, la colonne ou le bloc des deux coins vides, cherche une case qui n'a que 5 et 9. Deux cases qui n'ont que 5, 9 et un troisième chiffre conviennent aussi."),
                    Say("Efface ces chiffres des autres cases de cette zone."),
                ),
                why = Say("Au moins un des deux coins vides prend le 5 ou le 9, sinon on pourrait échanger le 3 et le 7. Avec la case 5-9, cela fait deux cases pour deux chiffres : ils sont tous les deux pris là."),
                trap = Say("N'efface rien dans les deux coins vides : on ne sait pas lequel prend le 5 ou le 9."),
                example = CoachExample(givens = "000000930002700005700000800000003000040090006008001374005087190000900000060000000",
                                      values = "000020937002700465700000821000473089347090016008061374405687190070900650060000740",
                                      candidates = "1h4h194h005o00000081c5000005c0000000008k9c0k0s9o0000001j0j110000000i00000000004i004g0i00008i8i000i0000000000000600000000000006430005000d0a000046c300850l0l0i000046"))
        "extendedRectangle4" -> TacticGuide(
                idea = Say("Six cases sur deux rangées, trois chiffres. Deux cases ont des candidats en plus, et un des trois chiffres n'a que ces deux places dans leur zone : elles perdent les deux autres."),
                whenToLook = Say("Quand deux cases seulement cassent un rectangle étendu et qu'elles se voient. Seulement si la grille a une seule solution."),
                spotting = listOf(
                    Say("Repère deux lignes d'une même rangée de trois blocs, et une colonne dans chaque bloc : six cases vides. Fais aussi l'essai avec deux colonnes et trois lignes."),
                    Say("Vérifie que quatre cases n'ont que trois chiffres, par exemple 1, 3 et 4, et que les deux autres ont des candidats en plus."),
                    Say("Dans une zone commune à ces deux cases, cherche un des trois chiffres, par exemple le 1, qui n'a pas d'autre place."),
                    Say("Efface le 3 et le 4 de ces deux cases."),
                ),
                why = Say("Une des deux cases vaut 1. Si l'autre prenait 3 ou 4, les six cases n'auraient que 1, 3 et 4. On pourrait échanger les deux rangées de trois cases, et la grille aurait deux solutions."),
                trap = Say("Garde les candidats en plus et le 1 : seuls les deux autres chiffres du motif s'effacent."),
                example = CoachExample(givens = "000070140300800000050000009620300000000040700000000000000200095701000000000000000",
                                      values = "000070140374891500150000079627309401000140700410700900840217095701000204000000017",
                                      candidates = "82d0d21g001m00004400000000000000121200005218161e440000000000004g00004g008gc4ck00005i005m5600004k005i5i005m560000140000001400000094009g5k5k0044000i940i98545c540000"))
        "extendedRectangle3" -> TacticGuide(
                idea = Say("Six cases sur deux rangées, trois chiffres. Les candidats en plus forment un ensemble avec d'autres cases de la même zone."),
                whenToLook = Say("Quand les cases qui cassent un rectangle étendu sont dans une même zone, avec au moins deux chiffres en plus. Seulement si la grille a une seule solution."),
                spotting = listOf(
                    Say("Repère six cases vides sur deux lignes et trois blocs, ou sur deux colonnes et trois blocs, avec trois chiffres et quelques candidats en plus."),
                    Say("Vérifie que toutes les cases avec des candidats en plus sont dans une même ligne, colonne ou bloc."),
                    Say("Note ces chiffres en plus, par exemple 5 et 8, puis cherche dans cette zone une case qui n'a que 5 et 8. Deux cases et trois chiffres conviennent aussi."),
                    Say("Efface ces chiffres des autres cases de la zone."),
                ),
                why = Say("Au moins une case du motif prend le 5 ou le 8, sinon on pourrait échanger les deux rangées et la grille aurait deux solutions. Avec la case 5-8, cela fait deux cases pour deux chiffres : ils sont tous les deux pris là."),
                trap = Say("N'efface pas ces chiffres dans les cases qui ont les candidats en plus : l'une d'elles en a besoin."),
                example = CoachExample(givens = "030040060840000095000205000004308500300000009008901400000703000780000023060050040",
                                      values = "530049060840607095000205004004308500300504009058901430420703050785406023063052040",
                                      candidates = "00002341000063006300000300050007000091a1b100450065610093a10000320000213300213100320073610012000000320000003200008100c100d10051000000008100810000810000410000e10061"))
        "largeRectangle" -> TacticGuide(
                idea = Say("Un rectangle étendu plus long : huit cases avec quatre chiffres, ou dix cases avec cinq chiffres. Un candidat en plus est forcément juste."),
                whenToLook = Say("Quand deux lignes ou deux colonnes voisines ont encore beaucoup de cases vides avec les mêmes chiffres. Seulement si la grille a une seule solution."),
                spotting = listOf(
                    Say("Prends deux lignes d'une même rangée de trois blocs, et quatre colonnes où les deux cases sont vides. Fais aussi l'essai avec cinq colonnes, ou avec deux colonnes et quatre ou cinq lignes."),
                    Say("Compte les chiffres : quatre chiffres pour huit cases, cinq pour dix, à part quelques candidats en plus."),
                    Say("Si une seule case a des candidats en plus, efface-y les chiffres du motif."),
                    Say("Sinon, applique les règles du rectangle étendu : même chiffre en plus, chiffre enfermé dans deux cases, ou ensemble dans une zone."),
                ),
                why = Say("Avec quatre chiffres seulement, chaque rangée de quatre cases les aurait tous. On pourrait échanger les deux rangées, case contre case, sans changer les chiffres d'une ligne, d'une colonne ou d'un bloc : la grille aurait deux solutions."),
                trap = Say("Compte autant de chiffres que de colonnes. Avec un chiffre de plus dans plusieurs cases, il s'agit d'un candidat en plus, pas d'un chiffre du motif."),
                example = CoachExample(givens = "000000000400700800050208600900103400070006930036400000020004700093080010000009008",
                                      values = "000900040400700800350248601980103400174806930036490180020014700093080014041009008",
                                      candidates = "42116200140h0m002k00118200140h008i8k0000a000000000a00000000i002i00003g3g000000000i0000000i0i000000002200002i5g004g1k0000009g943g00001g00220i00003g00001k22000m1i00"))
        "uniqueLoop" -> TacticGuide(
                idea = Say("Une boucle d'au moins six cases où tournent les deux mêmes chiffres : elle ne peut pas se remplir avec ces deux chiffres seulement, donc un candidat en plus est juste."),
                whenToLook = Say("Quand la même paire de candidats revient dans beaucoup de cases, au moins cinq ou six, et qu'aucun rectangle ne donne rien. Seulement si la grille a une seule solution."),
                spotting = listOf(
                    Say("Choisis une paire présente dans beaucoup de cases, par exemple 4 et 5."),
                    Say("Pars d'une de ces cases. Va à une autre case de la paire sur la même ligne, puis sur la même colonne, et continue ainsi jusqu'à revenir au départ."),
                    Say("Contrôle les blocs : chacun doit contenir deux cases de la boucle, ou aucune."),
                    Say("Si une seule case de la boucle a des candidats en plus, efface-y les deux chiffres de la paire."),
                    Say("Si deux cases en ont, cherche comme pour un rectangle unique : même chiffre en plus, chiffre enfermé dans ces deux cases, ou ensemble de chiffres dans une zone."),
                ),
                why = Say("Avec deux chiffres seulement, ils alterneraient le long de la boucle. Chaque ligne, colonne ou bloc touché aurait un exemplaire de chacun. On pourrait donc les échanger partout sans rien changer d'autre : la grille aurait deux solutions."),
                trap = Say("N'oublie pas les blocs. Une boucle qui passe une seule fois dans un bloc a l'air bonne, car ses lignes et ses colonnes le sont, mais elle ne prouve rien : l'échange changerait le contenu de ce bloc."),
                example = CoachExample(givens = "500079000000050060070320500302000000000000930005060000600800020000000084020031007",
                                      values = "500079203200058769970326508392714856000285931005963472609847025050692084020531697",
                                      candidates = "005959090000000900000d0d090000000000000009000000000900000000000000000000281838000000000000414100000000000000000500000000050000210025000000050000480048000000000000"))
        "bugPlusN" -> TacticGuide(
                idea = Say("Toutes les cases vides ont deux candidats, sauf quelques-unes. Un des candidats en plus de ces cases est forcément juste."),
                whenToLook = Say("À la fin d'une grille, quand il ne reste que des cases à deux candidats, sauf deux à six cases. Seulement si la grille a une seule solution."),
                spotting = listOf(
                    Say("Repère les cases qui ont plus de deux candidats. Il ne doit pas y en avoir plus de six."),
                    Say("Dans chacune, cherche les deux candidats à garder : ceux avec lesquels chaque chiffre a deux places dans la ligne, dans la colonne et dans le bloc. Les autres candidats sont en plus."),
                    Say("Contrôle toute la grille : avec les candidats gardés, chaque chiffre qui manque dans une zone y a exactement deux places."),
                    Say("Si le chiffre en plus est partout le même, efface-le des cases qui voient toutes les cases où il est en plus."),
                    Say("S'il n'y a que deux de ces cases et qu'elles se voient, regarde leurs chiffres : si le seul chiffre en plus de l'une est un chiffre gardé de l'autre, efface-le de l'autre."),
                    Say("Si ces deux cases sont dans une même zone, cherche aussi un chiffre gardé qui n'a que ces deux places, ou un ensemble de chiffres dans la zone."),
                ),
                why = Say("Si chaque case prenait un de ses deux candidats gardés, on pourrait donner à toutes l'autre candidat. Chaque ligne, colonne et bloc garderait les mêmes chiffres : la grille aurait deux solutions. Un candidat en plus est donc vrai."),
                trap = Say("On sait qu'un candidat en plus est vrai, pas lequel, et il peut y en avoir plusieurs. N'en pose aucun sans autre preuve."),
                example = CoachExample(givens = "000000273300000004270004580069210030000070000050043920082100047700000009941000000",
                                      values = "594001273318000694276004581469210730823070410157043920682100347735400169941000852",
                                      candidates = "0000005050000000000000002g0i2i00000000000084840000000000000000004g00004g0000008g009g00001g000000500000000050000000008g8g000000000000004242000000000000241430000000"))
        "bugLite" -> TacticGuide(
                idea = Say("Un petit groupe de cases où, avec deux candidats par case, chaque chiffre est deux fois dans chaque zone, ou jamais. Un candidat en plus de ce groupe est forcément juste."),
                whenToLook = Say("Quand il y a beaucoup de cases à deux candidats, surtout des paires qui se répondent d'une rangée à l'autre. Seulement si la grille a une seule solution."),
                spotting = listOf(
                    Say("Pars d'une case à deux candidats, par exemple 1 et 2."),
                    Say("Dans sa ligne, sa colonne et son bloc, il faut une autre case pour le 1 et une autre pour le 2. Ajoute ces cases, et garde deux candidats dans chacune."),
                    Say("Recommence avec les nouveaux chiffres, jusqu'à ce que chacun soit dans deux cases du groupe, ou dans aucune, pour chaque ligne, chaque colonne et chaque bloc."),
                    Say("Si une seule case du groupe a des candidats en plus, efface-y ses deux chiffres gardés."),
                    Say("Si plusieurs cases ont le même chiffre en plus, efface-le des cases qui les voient toutes. Si deux cases d'une même zone sont les seules places d'un chiffre gardé dans les deux, efface l'autre chiffre gardé de chacune."),
                ),
                why = Say("Dans une zone, le groupe a autant de cases que de chiffres gardés. S'il se remplissait avec eux, chacun serait pris dans une de ses deux cases. En donnant à chaque case son autre chiffre gardé, chacun passerait dans la seconde : une autre solution."),
                trap = Say("Compte aussi les blocs, et compte seulement les cases du groupe. Un chiffre présent une seule fois dans une ligne, une colonne ou un bloc suffit à tout faire tomber."),
                example = CoachExample(givens = "200040905000005000001908300060200008000009500000300017009000700010004020050000006",
                                      values = "206143905000725601501968302060200498000409563000306217009600754610504829050890136",
                                      candidates = "006000000000006000cccc4c00000000480000280000000000280025002k002h21000000616262006100000000c8c84o004g0000000044460000050300000000002400240000000028002a000022000000"))
        "clueCover" -> TacticGuide(
                idea = Say("Quand trois lignes qui traversent les mêmes blocs n'ont que deux chiffres de départ, deux autres cases sont déjà connues."),
                whenToLook = Say("Au tout début, quand trois lignes ou trois colonnes sont presque vides. Seulement si la grille a une seule solution."),
                spotting = listOf(
                    Say("Cherche trois lignes qui traversent les mêmes trois blocs et n'ont que deux chiffres de départ, par exemple 1 et 2. Trois colonnes conviennent aussi."),
                    Say("Vérifie que ces deux chiffres sont différents, sur deux lignes et dans deux blocs différents."),
                    Say("Prends la troisième ligne, celle qui n'a aucun chiffre de départ."),
                    Say("Dans la colonne du 1, cette ligne contient le 2. Dans la colonne du 2, elle contient le 1."),
                ),
                why = Say("On peut presque toujours changer l'ordre des chiffres dans les colonnes de ces trois lignes sans toucher aux deux chiffres de départ : la grille aurait deux solutions. Un ordinateur a essayé tous les remplissages. Les seuls où c'est impossible ont ces deux chiffres à ces places."),
                trap = Say("Compte seulement les chiffres de départ, pas ceux que tu as posés. Avec trois chiffres de départ, la règle ne dit plus rien."),
                example = CoachExample(givens = "000000000000000002000001000001030040005607300030020008002060500650008904900400007",
                                      values = "000000000000000002000001000001030040005607300030020008002060500650008904900400007",
                                      candidates = "6vfbfcemeo9u79fl9l6tf9fcekeo9s79fl006ufafcemeo0078fk9k62f200cg008g32009g4aca0000c9000083812800b88h008o31bh006d6900a50084004505000024272100000700004144000h0m535700"))
        "gurthSymmetry" -> TacticGuide(
                idea = Say("Quand les chiffres de départ sont symétriques, la solution l'est aussi. Une case qui ne bouge pas dans cette symétrie ne peut contenir qu'un chiffre qui va avec lui-même."),
                whenToLook = Say("Dès le début, quand le dessin des cases de départ est symétrique. C'est très rare : souvent, seules les places se répondent, pas les chiffres. Seulement si la grille a une seule solution."),
                spotting = listOf(
                    Say("Regarde les cases de départ. Se répondent-elles par un demi-tour, de part et d'autre d'une diagonale, ou par un quart de tour ?"),
                    Say("Prends un chiffre, par exemple 6, et regarde où arrivent tous ses exemplaires. Il faut toujours le même chiffre en face, par exemple 4 : ce sont des partenaires."),
                    Say("Recommence avec chaque chiffre. Un seul contre-exemple suffit à tout arrêter. Certains chiffres vont avec eux-mêmes : un pour un demi-tour ou un quart de tour, trois pour une diagonale."),
                    Say("Va aux cases qui ne bougent pas : le centre de la grille, ou les neuf cases de la diagonale. Garde seulement les chiffres qui vont avec eux-mêmes."),
                    Say("Ensuite, chaque chiffre que tu poses donne aussi son partenaire dans la case qui lui répond."),
                ),
                why = Say("Fais tourner ou plie la grille remplie, puis remplace chaque chiffre par son partenaire. Elle reste juste, et ses chiffres de départ sont les mêmes : c'est encore la solution. Une case qui n'a pas bougé contient donc un chiffre égal à son partenaire."),
                trap = Say("Ne regarde que les chiffres de départ, pas ceux que tu as posés. Et si deux chiffres manquent au départ, tu ne peux pas savoir qui va avec qui : ne conclus rien."),
                example = CoachExample(givens = "000001002003000040050060700000800070007003800900050001006080200040600007200009060",
                                      values = "000001002003000040050060700000800070007003800900050001006080200040600007200009060",
                                      candidates = "78f0c8asac009kck0071f300aia26i9h00dg4900cb8e004a00c5c41t170r008b1a9s009s1p13008b8b00008i9o00564a2a003a1c06002la5002t002o008l8s4l00ch00070i8lcl0000654h2t2d000t004s"))
        "antiGurth" -> TacticGuide(
                idea = Say("Les chiffres de départ sont symétriques, sauf une case vide. Si le chiffre qui la compléterait mène à une symétrie impossible, ce chiffre est faux."),
                whenToLook = Say("Au début, quand toutes les cases de départ se répondent sauf une seule. Seulement si la grille a une seule solution."),
                spotting = listOf(
                    Say("Cherche une symétrie des cases de départ, par demi-tour, par quart de tour ou de part et d'autre d'une diagonale. Une seule case de départ doit rester sans réponse."),
                    Say("Trouve la case vide qui lui répond, et le chiffre qui y compléterait la symétrie : le partenaire de celui d'en face."),
                    Say("Compte les chiffres qui iraient alors avec eux-mêmes. Il en faut exactement un pour un demi-tour ou un quart de tour, et exactement trois pour une diagonale."),
                    Say("Si le compte n'est pas bon, efface ce chiffre de la case vide."),
                    Say("Si le compte est bon, cherche deux cases qui se répondent et se contredisent : l'une contient un 5, et le partenaire du 5 est impossible dans l'autre. Tu peux alors effacer aussi."),
                ),
                why = Say("Avec ce chiffre, les départs seraient symétriques, donc la solution aussi. Mais une grille remplie n'a cette symétrie qu'avec le bon nombre de chiffres qui vont avec eux-mêmes, et sans aucune paire de cases qui se contredit."),
                trap = Say("Une symétrie presque complète ne prouve rien toute seule. Il faut une raison précise qui la rende impossible, sinon le chiffre est peut-être juste."),
                example = CoachExample(givens = "510640000009503040030000000001000030020000004307100056000701090080020300100300005",
                                      values = "510640003009503040030000500001000030020030004307100056003701090080020300100300005",
                                      candidates = "0000420000e2e262007230000061007300637a005ac2e1e20073e3d89o00cafgfqe200e2d0005gc000fge1610000880000c0cac200001a1o00005g005a0042b8001o88009o00312100b81a00d0d87a7200"))
        "reverseBugLite" -> TacticGuide(
                idea = Say("Deux lignes voisines d'un même groupe de trois blocs ne peuvent pas avoir les mêmes chiffres posés dans les mêmes colonnes : on pourrait échanger tout le reste."),
                whenToLook = Say("Quand deux lignes, ou deux colonnes, qui traversent les mêmes trois blocs ont presque les mêmes chiffres posés. Seulement si la grille a une seule solution."),
                spotting = listOf(
                    Say("Compare deux lignes qui traversent les mêmes trois blocs. Deux colonnes conviennent aussi."),
                    Say("Prends tous leurs chiffres de départ. Ajoute des chiffres déjà posés pour que chaque case prise ait une case prise en face."),
                    Say("Cherche s'il manque une seule case pour que les deux lignes aient, dans ces cases, exactement les mêmes chiffres."),
                    Say("Efface de cette case le chiffre qui compléterait l'ensemble."),
                ),
                why = Say("Sinon, il resterait les mêmes chiffres à placer dans les deux lignes, et dans les mêmes colonnes. On pourrait échanger chaque case restante avec celle d'en face : lignes, colonnes et blocs garderaient les mêmes chiffres. La grille aurait deux solutions."),
                trap = Say("Les deux lignes doivent traverser les mêmes blocs, et aucun de leurs chiffres de départ ne doit rester en dehors. Un chiffre de départ ne peut pas être échangé."),
                example = CoachExample(givens = "000709004000000005300140900001003000000000080900500372000074020810600000400390000",
                                      values = "000709204000200005300145960001903546000407189900510372500874621817652493400391050",
                                      candidates = "111g5g005400000500318888005450600500002242000000000060226000004200000000121k1k001200000000005818000050000000008484000000000000000000000000000000001212000000600060"))
        "reverseBug" -> TacticGuide(
                idea = Say("On regarde seulement deux chiffres déjà posés. Si un de plus formait avec eux un groupe fermé, on pourrait échanger tous les autres : ce chiffre est donc faux."),
                whenToLook = Say("Quand deux chiffres ont peu d'exemplaires au départ, et que leurs exemplaires posés vont presque deux par deux. Seulement si la grille a une seule solution."),
                spotting = listOf(
                    Say("Choisis deux chiffres, par exemple 3 et 8, et entoure tous leurs exemplaires de départ."),
                    Say("Pour chaque ligne, colonne et bloc qui a l'un sans l'autre, cherche où serait l'autre. Prends-le s'il est déjà posé."),
                    Say("Il doit manquer une seule case pour que chaque ligne, colonne et bloc touché ait un 3 et un 8."),
                    Say("Efface de cette case le chiffre qui fermerait le groupe."),
                    Say("S'il manque deux ou trois cases, elles ne sont pas toutes justes. Si elles ont le même candidat en plus, efface-le des cases qui les voient toutes."),
                ),
                why = Say("Si le groupe était fermé, les autres 3 et 8 de la solution le seraient aussi : un de chaque par ligne, colonne ou bloc, ou aucun. Aucun n'étant un chiffre de départ, on pourrait les échanger, et la grille aurait deux solutions."),
                trap = Say("Tous les 3 et tous les 8 de départ doivent être dans le groupe. Un seul oublié ne pourrait pas être échangé, et la conclusion tomberait."),
                example = CoachExample(givens = "000893050030400009600000000100000002000008530300205040000004020706010400002000005",
                                      values = "000893050030400009600000000100000002000108530300205040003004020706012400002000005",
                                      candidates = "0a2b290000003300394i006h003i3173710000erep2g2i2167616d00foeob43cb0f0f0008abaa800380000003000f0e0003000f10071cgch00bg7g00f1007100cg008k000000c044c8c900b474b0f5f100"))
        "brokenWing" -> TacticGuide(
                idea = Say("Avec un seul chiffre, une boucle de 5 ou 7 cases ne peut pas alterner juste, faux, juste, faux jusqu'au bout. Il y a donc forcément une autre place du chiffre qui casse la boucle : un gardien."),
                whenToLook = Say("Quand un chiffre a plusieurs zones avec deux places seulement, et que tu tournes presque en rond en les suivant. Le nom anglais est Broken Wing."),
                spotting = listOf(
                    Say("Choisis un chiffre. Marque les lignes, les colonnes et les blocs où il n'a que deux ou trois places."),
                    Say("Passe d'une place à l'autre par ces zones, sans reprendre deux fois la même, jusqu'à revenir à la première case."),
                    Say("Compte les cases de la boucle. Il en faut un nombre impair : 5, ou 7."),
                    Say("Dans les zones que tu as suivies, note toutes les autres places du chiffre : ce sont les gardiens."),
                    Say("Un seul gardien : il contient le chiffre. Plusieurs gardiens : efface le chiffre des cases qui les voient tous."),
                ),
                why = Say("Sans gardien, chaque zone n'aurait que les deux cases du pas : l'une a le chiffre, l'autre non. Il faudrait alterner, et c'est impossible avec un nombre impair de cases. Au moins un gardien contient donc le chiffre, et une case qui les voit tous ne peut pas l'avoir."),
                trap = Say("Au moins un gardien est juste, mais il peut y en avoir plusieurs. Quand tu en as deux, ne place rien : efface seulement dans les cases qui voient les deux. Et n'oublie aucun gardien, dans aucune des zones suivies."),
                example = CoachExample(givens = "051900060030070500000003084070000090000006300000200006002500600008030000300004008",
                                      values = "451928763836471529000653184674315892000846300083297406042589630068032940300064208",
                                      candidates = "000000000000000000000000000000000000a282a00000000000000000000000000000008j838g000000002h2h0h0000000000000h002100000000000000212h000021000000002h0081ag210000002h00"))
        "hiddenQuad" -> TacticGuide(
                idea = Say("Dans une zone, quatre chiffres n'ont de place que dans quatre cases : leurs autres candidats s'effacent."),
                whenToLook = Say("En dernier parmi les groupes d'une même zone (ligne, colonne ou bloc), quand elle est presque vide."),
                spotting = listOf(
                    Say("Dans une zone, écris où chaque chiffre qui manque peut aller."),
                    Say("Cherche quatre chiffres qui évitent tous les mêmes cases."),
                    Say("Vérifie que leurs places réunies ne font que quatre cases."),
                    Say("Efface tous les autres candidats de ces quatre cases."),
                ),
                why = Say("Chacun des quatre chiffres doit aller dans une de ces quatre cases, et une case n'en reçoit qu'un. Les quatre cases sont donc remplies par ces quatre chiffres."),
                trap = Say("Vérifie d'abord les autres cases vides de la zone. Si elles forment une paire ou un triplet nu, tu obtiens le même résultat avec moins d'effort."),
                example = CoachExample(givens = "315000960740000000200000000030005006500900170006030504020500009801097302090102780",
                                      values = "315000960740000200260000400030005806580900173076030504427583619851697342693142785",
                                      candidates = "0000006a22480000600000c0441h91000k410000c0642h81000k6181000a2a230000820000000a001218000000810000420041008200000000000000000000000000000000000000000000000000000000"))
        "finnedXWing" -> TacticGuide(
                idea = Say("Un X-Wing gêné par une ou deux places en trop, toutes dans un même bloc : il efface encore, mais seulement dans ce bloc."),
                whenToLook = Say("Quand deux lignes font presque un X-Wing. Les places en trop s'appellent la nageoire."),
                spotting = listOf(
                    Say("Prends un chiffre et deux lignes où il occupe les deux mêmes colonnes."),
                    Say("Sur ces lignes, repère ses places hors de ces colonnes. Elles doivent toutes être dans un même bloc : c'est la nageoire."),
                    Say("Regarde les cases des deux colonnes, hors des deux lignes, qui voient toute la nageoire."),
                    Say("Efface le chiffre de ces cases seulement. Essaie aussi en échangeant lignes et colonnes."),
                ),
                why = Say("Si aucune case de la nageoire n'a le chiffre, le X-Wing est complet et l'efface du reste de ses deux colonnes. Si une case de la nageoire a le chiffre, toutes les cases qui voient cette nageoire le perdent. Une case touchée dans les deux cas le perd donc toujours."),
                trap = Say("N'efface pas dans toute la colonne comme pour un vrai X-Wing. Seules les cases qui voient aussi la nageoire sont sûres, en pratique une ou deux dans son bloc."),
                example = CoachExample(givens = "000013090080920000009070600007000000092000064000080320400150002000000000370000058",
                                      values = "000813290083926041219070683037000010092030064000080320468157932925348176371000458",
                                      candidates = "3g0o1800000000002g2g00000000002g00000000000o000o0000005g00000a900a4g008g4100002g000h6g00001h0o183g008h0000ag000000000000000000000000000000000000000000129082000000"))
        "sashimiXWing" -> TacticGuide(
                idea = Say("Un X-Wing dont un coin manque, remplacé par une ou deux places du même bloc que ce coin : il efface quand même dans ce bloc."),
                whenToLook = Say("Après les X-Wing à nageoire. Cherche une ligne avec deux places, et une autre qui n'en partage qu'une seule colonne."),
                spotting = listOf(
                    Say("Prends un chiffre et une ligne où il n'a que deux places : ses colonnes sont celles du motif."),
                    Say("Cherche une autre ligne qui a une place dans l'une de ces colonnes, et rien dans l'autre."),
                    Say("Ses places restantes, la nageoire, doivent être dans un même bloc, celui du coin absent."),
                    Say("Efface le chiffre des autres cases de la colonne du coin absent qui sont dans ce bloc."),
                ),
                why = Say("Si le chiffre n'est pas dans la nageoire, la seconde ligne n'a plus qu'une place : le chiffre est alors dans une colonne, la première ligne le met dans l'autre, et les deux colonnes sont servies. S'il est dans la nageoire, il est exclu des cases qu'elle voit. Dans les deux cas, les cases communes le perdent."),
                trap = Say("Le coin manque, et c'est permis. L'erreur est de chercher les quatre coins et de passer à côté."),
                example = CoachExample(givens = "000801064004097520000005000100300005708109006030008007090000000600010970001903080",
                                      values = "000801064314697528800005009100370805708109006030008007093780051680010973071903082",
                                      candidates = "8i0iag0006002400000000000000000000000012300a0e00250500001a9200001a008800000q00000q00060c0082009i0q1q000389000a000000001218000000000i0q000a0000000o0000001g00180000"))
        "jellyfish" -> TacticGuide(
                idea = Say("Sur quatre lignes, un chiffre n'a de place que dans quatre colonnes : il disparaît du reste de ces quatre colonnes. Cela marche aussi en échangeant lignes et colonnes."),
                whenToLook = Say("Très rarement, quand un chiffre manque encore sur au moins cinq lignes. Avant de le chercher, regarde s'il n'y a pas un motif plus petit dans l'autre sens."),
                spotting = listOf(
                    Say("Choisis un chiffre et garde les lignes où il a deux à quatre places."),
                    Say("Cherche quatre lignes dont toutes les places tombent dans quatre colonnes au plus."),
                    Say("Efface le chiffre des autres cases de ces quatre colonnes."),
                ),
                why = Say("Il faut placer le chiffre une fois sur chacune des quatre lignes, donc quatre fois. Une colonne n'en accepte qu'un et il n'y a que quatre colonnes : chacune reçoit le sien sur une de ces lignes."),
                trap = Say("Compte les colonnes de toutes les lignes choisies, pas seulement des plus vides. Une cinquième colonne, même pour une seule place, casse le motif."),
                example = CoachExample(givens = "200600508410080200086000000060248057700036000050000000000400000007050001031700049",
                                      values = "270604508415087200086025000160248057700536000050070000000400005047850021531762849",
                                      candidates = "00008400810000850000000084000000901484000085000029a10c00008400000084000000824a00000089410a44004a81008118501e508242008185343400900000000084140000000000000000000000"))
        "finnedSwordfish" -> TacticGuide(
                idea = Say("Un Swordfish gêné par des places en trop, toutes dans un même bloc : il n'efface plus que dans ce bloc."),
                whenToLook = Say("Quand trois lignes tiennent presque dans trois colonnes pour un chiffre, avec une ou deux places qui dépassent. Ces places sont la nageoire."),
                spotting = listOf(
                    Say("Prends un chiffre et trois lignes dont les places tombent dans trois colonnes, sauf quelques-unes."),
                    Say("Vérifie que les places qui dépassent sont toutes dans un même bloc."),
                    Say("Dans les trois colonnes, hors des trois lignes, garde les cases qui voient toute la nageoire."),
                    Say("Efface le chiffre de ces cases. Essaie aussi en échangeant lignes et colonnes."),
                ),
                why = Say("Si le chiffre n'est pas dans la nageoire, les trois lignes le placent dans trois colonnes : le Swordfish est complet et efface le reste des colonnes. S'il est dans la nageoire, il est exclu des cases qu'elle voit. Une case touchée dans les deux cas le perd toujours."),
                trap = Say("Des places en trop dans deux blocs différents ne forment pas cette nageoire : la case à nettoyer doit voir toutes les places en trop, pas seulement une."),
                example = CoachExample(givens = "030000080020470090000000140000090600000650007003200000740030060000008005652000000",
                                      values = "030020786820470593000380142200893604080650237063207809748532961300768425652000378",
                                      candidates = "8p000p81008h0000000000110000110000008ga0bg00009g00000000212g000000000h008900890000090000000p0000000900000h00000000000000000000008181000000000000000000810989000000"))
        "sashimiSwordfish" -> TacticGuide(
                idea = Say("Un Swordfish à nageoire où l'une des trois lignes n'a plus qu'une place dans les trois colonnes : il efface toujours dans le bloc de la nageoire."),
                whenToLook = Say("En même temps que le Swordfish à nageoire. Ne rejette pas une ligne parce qu'elle paraît trop vide."),
                spotting = listOf(
                    Say("Prends un chiffre et deux lignes qui tiennent dans trois colonnes."),
                    Say("Ajoute une troisième ligne qui n'a qu'une place dans ces colonnes, et ses autres places groupées dans un seul bloc : c'est la nageoire."),
                    Say("Cherche dans les trois colonnes, hors des trois lignes, les cases qui voient toute la nageoire."),
                    Say("Efface le chiffre de ces cases."),
                ),
                why = Say("Sans la nageoire, chacune des trois lignes garde au moins une place dans les trois colonnes : le chiffre y va trois fois, une par colonne, et le reste des colonnes le perd. Avec la nageoire, les cases qu'elle voit le perdent. Une case touchée dans les deux cas le perd toujours."),
                trap = Say("Une ligne de départ qui n'aurait aucune place dans les trois colonnes ne convient pas. Il en faut au moins une, sinon le premier cas est impossible."),
                example = CoachExample(givens = "980700600703006980006859307400108003037594060001302000009600050008901076670085139",
                                      values = "980703600703006980006859307400108003037594061001302000009607050008901076670085139",
                                      candidates = "00000o000300000b0q000j000a0b0000000i030b00000000000b0000900i0030002g82004200000000004200004g90000030002g8848050b00000e004a00420m0q00000e000a000000000a0a0000000000"))
        "finnedJellyfish" -> TacticGuide(
                idea = Say("Un Jellyfish (quatre lignes, quatre colonnes) avec des places en trop dans un seul bloc : il n'efface plus que dans ce bloc."),
                whenToLook = Say("En tout dernier parmi les motifs à un seul chiffre. Une chaîne courte donne souvent le même effacement."),
                spotting = listOf(
                    Say("Prends un chiffre et quatre lignes dont presque toutes les places tombent dans quatre colonnes."),
                    Say("Vérifie que les places qui dépassent, la nageoire, sont toutes dans un même bloc."),
                    Say("Dans les quatre colonnes, hors des quatre lignes, efface le chiffre des cases qui voient toute la nageoire."),
                ),
                why = Say("Si le chiffre n'est pas dans la nageoire, les quatre lignes le placent une fois dans chacune des quatre colonnes, et le reste des colonnes le perd. S'il est dans la nageoire, les cases qu'elle voit le perdent. Une case touchée dans les deux cas le perd toujours."),
                trap = Say("Avec autant de cases, on oublie facilement une place. Relis les quatre lignes en entier avant d'effacer."),
                example = CoachExample(givens = "980700600700860500046003000820410900160025080004078010070601059000087400000200000",
                                      values = "980702600700860500046103000820416905160025084004078216070601059000587400000200100",
                                      candidates = "00000l000o00000c050005070000880088070i0000008g006082600000240000000024000000a48400002400000k8k008400000000000e0042000c004400001481810000000016061s0k4g008c88003060"))
        "sashimiJellyfish" -> TacticGuide(
                idea = Say("Un Jellyfish à nageoire où l'une des quatre lignes n'a plus qu'une place dans les quatre colonnes : il efface encore dans le bloc de la nageoire."),
                whenToLook = Say("Presque jamais à la main. Essaie d'abord les chaînes sur ce même chiffre, elles sont plus courtes."),
                spotting = listOf(
                    Say("Prends un chiffre et trois lignes qui tiennent dans quatre colonnes."),
                    Say("Ajoute une quatrième ligne avec une seule place dans ces colonnes, et ses autres places dans un même bloc : la nageoire."),
                    Say("Efface le chiffre des cases des quatre colonnes, hors des quatre lignes, qui voient toute la nageoire."),
                ),
                why = Say("Sans la nageoire, chaque ligne garde une place dans les quatre colonnes : le chiffre y va quatre fois, une par colonne, et le reste des colonnes le perd. Avec la nageoire, les cases qu'elle voit le perdent. Une case touchée dans les deux cas le perd toujours."),
                trap = Say("La ligne presque vide n'est pas une erreur de recherche. Ce qui compte, c'est que toutes ses autres places soient dans un seul bloc."),
                example = CoachExample(givens = "019050070005600000006004300430070000002005000007020836060000050003060001204003009",
                                      values = "019050674045600028026004305430076502602005047007420836060040253073060481204003769",
                                      candidates = "4400004600420000002400000085a1810000600000e1c100008100000041c1000000810000c000c5c5008100000h8g00000081000000810041e000e00000008g00008i0082000000004g004h4100000000"))
        "wxyzWing" -> TacticGuide(
                idea = Say("Quatre cases, réparties en deux petits groupes, se partagent quatre chiffres : au moins un des deux groupes contient un certain chiffre."),
                whenToLook = Say("Après les XY-Wing et XYZ-Wing. Un ensemble presque verrouillé, ce sont des cases d'une même zone (ligne, colonne ou bloc) avec juste un chiffre de plus que de cases."),
                spotting = listOf(
                    Say("Cherche un groupe de trois cases d'une même zone avec quatre chiffres en tout, et une case à deux candidats. Deux groupes de deux cases avec trois chiffres chacun conviennent aussi."),
                    Say("Trouve un chiffre commun aux deux groupes dont toutes les places se voient d'un groupe à l'autre : c'est le lien, les deux groupes ne peuvent pas l'avoir tous les deux."),
                    Say("Trouve un second chiffre commun."),
                    Say("Efface-le des cases qui voient toutes ses places dans les deux groupes."),
                ),
                why = Say("Un groupe qui perd un chiffre garde autant de chiffres que de cases : il les utilise tous. Le chiffre du lien manque à au moins un des deux groupes, qui contient alors forcément le second chiffre. Au moins un groupe l'a donc."),
                trap = Say("Le lien doit être complet : chaque place du chiffre dans un groupe voit chaque place dans l'autre. Une seule paire qui ne se voit pas casse tout."),
                example = CoachExample(givens = "005008000000130000000070049002000070001009006980000010100000050306504800070006090",
                                      values = "765008132249135768813672549602001970401709086987063015120007650396514827570006091",
                                      candidates = "000000888800000000000000000000000000000000000000000000000k00484o0000000c000k00000i000600000000000a00000a000000004884c00000000c0000000000000000000000484642000c0000"))
        "alsXZ" -> TacticGuide(
                idea = Say("Deux groupes de cases qui ont chacun un chiffre de trop, reliés par un chiffre qu'ils ne peuvent pas avoir tous les deux : au moins un des groupes contient un autre chiffre commun."),
                whenToLook = Say("Quand les ailes ne donnent plus rien, dans les zones qui ont beaucoup de cases à deux ou trois candidats. Un ensemble presque verrouillé, ce sont des cases d'une même zone (ligne, colonne ou bloc) avec juste un chiffre de plus que de cases."),
                spotting = listOf(
                    Say("Repère un ensemble presque verrouillé, par exemple deux cases avec 1, 4 et 7 en tout."),
                    Say("Cherches-en un second, sans case commune, qui partage au moins deux chiffres avec lui."),
                    Say("Vérifie que l'un de ces chiffres, le lien, a toutes ses places qui se voient d'un ensemble à l'autre."),
                    Say("Efface l'autre chiffre commun des cases qui voient toutes ses places dans les deux ensembles."),
                ),
                why = Say("Les deux ensembles ne peuvent pas contenir tous les deux le chiffre du lien. Celui qui ne l'a pas garde autant de chiffres que de cases, et les utilise tous : il contient donc l'autre chiffre commun. Au moins un des deux ensembles l'a."),
                trap = Say("On efface le second chiffre, pas le lien. Et la case à nettoyer doit voir toutes les places de ce chiffre, dans les deux ensembles."),
                example = CoachExample(givens = "500079000000050060070320500302000000000000930005060000600800020000000084020031007",
                                      values = "500079203200058769970326508392714856000285931005963472609847025050692084020531697",
                                      candidates = "005050090000000900000d0d090000000000000009000000000900000000000000000000281838000000000000414100000000000000000500000000050000210025000000050000480048000000000000"))
        "sueDeCoq" -> TacticGuide(
                idea = Say("Au croisement d'une ligne et d'un bloc, quelques cases et leurs voisines ont exactement autant de chiffres que de cases : tous ces chiffres sont pris là."),
                whenToLook = Say("Quand deux ou trois cases d'un croisement entre un bloc et une ligne (ou une colonne) ont beaucoup de candidats, au moins deux de plus que de cases."),
                spotting = listOf(
                    Say("Prends deux ou trois cases vides au croisement d'un bloc et d'une ligne, et liste leurs candidats."),
                    Say("Ajoute des cases du reste de la ligne qui utilisent surtout ces chiffres, puis des cases du reste du bloc. Ces deux ajouts ne doivent avoir aucun chiffre commun."),
                    Say("Compte. S'il y a autant de chiffres que de cases, le motif est là."),
                    Say("Efface du reste de la ligne tous les chiffres comptés sauf ceux de l'ajout du bloc. Efface du reste du bloc tous les chiffres comptés sauf ceux de l'ajout de la ligne."),
                ),
                why = Say("Un même chiffre ne peut pas servir deux fois : il faudrait une fois côté ligne et une fois côté bloc, or les deux ajouts n'ont aucun chiffre commun. N cases ont donc N chiffres différents, et tous sont utilisés. Un chiffre absent de l'ajout du bloc est forcément sur la ligne, et un chiffre absent de l'ajout de la ligne est forcément dans le bloc."),
                trap = Say("Le compte doit tomber juste. Avec un chiffre de plus que de cases, on ne sait plus lesquels sont pris."),
                example = CoachExample(givens = "090100500406000090003004100680400050000001009900068000230000000054020073009000025",
                                      values = "090100500416000090503004100680400050340001009900068000230040010154020073069010425",
                                      candidates = "600062002432000c3a0000002m6k2i260062002200b0e00000507200002300a4a626002300002i2i2g0050500000222h2m0000260c2b000060fg00bgd00050000000d00090d00000600000640024000000"))
        "disjointSubset" -> TacticGuide(
                idea = Say("Des cases réparties sur plusieurs zones ont exactement autant de chiffres que de cases, et chaque chiffre y tient dans une seule zone. Elles se comportent comme un ensemble nu."),
                whenToLook = Say("Quand les paires, les triplets et Sue de Coq ne donnent plus rien, autour d'un bloc traversé par une ligne et une colonne avec beaucoup de cases à deux ou trois candidats."),
                spotting = listOf(
                    Say("Pars d'un bloc et prends une ligne et une colonne qui le traversent. Avec ces trois zones, le motif s'appelle aussi Sue de Coq en trois dimensions."),
                    Say("Choisis des cases à peu de candidats qui partagent leurs chiffres, et écris la liste de ces chiffres."),
                    Say("Vérifie chaque chiffre : toutes ses places dans le groupe doivent tenir dans une même ligne, une même colonne ou un même bloc."),
                    Say("Compte. S'il y a autant de chiffres que de cases, chaque chiffre sert exactement une fois."),
                    Say("Retire chaque chiffre des autres cases qui voient toutes ses places dans le groupe."),
                ),
                why = Say("Un chiffre qui tient dans une seule zone sert une fois au plus. Avec six cases et six chiffres, il faut que chacun serve. Si une case de l'extérieur prenait l'un d'eux à toutes ses places, il ne resterait que cinq chiffres pour six cases."),
                trap = Say("Un seul chiffre placé dans deux cases qui ne se voient pas suffit à tout fausser : il pourrait servir deux fois. Vérifie-les tous."),
                example = CoachExample(givens = "351000060400900008060002340000080400020100700005000010004090000090600000000700500",
                                      values = "351478060472936158968512347019080400023100700045060010034890670097600000086700500",
                                      candidates = "00000000000082008200000000000000000000000000000000000030000006002g00061g500000000o8o00c01g6000000600a0c000060j000000000h0000030j0000000q0t42460f030000000a0d00848f"))
        "subsetCount" -> TacticGuide(
                idea = Say("On compte combien de fois chaque chiffre peut servir dans un groupe de cases. Un seul peut servir deux fois. S'il y a tout juste de quoi remplir les cases, on sait où vont les chiffres."),
                whenToLook = Say("Quand un ensemble réparti est presque là, mais qu'un chiffre a deux places qui ne se voient pas."),
                spotting = listOf(
                    Say("Prends quatre à sept cases sur plusieurs zones, avec peu de chiffres différents."),
                    Say("Pour chaque chiffre, demande-toi combien de fois il peut servir : une fois si ses places se voient toutes, deux fois sinon. Garde les groupes où un seul chiffre sert deux fois."),
                    Say("Additionne. Si le total égale le nombre de cases, tout doit servir : retire un chiffre des cases qui l'empêcheraient d'y arriver."),
                    Say("Si le total dépasse d'une unité, seul le chiffre double est utile : il est au moins une fois dans le groupe. Retire-le des cases qui voient toutes ses places."),
                ),
                why = Say("Chaque case prend un chiffre. Si, après un essai, les chiffres ne peuvent plus servir assez de fois pour remplir toutes les cases, l'essai est faux."),
                trap = Say("Un total trop petit donne un retrait faux. Pour chaque chiffre, cherche deux de ses places qui ne se voient pas, puis trois."),
                example = CoachExample(givens = "008090600500020008000700030080000900060050001000108004400000086006070000370000100",
                                      values = "208090607507620408601780030184237965763050821900168374409010786816070043370846100",
                                      candidates = "000c000s000l000h0000840000000500810000880000000o0i0082000000000000000000000000880088000000000i0i000000000000000i000k00060000000000008g008i0i000000000i000000008g82"))
        "fatRing" -> TacticGuide(
                idea = Say("Des cases d'une ligne et d'une colonne ont autant de chiffres que de cases. Un ou deux chiffres semblent pouvoir servir deux fois, mais une autre zone l'interdit : chaque chiffre sert une fois."),
                whenToLook = Say("Quand une ligne et une colonne qui se croisent ont plusieurs cases à deux ou trois candidats, avec les mêmes chiffres."),
                spotting = listOf(
                    Say("Choisis une ligne et une colonne, puis quelques cases vides de l'une et de l'autre qui ont autant de chiffres que de cases."),
                    Say("Mets de côté les chiffres dont les places se voient toutes : ils servent une fois au plus."),
                    Say("Pour un chiffre qui a des places sur la ligne et sur la colonne, cherche un appui : une autre zone où il n'aurait plus de place s'il servait deux fois."),
                    Say("Si chaque chiffre double a son appui, le compte est juste. Retire chaque chiffre des cases qui voient toutes ses places dans le groupe."),
                ),
                why = Say("Avec le même chiffre dans deux cases du groupe, la zone d'appui n'en aurait plus. Chaque chiffre sert donc une fois au plus. Comme il y a autant de chiffres que de cases, ils servent tous."),
                trap = Say("Il faut un appui pour chacun des chiffres qui pourraient servir deux fois. Sans lui, le compte a une unité de trop et les retraits seraient faux."),
                example = CoachExample(givens = "004006010100000000002000074000902000027060000006140008000400030809000402000098050",
                                      values = "004086010105004080082019074018902040427860090006140028001420839809001462243698050",
                                      candidates = "a4a4002m00008m000k00b4002624009600141400000k00001k00000k0000002k003k003k00000000000k0l000l8k8k0000002k2k00003g3g0000002g000000002g002k2k00000000000000000000210021"))
        "fireworkTriple" -> TacticGuide(
                idea = Say("Trois chiffres n'ont, sur une ligne et une colonne qui se croisent, que les trois mêmes cases utiles : ils les remplissent."),
                whenToLook = Say("Quand une ligne et une colonne ont beaucoup de places groupées dans le bloc où elles se croisent."),
                spotting = listOf(
                    Say("Choisis une case vide, le croisement d'une ligne et d'une colonne."),
                    Say("Hors du bloc du croisement, cherche les chiffres qui ont au plus une place sur la ligne, et au plus une place sur la colonne."),
                    Say("Il t'en faut trois, avec la même case sur la ligne et la même case sur la colonne pour les trois."),
                    Say("Efface tout autre candidat de ces deux cases et du croisement. Efface aussi les trois chiffres du bloc, hors de la ligne et de la colonne."),
                ),
                why = Say("Si un de ces chiffres n'est dans aucune des deux cases extérieures, il est dans le bloc à la fois pour la ligne et pour la colonne : il est donc au croisement. Chacun des trois occupe au moins une des trois cases, et une case n'a qu'un chiffre : ils les remplissent, une case chacun. Ailleurs dans le bloc, un de ces chiffres devrait prendre les deux cases extérieures à la fois, ce qui en laisserait une seule pour les deux autres."),
                trap = Say("La place sur la ligne doit être la même pour les trois chiffres, et celle sur la colonne aussi. Trois chiffres avec chacun sa case ne donnent rien."),
                example = CoachExample(givens = "041600020309050100000001070050207090000490000000000000000000009006100580070549003",
                                      values = "741600925329754168000921374050207090000490000900000000000000049496100580070549613",
                                      candidates = "0000000044440000000000000000000000005g504g00000000000051004c00550048001153556600005k620k3300556e44555k6a0k334j454m447456220000000000002406000022420042000000000000"))
        "fireworkQuad" -> TacticGuide(
                idea = Say("Quatre cases en rectangle sur quatre blocs, avec deux chiffres bloqués à un croisement et deux autres au croisement opposé : ces quatre chiffres remplissent les quatre cases."),
                whenToLook = Say("Quand tu trouves deux chiffres en feu d'artifice (deux seulement) à un croisement. Cherche alors deux autres chiffres au coin opposé."),
                spotting = listOf(
                    Say("Choisis un croisement et cherche deux chiffres qui, hors de son bloc, ont au plus une place sur la ligne et au plus une sur la colonne. Ce sont les deux ailes, les mêmes pour les deux chiffres."),
                    Say("Va au quatrième coin du rectangle. Cherche-y deux autres chiffres qui ont les deux mêmes ailes."),
                    Say("Efface tout autre candidat : chaque croisement ne garde que ses deux chiffres, chaque aile ne garde que les quatre."),
                    Say("Dans le bloc de chaque croisement, efface aussi ses deux chiffres hors de sa ligne et de sa colonne."),
                ),
                why = Say("Un chiffre absent des deux ailes est forcément à son croisement. Les quatre chiffres occupent donc chacun au moins une des quatre cases : ils les remplissent toutes, une chacun. Un chiffre placé ailleurs dans le bloc de son croisement prendrait les deux ailes à la fois, et il ne resterait que deux cases pour trois chiffres."),
                trap = Say("Les quatre chiffres doivent être différents. Et chaque croisement garde ses deux chiffres à lui, pas les quatre."),
                example = CoachExample(givens = "002300501010040098708500006076000000850020040904000803007005002000006710000870000",
                                      values = "002300571010040098708500406076000000850020047924000803007005082080006710000870000",
                                      candidates = "1898000050c00000001k000k320022060000008400008183000600050000884gcc830i8g000005900084910000000000211g21001g001d1c008985009400000q008k0a840000008o0j1c8h00000b941k8o"))
        "borescoper" -> TacticGuide(
                idea = Say("Un carré de cases dans un bloc, et deux bras qui le prolongent. Avec trois ou quatre chiffres seulement, la grille aurait deux solutions."),
                whenToLook = Say("Rare. Quand un bloc a trois ou quatre cases vides en carré, avec les mêmes chiffres dans deux blocs voisins. Seulement si la grille a une seule solution."),
                spotting = listOf(
                    Say("Dans un bloc, prends deux lignes et deux colonnes : elles se croisent en quatre cases. Les quatre doivent être vides, ou trois d'entre elles."),
                    Say("Prolonge les deux lignes par deux cases d'une même colonne, dans un autre bloc. Prolonge les deux colonnes par deux cases d'une même ligne, dans un autre bloc."),
                    Say("Compte les chiffres, à part quelques candidats en plus : trois chiffres pour sept cases, quatre chiffres pour huit cases."),
                    Say("Si une seule case a des candidats en plus, efface-y les chiffres du motif."),
                    Say("Si plusieurs cases ont le même chiffre en plus, efface-le des cases qui les voient toutes. Si deux cases d'une même zone sont les seules places d'un chiffre du motif, efface les autres chiffres du motif de ces deux cases."),
                ),
                why = Say("Quel que soit le remplissage avec ces seuls chiffres, il en existe un autre qui met les mêmes chiffres dans chaque ligne, colonne et bloc. On a vérifié les 24 remplissages de sept cases et les 384 de huit cases."),
                trap = Say("Sept cases avec quatre chiffres ne suffisent pas : la plupart des remplissages ne permettent alors aucun échange."),
                example = CoachExample(givens = "050709040009380050000010030860000013002100000003900000010460087000000000400000005",
                                      values = "351729040609384050000615039860000913592130070103900500915460087000000000400000005",
                                      candidates = "0000000000005000500022000000002300032248480000002200000000280i2o220000000000000000505800580028000028500012520000000000060600002266704iag271f921b00667042a027179200"))
        "uniqueMatrix" -> TacticGuide(
                idea = Say("Neuf cases, à trois lignes et trois colonnes, qui n'ont que quatre chiffres. Un candidat en plus est forcément juste."),
                whenToLook = Say("Très rare. Quand une bande de trois lignes ou de trois colonnes est presque vide, avec toujours les mêmes chiffres. Seulement si la grille a une seule solution."),
                spotting = listOf(
                    Say("Prends les trois lignes d'une même rangée de blocs, et une colonne dans chacun de ces trois blocs. Fais aussi l'essai avec trois colonnes et trois lignes."),
                    Say("Vérifie que les neuf cases où elles se croisent sont vides, et qu'elles n'ont que quatre chiffres, à part quelques candidats en plus."),
                    Say("Si une seule case a des candidats en plus, efface-y les quatre chiffres."),
                    Say("Si plusieurs cases ont le même chiffre en plus, efface-le des cases qui les voient toutes. Si deux cases d'une même zone sont les seules places d'un des quatre chiffres, efface les trois autres de ces deux cases."),
                ),
                why = Say("Avec quatre chiffres, ces neuf cases ont 1056 remplissages possibles. Dans chacun, on peut échanger deux chiffres dans quatre ou six cases sans changer les chiffres d'une ligne, d'une colonne ou d'un bloc : la grille aurait deux solutions."),
                trap = Say("Il faut une colonne par bloc et quatre chiffres au plus. Avec cinq chiffres, certains remplissages ne permettent aucun échange."),
                example = CoachExample(givens = "900600400000098000010000500000000000005416000000020968750000009000001000006800240",
                                      values = "900600481500198000018000590000980154895416000001020968750060819089001000136809240",
                                      candidates = "002226002k2m000000003a2e0000003426361e0000262c2e0000361632260000240000000000000000002426260c28002k002k00000000000a06000e0000000a00002m2s0034243k000000002g0000002g"))
        "rotatingPattern" -> TacticGuide(
                idea = Say("Une matrice unique à laquelle il manque une case. Elle ne sert que si chaque façon de la remplir en cache une autre."),
                whenToLook = Say("Très rare. Quand huit des neuf cases d'une matrice unique sont vides, et que leurs candidats laissent peu de choix. Seulement si la grille a une seule solution."),
                spotting = listOf(
                    Say("Cherche une matrice unique : trois lignes d'une même rangée de blocs et une colonne dans chaque bloc, ou l'inverse. Une seule des neuf cases ne convient pas."),
                    Say("Vérifie que les huit autres n'ont que quatre chiffres, à part quelques candidats en plus."),
                    Say("Mets de côté les candidats en plus, et écris toutes les façons de remplir les huit cases."),
                    Say("Pour chaque façon, cherche un autre remplissage avec les mêmes chiffres dans chaque ligne, chaque colonne et chaque bloc. S'il en manque un seul, arrête : on ne peut rien conclure."),
                    Say("Si chaque façon en a un, un candidat en plus est juste. Sers-t'en comme dans la matrice unique."),
                ),
                why = Say("Si les huit cases ne recevaient que ces quatre chiffres, ce serait une des façons que tu as écrites. L'autre remplissage donnerait une seconde solution, alors que la grille n'en a qu'une."),
                trap = Say("La règle ne marche pas toujours. Avec tous les candidats, 192 remplissages sur 864 ne permettent aucun échange : il faut vérifier chaque façon."),
                example = CoachExample(givens = "900000004060000050734000281000843000008070500000625000216000845070000060800000002",
                                      values = "985000604162000050734000281000843000008070500390625408216000845070000060800000002",
                                      candidates = "0000002705230024000000002c4468a400a40000008g9g900000001g0i21000000a1a3b0180a00810081000614000021000000002100000000a484a00000000o00840r4h4b850084000o840p1h19a5a500"))
        "qiuPattern" -> TacticGuide(
                idea = Say("Deux rangées dont les cases remplies ne forment qu'une chaîne. Deux cases alignées avec elles ne peuvent pas prendre toutes les deux certains chiffres."),
                whenToLook = Say("Très rare. Quand deux lignes d'une même rangée de blocs, ou deux colonnes, ont presque les mêmes chiffres déjà placés, face à face. Seulement si la grille a une seule solution."),
                spotting = listOf(
                    Say("Prends deux lignes d'une même rangée de blocs. Compte les colonnes où une seule des deux cases est remplie, puis les chiffres placés dans une seule des deux lignes. Le total doit être 2."),
                    Say("Dans un de leurs blocs, choisis deux colonnes. Note les chiffres qui, dans ce bloc, n'ont de place que dans ces deux lignes et ces deux colonnes."),
                    Say("Dans un autre bloc de ces deux colonnes, regarde deux cases vides sur une même ligne, une dans chaque colonne. Elles ne prennent pas toutes les deux un des chiffres notés."),
                    Say("Si l'une n'a que des chiffres notés, efface-les de l'autre. Si elles ont le même chiffre en plus, efface-le des cases qui les voient toutes les deux."),
                    Say("Fais aussi l'essai avec deux colonnes, en échangeant partout lignes et colonnes."),
                ),
                why = Say("Si les deux cases prenaient chacune un de ces chiffres, on pourrait les échanger, puis réparer les deux rangées en échangeant des cases face à face. Les cases remplies, reliées en une seule chaîne, laissent toujours une façon de réparer : la grille aurait deux solutions."),
                trap = Say("Compte toutes les cases remplies des deux rangées, pas seulement les chiffres de départ. Un total de 4 ne permet aucune conclusion."),
                example = CoachExample(givens = "100720800000650000057000060026470900000000000001086540090000420000019000008047006",
                                      values = "160720800000650000057000064026475910000102600071086542790060421600019700018047396",
                                      candidates = "00008c00000c000k8kce4c8e00004d0324a4420000c48445030000440000000000000044cs4c8s00840000646484000084000000000000000k4k0044000000000c0e060000004g4g0i00000i0000000000"))
        "alignedPair" -> TacticGuide(
                idea = Say("Prends deux cases et essaie toutes leurs paires de chiffres : un chiffre dont toutes les paires sont impossibles disparaît."),
                whenToLook = Say("Quand deux cases proches sont entourées de cases à deux candidats ou de petits groupes. Un ensemble presque verrouillé, ce sont des cases d'une même zone (ligne, colonne ou bloc) avec juste un chiffre de plus que de cases."),
                spotting = listOf(
                    Say("Prends deux cases d'une même rangée de blocs, et un chiffre de la première."),
                    Say("Associe-le tour à tour à chaque candidat de la seconde."),
                    Say("Pour chaque paire, cherche une case voisine à deux candidats qui les perdrait tous les deux, ou un ensemble presque verrouillé qui perdrait deux chiffres."),
                    Say("Si toutes les paires échouent, efface le chiffre essayé."),
                ),
                why = Say("Un ensemble de N cases avec N + 1 chiffres qui en perd deux n'a plus que N - 1 chiffres : impossible de le remplir. Chaque paire qui provoque cela est donc fausse. Si le chiffre essayé ne va avec aucun candidat de la seconde case, il est faux."),
                trap = Say("Une seule paire encore possible suffit à sauver le chiffre. Et deux fois le même chiffre n'est interdit que si les deux cases se voient."),
                example = CoachExample(givens = "003000205000000080702580400000050002801403609500060000005036901040000000608004500",
                                      values = "083600205050300080702580400000050002821473659507060004275836941049005068608094520",
                                      candidates = "0900000009a000a000880018000ba32100300091000000810085148c9418810041652100000000000000000000008400830043440500000000000000000000050000230300240000000500210000000024"))
        "braidAnalysis" -> TacticGuide(
                idea = Say("Trois lignes voisines et leurs trois blocs forment une bande. Les chiffres y descendent ou y montent d'un bloc à l'autre, et on sait combien font l'un et l'autre."),
                whenToLook = Say("Quand une bande a déjà plusieurs chiffres posés et que ses lignes et ses blocs, pris un par un, ne donnent plus rien. Elle est rare et demande de la patience."),
                spotting = listOf(
                    Say("Prends trois lignes voisines, ou trois colonnes, et leurs trois blocs."),
                    Say("Pour chaque chiffre, note ses parcours possibles. Il avance si, d'un bloc au suivant, il passe à la rangée suivante. Il recule s'il passe à la précédente. Après la dernière rangée, on revient à la première."),
                    Say("Appelle N le nombre de chiffres qui avancent depuis une rangée du premier bloc. Il est le même pour les trois rangées. Chaque parcours qui avance prend N chiffres, chaque parcours qui recule en prend 3 - N."),
                    Say("Suppose un chiffre à une place, puis essaie N = 0, 1, 2 et 3."),
                    Say("Si chaque valeur donne un parcours trop plein ou impossible à remplir, efface le chiffre de cette place."),
                ),
                why = Say("Dans le bloc du milieu, chaque rangée reçoit trois chiffres : ceux qui avancent depuis une rangée et ceux qui reculent depuis une autre. Si la première en fait avancer un, la seconde en fait reculer deux, donc avancer un aussi. Le nombre est bien le même partout."),
                trap = Say("Un chiffre n'est obligé de suivre un parcours que si tous ses autres parcours sont barrés. Pour en barrer un, il suffit d'un bloc où il n'a plus de place sur la bonne rangée."),
                example = CoachExample(givens = "070009030200300008000070120060001300008000706300000000003700850000090000001803040",
                                      values = "870219630219300078036078129060901380108032796390687010903700851080190263601803947",
                                      candidates = "00000o00000000000o000000001o1o0o00000o00000o00000000002g002q000o0000000q000o000o000000000000000q0000000o000q000a00001a180000002o002o00000o000000000i00000i00000000"))
        "bivalueOddagon" -> TacticGuide(
                idea = Say("Une boucle de cinq ou sept cases ne peut pas se remplir avec deux chiffres seulement : au moins un candidat en plus est juste."),
                whenToLook = Say("Quand la même paire de candidats revient dans au moins trois cases, et que d'autres cases ont cette paire plus un chiffre. Aucune supposition sur le nombre de solutions."),
                spotting = listOf(
                    Say("Repère toutes les cases qui contiennent les deux chiffres, avec ou sans candidat en plus."),
                    Say("Relie-les en boucle fermée : chaque case voit la suivante, la dernière voit la première."),
                    Say("Compte les cases. Il en faut un nombre impair, 5 ou 7."),
                    Say("Si une seule case a des candidats en plus, efface-y les deux chiffres. Si plusieurs ont le même chiffre en plus et rien d'autre, efface-le des cases qui les voient toutes."),
                ),
                why = Say("Avec deux chiffres, deux voisines doivent toujours être différentes : on alterne. Sur une boucle impaire, la dernière case a le même chiffre que la première, alors qu'elles se voient. Au moins une case prend donc un candidat en plus."),
                trap = Say("Une boucle de quatre ou six cases se remplit très bien. Seul un nombre impair est impossible."),
                example = CoachExample(givens = "005000600000006129700009000104908000000200090502000080000000870073000200006500000",
                                      values = "925800607348756129761029058134978562687205090592060780459002876873694215216587900",
                                      candidates = "000000000d05000c000000000000000000000000000c00000c0000000000000000000000000000000d000c000d0000000d000500000d000000050500000000000000000000000000000000000000000c0c"))
        "xChain" -> TacticGuide(
                idea = Say("Pour un seul chiffre, on enchaîne des zones où il n'a que deux places : au moins un des deux bouts de la chaîne a ce chiffre."),
                whenToLook = Say("Quand gratte-ciel, cerf-volant et coloriage ne suffisent pas, pour un chiffre qui a beaucoup de zones à deux places. Une zone est une ligne, une colonne ou un bloc."),
                spotting = listOf(
                    Say("Choisis un chiffre et une zone où il n'a que deux places. Pars de l'une et suppose qu'elle est fausse : l'autre est juste."),
                    Say("Cherche une place qui voit cette case juste : elle est fausse. Il faut qu'elle soit dans une zone où le chiffre n'a que deux places."),
                    Say("Continue ainsi, et termine sur une place juste."),
                    Say("Efface le chiffre des cases qui voient le départ et l'arrivée."),
                ),
                why = Say("Dans une zone à deux places, si l'une est fausse, l'autre est juste. Entre deux cases qui se voient, si l'une est juste, l'autre est fausse. En suivant ces pas, si le départ est faux, l'arrivée est juste : au moins un des deux bouts a le chiffre."),
                trap = Say("La chaîne commence et finit par une zone à deux places. Si le dernier pas est « ces deux cases se voient », elle ne prouve rien."),
                example = CoachExample(givens = "040026080000501462600300000000005007006709300000200610058400006009000020407000001",
                                      values = "040926083003571462602300009000005297006709340000230610058400006009050024407000001",
                                      candidates = "2h000h000000210000c0c0000000000000000021000048482h2g004444091119000000000j030000410000004ga0a00o00004800004g030000008126a02400051500510024600000001600509006cg0k00"))
        "groupedXChain" -> TacticGuide(
                idea = Say("Une chaîne sur un seul chiffre où deux ou trois cases alignées d'un même bloc comptent comme une seule place."),
                whenToLook = Say("Quand une X-Chain s'arrête sur une ligne ou un bloc où le chiffre a trois places, dont deux côte à côte."),
                spotting = listOf(
                    Say("Choisis un chiffre. Dans une ligne, une colonne ou un bloc où il a trois places ou plus, cherche à les ranger en deux paquets."),
                    Say("Un paquet est une case, ou deux ou trois cases alignées dans un même bloc."),
                    Say("Suis la chaîne comme d'habitude : si un paquet n'a pas le chiffre, l'autre paquet l'a."),
                    Say("Efface le chiffre des cases qui voient toutes les cases des deux bouts."),
                ),
                why = Say("Si le chiffre n'est dans aucune case d'un paquet, il est dans l'autre, puisque les deux paquets couvrent toutes ses places dans la zone. Un paquet qui a le chiffre l'exclut des cases qui voient tout le paquet. La chaîne garantit donc qu'au moins un des deux bouts a le chiffre."),
                trap = Say("Une case n'est touchée par un paquet que si elle voit toutes ses cases. Une seule ne suffit pas."),
                example = CoachExample(givens = "980700600700000080006050007400000003007500060000002000009600050008900070000005100",
                                      values = "980700600703006980006859307400108003007594060000302000009607050008900076670085139",
                                      candidates = "00000p000705000b0q000j000a0b0000000h030b00000000000b0000900i0030002g82004707000000004200434h900h0030002g8948070f00000f004a00420n0v00000f050a000000000a0a0000000000"))
        "xyChain" -> TacticGuide(
                idea = Say("Une suite de cases à deux candidats, chacune reliée à la suivante par un chiffre commun : au moins un des deux bouts prend le même chiffre."),
                whenToLook = Say("Quand la grille a beaucoup de cases à deux candidats mais pas d'XY-Wing utile."),
                spotting = listOf(
                    Say("Pars d'une case à deux candidats, par exemple 6 et 7. Suppose qu'elle n'a pas le 7 : elle vaut 6."),
                    Say("Va vers une case à deux candidats qu'elle voit et qui contient ce 6 : elle perd le 6 et prend son autre chiffre."),
                    Say("Continue de case en case, jusqu'à une case qui vaut 7."),
                    Say("Efface le 7 des cases qui voient la première et la dernière case."),
                ),
                why = Say("Chaque case n'a que deux candidats : si elle perd l'un, elle prend l'autre. Si la première n'est pas 7, les conséquences s'enchaînent et la dernière est 7. Au moins une des deux vaut donc 7."),
                trap = Say("Le chiffre d'arrivée doit être celui que tu as refusé au départ. Finir sur un autre chiffre ne permet pas cet effacement."),
                example = CoachExample(givens = "000070800120000039007000400000020000006008007040001000000009000008140026600003540",
                                      values = "560074812124800739007012465000020094006438057045091083400009378308140926600083541",
                                      candidates = "000084840000000000000000001g1g000000c044008400000000006044053g003g110000828100000000030000220000300000120000000h031i1g00000000002g0000002g00000000a082220000000000"))
        "medusa" -> TacticGuide(
                idea = Say("Le coloriage à deux couleurs, étendu à plusieurs chiffres : on colorie des candidats, pas des cases."),
                whenToLook = Say("Quand le coloriage d'un seul chiffre s'arrête sur une case à deux candidats, qui permet de passer à l'autre chiffre."),
                spotting = listOf(
                    Say("Choisis un candidat et colorie-le en vert."),
                    Say("S'il n'a qu'une autre place dans une ligne, une colonne ou un bloc, colorie cette place en bleu. Si sa case n'a que deux candidats, colorie l'autre candidat en bleu."),
                    Say("Continue de proche en proche, en alternant vert et bleu."),
                    Say("Efface un candidat non colorié qui rencontre les deux couleurs. Si une couleur se contredit, efface-la partout."),
                ),
                why = Say("Entre deux candidats coloriés de proche en proche, exactement un est juste : une couleur est donc toute juste et l'autre toute fausse. Un candidat gêné par le vert et par le bleu est faux dans les deux cas. Une couleur qui met deux fois le même chiffre dans une zone, ou deux chiffres dans une case, ou qui vide une case, est fausse."),
                trap = Say("Une même case peut porter les deux couleurs, sur deux chiffres différents. C'est normal, et ses autres candidats sont alors à effacer."),
                example = CoachExample(givens = "003407000090008000000051020000106072002000003040900180000010050600009007028703000",
                                      values = "203497000090008000000051020000106072002800003040900180000010050600589207528703000",
                                      candidates = "005h000000005g115h29003p1612002s1d1p687038140000fc0088c44k8g000c008o0000a1310000280o9o980024003g00260i00001gac24a812000a540058000509000000000c00000000001800989989"))
        "mWing" -> TacticGuide(
                idea = Say("Une case à deux candidats et deux zones où un chiffre n'a que deux places. Au bout, on retrouve le même chiffre qu'au départ : au moins un des deux bouts est juste."),
                whenToLook = Say("Quand un W-Wing échoue parce que la seconde case a plus de deux candidats. Regarde si le chiffre voulu n'a que deux places dans une autre zone."),
                spotting = listOf(
                    Say("Prends une case à deux candidats, par exemple 4 et 6. Le 6 sera le chiffre des deux bouts."),
                    Say("Trouve une ligne, une colonne ou un bloc où le 4 n'a que deux places, dont une vue par cette case."),
                    Say("Dans l'autre place du 4, vérifie que le 6 est possible."),
                    Say("Trouve une zone où ce 6 n'a que deux places. La seconde place est l'autre bout."),
                    Say("Efface le 6 des cases qui voient la case de départ et ce bout."),
                ),
                why = Say("Si la case de départ n'est pas 6, elle vaut 4. Le 4 passe alors à son autre place, qui ne peut plus être 6. Le 6 de la dernière zone est donc à l'autre bout. L'un des deux bouts au moins est 6."),
                trap = Say("La case où l'on change de chiffre peut avoir d'autres candidats, ce n'est pas gênant. En revanche, les deux zones doivent avoir exactement deux places."),
                example = CoachExample(givens = "000007005063012780091500006040000000006020038000000560005600000030000040100043000",
                                      values = "004067005563012780791500026340056000956720038010009560405600003630005040100043650",
                                      candidates = "4242008400008581000000008800000000880000000044480c000000006241000082a0230000000000090900004200620c440000002a00620000e041c3a1000000c243e000c200a30062c24200000000a2"))
        "sWing" -> TacticGuide(
                idea = Say("Au milieu, une case à deux candidats. Chacun de ses deux chiffres part vers une zone où il n'a que deux places. Au moins un des deux bouts est juste."),
                whenToLook = Say("Quand une case à deux candidats voit, pour chacun de ses chiffres, une place d'une zone où ce chiffre n'en a que deux."),
                spotting = listOf(
                    Say("Prends une case à deux candidats, par exemple 1 et 5."),
                    Say("Trouve une zone où le 1 n'a que deux places, dont une vue par cette case. L'autre place est le premier bout."),
                    Say("Fais la même chose avec le 5, dans une autre zone : l'autre place du 5 est le second bout."),
                    Say("Si les deux bouts se voient, efface le 5 du premier bout et le 1 du second."),
                ),
                why = Say("Si le premier bout n'est pas 1, le 1 est à la place vue par la case du milieu. Celle-ci vaut donc 5, et le 5 doit aller à l'autre place de sa zone, le second bout. Donc le premier bout est 1, ou le second est 5. Un bout qui prendrait le chiffre de l'autre rendrait les deux faux."),
                trap = Say("Les deux bouts n'ont pas le même chiffre. On n'efface donc rien dans une case qui les voit tous les deux : seulement dans les bouts eux-mêmes."),
                example = CoachExample(givens = "000020900000600005004007000070500800000032040490000200003000002900370000500006709",
                                      values = "037025900209603075054097320372504890000932047490700203703059002920370000500206739",
                                      candidates = "51000049000000515900410000490009000051000041000000005100000000110000001141515h0000001h000000001h005141001h000019004900001141000000510000411p5h48004941004900000000"))
        "hWing" -> TacticGuide(
                idea = Say("Une case à deux candidats à un bout, une zone où un chiffre n'a que deux places à l'autre bout, et un seul appui entre les deux. Au moins un des deux bouts est juste."),
                whenToLook = Say("Quand tu suis une case à deux candidats comme pour un M-Wing ou un XY-Wing, mais que l'arrivée se fait dans une zone et sur un autre chiffre."),
                spotting = listOf(
                    Say("Prends une case à deux candidats, par exemple 4 et 5. Le 5 est le premier bout : suppose qu'il est faux, la case vaut 4."),
                    Say("Suis le 4 vers une case qu'elle voit. Si cette case n'a que deux candidats, elle prend l'autre. Si elle est dans une zone où le 4 n'a que deux places, le 4 passe à la seconde."),
                    Say("Termine par une zone où un chiffre, par exemple le 9, n'a que deux places, dont une vient d'être exclue. L'autre place est le second bout."),
                    Say("Si la case du second bout voit celle du départ, efface-y le 5. Avec le même chiffre aux deux bouts, efface-le des cases qui les voient tous les deux."),
                ),
                why = Say("Chaque pas est forcé : si le 5 du départ est faux, le 9 de l'arrivée est vrai. Au moins un des deux est donc vrai. Un 5 dans la case d'arrivée exclurait les deux à la fois : il est faux."),
                trap = Say("H vient de « hybride », et les auteurs n'appellent pas tous H-Wing la même forme. Ici, c'est toute aile avec une case à deux candidats à un bout, une zone à l'autre, qui n'est pas un M-Wing."),
                example = CoachExample(givens = "508300000020000001040065000000000007390000060000610803400090000005100908930000700",
                                      values = "508321009023000001149065302816000007390000160250610803481090006005100908932006710",
                                      candidates = "003000000000182800300000e868e81g6g000000006000000060000000008o0s8e0q8a000000286a6o6a00000o0000280000a80088000000002i00240i0k00303000002c2e000e000000004o4o0000000o"))
        "lWing" -> TacticGuide(
                idea = Say("Trois zones à la suite, chacune avec un chiffre qui n'a que deux places. Aucune case à deux candidats n'est nécessaire. Au moins un des deux bouts est juste."),
                whenToLook = Say("Quand il y a peu de cases à deux candidats, mais plusieurs chiffres qui n'ont que deux places dans une ligne, une colonne ou un bloc."),
                spotting = listOf(
                    Say("Note les chiffres qui n'ont que deux places dans une zone. Prends-en un, par exemple le 1 : une de ses places est le premier bout."),
                    Say("Dans son autre place, cherche un second chiffre, par exemple le 9, qui n'a lui aussi que deux places dans une zone."),
                    Say("Va à l'autre place du 9 et cherche un troisième appui, par exemple le 6 avec deux places. Sa dernière place est le second bout."),
                    Say("Si les deux bouts se voient, efface le 6 du premier bout et le 1 du second. Avec le même chiffre aux deux bouts, efface-le des cases qui les voient tous les deux."),
                ),
                why = Say("Si le premier bout n'est pas 1, le 1 va à son autre place et prend cette case. Le 9 qui s'y trouvait va à son autre place, et le 6 est chassé vers le second bout. Donc le premier bout est 1, ou le second est 6."),
                trap = Say("On peut aussi rester sur le même chiffre pendant deux appuis, en passant par deux cases qui se voient. Mais avec un seul chiffre du début à la fin, c'est une X-Chain."),
                example = CoachExample(givens = "000500900901000680040000020000001009007050060000800500069420800480006000200000070",
                                      values = "000500900901000680040000020000001009097054068000800500769423851485006090213985476",
                                      candidates = "542652003d62000d2c002m00262c2200002s5k005035b5e025002k5k0m5a363400260c0005000006000007000015061a00b4a2000d2e000000000000000000000000212100060006000000000000000000"))
        "aic" -> TacticGuide(
                idea = Say("Une chaîne de « si celui-ci est faux, celui-là est juste », qui passe librement d'un chiffre à l'autre : au moins un de ses deux bouts est juste."),
                whenToLook = Say("Quand les motifs courts sont épuisés. C'est la méthode générale : ailes, gratte-ciel et X-Chain en sont des cas particuliers. AIC veut dire chaîne d'inférences alternées."),
                spotting = listOf(
                    Say("Suppose qu'un candidat est faux. Cherche ce que cela rend juste : l'autre place du chiffre dans une zone à deux places, ou l'autre candidat d'une case à deux candidats."),
                    Say("Cherche ce que ce candidat juste rend faux : les autres candidats de sa case, ou le même chiffre dans une case qu'il voit."),
                    Say("Alterne ces deux pas et finis sur un candidat juste."),
                    Say("Efface tout candidat qui serait impossible avec l'un et avec l'autre bout."),
                ),
                why = Say("Chaque pas est une conséquence certaine. Si le départ est faux, l'arrivée est juste : au moins un des deux bouts est donc juste. Un candidat exclu par chacun des deux bouts est faux dans tous les cas."),
                trap = Say("Les deux bouts peuvent être justes ensemble. La chaîne dit « au moins un », pas « un seul », sauf si elle se referme en boucle."),
                example = CoachExample(givens = "000703000400800005007000006006028700040000200000056030010007000020100080500090600",
                                      values = "251763090469812375007549126106028750045071260702056031913687542624135987578294613",
                                      candidates = "0000000000004800480000000000000000004444000000000000000084008c00000000884400008400000000c000c000880000480000000000000000000000000000000000000000000000000000000000"))
        "groupedAIC" -> TacticGuide(
                idea = Say("Une chaîne d'inférences où un maillon peut être un paquet de deux ou trois cases alignées dans un bloc."),
                whenToLook = Say("Quand une chaîne normale bloque parce qu'un chiffre a trois places dans une zone (ligne, colonne ou bloc), dont deux côte à côte dans un bloc."),
                spotting = listOf(
                    Say("Commence une chaîne comme d'habitude : ce candidat est faux, donc celui-ci est juste."),
                    Say("Quand un chiffre a trois places ou plus dans une zone, regarde si elles forment deux paquets, chacun aligné dans un seul bloc."),
                    Say("Si un paquet est exclu, l'autre a le chiffre. S'il a le chiffre, toute case qui voit le paquet entier le perd."),
                    Say("Efface ce que les deux bouts de la chaîne excluent tous les deux."),
                ),
                why = Say("« Le chiffre est dans ce paquet » est une affirmation juste ou fausse, comme pour une seule case. Les deux pas de la chaîne restent donc des conséquences certaines, et au moins un des deux bouts est juste."),
                trap = Say("Un paquet n'exclut une case que si elle voit toutes les cases du paquet. Vérifie-le à chaque pas."),
                example = CoachExample(givens = "980700600750060000006000000405080900030004020000500004070002001008050700000007030",
                                      values = "980700603753060000106000000405083900030004020000500304070002001008050700000007030",
                                      candidates = "00000a000a0h000h000000008a00410b89c2000a0084864g4a6ge00013000300000031305000a191a1004h005g5292230023900041001k0088500c004od8000699000d00900018121i1b8bd889004q00dg"))
        "alsXYWing" -> TacticGuide(
                idea = Say("Trois groupes de cases qui ont chacun un chiffre de trop, reliés l'un à l'autre : au moins un des deux groupes des bouts contient un certain chiffre."),
                whenToLook = Say("Quand un ALS-XZ échoue parce que les deux ensembles ne se touchent pas : un troisième peut faire le pont. Un ensemble presque verrouillé, ce sont des cases d'une même zone (ligne, colonne ou bloc) avec juste un chiffre de plus que de cases."),
                spotting = listOf(
                    Say("Choisis un ensemble du milieu. Une case à deux candidats en est déjà un."),
                    Say("Trouve un premier ensemble relié à lui par un chiffre dont toutes les places se voient d'un ensemble à l'autre."),
                    Say("Trouve un second ensemble relié au milieu de la même façon, par un autre chiffre."),
                    Say("Cherche un chiffre commun aux deux ensembles des bouts, et efface-le des cases qui voient toutes ses places dans ces deux ensembles."),
                ),
                why = Say("Un ensemble qui perd un chiffre contient tous les autres. Si le premier n'a pas le chiffre cherché, il a son lien ; le milieu perd ce lien et garde l'autre ; le second ensemble perd celui-là et contient le chiffre cherché. Au moins un des deux bouts l'a donc."),
                trap = Say("Les deux liens doivent être deux chiffres différents. Avec le même chiffre des deux côtés, le milieu ne transmet rien."),
                example = CoachExample(givens = "800091003002000000000060205050030078010970000700402000064000050100004800000009000",
                                      values = "805291003602040000001060205259136478410970000706402000064000050100004800500009004",
                                      candidates = "00280000000030180000a4006k006ka1c1a184ac0060006400c80000000000000000000000004400004g1k1612004400004g008l8581840000644364a500230086243k0i000094b0004264340300351700"))
        "alignedTriple" -> TacticGuide(
                idea = Say("Mets un chiffre dans une case et essaie tous les candidats de deux cases proches. Si aucun couple ne marche, le chiffre est faux."),
                whenToLook = Say("Quand l'exclusion par paire échoue de peu : une seconde case garde un ou deux candidats. Cherche une troisième case dans la même bande, entourée de petits groupes de cases."),
                spotting = listOf(
                    Say("Choisis trois cases dans trois lignes voisines, ou dans trois colonnes voisines, et un candidat de la première."),
                    Say("Barre dans les deux autres ce que ce candidat interdit à lui seul."),
                    Say("Essaie ensemble les candidats qui restent, un couple après l'autre."),
                    Say("Pour chaque couple, cherche des cases d'une même zone qui n'auraient plus assez de chiffres pour se remplir."),
                    Say("Si tous les couples échouent, efface le candidat de départ."),
                ),
                why = Say("La solution met un chiffre dans chacune des trois cases. Si le candidat de départ était juste, au moins un couple marcherait. Aucun ne marche : il est donc faux."),
                trap = Say("Un groupe ne perd un chiffre que si la case qui le prend voit toutes ses places dans le groupe. Une seule place non vue, et le groupe garde ce chiffre."),
                example = CoachExample(givens = "070030008250800009900002000000000020000501000010049800500003400084000102061000000",
                                      values = "176934258253810049948052010490300021832501004610249800529103400084095102061420000",
                                      candidates = "00000000000000000000000000003030000000000030000034003400002g0070703g0000000000003000b0b00000002g00000000242k000000007000007030240000300000003400240000000060ake42k"))
        "alsWWing" -> TacticGuide(
                idea = Say("Un W-Wing où une des deux cases jumelles, ou les deux, est un groupe de cases avec juste un chiffre de trop. Au moins un des deux groupes contient le chiffre cherché."),
                whenToLook = Say("Quand un W-Wing échoue parce qu'il manque la seconde case jumelle. Cherche alors un petit groupe d'une même zone (ligne, colonne ou bloc) qui contient les deux mêmes chiffres."),
                spotting = listOf(
                    Say("Trouve un groupe avec un chiffre de plus que de cases, par exemple deux cases avec 4, 5 et 9. Une case à deux candidats en est déjà un."),
                    Say("Trouve un second groupe qui a deux chiffres en commun avec lui, par exemple 4 et 9."),
                    Say("Cherche une zone où le 9 n'a que deux places, ou deux paquets de places. L'une doit voir tous les 9 du premier groupe, l'autre tous les 9 du second."),
                    Say("Efface le 4 des cases qui voient tous les 4 des deux groupes."),
                ),
                why = Say("Le 9 de la zone est d'un côté ou de l'autre. Le groupe qui le voit perd le 9. Il lui reste juste autant de chiffres que de cases : il les utilise tous, donc le 4 aussi. Au moins un des deux groupes contient le 4."),
                trap = Say("Le pont doit voir toutes les places de son chiffre dans le groupe. S'il en manque une, le groupe peut encore avoir ce chiffre et la conclusion tombe."),
                example = CoachExample(givens = "009600002300050094205000000578000000000087000000000006000030720080095060000140000",
                                      values = "809670502307258094205019087578060209620987045490520876954836721182795463736142958",
                                      candidates = "00090000000c0005000011000000001100000018000c00001400000000000c000d000500000005000000050000000005000005000000000000000000000000000000000000000000000000000000000000"))
        "alsChain" -> TacticGuide(
                idea = Say("Une suite de quatre groupes ou plus qui ont chacun un chiffre de trop : si le premier n'a pas un chiffre, le dernier l'a."),
                whenToLook = Say("Quand trois ensembles ne suffisent pas à relier deux endroits. Un ensemble presque verrouillé, ce sont des cases d'une même zone (ligne, colonne ou bloc) avec juste un chiffre de plus que de cases."),
                spotting = listOf(
                    Say("Pars d'un ensemble et choisis le chiffre à effacer ailleurs, par exemple 3. Suppose que l'ensemble ne l'a pas : il a donc tous ses autres chiffres."),
                    Say("Prends un de ces chiffres. Cherche un ensemble voisin dont toutes les places de ce chiffre sont exclues par le premier."),
                    Say("Cet ensemble perd un chiffre, donc il a tous les autres. Recommence depuis lui."),
                    Say("Arrête-toi quand un ensemble contient forcément le 3, puis efface le 3 des cases qui voient toutes ses places aux deux bouts."),
                ),
                why = Say("Un ensemble qui perd un chiffre garde autant de chiffres que de cases, il les utilise donc tous. L'effet passe d'ensemble en ensemble : si le premier n'a pas le chiffre, le dernier l'a. Au moins un des deux l'a."),
                trap = Say("D'un ensemble au suivant, on doit entrer par un chiffre et sortir par un autre. Note ces deux chiffres pour chaque ensemble."),
                example = CoachExample(givens = "000049003080000010109008260020000801806000020500000000071600090000032006000000700",
                                      values = "060149583080000010109008260020000801806000025500000600071600090008732106600000700",
                                      candidates = "2200220000000000000c000s0m323k8800a8000s000k2g00000028a4002c8s9g1k002c00008d008c21258c000000812c42420d0024880e0000004g0o0c0042888o00000000000o00000s0mc8c109000s42"))
        "alsAIC" -> TacticGuide(
                idea = Say("Une chaîne d'inférences qui traverse un groupe de cases avec un chiffre de trop, comme si c'était un seul maillon."),
                whenToLook = Say("Quand une chaîne arrive sur une case à trois candidats et s'arrête : ses voisines peuvent former avec elle un groupe qui la prolonge. Un ensemble presque verrouillé, ce sont des cases d'une même zone (ligne, colonne ou bloc) avec juste un chiffre de plus que de cases."),
                spotting = listOf(
                    Say("Suis une chaîne : ce candidat est faux, donc celui-ci est juste, donc celui-là est faux."),
                    Say("Quand elle rend faux un chiffre partout dans un ensemble presque verrouillé, cet ensemble contient tous ses autres chiffres."),
                    Say("Repars avec un de ces chiffres : il est exclu des cases qui voient toutes ses places dans l'ensemble."),
                    Say("Efface ce que les deux bouts de la chaîne excluent tous les deux."),
                ),
                why = Say("N cases avec N + 1 chiffres qui en perdent un utilisent forcément les N autres. C'est une conséquence certaine, comme « il ne reste que cette place ». La chaîne prouve donc toujours qu'au moins un de ses deux bouts est juste."),
                trap = Say("Le chiffre qui entre doit être exclu de toutes les cases de l'ensemble où il est possible. S'il y garde une place, l'ensemble ne dit plus rien."),
                example = CoachExample(givens = "800000269000000000020030050500860010600000597030000000084070005709450800000002000",
                                      values = "803000269000200000020030050590860010608320597030000000284070035709453820300082000",
                                      candidates = "002h002h092p000000893p1h00815g2d6844880011b000502900490000220000280c000e000900000009000000090022ag89ao18485a000000910091910000001100000000000011001h1h910000b92819"))
        "rectangleAIC" -> TacticGuide(
                idea = Say("Une chaîne qui passe par un rectangle de quatre cases : il ne peut pas contenir seulement deux chiffres, donc si un candidat en plus est faux, l'autre est juste."),
                whenToLook = Say("Quand un rectangle à deux chiffres a exactement deux chiffres en plus et qu'aucun type de rectangle unique ne marche. Seulement si la grille a une seule solution."),
                spotting = listOf(
                    Say("Repère un rectangle sur deux lignes, deux colonnes et deux blocs, dont les quatre cases ont les deux mêmes chiffres, par exemple 4 et 5."),
                    Say("Vérifie qu'il n'y a que deux chiffres en plus dans tout le rectangle, par exemple 1 et 7."),
                    Say("Suis une chaîne qui rend le 1 faux partout dans le rectangle : alors le 7 est juste dans une de ses cases."),
                    Say("Efface ce que le départ et l'arrivée excluent tous les deux."),
                ),
                why = Say("Avec 4 et 5 seulement, on pourrait échanger ces deux chiffres et la grille aurait deux solutions. Au moins un des chiffres en plus est donc juste. La chaîne en déduit qu'au moins un de ses deux bouts est juste."),
                trap = Say("Avec trois chiffres en plus, le 1 faux ne rend pas le 7 juste. Il en faut exactement deux."),
                example = CoachExample(givens = "000060071700002004003817500004080050020600708800029003007036005062108000930200000",
                                      values = "000460071700092004003817500004080050320600708800029003007936005062108000930200000",
                                      candidates = "0ic0cg00000k860000000h110k00005454001a880000000000929211a00024000592009200008g000o0p008100002g112g00001919000949000000004a42000o0000002o008c8ca000004g002o0o115930"))
        "frankenSwordfish" -> TacticGuide(
                idea = Say("Un X-Wing ou un Swordfish où un bloc remplace une des lignes ou des colonnes."),
                whenToLook = Say("Quand un chiffre a peu de places dans un bloc et qu'un poisson classique échoue à cause de lui. Un poisson, c'est autant de zones de départ que de zones d'arrivée, pour un seul chiffre."),
                spotting = listOf(
                    Say("Choisis un chiffre et deux ou trois zones de départ, des lignes et des blocs, sans place commune entre elles. Fais aussi l'essai avec des colonnes et des blocs."),
                    Say("Cherche autant de zones d'arrivée, des colonnes et des blocs, qui contiennent toutes ces places."),
                    Say("Si quelques places dépassent, elles forment la nageoire."),
                    Say("Efface le chiffre des autres cases des zones d'arrivée. Avec une nageoire, garde seulement les cases qui voient toutes ses places."),
                ),
                why = Say("Chaque zone de départ doit recevoir le chiffre, et sans place commune cela fait autant d'exemplaires que de zones. Chaque zone d'arrivée n'en accepte qu'un : si la nageoire est vide, chacune a le sien et le reste le perd. Si le chiffre est dans la nageoire, les cases qui la voient toute le perdent aussi."),
                trap = Say("Deux zones de départ ne doivent partager aucune place du chiffre. Sinon un seul exemplaire pourrait servir aux deux et le compte est faux."),
                example = CoachExample(givens = "740058900908607500065940700087005000609800000450090000806000400000000003000080601",
                                      values = "740058900908607500065940700087405000609870000450090000806000400000000003000080601",
                                      candidates = "000007070000001712000700000300000f0a070000000007004742070000001400079290000700000007070o0o00000707001647607200a7002n078700aiai0ja30b2j119a42ei000ma60e2m008e00ai00"))
        "mutantFish" -> TacticGuide(
                idea = Say("Un poisson où lignes, colonnes et blocs se mélangent librement : autant de zones de départ que de zones d'arrivée, pour un seul chiffre."),
                whenToLook = Say("Après le poisson Franken, sur une grille extrême, quand on peut trier les places d'un chiffre. Une chaîne donne parfois la même chose plus vite."),
                spotting = listOf(
                    Say("Choisis un chiffre. Cherche deux ou trois zones où il a peu de places et qui n'en partagent aucune : une ligne et une colonne conviennent ensemble."),
                    Say("Barre leurs places avec le même nombre d'autres zones, de n'importe quel genre."),
                    Say("Une ou deux places peuvent rester hors des zones d'arrivée : c'est la nageoire."),
                    Say("Efface le chiffre des autres cases des zones qui barrent. Avec une nageoire, seulement si elles voient toutes ses places."),
                ),
                why = Say("Les zones de départ, sans place commune, demandent chacune un exemplaire différent. Les zones d'arrivée, en même nombre, n'en acceptent qu'un chacune : sans nageoire elles sont toutes servies, et leurs autres cases perdent le chiffre. Si le chiffre est dans la nageoire, les cases qui la voient toute le perdent."),
                trap = Say("Si une ligne et une colonne de départ se croisent sur une place du chiffre, le motif est faux. Leur croisement doit être rempli ou sans ce candidat."),
                example = CoachExample(givens = "000000001000002030004015000000034600047008010603107800078000106300080074406701380",
                                      values = "000000001000002030004015008000034607047008013603107840078000106300080074406701380",
                                      candidates = "6i448idcb894ao120061518g58380028008ga21600940000a012004jcj8j8i0000008g008i00009i9i008i0000008i00008i000000828i00008u0q84008g00008j8j9i00900i0000008i00008i0000008i"))
        "frankenJellyfish" -> TacticGuide(
                idea = Say("Quatre zones de départ pour un chiffre, avec des blocs parmi les lignes ou les colonnes, et quatre zones d'arrivée qui couvrent presque toutes leurs places."),
                whenToLook = Say("Très tard, quand les poissons plus petits et les chaînes à un chiffre ne donnent rien. Il montre un motif là où il faudrait sinon compter toutes les façons de placer le chiffre."),
                spotting = listOf(
                    Say("Choisis un chiffre et quatre zones de départ où il a peu de places : des lignes et des blocs, ou des colonnes et des blocs."),
                    Say("Cherche quatre zones d'arrivée de l'autre sens, blocs compris, qui couvrent presque toutes ces places."),
                    Say("Note la nageoire : les places non couvertes, et toute place commune à deux zones de départ."),
                    Say("Vise une case d'une zone d'arrivée, hors des zones de départ, qui voit toute la nageoire. Suppose que le chiffre y est."),
                    Say("Compte les zones de départ une par une. Si leurs places restantes tiennent dans les trois autres zones d'arrivée, efface le chiffre de la case visée."),
                ),
                why = Say("Le chiffre dans la case visée occupe une zone d'arrivée et vide la nageoire. Les quatre zones de départ attendent encore chacune le leur, mais il ne reste que trois zones d'arrivée, qui n'en acceptent qu'un chacune. Il manque une place."),
                trap = Say("Deux zones de départ peuvent se croiser sur une place du chiffre. Cette place servirait aux deux à la fois : compte-la toujours dans la nageoire, même si une zone d'arrivée la contient."),
                example = CoachExample(givens = "100000560209030000007010000003800000070300910600070030001060300000000008000908006",
                                      values = "134080569209030781807019003013890607078306910692071830981060300706153098305908176",
                                      candidates = "000000220022000000001g001o000o000000001g001q00000a0a000o000000000q000q000o0000000a0000000q0000000o000000000o0000002a002a000q0q000a000000000a0000000a00000a00000000"))
        "mutantJellyfish" -> TacticGuide(
                idea = Say("Le même compte que le Jellyfish Franken, mais avec des lignes et des colonnes mêlées du même côté : quatre zones de départ, quatre zones d'arrivée, un seul chiffre."),
                whenToLook = Say("Juste après le Jellyfish Franken, et rarement. On le repère difficilement à l'œil : c'est surtout le Coach qui le montre."),
                spotting = listOf(
                    Say("Choisis un chiffre et quatre zones où il a peu de places, de n'importe quel genre."),
                    Say("Couvre ces places avec quatre autres zones, elles aussi de n'importe quel genre."),
                    Say("Note la nageoire : les places non couvertes, et toute place commune à deux zones de départ."),
                    Say("Vise une case d'une zone d'arrivée, hors des zones de départ, qui voit toute la nageoire."),
                    Say("Suppose que le chiffre y est, puis compte les zones de départ une par une : il ne leur reste que trois zones d'arrivée."),
                ),
                why = Say("Le genre des zones ne compte pas. Chaque zone de départ demande un exemplaire du chiffre, chaque zone d'arrivée n'en accepte qu'un. Si la case visée en prend une, quatre exemplaires doivent tenir dans trois zones : c'est impossible."),
                trap = Say("Une ligne et une colonne de départ se croisent toujours. Si le chiffre est possible à leur croisement, cette place fait partie de la nageoire et la case visée doit la voir."),
                example = CoachExample(givens = "000000600030800002400530000000400030500910020800000100006350000000000310000020085",
                                      values = "058102603631807052400536801100468530560913028803275160086351200205780316310620085",
                                      candidates = "a0000000880000a80000000000880088000000228200000000a0000022820000000000a0000028000000280000008800000000000088a00000000000008828008800000088000000000028000088a00000"))
        "digitTemplates" -> TacticGuide(
                idea = Say("Un gabarit est une façon complète de placer un chiffre dans la grille : une case par ligne, par colonne et par bloc. Une place qui n'est dans aucun gabarit est fausse. Une place qui est dans tous est juste."),
                whenToLook = Say("Tard, quand aucun autre motif à un chiffre ne donne rien. C'est une vue d'ensemble : le Coach compte tous les gabarits, ce que personne ne fait à la main."),
                spotting = listOf(
                    Say("Choisis un chiffre qui a peu de places, et ne regarde que lui."),
                    Say("Prends une place qui te semble gênante et suppose que le chiffre y est."),
                    Say("Barre toutes les places qu'elle voit. Dès qu'une zone n'a plus qu'une place, mets-y le chiffre et recommence."),
                    Say("Si une zone n'a plus aucune place, ta supposition est fausse : efface le chiffre de cette case."),
                    Say("Si chaque zone garde plusieurs places, prends-en une et essaie toutes ses places. La supposition n'est fausse que si elles échouent toutes."),
                ),
                why = Say("Dans la solution, les neuf cases d'un même chiffre forment un gabarit. Une place hors de tous les gabarits ne peut donc pas être la bonne. C'est tout ce qu'un chiffre seul peut apprendre : X-Wing, coloriage et X-Chain en sont des cas plus faciles à voir."),
                trap = Say("Arriver sans blocage au bout d'une supposition ne prouve rien : la place reste seulement possible. Seule une zone sans aucune place permet d'effacer."),
                example = CoachExample(givens = "000002300040000005009350046086000000290000500050060004000090080008400021400001000",
                                      values = "070042308040018075809357046086574002294183567750269804000796483968435721437821659",
                                      candidates = "1h000h9000000081001400069000008200000003000000000300000500000000008185000000000000000000000000050000000005000h030j000000000000000000000000000000000000000000000000"))
        "tridagon" -> TacticGuide(
                idea = Say("Douze cases dans quatre blocs ne peuvent pas se remplir avec trois chiffres seulement : au moins un candidat en plus est juste."),
                whenToLook = Say("Sur une grille extrême, quand les trois mêmes chiffres manquent dans quatre blocs placés en rectangle."),
                spotting = listOf(
                    Say("Repère quatre blocs en rectangle, et dans chacun trois cases vides : une par ligne et une par colonne, avec les trois mêmes chiffres."),
                    Say("Vérifie le sens. Dans chaque bloc, note la colonne de la case de haut en bas. 1-2-3, 2-3-1 et 3-1-2 sont un sens, 1-3-2, 2-1-3 et 3-2-1 l'autre. Il faut trois blocs dans un sens et un dans l'autre."),
                    Say("Repère les cases qui ont un candidat en plus."),
                    Say("S'il n'y en a qu'une, efface-y les trois chiffres. Si elles ont toutes le même candidat en plus, efface-le des cases qui les voient toutes."),
                ),
                why = Say("On a essayé tous les remplissages : avec trois blocs dans un sens et un dans l'autre, trois chiffres donnent toujours deux chiffres égaux sur une même ligne ou colonne. Au moins un candidat en plus est donc juste. Cela ne suppose pas que la solution soit unique."),
                trap = Say("Avec deux blocs dans chaque sens, ou quatre dans le même, les douze cases se remplissent très bien. Vérifie le sens avant d'effacer."),
                example = CoachExample(givens = "000000001000002430004015060000034600047008010603127840078040106300080074406701380",
                                      values = "000400001000002430004015060000034607047008013603127840078040106310080074406701380",
                                      candidates = "eg568i00b094ai8i00ah1g8hd0b0000000cga20600c40000a200c2cj428j8g0000008i008i00009g9g008i0000008g0000000000008g8i00008m0084008i0000008i9i00908g0000008i00008g00000082"))
        "threeDigitPattern" -> TacticGuide(
                idea = Say("Certains groupes de cases ne peuvent pas se remplir avec trois chiffres seulement, même si aucune zone n'en contient plus de trois. Si un tel groupe n'a que ces trois chiffres et quelques candidats en plus, l'un de ces candidats est vrai."),
                whenToLook = Say("Sur une grille très difficile, quand les trois mêmes chiffres reviennent seuls dans au moins sept cases réparties sur plusieurs blocs. Aucune supposition sur le nombre de solutions."),
                spotting = listOf(
                    Say("Choisis trois chiffres. Entoure les cases vides qui n'ont pas d'autre candidat qu'eux."),
                    Say("Ajoute une ou deux cases qui ont ces chiffres et des candidats en plus. Mets ces candidats de côté."),
                    Say("Essaie de remplir le groupe avec les trois chiffres. Commence par une zone où il a trois cases, ou par une case à deux candidats."),
                    Say("Suis tout ce qui est forcé. S'il reste un choix, essaie chaque chiffre. Si tout échoue, le groupe est un motif impossible."),
                    Say("Une seule case a des candidats en plus : efface-y les trois chiffres. Deux cases ont le même candidat en plus : efface-le des cases qui les voient toutes les deux."),
                ),
                why = Say("Si aucun candidat en plus n'était vrai, chaque case du groupe prendrait un des trois chiffres. Tu viens de voir que tous les essais échouent. Au moins un candidat en plus est donc vrai."),
                trap = Say("Il faut mener chaque essai jusqu'à une impossibilité. Si un seul essai remplit le groupe, le motif n'existe pas. Avec deux candidats en plus, on sait qu'au moins un est vrai, pas lequel, et ils peuvent l'être tous les deux."),
                example = CoachExample(givens = "023065089900004005500900000600300018380590002000086300230000006807020003096053820",
                                      values = "023065089900004005500900000600300018380590002000086300230000006807620003096053820",
                                      candidates = "2900002100002900000031416325003334000039490025633b3c29002o8q002822ao0000000009000021383800292p8r2b000000ao2800000p6929e1apao00000p000000818p8o00090000290000000029"))
        "skLoop" -> TacticGuide(
                idea = Say("Huit petits groupes de cases forment un anneau autour d'un rectangle et se partagent juste assez de chiffres : tous ces chiffres sont pris là. On l'appelle aussi Domino Loop ou Virus Loop."),
                whenToLook = Say("Sur une grille extrême, quand quatre chiffres posés sont aux coins d'un rectangle sur quatre blocs, et que leurs voisines ont trois ou quatre candidats."),
                spotting = listOf(
                    Say("Prends quatre cases en rectangle sur quatre blocs. Dans chaque bloc, regarde les deux voisines du coin sur sa ligne et les deux sur sa colonne : cela fait huit groupes en anneau."),
                    Say("Deux groupes qui se suivent sont sur la même ligne, la même colonne ou dans le même bloc. Note les chiffres que chacun partage avec le suivant : chaque candidat d'un groupe doit servir d'un côté ou de l'autre."),
                    Say("Additionne ces chiffres sur les huit passages, en recomptant un chiffre à chaque passage où il sert."),
                    Say("Si le total égale le nombre de cases vides de l'anneau, efface les chiffres de chaque passage du reste de sa ligne, de sa colonne ou de son bloc."),
                ),
                why = Say("Dans un passage, les cases sont dans la même zone : chaque chiffre y sert une fois au plus. Le total est donc le plus grand nombre de cases que l'on peut remplir, et il est égal au nombre de cases vides. Chaque chiffre sert donc dans chacun de ses passages, et il est exclu du reste de la zone."),
                trap = Say("Le total compte des emplacements, pas des chiffres différents : le même chiffre peut être compté dans deux passages. Un seul de trop et rien n'est prouvé."),
                example = CoachExample(givens = "005000000670500000890000705008700500000004030000030002009640800080915040004002001",
                                      values = "005000000670500000890400705008700500000054030000030002009640850080915240004002001",
                                      candidates = "0d0d004772f595d3d000000700c2c50d43cc0000070012150013008f0c00009291009198a31331430000910060ap1o314100d19960000303000000240000242400340000000000302g1g0044600094b000"))
        "exocet" -> TacticGuide(
                idea = Say("Deux cases d'un bloc, la base, et deux cases dans les blocs voisins, les cibles : les cibles prennent exactement les deux chiffres de la base."),
                whenToLook = Say("Sur une grille qui résiste à tout, quand deux cases alignées d'un bloc n'ont que trois ou quatre candidats en tout."),
                spotting = listOf(
                    Say("La base : deux cases vides d'un bloc, sur la même rangée (ligne ou colonne), avec trois ou quatre candidats en tout."),
                    Say("Les cibles : une case dans chacun des deux autres blocs de la bande (les trois blocs alignés que la rangée traverse), sur les deux autres rangées, une par rangée. À côté de chaque cible, dans sa file (la direction qui coupe la rangée), la case de l'autre rangée est sa compagne : elle ne doit avoir aucun chiffre de la base."),
                    Say("Prends trois files : celles des deux cibles et celle de la troisième case de la base. Hors de la bande, les places de chaque chiffre de la base y tiennent dans deux rangées, ou dans une rangée et une file."),
                    Say("Si tout est vérifié, efface des cibles les chiffres absents de la base."),
                ),
                why = Say("Un chiffre juste de la base doit apparaître dans chacune des trois files. Hors de la bande il peut y être au plus deux fois, et dans la bande les cibles sont sa seule place : il occupe donc au moins une cible. Les deux chiffres de la base occupent ainsi les deux cibles, une chacun."),
                trap = Say("Oublier les compagnes est l'erreur classique. Si l'une d'elles peut avoir un chiffre de la base, il peut éviter les cibles et tout s'effondre."),
                example = CoachExample(givens = "980700600000095040000000009600300000030082000002070300400000010060200700001000005",
                                      values = "980703600000095040000000009608300000030082000002070380400000010060200700001000405",
                                      candidates = "00000o000b00000i03072334510000430024270h3s5912584h240000a900000h898g222321008g1900000hbg180h8p009p009000001900a0241g1k608200564k008k000909008444622200c014e0001400"))
        "alignedExocet" -> TacticGuide(
                idea = Say("Le même raisonnement que l'Exocet, avec deux cibles sur la même rangée ou dans la même file : elles prennent exactement les deux chiffres de la base."),
                whenToLook = Say("Sur une grille qui résiste à tout, quand tu as trouvé une base mais que les deux cibles ne sont pas en diagonale."),
                spotting = listOf(
                    Say("La base : deux cases vides d'un bloc, sur la même rangée (ligne ou colonne), avec trois ou quatre candidats en tout."),
                    Say("Suis trois files (la direction qui coupe la rangée), une par bloc : celle de la troisième case de la base, et une dans chaque bloc voisin."),
                    Say("Dans les blocs voisins, hors de la rangée de la base, ces files ont quatre cases. Exactement deux doivent pouvoir prendre un chiffre de la base : ce sont les cibles. Les deux autres sont les compagnes."),
                    Say("Hors des trois blocs, chaque chiffre de la base doit tenir deux fois au plus dans les trois files : toutes ses places sont dans deux rangées, dans une rangée et une file, ou dans deux files."),
                    Say("Si tout est vérifié, efface des cibles les chiffres absents de la base."),
                ),
                why = Say("Un chiffre juste de la base va une fois dans chacune des trois files. Hors des trois blocs, il y va au plus deux fois, et dans ces blocs les cibles sont sa seule place : il occupe donc au moins une cible. Deux chiffres, deux cibles : une chacun. La position des cibles ne compte pas."),
                trap = Say("Une compagne qui garde un seul chiffre de la base suffit à tout casser. Regarde aussi les cases remplies : une compagne où ce chiffre est déjà posé compte aussi."),
                example = CoachExample(givens = "000000012000003004004020500001060050070000600800900040005010020090007000300800000",
                                      values = "000000012000003004004020500001060050070000600800900040005010020090007000300800000",
                                      candidates = "bg5kf43oeodoe40000bj5jf23heg00e0f000b155003100d100f4f48a0e002e004ae600e48q00860v4s4r00c4c5001m16002k0j2700253858001c0098ec00f41b00521u0s004d545l001b32008o9qa9b0bh"))
        "singleTargetExocet" -> TacticGuide(
                idea = Say("Une base de deux cases, mais une seule cible. Un seul chiffre de la base peut se passer d'elle : il est donc forcément juste."),
                whenToLook = Say("Quand tu cherches un Exocet et qu'un des deux blocs voisins n'offre aucune cible."),
                spotting = listOf(
                    Say("La base : deux cases vides d'un bloc, sur la même rangée (ligne ou colonne), avec trois ou quatre candidats en tout."),
                    Say("Suis trois files (la direction qui coupe la rangée), une par bloc : celle de la troisième case de la base, et une dans chaque bloc voisin."),
                    Say("Dans les blocs voisins, hors de la rangée de la base, une seule case de ces files doit pouvoir prendre un chiffre de la base : la cible."),
                    Say("Hors des trois blocs, compte combien de fois chaque chiffre de la base tient dans les trois files. Tous sauf un doivent y tenir deux fois au plus."),
                    Say("Le chiffre qui y tient trois fois est juste dans la base. Efface-le de la cible et des cases qui voient les deux cases de la base. La cible ne garde que les autres chiffres de la base."),
                ),
                why = Say("Un chiffre juste de la base va une fois dans chaque file. S'il ne tient que deux fois hors des trois blocs, il lui faut la cible. Deux chiffres ne peuvent pas la prendre : le second chiffre de la base est donc celui qui n'en a pas besoin."),
                trap = Say("Si deux chiffres tiennent trois fois hors des blocs, tu sais seulement que l'un d'eux au moins est juste, pas lequel : n'efface rien."),
                example = CoachExample(givens = "001000070390000800800100900009300700000042060200000004003700600000010050050006007",
                                      values = "001000070390000800800100900009300700000042060200000004003700600000010050050006007",
                                      candidates = "1o1a00dqdmcs0u001m00003q1q3i2o000b1j003a3q003m2s000e1m1p5900005g4h00434j2h656gcg00000l00cl00757gdgfgeh0lc500894b0000cico00cbc3b87a7aca00cc0e00c689004acac6000fcf00"))
        "seniorExocet" -> TacticGuide(
                idea = Say("Un Exocet dont une cible est cachée plus loin, hors des trois blocs de la base. Les deux cibles prennent toujours les deux chiffres de la base."),
                whenToLook = Say("Quand un Exocet échoue de peu : une seule cible dans les blocs voisins, et plusieurs chiffres de la base qui tiennent trois fois ailleurs."),
                spotting = listOf(
                    Say("La base : deux cases vides d'un bloc, sur la même rangée (ligne ou colonne), avec trois ou quatre candidats en tout."),
                    Say("Suis trois files (la direction qui coupe la rangée), une par bloc : celle de la troisième case de la base, et une dans chaque bloc voisin. Dans ces voisins, hors de la rangée de la base, une case au plus peut prendre un chiffre de la base."),
                    Say("Regarde les chiffres de la base qui tiennent trois fois dans ces files, hors des trois blocs. Cherche là une case qui les a tous comme candidats."),
                    Say("Mets cette case de côté. Si chaque chiffre de la base tient alors au plus deux fois, c'est la seconde cible."),
                    Say("Efface des deux cibles les chiffres absents de la base."),
                ),
                why = Say("Un chiffre juste de la base va une fois dans chaque file. Sans les cibles, il n'y tient que deux fois : il occupe donc au moins une cible. Deux chiffres pour deux cibles : une chacun. Rien n'oblige une cible à être près de la base."),
                trap = Say("La case mise de côté doit vraiment suffire. Si un seul chiffre de la base tient encore trois fois sans elle, on ne peut rien conclure."),
                example = CoachExample(givens = "007000098600900700500000600000030040020001009006500000000004010000020003008700900",
                                      values = "007000098600900700500000600000030040020001009006500000000004010000020003008700900",
                                      candidates = "0f0d001f1p1m0v0000004d0f004p4m000m0r00cd8f4f696600060be1eh8h5200f24j003j6c000s5878004k7k00eded0000e8e2476623a6bk8m54dg004i003ia9bp8p5100dg4o7g000f1t00001h1k001i1q"))
        "doubleExocet" -> TacticGuide(
                idea = Say("Deux Exocets dans les trois mêmes blocs, avec quatre chiffres en tout. Les deux bases se les partagent : chaque chiffre est juste, et beaucoup de cases les perdent."),
                whenToLook = Say("Sur une grille extrême, dès que tu as trouvé un Exocet à quatre chiffres : regarde aussitôt si les blocs voisins cachent une seconde base."),
                spotting = listOf(
                    Say("Trouve un premier Exocet : sa base, ses deux cibles et ses trois files."),
                    Say("Cherche une seconde base dans un autre de ces trois blocs et sur une autre rangée. Il faut les trois mêmes files, et quatre chiffres en tout pour les deux bases."),
                    Say("Vérifie que c'est aussi un Exocet, que ses cibles sont deux autres cases, et que chaque cible du premier voit les deux cases de la seconde base."),
                    Say("Efface chacun des quatre chiffres des cases qui voient toutes les cases de base où il est possible, et de celles qui voient toutes ses cibles possibles."),
                    Say("Dans les trois files, chaque chiffre va une fois dans une cible et deux fois hors des trois blocs. Efface-le des cases qui fermeraient une de ces places."),
                ),
                why = Say("Les chiffres justes de la première base sont dans ses cibles, et ces cibles voient toute la seconde base : elle ne peut pas les avoir aussi. Deux chiffres d'un côté, deux autres de l'autre : les quatre sont justes, chacun une fois."),
                trap = Say("Si les deux Exocets partagent une cible, son chiffre est dans les deux bases à la fois, et cette règle devient fausse."),
                example = CoachExample(givens = "090000030200000000003010907006000000000060370000108006008030001007080003000400050",
                                      values = "090000030200000000003010907006000000000060370000108006008030001007080003000400050",
                                      candidates = "7p000p7i2q3q5r004q007p0pfkaobs5p594o5o5o005i001q005a00et6v00amaqau4rcbcqcp4r8r8i008q0000cqas2u8q00aq000q8a009o1q00bi00bi3a9a009p1r009i009j1a9a0095178300a2b37200c2"))
        "multiSector" -> TacticGuide(
                idea = Say("On prend des cases au croisement de quelques lignes et colonnes, et on compte les chiffres qu'elles peuvent recevoir : s'il y en a juste assez, ils sont tous pris là."),
                whenToLook = Say("Sur une grille extrême, quand des lignes et des colonnes ont beaucoup de cases vides et que certains chiffres sont posés ensemble dans les mêmes rangées."),
                spotting = listOf(
                    Say("Choisis quelques lignes et quelques colonnes, et garde les cases vides de leurs croisements."),
                    Say("Sépare les neuf chiffres en deux familles. Compte les chiffres de la première dans chaque ligne, et ceux de la seconde dans chaque colonne, parmi les candidats de ces cases."),
                    Say("Additionne tous ces comptes."),
                    Say("Si le total égale le nombre de cases, efface chaque chiffre compté du reste de la ligne ou de la colonne où il a été compté."),
                ),
                why = Say("Dans une ligne ou une colonne, un chiffre sert une fois au plus. Chaque case prend un chiffre, donc un des comptes : N cases demandent N comptes différents. S'il n'y en a que N, ils servent tous, et chaque chiffre compté est pris par une case du groupe."),
                trap = Say("Un chiffre appartient à une seule famille. Le compter à la fois par ligne et par colonne fausse le total."),
                example = CoachExample(givens = "987600000650000700000080000400000030006900800000020001005800900060010054000003020",
                                      values = "987600000650000780000080000400000030006900800000020001005800900060010354000003028",
                                      candidates = "000000000k0r0b090m00000f0f8c8b000086070f0f2v00ar1r999m00a3c32h3g501i009i0n2700000s0p00282i6ka4c42c007g1ob800070f0000181a0031306200c22200a200000021a9892obo00110000"))
        "setEquivalence" -> TacticGuide(
                idea = Say("On ajoute des zones entières, on en retire autant, et on efface ce qui est commun. Les cases qui restent d'un côté et de l'autre contiennent les mêmes chiffres."),
                whenToLook = Say("Surtout pour s'exercer : dans une grille classique, un poisson ou une chaîne donne déjà le même retrait. Le cas connu est l'anneau de Phistomefel : les 16 cases qui entourent le bloc central ont les mêmes chiffres que les 16 cases des quatre coins."),
                spotting = listOf(
                    Say("Choisis deux lignes de deux bandes différentes et deux colonnes, elles aussi de deux bandes différentes. Pour l'anneau connu : lignes 3 et 7, colonnes 3 et 7."),
                    Say("Ajoute ces quatre zones. Leurs quatre croisements comptent double."),
                    Say("Retire les quatre blocs où elles se croisent. Il reste 16 cases d'un côté, et 16 cases des blocs de l'autre."),
                    Say("Cherche un chiffre dont tu connais le nombre exact dans l'un des deux groupes."),
                    Say("Si l'autre groupe a déjà ce nombre, efface le chiffre de ses autres cases."),
                ),
                why = Say("Une zone contient chaque chiffre une fois. Quatre zones ajoutées et quatre zones retirées : le total est de zéro pour chaque chiffre. Ce qui reste d'un côté équilibre donc ce qui reste de l'autre."),
                trap = Say("Compte aussi les croisements : ils sont dans deux zones et dans un seul bloc, donc ils restent dans l'anneau. Et un nombre n'est exact que si le chiffre n'est plus possible ailleurs dans le groupe."),
                example = CoachExample(givens = "054600090000090040000023700600100000000000970409070020000030000020008000003907050",
                                      values = "754681293230795048000423705672159384315842976489376521500234000020508430043907052",
                                      candidates = "000000000000000000000011000000110000c190510000000011000000000000000000000000000000000000000000000000000000000090710000005111a08100310011000000a0410000001100510000"))
        "fourDigitPattern" -> TacticGuide(
                idea = Say("Le même raisonnement que le motif à trois chiffres, avec quatre : un groupe de cases que quatre chiffres ne suffisent pas à remplir. Au moins un candidat en plus est vrai."),
                whenToLook = Say("Sur une grille qui résiste à tout, quand beaucoup de cases à deux ou trois candidats n'utilisent que les quatre mêmes chiffres."),
                spotting = listOf(
                    Say("Choisis quatre chiffres. Entoure les cases vides qui n'ont pas d'autre candidat qu'eux : il en faut au moins six."),
                    Say("Ajoute une ou deux cases qui ont aussi des candidats en plus, et mets ces candidats de côté."),
                    Say("Pars d'une case à un ou deux candidats et suis tout ce qui est forcé. Regarde aussi les zones où le groupe a quatre cases : elles prennent les quatre chiffres."),
                    Say("S'il reste un choix, essaie chaque chiffre. Si tout échoue, le groupe est un motif impossible."),
                    Say("Une seule case a des candidats en plus : efface-y les quatre chiffres. Deux cases ont le même candidat en plus : efface-le des cases qui les voient toutes les deux."),
                ),
                why = Say("Si aucun candidat en plus n'était vrai, le groupe se remplirait avec les quatre chiffres. Tous les essais montrent que c'est impossible. Au moins un candidat en plus est donc vrai."),
                trap = Say("Ne compte pas seulement les cases : beaucoup de groupes de quatre chiffres se remplissent très bien. C'est l'essai complet qui prouve le motif, pas son dessin."),
                example = CoachExample(givens = "980760500704050680000004000800070900030000020000100000500000000096500800078090050",
                                      values = "980760500704050680065004000840070900030040020050100000500007000096500800078090050",
                                      candidates = "000007000007000d0f000300860087000087060000c2470027a5a700000316001i00151l1100a090004g21004g1200a00006d02c3c780003054e45000e90900e0000000707002d2f0f00001e0016070007"))
        "blossomLoop" -> TacticGuide(
                idea = Say("Plusieurs branches partent d'une même case, ou d'un même chiffre dans une même zone (ligne, colonne ou bloc), et se referment ensemble sur une autre case ou une autre zone."),
                whenToLook = Say("Presque jamais nécessaire : une chaîne plus courte donne d'habitude un des mêmes retraits. À travailler comme exercice, quand tu sais déjà lire une boucle et une chaîne forcée. Son intérêt est de retirer plusieurs candidats d'un coup."),
                spotting = listOf(
                    Say("Choisis une case à trois ou quatre candidats, ou un chiffre qui a trois ou quatre places dans une zone. Ce sont les départs : l'un d'eux est vrai."),
                    Say("Suppose chaque départ vrai, l'un après l'autre, et suis la chaîne : ce qui devient faux, puis ce qui devient vrai."),
                    Say("Arrête chaque branche sur une arrivée vraie. Toutes les arrivées doivent être dans une même case, ou être des places différentes d'un même chiffre dans une même zone."),
                    Say("Vérifie qu'il y a une branche par départ, et que deux arrivées ne sont jamais les mêmes."),
                    Say("Entre deux étapes qui se suivent sur une branche, efface tout candidat que chacune des deux exclut. Fais de même avec l'ensemble des arrivées."),
                ),
                why = Say("L'un des départs est vrai : sa branche se lit à l'endroit et son arrivée est vraie. Les autres arrivées sont alors fausses, et leurs branches se lisent à l'envers. Dans tous les cas, entre deux étapes qui se suivent, exactement une est vraie."),
                trap = Say("Si deux branches ont la même arrivée, ou deux arrivées qui peuvent être vraies ensemble, la boucle n'est pas fermée : on ne peut plus rien effacer le long des branches."),
                example = CoachExample(givens = "000200000006080951003000040200004060904078000010500000000006405000000690000925008",
                                      values = "040200000726483951003000040200004069904678000610592004000006405000040690460925008",
                                      candidates = "4h00ch001ha16464340000000000000000004hcg00211ha1620032006k6g0505006l0000000k000000000n070600006000000064640045e4e36505000027004l6k6j650021000026000021000000252500"))
        "deathBlossom" -> TacticGuide(
                idea = Say("Une case, la tige, dont chaque candidat fait réagir un groupe voisin, un pétale : tous les pétales excluent le même candidat."),
                whenToLook = Say("Quand une case à deux, trois ou quatre candidats est entourée de cases à peu de candidats. Un ensemble presque verrouillé, ce sont des cases d'une même zone (ligne, colonne ou bloc) avec juste un chiffre de plus que de cases."),
                spotting = listOf(
                    Say("Choisis la tige, une case à peu de candidats."),
                    Say("Pour chacun de ses candidats, cherche un ensemble presque verrouillé dont toutes les places de ce chiffre voient la tige : c'est son pétale. Une case à deux candidats peut en être un."),
                    Say("Cherche un autre chiffre présent dans tous les pétales."),
                    Say("Efface-le des cases qui voient toutes ses places dans tous les pétales."),
                ),
                why = Say("La tige prend l'un de ses candidats. Le pétale de ce candidat perd alors ce chiffre et contient tous ses autres chiffres, dont le chiffre commun. Au moins un pétale contient donc ce chiffre, et une case qui voit toutes ses places dans tous les pétales ne peut pas l'avoir."),
                trap = Say("Il faut un pétale pour chaque candidat de la tige. S'il en manque un, ce candidat peut être le bon et rien n'est prouvé."),
                example = CoachExample(givens = "980700600750060000006000000405080900030004020000500004070002001008050700000007030",
                                      values = "980700600750060000106000000405080900030004020000500004070002001008050700000007030",
                                      candidates = "00000e000a0l000h0m0000068b00414b89c6000a008e8e4g4ueoe20013000300050031345000a191a1004h005g5292230027900541001k0088548c004odo001699000d00900018121i1b8bd889004q00dg"))
        "krakenFish" -> TacticGuide(
                idea = Say("Un poisson gêné par une nageoire trop loin pour conclure : une chaîne partie de la nageoire arrive au même effacement."),
                whenToLook = Say("Quand un X-Wing ou un Swordfish à nageoire effacerait une case intéressante, mais que cette case ne voit pas la nageoire."),
                spotting = listOf(
                    Say("Prends un chiffre et deux ou trois lignes dont presque toutes les places tombent dans autant de colonnes, ou l'inverse. Les places en trop sont la nageoire : ici elles peuvent être dans plusieurs blocs."),
                    Say("Choisis une case que le motif complet effacerait."),
                    Say("Suppose le chiffre dans une place de la nageoire et suis les conséquences jusqu'à cette case."),
                    Say("Si chaque place de la nageoire l'exclut aussi, efface le chiffre de cette case."),
                ),
                why = Say("Si aucune place de la nageoire n'a le chiffre, le poisson est complet et exclut la case. Si l'une l'a, la chaîne partie d'elle exclut la case. Tous les cas sont couverts : la case perd le chiffre."),
                trap = Say("Il faut une chaîne pour chaque place de la nageoire. Une place oubliée et la preuve ne tient plus."),
                example = CoachExample(givens = "508300000020000001040065000000000007390000060000610803400090000005100908930000700",
                                      values = "508321009023000001149065302816000007390000160050610803480090006005100908930006700",
                                      candidates = "003000000000182800300000e868e81g6g000000006000000060000000008o0s8e0q8a0000002a6a6o6a00000o22002a0000aa008a000000212i00240i0l00323000002c2e000e000000034q4o00000h0o"))
        "krakenJellyfish" -> TacticGuide(
                idea = Say("Un Jellyfish (quatre lignes, quatre colonnes) dont la case visée ne voit pas toute la nageoire : des chaînes font le reste."),
                whenToLook = Say("Presque jamais nécessaire : une chaîne plus courte existe d'habitude. À travailler comme exercice, quand on sait déjà lire un poisson Kraken."),
                spotting = listOf(
                    Say("Prends un chiffre et quatre lignes dont presque toutes les places tombent dans quatre colonnes, ou l'inverse."),
                    Say("Note la nageoire, trois places au plus. Elles peuvent être loin l'une de l'autre."),
                    Say("Choisis une case que le motif complet effacerait."),
                    Say("Suppose le chiffre dans chaque place de la nageoire, l'une après l'autre, et suis les conséquences jusqu'à cette case."),
                    Say("Si chacune l'exclut, efface le chiffre de cette case."),
                ),
                why = Say("Si la nageoire est vide, le Jellyfish est complet et exclut la case. Si une de ses places a le chiffre, la chaîne partie d'elle exclut la case. Il n'y a pas d'autre possibilité."),
                trap = Say("Ne garde pas une ligne inutile. Si trois lignes et trois colonnes suffisent avec la même nageoire, le motif est un poisson Kraken plus simple."),
                example = CoachExample(givens = "000000091004000500005400280008700030020093000950000000000000900840200007002050300",
                                      values = "300502491204300576005400283408725039020093845953000702530000920849230057002950300",
                                      candidates = "00703000700000000000c1000041c100000031b1000031b1000000001100000000110000310031110000000000000000515959001100000031517979000048000000000011110000313100000079001148"))
        "tridagonChain" -> TacticGuide(
                idea = Say("Un tridagone a plusieurs candidats en plus : au moins un est juste, et tous mènent au même effacement."),
                whenToLook = Say("Quand tu as trouvé un tridagone mais que ses candidats en plus sont différents, ou trop loin l'un de l'autre."),
                spotting = listOf(
                    Say("Repère le tridagone : quatre blocs en rectangle, trois cases par bloc avec les trois mêmes chiffres, trois blocs dans un sens et un dans l'autre."),
                    Say("Liste tous les candidats en plus de ces douze cases. S'il y en a plus de cinq, choisis un autre motif : il faut les essayer tous."),
                    Say("Suppose chacun d'eux juste, l'un après l'autre, et suis ses conséquences."),
                    Say("Efface un candidat que toutes ces suites excluent."),
                ),
                why = Say("Les trois chiffres seuls ne peuvent pas remplir les douze cases : au moins un candidat en plus est juste. Si chacun d'eux exclut le même candidat, celui-ci est faux, quel que soit le bon."),
                trap = Say("N'oublie aucun candidat en plus, même dans une case qui en a deux. Un seul cas non essayé et la conclusion n'est plus sûre."),
                example = CoachExample(givens = "740058900908607500065940730087005000609800000450090006806000400090000003000080601",
                                      values = "740058962908607514065940738087065009609800000450090006806000400090006003000080601",
                                      candidates = "0000050500000000000006000006000000000300000000030000000700000f0000070a0000070000270f072q2g0000072700074760000027000m278600ai2g0j000b2r2300426i000m260e0u008e00ai00"))
        "deadlyPatternChain" -> TacticGuide(
                idea = Say("Un motif interdit par l'unicité a plusieurs gardiens. Au moins un est vrai, et des chaînes montrent que tous mènent à la même conclusion."),
                whenToLook = Say("Quand tu as repéré un rectangle unique, un rectangle étendu, une boucle unique ou un BUG, mais que ses candidats en plus ne donnent rien directement. Seulement si la grille a une seule solution."),
                spotting = listOf(
                    Say("Repère le motif, et nomme-le : les cases qui, avec les seuls chiffres du motif, donneraient deux solutions."),
                    Say("Liste ses gardiens : tous les candidats en plus de ces cases. S'il y en a plus de cinq, choisis un autre motif : il faut les essayer tous."),
                    Say("Suppose chacun d'eux vrai, l'un après l'autre, et suis ses conséquences."),
                    Say("Si toutes ces suites excluent le même candidat, efface-le. Si toutes donnent le même chiffre à une case, place-le."),
                ),
                why = Say("Sans aucun gardien, on pourrait échanger les chiffres du motif et la grille aurait deux solutions. Au moins un gardien est donc vrai. Comme chacun mène à la même conclusion, elle est vraie, quel que soit le bon."),
                trap = Say("N'oublie aucun gardien, même quand une case en a deux. On sait qu'au moins un est vrai, pas qu'un seul l'est : il faut donc une suite pour chacun."),
                example = CoachExample(givens = "000000890002060500000300060500003000020780006010400000003040200400075030080900000",
                                      values = "000500890002067500100390762570003409324789156019450307003040200461275938280931600",
                                      candidates = "300c3000030a00000dc08c0041000000090d000o4g000048000000000050110300004200000000000000000000500000000012004200a08g0050005000210h00000000000000000000002g00000000280o"))
        "impossiblePatternChain" -> TacticGuide(
                idea = Say("Une boucle impaire ne peut pas se remplir en alternant. Ses gardiens l'évitent : au moins un est vrai, et des chaînes montrent que tous mènent à la même conclusion."),
                whenToLook = Say("Quand tu as repéré une aile brisée ou un oddagone, mais qu'aucune case ne voit tous les gardiens. La règle ne suppose rien sur le nombre de solutions."),
                spotting = listOf(
                    Say("Cherche une boucle de cinq ou sept cases, chacune voyant la suivante : un seul chiffre pour une aile brisée, les deux mêmes chiffres partout pour un oddagone."),
                    Say("Aile brisée : les gardiens sont les autres places du chiffre dans les zones que suit la boucle."),
                    Say("Oddagone : les gardiens sont les candidats en plus de ses cases."),
                    Say("S'il y a quatre gardiens au plus, suppose chacun d'eux vrai, l'un après l'autre, et suis ses conséquences."),
                    Say("Si toutes ces suites excluent le même candidat, efface-le. Si toutes donnent le même chiffre à une case, place-le."),
                ),
                why = Say("Sans gardien, il faudrait alterner le long d'une boucle qui a un nombre impair de cases, ce qui est impossible. Au moins un gardien est donc vrai, et chacun mène à la même conclusion."),
                trap = Say("Un seul gardien non essayé et la conclusion n'est plus sûre. Regarde chaque zone que suit la boucle, pas seulement ses cases."),
                example = CoachExample(givens = "000000403091008070000200010030400001010000000000050002300184000007030906002097000",
                                      values = "020010403691348275003200019030400701010003000970851302369184527107532906002697130",
                                      candidates = "6g004ga0009g0050000000000000000000006o0o0000301g5000004i005g001290008g000i005oa03200508g480000180000000018000000000000000000000048000000000048000o4g00000000000048"))
        "almostExocet" -> TacticGuide(
                idea = Say("Un seul candidat gêne un Exocet. Ou bien il est faux et l'Exocet donne un retrait, ou bien il est vrai et une chaîne donne le même."),
                whenToLook = Say("Sur une grille qui résiste à tout, quand un Exocet est presque là, ou qu'il lui manque peu pour en dire davantage."),
                spotting = listOf(
                    Say("Cherche une base et ses cibles comme pour un Exocet, en acceptant un seul candidat de trop."),
                    Say("Mets ce candidat de côté et vérifie que toutes les conditions de l'Exocet sont remplies sans lui."),
                    Say("Note ce que l'Exocet retirerait alors."),
                    Say("Reviens à la grille de départ et suppose ce candidat vrai : suis ses conséquences."),
                    Say("Si elles excluent un des candidats notés, efface-le."),
                ),
                why = Say("Le candidat mis de côté est faux ou vrai, il n'y a pas d'autre cas. S'il est faux, l'Exocet est juste et retire la cible. S'il est vrai, la chaîne la retire aussi."),
                trap = Say("L'Exocet seul ne prouve rien ici : tant que le second cas n'est pas vérifié, n'efface rien. Et mets de côté un seul candidat, pas deux."),
                example = CoachExample(givens = "980700600500080000007006000400000030008090700000004008020103000009060500000000012",
                                      values = "980701600500089170007506800400807030008095741700004008825173400009462587674958312",
                                      candidates = "000006000e00000i0s00181606000000000c030900000e0000828c008g1300030082001g061400120000000000008g11160700821g00000000000000009090050500000000000000000000000000000000"))
        "cellForcingChain" -> TacticGuide(
                idea = Say("On essaie tous les candidats d'une case : s'ils mènent tous à la même conclusion, elle est sûre."),
                whenToLook = Say("Quand aucun motif ne se voit plus. Choisis une case à deux ou trois candidats, bien reliée au reste."),
                spotting = listOf(
                    Say("Choisis une case et note ses candidats."),
                    Say("Suppose le premier juste. Suis une chaîne de conséquences certaines et note ce qui devient juste ou faux."),
                    Say("Recommence avec chacun des autres candidats, à partir de la même grille de départ."),
                    Say("Garde seulement ce qui apparaît dans toutes les suites."),
                ),
                why = Say("La case prend forcément l'un de ses candidats. Si chacun d'eux entraîne la même conclusion, elle est vraie, même sans savoir lequel est le bon."),
                trap = Say("Efface tes suppositions entre deux essais. Mélanger les conséquences de deux candidats donne des erreurs."),
                example = CoachExample(givens = "100000002090400050006000700050903000000070000000850040700000600030009080002000001",
                                      values = "100000002090400050506000700050903000000074000000850040700000600030009080002000001",
                                      candidates = "0028482kc45g8c9400060024001122410050004a0007c44300858c4a0069000300433130c413c4130000ck03ck9632a10000118600a40041co0l4c4i00868s18000h2313000a002oc858003k4c7g8ka400"))
        "unitForcingChain" -> TacticGuide(
                idea = Say("On essaie toutes les places d'un chiffre dans une ligne, une colonne ou un bloc : si elles mènent toutes à la même conclusion, elle est sûre."),
                whenToLook = Say("Après les essais par case, avec un chiffre qui n'a que deux ou trois places dans une zone (ligne, colonne ou bloc)."),
                spotting = listOf(
                    Say("Choisis un chiffre et une zone où il a peu de places."),
                    Say("Suppose-le dans la première place et suis les conséquences certaines."),
                    Say("Recommence pour chaque autre place de la même zone."),
                    Say("Garde la conclusion que toutes les places donnent. Une place peut être elle-même la conclusion."),
                ),
                why = Say("Le chiffre va forcément dans l'une de ces places. Si chacune entraîne la même conclusion, elle est vraie, où que soit le chiffre."),
                trap = Say("Relis la zone entière avant de commencer. Une place oubliée, et la preuve est incomplète."),
                example = CoachExample(givens = "980760500700400600000008070600500900030000000002000001400070096000600005000004700",
                                      values = "980760500700400600000008070640500900030006050002007061400070096070600005000004700",
                                      candidates = "00000c000007000f0e00030l008n8m0047c60n1g1t878n000d008e0000610047070046664100e1c3cb004a006a4g8g00c4cc004c000000034h45000m4700000600c500c7864b49004n9g90c7cn00004744"))
        "contradictionChain" -> TacticGuide(
                idea = Say("On suppose un candidat juste, et on trouve qu'un même autre candidat devrait être à la fois juste et faux : la supposition est fausse."),
                whenToLook = Say("Quand un candidat semble avoir beaucoup de conséquences. C'est une chaîne d'inférences vue autrement : cherche d'abord les chaînes habituelles."),
                spotting = listOf(
                    Say("Choisis un candidat et suppose-le juste."),
                    Say("Suis une première suite de conséquences certaines."),
                    Say("Repars de la même supposition et suis une seconde suite, dans une autre direction."),
                    Say("Si l'une dit qu'un candidat est juste et l'autre qu'il est faux, efface le candidat supposé."),
                ),
                why = Say("Chaque pas est une conséquence certaine de la même supposition. Un candidat ne peut pas être juste et faux : la supposition est donc impossible."),
                trap = Say("Les deux suites doivent partir du même candidat supposé juste. Et c'est lui que l'on efface, pas celui où elles se rencontrent."),
                example = CoachExample(givens = "072000049400000000051020003216000000007502004004000307000309000000050000000210580",
                                      values = "072035149400070258051020763216743895387592614594060327005389470008050930000210586",
                                      candidates = "500000500000000000001484910011000000c00000c80048000000000000000000000000000000000000000000000000410041000000111200000000000003210a00180038000003a00c84000028000000"))
        "forcingChain" -> TacticGuide(
                idea = Say("On suppose un candidat juste et on pose tout ce qui en découle : si la grille devient impossible, il est faux."),
                whenToLook = Say("En dernier recours, au crayon ou sur une copie, avec un candidat d'une case très contrainte."),
                spotting = listOf(
                    Say("Choisis un candidat dans une case à deux candidats si possible, et pose-le pour voir."),
                    Say("Ne pose ensuite que des chiffres obligés : une case à un seul candidat, ou un chiffre à une seule place."),
                    Say("Arrête-toi si une case n'a plus de candidat, ou si un chiffre n'a plus de place dans une ligne, une colonne ou un bloc."),
                    Say("Efface alors le candidat de départ, et retire tout ce que tu as posé pour voir."),
                ),
                why = Say("Tous les chiffres posés sont obligés dès que le candidat supposé est juste. Comme ils mènent à une grille impossible, il est faux."),
                trap = Say("Si tu n'arrives à aucune impossibilité, tu n'as rien prouvé. Le candidat n'est pas juste pour autant."),
                example = CoachExample(givens = "740058900908607500065940700087005009609800000450090000806000400000000003000080601",
                                      values = "740058900908607500065940700087005009609870000450090000806000400000000003000080601",
                                      candidates = "000007070000001712000700000700000f0a0700000000070047420700000f1400071a0000070000000f070q0q00000707001747727200a7002n078700ai2i0ja30b2j119b42ei000ma60e2u008e00ai00"))
        "cellForcingNet" -> TacticGuide(
                idea = Say("On essaie tous les candidats d'une case en posant à chaque fois tous les chiffres obligés : ce qui revient à chaque essai est sûr."),
                whenToLook = Say("Quand une seule chaîne ne suffit plus, parce qu'une conséquence a besoin de plusieurs autres à la fois. C'est là qu'une chaîne devient un filet."),
                spotting = listOf(
                    Say("Choisis une case à deux ou trois candidats."),
                    Say("Sur une copie, pose le premier, puis tous les chiffres obligés : dernier candidat d'une case ou dernière place d'un chiffre."),
                    Say("Repars de la grille de départ et fais de même pour chaque autre candidat."),
                    Say("Compare les copies : un chiffre posé partout au même endroit est sûr, un candidat effacé partout est faux."),
                ),
                why = Say("La case prend l'un de ses candidats, donc l'une des copies ne contient que des conséquences vraies. Ce qui est commun à toutes les copies est vrai dans tous les cas."),
                trap = Say("Si une copie devient impossible, ne la compare pas aux autres : son candidat de départ est faux, et tu peux l'effacer tout de suite."),
                example = CoachExample(givens = "980702600750040000003009070500003080030200000000510006070005090000400000000020001",
                                      values = "984732615750040000003059070500003080030200000000510006070005090000400000000020001",
                                      candidates = "000000000000000000000012510051c606c61313005000004a004a001b3390b0002b002a5100f1007078ap0oa8428ae2000068a60e000a00535550004e004e5693dj00e0716m1i665c90dgc400706s1o00"))
        "regionForcingNet" -> TacticGuide(
                idea = Say("On essaie toutes les places d'un chiffre dans une zone en posant à chaque fois tous les chiffres obligés : ce qui revient à chaque essai est sûr."),
                whenToLook = Say("Quand aucune case n'a peu de candidats, mais qu'un chiffre a deux à quatre places dans une ligne, une colonne ou un bloc (une zone)."),
                spotting = listOf(
                    Say("Choisis un chiffre et une zone, et note toutes ses places."),
                    Say("Sur une copie, pose le chiffre à la première place, puis tous les chiffres obligés qui suivent."),
                    Say("Refais une copie pour chaque autre place."),
                    Say("Garde les effacements et les chiffres communs à toutes les copies."),
                ),
                why = Say("Le chiffre est forcément à l'une de ces places, donc l'une des copies ne contient que des conséquences vraies. Ce que toutes les copies ont en commun est vrai, quelle que soit la bonne place."),
                trap = Say("Compare les copies à la fin, pas en cours de route. Une case peut perdre le même candidat pour des raisons différentes dans chaque copie : cela compte quand même."),
                example = CoachExample(givens = "980700600500600040007000083700900200059000000000010000400096020090070400005400006",
                                      values = "980700602500600040007100083700900200059000000000010000400096020090070400005400006",
                                      candidates = "00000d000s0s000h000007070042c6a100a1121a00000q8i8g0000001d4d005s4s001l4p470000065e6e453569561e1a4k006uckbkeo0025444k00006l006h5700124m004n000l4h472700004647e5a400"))
        "forcingNet" -> TacticGuide(
                idea = Say("Une preuve par l'absurde qui en contient d'autres : pour avancer sous une supposition, on démontre qu'une seconde supposition est impossible."),
                whenToLook = Say("Tout à la fin, sur les grilles les plus dures, quand poser les chiffres obligés ne mène à aucune impossibilité."),
                spotting = listOf(
                    Say("Suppose un candidat juste et pose tous les chiffres obligés."),
                    Say("Quand plus rien n'avance, suppose un second candidat, en plus du premier."),
                    Say("Si ce second candidat rend la grille impossible, efface-le et retire ses conséquences, mais garde la première supposition."),
                    Say("Continue jusqu'à une impossibilité sans second candidat : le premier est alors faux."),
                ),
                why = Say("Chaque preuve intérieure montre qu'un second candidat est faux si le premier est juste. Avec ces effacements et les chiffres obligés, la première supposition mène à une grille impossible : elle est fausse."),
                trap = Say("Ce que tu effaces dans une preuve intérieure n'est faux que sous la première supposition. Quand elle tombe, remets ces candidats."),
                example = CoachExample(givens = "980700600007000095000090000400300060020001003003080500010002000006030800000400050",
                                      values = "980700600007000095000090000450300060020001003003080500010002000006030800000400050",
                                      candidates = "00000r000r0k000f0b171c00531b5c0f00001n1c0r1j001s2f6d6b0000c10022a0a300c37000c09g3o00a8680031b000920098002bab6k00codg3g00ac2cb82ia8008h00ag002bab66a4c20031f0a700b3"))
        else -> null
    }
