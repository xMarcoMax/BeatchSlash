"""Gesti di riposo del ragazzo (nessuna nemica lo attacca): si stiracchia, si gratta la testa, si guarda intorno. Caricato dopo
ragazzo_pipeline.py e ragazzo_scenetta.py (stesso namespace: pb, R, hands_on_hips, ANIMS, BOY_EXTRA, DIR8, EYES_CLOSED) con ragazzo.blend aperto
e dopo `game-tools/scripts/blender/pose_keys.py` (sample, apply_pose, wobble):

    exec(open(r".../Tools/blender/ragazzo_riposo.py", encoding="utf-8").read(), globals())
    build_rest_steps(only=("rest_stretch",))                  # solo la vista frontale (`down`): il ragazzo a riposo guarda sempre verso il basso

Ogni gesto parte e finisce nella posa dell'idle (mani sui fianchi, occhi chiusi) e si riproduce una volta; il gioco li sceglie a caso.
Le tabelle sono in gradi, giuntura per giuntura, nel formato di pose_keys.sample; la sinistra (L) ha segno +1, la destra (R) −1.
"""
REST_GESTURES = {}      # nome -> (frame, FPS, chiavi, funzione di oscillazione opzionale (f) -> {osso: (dx, dy, dz)})


def _sym(bone, x, y, z):
    """stessa posa a sinistra e (specchiata) a destra: y e z cambiano segno"""
    return {bone + ".L": (x, y, z), bone + ".R": (x, -y, -z)}


def _key(frame, **parts):
    pose = {}
    for k, v in parts.items():
        if k.startswith("arm_"):
            pose.update(_sym("upper_arm", *v))
        elif k.startswith("fore_"):
            pose.update(_sym("forearm", *v))
        elif k.startswith("hand_"):
            pose.update(_sym("hand", *v))
        else:
            pose[k] = v
    return (frame, pose)


# posa dell'idle (hands_on_hips + testa -10), in gradi
_BASE = dict(arm_s=(8, 0, -15), fore_s=(-25, 0, 80), hand_s=(0, 0, -55), spine=(0, 0, 0), chest=(0, 0, 0), head=(-10, 0, 0), hips=(0, 0, 0))


def _keys(*frames):
    """ogni voce: (frame, {parti}); le parti non nominate restano alla posa di base della prima chiave"""
    return [_key(f, **p) for f, p in frames]


# ---- tabelle (da rifinire guardando i render) ----
STRETCH = _keys(
    (0, dict(_BASE)),
    (4, dict(arm_s=(-15, 0, -95), fore_s=(-10, 0, -10), hand_s=(0, 0, 0), spine=(-3, 0, 0), chest=(-4, 0, 0), head=(-14, 0, 0))),
    (8, dict(arm_s=(-5, 0, -128), fore_s=(0, 0, -4), hand_s=(0, 0, 0), spine=(-6, 0, 0), chest=(-10, 0, 0), head=(-26, 0, 0))),
    (12, dict(arm_s=(-5, 0, -131), fore_s=(0, 0, -4), hand_s=(0, 0, 0), spine=(-7, 0, 0), chest=(-12, 0, 0), head=(-28, 0, 0))),
    (16, dict(arm_s=(-8, 0, -115), fore_s=(-5, 0, -10), hand_s=(0, 0, 0), spine=(-3, 0, 0), chest=(-5, 0, 0), head=(-18, 0, 0))),
    (20, dict(_BASE)),
)
SCRATCH = _keys(
    (0, dict(_BASE)),
    (4, dict(_BASE, arm_s=(8, 0, -15), head=(-8, 0, -4))),
    (8, dict(_BASE, head=(-6, 0, -7))),
    (20, dict(_BASE, head=(-6, 0, -7))),
    (24, dict(_BASE, head=(-8, 0, -3))),
    (28, dict(_BASE)),
)
# solo il braccio destro (R) si alza a grattare: i valori di R sono in SCRATCH_ARM, non simmetrici
SCRATCH_ARM = [
    (0, {"upper_arm.R": (8, 0, 15), "forearm.R": (-25, 0, -80), "hand.R": (0, 0, 55)}),
    (6, {"upper_arm.R": (-4, 0, 55), "forearm.R": (-12, 0, 55), "hand.R": (0, 0, 20)}),
    (10, {"upper_arm.R": (0, 0, 92), "forearm.R": (0, 0, 122), "hand.R": (0, 0, 0)}),
    (22, {"upper_arm.R": (0, 0, 92), "forearm.R": (0, 0, 122), "hand.R": (0, 0, 0)}),
    (28, {"upper_arm.R": (8, 0, 15), "forearm.R": (-25, 0, -80), "hand.R": (0, 0, 55)}),
]
LOOK = _keys(
    (0, dict(_BASE)),
    (4, dict(_BASE, head=(-10, 40, 0), spine=(0, 8, 0))),
    (8, dict(_BASE, head=(-10, 40, 0), spine=(0, 8, 0))),
    (14, dict(_BASE, head=(-10, -40, 0), spine=(0, -8, 0))),
    (18, dict(_BASE, head=(-10, -40, 0), spine=(0, -8, 0))),
    (23, dict(_BASE)),
)


