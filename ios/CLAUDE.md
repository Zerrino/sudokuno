# Sudokuno

App iOS/iPadOS de Sudoku (SwiftUI, iOS 26+), gratuite, sans pub ni tracking. Plan : `docs/PLAN.md`.

- `Packages/SudokuKit` : moteur pur Swift (copie Kotlin dans `../android/sudokukit`, à garder identique) (solveur, générateur, évaluation, indices, codes, série). Tests : `cd Packages/SudokuKit && swift test`.
- `Sudokuno/` : l'app. Le projet Xcode est généré par XcodeGen depuis `project.yml` : après ajout/suppression de fichiers, lancer `xcodegen generate`.
- Build simulateur : `xcodebuild -project Sudokuno.xcodeproj -scheme Sudokuno -destination 'platform=iOS Simulator,name=iPhone 17 Pro' -derivedDataPath build CODE_SIGNING_ALLOWED=NO build`
- Ouvrir une grille au lancement (Debug) : `xcrun simctl launch <udid> com.alexafer.sudokuno -debugOpenURL "sudokuno://p/<code>"`

## Règles
- Le générateur est FIGÉ : les codes partagés et la grille du jour en dépendent. Ne jamais modifier le comportement de `SeededRandom`, `Solver.randomSolution`, `Generator`, `LogicalSolver` (ordre des techniques) ni `DailySchedule` sans créer une nouvelle version. `Golden.swift` doit toujours passer.
- Versions : v1 = Diabolique d'origine (codes `SKN1-X-…`, `PuzzleCode.diaboliqueV1`, `Generator.generate(version: 1)`). v2 = Diabolique avec chaînes obligatoires (au moins 3 coups de chaîne dont une vraie chaîne, codes `SKN1-Z-…`). Facile → Expert et la grille du jour sont identiques dans les deux versions : jusqu'à Expert, le classement se fait sans les chaînes.
- Les chaînes (`LogicalSolver.chain()`, AIC la plus courte, 12 nœuds max) sont essayées en dernier ; une nouvelle technique se place toujours après les existantes.
- Légende : grilles célèbres de `Legends` (jamais générées), jouées et partagées avec leur code `SKN1-C-…`. Classement au score seulement (`sudokuno.score.L`). Identifiants Game Center / Play Jeux : `Level.servicesLetter` (Diabolique reste « X »).
- Jamais de `SystemRandomNumberGenerator`, `shuffle()`, `Hasher` ni d'itération de `Set` dans la génération.
- La grille du jour et la série utilisent les jours UTC (`DayStamp`).
- Interface en français ; grille opaque, Liquid Glass seulement pour les contrôles.

## Traductions
- Tout texte affiché passe par `L("texte français")` (ou `L("format %@", arg)`), voir `Sudokuno/Model/Localization.swift`.
- Les traductions (communes iOS et Android) sont dans `../tools/translations.py` ; depuis la racine du dépôt, `python3 tools/translations.py` régénère `ios/Sudokuno/Localizable.xcstrings` et `android/app/src/main/assets/i18n.json`. Le script échoue s'il manque une traduction.

## Codes de grille
- `SKN1-F/M/D/E/Z-…` : graine du générateur (`X` = ancien Diabolique v1, toujours lu) ; `SKN1-J-AAAAMMJJ` : grille du jour ; `SKN1-C-…` : grille créée ou Légende, le code contient la grille.

## Moteur du Coach (explications)
- Deux moteurs. `LogicalSolver` / `Technique` : FIGÉS, ils classent les grilles et comptent le score. `SudokuKit/Coach`
  (`CoachSolver`, `Tactic`) : libre d'évoluer, sert à l'écran « Explication pas à pas ». Il ne doit jamais être appelé par
  `Generator`, `Grader`, `PuzzleAnalysis` ni `Scoring`.
- Une explication est une suite de temps (`Beat` : regarde, pourquoi, donc), chacun avec ses phrases (`Say`) et son surlignage
  (`Paint`). Les phrases sont écrites en français dans le moteur et servent de clés de traduction
  (`tools/translations_coach.py`) ; l'app les traduit et met en forme les cases (`CoachText`).
