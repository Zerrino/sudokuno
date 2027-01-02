# Traductions de Sudokuno. Source : français. Génère Sudokuno/Localizable.xcstrings.
# Usage (depuis la racine du dépôt) : python3 tools/translations.py
# Génère ios/Sudokuno/Localizable.xcstrings ET android/app/src/main/assets/i18n.json.
# Colonnes : en, nl, pt-PT, zh-Hans

import json, os, re, glob, sys

T = {
"%1$lld/%2$lld victoires en %3$@ pour débloquer": ("%1$lld/%2$lld wins in %3$@ to unlock", "%1$lld/%2$lld overwinningen in %3$@ om te ontgrendelen", "%1$lld/%2$lld vitórias em %3$@ para desbloquear", "在%3$@中获胜 %1$lld/%2$lld 次即可解锁"),
"%lld j": ("%lld d", "%lld d", "%lld d", "%lld 天"),
"%lld, donné": ("%lld, given", "%lld, gegeven", "%lld, dado", "%lld，题目给出"),
"%lld, gelé": ("%lld, frozen", "%lld, bevroren", "%lld, congelado", "%lld，已冻结"),
"%lld, non joué": ("%lld, not played", "%lld, niet gespeeld", "%lld, não jogado", "%lld，未完成"),
"%lld, réussi": ("%lld, completed", "%lld, voltooid", "%lld, concluído", "%lld，已完成"),
"%lld/81 cases · %@": ("%lld/81 cells · %@", "%lld/81 vakjes · %@", "%lld/81 casas · %@", "%lld/81 格 · %@"),
"Abandonner la partie en cours ?": ("Abandon the current game?", "Huidige partij opgeven?", "Abandonar o jogo atual?", "放弃当前游戏？"),
"Accueil": ("Home", "Start", "Início", "主页"),
"Afficher le chrono": ("Show timer", "Timer tonen", "Mostrar cronómetro", "显示计时器"),
"Afficher les erreurs": ("Show mistakes", "Fouten tonen", "Mostrar erros", "显示错误"),
"Aides": ("Assists", "Hulpmiddelen", "Ajudas", "辅助"),
"Annuler": ("Cancel", "Annuleren", "Cancelar", "取消"),
"Apparence": ("Appearance", "Weergave", "Aparência", "外观"),
"Au-delà des techniques classiques": ("Beyond classic techniques", "Voorbij de klassieke technieken", "Além das técnicas clássicas", "超越经典技巧"),
"Aucun score pour l'instant. Sois le premier !": ("No scores yet. Be the first!", "Nog geen scores. Wees de eerste!", "Ainda sem pontuações. Sê o primeiro!", "暂无成绩，快来争第一！"),
"Aucune technique classique ne s'applique ici. Regarde ce bloc.": ("No classic technique applies here. Look at this box.", "Hier werkt geen klassieke techniek. Kijk naar dit blok.", "Nenhuma técnica clássica se aplica aqui. Olha para este bloco.", "这里没有可用的经典技巧。看看这个宫。"),
"Battre %1$@ · 💡%2$lld": ("Beat %1$@ · 💡%2$lld", "Versla %1$@ · 💡%2$lld", "Bater %1$@ · 💡%2$lld", "超越 %1$@ · 💡%2$lld"),
"Bravo !": ("Well done!", "Goed gedaan!", "Muito bem!", "太棒了！"),
"Bravo, la flamme est entretenue aujourd'hui.": ("Well done, your flame is lit for today.", "Goed zo, je vlam brandt vandaag.", "Muito bem, a chama está acesa hoje.", "很好，今天的火焰已点燃。"),
"Ce chiffre ne correspond pas à la solution.": ("This number doesn't match the solution.", "Dit cijfer klopt niet met de oplossing.", "Este número não corresponde à solução.", "这个数字与答案不符。"),
"Cette case est la plus contrainte de la grille.": ("This is the most constrained cell in the grid.", "Dit is het meest beperkte vakje van het rooster.", "Esta é a casa mais restrita da grelha.", "这是盘面中限制最多的格子。"),
"Cette case n'a plus qu'une possibilité.": ("This cell has only one possibility left.", "Dit vakje heeft nog maar één mogelijkheid.", "Esta casa só tem uma possibilidade.", "这个格子只剩一种可能。"),
"Change la langue de Sudokuno sans modifier celle de ton iPhone.": ("Changes Sudokuno's language without changing your iPhone's.", "Wijzigt de taal van Sudokuno zonder die van je iPhone te veranderen.", "Muda o idioma do Sudokuno sem alterar o do teu iPhone.", "仅更改 Sudokuno 的语言，不影响 iPhone 的语言。"),
"Clair": ("Light", "Licht", "Claro", "浅色"),
"Classement": ("Leaderboard", "Ranglijst", "Classificação", "排行榜"),
"Classement indisponible pour le moment.": ("Leaderboard unavailable right now.", "Ranglijst momenteel niet beschikbaar.", "Classificação indisponível de momento.", "排行榜暂时不可用。"),
"Classements": ("Leaderboards", "Ranglijsten", "Classificações", "排行榜"),
"Classements Game Center": ("Game Center leaderboards", "Game Center-ranglijsten", "Classificações do Game Center", "Game Center 排行榜"),
"Code": ("Code", "Code", "Código", "代码"),
"Code : %@": ("Code: %@", "Code: %@", "Código: %@", "代码：%@"),
"Code copié": ("Code copied", "Code gekopieerd", "Código copiado", "代码已复制"),
"Code de la grille": ("Puzzle code", "Puzzelcode", "Código da grelha", "谜题代码"),
"Code invalide. Vérifie qu'il commence par SKN1.": ("Invalid code. Check that it starts with SKN1.", "Ongeldige code. Controleer of hij met SKN1 begint.", "Código inválido. Verifica se começa por SKN1.", "代码无效。请确认以 SKN1 开头。"),
"Colle le message reçu ou tape le code. On retrouve exactement la même grille, et le défi s'il y en a un.": ("Paste the message you received or type the code. You'll get the exact same puzzle, plus the challenge if there is one.", "Plak het ontvangen bericht of typ de code. Je krijgt precies dezelfde puzzel, en de uitdaging als die er is.", "Cola a mensagem recebida ou escreve o código. Obténs exatamente a mesma grelha, e o desafio se houver.", "粘贴收到的消息或输入代码，即可获得完全相同的谜题（如有挑战也会一并载入）。"),
"Connecte-toi à Game Center (Réglages › Game Center) pour voir les classements.": ("Sign in to Game Center (Settings › Game Center) to see leaderboards.", "Log in bij Game Center (Instellingen › Game Center) om de ranglijsten te zien.", "Inicia sessão no Game Center (Definições › Game Center) para ver as classificações.", "登录 Game Center（设置 › Game Center）即可查看排行榜。"),
"Connecté": ("Signed in", "Ingelogd", "Ligado", "已登录"),
"Continuer": ("Continue", "Doorgaan", "Continuar", "继续"),
"Copier le code %@": ("Copy code %@", "Code %@ kopiëren", "Copiar código %@", "复制代码 %@"),
"Coup difficile": ("Tough move", "Lastige zet", "Jogada difícil", "难点"),
"Dans %@, un des chiffres manquants ne peut aller que dans cette case. Lequel ?": ("In %@, one of the missing numbers can only go in this cell. Which one?", "In %@ kan één van de ontbrekende cijfers alleen in dit vakje. Welk?", "Em %@, um dos números em falta só pode ir para esta casa. Qual?", "在%@中，有一个缺少的数字只能填在这个格子里。是哪个？"),
"Dans cette case, un seul chiffre est encore possible. Lequel ?": ("Only one number is still possible in this cell. Which one?", "In dit vakje is nog maar één cijfer mogelijk. Welk?", "Nesta casa, só um número ainda é possível. Qual?", "这个格子只剩一个可能的数字。是哪个？"),
"Diabolique": ("Diabolical", "Duivels", "Diabólico", "地狱"),
"Difficile": ("Hard", "Moeilijk", "Difícil", "困难"),
"Du jour": ("Daily", "Dagelijks", "Do dia", "每日"),
"Du jour · %@": ("Daily · %@", "Dagelijks · %@", "Do dia · %@", "每日 · %@"),
"Du jour, sans indice": ("Daily, no hints", "Dagelijks, zonder hints", "Do dia, sem dicas", "每日（无提示）"),
"Défi": ("Challenge", "Uitdaging", "Desafio", "挑战"),
"Défi %@": ("%@ challenge", "Uitdaging %@", "Desafio %@", "%@挑战"),
"Défi Sudokuno": ("Sudokuno challenge", "Sudokuno-uitdaging", "Desafio Sudokuno", "Sudokuno 挑战"),
"Défi raté de %@. Retente ta chance !": ("Missed by %@. Try again!", "Net niet: %@ te langzaam. Probeer het opnieuw!", "Falhaste por %@. Tenta outra vez!", "差了 %@，再试一次！"),
"Défi réussi : %@ plus rapide !": ("Challenge won: %@ faster!", "Uitdaging gewonnen: %@ sneller!", "Desafio ganho: %@ mais rápido!", "挑战成功：快了 %@！"),
"Défi · %@": ("Challenge · %@", "Uitdaging · %@", "Desafio · %@", "挑战 · %@"),
"Défis gagnés": ("Challenges won", "Gewonnen uitdagingen", "Desafios ganhos", "赢得的挑战"),
"Effacer": ("Erase", "Wissen", "Apagar", "擦除"),
"Effacer l'erreur": ("Erase the mistake", "Fout wissen", "Apagar o erro", "擦除错误"),
# --- 1.1.0 : indice « note fausse » ---
"Une de tes notes est fausse": ("One of your notes is wrong", "Een van je notities klopt niet", "Uma das tuas notas está errada", "你的一个笔记有误"),
"Dans ce bloc, une case a perdu le bon chiffre de ses notes.": ("In this box, a cell has lost the right number from its notes.", "In dit blok mist een vakje het juiste cijfer in zijn notities.", "Neste bloco, uma casa perdeu o número certo das suas notas.", "这个宫里，有一格的笔记中缺少了正确的数字。"),
"Le bon chiffre manque dans les notes de cette case.": ("The right number is missing from this cell's notes.", "Het juiste cijfer ontbreekt in de notities van dit vakje.", "Falta o número certo nas notas desta casa.", "这一格的笔记中缺少正确的数字。"),
"Corriger la note": ("Fix the note", "Notitie verbeteren", "Corrigir a nota", "修正笔记"),
# --- 1.1.0 : notes en symboles, couleurs des chiffres, sets personnels ---
"Notes en symboles": ("Notes as symbols", "Notities als symbolen", "Notas em símbolos", "笔记用符号"),
"Remplace les chiffres 1 à 9 dans les cases et sur le pavé. Les indices et les explications parlent toujours en chiffres, et VoiceOver lit toujours le chiffre.": ("Replaces the numbers 1 to 9 in the cells and on the keypad. Hints and explanations always talk in numbers, and VoiceOver always reads the number.", "Vervangt de cijfers 1 tot 9 in de vakjes en op het toetsenblok. Hints en uitleg spreken altijd in cijfers, en VoiceOver leest altijd het cijfer voor.", "Substitui os números 1 a 9 nas casas e no teclado. As dicas e as explicações falam sempre em números, e o VoiceOver lê sempre o número.", "在格子和键盘上替代数字 1 到 9。提示和讲解始终使用数字，VoiceOver 也始终朗读数字。"),
"Le petit chiffre aide à suivre les explications et à distinguer les symboles sans les couleurs.": ("The small number helps you follow explanations and tell symbols apart without colours.", "Het kleine cijfer helpt om de uitleg te volgen en symbolen zonder kleur te onderscheiden.", "O número pequeno ajuda a seguir as explicações e a distinguir os símbolos sem as cores.", "小数字有助于理解讲解，并在不依赖颜色的情况下区分符号。"),
"Notes en symboles : chaque note est un mini-symbole, à la place de son chiffre dans la case. Activé d'office pour les formes et tes propres symboles ; les dessins détaillés (fruits, animaux, chats) restent en chiffres, plus lisibles en tout petit, mais tu peux changer ce réglage pour chaque jeu.": ("Notes as symbols: each note is a mini symbol, in its number's place in the cell. On by default for shapes and your own symbols; detailed drawings (fruit, animals, cats) stay as numbers, easier to read when tiny, but you can change this for each set.", "Notities als symbolen: elke notitie is een mini-symbool, op de plek van zijn cijfer in het vakje. Standaard aan voor vormen en je eigen symbolen; gedetailleerde tekeningen (fruit, dieren, katten) blijven cijfers, die klein beter leesbaar zijn, maar je kunt dit per set wijzigen.", "Notas em símbolos: cada nota é um mini-símbolo, no lugar do seu número na casa. Ativado por omissão para as formas e os teus próprios símbolos; os desenhos detalhados (frutas, animais, gatos) ficam em números, mais legíveis em ponto pequeno, mas podes mudar isto para cada conjunto.", "笔记用符号：每个笔记显示为一个迷你符号，位于格子中该数字的位置。形状和你自己的符号默认开启；细节较多的图案（水果、动物、猫）默认仍用数字，缩小后更易辨认，但你可以为每套符号单独更改。"),
"Couleurs des chiffres": ("Number colours", "Kleuren van de cijfers", "Cores dos números", "数字颜色"),
"Désactivé": ("Off", "Uit", "Desativado", "关闭"),
"Une couleur pour chaque chiffre, dans la grille, sur le pavé et dans les notes.": ("A colour for each number, in the grid, on the keypad and in notes.", "Een kleur voor elk cijfer, in het rooster, op het toetsenblok en in de notities.", "Uma cor para cada número, na grelha, no teclado e nas notas.", "为每个数字设置颜色，用于盘面、键盘和笔记。"),
"Une couleur par chiffre": ("One colour per number", "Eén kleur per cijfer", "Uma cor por número", "每个数字一种颜色"),
"Dans la grille, un chiffre donné est plus gras et un chiffre saisi porte un point. Les dessins en couleurs (fruits, animaux, chats, tes images) ne sont pas teintés : leur petit chiffre et leurs notes en chiffres prennent la couleur. Une erreur reste rouge.": ("In the grid, a given number is bolder and an entered number has a dot. Colour drawings (fruit, animals, cats, your images) are not tinted: their small number and their number notes take the colour. A mistake stays red.", "In het rooster is een gegeven cijfer vetter en heeft een ingevuld cijfer een stip. Gekleurde tekeningen (fruit, dieren, katten, je eigen afbeeldingen) worden niet ingekleurd: hun kleine cijfer en hun notities in cijfers krijgen de kleur. Een fout blijft rood.", "Na grelha, um número dado fica mais carregado e um número introduzido tem um ponto. Os desenhos a cores (frutas, animais, gatos, as tuas imagens) não são tingidos: o número pequeno e as notas em números ficam com a cor. Um erro continua vermelho.", "在盘面中，题目数字更粗，填入的数字带一个圆点。彩色图案（水果、动物、猫、你的图片）不会被着色：它们的小数字和数字笔记会使用该颜色。错误仍显示为红色。"),
"Palettes prêtes": ("Ready-made palettes", "Kant-en-klare paletten", "Paletas prontas", "预设配色"),
"Arc-en-ciel": ("Rainbow", "Regenboog", "Arco-íris", "彩虹"),
"Daltonisme (Okabe-Ito)": ("Colour blindness (Okabe-Ito)", "Kleurenblindheid (Okabe-Ito)", "Daltonismo (Okabe-Ito)", "色盲友好（Okabe-Ito）"),
"Pierres précieuses": ("Gemstones", "Edelstenen", "Pedras preciosas", "宝石"),
"Les trois palettes restent lisibles sur toutes les grilles, en clair comme en sombre. « Daltonisme » reprend les teintes d'Okabe et Ito, choisies pour rester distinctes avec les formes de daltonisme les plus courantes.": ("All three palettes stay readable on every grid, light or dark. “Colour blindness” uses the Okabe and Ito hues, chosen to stay distinct with the most common forms of colour blindness.", "De drie paletten blijven leesbaar op elk rooster, licht of donker. „Kleurenblindheid” gebruikt de tinten van Okabe en Ito, gekozen om te onderscheiden te blijven bij de meest voorkomende vormen van kleurenblindheid.", "As três paletas mantêm-se legíveis em todas as grelhas, em claro ou em escuro. «Daltonismo» usa as tonalidades de Okabe e Ito, escolhidas para continuarem distintas nas formas de daltonismo mais comuns.", "三种配色在所有盘面上都清晰可读，浅色深色皆可。“色盲友好”采用 Okabe 和 Ito 的色调，在最常见的色盲类型下也能区分。"),
"Un avertissement apparaît quand une couleur est peu lisible sur le fond de la grille du thème %@ (contraste inférieur à 3:1), en clair ou en sombre. Il ne bloque rien.": ("A warning appears when a colour is hard to read on the grid background of the %@ theme (contrast below 3:1), light or dark. It doesn't block anything.", "Er verschijnt een waarschuwing als een kleur slecht leesbaar is op de achtergrond van het rooster in het thema %@ (contrast lager dan 3:1), licht of donker. Het blokkeert niets.", "Aparece um aviso quando uma cor é pouco legível no fundo da grelha do tema %@ (contraste inferior a 3:1), em claro ou em escuro. Não bloqueia nada.", "当某个颜色在“%@”主题的盘面背景上不易辨认时（对比度低于 3:1，浅色或深色），会显示提醒。不会阻止使用。"),
"Chiffre %lld": ("Number %lld", "Cijfer %lld", "Número %lld", "数字 %lld"),
"Peu lisible %1$@ (contraste %2$@:1)": ("Hard to read %1$@ (contrast %2$@:1)", "Slecht leesbaar %1$@ (contrast %2$@:1)", "Pouco legível %1$@ (contraste %2$@:1)", "%1$@不易辨认（对比度 %2$@:1）"),
"en clair": ("in light mode", "in licht", "em claro", "浅色模式下"),
"en sombre": ("in dark mode", "in donker", "em escuro", "深色模式下"),
"en clair et en sombre": ("in light and dark mode", "in licht en donker", "em claro e em escuro", "浅色和深色模式下"),
"Mes symboles": ("My symbols", "Mijn symbolen", "Os meus símbolos", "我的符号"),
"Mes symboles %lld": ("My symbols %lld", "Mijn symbolen %lld", "Os meus símbolos %lld", "我的符号 %lld"),
"Complet": ("Complete", "Volledig", "Completo", "已完整"),
"Nouveau jeu de symboles": ("New symbol set", "Nieuwe symboolset", "Novo conjunto de símbolos", "新建符号集"),
"Nom": ("Name", "Naam", "Nome", "名称"),
"Créer": ("Create", "Maken", "Criar", "创建"),
"Import impossible": ("Import failed", "Importeren mislukt", "Importação impossível", "无法导入"),
"Choisis une image pour chacun des chiffres 1 à 9, depuis tes photos ou depuis Fichiers (PNG, JPEG, HEIC ou SVG). Les images sont réduites et gardées sur cet appareil seulement : elles ne sont jamais envoyées, et une grille partagée n'emporte que son code, jamais tes images. 10 jeux au plus.": ("Choose an image for each of the numbers 1 to 9, from your photos or from Files (PNG, JPEG, HEIC or SVG). Images are reduced and kept on this device only: they are never sent, and a shared grid only carries its code, never your images. Up to 10 sets.", "Kies een afbeelding voor elk van de cijfers 1 tot 9, uit je foto's of uit Bestanden (PNG, JPEG, HEIC of SVG). Afbeeldingen worden verkleind en alleen op dit apparaat bewaard: ze worden nooit verstuurd, en een gedeeld rooster bevat alleen zijn code, nooit je afbeeldingen. Maximaal 10 sets.", "Escolhe uma imagem para cada um dos números 1 a 9, nas tuas fotos ou em Ficheiros (PNG, JPEG, HEIC ou SVG). As imagens são reduzidas e guardadas só neste dispositivo: nunca são enviadas, e uma grelha partilhada leva só o seu código, nunca as tuas imagens. 10 conjuntos no máximo.", "为数字 1 到 9 各选择一张图片，可来自照片或“文件”（PNG、JPEG、HEIC 或 SVG）。图片会被缩小，并只保存在本设备上：绝不会被发送，分享盘面时只包含代码，不含你的图片。最多 10 套。"),
"Chiffre %lld : choisir une image": ("Number %lld: choose an image", "Cijfer %lld: kies een afbeelding", "Número %lld: escolher uma imagem", "数字 %lld：选择图片"),
"Chiffre %lld : remplacer l'image": ("Number %lld: replace the image", "Cijfer %lld: vervang de afbeelding", "Número %lld: substituir a imagem", "数字 %lld：替换图片"),
"Le jeu est complet : choisis-le dans Apparence › Symboles.": ("The set is complete: choose it in Appearance › Symbols.", "De set is volledig: kies hem in Weergave › Symbolen.", "O conjunto está completo: escolhe-o em Aparência › Símbolos.", "这套符号已完整：可在“外观 › 符号”中选用。"),
"Supprimer ce jeu": ("Delete this set", "Deze set verwijderen", "Apagar este conjunto", "删除这套符号"),
"Image du chiffre %lld": ("Image for number %lld", "Afbeelding voor cijfer %lld", "Imagem do número %lld", "数字 %lld 的图片"),
"Photothèque": ("Photo library", "Fotobibliotheek", "Fototeca", "照片图库"),
"Fichiers": ("Files", "Bestanden", "Ficheiros", "文件"),
"Supprimer ce jeu de symboles ?": ("Delete this symbol set?", "Deze symboolset verwijderen?", "Apagar este conjunto de símbolos?", "删除这套符号？"),
"Ses images seront effacées de cet appareil.": ("Its images will be erased from this device.", "De afbeeldingen worden van dit apparaat gewist.", "As suas imagens serão apagadas deste dispositivo.", "其图片将从本设备删除。"),
"Image à recadrer": ("Image to crop", "Bij te snijden afbeelding", "Imagem a recortar", "待裁剪的图片"),
"Zoom": ("Zoom", "Zoom", "Zoom", "缩放"),
"Déplace et zoome pour cadrer le carré.": ("Move and zoom to frame the square.", "Verschuif en zoom om het vierkant te kaderen.", "Move e amplia para enquadrar o quadrado.", "移动并缩放以框选正方形。"),
"Recadrer": ("Crop", "Bijsnijden", "Recortar", "裁剪"),
"Ce fichier est trop lourd (30 Mo au plus, 512 Ko pour un SVG).": ("This file is too large (30 MB at most, 512 KB for an SVG).", "Dit bestand is te groot (maximaal 30 MB, 512 kB voor een SVG).", "Este ficheiro é demasiado grande (30 MB no máximo, 512 KB para um SVG).", "文件过大（最大 30 MB，SVG 最大 512 KB）。"),
"Cette image est trop grande (16 000 pixels de côté au plus).": ("This image is too big (16,000 pixels per side at most).", "Deze afbeelding is te groot (maximaal 16.000 pixels per zijde).", "Esta imagem é demasiado grande (16 000 píxeis de lado no máximo).", "图片尺寸过大（每边最多 16000 像素）。"),
"Ce fichier n'est pas une image lisible (PNG, JPEG, HEIC ou SVG).": ("This file isn't a readable image (PNG, JPEG, HEIC or SVG).", "Dit bestand is geen leesbare afbeelding (PNG, JPEG, HEIC of SVG).", "Este ficheiro não é uma imagem legível (PNG, JPEG, HEIC ou SVG).", "此文件不是可读取的图片（PNG、JPEG、HEIC 或 SVG）。"),
"Ce SVG contient des scripts ou des liens vers d'autres fichiers : il n'est pas accepté.": ("This SVG contains scripts or links to other files: it isn't accepted.", "Deze SVG bevat scripts of verwijzingen naar andere bestanden: hij wordt niet geaccepteerd.", "Este SVG contém scripts ou ligações para outros ficheiros: não é aceite.", "此 SVG 含有脚本或指向其他文件的链接，无法接受。"),
"Ce SVG n'a pas pu être dessiné.": ("This SVG couldn't be drawn.", "Deze SVG kon niet worden getekend.", "Não foi possível desenhar este SVG.", "无法绘制此 SVG。"),
"Tu as déjà 10 jeux personnels : supprimes-en un pour en créer un autre.": ("You already have 10 personal sets: delete one to create another.", "Je hebt al 10 eigen sets: verwijder er een om een nieuwe te maken.", "Já tens 10 conjuntos pessoais: apaga um para criar outro.", "你已有 10 套自定义符号：删除一套后才能新建。"),
# --- 1.1.0 : Réglages › Apparence ---
"Couleurs, grille et symboles": ("Colours, grid and symbols", "Kleuren, rooster en symbolen", "Cores, grelha e símbolos", "颜色、盘面和符号"),
"Six thèmes de couleurs, trois styles de grille, trois polices, une couleur par chiffre et des symboles (formes, fruits, animaux, chats ou tes propres images) à la place des chiffres. Tout est gratuit.": ("Six colour themes, three grid styles, three fonts, a colour per number and symbols (shapes, fruit, animals, cats or your own images) instead of numbers. Everything is free.", "Zes kleurthema's, drie roosterstijlen, drie lettertypen, een kleur per cijfer en symbolen (vormen, fruit, dieren, katten of je eigen afbeeldingen) in plaats van cijfers. Alles is gratis.", "Seis temas de cores, três estilos de grelha, três tipos de letra, uma cor por número e símbolos (formas, frutas, animais, gatos ou as tuas próprias imagens) em vez de números. Tudo é gratuito.", "六种颜色主题、三种盘面样式、三种字体、每个数字的颜色，以及可替代数字的符号（形状、水果、动物、猫或你自己的图片）。全部免费。"),
"Aperçu": ("Preview", "Voorbeeld", "Pré-visualização", "预览"),
"Aperçu de la grille": ("Grid preview", "Voorbeeld van het rooster", "Pré-visualização da grelha", "盘面预览"),
"L'aperçu montre un chiffre donné, des chiffres saisis, la case sélectionnée, une case de notes et une erreur.": ("The preview shows a given number, entered numbers, the selected cell, a cell with notes and a mistake.", "Het voorbeeld toont een gegeven cijfer, ingevulde cijfers, het geselecteerde vakje, een vakje met notities en een fout.", "A pré-visualização mostra um número dado, números introduzidos, a casa selecionada, uma casa com notas e um erro.", "预览显示了题目数字、填入的数字、选中的格子、带笔记的格子和一个错误。"),
"Couleurs": ("Colours", "Kleuren", "Cores", "颜色"),
"Mode": ("Mode", "Modus", "Modo", "模式"),
"Chaque thème existe en clair et en sombre. Les couleurs des erreurs, des indices, de la série et des niveaux restent les mêmes.": ("Every theme comes in light and dark. The colours of mistakes, hints, the streak and the levels stay the same.", "Elk thema bestaat in licht en donker. De kleuren van fouten, hints, de reeks en de niveaus blijven gelijk.", "Cada tema existe em claro e em escuro. As cores dos erros, das dicas, da série e dos níveis mantêm-se.", "每个主题都有浅色和深色两种。错误、提示、连胜和难度的颜色保持不变。"),
"Indigo": ("Indigo", "Indigo", "Índigo", "靛蓝"),
"Océan": ("Ocean", "Oceaan", "Oceano", "海洋"),
"Forêt": ("Forest", "Bos", "Floresta", "森林"),
"Sable": ("Sand", "Zand", "Areia", "沙"),
"Rose": ("Rose", "Roze", "Rosa", "玫瑰"),
"Graphite": ("Graphite", "Grafiet", "Grafite", "石墨"),
"Grille": ("Grid", "Rooster", "Grelha", "盘面"),
"Style de grille": ("Grid style", "Roosterstijl", "Estilo da grelha", "盘面样式"),
"Classique": ("Classic", "Klassiek", "Clássico", "经典"),
"Contrasté": ("High contrast", "Contrastrijk", "Contrastado", "高对比"),
"Doux": ("Soft", "Zacht", "Suave", "柔和"),
"Police des chiffres": ("Number font", "Lettertype van de cijfers", "Tipo de letra dos números", "数字字体"),
"Arrondie": ("Rounded", "Afgerond", "Arredondada", "圆体"),
"Sérif": ("Serif", "Schreef", "Serifada", "衬线"),
"Monospace": ("Monospace", "Monospace", "Monoespaçada", "等宽"),
"Classique : le style d'origine. Contrasté : traits plus marqués. Doux : coins arrondis. Le style s'applique à toutes les grilles : jeu, bac à sable, explication et replay.": ("Classic: the original style. High contrast: bolder lines. Soft: rounded corners. The style applies to every grid: game, sandbox, explanation and replay.", "Klassiek: de oorspronkelijke stijl. Contrastrijk: duidelijkere lijnen. Zacht: afgeronde hoeken. De stijl geldt voor alle roosters: spel, zandbak, uitleg en herhaling.", "Clássico: o estilo original. Contrastado: linhas mais marcadas. Suave: cantos arredondados. O estilo aplica-se a todas as grelhas: jogo, caixa de areia, explicação e repetição.", "经典：原始样式。高对比：线条更粗。柔和：圆角。样式适用于所有盘面：游戏、沙盒、讲解和回放。"),
"Symboles": ("Symbols", "Symbolen", "Símbolos", "符号"),
"Chiffres": ("Numbers", "Cijfers", "Números", "数字"),
"Formes": ("Shapes", "Vormen", "Formas", "形状"),
"Fruits": ("Fruit", "Fruit", "Frutas", "水果"),
"Animaux": ("Animals", "Dieren", "Animais", "动物"),
"Chats": ("Cats", "Katten", "Gatos", "猫"),
"Petit chiffre dans le coin": ("Small number in the corner", "Klein cijfer in de hoek", "Número pequeno no canto", "角落小数字"),
"Ces réglages ne changent que l'affichage : les codes de grille, les scores, les classements et les messages partagés restent les mêmes. Tout est gratuit.": ("These settings only change the display: grid codes, scores, leaderboards and shared messages stay the same. Everything is free.", "Deze instellingen veranderen alleen de weergave: roostercodes, scores, ranglijsten en gedeelde berichten blijven gelijk. Alles is gratis.", "Estas definições só mudam a apresentação: os códigos das grelhas, as pontuações, as classificações e as mensagens partilhadas mantêm-se. Tudo é gratuito.", "这些设置只改变显示：盘面代码、分数、排行榜和分享的消息都不变。全部免费。"),
"Licences": ("Licences", "Licenties", "Licenças", "许可"),
"Images": ("Images", "Afbeeldingen", "Imagens", "图片"),
"Les jeux de symboles « Fruits » et « Animaux » utilisent des images Fluent Emoji de Microsoft (style Flat), sous licence MIT. Les formes et les chats ont été dessinés pour Sudokuno.": ("The “Fruit” and “Animals” symbol sets use Microsoft Fluent Emoji images (Flat style), under the MIT licence. The shapes and the cats were drawn for Sudokuno.", "De symboolsets „Fruit” en „Dieren” gebruiken afbeeldingen van Microsoft Fluent Emoji (Flat-stijl), onder de MIT-licentie. De vormen en de katten zijn voor Sudokuno getekend.", "Os conjuntos de símbolos «Frutas» e «Animais» usam imagens Fluent Emoji da Microsoft (estilo Flat), sob licença MIT. As formas e os gatos foram desenhados para o Sudokuno.", "“水果”和“动物”符号集使用了 Microsoft 的 Fluent Emoji 图片（Flat 风格），采用 MIT 许可。形状和猫是为 Sudokuno 绘制的。"),
"Effacer les notes automatiquement": ("Auto-remove notes", "Notities automatisch wissen", "Apagar notas automaticamente", "自动清除笔记"),
"Entrer un code": ("Enter a code", "Code invoeren", "Introduzir código", "输入代码"),
"Erreurs": ("Mistakes", "Fouten", "Erros", "错误"),
"Essaie cette grille Sudokuno (%@) !": ("Try this Sudokuno puzzle (%@)!", "Probeer deze Sudokuno-puzzel (%@)!", "Experimenta esta grelha Sudokuno (%@)!", "试试这道 Sudokuno 谜题（%@）！"),
"Expert": ("Expert", "Expert", "Especialista", "专家"),
"Facile": ("Easy", "Makkelijk", "Fácil", "简单"),
"Fais le Sudoku du jour pour la prolonger !": ("Play the Daily Sudoku to keep it going!", "Speel de Sudoku van de dag om hem te verlengen!", "Faz o Sudoku do dia para a prolongar!", "完成今日数独来延续连胜！"),
"Fermer": ("Close", "Sluiten", "Fechar", "关闭"),
"Fermer l'indice": ("Close hint", "Hint sluiten", "Fechar dica", "关闭提示"),
"Game Center": ("Game Center", "Game Center", "Game Center", "Game Center"),
"Gels": ("Freezes", "Bevriezingen", "Congelamentos", "冻结"),
"Grille %@ terminée": ("%@ puzzle completed", "%@-puzzel voltooid", "Grelha %@ concluída", "%@谜题已完成"),
"Grille d'un jour passé réussie": ("Past daily puzzle completed", "Puzzel van een eerdere dag voltooid", "Grelha de um dia anterior concluída", "已完成往日谜题"),
"Grille partagée terminée": ("Shared puzzle completed", "Gedeelde puzzel voltooid", "Grelha partilhada concluída", "分享的谜题已完成"),
"Grille partagée": ("Shared puzzle", "Gedeelde puzzel", "Grelha partilhada", "分享的谜题"),
"Grille partagée · %@": ("Shared puzzle · %@", "Gedeelde puzzel · %@", "Grelha partilhada · %@", "分享的谜题 · %@"),
"Grille trouvée": ("Puzzle found", "Puzzel gevonden", "Grelha encontrada", "已找到谜题"),
"Grilles du jour": ("Daily puzzles", "Dagpuzzels", "Grelhas do dia", "每日谜题"),
"Grilles réussies": ("Puzzles completed", "Voltooide puzzels", "Grelhas concluídas", "完成的谜题"),
"Heure": ("Time", "Tijd", "Hora", "时间"),
"Il y a une erreur": ("There's a mistake", "Er zit een fout in", "Há um erro", "有一个错误"),
"Indice": ("Hint", "Hint", "Dica", "提示"),
"Indices": ("Hints", "Hints", "Dicas", "提示"),
"Indices (3 par grille)": ("Hints (3 per puzzle)", "Hints (3 per puzzel)", "Dicas (3 por grelha)", "提示（每题 3 次）"),
"Jalons": ("Milestones", "Mijlpalen", "Marcos", "里程碑"),
"Jeu": ("Game", "Spel", "Jogo", "游戏"),
"Jouer": ("Play", "Spelen", "Jogar", "开始"),
"Lance ta série": ("Start your streak", "Start je reeks", "Começa a tua série", "开启连胜"),
"Lance une nouvelle grille": ("Starts a new puzzle", "Start een nieuwe puzzel", "Começa uma nova grelha", "开始新谜题"),
"Langue": ("Language", "Taal", "Idioma", "语言"),
"Langue de l'appareil": ("Device language", "Taal van het apparaat", "Idioma do dispositivo", "跟随设备"),
"Le Sudoku du jour est prêt. Lance ta série 🔥": ("The Daily Sudoku is ready. Start your streak 🔥", "De Sudoku van de dag staat klaar. Start je reeks 🔥", "O Sudoku do dia está pronto. Começa a tua série 🔥", "今日数独已就绪，开启你的连胜 🔥"),
"Le nombre d'indices utilisés apparaît à la fin de la partie, dans les messages partagés et dans les classements Game Center. Le réglage s'applique aux nouvelles parties.": ("The number of hints used appears at the end of the game, in shared messages and in Game Center leaderboards. The setting applies to new games.", "Het aantal gebruikte hints verschijnt aan het einde van de partij, in gedeelde berichten en in de Game Center-ranglijsten. De instelling geldt voor nieuwe partijen.", "O número de dicas usadas aparece no fim do jogo, nas mensagens partilhadas e nas classificações do Game Center. A definição aplica-se aos novos jogos.", "使用的提示次数会显示在游戏结束时、分享的消息以及 Game Center 排行榜中。此设置对新游戏生效。"),
"Ligne %1$lld, colonne %2$lld": ("Row %1$lld, column %2$lld", "Rij %1$lld, kolom %2$lld", "Linha %1$lld, coluna %2$lld", "第 %1$lld 行，第 %2$lld 列"),
"Meilleur temps": ("Best time", "Beste tijd", "Melhor tempo", "最佳时间"),
"Montrer la case": ("Show the cell", "Toon het vakje", "Mostrar a casa", "显示格子"),
"Moyen": ("Medium", "Gemiddeld", "Médio", "中等"),
"Niveau": ("Level", "Niveau", "Nível", "难度"),
"Niveau %@ débloqué !": ("%@ level unlocked!", "Niveau %@ ontgrendeld!", "Nível %@ desbloqueado!", "已解锁%@难度！"),
"Niveau verrouillé": ("Level locked", "Niveau vergrendeld", "Nível bloqueado", "难度未解锁"),
"Objectif · %1$lld/%2$lld victoires en %3$@": ("Goal · %1$lld/%2$lld wins in %3$@", "Doel · %1$lld/%2$lld overwinningen in %3$@", "Objetivo · %1$lld/%2$lld vitórias em %3$@", "目标 · 在%3$@中获胜 %1$lld/%2$lld 次"),
"Palier %@ atteint !": ("%@ milestone reached!", "Mijlpaal %@ bereikt!", "Marco de %@ atingido!", "已达到%@里程碑！"),
"Niveaux": ("Levels", "Niveaus", "Níveis", "难度"),
"Non connecté. Connecte-toi dans Réglages › Game Center pour apparaître dans les classements.": ("Not signed in. Sign in under Settings › Game Center to appear on leaderboards.", "Niet ingelogd. Log in via Instellingen › Game Center om in de ranglijsten te verschijnen.", "Sessão não iniciada. Inicia sessão em Definições › Game Center para aparecer nas classificações.", "未登录。在 设置 › Game Center 中登录即可上榜。"),
"Note %lld": ("Note %lld", "Notitie %lld", "Nota %lld", "笔记 %lld"),
"Notes": ("Notes", "Notities", "Notas", "笔记"),
"Notes : oui": ("Notes: on", "Notities: aan", "Notas: sim", "笔记：开"),
"Notifications": ("Notifications", "Meldingen", "Notificações", "通知"),
"Nouveau record ! (avant : %@)": ("New record! (previous: %@)", "Nieuw record! (vorige: %@)", "Novo recorde! (antes: %@)", "新纪录！（之前：%@）"),
"Nouvelle grille %@": ("New %@ puzzle", "Nieuwe puzzel %@", "Nova grelha %@", "新的%@谜题"),
"OK": ("OK", "OK", "OK", "好"),
"Ouvrir Game Center": ("Open Game Center", "Game Center openen", "Abrir Game Center", "打开 Game Center"),
"Paire cachée": ("Hidden pair", "Verborgen paar", "Par escondido", "隐性数对"),
"Paire nue": ("Naked pair", "Naakt paar", "Par nu", "显性数对"),
"Paires et interactions bloc-ligne": ("Pairs and box-line interactions", "Paren en blok-lijninteracties", "Pares e interações bloco-linha", "数对与宫行列交互"),
"Parfait !": ("Perfect!", "Perfect!", "Perfeito!", "完美！"),
"Parfaites (0 indice, 0 erreur)": ("Perfect (0 hints, 0 mistakes)", "Perfect (0 hints, 0 fouten)", "Perfeitas (0 dicas, 0 erros)", "完美（0 提示，0 错误）"),
"Partager cette grille": ("Share this puzzle", "Deze puzzel delen", "Partilhar esta grelha", "分享此谜题"),
"Partager mon temps": ("Share my time", "Mijn tijd delen", "Partilhar o meu tempo", "分享我的成绩"),
"Parties commencées": ("Games started", "Gestarte partijen", "Jogos iniciados", "已开始的游戏"),
"Pense d'abord à éliminer des candidats (%@).": ("First, eliminate some candidates (%@).", "Elimineer eerst wat kandidaten (%@).", "Primeiro, elimina alguns candidatos (%@).", "先排除一些候选数（%@）。"),
"Plus d'options": ("More options", "Meer opties", "Mais opções", "更多选项"),
"Plus longue série": ("Longest streak", "Langste reeks", "Série mais longa", "最长连胜"),
"Pointage": ("Pointing", "Wijzende kandidaten", "Apontamento", "区块摒除"),
"Politique de confidentialité": ("Privacy policy", "Privacybeleid", "Política de privacidade", "隐私政策"),
"Prochaine grille dans %1$lld h %2$02lld": ("Next puzzle in %1$lldh %2$02lld", "Volgende puzzel over %1$lld u %2$02lld", "Próxima grelha dentro de %1$lld h %2$02lld", "下一题还有 %1$lld 小时 %2$02lld 分"),
"Préparation de la grille…": ("Preparing the puzzle…", "Puzzel wordt voorbereid…", "A preparar a grelha…", "正在准备谜题…"),
"Rappel de série": ("Streak reminder", "Reeksherinnering", "Lembrete da série", "连胜提醒"),
"Record": ("Best", "Record", "Recorde", "纪录"),
"Record %@": ("%@ record", "Record %@", "Recorde %@", "%@纪录"),
"Regarde %@.": ("Look at %@.", "Kijk naar %@.", "Olha para %@.", "看看%@。"),
"Relever le défi": ("Take the challenge", "Uitdaging aangaan", "Aceitar o desafio", "接受挑战"),
"Remis à zéro chaque jour à minuit UTC, avec la grille du jour.": ("Resets every day at midnight UTC, with the daily puzzle.", "Wordt elke dag om middernacht UTC gereset, samen met de dagpuzzel.", "Reinicia todos os dias à meia-noite UTC, com a grelha do dia.", "每天 UTC 午夜随每日谜题一起重置。"),
"Reprendre · %@": ("Resume · %@", "Hervatten · %@", "Retomar · %@", "继续 · %@"),
"Reviens demain pour la prolonger.": ("Come back tomorrow to keep it going.", "Kom morgen terug om hem te verlengen.", "Volta amanhã para a prolongar.", "明天再来延续连胜。"),
"Réduction bloc-ligne": ("Box/line reduction", "Blok-lijnreductie", "Redução bloco-linha", "行列区块摒除"),
"Réglages": ("Settings", "Instellingen", "Definições", "设置"),
"Réinitialiser": ("Reset", "Herstellen", "Repor", "重置"),
"Réinitialiser les statistiques": ("Reset statistics", "Statistieken herstellen", "Repor estatísticas", "重置统计"),
"Réussi en %@": ("Solved in %@", "Opgelost in %@", "Resolvido em %@", "用时 %@ 完成"),
"Réussis le Sudoku du jour pour allumer la flamme.": ("Solve the Daily Sudoku to light the flame.", "Los de Sudoku van de dag op om de vlam aan te steken.", "Resolve o Sudoku do dia para acender a chama.", "完成今日数独，点燃火焰。"),
"Révéler le chiffre": ("Reveal the number", "Cijfer onthullen", "Revelar o número", "显示数字"),
"Sans aide": ("No assists", "Zonder hulp", "Sem ajuda", "无辅助"),
"Sans indice": ("No hints", "Zonder hints", "Sem dicas", "无提示"),
"Singleton caché": ("Hidden single", "Verborgen single", "Único escondido", "隐性唯一"),
"Singleton nu": ("Naked single", "Naakte single", "Único nu", "唯一候选数"),
"Singletons : idéal pour démarrer": ("Singles: perfect to get started", "Singles: ideaal om te beginnen", "Únicos: ideal para começar", "唯一数：适合入门"),
"Sombre": ("Dark", "Donker", "Escuro", "深色"),
"Statistiques": ("Statistics", "Statistieken", "Estatísticas", "统计"),
"Succès": ("Achievements", "Prestaties", "Conquistas", "成就"),
"Sudoku du jour": ("Daily Sudoku", "Sudoku van de dag", "Sudoku do dia", "每日数独"),
"Sudoku du jour réussi": ("Daily Sudoku solved", "Sudoku van de dag opgelost", "Sudoku do dia resolvido", "每日数独已完成"),
"Sudoku du jour · %@": ("Daily Sudoku · %@", "Sudoku van de dag · %@", "Sudoku do dia · %@", "每日数独 · %@"),
"Sudokuno": ("Sudokuno", "Sudokuno", "Sudokuno", "Sudokuno"),
"Sudokuno est gratuit, sans publicité et sans suivi. Les seuls achats sont des dons facultatifs. Tes données restent sur ton appareil.": ("Sudokuno is free, ad-free and tracking-free. The only purchases are optional tips. Your data stays on your device.", "Sudokuno is gratis, zonder advertenties en zonder tracking. De enige aankopen zijn vrijwillige fooien. Je gegevens blijven op je apparaat.", "O Sudokuno é gratuito, sem publicidade e sem rastreio. As únicas compras são donativos opcionais. Os teus dados ficam no teu dispositivo.", "Sudokuno 免费、无广告、无追踪。唯一的购买项目是自愿打赏。你的数据只保存在设备上。"),
"Surligner les chiffres identiques": ("Highlight identical numbers", "Gelijke cijfers markeren", "Destacar números iguais", "高亮相同数字"),
"Surligner les conflits": ("Highlight conflicts", "Conflicten markeren", "Destacar conflitos", "高亮冲突"),
"Surligner ligne, colonne et bloc": ("Highlight row, column and box", "Rij, kolom en blok markeren", "Destacar linha, coluna e bloco", "高亮行、列和宫"),
"Système": ("System", "Systeem", "Sistema", "系统"),
"Série": ("Streak", "Reeks", "Série", "连胜"),
"Série actuelle": ("Current streak", "Huidige reeks", "Série atual", "当前连胜"),
"Série en cours": ("Current streak", "Huidige reeks", "Série atual", "当前连胜"),
"Série, statistiques, objectifs de progression et parties en cours seront effacés.": ("Streak, statistics, progression goals and games in progress will be erased.", "Reeks, statistieken, voortgangsdoelen en lopende partijen worden gewist.", "A série, as estatísticas, os objetivos de progressão e os jogos em curso serão apagados.", "连胜、统计、进度目标和进行中的游戏都将被清除。"),
"Ta grille en cours sera perdue.": ("Your current puzzle will be lost.", "Je huidige puzzel gaat verloren.", "A tua grelha atual será perdida.", "当前谜题的进度将会丢失。"),
"Taux de réussite": ("Success rate", "Slagingspercentage", "Taxa de sucesso", "完成率"),
"Temps": ("Time", "Tijd", "Tempo", "时间"),
"Temps moyen": ("Average time", "Gemiddelde tijd", "Tempo médio", "平均时间"),
"Thème": ("Theme", "Thema", "Tema", "主题"),
"Touche un jour passé pour rejouer sa grille (sans effet sur la série).": ("Tap a past day to replay its puzzle (doesn't affect your streak).", "Tik op een eerdere dag om die puzzel opnieuw te spelen (telt niet mee voor je reeks).", "Toca num dia anterior para voltar a jogar a grelha (sem efeito na série).", "点击过去的日期可重玩当天谜题（不影响连胜）。"),
"Tout réinitialiser ?": ("Reset everything?", "Alles herstellen?", "Repor tudo?", "全部重置？"),
"Triplet caché": ("Hidden triple", "Verborgen drietal", "Trio escondido", "隐性三数组"),
"Triplet nu": ("Naked triple", "Naakt drietal", "Trio nu", "显性三数组"),
"Triplets et X-Wing": ("Triples and X-Wing", "Drietallen en X-Wing", "Trios e X-Wing", "三数组与 X-Wing"),
"Un des chiffres de ce bloc est faux.": ("One of the numbers in this box is wrong.", "Eén van de cijfers in dit blok is fout.", "Um dos números deste bloco está errado.", "这个宫里有一个数字是错的。"),
"Une notification locale si le Sudoku du jour n'est pas encore fait. Rien n'est envoyé sur Internet.": ("A local notification if the Daily Sudoku isn't done yet. Nothing is sent over the internet.", "Een lokale melding als de Sudoku van de dag nog niet gedaan is. Er wordt niets via internet verstuurd.", "Uma notificação local se o Sudoku do dia ainda não estiver feito. Nada é enviado pela Internet.", "若今日数独尚未完成，将发送本地通知。不会通过互联网发送任何数据。"),
"Version": ("Version", "Versie", "Versão", "版本"),
"Vibrations": ("Haptics", "Trillingen", "Vibração", "振动"),
"Victoires": ("Wins", "Overwinningen", "Vitórias", "胜利"),
"Voir mes succès": ("View my achievements", "Mijn prestaties bekijken", "Ver as minhas conquistas", "查看我的成就"),
"cette zone": ("this area", "dit gebied", "esta zona", "这个区域"),
"erreur": ("mistake", "fout", "erro", "错误"),
"erreurs": ("mistakes", "fouten", "erros", "错误"),
"indices": ("hints", "hints", "dicas", "提示"),
"la colonne %lld": ("column %lld", "kolom %lld", "a coluna %lld", "第 %lld 列"),
"la ligne %lld": ("row %lld", "rij %lld", "a linha %lld", "第 %lld 行"),
"le bloc %lld": ("box %lld", "blok %lld", "o bloco %lld", "第 %lld 宫"),
"notes %@": ("notes %@", "notities %@", "notas %@", "笔记 %@"),
"record": ("best", "record", "recorde", "纪录"),
"temps": ("time", "tijd", "tempo", "时间"),
"vide": ("empty", "leeg", "vazia", "空"),
"À propos": ("About", "Over", "Sobre", "关于"),
"À toi de battre mon temps ! Code : %@": ("Can you beat my time? Code: %@", "Kun jij mijn tijd verslaan? Code: %@", "Consegues bater o meu tempo? Código: %@", "你能打破我的纪录吗？代码：%@"),
"💡 sans indice": ("💡 no hints", "💡 zonder hints", "💡 sem dicas", "💡 无提示"),
"🚫 sans aide": ("🚫 no assists", "🚫 zonder hulp", "🚫 sem ajuda", "🚫 无辅助"),
# --- Niveau Légende et chaînes ---
"Légende": ("Legend", "Legende", "Lenda", "传奇"),
"Légende · %@": ("Legend · %@", "Legende · %@", "Lenda · %@", "传奇 · %@"),
"Les grilles les plus dures du monde": ("The hardest puzzles in the world", "De moeilijkste puzzels ter wereld", "Os puzzles mais difíceis do mundo", "世界上最难的数独"),
"Chaînes : X-Chain, XY-Chain, AIC": ("Chains: X-Chain, XY-Chain, AIC", "Ketens: X-Chain, XY-Chain, AIC", "Cadeias: X-Chain, XY-Chain, AIC", "链：X-Chain、XY-Chain、AIC"),
"Chaîne d'inférences (AIC)": ("Alternating inference chain (AIC)", "Alternerende inferentieketen (AIC)", "Cadeia de inferências alternadas (AIC)", "交替推理链（AIC）"),
"Ces grilles sont célèbres dans le monde entier pour leur difficulté. Aucune technique de Sudokuno n'en vient à bout : il faudra de très longues chaînes de raisonnement, ou des essais.": (
    "These puzzles are famous around the world for their difficulty. None of Sudokuno's techniques can crack them: you will need very long chains of reasoning, or trial and error.",
    "Deze puzzels zijn wereldberoemd om hun moeilijkheid. Geen enkele techniek van Sudokuno kraakt ze: je hebt heel lange redeneerketens nodig, of moet gokken.",
    "Estes puzzles são famosos no mundo inteiro pela sua dificuldade. Nenhuma técnica do Sudokuno os resolve: vais precisar de cadeias de raciocínio muito longas, ou de tentativas.",
    "这些数独以难度闻名于世。Sudokuno 的任何技巧都无法解开它们：你需要非常长的推理链，或者反复尝试。"),
"Forums de passionnés": ("Enthusiast forums", "Fansforums", "Fóruns de entusiastas", "爱好者论坛"),
"Pas encore résolue": ("Not solved yet", "Nog niet opgelost", "Ainda não resolvido", "尚未解开"),
"Résolue · record %@": ("Solved · best %@", "Opgelost · record %@", "Resolvido · recorde %@", "已解开 · 最佳 %@"),
"Lance la grille": ("Starts the puzzle", "Start de puzzel", "Inicia o puzzle", "开始这个数独"),
"Publiée en 2006 par le mathématicien finlandais Arto Inkala, qui la présentait comme la grille la plus difficile du monde.": (
    "Published in 2006 by Finnish mathematician Arto Inkala, who presented it as the hardest sudoku in the world.",
    "In 2006 gepubliceerd door de Finse wiskundige Arto Inkala, die hem presenteerde als de moeilijkste sudoku ter wereld.",
    "Publicado em 2006 pelo matemático finlandês Arto Inkala, que o apresentou como o sudoku mais difícil do mundo.",
    "2006 年由芬兰数学家 Arto Inkala 发布，他称其为世界上最难的数独。"),
"Arto Inkala dit avoir mis trois mois à créer cette grille, encore plus dure qu'AI Escargot.": (
    "Arto Inkala says he spent three months creating this puzzle, even harder than AI Escargot.",
    "Arto Inkala zegt dat hij drie maanden aan deze puzzel werkte, die nog moeilijker is dan AI Escargot.",
    "Arto Inkala diz ter levado três meses a criar este puzzle, ainda mais difícil do que o AI Escargot.",
    "Arto Inkala 说他花了三个月创作这道题，比 AI Escargot 还要难。"),
"La « grille la plus difficile du monde » qui a fait le tour de la presse en juin 2012.": (
    "The \"world's hardest sudoku\" that made headlines around the world in June 2012.",
    "De \"moeilijkste sudoku ter wereld\" die in juni 2012 wereldwijd het nieuws haalde.",
    "O \"sudoku mais difícil do mundo\" que fez manchetes em junho de 2012.",
    "2012 年 6 月登上各大媒体的“世界最难数独”。"),
"Célèbre chez les spécialistes pour son motif presque symétrique en croix : l'une des grilles les plus dures connues.": (
    "Famous among experts for its almost symmetrical cross pattern: one of the hardest puzzles known.",
    "Bij kenners beroemd om zijn bijna symmetrische kruispatroon: een van de moeilijkste bekende puzzels.",
    "Famoso entre especialistas pelo seu padrão em cruz quase simétrico: um dos puzzles mais difíceis conhecidos.",
    "因近乎对称的十字图案而在高手中闻名：已知最难的数独之一。"),
"Longtemps en tête des classements de difficulté établis par les passionnés.": (
    "Long at the top of the difficulty rankings kept by enthusiasts.",
    "Stond lang bovenaan de moeilijkheidsranglijsten van liefhebbers.",
    "Esteve muito tempo no topo das classificações de dificuldade feitas pelos entusiastas.",
    "长期位居爱好者难度排行榜榜首。"),
"Jugée la plus difficile par les chercheurs Ercsey-Ravasz et Toroczkai, qui mesurent la difficulté comme du chaos.": (
    "Rated the hardest by researchers Ercsey-Ravasz and Toroczkai, who measure difficulty as chaos.",
    "Volgens onderzoekers Ercsey-Ravasz en Toroczkai, die moeilijkheid als chaos meten, de allermoeilijkste.",
    "Considerado o mais difícil pelos investigadores Ercsey-Ravasz e Toroczkai, que medem a dificuldade como caos.",
    "研究者 Ercsey-Ravasz 和 Toroczkai 以混沌度衡量难度，认为它是最难的。"),
"Une des grilles « insolubles » de SudokuWiki : aucune technique logique classique n'en vient à bout.": (
    "One of SudokuWiki's \"unsolvable\" puzzles: no classic logical technique can crack it.",
    "Een van de \"onoplosbare\" puzzels van SudokuWiki: geen klassieke logische techniek kraakt hem.",
    "Um dos puzzles \"insolúveis\" do SudokuWiki: nenhuma técnica lógica clássica o resolve.",
    "SudokuWiki 的“无解”数独之一：任何经典逻辑技巧都无法解开。"),
"Connexion à Google Play Jeux impossible pour le moment. Réessaie plus tard.": (
    "Couldn't sign in to Google Play Games right now. Please try again later.",
    "Inloggen bij Google Play Games lukt nu niet. Probeer het later opnieuw.",
    "Não foi possível iniciar sessão no Google Play Jogos. Tenta mais tarde.",
    "暂时无法登录 Google Play 游戏，请稍后再试。"),
# --- Mes grilles ---
"Mes grilles": ("My puzzles", "Mijn puzzels", "Os meus puzzles", "我的数独"),
"Créées": ("Created", "Gemaakt", "Criados", "我创建的"),
"Reçues": ("Received", "Ontvangen", "Recebidos", "收到的"),
"Aucune grille créée. Crée la tienne avec l'éditeur !": ("No puzzles created yet. Make your own with the editor!", "Nog geen puzzels gemaakt. Maak je eigen puzzel met de editor!", "Ainda não criaste puzzles. Cria o teu com o editor!", "还没有创建数独。用编辑器创建你自己的吧！"),
"Les grilles reçues par lien ou par code apparaîtront ici.": ("Puzzles you receive by link or code will appear here.", "Puzzels die je via een link of code ontvangt, verschijnen hier.", "Os puzzles recebidos por link ou código aparecerão aqui.", "通过链接或代码收到的数独会显示在这里。"),
"Pas encore jouée": ("Not played yet", "Nog niet gespeeld", "Ainda não jogado", "尚未开始"),
"Résolue · %@": ("Solved · %@", "Opgelost · %@", "Resolvido · %@", "已解开 · %@"),
"Terminé": ("Done", "Klaar", "Concluído", "完成"),
"Grille enregistrée": ("Puzzle saved", "Puzzel opgeslagen", "Puzzle guardado", "数独已保存"),
"Tu la retrouves dans Mes grilles. Tu peux en créer une nouvelle.": ("You'll find it in My puzzles. You can create a new one.", "Je vindt hem terug in Mijn puzzels. Je kunt een nieuwe maken.", "Encontra-lo em Os meus puzzles. Podes criar um novo.", "你可以在“我的数独”中找到它。现在可以创建新的了。"),
}

