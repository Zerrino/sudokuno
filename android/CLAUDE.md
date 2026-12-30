# Sudokuno Android

- Module `sudokukit` : moteur Kotlin pur, traduction exacte du Swift. Tests : `./gradlew :sudokukit:test`.
  `CrossPlatformTest.kt` contient des valeurs calculées par le moteur Swift : ne jamais les modifier, sauf celles du
  score, recalculées en Swift quand `Scoring.version` change.
  Versions du générateur, chaînes et Légende : voir `../ios/CLAUDE.md` (mêmes règles des deux côtés).
- Module `app` : Jetpack Compose, Material 3. Navigation maison (`ui/App.kt`, `Router`), état dans `model/AppModel.kt`
  (fichier JSON local), réglages dans `model/Settings.kt`.
- Tests JVM de l'app : `./gradlew :app:testDebugUnitTest` (`app/src/test`, contexte factice `TestSupport`, traductions lues
  dans `assets/i18n.json` ou `-Pi18nJson=<fichier>`). `state-1.0.16-android.json` = vrai fichier d'état de la 1.0.16.
- Liens, sauvegarde, parties commencées, Légende sans indice, indice « note fausse » : mêmes règles qu'iOS (voir `../ios/CLAUDE.md`).
  Android : `ShareContent.parseUrl` / `parse(text)` (`ui/App.kt`), `model/LinkProblem.kt` (alerte `router.linkProblem`).
  Lien produit : `https://sudokuno.app/p/?c=<code>&t&h` ; lus aussi : `www.sudokuno.app`, `/p` sans slash, et l'ancien
  `https://zerrino.github.io/sudokuno/p/` (messages de la 1.0.16, à ne jamais retirer). Site : `SITE_URL`… dans `ui/Components.kt`.
- Langue par défaut : anglais (`L10n.DEFAULT_CODE`). Repli d'un texte : langue choisie, puis `en`, puis `fr` (le pluriel suit
  la table trouvée) ; pas de repli anglais en français (la table `fr` ne contient que les pluriels). Tests : `L10nFallbackTest`.
  `model/StateStore.kt` (`sudokuno-state.json.new`, `.backup.json`, `.damaged-<date>.json`, `AppModel.storageNotice`).
  Le manifeste reçoit `https://sudokuno.app/p` (App Links, `autoVerify`), `www.sudokuno.app/p` (sans `autoVerify` : son
  `assetlinks.json` répond 301) et `sudokuno://p` (messages de la 1.0.16).
- Liens reçus : `AppViewModel.links` (`LinkInbox`). L'intent n'est lu qu'à la première création de l'Activity, jamais à la rotation.
- `AppViewModel` garde `model` et `router` à la rotation. Aucune référence forte à une Activity dans les services.
- Orientation : portrait sous 600 dp (`MainActivity.orientationFor`), toutes orientations sur tablette. Comme iPhone et iPad.
- Niveaux : les six sont ouverts dès le premier lancement, comme sur iOS. `LevelProgress` ne sert qu'aux objectifs des
  statistiques et aux succès ; une victoire peut atteindre plusieurs paliers (`CompletionSummary.levelMilestone`).
- `unrankedCodes` : codes exclus des classements ; ne jamais l'afficher (il trahirait les erreurs en mode validation).
- `scorePending` : victoire à créditer au relancement, une seule fois. Les anciennes entrées sans score sont recalculées pour
  l'affichage seulement.
- Sauvegarde impossible à lire : ne rien écrire, réessayer, puis fusionner (`AppModel.retryStorage`).
- `BoardWithHint` : grille carrée, au moins `MIN_BOARD` (195 dp) ; le texte du bandeau défile, le bouton reste visible.
- Dons : `StoreLoad.loaded` seulement si le Play Store a répondu.
- Dates relatives : `RelativeDate`, jamais `DateUtils` (langue du téléphone).
- Tout champ ajouté à `PersistedState` / `SavedGame` a une valeur par défaut (la 1.0.16 lit avec `ignoreUnknownKeys`).
- Textes : `L("texte français")` (`i18n/L10n.kt`), traductions dans `../tools/translations.py`.
  Dans une chaîne Kotlin, écrire `%1\$lld` (le `$` doit être échappé).
- Tests d'interface : `./gradlew :app:connectedDebugAndroidTest` (émulateur `Sudokuno_Pixel`). Les extras de debug
  (`debugReset`, `debugDemo`, `debugPrefillAllBut`, `debugElapsed`, `debugFillNotes`, `debugLeaderboard` (classements d'exemple), `appLanguage`, `theme`, `debugOpenURL`) n'existent qu'en debug.
  Les tests désinstallent l'app à la fin : relancer `./gradlew :app:installDebug` ensuite pour que l'utilisateur la retrouve.
- Tout état affiché par Compose doit être un état observé (`mutableStateOf`…) : sinon l'écran ne se met pas à jour (bug du bouton Annuler).
- Dans le code Compose, pas de `delay()` dans les effets qui doivent tourner pendant les tests : l'horloge des tests est virtuelle.
- Captures Google Play : `ScreenshotTest.kt` (argument `screenshotLang`) puis `swift tools/play_assets.swift`.
- compileSdk 37 (exigé par Compose), targetSdk 36, minSdk 26.
- Les identifiants Play Jeux (`games-ids.xml`) sont lus par leur nom (`getIdentifier`) : `res/raw/keep.xml` empêche le
  build Release de les supprimer. Sans lui, aucun score ni succès n'est envoyé (bug des versions 1.0.1 à 1.0.6).
  Après un test de l'APK release sur l'émulateur, le désinstaller avant les tests (signature différente).
- Écrans : un fichier par écran dans `ui/` ; les éléments partagés (`SectionCard`, `LinkRow`, `ChevronRow`, `StatusLine`…) sont dans
  `ui/Components.kt`, le cadre de grille commun `BoardFrame` dans `ui/GameScreen.kt`.
- Moteur du Coach (`kit/coach/`, mis en mots par `ui/CoachText.kt`) : copie exacte du Swift, prouvée par `CoachTest` et
  `../tools/coach-corpus.txt`. Règles : section « Moteur du Coach » de `../ios/CLAUDE.md`.
- Explication pas à pas : `ui/ExplainScreen.kt` (extra de debug `debugExplain` = grille de 81 caractères). Mêmes phrases qu'iOS (`StepText`).
- Classements : seules les grilles parfaites sont envoyées, voir `AppModel.complete` et `../ios/CLAUDE.md`.
- Légendes expliquées par l'absurde (`kit/ForcingChains.kt`) et replay de l'historique (`ui/PlaybackScreen.kt`, journal `Move` dans
  `model/GameSession.kt`) : mêmes règles qu'iOS, voir `../ios/CLAUDE.md`.
- Règles de jeu (limites d'erreurs, mode validation, grille ratée), score, bac à sable, grand écran : mêmes règles qu'iOS, voir la section
  « Règles de jeu, score, historique » de `../ios/CLAUDE.md`. Extras de debug associés : `debugHardMode`, `debugBigScreen`, `debugFillWithError`.
