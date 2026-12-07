"""Gesto del ragazzo nella scenetta di vittoria: guarda la ragazza e si gratta la testa, vista in basso a sinistra.

Caricare dopo le pipeline del ragazzo, pose_keys.py e ragazzo_riposo.py.
Di profilo il gesto non si legge: con braccia corte e testa grande la mano si ferma al collo, pelle su pelle. Di tre quarti
il braccio sinistro (verso la camera) sale e la mano arriva al lato della testa, sopra i capelli.
"""

VICTORY_SCRATCH_YAW = -45          # in basso a sinistra (stessa rotazione di Root delle altre animazioni)
VICTORY_SCRATCH_LOOK = {"head": (0, -15, 0)}   # testa un po' piu' girata verso di lei
_REST = {"upper_arm.L": (8, 0, -15), "forearm.L": (-25, 0, 80), "hand.L": (0, 0, -55)}
_MID = {"upper_arm.L": (-60, 0, -50), "forearm.L": (-40, 0, 20), "hand.L": (0, 0, -20)}
_NEAR = {"upper_arm.L": (-150, 0, -30), "forearm.L": (-100, 0, 30), "hand.L": (0, 0, 0)}
_UP = {"upper_arm.L": (-180, 0, 0), "forearm.L": (-100, 0, 35), "hand.L": (0, 0, 0)}
VICTORY_SCRATCH_KEYS = [(0, _REST), (3, _MID), (6, _NEAR), (8, _UP), (20, _UP), (23, _NEAR), (25, _MID), (27, _REST)]
# grattata (fotogrammi 8-20): ciclo di 4 su avambraccio e polso, 1-2 px di movimento della mano
VICTORY_SCRATCH_WIGGLE = (8, 20, [0, -8, 0, 8], [0, -20, 0, 20])
VICTORY_SCRATCH_FRAMES = 28


def victory_scratch_pose(frame):
    keys = sample(VICTORY_SCRATCH_KEYS, frame)
    keys.update(VICTORY_SCRATCH_LOOK)
    a, b, fore, hand = VICTORY_SCRATCH_WIGGLE
    if a <= frame <= b:
        ph = (frame - a) % len(fore)
        x, y, z = keys["forearm.L"]; keys["forearm.L"] = (x + fore[ph], y, z)
        x, y, z = keys["hand.L"]; keys["hand.L"] = (x + hand[ph], y, z)
    return keys


def build_victory_scratch():
    """Atlante 64 px su una riga; stesso modello, scala e ombra del ragazzo."""
    global EYES_CLOSED
    rig = bpy.data.objects["Rig"]
    rig.animation_data_create()
    rig.animation_data.action = None
    bpy.data.objects["SandBall"].hide_render = True
    cells = []
    for frame in range(VICTORY_SCRATCH_FRAMES):
        rest_pose("rest_scratch", 0)
        EYES_CLOSED = False
        apply_pose(pb(), victory_scratch_pose(frame), R)
        cells.append(render_sprites(yaws=[VICTORY_SCRATCH_YAW])[0])
    clear_pose()
    save_rgba(np.concatenate(cells, axis=1), os.path.join(PROJ, "boyfriend_victory_scratch.png"))