# Pluriels : clé -> {langue: (un, autre)}. Le français (source) est inclus pour « 1 jour » / « 2 jours ».
P = {
"Il manque %lld images": {
    "fr": ("Il manque %lld image", "Il manque %lld images"),
    "en": ("%lld image missing", "%lld images missing"),
    "nl": ("Nog %lld afbeelding nodig", "Nog %lld afbeeldingen nodig"),
    "pt-PT": ("Falta %lld imagem", "Faltam %lld imagens"),
    "zh-Hans": (None, "还缺 %lld 张图片")},
"Il manque %lld images : le jeu pourra être choisi quand les 9 chiffres auront la leur.": {
    "fr": ("Il manque %lld image : le jeu pourra être choisi quand les 9 chiffres auront la leur.", "Il manque %lld images : le jeu pourra être choisi quand les 9 chiffres auront la leur."),
    "en": ("%lld image missing: the set can be chosen once all 9 numbers have one.", "%lld images missing: the set can be chosen once all 9 numbers have one."),
    "nl": ("Nog %lld afbeelding nodig: de set kan gekozen worden zodra alle 9 cijfers er een hebben.", "Nog %lld afbeeldingen nodig: de set kan gekozen worden zodra alle 9 cijfers er een hebben."),
    "pt-PT": ("Falta %lld imagem: o conjunto poderá ser escolhido quando os 9 números tiverem a sua.", "Faltam %lld imagens: o conjunto poderá ser escolhido quando os 9 números tiverem a sua."),
    "zh-Hans": (None, "还缺 %lld 张图片：9 个数字都有图片后才能选用这套符号。")},
"%lld jours de série": {
    "fr": ("%lld jour de série", "%lld jours de série"),
    "en": ("%lld day streak", "%lld day streak"),
    "nl": ("%lld dag reeks", "%lld dagen reeks"),
    "pt-PT": ("%lld dia de série", "%lld dias de série"),
    "zh-Hans": (None, "连胜 %lld 天")},
"%lld gels de série": {
    "fr": ("%lld gel de série", "%lld gels de série"),
    "en": ("%lld streak freeze", "%lld streak freezes"),
    "nl": ("%lld reeksbevriezing", "%lld reeksbevriezingen"),
    "pt-PT": ("%lld congelamento de série", "%lld congelamentos de série"),
    "zh-Hans": (None, "%lld 次连胜冻结")},
"%lld erreurs": {
    "fr": ("%lld erreur", "%lld erreurs"),
    "en": ("%lld mistake", "%lld mistakes"),
    "nl": ("%lld fout", "%lld fouten"),
    "pt-PT": ("%lld erro", "%lld erros"),
    "zh-Hans": (None, "%lld 个错误")},
"Jalon atteint : %lld jours 🎉": {
    "fr": ("Jalon atteint : %lld jour 🎉", "Jalon atteint : %lld jours 🎉"),
    "en": ("Milestone reached: %lld day 🎉", "Milestone reached: %lld days 🎉"),
    "nl": ("Mijlpaal bereikt: %lld dag 🎉", "Mijlpaal bereikt: %lld dagen 🎉"),
    "pt-PT": ("Marco alcançado: %lld dia 🎉", "Marco alcançado: %lld dias 🎉"),
    "zh-Hans": (None, "达成里程碑：%lld 天 🎉")},
"%lld jours, atteint": {
    "fr": ("%lld jour, atteint", "%lld jours, atteint"),
    "en": ("%lld day, reached", "%lld days, reached"),
    "nl": ("%lld dag, bereikt", "%lld dagen, bereikt"),
    "pt-PT": ("%lld dia, alcançado", "%lld dias, alcançado"),
    "zh-Hans": (None, "%lld 天，已达成")},
"%lld jours, pas encore atteint": {
    "fr": ("%lld jour, pas encore atteint", "%lld jours, pas encore atteint"),
    "en": ("%lld day, not reached yet", "%lld days, not reached yet"),
    "nl": ("%lld dag, nog niet bereikt", "%lld dagen, nog niet bereikt"),
    "pt-PT": ("%lld dia, ainda não alcançado", "%lld dias, ainda não alcançado"),
    "zh-Hans": (None, "%lld 天，尚未达成")},
"Ta série de %lld jours t'attend 🔥 Le Sudoku du jour est prêt.": {
    "fr": ("Ta série de %lld jour t'attend 🔥 Le Sudoku du jour est prêt.", "Ta série de %lld jours t'attend 🔥 Le Sudoku du jour est prêt."),
    "en": ("Your %lld-day streak is waiting 🔥 The Daily Sudoku is ready.", "Your %lld-day streak is waiting 🔥 The Daily Sudoku is ready."),
    "nl": ("Je reeks van %lld dag wacht op je 🔥 De Sudoku van de dag staat klaar.", "Je reeks van %lld dagen wacht op je 🔥 De Sudoku van de dag staat klaar."),
    "pt-PT": ("A tua série de %lld dia está à tua espera 🔥 O Sudoku do dia está pronto.", "A tua série de %lld dias está à tua espera 🔥 O Sudoku do dia está pronto."),
    "zh-Hans": (None, "你的 %lld 天连胜在等你 🔥 今日数独已就绪。")},
"💡 %lld indices": {
    "fr": ("💡 %lld indice", "💡 %lld indices"),
    "en": ("💡 %lld hint", "💡 %lld hints"),
    "nl": ("💡 %lld hint", "💡 %lld hints"),
    "pt-PT": ("💡 %lld dica", "💡 %lld dicas"),
    "zh-Hans": (None, "💡 %lld 次提示")},
}