- Les chaînes viennent d'un seul graphe (`InferenceGraph`) : chaque lien est une implication prouvée par une seule règle.
  Le nom de la technique se lit dans les liens (`CoachBoard.name`). Ordre de recherche : `CoachBoard.stages`.
- Techniques d'unicité : réglage `SettingKey.uniqueness`, et seulement sur une grille à solution unique vérifiée.
- `tools/coach-corpus.txt` : empreintes communes à iOS et Android (coups ET textes). Après un changement voulu, voir l'en-tête de
  `CoachTests.swift` pour les réenregistrer, puis porter le changement en Kotlin et relancer `:sudokukit:test --rerun`.
- `Tactic.rawValue` : identifiant stable, ne jamais le renommer.

## Explication pas à pas et classements
- Ci-dessous, `Explainer`, `LogicStep` et `StepText.tip` décrivent l'ancien moteur, gardé pour le score ; l'écran utilise le Coach.
- `Explainer.explain` (moteur) déroule toute la résolution ; `LogicStep.digits / units / chain` ne servent qu'à l'expliquer et ne doivent
  jamais influencer les coups trouvés. Les phrases sont dans `Features/Explain/StepText.swift` (copie exacte : `ui/ExplainScreen.kt` côté Android).
- Toutes les grilles (jeu, créateur, explication) passent par `BoardFrame`.
- Classements : seules les grilles parfaites sont envoyées (sans indice, sans erreur, jamais terminée ni abandonnée avant), voir `AppModel.complete`.
  `LevelStats.bestRankedSeconds` et `DailyResult.ranked` servent au renvoi à la connexion.
- Recherche : `docs/research/sudoku-experts-et-explication.md` (techniques à ajouter, pistes pour un générateur v3).
- Grilles Légende : quand `LogicalSolver.nextStep` est à court, `Explainer` utilise des preuves par l'absurde (`ForcingChains.swift`,
  techniques `forcingChain` / `forcingNet`). Elles ne servent QU'À l'explication : jamais dans `nextStep`, `Grader` ni le générateur.
  Les 8 Légendes s'expliquent sans aucune case révélée (tests des deux côtés, preuves rejouées par un vérificateur indépendant).
  Le calcul prend quelques secondes : `Explainer.explain(onStep:)` livre les étapes au fur et à mesure.
- Replay : `GameSession` tient un journal des coups (`Move.packed`, `Model/Playback.swift`), enregistré dans `SavedGame.moves`
  et `HistoryEntry.playback` ; écran `Features/Playback/PlaybackView.swift`. Une partie reprise d'une sauvegarde sans journal n'a pas de replay.
- Dans une `List`, ne jamais mettre un bouton à l'intérieur du bouton d'une ligne : le placer à côté (voir `HistoryView.reviewButton`).
- Coach : `StepText.tip` (« Comment le repérer ») et l'hypothèse déroulée sur la grille (`ForcingProof.state(after:)`, grille fixée
  en haut de l'écran). Sources et pistes restantes (SK-loop, chaînes groupées, Exocet) : `docs/research/sudoku-coach-et-grilles-extremes.md`.
- Motifs d'experts (`ExpertPatterns.swift` / `.kt`) : SK-loop et chaînes groupées, essayés par `Explainer` avant les preuves par l'absurde.
  Explication seulement, comme elles. La SK-loop d'Easter Monster (13 éliminations) sert de test de référence.

## Règles de jeu, score, historique
- Erreurs : `Level.mistakeLimit` (5 en Facile, 3 en Moyen, 1 en Difficile et Expert) ; une erreur de plus et la grille est ratée
  (`GameSession.isFailed`, `AppModel.fail`, `HistoryEntry.failed`). Une grille ratée n'est jamais une victoire : utiliser `HistoryEntry.isWin`.
- Mode validation (`GameSession.strict`) : toujours à partir de Diabolique, partout avec le réglage « Mode difficile ». RIEN ne doit trahir
  une erreur avant `validate()` : pas de compteur, pas de rouge, notes effacées et touches grisées comme si le chiffre était juste.
