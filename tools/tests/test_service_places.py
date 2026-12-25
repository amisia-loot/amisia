"""tools/service_places.json (F-377, D-286): only auctioneers, bankers and mailboxes, each for the side that can use them."""
import json
import os
import sys

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
sys.path.insert(0, os.path.join(ROOT, 'tools'))
import questie_data  # noqa: E402


def places():
    with open(os.path.join(ROOT, 'tools', 'service_places.json'), encoding='utf-8') as fh:
        return {kind: [tuple(p.split(':')) for p in rows] for kind, rows in json.load(fh).items()}


def test_no_smith_among_the_auctioneers():
    # Master Smith Burninate in the Searing Gorge carries the auctioneers' flag, as do two quartermasters
    assert '1427' not in {p[0] for p in places()['A']}
    assert {p[0] for p in places()['A'] if not p[3]} == {'1434', '1446', '1452'}


def test_mailboxes_have_their_side():
    side = {(p[0], p[3]) for p in places()['M']}
    assert ('1411', 'H') in side and ('1429', 'A') in side   # Durotar, Elwynn
    assert ('1440', '') not in side                          # Ashenvale: one of each side, none for both
    assert ('1434', '') in side                              # Booty Bay


def test_capitals_belong_to_their_side():
    for rows in places().values():
        for ui, _, _, side in rows:
            if int(ui) in questie_data.CITY_SIDE:
                assert side == questie_data.CITY_SIDE[int(ui)]