# Phrases dont la forme française source est maladroite au singulier : on fournit une valeur française explicite.
FR_OVERRIDE = {
"%1$lld indices utilisés sur %2$lld": "Indices utilisés : %1$lld sur %2$lld",
# Défaire un geste : « Annuler » en français, mais pas le « Cancel » des fenêtres dans les autres langues.
"Annuler le geste": "Annuler",
}
T["%1$lld indices utilisés sur %2$lld"] = ("%1$lld of %2$lld hints used", "%1$lld van %2$lld hints gebruikt", "%1$lld de %2$lld dicas usadas", "已用提示 %1$lld/%2$lld")

# --- Créateur, historique, soutien ---
T.update({
"Ajouter un chiffre suggéré": ("Add a suggested number", "Voorgesteld cijfer toevoegen", "Adicionar um número sugerido", "添加建议数字"),
"Analyse": ("Analysis", "Analyse", "Análise", "分析"),
"Aucune partie en cours.": ("No games in progress.", "Geen lopende partijen.", "Nenhum jogo em curso.", "没有进行中的游戏。"),
"Aucune solution : cette grille est impossible. Retire ou change un chiffre.": ("No solution: this puzzle is impossible. Remove or change a number.", "Geen oplossing: deze puzzel is onmogelijk. Verwijder of wijzig een cijfer.", "Sem solução: esta grelha é impossível. Retira ou muda um número.", "无解：此谜题无法完成。请删除或修改一个数字。"),
"Cette grille n'a pas de solution unique.": ("This puzzle doesn't have a unique solution.", "Deze puzzel heeft geen unieke oplossing.", "Esta grelha não tem solução única.", "此谜题没有唯一解。"),
"Code de ta grille": ("Your puzzle code", "Code van je puzzel", "Código da tua grelha", "你的谜题代码"),
"Conflit : un chiffre apparaît deux fois dans une ligne, une colonne ou un bloc.": ("Conflict: a number appears twice in a row, column or box.", "Conflict: een cijfer staat twee keer in een rij, kolom of blok.", "Conflito: um número aparece duas vezes numa linha, coluna ou bloco.", "冲突：某个数字在同一行、列或宫中出现了两次。"),
"Copier": ("Copy", "Kopiëren", "Copiar", "复制"),
"Créer une grille": ("Create a puzzle", "Puzzel maken", "Criar uma grelha", "创建谜题"),
"Demande des techniques au-delà des classiques.": ("Requires techniques beyond the classics.", "Vereist technieken voorbij de klassiekers.", "Exige técnicas além das clássicas.", "需要超越经典的技巧。"),
"Effacer toute la grille ?": ("Clear the whole puzzle?", "Hele puzzel wissen?", "Apagar a grelha toda?", "清空整个谜题？"),
"En cours": ("In progress", "Bezig", "Em curso", "进行中"),
"Glisse vers la gauche pour supprimer une partie.": ("Swipe left to delete a game.", "Veeg naar links om een partij te verwijderen.", "Desliza para a esquerda para apagar um jogo.", "向左滑动可删除游戏。"),
"Grille créée par un joueur": ("Player-made puzzle", "Door speler gemaakte puzzel", "Grelha criada por um jogador", "玩家自制谜题"),
"Grille créée · %@": ("Custom puzzle · %@", "Eigen puzzel · %@", "Grelha criada · %@", "自制谜题 · %@"),
"Grille valide : solution unique": ("Valid puzzle: unique solution", "Geldige puzzel: unieke oplossing", "Grelha válida: solução única", "有效谜题：唯一解"),
"Historique": ("History", "Geschiedenis", "Histórico", "历史"),
"Il faut au moins 17 chiffres pour qu'une grille ait une solution unique.": ("A puzzle needs at least 17 numbers to have a unique solution.", "Een puzzel heeft minstens 17 cijfers nodig voor een unieke oplossing.", "Uma grelha precisa de pelo menos 17 números para ter solução única.", "谜题至少需要 17 个数字才可能有唯一解。"),
"Jouer cette grille": ("Play this puzzle", "Deze puzzel spelen", "Jogar esta grelha", "玩这道谜题"),
"Le code contient toute ta grille : tes amis retrouvent exactement la même, même hors ligne.": ("The code contains your whole puzzle: your friends get exactly the same one, even offline.", "De code bevat je hele puzzel: je vrienden krijgen precies dezelfde, zelfs offline.", "O código contém a grelha inteira: os teus amigos obtêm exatamente a mesma, mesmo offline.", "代码包含整道谜题：朋友即使离线也能获得完全相同的谜题。"),
"Les grilles que tu termines apparaîtront ici.": ("Puzzles you complete will appear here.", "Puzzels die je voltooit verschijnen hier.", "As grelhas que concluíres aparecem aqui.", "你完成的谜题会显示在这里。"),
"Offre-moi un café": ("Buy me a coffee", "Trakteer me op een koffie", "Paga-me um café", "请我喝杯咖啡"),
"Partager": ("Share", "Delen", "Partilhar", "分享"),
"Pas encore assez de chiffres pour conclure. Continue à remplir.": ("Not enough numbers to tell yet. Keep filling in.", "Nog niet genoeg cijfers om het te bepalen. Vul verder in.", "Ainda não há números suficientes para concluir. Continua a preencher.", "数字还不够，无法判断。请继续填写。"),
"Plusieurs solutions possibles : ajoute des chiffres pour qu'il n'y en ait qu'une.": ("Several solutions possible: add numbers so there's only one.", "Meerdere oplossingen mogelijk: voeg cijfers toe zodat er maar één is.", "Várias soluções possíveis: adiciona números para que só haja uma.", "存在多个解：请添加数字，使答案唯一。"),
"Rejouer": ("Replay", "Opnieuw spelen", "Jogar de novo", "重玩"),
"Soutenir Sudokuno": ("Support Sudokuno", "Sudokuno steunen", "Apoiar o Sudokuno", "支持 Sudokuno"),
"Sudokuno est gratuit et sans publicité. Si tu l'aimes, tu peux soutenir son développement sur Ko-fi.": ("Sudokuno is free and ad-free. If you enjoy it, you can support its development on Ko-fi.", "Sudokuno is gratis en zonder advertenties. Vind je het leuk, steun dan de ontwikkeling via Ko-fi.", "O Sudokuno é gratuito e sem publicidade. Se gostas, podes apoiar o desenvolvimento no Ko-fi.", "Sudokuno 免费且无广告。如果你喜欢，可以在 Ko-fi 上支持开发。"),
"Supprimer": ("Delete", "Verwijderen", "Apagar", "删除"),
"Technique la plus difficile : %@": ("Hardest technique: %@", "Moeilijkste techniek: %@", "Técnica mais difícil: %@", "最难技巧：%@"),
"Terminées": ("Completed", "Voltooid", "Concluídas", "已完成"),
"Tout effacer": ("Clear all", "Alles wissen", "Apagar tudo", "全部清除"),
})
P.update({
"%lld chiffres": {
    "fr": ("%lld chiffre", "%lld chiffres"),
    "en": ("%lld number", "%lld numbers"),
    "nl": ("%lld cijfer", "%lld cijfers"),
    "pt-PT": ("%lld número", "%lld números"),
    "zh-Hans": (None, "%lld 个数字")},
"+ %lld autres parties en cours": {
    "fr": ("+ %lld autre partie en cours", "+ %lld autres parties en cours"),
    "en": ("+ %lld other game in progress", "+ %lld other games in progress"),
    "nl": ("+ %lld andere lopende partij", "+ %lld andere lopende partijen"),
    "pt-PT": ("+ %lld outro jogo em curso", "+ %lld outros jogos em curso"),
    "zh-Hans": (None, "+ 另有 %lld 局进行中")},
})

