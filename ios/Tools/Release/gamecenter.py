"""Crée la configuration Game Center de Sudokuno (idempotent : ne recrée rien de ce qui existe)."""
import hashlib, json, os, sys, urllib.request
sys.path.insert(0, os.path.dirname(__file__))
import asc

APP = '6834906138'
ICONS = '/Users/alexafer/Developer/Projects/IOS-APP/android/docs/achievements'

# (identifiant, nom EN, nom FR, récurrent quotidien UTC)
LEADERBOARDS = [
    ('sudokuno.score.daily', 'Daily Sudoku score', 'Score du jour', True),
    ('sudokuno.score.best', 'Best game', 'Meilleure partie', False),
    ('sudokuno.score.total', 'Total score', 'Total des scores', False),
    ('sudokuno.score.F', 'Best score: Easy', 'Record Facile', False),
    ('sudokuno.score.M', 'Best score: Medium', 'Record Moyen', False),
    ('sudokuno.score.D', 'Best score: Hard', 'Record Difficile', False),
    ('sudokuno.score.E', 'Best score: Expert', 'Record Expert', False),
    ('sudokuno.score.X', 'Best score: Diabolical', 'Record Diabolique', False),
    ('sudokuno.score.L', 'Best score: Legend', 'Record Légende', False),
    ('sudokuno.streak', 'Longest streak', 'Plus longue série', False),
]

# (identifiant, nom EN, description EN, nom FR, description FR, points) — 100 points maximum par succès chez Apple.
ACHIEVEMENTS = [
    ('unlock.M', 'Medium milestone', 'Solve 5 Easy puzzles.', 'Palier Moyen', 'Résous 5 grilles Facile.', 10),
    ('unlock.D', 'Hard milestone', 'Reach the Medium milestone and solve 10 Medium puzzles.', 'Palier Difficile', 'Atteins le palier Moyen et résous 10 grilles Moyen.', 20),
    ('unlock.E', 'Expert milestone', 'Reach the Hard milestone and solve 10 Hard puzzles.', 'Palier Expert', 'Atteins le palier Difficile et résous 10 grilles Difficile.', 30),
    ('unlock.X', 'Diabolical milestone', 'Reach the Expert milestone and solve 10 Expert puzzles.', 'Palier Diabolique', 'Atteins le palier Expert et résous 10 grilles Expert.', 50),
    ('unlock.L', 'Legend milestone', 'Reach the Diabolical milestone and solve 5 Diabolical puzzles.', 'Palier Légende', 'Atteins le palier Diabolique et résous 5 grilles Diabolique.', 30),
    ('streak.7', '7-day streak', 'Solve the Daily Sudoku 7 days in a row.', 'Série de 7 jours', 'Résous le Sudoku du jour 7 jours de suite.', 20),
    ('streak.30', '30-day streak', 'Solve the Daily Sudoku 30 days in a row.', 'Série de 30 jours', 'Résous le Sudoku du jour 30 jours de suite.', 50),
    ('streak.100', '100-day streak', 'Solve the Daily Sudoku 100 days in a row.', 'Série de 100 jours', 'Résous le Sudoku du jour 100 jours de suite.', 100),
    ('streak.365', '365-day streak', 'Solve the Daily Sudoku every day for a year.', 'Série de 365 jours', 'Résous le Sudoku du jour chaque jour pendant un an.', 100),
    ('streak.1000', '1000-day streak', 'Solve the Daily Sudoku 1000 days in a row.', 'Série de 1000 jours', 'Résous le Sudoku du jour 1000 jours de suite.', 100),
    ('perfect', 'Perfect', 'Solve a puzzle with no hints and no mistakes.', 'Parfait', 'Résous une grille sans indice ni erreur.', 20),
    ('diabolique.first', 'Diabolical!', 'Solve your first Diabolical puzzle.', 'Diabolique !', 'Résous ta première grille Diabolique.', 50),
    ('legend.first', 'Legendary!', 'Solve one of the Legend puzzles, the hardest in the world.', 'Légendaire !', 'Résous une des grilles de la Légende, les plus dures du monde.', 60),
    ('challenge.won', 'Challenge won', "Beat a friend's time on a shared puzzle.", 'Défi gagné', "Bats le temps d'un ami sur une grille partagée.", 20),
    ('solved.100', '100 puzzles', 'Solve 100 puzzles in total.', '100 grilles', 'Résous 100 grilles au total.', 50),
    ('created.1', 'Puzzle maker', 'Create your first puzzle with the editor.', 'Créateur', "Crée ta première grille avec l'éditeur.", 5),
    ('created.5', '5 puzzles created', 'Create 5 puzzles with the editor.', '5 grilles créées', "Crée 5 grilles avec l'éditeur.", 10),
    ('created.10', '10 puzzles created', 'Create 10 puzzles with the editor.', '10 grilles créées', "Crée 10 grilles avec l'éditeur.", 10),
    ('created.25', '25 puzzles created', 'Create 25 puzzles with the editor.', '25 grilles créées', "Crée 25 grilles avec l'éditeur.", 15),
    ('created.50', '50 puzzles created', 'Create 50 puzzles with the editor.', '50 grilles créées', "Crée 50 grilles avec l'éditeur.", 20),
    ('created.100', '100 puzzles created', 'Create 100 puzzles with the editor.', '100 grilles créées', "Crée 100 grilles avec l'éditeur.", 30),
]


def ok(s, r, what):
    if s not in (200, 201, 204):
        print('ERREUR', what, s, json.dumps([e.get('detail') for e in r.get('errors',[])] if isinstance(r,dict) else r))
        sys.exit(1)
    return r