def _scratch_pose(f):
    """sovrappone il braccio destro (tabella a parte) alla posa della testa"""
    return sample(SCRATCH_ARM, f)


def _scratch_wiggle(f):
    """mentre la mano e' sulla testa gratta: l'avambraccio avanti e indietro, la testa segue appena"""
    if 10 <= f <= 22:
        return {"forearm.R": (0, 0, wobble(f, 12, 9, cycles=3)), "head": (0, 0, wobble(f, 12, 2, cycles=3, phase=1.0))}
    return None


REST_GESTURES.update({
    "rest_stretch": (20, 10.0, STRETCH, None),
    "rest_scratch": (28, 10.0, SCRATCH, _scratch_wiggle),
    "rest_look": (23, 8.0, LOOK, None),
})


# fotogrammi con gli occhi aperti per gesto (primo, ultimo inclusi); fuori da questi, e nei gesti non elencati, sono chiusi come nell'idle
EYES_OPEN_FRAMES = {"rest_look": (2, 19)}


def rest_pose(name, f):
    global EYES_CLOSED
    n, fps, keys, extra_fn = REST_GESTURES[name]
    first, last = EYES_OPEN_FRAMES.get(name, (1, 0))
    EYES_CLOSED = not (first <= f <= last)  # a riposo sta al sole con gli occhi chiusi, come l'idle; li apre solo dove indicato sopra
    clear_pose()
    pose = sample(keys, f)
    if name == "rest_scratch":
        pose.update(_scratch_pose(f))
    apply_pose(pb(), pose, R, extra_fn(f) if extra_fn else None)


ANIMS[:] = [a for a in ANIMS if not a[0].startswith("rest_")]
for _k_old in [k for k in BOY_EXTRA if k.startswith("rest_")]:
    del BOY_EXTRA[_k_old]
for _n, (_frames, _fps, _k, _e) in REST_GESTURES.items():
    BOY_EXTRA[_n] = (lambda name: (lambda t: rest_pose(name, round(t / (2 * math.pi) * REST_GESTURES[name][0]))))(_n)
    if not any(a[0] == _n for a in ANIMS):
        ANIMS.append((_n, _frames, _fps, False))


REST_DIR = "down"          # il ragazzo a riposo guarda sempre verso il basso (idle_down)
for _n in REST_GESTURES:
    ANIM_DIRS[_n] = [REST_DIR]


def build_rest_steps(only=None):
    """una posa per next(), solo la vista frontale: scrive l'atlante (celle degli altri gruppi e dei gesti non richiesti copiate dall'atlante esistente, identiche al pixel)
    e riscrive il .tres. Solo StopIteration conferma la scrittura"""
    global EYES_CLOSED
    bpy.data.objects["SandBall"].hide_render = True
    path = os.path.join(PROJ, "boyfriend_spritesheet.png")
    old = grab(path)
    width = max(n for _, n, _, _ in ANIMS) * SIZE
    sheet = np.zeros((len(ANIMS) * 8 * SIZE, width, 4))
    rows = min(old.shape[0], sheet.shape[0])
    sheet[:rows, :min(width, old.shape[1])] = old[:rows, :width]      # tutti i gruppi copiati identici; si rifanno da capo solo i gesti richiesti
    for g_i, (name, *_) in enumerate(ANIMS):
        if name in REST_GESTURES and (only is None or name in only):
            sheet[g_i * 8 * SIZE:(g_i + 1) * 8 * SIZE] = 0
    d = DIR_NAMES.index(REST_DIR)
    for g_i, (name, n, fps, loop) in enumerate(ANIMS):
        if name not in REST_GESTURES or (only is not None and name not in only): continue
        for f in range(n):
            rest_pose(name, f)
            fr = render_sprites(yaws=[DIR8[d]])[0]
            r = g_i * 8 + d; sheet[r*SIZE:(r+1)*SIZE, f*SIZE:(f+1)*SIZE] = fr
            yield name, f
    EYES_CLOSED = False; clear_pose()
    save_rgba(sheet, path)
    write_frames_tres(os.path.join(PROJ, "boyfriend_frames.tres"))
    return sheet.shape