# --- Pot à pourboires ---
T.update({
"Petit café": ("Small coffee", "Kleine koffie", "Café pequeno", "小杯咖啡"),
"Grand café": ("Large coffee", "Grote koffie", "Café grande", "大杯咖啡"),
"Café et croissant": ("Coffee & croissant", "Koffie met croissant", "Café e croissant", "咖啡加可颂"),
"Dons indisponibles pour le moment.": ("Tips unavailable right now.", "Fooien zijn momenteel niet beschikbaar.", "Donativos indisponíveis de momento.", "打赏暂时不可用。"),
"Sudokuno est gratuit et sans publicité. Un don facultatif aide à financer son développement, il ne débloque rien. Merci !": ("Sudokuno is free and ad-free. An optional tip helps fund its development and doesn't unlock anything. Thank you!", "Sudokuno is gratis en zonder advertenties. Een vrijwillige fooi helpt de ontwikkeling te financieren en ontgrendelt niets. Bedankt!", "O Sudokuno é gratuito e sem publicidade. Um donativo opcional ajuda a financiar o desenvolvimento e não desbloqueia nada. Obrigado!", "Sudokuno 免费且无广告。自愿打赏用于支持开发，不会解锁任何内容。谢谢！"),
"Paiement en attente": ("Payment pending", "Betaling in behandeling", "Pagamento pendente", "付款待处理"),
"Don non effectué": ("Tip not completed", "Fooi niet voltooid", "Donativo não concluído", "打赏未完成"),
"Ton soutien compte beaucoup pour Sudokuno.": ("Your support means a lot to Sudokuno.", "Je steun betekent veel voor Sudokuno.", "O teu apoio significa muito para o Sudokuno.", "你的支持对 Sudokuno 意义重大。"),
"Le paiement doit encore être validé. Merci de ta patience !": ("The payment still needs to be approved. Thanks for your patience!", "De betaling moet nog worden goedgekeurd. Bedankt voor je geduld!", "O pagamento ainda tem de ser aprovado. Obrigado pela paciência!", "付款仍需确认，感谢你的耐心！"),
"L'achat n'a pas pu aboutir. Aucun montant n'a été débité.": ("The purchase couldn't be completed. You haven't been charged.", "De aankoop kon niet worden voltooid. Er is niets afgeschreven.", "A compra não foi concluída. Não foi cobrado nenhum valor.", "购买未能完成，未扣除任何费用。"),
})
P.update({
"Tu as fait %lld dons. Merci ! 💜": {
    "fr": ("Tu as fait %lld don. Merci ! 💜", "Tu as fait %lld dons. Merci ! 💜"),
    "en": ("You've tipped %lld time. Thank you! 💜", "You've tipped %lld times. Thank you! 💜"),
    "nl": ("Je hebt %lld keer een fooi gegeven. Bedankt! 💜", "Je hebt %lld keer een fooi gegeven. Bedankt! 💜"),
    "pt-PT": ("Fizeste %lld donativo. Obrigado! 💜", "Fizeste %lld donativos. Obrigado! 💜"),
    "zh-Hans": (None, "你已打赏 %lld 次，谢谢！💜")},
})

# --- Clavier physique (Réglages) ---
T.update({
"Clavier physique": ("Hardware keyboard", "Fysiek toetsenbord", "Teclado físico", "实体键盘"),
"Poser un chiffre (ou une note en mode notes)": ("Enter a number (or a note in notes mode)", "Een cijfer invullen (of een notitie in notitiemodus)", "Colocar um número (ou uma nota no modo notas)", "填入数字（笔记模式下为笔记）"),
"Activer ou couper le mode notes": ("Turn notes mode on or off", "Notitiemodus aan- of uitzetten", "Ativar ou desativar o modo notas", "开启或关闭笔记模式"),
"Pendant une partie, avec un clavier relié à l'iPhone ou à l'iPad.": ("During a game, with a keyboard connected to your iPhone or iPad.", "Tijdens een partij, met een toetsenbord dat met je iPhone of iPad is verbonden.", "Durante um jogo, com um teclado ligado ao iPhone ou ao iPad.", "游戏中，可使用连接到 iPhone 或 iPad 的键盘。"),
})

# --- Montant libre ---
T.update({
"Montant libre": ("Custom amount", "Eigen bedrag", "Valor livre", "自定义金额"),
"Offrir": ("Give", "Geven", "Oferecer", "打赏"),
"Choisis combien de cafés offrir, jusqu'à %lld en une fois.": ("Choose how many coffees to give, up to %lld at once.", "Kies hoeveel koffie je wilt geven, tot %lld in één keer.", "Escolhe quantos cafés queres oferecer, até %lld de uma vez.", "选择要请几杯咖啡，一次最多 %lld 杯。"),
})
P.update({
"%lld cafés": {
    "fr": ("%lld café", "%lld cafés"),
    "en": ("%lld coffee", "%lld coffees"),
    "nl": ("%lld koffie", "%lld koffies"),
    "pt-PT": ("%lld café", "%lld cafés"),
    "zh-Hans": (None, "%lld 杯咖啡")},
})

T.update({
"Aide et contact": ("Help & contact", "Hulp en contact", "Ajuda e contacto", "帮助与联系"),
"Mentions légales": ("Legal notice", "Juridische informatie", "Informações legais", "法律声明"),
})

# --- Abandon ---
T.update({
"Abandonner la partie": ("Give up this game", "Partij opgeven", "Desistir do jogo", "放弃本局"),
"Abandonner cette partie ?": ("Give up this game?", "Deze partij opgeven?", "Desistir deste jogo?", "放弃这局游戏？"),
"Abandonner": ("Give up", "Opgeven", "Desistir", "放弃"),
"Elle sera rangée dans l'historique avec les parties terminées. Tu pourras la reprendre à tout moment.": ("It will be moved to your history with finished games. You can resume it at any time.", "Hij wordt bij de voltooide partijen in je geschiedenis gezet. Je kunt hem op elk moment hervatten.", "Será guardado no histórico com os jogos terminados. Podes retomá-lo a qualquer momento.", "它将与已完成的游戏一起放入历史记录，你可以随时继续。"),
"Abandonnée": ("Given up", "Opgegeven", "Abandonado", "已放弃"),
"Reprendre": ("Resume", "Hervatten", "Retomar", "继续"),
"Touche une partie abandonnée pour la reprendre où tu l'avais laissée.": ("Tap a game you gave up to pick it up where you left off.", "Tik op een opgegeven partij om verder te gaan waar je was gebleven.", "Toca num jogo abandonado para o retomar onde o deixaste.", "点击已放弃的游戏，可从上次中断处继续。"),
})

# --- Android ---
T.update({
"Google Play Jeux": ("Google Play Games", "Google Play Games", "Google Play Jogos", "Google Play 游戏"),
"Ouvrir Google Play Jeux": ("Open Google Play Games", "Google Play Games openen", "Abrir Google Play Jogos", "打开 Google Play 游戏"),
"Connecte-toi à Google Play Jeux pour voir les classements.": ("Sign in to Google Play Games to see leaderboards.", "Log in bij Google Play Games om de ranglijsten te zien.", "Inicia sessão no Google Play Jogos para ver as classificações.", "登录 Google Play 游戏即可查看排行榜。"),
"Change la langue de Sudokuno sans modifier celle de ton téléphone.": ("Changes Sudokuno's language without changing your phone's.", "Wijzigt de taal van Sudokuno zonder die van je telefoon te veranderen.", "Muda o idioma do Sudokuno sem alterar o do teu telemóvel.", "仅更改 Sudokuno 的语言，不影响手机的语言。"),
"Le nombre d'indices utilisés apparaît à la fin de la partie, dans les messages partagés et dans les classements Google Play Jeux. Le réglage s'applique aux nouvelles parties.": ("The number of hints used appears at the end of the game, in shared messages and in Google Play Games leaderboards. The setting applies to new games.", "Het aantal gebruikte hints verschijnt aan het einde van de partij, in gedeelde berichten en in de Google Play Games-ranglijsten. De instelling geldt voor nieuwe partijen.", "O número de dicas usadas aparece no fim do jogo, nas mensagens partilhadas e nas classificações do Google Play Jogos. A definição aplica-se aos novos jogos.", "使用的提示次数会显示在游戏结束时、分享的消息以及 Google Play 游戏排行榜中。此设置对新游戏生效。"),
"Coller": ("Paste", "Plakken", "Colar", "粘贴"),
})

LANGS = ["en", "nl", "pt-PT", "zh-Hans"]

