# Game Center : à créer dans App Store Connect

App Store Connect › ton app › Services › Game Center. Les identifiants doivent être **exactement** ceux-ci
(ils sont dans `Sudokuno/Features/GameCenter/GameCenterService.swift`).

## Classements (au score, depuis la version 1.0.14)

Tout est classé au score (`Scoring`, voir `../CLAUDE.md`). Les anciens classements au temps (`sudokuno.daily`,
`sudokuno.daily.nohint`, `sudokuno.best.F/M/D/E/X`) ne sont plus utilisés : les retirer de la version de l'app
dans App Store Connect (un classement en ligne ne se modifie ni ne se remet à zéro, d'où les nouveaux identifiants).

| Identifiant | Nom | Type | Format | Tri |
|---|---|---|---|---|
| `sudokuno.score.daily` | Score du jour | **Récurrent** : début 00:00 **UTC**, durée 1 jour | Entier | Décroissant (le plus haut gagne) |
| `sudokuno.score.best` | Meilleure partie | Classique | Entier | Décroissant |
| `sudokuno.score.total` | Total des scores | Classique | Entier | Décroissant |
| `sudokuno.score.F` / `.M` / `.D` / `.E` / `.X` / `.L` | Record Facile … Diabolique, Légende | Classique | Entier | Décroissant |
| `sudokuno.streak` | Plus longue série | Classique | Entier | Décroissant (le plus haut gagne) |

Le champ `context` de chaque score contient « aides désactivées » (bit 8) ; l'écran Classements de l'app l'affiche.

## Succès

| Identifiant | Nom suggéré |
|---|---|
| `sudokuno.unlock.M` / `.D` / `.E` / `.X` | Palier Moyen / Difficile / Expert / Diabolique |
| `sudokuno.streak.7` / `.30` / `.100` / `.365` | Série de 7 / 30 / 100 / 365 jours |
| `sudokuno.perfect` | Parfait : une grille sans indice ni erreur |
| `sudokuno.diabolique.first` | Première grille Diabolique |
| `sudokuno.challenge.won` | Premier défi gagné |
| `sudokuno.streak.1000` | Série de 1000 jours |
| `sudokuno.unlock.L` | Palier Légende |
| `sudokuno.legend.first` | Légendaire ! Une grille de la Légende résolue |
| `sudokuno.solved.100` | 100 grilles résolues (progressif : l'app envoie le pourcentage) |
| `sudokuno.created.1` / `.5` / `.10` / `.25` / `.50` / `.100` | Grilles créées avec l'éditeur (progressif) |

Les succès `sudokuno.unlock.*` récompensent des paliers de victoires. Depuis le build 3, les niveaux sont directement jouables depuis l'accueil. Les titres et descriptions FR et EN à reprendre pour les localisations existantes dans App Store Connect figurent dans `Tools/Release/gamecenter.py`.

Chaque succès demande une image 512×512 (ou 1024×1024) et un texte FR/EN. Les images sont prêtes dans
`android/docs/achievements/` (même nom que l'identifiant, sans `sudokuno.` : `streak_7.png`, `created_25.png`…),
générées par `swift android/tools/achievement_icons.swift`.

## Fait par l'API (15 novembre 2026)
`python3 Tools/Release/gamecenter.py` (idempotent, clé API lue dans `~/.config/asc-mcp/companies.json` via `asc.py`) a créé
les 10 classements et 21 succès ci-dessus, en anglais et en français, avec les icônes de `android/docs/achievements/`,
et activé Game Center sur la version 1.0.16. Classement du jour : récurrent `FREQ=DAILY`, 24 h, depuis le 16/11/2026 00:00 UTC.
Apple limite un succès à 100 points : `sudokuno.streak.365` et `.1000` valent 100 sur iOS (200 sur Play Jeux). Total iOS : 800.