- Entraînement (`GameSession.practice`, `HistoryEntry.practice`) : toute grille déjà dans l'historique (réussie, ratée ou
  abandonnée) se rejoue en entraînement, et une grille ratée peut être continuée (« Continuer sans compter »,
  `continueAfterFailure` : plus de limite d'erreurs, mode validation levé, la grille reste ratée dans l'historique).
  Un entraînement ne compte nulle part (`AppModel.completePractice`) : ni stats, déblocage, série, succès, total ni classements.
  But : empêcher d'apprendre une grille par cœur à force d'essais. `HistoryEntry.isWin` exclut l'entraînement.
- Indices : `GameSession.hintsEnabled` suit le réglage tant qu'aucun indice n'a servi dans la partie (`syncHints`). Plus de bouton Annuler.
- Erreurs (depuis Scoring.version 4, 1.1.0) : une case ne compte qu'UNE erreur tant qu'elle n'a pas reçu son chiffre juste
  (`MistakeCounter`, même règle dans `GameSession` : compteur, limite, historique ; et dans `ScoreTracker` : score). Effacer
  ne remet pas à zéro ; après le bon chiffre, un faux posé par-dessus est une nouvelle erreur. Mode validation : rien avant
  `validate()`, puis une erreur par case fausse (ces cases restent comptées si on continue). `ScoreTracker.score(mistakes:)`
  retient au plus ses propres erreurs comptées (`min`) : l'historique d'avant la v4 est recalculé avec la règle. Le journal
  garde tous les coups. `SavedGame.mistakeCells` facultatif (absent : reconstitué depuis le journal).
- Indice gratuit : un indice qui ne fait que signaler un chiffre faux déjà en rouge (« Afficher les erreurs », hors mode
  validation) ne compte pas (`GameSession.hintIsFree`) : ni indice consommé, ni score, classements, défi, historique, ni
  blocage du réglage Indices. En mode validation il reste compté ; indice « note fausse » toujours compté.
- Effacer la case visée par l'indice ouvert ferme l'indice (`erase`, comme `place`).
- Interface (audit 04) : une erreur garde toujours son fond rouge pâle et un cadre rouge (`CellFill.resolve`, `GridGlyph`),
  la sélection devient un contour. Couleurs à sens commun à tous les thèmes : `SemanticColors` (testées par
  `testThemeContrast`). Toute animation passe par `Motion` ou lit `accessibilityReduceMotion`. Dans l'app, pas d'émoji :
  SF Symbols et `ShareContent.hintsPlain` ; les émojis restent seulement dans les messages partagés (`hintsText`). Textes
  VoiceOver de cases et blocs : `StepText.spoken { … }`. Chaque action d'une liste a un bouton visible (`ShareGridButton`,
  `EditToggle`) ; glissé et appui long ne sont que des raccourcis (règle 5.6).