# --- Explication pas à pas, aides du créateur ---
T.update({
"L%1$@C%2$@": ("R%1$@C%2$@", "R%1$@K%2$@", "L%1$@C%2$@", "R%1$@C%2$@"),
"la ligne %@": ("row %@", "rij %@", "a linha %@", "第 %@ 行"),
"la colonne %@": ("column %@", "kolom %@", "a coluna %@", "第 %@ 列"),
"le bloc %@": ("box %@", "blok %@", "o bloco %@", "第 %@ 宫"),
"les lignes %@": ("rows %@", "rijen %@", "as linhas %@", "第 %@ 行"),
"les colonnes %@": ("columns %@", "kolommen %@", "as colunas %@", "第 %@ 列"),
"les blocs %@": ("boxes %@", "blokken %@", "os blocos %@", "第 %@ 宫"),
"Aucune des techniques de Sudokuno ne permet d'avancer ici : cette grille demande des méthodes encore plus avancées. On pose le %1$@ en %2$@, tiré de la solution, pour continuer.": (
    "None of Sudokuno's techniques makes progress here: this puzzle needs even more advanced methods. We place %1$@ in %2$@, taken from the solution, to carry on.",
    "Geen van de technieken van Sudokuno helpt hier verder: deze puzzel vraagt nog geavanceerdere methodes. We plaatsen de %1$@ in %2$@, uit de oplossing, om verder te gaan.",
    "Nenhuma das técnicas do Sudokuno permite avançar aqui: esta grelha exige métodos ainda mais avançados. Colocamos o %1$@ em %2$@, retirado da solução, para continuar.",
    "Sudokuno 的技巧在这里都无法推进：这道题需要更高级的方法。我们从答案中取出 %1$@ 填入 %2$@，以便继续。"),
"La case %1$@ n'a plus qu'un candidat : le %2$@. Tous les autres chiffres sont déjà dans sa ligne, sa colonne ou son bloc.": (
    "Cell %1$@ has only one candidate left: %2$@. Every other number is already in its row, column or box.",
    "Vakje %1$@ heeft nog maar één kandidaat: de %2$@. Alle andere cijfers staan al in zijn rij, kolom of blok.",
    "A casa %1$@ só tem um candidato: o %2$@. Todos os outros números já estão na sua linha, coluna ou bloco.",
    "格子 %1$@ 只剩一个候选数：%2$@。其他数字都已出现在它所在的行、列或宫中。"),
"Dans %1$@, le %2$@ ne peut aller qu'en %3$@ : il est exclu de toutes les autres cases.": (
    "In %1$@, %2$@ can only go in %3$@: it is ruled out of every other cell.",
    "In %1$@ kan de %2$@ alleen in %3$@: in alle andere vakjes is hij uitgesloten.",
    "Em %1$@, o %2$@ só pode ir em %3$@: está excluído de todas as outras casas.",
    "在%1$@中，%2$@ 只能填在 %3$@：其他格子都已排除。"),
"Dans %1$@, toutes les places possibles du %2$@ se trouvent aussi dans %3$@. Le %2$@ occupera donc l'une d'elles : on le retire des autres cases dans %3$@.": (
    "In %1$@, every possible place for %2$@ also lies in %3$@. So %2$@ will take one of them: remove it from the other cells in %3$@.",
    "In %1$@ liggen alle mogelijke plaatsen voor de %2$@ ook in %3$@. De %2$@ komt dus op een daarvan: verwijder hem uit de andere vakjes in %3$@.",
    "Em %1$@, todos os lugares possíveis do %2$@ ficam também em %3$@. O %2$@ ocupará portanto um deles: retira-se das outras casas em %3$@.",
    "在%1$@中，%2$@ 所有可能的位置同时也在%3$@中。因此 %2$@ 必定占据其中一格：把它从%3$@的其他格子中删除。"),
"Dans %1$@, les cases %2$@ ne contiennent ensemble que les candidats %3$@. Ces chiffres leur sont réservés : on les retire des autres cases dans %1$@.": (
    "In %1$@, cells %2$@ together hold only the candidates %3$@. Those numbers are reserved for them: remove them from the other cells in %1$@.",
    "In %1$@ bevatten de vakjes %2$@ samen alleen de kandidaten %3$@. Die cijfers zijn voor hen gereserveerd: verwijder ze uit de andere vakjes in %1$@.",
    "Em %1$@, as casas %2$@ contêm em conjunto apenas os candidatos %3$@. Esses números estão-lhes reservados: retiram-se das outras casas em %1$@.",
    "在%1$@中，格子 %2$@ 合起来只含候选数 %3$@。这些数字归它们所有：把它们从%1$@的其他格子中删除。"),
"Dans %1$@, les chiffres %2$@ ne peuvent aller que dans les cases %3$@. Ces cases leur sont réservées : on y retire tous les autres candidats.": (
    "In %1$@, the numbers %2$@ can only go in cells %3$@. Those cells are reserved for them: remove every other candidate from them.",
    "In %1$@ kunnen de cijfers %2$@ alleen in de vakjes %3$@. Die vakjes zijn voor hen gereserveerd: verwijder daar alle andere kandidaten.",
    "Em %1$@, os números %2$@ só podem ir nas casas %3$@. Essas casas estão-lhes reservadas: retiram-se delas todos os outros candidatos.",
    "在%1$@中，数字 %2$@ 只能填在格子 %3$@。这些格子归它们所有：删除其中所有其他候选数。"),
"Le pivot %1$@ n'a que deux candidats. Quel que soit le bon, l'une des deux ailes (%2$@) prendra le %3$@. Une case qui voit les deux ailes ne peut donc pas contenir le %3$@.": (
    "The pivot %1$@ has only two candidates. Whichever is right, one of the two wings (%2$@) will be %3$@. So a cell that sees both wings cannot hold %3$@.",
    "De spil %1$@ heeft maar twee kandidaten. Welke ook klopt, een van de twee vleugels (%2$@) wordt de %3$@. Een vakje dat beide vleugels ziet, kan dus geen %3$@ bevatten.",
    "O pivô %1$@ só tem dois candidatos. Seja qual for o certo, uma das duas asas (%2$@) ficará com o %3$@. Uma casa que vê as duas asas não pode portanto conter o %3$@.",
    "枢纽格 %1$@ 只有两个候选数。无论哪个正确，两个翼格（%2$@）之一必为 %3$@。因此同时看到两个翼格的格子不可能是 %3$@。"),
"Le pivot %1$@ et ses deux ailes (%2$@) contiennent tous le %3$@, et l'une de ces trois cases le prendra forcément. Une case qui voit les trois ne peut donc pas contenir le %3$@.": (
    "The pivot %1$@ and its two wings (%2$@) all hold %3$@, and one of these three cells must take it. So a cell that sees all three cannot hold %3$@.",
    "De spil %1$@ en zijn twee vleugels (%2$@) bevatten allemaal de %3$@, en een van deze drie vakjes krijgt hem zeker. Een vakje dat alle drie ziet, kan dus geen %3$@ bevatten.",
    "O pivô %1$@ e as suas duas asas (%2$@) contêm todos o %3$@, e uma destas três casas ficará forçosamente com ele. Uma casa que vê as três não pode portanto conter o %3$@.",
    "枢纽格 %1$@ 和它的两个翼格（%2$@）都含有 %3$@，三格之一必为 %3$@。因此同时看到这三格的格子不可能是 %3$@。"),
"Suis la chaîne : %@. Le signe = est un lien fort (si l'un est faux, l'autre est vrai) ; le signe – est un lien faible (si l'un est vrai, l'autre est faux). Si le premier maillon est faux, le dernier est vrai : l'un des deux bouts est donc forcément vrai, et tout candidat incompatible avec les deux est retiré.": (
    "Follow the chain: %@. The = sign is a strong link (if one is false, the other is true); the – sign is a weak link (if one is true, the other is false). If the first link is false, the last one is true: so one of the two ends must be true, and any candidate incompatible with both is removed.",
    "Volg de ketting: %@. Het teken = is een sterke schakel (als de ene onwaar is, is de andere waar); het teken – is een zwakke schakel (als de ene waar is, is de andere onwaar). Als de eerste schakel onwaar is, is de laatste waar: een van de twee uiteinden is dus zeker waar, en elke kandidaat die met beide botst, wordt verwijderd.",
    "Segue a cadeia: %@. O sinal = é uma ligação forte (se um é falso, o outro é verdadeiro); o sinal – é uma ligação fraca (se um é verdadeiro, o outro é falso). Se o primeiro elo é falso, o último é verdadeiro: uma das duas pontas é portanto forçosamente verdadeira, e qualquer candidato incompatível com ambas é retirado.",
    "沿着这条链：%@。符号 = 表示强链（一个为假，另一个必为真）；符号 – 表示弱链（一个为真，另一个必为假）。如果第一个节点为假，最后一个就为真：所以两端必有一个为真，与两端都冲突的候选数可以删除。"),
"On place le %1$@ en %2$@.": ("Place %1$@ in %2$@.", "Plaats de %1$@ in %2$@.", "Coloca-se o %1$@ em %2$@.", "在 %2$@ 填入 %1$@。"),
"Candidats retirés : %@.": ("Candidates removed: %@.", "Verwijderde kandidaten: %@.", "Candidatos retirados: %@.", "删除的候选数：%@。"),
"Explication pas à pas": ("Step-by-step explanation", "Uitleg stap voor stap", "Explicação passo a passo", "逐步讲解"),
"Cette grille n'a pas de solution unique : impossible de l'expliquer.": ("This puzzle has no unique solution: it can't be explained.", "Deze puzzel heeft geen unieke oplossing: uitleg is niet mogelijk.", "Esta grelha não tem solução única: não é possível explicá-la.", "这道题没有唯一解，无法讲解。"),
"Analyse de la grille…": ("Analysing the puzzle…", "Puzzel analyseren…", "A analisar a grelha…", "正在分析题目…"),
"Grille résolue": ("Puzzle solved", "Puzzel opgelost", "Grelha resolvida", "已解完"),
"Étape %1$@ sur %2$@": ("Step %1$@ of %2$@", "Stap %1$@ van %2$@", "Passo %1$@ de %2$@", "第 %1$@ 步，共 %2$@ 步"),
"Tu as vu toute la résolution, en %@ étapes.": ("You've seen the whole solve, in %@ steps.", "Je hebt de hele oplossing gezien, in %@ stappen.", "Viste toda a resolução, em %@ passos.", "你已看完整个解题过程，共 %@ 步。"),
"Précédent": ("Previous", "Vorige", "Anterior", "上一步"),
"Suivant": ("Next", "Volgende", "Seguinte", "下一步"),
"Étape clé suivante": ("Next key step", "Volgende sleutelstap", "Próximo passo-chave", "下一个关键步骤"),
"Revenir au début": ("Back to the start", "Terug naar het begin", "Voltar ao início", "回到开头"),
"Techniques utilisées": ("Techniques used", "Gebruikte technieken", "Técnicas usadas", "用到的技巧"),
"Voir la résolution expliquée": ("See the explained solution", "Bekijk de uitgelegde oplossing", "Ver a resolução explicada", "查看解题讲解"),
"Compléter automatiquement": ("Complete automatically", "Automatisch aanvullen", "Completar automaticamente", "自动补全"),
"Grille minimale : aucun chiffre en trop.": ("Minimal puzzle: no extra numbers.", "Minimale puzzel: geen overbodige cijfers.", "Grelha mínima: nenhum número a mais.", "最简题目：没有多余的数字。"),
"%@ chiffres peuvent être retirés sans changer la solution.": ("%@ numbers can be removed without changing the solution.", "%@ cijfers kunnen weg zonder de oplossing te veranderen.", "%@ números podem ser retirados sem alterar a solução.", "有 %@ 个数字可以删除而不改变答案。"),
"Voir": ("Show", "Tonen", "Ver", "查看"),
"Masquer": ("Hide", "Verbergen", "Ocultar", "隐藏"),
"Utilise au moins 8 chiffres différents : avec moins, il y a forcément plusieurs solutions.": ("Use at least 8 different numbers: with fewer, there are always several solutions.", "Gebruik minstens 8 verschillende cijfers: met minder zijn er altijd meerdere oplossingen.", "Usa pelo menos 8 números diferentes: com menos, há sempre várias soluções.", "至少使用 8 个不同的数字：少于 8 个必然有多个解。"),
"Seules les grilles parfaites sont classées : sans indice, sans erreur et du premier coup.": ("Only perfect puzzles are ranked: no hints, no mistakes, first attempt.", "Alleen perfecte puzzels tellen mee: zonder hints, zonder fouten en in één keer.", "Só as grelhas perfeitas são classificadas: sem dicas, sem erros e à primeira.", "只有完美通关才计入排行榜：无提示、无错误、一次完成。"),
"Chaîne forcée": ("Forcing chain", "Geforceerde ketting", "Cadeia forçada", "强制链"),
"Réseau forcé": ("Forcing net", "Geforceerd net", "Rede forçada", "强制网"),
"Les techniques classiques ne suffisent plus : on raisonne par l'absurde. Supposons que %1$@ contienne le %2$@. Voici ce que cela impose, coup après coup :": (
    "The classic techniques are no longer enough: we reason by contradiction. Suppose %1$@ holds %2$@. Here is what that forces, move after move:",
    "De klassieke technieken volstaan niet meer: we redeneren uit het ongerijmde. Stel dat %1$@ de %2$@ bevat. Dit volgt daar dan dwingend uit, zet na zet:",
    "As técnicas clássicas já não chegam: raciocinamos por absurdo. Suponhamos que %1$@ contém o %2$@. Eis o que isso obriga, jogada após jogada:",
    "经典技巧已经不够用：我们用反证法。假设 %1$@ 填 %2$@，那么必然依次得到："),
"%1$@ = %2$@ : c'est son seul candidat restant.": ("%1$@ = %2$@: it is its only remaining candidate.", "%1$@ = %2$@: dat is de enige overgebleven kandidaat.", "%1$@ = %2$@: é o único candidato que resta.", "%1$@ = %2$@：这是它唯一剩下的候选数。"),
"%1$@ = %2$@ : c'est la seule place du %2$@ dans %3$@.": ("%1$@ = %2$@: it is the only place for %2$@ in %3$@.", "%1$@ = %2$@: dat is de enige plaats voor de %2$@ in %3$@.", "%1$@ = %2$@: é o único lugar do %2$@ em %3$@.", "%1$@ = %2$@：这是%3$@中 %2$@ 唯一能填的位置。"),
"%1$@ ne peut pas contenir le %2$@. En effet, si c'était le cas :": ("%1$@ cannot hold %2$@. Indeed, if it did:", "%1$@ kan geen %2$@ bevatten. Want als dat zo was:", "%1$@ não pode conter o %2$@. De facto, se assim fosse:", "%1$@ 不可能是 %2$@。因为如果是的话："),
"%1$@ ne peut pas contenir le %2$@ : cela mènerait aussi à une contradiction (preuve imbriquée, %3$@ coups).": (
    "%1$@ cannot hold %2$@: that would also lead to a contradiction (nested proof, %3$@ moves).",
    "%1$@ kan geen %2$@ bevatten: ook dat zou tot een tegenspraak leiden (genest bewijs, %3$@ zetten).",
    "%1$@ não pode conter o %2$@: isso também levaria a uma contradição (prova encaixada, %3$@ jogadas).",
    "%1$@ 不可能是 %2$@：那同样会导致矛盾（嵌套证明，%3$@ 步）。"),
"Contradiction : %@ n'a plus aucun candidat.": ("Contradiction: %@ has no candidate left.", "Tegenspraak: %@ heeft geen enkele kandidaat meer.", "Contradição: %@ já não tem nenhum candidato.", "矛盾：%@ 已没有任何候选数。"),
"Contradiction : le %1$@ n'a plus aucune place dans %2$@.": ("Contradiction: %1$@ has no place left in %2$@.", "Tegenspraak: de %1$@ heeft geen plaats meer in %2$@.", "Contradição: o %1$@ já não tem lugar em %2$@.", "矛盾：%1$@ 在%2$@中已无处可填。"),
"L'hypothèse est donc fausse : %1$@ ne contient pas le %2$@.": ("So the assumption is false: %1$@ does not hold %2$@.", "De aanname is dus onjuist: %1$@ bevat geen %2$@.", "A hipótese é portanto falsa: %1$@ não contém o %2$@.", "所以假设不成立：%1$@ 不是 %2$@。"),
"Détailler les preuves imbriquées": ("Show nested proofs", "Geneste bewijzen tonen", "Detalhar as provas encaixadas", "展开嵌套证明"),
"Masquer les preuves imbriquées": ("Hide nested proofs", "Geneste bewijzen verbergen", "Ocultar as provas encaixadas", "收起嵌套证明"),
"Calcul de la suite…": ("Working out the next steps…", "De volgende stappen worden berekend…", "A calcular os passos seguintes…", "正在计算后续步骤…"),
"Revoir la partie": ("Review the game", "Partij terugkijken", "Rever o jogo", "回看对局"),
"Coup %1$@ sur %2$@": ("Move %1$@ of %2$@", "Zet %1$@ van %2$@", "Jogada %1$@ de %2$@", "第 %1$@ 手，共 %2$@ 手"),
"Début de la partie": ("Start of the game", "Begin van de partij", "Início do jogo", "对局开始"),
"Tu effaces la case %@.": ("You clear cell %@.", "Je wist vakje %@.", "Apagas a casa %@.", "你清空了格子 %@。"),
"Tu places le %1$@ en %2$@.": ("You place %1$@ in %2$@.", "Je plaatst de %1$@ in %2$@.", "Colocas o %1$@ em %2$@.", "你在 %2$@ 填入 %1$@。"),
"Tu places le %1$@ en %2$@ : ce n'est pas le bon chiffre.": ("You place %1$@ in %2$@: that is not the right number.", "Je plaatst de %1$@ in %2$@: dat is niet het juiste cijfer.", "Colocas o %1$@ em %2$@: não é o número certo.", "你在 %2$@ 填入 %1$@：这不是正确的数字。"),
"Indice : la case %@ est effacée.": ("Hint: cell %@ is cleared.", "Hint: vakje %@ wordt gewist.", "Dica: a casa %@ é apagada.", "提示：清空格子 %@。"),
"Indice : le %1$@ en %2$@.": ("Hint: %1$@ in %2$@.", "Hint: de %1$@ in %2$@.", "Dica: o %1$@ em %2$@.", "提示：在 %2$@ 填入 %1$@。"),
"Annulation : la case %@ redevient vide.": ("Undo: cell %@ is empty again.", "Ongedaan: vakje %@ is weer leeg.", "Anulação: a casa %@ volta a ficar vazia.", "撤销：格子 %@ 恢复为空。"),
"Annulation : la case %1$@ revient au %2$@.": ("Undo: cell %1$@ goes back to %2$@.", "Ongedaan: vakje %1$@ wordt weer %2$@.", "Anulação: a casa %1$@ volta ao %2$@.", "撤销：格子 %1$@ 恢复为 %2$@。"),
"Lecture": ("Play", "Afspelen", "Reproduzir", "播放"),
"Pause": ("Pause", "Pauze", "Pausa", "暂停"),
"Erreur suivante": ("Next mistake", "Volgende fout", "Erro seguinte", "下一个错误"),
"Comment le repérer": ("How to spot it", "Zo vind je het", "Como o encontrar", "如何发现"),
"Dérouler l'hypothèse sur la grille": ("Play the assumption out on the grid", "Speel de aanname uit op het rooster", "Desenrolar a hipótese na grelha", "在盘面上演示这个假设"),
"Revenir à la vue d'ensemble": ("Back to the overview", "Terug naar het overzicht", "Voltar à vista geral", "返回总览"),
"Choisis une case et compte les chiffres déjà présents dans sa ligne, sa colonne et son bloc. S'il n'en manque qu'un, c'est lui. C'est plus facile dans les zones déjà bien remplies.": (
    "Pick a cell and count the numbers already in its row, column and box. If only one is missing, that's it. It is easier in areas that are already well filled.",
    "Kies een vakje en tel de cijfers die al in zijn rij, kolom en blok staan. Ontbreekt er maar één, dan is dat het. Dat gaat makkelijker in goed gevulde zones.",
    "Escolhe uma casa e conta os números já presentes na sua linha, coluna e bloco. Se só faltar um, é esse. É mais fácil nas zonas já bem preenchidas.",
    "选一个格子，数一数它所在的行、列、宫里已有的数字。如果只缺一个，那就是它。在已经填得较满的区域更容易看出。"),
"Concentre-toi sur un chiffre et un bloc. Barre mentalement les lignes et les colonnes qui contiennent déjà ce chiffre : s'il ne reste qu'une case libre dans le bloc, elle est pour lui.": (
    "Focus on one number and one box. Mentally cross out the rows and columns that already contain that number: if only one free cell is left in the box, it belongs there.",
    "Richt je op één cijfer en één blok. Streep in gedachten de rijen en kolommen weg waar dat cijfer al staat: blijft er in het blok maar één vrij vakje over, dan hoort het daar.",
    "Concentra-te num número e num bloco. Risca mentalmente as linhas e colunas que já contêm esse número: se só sobrar uma casa livre no bloco, é para ele.",
    "盯住一个数字和一个宫。在脑中划掉已含该数字的行和列：如果宫里只剩一个空格，那就是它的位置。"),
"Dans un bloc, regarde où un chiffre peut encore aller. Si toutes ses places sont alignées, ce chiffre est réservé à cet alignement. Fais aussi le contrôle inverse : une ligne dont les places tiennent dans un seul bloc.": (
    "In a box, look where a number can still go. If all its places are in line, the number is reserved for that line. Also check the reverse: a line whose places all fit in one box.",
    "Kijk in een blok waar een cijfer nog kan staan. Liggen al die plaatsen op één lijn, dan is het cijfer voor die lijn gereserveerd. Controleer ook het omgekeerde: een lijn waarvan de plaatsen in één blok vallen.",
    "Num bloco, vê onde um número ainda pode ir. Se todos os lugares estiverem alinhados, o número fica reservado a esse alinhamento. Faz também a verificação inversa: uma linha cujos lugares cabem num só bloco.",
    "在一个宫里，看某个数字还能放在哪里。如果这些位置都在同一条线上，这个数字就被这条线占用。也要反过来检查：一行中某数字的位置是否都落在同一个宫内。"),
"Dans une ligne, une colonne ou un bloc, cherche des cases qui n'ont presque plus de candidats. Deux cases avec les deux mêmes candidats (ou trois cases qui s'en partagent trois) se réservent ces chiffres.": (
    "In a row, column or box, look for cells with very few candidates left. Two cells with the same two candidates (or three cells sharing three) reserve those numbers.",
    "Zoek in een rij, kolom of blok naar vakjes met nog maar weinig kandidaten. Twee vakjes met dezelfde twee kandidaten (of drie vakjes die er samen drie delen) reserveren die cijfers.",
    "Numa linha, coluna ou bloco, procura casas quase sem candidatos. Duas casas com os mesmos dois candidatos (ou três casas que partilham três) reservam esses números.",
    "在一行、一列或一个宫里，找候选数很少的格子。两个格子有相同的两个候选数（或三个格子共用三个），这些数字就被它们占用。"),
"Raisonne par chiffre plutôt que par case : dans une unité, cherche deux chiffres (ou trois) qui n'ont que les mêmes cases possibles. Ces cases cachent souvent d'autres candidats, qu'on peut alors effacer.": (
    "Think by number rather than by cell: in a unit, look for two numbers (or three) that only fit in the same cells. Those cells often hide other candidates, which can then be removed.",
    "Denk per cijfer in plaats van per vakje: zoek in een eenheid twee cijfers (of drie) die alleen in dezelfde vakjes passen. Die vakjes verbergen vaak andere kandidaten, die je dan kunt wegstrepen.",
    "Raciocina por número e não por casa: numa unidade, procura dois números (ou três) que só cabem nas mesmas casas. Essas casas escondem muitas vezes outros candidatos, que podem então ser apagados.",
    "按数字而不是按格子来想：在一个单元里，找只能放在相同几个格子里的两个（或三个）数字。这些格子里往往还藏着其他候选数，可以删掉。"),
"Ne regarde qu'un seul chiffre à la fois. Cherche des lignes où il n'a que deux places (ou trois), et vérifie si ces places tombent dans les mêmes colonnes. Pense aussi à inverser lignes et colonnes.": (
    "Look at a single number at a time. Find rows where it has only two places (or three), and check whether those places fall in the same columns. Remember to swap rows and columns too.",
    "Bekijk één cijfer tegelijk. Zoek rijen waar het maar twee plaatsen heeft (of drie) en kijk of die plaatsen in dezelfde kolommen vallen. Wissel ook rijen en kolommen om.",
    "Olha para um só número de cada vez. Procura linhas onde ele só tem dois lugares (ou três) e verifica se esses lugares caem nas mesmas colunas. Lembra-te também de trocar linhas e colunas.",
    "一次只看一个数字。找出它只有两个（或三个）位置的行，检查这些位置是否落在相同的列上。也别忘了把行和列对调再找。"),
"Repère les cases à deux candidats. Prends-en une comme pivot et cherche deux cases qu'elle voit, chacune partageant un chiffre différent avec elle et ayant le même autre chiffre.": (
    "Spot the cells with two candidates. Take one as the pivot and look for two cells it sees, each sharing a different number with it and both having the same other number.",
    "Zoek de vakjes met twee kandidaten. Neem er één als spil en zoek twee vakjes die het ziet, die elk een ander cijfer met de spil delen en hetzelfde andere cijfer hebben.",
    "Identifica as casas com dois candidatos. Toma uma como pivô e procura duas casas que ela vê, cada uma partilhando um número diferente com ela e tendo o mesmo outro número.",
    "先找出只有两个候选数的格子。选一个作枢纽，再找它能看到的两个格子：各与它共有一个不同的数字，并且另一个数字相同。"),
"Pars d'un « soit l'un, soit l'autre » : un chiffre qui n'a que deux places dans une unité, ou une case à deux candidats. Suis ces liens de proche en proche, en alternant. Quand les deux bouts visent un même candidat, il tombe.": (
    "Start from an “either this or that”: a number with only two places in a unit, or a cell with two candidates. Follow these links step by step, alternating. When both ends point at the same candidate, it goes.",
    "Begin bij een ‘het ene of het andere’: een cijfer met maar twee plaatsen in een eenheid, of een vakje met twee kandidaten. Volg die schakels stap voor stap, om en om. Wijzen beide uiteinden naar dezelfde kandidaat, dan valt die weg.",
    "Parte de um «ou um, ou outro»: um número com apenas dois lugares numa unidade, ou uma casa com dois candidatos. Segue essas ligações passo a passo, alternando. Quando as duas pontas apontam para o mesmo candidato, ele cai.",
    "从“非此即彼”出发：某数字在一个单元里只有两个位置，或某格只有两个候选数。沿着这些链一步步交替推下去。当两端同时指向同一个候选数时，它就可以删掉。"),
"C'est l'outil de dernier recours des experts, quand aucun motif ne se voit. Choisis un candidat dans une case très contrainte et déroule ses conséquences obligatoires, au crayon. Si tu arrives à une impossibilité, le candidat de départ est faux.": (
    "This is the experts' last-resort tool, when no pattern shows. Pick a candidate in a very constrained cell and work out its forced consequences in pencil. If you reach an impossibility, the starting candidate is false.",
    "Dit is het laatste redmiddel van experts, als er geen patroon te zien is. Kies een kandidaat in een sterk beperkt vakje en werk met potlood de gedwongen gevolgen uit. Kom je op iets onmogelijks uit, dan is de beginkandidaat onjuist.",
    "É a ferramenta de último recurso dos especialistas, quando não se vê nenhum padrão. Escolhe um candidato numa casa muito restrita e desenrola as suas consequências obrigatórias, a lápis. Se chegares a uma impossibilidade, o candidato de partida é falso.",
    "这是高手在看不出任何模式时的最后手段。在限制很多的格子里选一个候选数，用铅笔推演它必然带来的后果。如果推出不可能的局面，起始候选数就是错的。"),
"Chaîne groupée": ("Grouped chain", "Gegroepeerde ketting", "Cadeia agrupada", "分组链"),
"Les quatre cases %1$@ forment un rectangle sur quatre blocs. Autour d'elles, les %2$@ cases vides voisines forment une boucle fermée, et elles ne peuvent contenir que %2$@ chiffres en tout, répartis ainsi : %3$@. Il y a exactement autant de chiffres que de cases : chaque lien de la boucle prend donc tous les siens, et on les retire des autres cases de sa ligne, de sa colonne ou de son bloc.": (
    "The four cells %1$@ form a rectangle across four boxes. Around them, the %2$@ neighbouring empty cells form a closed loop, and they can only hold %2$@ numbers in total, split as follows: %3$@. There are exactly as many numbers as cells: so each link of the loop takes all of its own, and they are removed from the other cells of its row, column or box.",
    "De vier vakjes %1$@ vormen een rechthoek over vier blokken. Daaromheen vormen de %2$@ aangrenzende lege vakjes een gesloten lus, en ze kunnen samen maar %2$@ cijfers bevatten, als volgt verdeeld: %3$@. Er zijn precies evenveel cijfers als vakjes: elke schakel van de lus neemt dus al zijn cijfers, en die verdwijnen uit de andere vakjes van zijn rij, kolom of blok.",
    "As quatro casas %1$@ formam um retângulo sobre quatro blocos. À volta delas, as %2$@ casas vazias vizinhas formam um anel fechado, e só podem conter %2$@ números no total, repartidos assim: %3$@. Há exatamente tantos números como casas: cada elo do anel fica portanto com todos os seus, e retiram-se das outras casas da sua linha, coluna ou bloco.",
    "四个格子 %1$@ 在四个宫上构成一个矩形。它们周围相邻的 %2$@ 个空格形成一个闭合的环，总共只能容纳 %2$@ 个数字，分配如下：%3$@。数字与格子的数量正好相等：因此环上每一段都必须占用它的全部数字，可以把这些数字从所在行、列或宫的其他格子中删除。"),
"Dans cette chaîne, une parenthèse désigne un groupe de cases alignées dans un même bloc : le chiffre est dans l'une d'elles.": (
    "In this chain, brackets mark a group of aligned cells in the same box: the number is in one of them.",
    "In deze ketting staan haakjes voor een groep vakjes op één lijn in hetzelfde blok: het cijfer staat in een daarvan.",
    "Nesta cadeia, os parênteses indicam um grupo de casas alinhadas no mesmo bloco: o número está numa delas.",
    "在这条链中，括号表示同一宫内排成一线的一组格子：该数字在其中某一格。"),
"Sur une grille qui résiste à tout, cherche quatre chiffres déjà posés qui forment un rectangle sur quatre blocs. Regarde les deux voisines de chacun sur sa ligne et sur sa colonne, à l'intérieur de son bloc : si ces seize cases se partagent peu de chiffres, compte-les.": (
    "On a puzzle that resists everything, look for four placed numbers that form a rectangle across four boxes. Look at each one's two neighbours along its row and its column, inside its box: if those sixteen cells share few numbers, count them.",
    "Zoek bij een puzzel die overal tegen bestand is naar vier geplaatste cijfers die een rechthoek over vier blokken vormen. Bekijk van elk de twee buren op zijn rij en zijn kolom, binnen zijn blok: delen die zestien vakjes maar weinig cijfers, tel ze dan.",
    "Numa grelha que resiste a tudo, procura quatro números já colocados que formem um retângulo sobre quatro blocos. Olha para os dois vizinhos de cada um na sua linha e na sua coluna, dentro do seu bloco: se essas dezasseis casas partilharem poucos números, conta-os.",
    "遇到什么方法都不管用的题目时，找四个已填数字，看它们是否在四个宫上构成矩形。再看每个数字在本宫内同一行、同一列的两个邻格：如果这十六个格子共用的数字很少，就数一数。"),
"Valider la grille": ("Check my grid", "Rooster controleren", "Validar a grelha", "提交检查"),
"Grille ratée": ("Puzzle failed", "Puzzel mislukt", "Grelha falhada", "挑战失败"),
"Validation à la fin": ("Checked at the end", "Controle aan het eind", "Validação no fim", "填满后检查"),
"Score": ("Score", "Score", "Pontuação", "得分"),
"Calcul du score…": ("Working out your score…", "Score wordt berekend…", "A calcular a pontuação…", "正在计算得分…"),
"%@ chiffres trouvés par la logique": ("%@ numbers found by logic", "%@ cijfers logisch gevonden", "%@ números encontrados pela lógica", "%@ 个数字由推理得出"),
"%@ coups de chance (2 points chacun)": ("%@ lucky guesses (2 points each)", "%@ gokjes (2 punten per stuk)", "%@ palpites de sorte (2 pontos cada)", "%@ 次碰运气（每次 2 分）"),
"rapidité : %@": ("speed: %@", "snelheid: %@", "rapidez: %@", "速度：%@"),
"la plus difficile : %@": ("hardest: %@", "moeilijkste: %@", "a mais difícil: %@", "最难：%@"),
"Afficher le score en jouant": ("Show score while playing", "Score tonen tijdens het spelen", "Mostrar pontuação durante o jogo", "游戏中显示得分"),
"Le score n'apparaît jamais en mode validation : il trahirait les erreurs.": ("The score never shows in check-at-the-end mode: it would give your mistakes away.", "De score verschijnt nooit in de controlemodus: hij zou je fouten verraden.", "A pontuação nunca aparece no modo de validação: denunciaria os erros.", "在最后检查模式中从不显示得分：否则会暴露错误。"),
"+%@ (chance)": ("+%@ (luck)", "+%@ (geluk)", "+%@ (sorte)", "+%@（运气）"),
"%1$@ (+%2$@).": ("%1$@ (+%2$@).", "%1$@ (+%2$@).", "%1$@ (+%2$@).", "%1$@（+%2$@）。"),
"Bien vu ! Technique : %1$@ (+%2$@).": ("Well spotted! Technique: %1$@ (+%2$@).", "Goed gezien! Techniek: %1$@ (+%2$@).", "Bem visto! Técnica: %1$@ (+%2$@).", "眼光不错！技巧：%1$@（+%2$@）。"),
"Coup de chance : rien ne permettait encore de connaître ce chiffre (+%@).": ("Lucky guess: nothing yet allowed you to know this number (+%@).", "Gokje: nog niets maakte dit cijfer zeker (+%@).", "Palpite de sorte: nada permitia ainda saber este número (+%@).", "碰运气：此时还没有任何依据能确定这个数字（+%@）。"),
"Trouvé après un essai faux dans cette case : compté comme un coup de chance (+%@).": ("Found after a wrong try in this cell: counted as a lucky guess (+%@).", "Gevonden na een foute poging in dit vakje: telt als gokje (+%@).", "Encontrado depois de uma tentativa errada nesta casa: conta como palpite de sorte (+%@).", "在此格试错后才找到：算作碰运气（+%@）。"),
"Donné par un indice : pas de point.": ("Given by a hint: no points.", "Gegeven door een hint: geen punten.", "Dado por uma dica: sem pontos.", "来自提示：不得分。"),
"Déjà compté : ce chiffre avait été trouvé plus tôt.": ("Already counted: this number was found earlier.", "Al geteld: dit cijfer was eerder gevonden.", "Já contado: este número já tinha sido encontrado.", "已计分：这个数字之前已找到。"),
"Continuer sans compter": ("Continue without counting", "Doorgaan zonder te tellen", "Continuar sem contar", "继续（不计分）"),
"La grille reste ratée. Continuer ou la recommencer ne compte plus : ni score, ni classement, ni statistiques.": ("The puzzle stays failed. Continuing or restarting it no longer counts: no score, no leaderboard, no stats.", "De puzzel blijft mislukt. Doorgaan of opnieuw beginnen telt niet meer: geen score, geen ranglijst, geen statistieken.", "A grelha continua falhada. Continuar ou recomeçá-la já não conta: sem pontuação, classificação nem estatísticas.", "此题仍记为失败。继续或重新开始都不再计入：不计分、不进排行榜、不计统计。"),
"Entraînement": ("Practice", "Oefening", "Treino", "练习"),
"Entraînement : grille déjà jouée, cette partie ne compte pas.": ("Practice: puzzle already played, this game doesn't count.", "Oefening: puzzel al gespeeld, deze partij telt niet.", "Treino: grelha já jogada, este jogo não conta.", "练习：此题已玩过，本局不计入。"),
"Comparer avec les vraies notes": ("Compare with the real notes", "Vergelijken met de echte notities", "Comparar com as notas reais", "与真实笔记对比"),
"Vert : encore possible. Rouge : déjà exclu, le chiffre est dans la ligne, la colonne ou le bloc. Pâle : possible mais pas noté.": ("Green: still possible. Red: already ruled out, the number is in the row, column or box. Faded: possible but not noted.", "Groen: nog mogelijk. Rood: al uitgesloten, het cijfer staat in de rij, kolom of het blok. Vaag: mogelijk maar niet genoteerd.", "Verde: ainda possível. Vermelho: já excluído, o número está na linha, coluna ou bloco. Esbatido: possível mas não anotado.", "绿色：仍有可能。红色：已被排除，该数字已在同行、同列或同宫。浅色：有可能但未标注。"),
"Notes non enregistrées pour cette partie.": ("Notes weren't recorded for this game.", "Notities zijn voor deze partij niet opgeslagen.", "As notas não foram guardadas neste jogo.", "本局未记录笔记。"),
"Meilleure partie": ("Best game", "Beste partij", "Melhor jogo", "最佳一局"),
"Total des scores": ("Total score", "Totale score", "Pontuação total", "总得分"),
"Classement au score : chaque chiffre rapporte selon la technique qu'il demandait et le temps mis à le trouver.": ("Ranked by score: each number earns points based on the technique it needed and how long it took to find.", "Gerangschikt op score: elk cijfer levert punten op naargelang de benodigde techniek en de tijd om het te vinden.", "Classificação por pontuação: cada número vale pontos segundo a técnica que exigia e o tempo para o encontrar.", "按得分排名：每个数字按所需技巧和找到它所用的时间计分。"),
"Le meilleur score de chaque grille réussie, additionné.": ("Your best score on each solved puzzle, added up.", "Je beste score op elke opgeloste puzzel, opgeteld.", "A melhor pontuação de cada grelha resolvida, somada.", "每道已完成题目的最佳得分之和。"),
"Les autres joueurs ne te voient pas : dans Google Play Jeux, ouvre ton profil › Paramètres et rends ton activité de jeu visible par tout le monde.": ("Other players can't see you: in Google Play Games, open your profile › Settings and make your game activity visible to everyone.", "Andere spelers zien je niet: open in Google Play Games je profiel › Instellingen en maak je game-activiteit zichtbaar voor iedereen.", "Os outros jogadores não te veem: no Google Play Jogos, abre o teu perfil › Definições e torna a tua atividade de jogo visível para todos.", "其他玩家看不到你：在 Google Play 游戏中打开个人资料 › 设置，将游戏活动设为所有人可见。"),
"%@ donnés par un indice (0 point)": ("%@ given by a hint (0 points)", "%@ via een hint (0 punten)", "%@ dados por uma dica (0 pontos)", "%@ 个来自提示（0 分）"),
"Ta grille contenait %@ chiffres faux au moment de la validation.": ("Your grid had %@ wrong numbers when you checked it.", "Je rooster bevatte %@ foute cijfers toen je het controleerde.", "A tua grelha tinha %@ números errados no momento da validação.", "提交检查时，你的盘面有 %@ 个错误数字。"),
"Trop d'erreurs : %1$@, pour un maximum de %2$@ en %3$@.": ("Too many mistakes: %1$@, for a maximum of %2$@ in %3$@.", "Te veel fouten: %1$@, bij een maximum van %2$@ in %3$@.", "Demasiados erros: %1$@, para um máximo de %2$@ em %3$@.", "错误太多：%1$@ 次，%3$@ 难度最多允许 %2$@ 次。"),
"Réessayer cette grille": ("Try this puzzle again", "Deze puzzel opnieuw proberen", "Tentar esta grelha de novo", "重试这道题"),
"Voir mes erreurs": ("Show my mistakes", "Mijn fouten bekijken", "Ver os meus erros", "查看我的错误"),
"Ratée": ("Failed", "Mislukt", "Falhada", "失败"),
"%@ pts": ("%@ pts", "%@ ptn", "%@ pts", "%@ 分"),
"Touche une partie pour revoir ta grille et tes coups.": ("Tap a game to see your grid and your moves again.", "Tik op een partij om je rooster en je zetten terug te zien.", "Toca num jogo para rever a tua grelha e as tuas jogadas.", "轻点一局可回看你的盘面和每一步。"),
"Rejouer cette grille": ("Play this puzzle again", "Deze puzzel opnieuw spelen", "Jogar esta grelha de novo", "重玩这道题"),
"Ouvrir dans le bac à sable": ("Open in the sandbox", "Openen in de zandbak", "Abrir na caixa de areia", "在沙盒中打开"),
"Le nombre d'indices utilisés apparaît à la fin de la partie et dans les messages partagés. Tu peux changer ce réglage en cours de partie, tant qu'aucun indice n'y a été utilisé.": (
    "The number of hints used is shown at the end of the game and in shared messages. You can change this setting during a game, as long as no hint has been used in it.",
    "Het aantal gebruikte hints verschijnt aan het einde van de partij en in gedeelde berichten. Je kunt deze instelling tijdens een partij wijzigen, zolang er nog geen hint in is gebruikt.",
    "O número de dicas usadas aparece no fim do jogo e nas mensagens partilhadas. Podes alterar esta definição a meio de um jogo, desde que ainda não tenha sido usada nenhuma dica nele.",
    "使用的提示次数会显示在对局结束时和分享的消息中。只要本局还没用过提示，就可以在对局中途更改此设置。"),
"Mode difficile": ("Hard mode", "Moeilijke modus", "Modo difícil", "困难模式"),
"Erreurs tolérées avant qu'une grille soit ratée : 5 en Facile, 3 en Moyen, 1 en Difficile et Expert. En mode difficile, comme toujours en Diabolique et en Légende, aucune erreur n'est signalée : tu valides ta grille une fois remplie, et elle est juste ou ratée. S'applique aux nouvelles parties.": (
    "Mistakes allowed before a puzzle is failed: 5 in Easy, 3 in Medium, 1 in Hard and Expert. In hard mode, as always in Diabolical and Legend, no mistake is flagged: you check your grid once it is full, and it is either right or failed. Applies to new games.",
    "Toegestane fouten voordat een puzzel mislukt: 5 in Makkelijk, 3 in Gemiddeld, 1 in Moeilijk en Expert. In de moeilijke modus, zoals altijd in Duivels en Legende, wordt geen enkele fout gemeld: je controleert je rooster als het vol is, en het is juist of mislukt. Geldt voor nieuwe partijen.",
    "Erros tolerados antes de uma grelha ser falhada: 5 em Fácil, 3 em Médio, 1 em Difícil e Especialista. No modo difícil, como sempre em Diabólico e Lenda, nenhum erro é assinalado: validas a tua grelha quando estiver cheia, e ela está certa ou falhada. Aplica-se aos novos jogos.",
    "判定失败前允许的错误数：简单 5 次，中等 3 次，困难和专家 1 次。在困难模式下（魔鬼和传奇难度始终如此），不会提示任何错误：填满后由你提交检查，结果只有正确或失败。对新对局生效。"),
"Débloquer tous les niveaux": ("Unlock all levels", "Alle niveaus ontgrendelen", "Desbloquear todos os níveis", "解锁所有难度"),
"Voir les grilles Légende": ("Browse Legend puzzles", "Bekijk de legendarische puzzels", "Ver grelhas de Lenda", "浏览传奇谜题"),
"Les niveaux se débloquent en gagnant des grilles du niveau précédent. Active ce réglage pour jouer tout de suite à tous les niveaux, Légende comprise.": ("Levels unlock as you win puzzles of the previous level. Turn this on to play every level right away, Legend included.", "Niveaus worden ontgrendeld door puzzels van het vorige niveau te winnen. Zet dit aan om meteen alle niveaus te spelen, ook Legende.", "Os níveis desbloqueiam-se ao ganhar puzzles do nível anterior. Ativa esta opção para jogar já todos os níveis, incluindo Lenda.", "赢得上一难度的题目即可解锁下一难度。开启此项可立即游玩所有难度，包括传奇。"),
"Grand écran": ("Big screen", "Groot scherm", "Ecrã grande", "大屏模式"),
"Bac à sable": ("Sandbox", "Zandbak", "Caixa de areia", "沙盒"),
"Importer": ("Import", "Importeren", "Importar", "导入"),
"Rien à importer": ("Nothing to import", "Niets om te importeren", "Nada para importar", "没有可导入的内容"),
"Copie d'abord une grille (81 chiffres, 0 ou un point pour une case vide) ou un code Sudokuno, puis touche Importer.": (
    "First copy a puzzle (81 digits, 0 or a dot for an empty cell) or a Sudokuno code, then tap Import.",
    "Kopieer eerst een puzzel (81 cijfers, 0 of een punt voor een leeg vakje) of een Sudokuno-code en tik dan op Importeren.",
    "Copia primeiro uma grelha (81 algarismos, 0 ou um ponto para uma casa vazia) ou um código Sudokuno, e depois toca em Importar.",
    "请先复制一道题（81 个数字，空格用 0 或点表示）或一个 Sudokuno 代码，然后轻点“导入”。"),
"Motif symétrique, comme les grilles des créateurs.": ("Symmetric pattern, like hand-crafted puzzles.", "Symmetrisch patroon, zoals bij ontworpen puzzels.", "Padrão simétrico, como nas grelhas de autor.", "对称图案，就像出题人设计的题目。"),
})

