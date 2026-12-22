# Sudokuno : publier sur l'App Store

Tout ce qu'il faut pour soumettre l'app : textes de la fiche (FR et EN), captures, réponses aux questionnaires et étapes.

## Liens à renseigner

| Champ App Store Connect | Valeur |
|---|---|
| URL d'assistance (obligatoire) | https://sudokuno.app/ |
| URL de la politique de confidentialité (obligatoire) | https://sudokuno.app/privacy.html |
| URL marketing (facultatif) | https://sudokuno.app/ |
| Mentions légales (dans l'app, Réglages › À propos) | https://sudokuno.app/legal.html |

Le site est publié automatiquement depuis le dossier `site/` par GitHub Actions (`.github/workflows/pages.yml`).

## Informations générales

| Champ | Valeur |
|---|---|
| Nom App Store | « Sudokuno: Daily Sudoku » (en-US), « Sudokuno : Sudoku du jour » (fr-FR) ; « Sudokuno » seul était déjà pris. Nom sous l'icône : Sudokuno |
| App Store Connect | app 6834906138, langue principale Anglais (États-Unis) |
| Identifiant de lot (bundle ID) | `com.alexafer.sudokuno` |
| SKU | `sudokuno` |
| Catégorie principale | Jeux › Réflexion (Puzzle) |
| Catégorie secondaire | Jeux › Jeux de société (Board) |
| Prix | Gratuit |
| Copyright | 2026 Zerrino |
| Classification par âge | 4+ (répondre « Non » à toutes les questions) |
| Chiffrement (export) | Aucun chiffrement non exempté (déjà déclaré dans Info.plist) |

## Textes de la fiche

### Français

**Sous-titre** (30 car. max) : `Logique pure, sans pub`

**Texte promotionnel** (170 car. max) :
> Un nouveau Sudoku chaque jour, le même pour tout le monde. Entretiens ta série, défie tes amis par code et crée tes propres grilles. Gratuit, sans pub.

**Description** :
> Sudokuno, c'est le Sudoku comme il devrait être : beau, intelligent et entièrement gratuit. Pas de publicité, pas d'abonnement, pas de compte.
>
> LE SUDOKU DU JOUR
> Chaque jour, une nouvelle grille, la même pour tous les joueurs. Réussis-la pour entretenir ta série, gagne des gels qui la protègent si tu oublies un jour, et grimpe dans le classement Game Center du jour.
>
> 6 NIVEAUX ACCESSIBLES DÈS LE DÉPART
> Choisis ta difficulté depuis l'accueil. De Facile à Diabolique, les grilles sont générées dans l'app et classées selon les techniques qu'elles demandent. En Légende, joue une sélection de grilles célèbres pour leur difficulté. Suis tes objectifs de progression dans les statistiques.
>
> UN SCORE QUI RÉCOMPENSE LA LOGIQUE
> Chaque chiffre rapporte des points selon la technique qu'il demandait et le temps mis à le trouver. Grimpe dans les classements Game Center, revois chaque partie coup par coup avec un replay commenté et une explication pas à pas de la résolution.
>
> DES INDICES QUI T'APPRENNENT
> 3 indices par grille, sauf en Légende. Au lieu de donner la réponse tout de suite, un indice te montre d'abord la zone et la technique à utiliser, puis la case, et seulement ensuite le chiffre. Tu peux aussi les désactiver.
>
> DÉFIE TES AMIS
> Partage une grille avec ton temps. Tes amis touchent le lien, ou collent le message dans Grille partagée, pour jouer la même grille et tenter de te battre.
>
> BAC À SABLE
> Compose ta propre grille ou colle-en une : Sudokuno vérifie en direct qu'elle a une solution unique, calcule sa difficulté et te donne un code à partager.
>
> À TON GOÛT
> Six thèmes de couleurs, trois styles de grille, trois polices et une couleur par chiffre si tu veux. Remplace les chiffres par des formes, des fruits, des animaux, des chats ou tes propres images, qui restent sur ton appareil. Tout est gratuit.
>
> ET AUSSI
> • Mode notes, surlignage des conflits et des chiffres identiques, mode Grand écran
> • Plusieurs parties en cours à la fois et historique de tes grilles
> • Mode sombre, iPhone et iPad, clavier physique
> • Classements et succès Game Center
> • Statistiques détaillées par niveau
> • Disponible en français, anglais, néerlandais, portugais et chinois
>
> Sudokuno ne collecte aucune donnée. Les dons facultatifs, dans les réglages, aident à financer son développement et ne débloquent rien.

**Mots-clés** (100 car. max, sans espaces) :
`grille,logique,casse-tête,chiffres,cerveau,défi,quotidien,série,réflexion,puzzle,jeu,classique` (les mots du nom, comme « sudoku », comptent déjà)

### English

**Subtitle**: `Logic puzzles, no ads`

**Promotional text**:
> A new Sudoku every day, the same for everyone. Keep your streak alive, challenge friends with a code and create your own puzzles. Free, no ads.

**Description**:
> Sudokuno is Sudoku the way it should be: beautiful, smart and completely free. No ads, no subscription, no account.
>
> DAILY SUDOKU
> A new puzzle every day, the same for every player. Solve it to keep your streak going, earn freezes that protect it if you miss a day, and climb the daily Game Center leaderboard.
>
> 6 LEVELS AVAILABLE FROM THE START
> Pick your difficulty on the Home screen. From Easy to Diabolical, puzzles are generated in the app and graded by the techniques they require. Legend features a selection of famously difficult puzzles. Track your progression goals in Statistics.
>
> A SCORE THAT REWARDS LOGIC
> Every number earns points based on the technique it required and how fast you found it. Climb the Game Center leaderboards, review every game move by move with a commented replay and a step-by-step explanation of the solve.
>
> HINTS THAT TEACH
> 3 hints per puzzle, except in Legend. Instead of giving the answer away, a hint first shows you the area and the technique to use, then the cell, and only then the number. You can also turn them off.
>
> CHALLENGE YOUR FRIENDS
> Send a puzzle and your time to a friend. They tap the link, or paste the message in Shared puzzle, to play the same grid and try to beat your time.
>
> SANDBOX
> Build your own grid or paste one in: Sudokuno checks live that it has a unique solution, grades its difficulty and gives you a code to share.
>
> MAKE IT YOURS
> Six colour themes, three grid styles, three fonts and, if you like, a colour for each number. Replace the numbers with shapes, fruit, animals, cats or your own images, which stay on your device. Everything is free.
>
> AND MORE
> • Notes mode, conflict and same-number highlighting, Big screen mode
> • Several games in progress at once, plus your puzzle history
> • Dark mode, iPhone and iPad, hardware keyboard
> • Game Center leaderboards and achievements
> • Detailed statistics per level
> • Available in English, French, Dutch, Portuguese and Chinese
>
> Sudokuno collects no data. Optional tips, in Settings, help fund development and unlock nothing.

**Keywords**:
`puzzle,logic,brain,numbers,classic,streak,challenge,offline,game,board,grid,math,mind,number place`

> Les autres langues (néerlandais, portugais, chinois) peuvent être ajoutées plus tard dans App Store Connect. Sans fiche dans une langue, l'App Store affiche la fiche anglaise.

### Nouveautés de la version 1.1.0 (« What's New », 4000 car. max)

**fr-FR** :
> À TON GOÛT
> • Nouvel écran Apparence : six thèmes de couleurs, trois styles de grille et trois polices de chiffres
> • Joue avec des formes, des fruits, des animaux ou des chats à la place des chiffres, ou avec tes propres images (photos, PNG, JPEG, HEIC ou SVG). Elles restent sur ton appareil
> • Donne une couleur à chaque chiffre, avec une palette pensée pour le daltonisme
>
> PARTAGE
> • Les grilles partagées passent par un lien web qui s'ouvre dans Sudokuno
> • Boutons de partage et Modifier dans Mes grilles et l'Historique
>
> JEU
> • Les indices savent repérer une note fausse
> • Un indice qui montre seulement une erreur déjà en rouge n'est plus décompté
> • Une case compte pour une seule erreur tant que le bon chiffre n'y est pas
> • Calcul du score revu, appliqué aussi à tes parties terminées
>
> ET AUSSI
> • Accueil sur deux colonnes sur iPad
> • Explications plus claires et meilleure prise en charge de VoiceOver

**en-US** :
> MAKE IT YOURS
> • New Appearance screen: six colour themes, three grid styles and three number fonts
> • Play with shapes, fruit, animals or cats instead of numbers, or with your own images (photos, PNG, JPEG, HEIC or SVG). They stay on your device
> • Give each number its own colour, including a palette designed for colour blindness
>
> SHARING
> • Shared puzzles now use a web link that opens in Sudokuno
> • Share and Edit buttons in My puzzles and History
>
> GAMEPLAY
> • Hints can spot a wrong note
> • A hint that only points to a mistake already shown in red no longer uses up a hint
> • A cell counts as one mistake until you enter the right number
> • Revised score calculation, also applied to your finished games
>
> AND ALSO
> • Two-column Home screen on iPad
> • Clearer explanations and better VoiceOver support

## Captures d'écran

Générées automatiquement dans `docs/AppStore/screenshots/` :

| Dossier | Appareil exigé | Taille |
|---|---|---|
| `fr/iphone-6.9`, `en/iphone-6.9` | iPhone 6,9" | 1320 × 2868 |
| `fr/ipad-13`, `en/ipad-13` | iPad 13" | 2064 × 2752 |

Ordre conseillé : 01 accueil, 02 partie avec indice, 04 victoire, 05 créateur, 03 série, 06 mode sombre.

Pour les régénérer (par exemple après un changement d'interface) :
```
TEST_RUNNER_SCREENSHOT_LANG=fr xcodebuild test -project Sudokuno.xcodeproj -scheme Sudokuno \
  -destination 'platform=iOS Simulator,name=iPhone 17 Pro Max' -resultBundlePath /tmp/shots.xcresult \
  -only-testing:SudokunoUITests/ScreenshotTests
python3 Tools/export_screenshots.py /tmp/shots.xcresult docs/AppStore/screenshots/fr/iphone-6.9
```

## Confidentialité de l'app (questionnaire App Store Connect)

- « Collectez-vous des données depuis cette app ? » → **Non, nous ne collectons pas de données.**
  L'app n'a ni serveur ni outil d'analyse. Game Center et les achats intégrés sont gérés par Apple.
- Le manifeste `PrivacyInfo.xcprivacy` est déjà dans l'app.

## Notes pour l'examen (App Review)

À copier dans « Informations pour la vérification de l'app » (règle 2.3.1(a) : chaque fonction décrite précisément),
4000 caractères au maximum. Libellés relevés dans le code et `Localizable.xcstrings` le 21/12/2026.

À confirmer à l'archivage, avant de copier :
- remplacer `[BUILD]` par le numéro du build envoyé (`project.yml` : `MARKETING_VERSION` 1.1.0, `CURRENT_PROJECT_VERSION` 1) ;
- relire les notes contre l'app archivée si une fonction, un libellé ou un geste a changé depuis cette date ;
- la vidéo jointe à la 1.0.16 ne montre pas la 1.1.0. Si une vidéo est jointe, la réenregistrer sur une installation neuve
  (`SudokunoUITests/ReviewTourTests`, `xcrun simctl io … recordVideo`) et ajouter « A demo video is attached. » aux notes.

> Version 1.1.0, build [BUILD]. Free Sudoku game. No account, backend, remote configuration, analytics or ads. Every feature below is available from first launch; none depends on region, install date or a server setting.
>
> NEW SINCE 1.0.16
> - Settings > Appearance > "Colours, grid and symbols", incl. My symbols
> - Shared messages use https://sudokuno.app/p/?c=<code> links
> - Visible share and Edit buttons in My puzzles and History
> - Hints also detect a wrong note; a hint on a mistake already shown in red does not use up a hint
> - A cell counts one mistake until its right number is entered
> - Score calculation revised; finished games are rescored on device
> - Two-column Home on iPad; Licences screen
> - "Reset statistics" is now "Erase statistics, streak and games"
>
> HOME
> 1. Streak card: calendar; tap a past day to replay its puzzle. One freeze per 7 streak days (max 2).
> 2. Daily Sudoku: same puzzle for all, changes at 00:00 UTC.
> 3. Levels: Easy, Medium, Hard, Expert, Diabolical start a new puzzle; Legend lists 8 famous ones. Mistakes allowed: 5/3/1/1 (Easy to Expert). Diabolical, Legend and Hard mode flag no mistake until "Check my grid" on a full grid.
> 4. Sandbox: enter a grid or tap the system Paste button (81 digits or a code). Checks for a unique solution, grades, can suggest or complete numbers; share, copy, play.
> 5. Shared puzzle: paste a message or type a code, e.g. SKN1-D-0000-0000-0000-2J. Web links (Universal Links) and sudokuno://p/<code> open the same puzzle, with the sender's time to beat if included. Puzzles are rebuilt on device from the code.
> 6. My puzzles: Created / Received. Tap to play; share button; Edit to delete.
> 7. History: games in progress (tap to resume, Edit to delete) and completed. Buttons: Replay (or Review if given up), share. Tap a finished game for "Review the game": move-by-move replay, "Compare with the real notes", "Next mistake", "Open in the sandbox". Tap a given-up game to resume it. Puzzles already played are practice and do not count.
> 8. Statistics per level, with goals.
> 9. Trophy: 10 Game Center leaderboards; 21 achievements.
> In lists, swipe left and long press repeat actions available by tap. Pull down refreshes a leaderboard. iPad supports several windows.
>
> IN A GAME
> Erase, Notes, Hint (3 per puzzle, none in Legend: area, cell, number). "..." menu: copy code, Share this puzzle, Give up this game. At the end: score, Share my time, "See the explained solution". After a failed puzzle: "Continue without counting", "Try this puzzle again", "Show my mistakes".
>
> SETTINGS (gear)
> - Light or dark mode
> - Colours, grid and symbols: 6 colour themes, 3 grid styles, 3 number fonts, symbols instead of numbers (Shapes, Fruit, Animals, Cats, My symbols), Small number in the corner, Notes as symbols, Number colours (3 palettes or custom). All free, display only.
> - My symbols: up to 10 sets of 9 images from the system photo picker or Files (PNG, JPEG, HEIC, SVG), then Crop (slider and arrows, or pinch and drag). Images stay on the device, are never sent, and are erased with "Delete this set".
> - Language (Device language, English, French, Dutch, Portuguese, Chinese), Hints, Hard mode, Assists, Big screen, timer, live score, Haptics, Streak reminder (local notification), Game Center
> - Hardware keyboard, in a game: 1-9 (top row), N (Notes), H (Hint)
> - Support Sudokuno: 3 consumable tips (Small coffee, Large coffee, Coffee & croissant). They unlock nothing. No other purchase.
> - About: Help & contact, Privacy policy, Legal notice, Licences
> - Erase statistics, streak and games
>
> WEB VIEW
> One local WKWebView, used only to draw an SVG the player imports. It sits behind the app's screen, is never visible, and is removed after drawing. JavaScript is off; http, https, file, ftp, ws and blob requests are blocked. SVGs with scripts or external links are refused.
>
> NETWORK
> Game Center and StoreKit. About and Licences links open in the browser. iOS checks sudokuno.app for Universal Links.

### Soumission de la 1.1.0
Build 1, soumis le 22/12/2026 : publication manuelle, notes ci-dessus et vidéo de démonstration (`ReviewTourTests`, 3 min 45).

### Historique des refus (règle 5.6, « features that appear to have been intentionally hidden »)
Apple n'a jamais désigné de fonction précise.
- Build 1 (16/11/2026) : niveaux verrouillés par la progression.
- Build 2 (23/11/2026) : réglage « Débloquer tous les niveaux » ajouté. Refusé.
- Build 3 (refusé le 01/12/2026) : six niveaux ouverts dès le départ, notes réécrites. Refusé.
- Build 4 : retrait du « montant libre » (achat de 1 à 10 dons en une fois, absent des notes), flèches du clavier physique
  en `UIKeyCommand` au lieu de boutons invisibles de taille nulle, section Réglages › Clavier physique, plus aucun texte sur
  des niveaux « débloqués », site d'assistance aligné sur l'app, notes exhaustives et vidéo.
  Envoyé sur App Store Connect le 02/12/2026 mais jamais soumis : la vidéo de vérification a montré que le menu « … »
  d'une partie faisait apparaître le clavier à l'écran (iOS 26 en affiche un pour le premier répondeur des commandes clavier).
- Build 5 : build 4 + clavier vide pour `KeyCommandView` (`inputView`). Envoyé mais jamais soumis : remplacé par le
  build 6, plus simple.
- Build 6 : plus de flèches ni de ⌫ (aucune vue premier répondeur, aucun bouton invisible) ; seuls 1-9, N et H, raccourcis
  des boutons visibles, vérifiés par `test4_IPadPaysage` et listés dans Réglages › Clavier physique. Correction : le chrono
  redessinait tout l'écran de jeu chaque seconde et un tap sur un élément du menu « … » ouvert se perdait une fois sur deux
  (`GameClock`, test `test16_MenuDePartie`). Soumis le 02/12/2026 avec la vidéo en pièce jointe, publication manuelle,
  et une réponse à l'équipe de vérification demandant de nommer l'écran en cause. Recours (App Review Board) gardé en réserve.
  Réponse à Apple et recours (App Review Board) : brouillons dans `build/review-build-4/` (hors dépôt).
- Version 1.0.16 (build 6) : acceptée, en vente depuis le 18/12/2026.

## Points d'attention avant de publier

1. **Nom affiché comme vendeur** : avec un compte développeur individuel, l'App Store affiche ton nom légal (prénom et nom) comme vendeur.
2. **Union européenne (DSA)** : App Store Connect te demande si tu es un « commerçant » (trader). Comme l'app propose des dons payants, Apple considère généralement qu'il s'agit d'une activité de commerçant. Dans ce cas, ton adresse, ton téléphone et ton e-mail sont affichés sur la fiche dans l'UE. Si tu ne veux pas les publier, il faut retirer les dons ou ne pas distribuer dans l'UE.
3. **Chine continentale** : un jeu ne peut pas y être distribué sans licence de jeu (numéro ISBN chinois). Dans « Tarifs et disponibilité », **décoche la Chine continentale**. La traduction chinoise reste utile pour Taïwan, Hong Kong, Singapour, etc.
4. **Identifiant de lot** : `com.alexafer.sudokuno` (et les identifiants des dons qui en dépendent) ne pourra plus changer après le premier envoi. Si tu préfères `com.zerrino.sudokuno`, il faut le changer **avant** (dans `project.yml`, `TipJar.swift`, `Tips.storekit` et les docs).
5. **Xcode** : Apple impose régulièrement un SDK minimum pour les nouveaux envois. Xcode 26.6 convient à la date du 11/11/2026. Vérifie l'exigence en vigueur au moment de l'envoi.

## Étapes de soumission

1. **Compte développeur** : s'inscrire à l'Apple Developer Program (99 $/an) sur developer.apple.com, en tant que particulier.
2. **Xcode** : ouvrir `Sudokuno.xcodeproj`, cible Sudokuno › *Signing & Capabilities*, choisir ton équipe (*Team*). Xcode crée l'identifiant de l'app et active Game Center et les achats intégrés.
3. **Accords** : App Store Connect › *Accords, taxes et banques*, signer le *Paid Apps Agreement* (nécessaire pour les dons) et remplir banque et fiscalité.
4. **Créer l'app** : App Store Connect › *Apps* › **+** › *Nouvelle app* : plateforme iOS, nom « Sudokuno », langue principale Français, bundle ID `com.alexafer.sudokuno`, SKU `sudokuno`.
5. **Game Center** : créer les classements et succès de `docs/GAME_CENTER.md`.
6. **Dons** : créer les 3 achats intégrés de `docs/IN_APP_PURCHASES.md`.
7. **Fiche** : renseigner les textes ci-dessus (FR, puis ajouter l'anglais), les URL, les captures, la catégorie, la classification par âge, la confidentialité, le prix (gratuit) et la disponibilité (sans la Chine continentale).
8. **Envoyer la version** : `Tools/Release/build_ipa.sh` construit l'IPA signée (clé API App Store Connect), puis envoi par le MCP App Store Connect (`build_uploads_upload`) ou Transporter.
9. **TestFlight** (conseillé) : la version apparaît dans App Store Connect après 10 à 30 minutes de traitement. L'installer sur ton iPhone via TestFlight et faire un vrai tour : grille du jour, Game Center, don en mode test (Sandbox).
10. **Soumettre** : dans la page de la version 1.0, choisir la version envoyée, cocher les 3 achats intégrés et Game Center, remplir les notes pour l'examen, puis *Ajouter pour vérification* › *Soumettre*. L'examen prend en général 24 à 48 h.
11. **Publication** : une fois l'app acceptée, elle est publiée automatiquement, ou manuellement si tu as choisi cette option.

Pour une mise à jour : augmenter `MARKETING_VERSION` (ex. 1.1) et `CURRENT_PROJECT_VERSION` dans `project.yml`, lancer `xcodegen generate`, puis refaire les étapes 8 à 10.
