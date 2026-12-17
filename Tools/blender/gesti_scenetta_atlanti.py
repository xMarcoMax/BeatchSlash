"""Rende gli atlanti fermi dei gesti della scenetta (gesti_scenetta_animazione.py) con gesto_fermo.py. Da eseguire in personaggio.blend con il
namespace della protagonista (load_player_namespace). Ogni PNG: una riga per direzione (ordine GESTI_DIR8), un fotogramma per colonna.

    ns = load_player_namespace()
    exec(open(os.path.join(TB, "gesti_scenetta_atlanti.py"), encoding="utf-8").read(), ns)
    list(build_scenetta_atlanti(["surprise", "shoo"]))      # un fotogramma per next(); StopIteration = PNG scritti
"""
GESTI_DIR8 = ["up", "down", "right", "left", "up_right", "up_left", "down_right", "down_left"]
# nome gesto -> (ricetta, PNG, direzioni rese)
SCENETTA_GESTI = {
    "surprise": ("SURPRISE", "player_surprise.png", GESTI_DIR8),
    "shoo": ("SHOO", "player_shoo.png", GESTI_DIR8),
    "point": ("POINT", "player_point.png", GESTI_DIR8),
    "sand_toss": ("TOSS", "player_sand_toss_down.png", ["down"]),
}
_YAW = dict(zip(GESTI_DIR8, DIRY + DIAG))


def build_scenetta_atlanti(only=None):
    for name, (var, png, dirs) in SCENETTA_GESTI.items():
        if only and name not in only:
            continue
        gen = build_still_gesture(globals()[var], [_YAW[d] for d in dirs], png)
        try:
            while True:
                yield name, next(gen)
        except StopIteration as e:
            print(name, "scritto", e.value)