def all_pages(path):
    out, url = [], path
    while url:
        r = ok(*asc.get(url), path)
        out += r['data']
        url = r.get('links', {}).get('next')
    return out


def detail_id():
    s, r = asc.get(f'/v1/apps/{APP}/gameCenterDetail')
    if r.get('data'):
        return r['data']['id']
    r = ok(*asc.post('/v1/gameCenterDetails', {'data': {'type': 'gameCenterDetails',
        'relationships': {'app': {'data': {'type': 'apps', 'id': APP}}}}}), 'gameCenterDetail')
    print('Game Center activé')
    return r['data']['id']


def upload_image(loc_id, path):
    data = open(path, 'rb').read()
    r = ok(*asc.post('/v1/gameCenterAchievementImages', {'data': {'type': 'gameCenterAchievementImages',
        'attributes': {'fileName': os.path.basename(path), 'fileSize': len(data)},
        'relationships': {'gameCenterAchievementLocalization': {'data': {'type': 'gameCenterAchievementLocalizations', 'id': loc_id}}}}}),
        'image reserve')
    img = r['data']
    for op in img['attributes']['uploadOperations']:
        chunk = data[op['offset']:op['offset'] + op['length']]
        req = urllib.request.Request(op['url'], data=chunk, method=op['method'],
                                     headers={h['name']: h['value'] for h in op.get('requestHeaders', [])})
        urllib.request.urlopen(req).read()
    ok(*asc.patch(f'/v1/gameCenterAchievementImages/{img["id"]}', {'data': {'type': 'gameCenterAchievementImages',
        'id': img['id'], 'attributes': {'uploaded': True}}}), 'image commit')


def main():
    det = detail_id()
    # Classements
    have = {x['attributes']['vendorIdentifier']: x['id'] for x in all_pages(f'/v1/gameCenterDetails/{det}/gameCenterLeaderboards?limit=200')}
    for vid, en, fr, daily in LEADERBOARDS:
        if vid in have:
            continue
        attrs = {'referenceName': fr, 'vendorIdentifier': vid, 'defaultFormatter': 'INTEGER',
                 'submissionType': 'BEST_SCORE', 'scoreSortType': 'DESC'}
        if daily:
            attrs.update({'recurrenceStartDate': '2026-11-16T00:00:00Z', 'recurrenceDuration': 'PT24H', 'recurrenceRule': 'FREQ=DAILY;INTERVAL=1'})
        r = ok(*asc.post('/v1/gameCenterLeaderboards', {'data': {'type': 'gameCenterLeaderboards', 'attributes': attrs,
            'relationships': {'gameCenterDetail': {'data': {'type': 'gameCenterDetails', 'id': det}}}}}), vid)
        have[vid] = r['data']['id']
        print('classement', vid)
    for vid, en, fr, _ in LEADERBOARDS:
        locs = {x['attributes']['locale'] for x in all_pages(f'/v1/gameCenterLeaderboards/{have[vid]}/localizations')}
        for locale, name in (('en-US', en), ('fr-FR', fr)):
            if locale not in locs:
                ok(*asc.post('/v1/gameCenterLeaderboardLocalizations', {'data': {'type': 'gameCenterLeaderboardLocalizations',
                    'attributes': {'locale': locale, 'name': name},
                    'relationships': {'gameCenterLeaderboard': {'data': {'type': 'gameCenterLeaderboards', 'id': have[vid]}}}}}),
                    f'{vid} {locale}')
    # Succès
    have = {x['attributes']['vendorIdentifier']: x['id'] for x in all_pages(f'/v1/gameCenterDetails/{det}/gameCenterAchievements?limit=200')}
    for suffix, en, en_d, fr, fr_d, pts in ACHIEVEMENTS:
        vid = f'sudokuno.{suffix}'
        if vid not in have:
            r = ok(*asc.post('/v1/gameCenterAchievements', {'data': {'type': 'gameCenterAchievements',
                'attributes': {'referenceName': fr, 'vendorIdentifier': vid, 'points': pts,
                               'showBeforeEarned': True, 'repeatable': False},
                'relationships': {'gameCenterDetail': {'data': {'type': 'gameCenterDetails', 'id': det}}}}}), vid)
            have[vid] = r['data']['id']
            print('succès', vid)
        locs = {x['attributes']['locale']: x for x in all_pages(f'/v1/gameCenterAchievements/{have[vid]}/localizations?include=gameCenterAchievementImage')}
        icon = os.path.join(ICONS, suffix.replace('.', '_') + '.png')
        for locale, name, desc in (('en-US', en, en_d), ('fr-FR', fr, fr_d)):
            if locale in locs:
                loc_id = locs[locale]['id']
                has_img = (locs[locale].get('relationships', {}).get('gameCenterAchievementImage', {}).get('data') is not None)
            else:
                r = ok(*asc.post('/v1/gameCenterAchievementLocalizations', {'data': {'type': 'gameCenterAchievementLocalizations',
                    'attributes': {'locale': locale, 'name': name, 'beforeEarnedDescription': desc, 'afterEarnedDescription': desc},
                    'relationships': {'gameCenterAchievement': {'data': {'type': 'gameCenterAchievements', 'id': have[vid]}}}}}),
                    f'{vid} {locale}')
                loc_id, has_img = r['data']['id'], False
            if not has_img:
                upload_image(loc_id, icon)
    print('OK', len(LEADERBOARDS), 'classements,', len(ACHIEVEMENTS), 'succès,', sum(a[5] for a in ACHIEVEMENTS), 'points')


if __name__ == '__main__':
    main()