# --- Liens https, lien invalide, sauvegarde de secours, indices en mode validation, coach (audit 12/2026) ---
T.update({
"La case %1$@ n'a plus qu'un candidat : le %2$@. Les autres chiffres sont soit déjà dans sa ligne, sa colonne ou son bloc, soit éliminés de cette case par les étapes précédentes.": (
    "Cell %1$@ has only one candidate left: %2$@. Every other number is either already in its row, column or box, or was eliminated from this cell by earlier steps.",
    "Vakje %1$@ heeft nog maar één kandidaat: de %2$@. Elk ander cijfer staat al in zijn rij, kolom of blok, of is in eerdere stappen uit dit vakje weggestreept.",
    "A casa %1$@ só tem um candidato: o %2$@. Os outros números ou já estão na sua linha, coluna ou bloco, ou foram eliminados desta casa nos passos anteriores.",
    "格子 %1$@ 只剩一个候选数：%2$@。其他数字要么已出现在它所在的行、列或宫中，要么已在前面的步骤中从这个格子里删除。"),
"Dans %2$@, le %1$@ n'a de place que dans %3$@. Chacune de ces lignes aura son %1$@ dans l'une de ces colonnes, jamais deux dans la même : ces colonnes reçoivent donc leur %1$@ dans ces lignes-là. On le retire de toutes les autres cases dans %3$@.": (
    "In %2$@, %1$@ only fits in %3$@. Each of these rows will have its %1$@ in one of these columns, never two in the same one: so these columns get their %1$@ from these rows. Remove it from every other cell in %3$@.",
    "In %2$@ past de %1$@ alleen in %3$@. Elk van deze rijen krijgt zijn %1$@ in een van deze kolommen, nooit twee in dezelfde: deze kolommen krijgen hun %1$@ dus in deze rijen. Verwijder hem uit alle andere vakjes in %3$@.",
    "Em %2$@, o %1$@ só tem lugar em %3$@. Cada uma destas linhas terá o seu %1$@ numa destas colunas, nunca dois na mesma: estas colunas recebem portanto o seu %1$@ nestas linhas. Retira-se de todas as outras casas em %3$@.",
    "在%2$@中，%1$@ 只能落在%3$@。这几行各自的 %1$@ 都会落在这几列中的某一列，且不会有两个落在同一列：因此这几列的 %1$@ 都来自这几行。把它从%3$@的其他格子中删除。"),
"Dans %2$@, le %1$@ n'a de place que dans %3$@. Chacune de ces colonnes aura son %1$@ dans l'une de ces lignes, jamais deux dans la même : ces lignes reçoivent donc leur %1$@ dans ces colonnes-là. On le retire de toutes les autres cases dans %3$@.": (
    "In %2$@, %1$@ only fits in %3$@. Each of these columns will have its %1$@ in one of these rows, never two in the same one: so these rows get their %1$@ from these columns. Remove it from every other cell in %3$@.",
    "In %2$@ past de %1$@ alleen in %3$@. Elk van deze kolommen krijgt zijn %1$@ in een van deze rijen, nooit twee in dezelfde: deze rijen krijgen hun %1$@ dus in deze kolommen. Verwijder hem uit alle andere vakjes in %3$@.",
    "Em %2$@, o %1$@ só tem lugar em %3$@. Cada uma destas colunas terá o seu %1$@ numa destas linhas, nunca dois na mesma: estas linhas recebem portanto o seu %1$@ nestas colunas. Retira-se de todas as outras casas em %3$@.",
    "在%2$@中，%1$@ 只能落在%3$@。这几列各自的 %1$@ 都会落在这几行中的某一行，且不会有两个落在同一行：因此这几行的 %1$@ 都来自这几列。把它从%3$@的其他格子中删除。"),
"Repère une case à trois candidats : ce sera le pivot. Cherche deux cases à deux candidats qu'elle voit, formées de ses chiffres : elles ont un chiffre en commun, et leur autre chiffre diffère. Seule une case qui voit le pivot et les deux ailes perd ce chiffre commun.": (
    "Spot a cell with three candidates: it will be the pivot. Look for two cells with two candidates that it sees, made of its numbers: they share one number, and their other number differs. Only a cell that sees the pivot and both wings loses that shared number.",
    "Zoek een vakje met drie kandidaten: dat wordt de spil. Zoek twee vakjes met twee kandidaten die het ziet en die uit zijn cijfers bestaan: ze hebben één cijfer gemeen en hun andere cijfer verschilt. Alleen een vakje dat de spil en beide vleugels ziet, verliest dat gemeenschappelijke cijfer.",
    "Identifica uma casa com três candidatos: será o pivô. Procura duas casas com dois candidatos que ela vê, formadas pelos seus números: têm um número em comum, e o outro número é diferente. Só uma casa que vê o pivô e as duas asas perde esse número comum.",
    "找一个有三个候选数的格子作为枢纽。再找它能看到的两个双候选数格子，其候选数都取自枢纽：它们有一个共同的数字，另一个数字各不相同。只有同时看到枢纽和两个翼格的格子，才能删去这个共同数字。"),
"Lien impossible à ouvrir": ("Can't open this link", "Deze link kan niet worden geopend", "Não é possível abrir esta ligação", "无法打开此链接"),
"Ce lien ne contient pas de code de grille valide. Il a peut-être été coupé : colle le message entier dans Accueil › Grille partagée.": (
    "This link doesn't contain a valid puzzle code. It may have been cut off: paste the whole message in Home › Shared puzzle.",
    "Deze link bevat geen geldige puzzelcode. Misschien is hij afgebroken: plak het hele bericht in Start › Gedeelde puzzel.",
    "Esta ligação não contém um código de grelha válido. Talvez tenha sido cortada: cola a mensagem inteira em Início › Grelha partilhada.",
    "此链接不含有效的谜题代码，可能被截断了：请把完整消息粘贴到 主页 › 分享的谜题。"),
"Cette grille du jour n'est pas encore disponible. Reviens le %@.": (
    "This daily puzzle isn't available yet. Come back on %@.",
    "Deze puzzel van de dag is nog niet beschikbaar. Kom terug op %@.",
    "Esta grelha do dia ainda não está disponível. Volta a %@.",
    "这道每日谜题尚未开放，请于 %@ 再来。"),
"Sauvegarde restaurée": ("Saved data restored", "Opgeslagen gegevens hersteld", "Dados guardados restaurados", "已恢复存档"),
"Sauvegarde illisible": ("Saved data unreadable", "Opgeslagen gegevens onleesbaar", "Dados guardados ilegíveis", "存档无法读取"),
"Le fichier de sauvegarde n'a pas pu être lu : Sudokuno a repris sa copie de secours. Les toutes dernières actions avant la fermeture peuvent manquer.": (
    "The save file couldn't be read: Sudokuno restored its backup copy. Your very last actions before the app closed may be missing.",
    "Het opslagbestand kon niet worden gelezen: Sudokuno heeft de reservekopie teruggezet. Je allerlaatste acties voor het sluiten kunnen ontbreken.",
    "Não foi possível ler o ficheiro de dados: o Sudokuno recuperou a cópia de segurança. As últimas ações antes do fecho podem faltar.",
    "无法读取存档文件：Sudokuno 已恢复备份副本。关闭前的最后几步操作可能会丢失。"),
"Le fichier de sauvegarde n'a pas pu être lu et aucune copie de secours n'était lisible : Sudokuno repart de zéro. L'ancien fichier n'a pas été effacé, il est gardé sur l'appareil sous le nom %@.": (
    "The save file couldn't be read and no readable backup was found: Sudokuno is starting from scratch. The old file hasn't been deleted; it is kept on the device as %@.",
    "Het opslagbestand kon niet worden gelezen en er was geen leesbare reservekopie: Sudokuno begint opnieuw. Het oude bestand is niet gewist; het blijft op het apparaat bewaard als %@.",
    "Não foi possível ler o ficheiro de dados e nenhuma cópia de segurança era legível: o Sudokuno recomeça do zero. O ficheiro antigo não foi apagado; fica guardado no dispositivo com o nome %@.",
    "无法读取存档文件，也没有可读的备份：Sudokuno 将从头开始。旧文件没有被删除，已以 %@ 为名保存在设备上。"),
"Les indices ne sont pas proposés au niveau Légende.": ("Hints aren't offered at the Legend level.", "Op het niveau Legende zijn er geen hints.", "As dicas não estão disponíveis no nível Lenda.", "传奇难度不提供提示。"),
"Indice (si les indices sont activés, sauf en Légende)": ("Hint (when hints are on, except in Legend)", "Hint (als hints aan staan, behalve bij Legende)", "Dica (se as dicas estiverem ativas, exceto em Lenda)", "提示（开启提示时；传奇难度除外）"),
"Copie d'abord une grille (81 chiffres, 0 ou un point pour une case vide) ou un code Sudokuno, puis touche Coller.": (
    "First copy a puzzle (81 digits, 0 or a dot for an empty cell) or a Sudokuno code, then tap Paste.",
    "Kopieer eerst een puzzel (81 cijfers, 0 of een punt voor een leeg vakje) of een Sudokuno-code en tik dan op Plakken.",
    "Copia primeiro uma grelha (81 algarismos, 0 ou um ponto para uma casa vazia) ou um código Sudokuno, e depois toca em Colar.",
    "请先复制一道题（81 个数字，空格用 0 或点表示）或一个 Sudokuno 代码，然后轻点“粘贴”。"),
})
P.update({
"Ta grille contenait %lld chiffres faux au moment de la validation.": {
    "fr": ("Ta grille contenait %lld chiffre faux au moment de la validation.", "Ta grille contenait %lld chiffres faux au moment de la validation."),
    "en": ("Your grid had %lld wrong number when you checked it.", "Your grid had %lld wrong numbers when you checked it."),
    "nl": ("Je rooster bevatte %lld fout cijfer toen je het controleerde.", "Je rooster bevatte %lld foute cijfers toen je het controleerde."),
    "pt-PT": ("A tua grelha tinha %lld número errado no momento da validação.", "A tua grelha tinha %lld números errados no momento da validação."),
    "zh-Hans": (None, "提交检查时，你的盘面有 %lld 个错误数字。")},
})