- Score v4 : `Scoring` / `ScoreTracker` (moteur, identique des deux côtés, valeurs dans `CrossPlatformTest.scoresMatchSwift`
  et `scoreOrderMatchesSwift`). Le moteur garde ce que le joueur sait (ses chiffres justes et tout ce qu'il a fallu déduire
  pour les trouver). Chaque chiffre juste est jugé quand il est posé : on rejoue `nextStep` depuis cet état, chiffres
  d'autres cases compris (faits de tête), jusqu'à connaître la case. Chaque goulot franchi (les coups sans chiffre posé qui
  mènent au chiffre suivant) rapporte une seule fois les points de sa technique la plus difficile (`Scoring.points`) ; un
  chiffre déjà connu vaut un singleton. Tout ordre d'écriture de chiffres déductibles rapporte donc les mêmes points de
  technique que l'ordre de l'explication (remplir d'abord les cases dures ne rapporte ni plus ni moins), × 0,5 à 1,5 selon
  le temps depuis le chiffre juste précédent. Un chiffre que la logique ne permet pas d'atteindre, ou trouvé après un essai
  faux dans la case, est un coup de chance (2 points). −25 par erreur comptée. En Légende, la recherche va jusqu'aux preuves par
  l'absurde (score seulement : jamais dans `nextStep`, `Grader` ni le générateur). Changer le calcul = incrémenter
  `Scoring.version` (l'historique est recalculé au lancement).
  Conséquence assumée de la v3 : dans une grille F à Z, tout chiffre juste est déductible, donc « coup de chance » ne reste
  que pour un chiffre posé après un essai faux ou quand le moteur est bloqué. Une limite du nombre de chiffres « de tête »
  a été mesurée puis écartée : elle risquait de requalifier en chance des coups honnêtes joués dans un autre ordre.
- Liens de partage : `ShareContent.url` produit `https://sudokuno.app/p/?c=<code>&t=<s>&h=<n>` (`t`/`h` seulement avec un
  défi ; page statique `site/p/`, bouton « Ouvrir dans Sudokuno » vers `sudokuno://p/<code>?t&h`, sans redirection automatique).
  Universal Links : entitlement `applinks:sudokuno.app` (`project.yml` + `Sudokuno.entitlements`, capability Associated
  Domains activée sur l'App ID le 21/12/2026), fichier `site/.well-known/apple-app-site-association` (chemins `/p`, `/p/*`) ;
  ils arrivent par `.onOpenURL` → `open`. `ShareContent.parse(url:)` lit `sudokuno://p/<code>`, `https://(www.)sudokuno.app/p/?c=…`
  (ou `/p?c=…`) et l'ancienne page `https://zerrino.github.io/sudokuno/p/?c=…` (messages de la 1.0.16, à garder) ; hôte sans
  casse, tout autre hôte/chemin → `LinkProblem` (jamais muet).
- Site sudokuno.app : `site/` servi par CloudFront (compte AWS perso, us-east-1, stacks `sudokuno-dns` et `sudokuno-site`,
  `infra/*.yaml`). Mise en ligne : `sh infra/deploy-site.sh files`. Le site doit être en ligne avant toute version de l'app
  qui envoie ces liens. Garder aussi l'ancienne page GitHub Pages en ligne.
- Langue par défaut : anglais (région de développement `en`, valeurs initiales de `L10n` en `en`). Un texte absent de la
  langue choisie est cherché dans `en.lproj` (règle de pluriel anglaise), puis la clé française. En français, jamais de
  repli anglais (la clé est le texte). Clés et `sourceLanguage` du xcstrings restent en français. Tests :
  `LocalizationDefaultTests`.
- Un lien vers une grille en cours la reprend telle quelle (`AppModel.resume(_:challenge:)`) : le défi reçu remplace celui de
  la sauvegarde, rien d'autre ne change. Défi hors grille partagée (grille du jour…) : `SavedGame.challenge` /
  `GameSession.challenge`, affiché et comparé à la fin, sans effet sur série, stats ni classements.
- Partie ouverte par un lien : « commencée » au premier chiffre posé (`SavedGame.startPending`, `AppModel.countStart`).
  Un entraînement ne compte jamais comme commencé.
- Sauvegarde : écriture dans `sudokuno-state.json.new` puis rotation (l'état précédent devient `sudokuno-state.backup.json`).
  Fichier illisible : copie de secours reprise, sinon fichier renommé `sudokuno-state.damaged-<date>.json` (jamais supprimé),
  et `AppModel.storageNotice` prévient une fois. Tout champ ajouté à l'état doit rester facultatif (une 1.0.16 doit encore
  lire le fichier).
- Indices : aucun au niveau Légende (`GameSession.hintsAvailable`, même en entraînement ou après « Continuer sans compter »),
  dit dans Réglages et dans la liste des Légendes. En mode validation hors Légende (Diabolique, réglage « Mode difficile »),
  l'indice peut signaler une erreur : exception assumée (décision du 18/12/2026) à la règle « rien ne trahit une erreur
  avant `validate()` ».
- Phrase du singleton nu : « Tous les autres chiffres sont déjà… » seulement si les chiffres posés suffisent
  (`StepText.onlyPlacedDigitsExclude`), sinon la phrase « éliminés par les étapes précédentes ».
- Score calculé en arrière-plan après la victoire (`AppModel.scoreWin`), enregistré dans `HistoryEntry.score`, puis envoyé aux
  classements notés dans `HistoryEntry.boards`. Tous les classements sont au score (version 1.0.14, identifiants neufs : les
  anciens au temps ne servent plus). Total = meilleur score de chaque grille réussie (`PersistedState.scoredCodes`).
- Score en direct (`GameSession.liveScore`, réglage « Afficher le score en jouant ») : jamais en mode validation.
  Replay : `Scoring.analyze` commente chaque coup (technique, plus simple ailleurs, chance, indice).
- Notes au journal (depuis 1.0.16) : `Move.Kind.noteOn / noteOff`, écrites par `GameSession.setNotes` (toute modification de
  notes doit passer par lui). `Playback.decoded` ne rend que les chiffres (score, replay) ; `Playback.notesStates` donne les
  notes à chaque étape. Replay : réglage « Comparer avec les vraies notes » (vert possible, rouge déjà exclu par un chiffre
  juste de la ligne / colonne / bloc, pâle : possible mais pas noté, seulement dans les cases annotées).
- Historique : toucher une partie finie ouvre `PlaybackView` sur la grille telle qu'elle a été laissée. Les grilles partagées réussies
  comptent dans les statistiques de leur niveau (pas dans les records ni le déblocage).
- Bac à sable = l'ancien créateur (`CreatorView`), avec import du presse-papiers (81 chiffres ou code Sudokuno).
- Les six niveaux sont jouables depuis l'accueil dès le premier lancement. `LevelProgress` alimente les objectifs des statistiques
  et les succès Game Center. App Review a refusé les builds 1, 2 et 3 de la 1.0.16 au titre de la règle 5.6 (« fonctions cachées »),
  sans jamais désigner de fonction : historique et notes dans `docs/APP_STORE.md`.
- Règle 5.6 / 2.3.1 : rien de caché ni d'absent des notes de vérification. Pas de bouton invisible ; le clavier physique se limite
  aux raccourcis des boutons visibles (1-9, N, H), listés dans Réglages › Clavier physique et vérifiés par `test4_IPadPaysage`.
  Pas de vue premier répondeur pour capter flèches ou ⌫ : iOS 26 affiche alors le clavier à l'écran quand un menu s'ouvre.
  Pas de parcours d'achat autre que les trois
  dons, pas de comportement qui dépend de la région, de la date d'installation ou d'une configuration à distance. Toute nouvelle
  fonction ou touche doit être visible dans l'app ET décrite dans les notes de `docs/APP_STORE.md`.
- Recalcul de l'historique : erreurs = `min(enregistrées, Scoring.countedMistakes)`, replay en `max` ; parties ratées ou
  abandonnées non recalculées.
- `unrankedCodes` : grilles exclues des classements, gardées même après suppression. Ne jamais l'afficher (il trahirait une
  erreur en mode validation). `scorePending` : victoire à créditer au relancement, une seule fois.
- Sauvegarde présente mais impossible à lire : ne rien écrire, réessayer au premier plan, puis fusionner ; la sauvegarde a priorité.
- Reprendre une partie abandonnée quand la même grille est en cours : demander (ouvrir, remplacer, annuler).
- Codes de grille du jour d'avant 1970 : refusés à la lecture (ils faisaient planter l'app jusqu'à la 1.0.16).
- Dons : un achat échoue sous `xcodebuild` (`SKInternalErrorDomain 3`) ; le vérifier dans Xcode avec ⌘R (`Tips.storekit`, prix France).
- Accueil iPad : titre dans le bloc centré, titre système retiré en largeur regular.
- Pavé numérique en AZERTY : sans effet en 1.1 (la rangée du haut marche) ; décision assumée, voir la règle 5.6 ci-dessus.
- Réglage « Grand écran » (`SettingKey.bigScreen`) : marges réduites, touches et notes agrandies.
- Écran de jeu : ce qui change chaque seconde (chrono, temps à battre) vit dans ses propres vues (`GameClock`, `ChallengeLabel`).
  Lu dans le `body` de `GameView`, il redessinait tout l'écran et un tap sur un élément du menu « … » ouvert se perdait.
- Avant chaque soumission, regarder image par image la vidéo `ReviewTourTests` : elle a montré des bugs que les tests ne voyaient pas.