# --- Audit 04 (interface) : boutons visibles, accessibilité, textes plus clairs ---
T.update({
# Historique, Mes grilles : boutons visibles (règle 5.6)
"Modifier": ("Edit", "Wijzigen", "Editar", "编辑"),
"Réussie": ("Solved", "Opgelost", "Resolvida", "已完成"),
"Touche Modifier pour supprimer une partie en cours (ou glisse-la vers la gauche).": (
    "Tap Edit to delete a game in progress (or swipe it left).",
    "Tik op Wijzigen om een lopende partij te verwijderen (of veeg hem naar links).",
    "Toca em Editar para apagar um jogo em curso (ou desliza-o para a esquerda).",
    "轻点“编辑”可删除进行中的游戏（或向左滑动）。"),
"Touche une grille pour la jouer, ou le bouton de partage pour l'envoyer. Touche Modifier pour en retirer une de la liste (ou glisse-la vers la gauche).": (
    "Tap a puzzle to play it, or the share button to send it. Tap Edit to remove one from the list (or swipe it left).",
    "Tik op een puzzel om hem te spelen, of op de deelknop om hem te versturen. Tik op Wijzigen om er een uit de lijst te halen (of veeg hem naar links).",
    "Toca num puzzle para o jogar, ou no botão de partilha para o enviar. Toca em Editar para retirar um da lista (ou desliza-o para a esquerda).",
    "轻点数独即可开始，轻点分享按钮可发送。轻点“编辑”可将其从列表中移除（或向左滑动）。"),
"Aucune grille créée. Crée la tienne avec le bac à sable !": (
    "No puzzles created yet. Make your own in the Sandbox!",
    "Nog geen puzzels gemaakt. Maak je eigen puzzel in de Zandbak!",
    "Ainda não criaste puzzles. Cria o teu na Caixa de areia!",
    "还没有创建数独。用沙盒创建你自己的吧！"),
# Niveaux : mots simples d'abord, techniques ensuite
"Pour débuter": ("For beginners", "Voor beginners", "Para começar", "适合入门"),
"Pour prendre de l'assurance": ("To build confidence", "Om zelfvertrouwen op te bouwen", "Para ganhar confiança", "提升信心"),
"Pour joueurs confirmés": ("For experienced players", "Voor ervaren spelers", "Para jogadores experientes", "适合有经验的玩家"),
"Pour joueurs aguerris": ("For seasoned players", "Voor doorgewinterde spelers", "Para jogadores veteranos", "适合老练的玩家"),
"Très difficile : tu valides à la fin": ("Very hard: you check your grid at the end", "Zeer moeilijk: je controleert je rooster aan het einde", "Muito difícil: validas a grelha no fim", "非常难：最后才检查盘面"),
"Singletons": ("Singles", "Singles", "Únicos", "唯一数"),
# Indices et temps sans émoji dans l'app
"sans aide": ("no assists", "zonder hulp", "sem ajuda", "无辅助"),
"sans indice": ("no hints", "zonder hints", "sem dicas", "无提示"),
"Battre %@": ("Beat %@", "Versla %@", "Bater %@", "超越 %@"),
"Désactivés": ("Off", "Uit", "Desativadas", "已关闭"),
# Réglages
"Mode clair ou sombre": ("Light or dark mode", "Lichte of donkere modus", "Modo claro ou escuro", "浅色或深色模式"),
"Chaque thème existe en clair et en sombre : le mode se choisit sur l'écran Réglages. Les couleurs des erreurs, des indices, de la série et des niveaux restent les mêmes.": (
    "Every theme comes in light and dark: choose the mode on the Settings screen. The colours of mistakes, hints, the streak and the levels stay the same.",
    "Elk thema bestaat in licht en donker: kies de modus op het scherm Instellingen. De kleuren van fouten, hints, de reeks en de niveaus blijven hetzelfde.",
    "Cada tema existe em claro e em escuro: o modo escolhe-se no ecrã Definições. As cores dos erros, das dicas, da série e dos níveis mantêm-se.",
    "每个主题都有浅色和深色两种：在“设置”页面选择模式。错误、提示、连胜和难度的颜色保持不变。"),
"Effacer statistiques, série et parties": ("Erase statistics, streak and games", "Statistieken, reeks en partijen wissen", "Apagar estatísticas, série e jogos", "清除统计、连胜和游戏"),
"Effacer statistiques, série et parties ?": ("Erase statistics, streak and games?", "Statistieken, reeks en partijen wissen?", "Apagar estatísticas, série e jogos?", "清除统计、连胜和游戏？"),
"Efface de cet appareil les statistiques, la série, les objectifs, les scores, l'historique, les parties en cours et Mes grilles. Les réglages et l'apparence sont gardés.": (
    "Erases statistics, streak, goals, scores, history, games in progress and My puzzles from this device. Settings and appearance are kept.",
    "Wist statistieken, reeks, doelen, scores, geschiedenis, lopende partijen en Mijn puzzels van dit apparaat. Instellingen en weergave blijven bewaard.",
    "Apaga deste dispositivo as estatísticas, a série, os objetivos, as pontuações, o histórico, os jogos em curso e Os meus puzzles. As definições e a aparência são mantidas.",
    "从此设备清除统计、连胜、目标、分数、历史、进行中的游戏和“我的数独”。设置和外观会保留。"),
"Statistiques, série, objectifs, scores, historique, parties en cours et Mes grilles seront effacés. C'est définitif.": (
    "Statistics, streak, goals, scores, history, games in progress and My puzzles will be erased. This can't be undone.",
    "Statistieken, reeks, doelen, scores, geschiedenis, lopende partijen en Mijn puzzels worden gewist. Dit kan niet ongedaan worden gemaakt.",
    "As estatísticas, a série, os objetivos, as pontuações, o histórico, os jogos em curso e Os meus puzzles serão apagados. É definitivo.",
    "统计、连胜、目标、分数、历史、进行中的游戏和“我的数独”都将被清除，且无法恢复。"),
# Grille partagée : erreurs de saisie
"Code invalide : un code Sudokuno commence par SKN1.": ("Invalid code: a Sudokuno code starts with SKN1.", "Ongeldige code: een Sudokuno-code begint met SKN1.", "Código inválido: um código Sudokuno começa por SKN1.", "代码无效：Sudokuno 代码以 SKN1 开头。"),
"Code invalide : la lettre après SKN1 ne correspond à aucun type de grille.": ("Invalid code: the letter after SKN1 doesn't match any puzzle type.", "Ongeldige code: de letter na SKN1 hoort bij geen enkel puzzeltype.", "Código inválido: a letra depois de SKN1 não corresponde a nenhum tipo de grelha.", "代码无效：SKN1 后面的字母不对应任何题目类型。"),
"Code incomplet : il manque des caractères.": ("Incomplete code: some characters are missing.", "Onvolledige code: er ontbreken tekens.", "Código incompleto: faltam caracteres.", "代码不完整：缺少字符。"),
"Code mal recopié : un caractère est faux. Vérifie-le caractère par caractère.": ("Code copied wrongly: one character is wrong. Check it character by character.", "Code verkeerd overgenomen: een teken klopt niet. Controleer hem teken voor teken.", "Código mal copiado: um carácter está errado. Verifica-o carácter a carácter.", "代码抄写有误：有一个字符不对。请逐个字符检查。"),
# Replay, explication
"Coup": ("Move", "Zet", "Jogada", "步"),
"%1$lld sur %2$lld": ("%1$lld of %2$lld", "%1$lld van %2$lld", "%1$lld de %2$lld", "第 %1$lld 步，共 %2$lld 步"),
"Coup précédent de l'hypothèse": ("Previous step of the assumption", "Vorige stap van de aanname", "Passo anterior da hipótese", "假设的上一步"),
"Coup suivant de l'hypothèse": ("Next step of the assumption", "Volgende stap van de aanname", "Passo seguinte da hipótese", "假设的下一步"),
"Montre la grille à ce moment de l'hypothèse": ("Shows the grid at this point of the assumption", "Toont het rooster op dit punt van de aanname", "Mostra a grelha neste ponto da hipótese", "显示假设进行到此处时的盘面"),
# VoiceOver : cases et blocs en clair (l'écran garde L2C5 et « bloc 1 »)
"ligne %1$@, colonne %2$@": ("row %1$@, column %2$@", "rij %1$@, kolom %2$@", "linha %1$@, coluna %2$@", "第 %1$@ 行第 %2$@ 列"),
"le bloc en haut à gauche": ("the top-left box", "het blok linksboven", "o bloco em cima à esquerda", "左上宫"),
"le bloc en haut au milieu": ("the top-middle box", "het blok middenboven", "o bloco em cima ao meio", "上中宫"),
"le bloc en haut à droite": ("the top-right box", "het blok rechtsboven", "o bloco em cima à direita", "右上宫"),
"le bloc au milieu à gauche": ("the middle-left box", "het blok middenlinks", "o bloco ao meio à esquerda", "中左宫"),
"le bloc du centre": ("the centre box", "het middelste blok", "o bloco do centro", "中宫"),
"le bloc au milieu à droite": ("the middle-right box", "het blok middenrechts", "o bloco ao meio à direita", "中右宫"),
"le bloc en bas à gauche": ("the bottom-left box", "het blok linksonder", "o bloco em baixo à esquerda", "左下宫"),
"le bloc en bas au milieu": ("the bottom-middle box", "het blok middenonder", "o bloco em baixo ao meio", "下中宫"),
"le bloc en bas à droite": ("the bottom-right box", "het blok rechtsonder", "o bloco em baixo à direita", "右下宫"),
# Partie
"Erreurs : %1$lld sur %2$lld": ("Mistakes: %1$lld of %2$lld", "Fouten: %1$lld van %2$lld", "Erros: %1$lld de %2$lld", "错误：%1$lld/%2$lld"),
# Mes symboles › Recadrer : déplacer sans glisser
"Centrer": ("Center", "Centreren", "Centrar", "居中"),
"Déplacer l'image vers la gauche": ("Move the image left", "Afbeelding naar links verplaatsen", "Mover a imagem para a esquerda", "向左移动图片"),
"Déplacer l'image vers la droite": ("Move the image right", "Afbeelding naar rechts verplaatsen", "Mover a imagem para a direita", "向右移动图片"),
"Déplacer l'image vers le haut": ("Move the image up", "Afbeelding omhoog verplaatsen", "Mover a imagem para cima", "向上移动图片"),
"Déplacer l'image vers le bas": ("Move the image down", "Afbeelding omlaag verplaatsen", "Mover a imagem para baixo", "向下移动图片"),
"Zoome avec le curseur, déplace l'image avec les flèches (ou fais-la glisser), puis touche OK.": (
    "Zoom with the slider, move the image with the arrows (or drag it), then tap OK.",
    "Zoom met de schuifregelaar, verplaats de afbeelding met de pijlen (of sleep hem) en tik dan op OK.",
    "Amplia com o cursor, move a imagem com as setas (ou arrasta-a) e depois toca em OK.",
    "用滑块缩放，用箭头移动图片（或拖动），然后轻点“好”。"),
})
P.update({
"%lld indices": {
    "fr": ("%lld indice", "%lld indices"),
    "en": ("%lld hint", "%lld hints"),
    "nl": ("%lld hint", "%lld hints"),
    "pt-PT": ("%lld dica", "%lld dicas"),
    "zh-Hans": (None, "%lld 次提示")},
"Jalon atteint : %lld jours": {
    "fr": ("Jalon atteint : %lld jour", "Jalon atteint : %lld jours"),
    "en": ("Milestone reached: %lld day", "Milestone reached: %lld days"),
    "nl": ("Mijlpaal bereikt: %lld dag", "Mijlpaal bereikt: %lld dagen"),
    "pt-PT": ("Marco alcançado: %lld dia", "Marco alcançado: %lld dias"),
    "zh-Hans": (None, "达成里程碑：%lld 天")},
"Tu as fait %lld dons. Merci !": {
    "fr": ("Tu as fait %lld don. Merci !", "Tu as fait %lld dons. Merci !"),
    "en": ("You've tipped %lld time. Thank you!", "You've tipped %lld times. Thank you!"),
    "nl": ("Je hebt %lld keer een fooi gegeven. Bedankt!", "Je hebt %lld keer een fooi gegeven. Bedankt!"),
    "pt-PT": ("Fizeste %lld donativo. Obrigado!", "Fizeste %lld donativos. Obrigado!"),
    "zh-Hans": (None, "你已打赏 %lld 次，谢谢！")},
})

# --- Relecture de la 1.1.0 : sauvegarde illisible, partie déjà en cours, dons, gel de série ---
T.update({
# Deux nombres : pas de règle de pluriel (les valeurs, 7 et 2, sont fixes et Xcode ne saurait pas lequel accorder).
"Tu gagnes un gel tous les %1$lld jours de série (%2$lld au maximum). Un gel protège ta série si tu oublies un jour.": (
    "You earn a freeze every %1$lld days of streak (%2$lld max). A freeze protects your streak if you miss a day.",
    "Je verdient een bevriezing per %1$lld dagen reeks (maximaal %2$lld). Een bevriezing beschermt je reeks als je een dag mist.",
    "Ganhas um congelamento a cada %1$lld dias de série (%2$lld no máximo). Um congelamento protege a tua série se falhares um dia.",
    "每连胜 %1$lld 天可获得一次冻结（最多 %2$lld 次）。忘记一天时，冻结可以保护你的连胜。"),
"Merci !": ("Thank you!", "Bedankt!", "Obrigado!", "谢谢！"),
"Réessayer": ("Try again", "Opnieuw proberen", "Tentar novamente", "重试"),
"Cette grille est déjà en cours": ("This puzzle is already in progress", "Deze puzzel is al bezig", "Esta grelha já está em curso", "这道题正在进行中"),
"Ouvrir la partie en cours": ("Open the current game", "Huidige partij openen", "Abrir o jogo em curso", "打开进行中的游戏"),
"Remplacer par la partie abandonnée": ("Replace with the abandoned game", "Vervangen door de opgegeven partij", "Substituir pelo jogo abandonado", "替换为已放弃的游戏"),
"Partie en cours : %1$@. Partie abandonnée : %2$@. Si tu remplaces la partie en cours, elle est perdue.": (
    "Current game: %1$@. Abandoned game: %2$@. If you replace the current game, it is lost.",
    "Huidige partij: %1$@. Opgegeven partij: %2$@. Als je de huidige partij vervangt, ben je ze kwijt.",
    "Jogo em curso: %1$@. Jogo abandonado: %2$@. Se substituíres o jogo em curso, perde-se.",
    "进行中的游戏：%1$@。已放弃的游戏：%2$@。如果替换，进行中的游戏将会丢失。"),
"Ta sauvegarde existe, mais elle ne peut pas être lue pour l'instant. Elle n'est pas effacée et rien n'est enregistré en attendant. Sudokuno réessaiera quand tu reviendras dans l'app ; si tu la fermes avant, ce que tu joues maintenant sera perdu.": (
    "Your saved data exists but can't be read right now. It hasn't been erased, and nothing is being saved in the meantime. Sudokuno will try again when you come back to the app; if you close it before then, what you play now will be lost.",
    "Je opgeslagen gegevens bestaan, maar kunnen nu niet worden gelezen. Ze zijn niet gewist en ondertussen wordt niets opgeslagen. Sudokuno probeert het opnieuw wanneer je terugkeert naar de app; sluit je de app eerder af, dan gaat verloren wat je nu speelt.",
    "Os teus dados guardados existem, mas não podem ser lidos de momento. Não foram apagados e, entretanto, nada é guardado. O Sudokuno tentará de novo quando voltares à app; se a fechares antes, o que jogares agora perde-se.",
    "你的存档仍然存在，但目前无法读取。存档没有被清除，在此期间也不会保存任何内容。当你返回 App 时，Sudokuno 会重试；如果在那之前关闭 App，现在玩的内容将会丢失。"),
})

# --- Niveaux notés (docs/coach/niveaux.md) ---
T.update({
"La note": ("Difficulty rating", "Moeilijkheidsgraad", "Grau de dificuldade", "难度评分"),
"La technique la plus dure dont tu as besoin donne le niveau. Plus il y a de passages difficiles, plus la note monte dans ce niveau. Elle monte aussi quand il y a peu de chiffres trouvables en même temps.": (
    "The hardest technique you need sets the level. The more difficult passages there are, the higher the rating goes within that level. It also goes up when few numbers can be found at the same time.",
    "De moeilijkste techniek die je nodig hebt, bepaalt het niveau. Hoe meer lastige passages, hoe hoger de graad binnen dat niveau. De graad stijgt ook als er weinig cijfers tegelijk te vinden zijn.",
    "A técnica mais difícil de que precisas define o nível. Quantas mais passagens difíceis houver, mais sobe o grau dentro desse nível. Também sobe quando há poucos números que se possam encontrar ao mesmo tempo.",
    "你需要用到的最难技巧决定难度等级。难关越多，在该等级内的评分越高。同时能找出的数字越少，评分也越高。"),
"Copier le code": ("Copy code", "Code kopiëren", "Copiar código", "复制代码"),
"Explique la note": ("Explains the rating", "Legt de moeilijkheidsgraad uit", "Explica o grau de dificuldade", "解释难度评分"),
"Note de la grille : %@": ("Puzzle rating: %@", "Moeilijkheidsgraad van de puzzel: %@", "Grau de dificuldade da grelha: %@", "谜题评分：%@"),
"Avec les nouveaux niveaux : %@": ("With the new levels: %@", "Met de nieuwe niveaus: %@", "Com os novos níveis: %@", "按新的难度等级：%@"),
"Grille créée": ("Custom puzzle", "Eigen puzzel", "Grelha criada", "自制谜题"),
"Se joue sans notes.": ("Can be solved without notes.", "Op te lossen zonder notities.", "Resolve-se sem notas.", "无需笔记即可完成。"),
"Sans notes : chercher où va un chiffre": ("No notes: find where a number goes", "Zonder notities: zoek waar een cijfer hoort", "Sem notas: procurar onde vai um número", "无需笔记：找出数字的位置"),
"Toujours sans notes, mais plus serré": ("Still no notes, but tighter", "Nog steeds zonder notities, maar krapper", "Ainda sem notas, mas mais apertado", "仍无需笔记，但线索更紧"),
"Intersections, paires, triplets": ("Intersections, pairs, triples", "Intersecties, paren, drietallen", "Interseções, pares, trios", "区块、数对、三数组"),
"X-Wing, gratte-ciel, ailes, coloriage": ("X-Wing, skyscraper, wings, colouring", "X-Wing, wolkenkrabber, vleugels, kleuren", "X-Wing, arranha-céus, asas, coloração", "X-Wing、摩天楼、翼、染色"),
"Poissons à nageoire, ensembles, chaînes": ("Finned fish, sets, chains", "Vissen met vin, verzamelingen, ketens", "Peixes com barbatana, conjuntos, cadeias", "带鳍鱼、数组、链"),
})

# Campagne : parcours, chapitres, exercices, grille de fin de chapitre.
T.update({
"Premiers pas": ("First steps", "Eerste stappen", "Primeiros passos", "第一步"),
"Les premières notes": ("First notes", "De eerste notities", "As primeiras notas", "初用笔记"),
"Les groupes": ("Groups", "Groepen", "Os grupos", "数组"),
"Suivre un seul chiffre": ("Follow a single number", "Eén cijfer volgen", "Seguir um só número", "追踪一个数字"),
"Les ailes": ("Wings", "Vleugels", "As asas", "翼"),
"Une seule solution": ("Only one solution", "Maar één oplossing", "Uma só solução", "唯一解"),
"Poissons et couleurs": ("Fish and colours", "Vissen en kleuren", "Peixes e cores", "鱼与染色"),
"Les ensembles": ("Sets", "Verzamelingen", "Os conjuntos", "待定数组"),
"Les chaînes": ("Chains", "Kettingen", "As cadeias", "链"),
"Autres ailes et groupes": ("More wings and groups", "Meer vleugels en groepen", "Mais asas e grupos", "更多翼与数组"),
"Autres motifs à un chiffre": ("More single-number patterns", "Meer patronen met één cijfer", "Mais padrões de um só número", "更多单数字结构"),
"Autres poissons": ("More fish", "Meer vissen", "Mais peixes", "更多鱼"),
"Unicité avancée": ("Advanced uniqueness", "Uniciteit voor gevorderden", "Unicidade avançada", "进阶唯一性"),
"Symétries et indices": ("Symmetries and given numbers", "Symmetrie en gegeven cijfers", "Simetrias e números dados", "对称与题目数字"),
"Autres ensembles": ("More sets", "Meer verzamelingen", "Mais conjuntos", "更多待定数组"),
"Campagne": ("Campaign", "Campagne", "Campanha", "闯关"),
"Maître": ("Master", "Meester", "Mestre", "大师"),
"Chapitre %@": ("Chapter %@", "Hoofdstuk %@", "Capítulo %@", "第 %@ 章"),
"%1$@ : %2$@": ("%1$@: %2$@", "%1$@: %2$@", "%1$@: %2$@", "%1$@：%2$@"),
"Techniques : %1$@ sur %2$@": ("Techniques: %1$@ of %2$@", "Technieken: %1$@ van %2$@", "Técnicas: %1$@ de %2$@", "技巧：%1$@/%2$@"),
"Apprends les techniques une par une": ("Learn the techniques one by one", "Leer de technieken één voor één", "Aprende as técnicas uma a uma", "逐一学习技巧"),
"Parcours fini": ("All chapters finished", "Alle hoofdstukken klaar", "Percurso concluído", "全部章节已完成"),
"Neuf chapitres, dans l'ordre : une leçon, des exercices sur de vraies grilles, puis une grille entière.": (
    "Nine chapters, in order: a lesson, exercises on real puzzles, then a full puzzle.",
    "Negen hoofdstukken, op volgorde: een les, oefeningen op echte puzzels en dan een hele puzzel.",
    "Nove capítulos, por ordem: uma lição, exercícios em grelhas verdadeiras e depois uma grelha inteira.",
    "共九章，按顺序进行：先学一课，再做真实题目中的练习，最后完成一整道题。"),
"Rien ici ne change ton score, ta série ni tes statistiques.": (
    "Nothing here changes your score, your streak or your statistics.",
    "Niets hier verandert je score, je reeks of je statistieken.",
    "Nada aqui altera a tua pontuação, a tua série nem as tuas estatísticas.",
    "这里的一切都不会影响你的得分、连胜和统计数据。"),
"Facultatif, et ouvert dès le début : les techniques rares ou très difficiles. Une leçon et trois exercices chacune.": (
    "Optional, and open from the start: the rare or very hard techniques. One lesson and three exercises each.",
    "Niet verplicht, en vanaf het begin open: de zeldzame of heel moeilijke technieken. Elk met een les en drie oefeningen.",
    "Facultativo, e aberto desde o início: as técnicas raras ou muito difíceis. Uma lição e três exercícios cada.",
    "可选内容，一开始就开放：少见或很难的技巧。每个技巧有一课和三道练习。"),
"Fini": ("Finished", "Klaar", "Concluído", "已完成"),
"Finie": ("Finished", "Klaar", "Concluída", "已完成"),
"Acquise": ("Learned", "Geleerd", "Aprendida", "已掌握"),
"Techniques acquises : %1$@ sur %2$@": ("Techniques learned: %1$@ of %2$@", "Geleerde technieken: %1$@ van %2$@", "Técnicas aprendidas: %1$@ de %2$@", "已掌握技巧：%1$@/%2$@"),
"En cours. Il reste les exercices mélangés.": ("In progress. The mixed exercises are left.", "Bezig. Alleen nog de gemengde oefeningen.", "Em curso. Faltam os exercícios misturados.", "进行中，还剩混合练习。"),
"En cours. Il reste la grille entière.": ("In progress. The full puzzle is left.", "Bezig. Alleen nog de hele puzzel.", "Em curso. Falta a grelha inteira.", "进行中，还剩整道题。"),
"Fermé. S'ouvre après le chapitre %@.": ("Locked. Opens after chapter %@.", "Gesloten. Gaat open na hoofdstuk %@.", "Fechado. Abre depois do capítulo %@.", "未开放。完成第 %@ 章后开放。"),
"Fermé. Pour l'ouvrir, finis le chapitre %1$@, ou réussis seulement ses %2$@ exercices mélangés.": (
    "Locked. To open it, finish chapter %1$@, or just solve its %2$@ mixed exercises.",
    "Gesloten. Maak hoofdstuk %1$@ af om het te openen, of los alleen de %2$@ gemengde oefeningen ervan op.",
    "Fechado. Para o abrir, conclui o capítulo %1$@, ou resolve apenas os seus %2$@ exercícios misturados.",
    "未开放。完成第 %1$@ 章，或只做对该章的 %2$@ 道混合练习，即可开放。"),
"Leçon": ("Lesson", "Les", "Lição", "课程"),
"Leçon : %@": ("Lesson: %@", "Les: %@", "Lição: %@", "课程：%@"),
"Leçon à lire": ("Lesson to read", "Les nog te lezen", "Lição por ler", "课程待学"),
"Exercices : %@": ("Exercises: %@", "Oefeningen: %@", "Exercícios: %@", "练习：%@"),
"Exercices guidés : %1$@ sur %2$@": ("Guided exercises: %1$@ of %2$@", "Oefeningen met hulp: %1$@ van %2$@", "Exercícios guiados: %1$@ de %2$@", "引导练习：%1$@/%2$@"),
"Exercices seul : %1$@ sur %2$@": ("Solo exercises: %1$@ of %2$@", "Zelfstandige oefeningen: %1$@ van %2$@", "Exercícios a solo: %1$@ de %2$@", "独立练习：%1$@/%2$@"),
"Exercices mélangés": ("Mixed exercises", "Gemengde oefeningen", "Exercícios misturados", "混合练习"),
"Exercices mélangés réussis": ("Mixed exercises solved", "Gemengde oefeningen opgelost", "Exercícios misturados resolvidos", "混合练习已全部做对"),
"Sans le nom de la technique : %1$@ sur %2$@": ("Without the name of the technique: %1$@ of %2$@", "Zonder de naam van de techniek: %1$@ van %2$@", "Sem o nome da técnica: %1$@ de %2$@", "不显示技巧名称：%1$@/%2$@"),
"Grille entière": ("Full puzzle", "Hele puzzel", "Grelha inteira", "整道题"),
"Une vraie grille, avec les techniques vues jusqu'ici": ("A real puzzle, with the techniques seen so far", "Een echte puzzel, met de technieken tot nu toe", "Uma grelha verdadeira, com as técnicas vistas até aqui", "一道真实题目，只需目前学过的技巧"),
"En cours : %@ cases sur 81": ("In progress: %@ of 81 cells", "Bezig: %@ van 81 vakjes", "Em curso: %@ de 81 casas", "进行中：%@/81 格"),
"Fin du chapitre": ("End of the chapter", "Einde van het hoofdstuk", "Fim do capítulo", "本章结尾"),
"Chapitre fini": ("Chapter finished", "Hoofdstuk klaar", "Capítulo concluído", "本章已完成"),
"Pour chaque technique : la leçon, %1$@ exercices guidés, puis %2$@ seul.": (
    "For each technique: the lesson, %1$@ guided exercises, then %2$@ on your own.",
    "Voor elke techniek: de les, %1$@ oefeningen met hulp en dan %2$@ zelfstandig.",
    "Para cada técnica: a lição, %1$@ exercícios guiados e depois %2$@ a solo.",
    "每个技巧：先学课程，再做 %1$@ 道引导练习，最后独立完成 %2$@ 道。"),
"Facultatif. Pour chaque technique : la leçon, puis %@ exercices seul.": (
    "Optional. For each technique: the lesson, then %@ exercises on your own.",
    "Niet verplicht. Voor elke techniek: de les en dan %@ zelfstandige oefeningen.",
    "Facultativo. Para cada técnica: a lição e depois %@ exercícios a solo.",
    "可选。每个技巧：先学课程，再独立完成 %@ 道练习。"),
"Tu connais ces techniques ? Réussis les %@ exercices mélangés : le chapitre suivant s'ouvre, sans passer par les leçons.": (
    "Know these techniques? Solve the %@ mixed exercises: the next chapter opens, without going through the lessons.",
    "Ken je deze technieken? Los de %@ gemengde oefeningen op: het volgende hoofdstuk gaat open, zonder de lessen te volgen.",
    "Conheces estas técnicas? Resolve os %@ exercícios misturados: o capítulo seguinte abre, sem passar pelas lições.",
    "已经会这些技巧？做对 %@ 道混合练习，无需学习课程即可开放下一章。"),
"Tu connais ces techniques ? Essaie tout de suite les %@ exercices mélangés.": (
    "Know these techniques? Try the %@ mixed exercises right away.",
    "Ken je deze technieken? Probeer meteen de %@ gemengde oefeningen.",
    "Conheces estas técnicas? Experimenta já os %@ exercícios misturados.",
    "已经会这些技巧？直接试试 %@ 道混合练习。"),
"Je connais déjà": ("I already know these", "Ik ken ze al", "Já conheço", "我已经会了"),
"Aller au chapitre %@": ("Go to chapter %@", "Naar hoofdstuk %@", "Ir para o capítulo %@", "前往第 %@ 章"),
"Retour au chapitre": ("Back to the chapter", "Terug naar het hoofdstuk", "Voltar ao capítulo", "返回本章"),
"Passer aux exercices": ("Go to the exercises", "Naar de oefeningen", "Passar aos exercícios", "开始练习"),
"S'entraîner encore": ("Practise more", "Meer oefenen", "Praticar mais", "继续练习"),
"Guidé : %1$@ sur %2$@": ("Guided: %1$@ of %2$@", "Met hulp: %1$@ van %2$@", "Guiado: %1$@ de %2$@", "引导：%1$@/%2$@"),
"Seul : %1$@ sur %2$@": ("Solo: %1$@ of %2$@", "Zelfstandig: %1$@ van %2$@", "A solo: %1$@ de %2$@", "独立：%1$@/%2$@"),
"Mélangé : %1$@ sur %2$@": ("Mixed: %1$@ of %2$@", "Gemengd: %1$@ van %2$@", "Misturado: %1$@ de %2$@", "混合：%1$@/%2$@"),
"En plus": ("Extra", "Extra", "Extra", "额外练习"),
"Quelle technique ?": ("Which technique?", "Welke techniek?", "Que técnica?", "是哪个技巧？"),
"Une technique de ce chapitre sert ici. À toi de trouver laquelle.": (
    "A technique from this chapter works here. Find out which one.",
    "Een techniek uit dit hoofdstuk werkt hier. Zoek uit welke.",
    "Uma técnica deste capítulo serve aqui. Descobre qual.",
    "这里可以用本章的一个技巧。找出是哪个。"),
"Touche une case, puis son chiffre.": ("Tap a cell, then its number.", "Tik op een vakje en dan op het cijfer.", "Toca numa casa e depois no seu número.", "点一个格子，再点它的数字。"),
"Touche une case, puis le chiffre à poser.": ("Tap a cell, then the number to place.", "Tik op een vakje en dan op het cijfer dat erin hoort.", "Toca numa casa e depois no número a colocar.", "点一个格子，再点要填入的数字。"),
"Touche une case, puis chaque candidat à retirer.": ("Tap a cell, then each candidate to remove.", "Tik op een vakje en dan op elke kandidaat die weg moet.", "Toca numa casa e depois em cada candidato a apagar.", "点一个格子，再点每个要删除的候选数。"),
"Regarde la zone en couleur.": ("Look at the coloured area.", "Kijk naar de gekleurde zone.", "Olha para a zona colorida.", "看看着色的区域。"),
"Suis le %@ dans la zone en couleur.": ("Follow the %@ in the coloured area.", "Volg de %@ in de gekleurde zone.", "Segue o %@ na zona colorida.", "在着色区域中追踪 %@。"),
"Annuler le geste": ("Undo", "Herstel", "Desfazer", "撤销"),
"Geste": ("Action", "Actie", "Ação", "操作"),
"Retirer": ("Remove", "Verwijderen", "Apagar", "删除"),
"Poser": ("Place", "Invullen", "Colocar", "填入"),
"Poser le %@": ("Place %@", "%@ invullen", "Colocar o %@", "填入 %@"),
"Retirer le %@": ("Remove %@", "%@ verwijderen", "Apagar o %@", "删除 %@"),
"Remettre le %@": ("Put %@ back", "%@ terugzetten", "Repor o %@", "恢复 %@"),
"Vérifier": ("Check", "Controleren", "Verificar", "检查"),
"Aide": ("Help", "Hulp", "Ajuda", "帮助"),
"Aide %1$@ sur %2$@": ("Help %1$@ of %2$@", "Hulp %1$@ van %2$@", "Ajuda %1$@ de %2$@", "帮助 %1$@/%2$@"),
"Voir une aide ?": ("Show some help?", "Hulp bekijken?", "Ver uma ajuda?", "要看帮助吗？"),
"Voir l'aide": ("Show help", "Hulp bekijken", "Ver a ajuda", "查看帮助"),
"Cet exercice ne comptera plus : un autre te sera donné ensuite.": (
    "This exercise will no longer count: you will get another one afterwards.",
    "Deze oefening telt dan niet meer: je krijgt daarna een andere.",
    "Este exercício deixará de contar: receberás outro a seguir.",
    "本题将不再计入，之后会换一道新题。"),
"Il ne manque qu'un chiffre dans %@.": ("Only one number is missing in %@.", "Er ontbreekt maar één cijfer in %@.", "Só falta um número nesta zona: %@.", "%@只缺一个数字。"),
"Un seul chiffre est encore possible dans la case en couleur.": ("Only one number is still possible in the coloured cell.", "In het gekleurde vakje is nog maar één cijfer mogelijk.", "Na casa colorida, só um número ainda é possível.", "着色的格子里只剩一个可能的数字。"),
"Cherche où va le %1$@ dans %2$@.": ("Find where %1$@ goes in %2$@.", "Zoek waar de %1$@ hoort in %2$@.", "Procura o lugar do %1$@ nesta zona: %2$@.", "找出 %1$@ 在%2$@中的位置。"),
"Rien à vérifier": ("Nothing to check", "Niets te controleren", "Nada para verificar", "没有可检查的内容"),
"Pose un chiffre d'abord.": ("Place a number first.", "Vul eerst een cijfer in.", "Coloca primeiro um número.", "请先填入一个数字。"),
"Retire un candidat ou pose un chiffre d'abord.": ("Remove a candidate or place a number first.", "Verwijder eerst een kandidaat of vul een cijfer in.", "Apaga primeiro um candidato ou coloca um número.", "请先删除一个候选数或填入一个数字。"),
"Réussi": ("Solved", "Gelukt", "Conseguido", "做对了"),
"Réussi autrement": ("Solved another way", "Op een andere manier gelukt", "Conseguido de outra forma", "用另一种方法做对了"),
"C'est le coup demandé.": ("That is the move asked for.", "Dat is de gevraagde zet.", "É a jogada pedida.", "这正是要找的一步。"),
"La technique était : %@.": ("The technique was: %@.", "De techniek was: %@.", "A técnica era: %@.", "用到的技巧是：%@。"),
"Ton coup est juste aussi. Technique utilisée : %@. L'explication montre le coup prévu.": (
    "Your move is right too. Technique used: %@. The explanation shows the expected move.",
    "Jouw zet klopt ook. Gebruikte techniek: %@. De uitleg toont de verwachte zet.",
    "A tua jogada também está certa. Técnica usada: %@. A explicação mostra a jogada prevista.",
    "你的这一步也对。所用技巧：%@。讲解展示的是原定的一步。"),
"Bon début, pas fini": ("Good start, not finished", "Goed begin, nog niet klaar", "Bom começo, mas não acabou", "开头不错，还没完成"),
"Il reste des candidats à retirer.": ("There are still candidates to remove.", "Er zijn nog kandidaten te verwijderen.", "Ainda há candidatos a apagar.", "还有候选数要删除。"),
"Juste, mais ce n'est pas le coup demandé": ("Right, but not the move asked for", "Juist, maar niet de gevraagde zet", "Certo, mas não é a jogada pedida", "正确，但不是要找的一步"),
"Cherche : %@.": ("Look for: %@.", "Zoek: %@.", "Procura: %@.", "请找：%@。"),
"Cherche un autre coup.": ("Look for another move.", "Zoek een andere zet.", "Procura outra jogada.", "请找另一步。"),
"Un chiffre posé ne va pas dans sa case.": ("A number you placed doesn't belong in its cell.", "Een ingevuld cijfer hoort niet in dat vakje.", "Um número colocado não pertence à sua casa.", "填入的数字中有一个不属于它的格子。"),
"Un candidat retiré est le bon chiffre de sa case.": ("A candidate you removed is the right number for its cell.", "Een verwijderde kandidaat is juist het goede cijfer van dat vakje.", "Um candidato apagado é o número certo da sua casa.", "删除的候选数中有一个正是该格的正确数字。"),
"L'explication": ("The explanation", "De uitleg", "A explicação", "讲解"),
"Tu as pris une aide : cet exercice ne compte pas.": ("You used help: this exercise doesn't count.", "Je hebt hulp gebruikt: deze oefening telt niet.", "Usaste uma ajuda: este exercício não conta.", "你使用了帮助，本题不计入。"),
"Exercice suivant": ("Next exercise", "Volgende oefening", "Exercício seguinte", "下一道练习"),
"Technique acquise": ("Technique learned", "Techniek geleerd", "Técnica aprendida", "已掌握技巧"),
"Le chapitre %@ est ouvert.": ("Chapter %@ is open.", "Hoofdstuk %@ is open.", "O capítulo %@ está aberto.", "第 %@ 章已开放。"),
"Le chapitre %@ est fini.": ("Chapter %@ is finished.", "Hoofdstuk %@ is klaar.", "O capítulo %@ está concluído.", "第 %@ 章已完成。"),
"Le chapitre %1$@ est fini. Le chapitre %2$@ est ouvert.": ("Chapter %1$@ is finished. Chapter %2$@ is open.", "Hoofdstuk %1$@ is klaar. Hoofdstuk %2$@ is open.", "O capítulo %1$@ está concluído. O capítulo %2$@ está aberto.", "第 %1$@ 章已完成，第 %2$@ 章已开放。"),
"Il reste des exercices dans ce chapitre.": ("There are still exercises in this chapter.", "Er zijn nog oefeningen in dit hoofdstuk.", "Ainda há exercícios neste capítulo.", "本章还有练习未完成。"),
"Finis cette grille avec les techniques de ce chapitre. L'aide est libre.": (
    "Finish this puzzle with the techniques of this chapter. Use help as you like.",
    "Maak deze puzzel af met de technieken van dit hoofdstuk. Hulp mag altijd.",
    "Termina esta grelha com as técnicas deste capítulo. A ajuda é livre.",
    "用本章的技巧完成这道题。可随意使用帮助。"),
"Finis cette grille avec les techniques vues jusqu'ici. Les candidats sont remplis en notes. L'aide est libre.": (
    "Finish this puzzle with the techniques seen so far. The candidates are filled in as notes. Use help as you like.",
    "Maak deze puzzel af met de technieken tot nu toe. De kandidaten staan al als notities. Hulp mag altijd.",
    "Termina esta grelha com as técnicas vistas até aqui. Os candidatos já estão nas notas. A ajuda é livre.",
    "用目前学过的技巧完成这道题。候选数已填入笔记。可随意使用帮助。"),
"Grille réussie": ("Puzzle solved", "Puzzel opgelost", "Grelha concluída", "题目已完成"),
"La grille est pleine, mais il y a une erreur": ("The grid is full, but there is a mistake", "Het rooster is vol, maar er zit een fout in", "A grelha está cheia, mas há um erro", "盘面已填满，但有错误"),
"L'aide peut te la montrer.": ("Help can show it to you.", "De hulp kan hem aanwijzen.", "A ajuda pode mostrar-to.", "帮助可以指出它。"),
"Voir l'explication": ("Show the explanation", "Uitleg bekijken", "Ver a explicação", "查看讲解"),
"Faire ce coup": ("Make this move", "Deze zet doen", "Fazer esta jogada", "执行这一步"),
"Pas d'exercice": ("No exercise", "Geen oefening", "Sem exercício", "没有练习"),
"Aucun exercice n'a pu être préparé. Reviens en arrière et réessaie.": ("No exercise could be prepared. Go back and try again.", "Er kon geen oefening worden klaargezet. Ga terug en probeer het opnieuw.", "Não foi possível preparar um exercício. Volta atrás e tenta de novo.", "无法准备练习。请返回后重试。"),
"Pas de grille": ("No puzzle", "Geen puzzel", "Sem grelha", "没有题目"),
"Aucune grille n'a pu être préparée. Reviens en arrière et réessaie.": ("No puzzle could be prepared. Go back and try again.", "Er kon geen puzzel worden klaargezet. Ga terug en probeer het opnieuw.", "Não foi possível preparar uma grelha. Volta atrás e tenta de novo.", "无法准备题目。请返回后重试。"),
"candidats %@": ("candidates %@", "kandidaten %@", "candidatos %@", "候选数 %@"),
"retirés %@": ("removed %@", "verwijderd %@", "apagados %@", "已删除 %@"),
"en couleur": ("coloured", "gekleurd", "em destaque", "已着色"),
"Efface de cet appareil les statistiques, la série, les objectifs, les scores, l'historique, les parties en cours, Mes grilles et la campagne. Les réglages et l'apparence sont gardés.": (
    "Erases statistics, streak, goals, scores, history, games in progress, My puzzles and the campaign from this device. Settings and appearance are kept.",
    "Wist statistieken, reeks, doelen, scores, geschiedenis, lopende partijen, Mijn puzzels en de campagne van dit apparaat. Instellingen en weergave blijven bewaard.",
    "Apaga deste dispositivo as estatísticas, a série, os objetivos, as pontuações, o histórico, os jogos em curso, Os meus puzzles e a campanha. As definições e a aparência são mantidas.",
    "从此设备清除统计、连胜、目标、分数、历史、进行中的游戏、“我的数独”和闯关进度。设置和外观会保留。"),
"Statistiques, série, objectifs, scores, historique, parties en cours, Mes grilles et campagne seront effacés. C'est définitif.": (
    "Statistics, streak, goals, scores, history, games in progress, My puzzles and the campaign will be erased. This can't be undone.",
    "Statistieken, reeks, doelen, scores, geschiedenis, lopende partijen, Mijn puzzels en de campagne worden gewist. Dit kan niet ongedaan worden gemaakt.",
    "As estatísticas, a série, os objetivos, as pontuações, o histórico, os jogos em curso, Os meus puzzles e a campanha serão apagados. É definitivo.",
    "统计、连胜、目标、分数、历史、进行中的游戏、“我的数独”和闯关进度都将被清除，且无法恢复。"),
})

# Textes du Coach (explications du moteur, fiches, noms de techniques) : d'abord translations_coach.py, puis
# coach/traductions.json {clé française: {langue: texte}}. Termes choisis : coach/glossaire.md.
from translations_coach import COACH

def unique(pairs):
    keys = [k for k, _ in pairs]
    assert len(keys) == len(set(keys)), "Clé en double dans traductions.json : " + next(k for k in keys if keys.count(k) > 1)
    return dict(pairs)

with open(os.path.join(os.path.dirname(os.path.abspath(__file__)), "coach", "traductions.json"), encoding="utf-8") as fh:
    for k, values in json.load(fh, object_pairs_hook=unique).items():
        assert k not in T and k not in P and k not in COACH, f"Clé déjà traduite ailleurs : {k}"
        assert set(values) == set(LANGS), f"4 langues attendues : {k}"
        COACH[k] = tuple(values[lang] for lang in LANGS)
T.update(COACH)

def formats(s):
    """Les valeurs insérées dans un texte : une traduction doit toutes les reprendre, sinon l'app affiche n'importe quoi."""
    return sorted(set(re.findall(r'%(?:\d+\$)?(?:0?\d*lld|@)', s)))

for k, values in COACH.items():
    assert len(values) == len(LANGS), f"4 langues attendues : {k}"
    for v in values:
        assert formats(v) == formats(k), f"Valeurs différentes : {k} → {v}"
        assert v.strip(), f"Traduction vide : {k}"

# Mots français absents des trois autres langues latines : une traduction qui en contient n'a pas été faite.
FRENCH = re.compile(r"\b(chiffres?|lignes?|colonnes|dans|une|des|les|est|sont|grille|cette|avec|pour|où|donc)\b", re.I)
# Clés du Coach qui s'écrivent comme en français dans au moins une langue.
SAME = {", ", "%1$@ (+%2$@).", "%1$@ ou %2$@", "%@ sashimi", "Double Exocet", "Intersections", "Jellyfish Franken",
        "Jellyfish Kraken", "Placements", "Techniques"}
for k, values in COACH.items():
    assert k in SAME or k not in values, f"Traduction restée en français : {k}"
    for lang, v in zip(LANGS, values):
        assert bool(re.search("[\u4e00-\u9fff]", v)) == (lang == "zh-Hans") or not re.search(r"[^\W\d_]{3}", k) \
            or k.startswith("Jellyfish "), f"Mauvaise langue ({lang}) : {k} → {v}"
        assert lang == "zh-Hans" or not FRENCH.search(v), f"Français dans la traduction ({lang}) : {v}"

# Largeur du plus long nom de technique par langue, mesurée avant les 124 techniques (un caractère chinois en vaut deux).
# zh-Hans : 22 au lieu de 19, pour « 扩展唯一矩形（类型 4） » ; cela reste bien moins large que les autres langues.
NAME_WIDTH = dict(zip(LANGS, (33, 36, 38, 22)))

def check_names(path):
    """Nom affiché de chaque technique (`Tactic.name`) : pas plus large que les noms que l'écran montre déjà."""
    body = open(path, encoding="utf-8").read().split("extension Tactic {")[1]
    names = re.findall(r'case \.\w+: L\("([^"]+)"(?:, "([^"]+)")?\)', body)
    assert len(names) > 80, "Noms des techniques introuvables dans CoachText.swift"
    for k, arg in names:
        for lang, v in zip(LANGS, T[k]):
            v = v.replace("%@", arg)
            width = sum(2 if c > "\u2e7f" else 1 for c in v)
            assert width <= NAME_WIDTH[lang], f"Nom trop long ({lang}, {width} > {NAME_WIDTH[lang]}) : {v}"

def unit(v):
    return {"stringUnit": {"state": "translated", "value": v}}

def scan(folder, pattern, call="L"):
    """Clés des appels L("…") de l'app, ou Say("…") du moteur du Coach."""
    keys = set()
    for f in glob.glob(os.path.join(folder, "**", pattern), recursive=True):
        for m in re.finditer(r'\b' + call + r'\("((?:[^"\\]|\\.)*)"', open(f, encoding="utf-8").read()):
            keys.add(m.group(1).replace('\\$', '$'))
    return keys

def to_java(fmt):
    """Formats Apple (%@, %lld, %1$@, %2$02lld) → formats Java (%s, %d, %1$s, %2$02d)."""
    fmt = re.sub(r'%(\d+\$)?(0?\d*)lld', lambda m: '%' + (m.group(1) or '') + m.group(2) + 'd', fmt)
    fmt = re.sub(r'%(\d+\$)?@', lambda m: '%' + (m.group(1) or '') + 's', fmt)
    return fmt

def check(keys, where):
    missing = sorted(k for k in keys if k not in T and k not in P)
    if missing:
        print(f"Clés sans traduction ({where}) :", *missing, sep="\n  ")
        sys.exit(1)

def main():
    root = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
    ios_app = os.path.join(root, "ios", "Sudokuno")
    android_src = os.path.join(root, "android", "app", "src", "main", "java")
    swift_keys = scan(ios_app, "*.swift") | scan(os.path.join(root, "ios", "Packages", "SudokuKit", "Sources"), "*.swift", "Say")
    kotlin_keys = scan(android_src, "*.kt") | scan(os.path.join(root, "android", "sudokukit", "src", "main"), "*.kt", "Say")
    check(swift_keys, "iOS")
    check(kotlin_keys, "Android")
    check_names(os.path.join(ios_app, "Features", "Explain", "CoachText.swift"))
    unused = sorted(set(COACH) - swift_keys - kotlin_keys)
    if unused:
        print(f"Textes du Coach que plus rien n'utilise, à retirer ({len(unused)}) :", *unused, sep="\n  ")

    # --- iOS : String Catalog ---
    strings = {}
    for key in sorted(swift_keys):
        loc = {}
        if key in FR_OVERRIDE:
            loc["fr"] = unit(FR_OVERRIDE[key])
        if key in P:
            for lang, (one, other) in P[key].items():
                forms = {"other": unit(other)}
                if one is not None:
                    forms["one"] = unit(one)
                loc[lang] = {"variations": {"plural": forms}}
        if key in T:
            for lang, value in zip(LANGS, T[key]):
                loc.setdefault(lang, unit(value))
        strings[key] = {"extractionState": "manual", "localizations": loc}
    catalog = {"sourceLanguage": "fr", "strings": strings, "version": "1.0"}
    out = os.path.join(ios_app, "Localizable.xcstrings")
    with open(out, "w", encoding="utf-8") as fh:
        json.dump(catalog, fh, ensure_ascii=False, indent=2, sort_keys=True)
    print(f"iOS : {len(strings)} chaînes → {os.path.relpath(out, root)}")

    # --- Android : assets/i18n.json (clé = texte français, format Java) ---
    langs = ["fr"] + LANGS
    table = {lang: {} for lang in langs}
    for key in sorted(kotlin_keys):
        jkey = to_java(key)
        for lang in langs:
            if key in P and lang in P[key]:
                one, other = P[key][lang]
                forms = {"other": to_java(other)}
                if one is not None:
                    forms["one"] = to_java(one)
                table[lang][jkey] = forms
            elif lang == "fr":
                if key in FR_OVERRIDE:
                    table[lang][jkey] = to_java(FR_OVERRIDE[key])
            elif key in T:
                table[lang][jkey] = to_java(T[key][LANGS.index(lang)])
    out = os.path.join(root, "android", "app", "src", "main", "assets", "i18n.json")
    os.makedirs(os.path.dirname(out), exist_ok=True)
    with open(out, "w", encoding="utf-8") as fh:
        json.dump(table, fh, ensure_ascii=False, indent=1, sort_keys=True)
    print(f"Android : {len(kotlin_keys)} chaînes → {os.path.relpath(out, root)}")

main()
