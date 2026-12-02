"""Animazioni del ragazzo per la scenetta di game over con la boss vincente. Caricato dopo ragazzo_pipeline.py (stesso namespace: usa pb, R,
hands_on_hips, boy_walk, walk, ANIMS, EYES_CLOSED) con ragazzo.blend aperto:

    exec(open(r".../Tools/blender/ragazzo_scenetta.py", encoding="utf-8").read(), globals())
    build_boyfriend(only=("kissed", "walk_hand"))        # una posa per volta con anim_frames; vedi BLENDER.md

- `kissed` (24 fotogrammi, 10 FPS, una volta): lei gli tiene il mento e lo bacia. Lui si lascia tirare: si china verso di lei e alza il mento,
  gli occhi si chiudono al bacio (fotogramma 9), le braccia si sollevano appena; negli ultimi fotogrammi si compone nella posa `hand_ready`.
- `hand_ready` (6 fotogrammi, 6 FPS, loop): in piedi, braccia lungo i fianchi: serve a girarsi sul posto prima che lei gli prenda la mano.
- `walk_hand` (8 fotogrammi, 12,8 FPS, loop): la camminata della scenetta con il braccio sinistro teso in avanti (lei gli sta alla sinistra quando escono
  verso destra-giu'), tenuto per mano da lei.
- `hand_take` (8 fotogrammi, 10 FPS, una volta): lei gli prende la mano; il suo braccio, lungo il fianco, si lascia portare in avanti e in alto.
Valori e direzioni sono quelli della scenetta; i cuoricini sopra la sua testa sono un effetto del gioco (game_over_sequence.gd).
"""
KISSED_FRAMES, KISSED_FPS = 24, 10
KISS_CONTACT = 9            # fotogramma in cui le labbra si toccano
RELEASE_FROM = 16           # da qui il bacio si scioglie nella posa hand_ready


def _ease(u):
    u = max(0.0, min(1.0, u)); return u*u*(3 - 2*u)


def blend_poses(fn_a, fn_b, w):
    """posa intermedia tra due pose (osso per osso, rotazioni e posizioni) per una transizione morbida"""
    P = pb()
    def snap(fn):
        clear_pose(); fn()
        return {b.name: (tuple(b.rotation_euler), tuple(b.location)) for b in P}
    A = snap(fn_a); B_ = snap(fn_b)
    clear_pose()
    for b in P:
        (ra, la), (rb, lb) = A[b.name], B_[b.name]
        b.rotation_euler = tuple(x + (y - x)*w for x, y in zip(ra, rb)); b.location = tuple(x + (y - x)*w for x, y in zip(la, lb))


def _kissed_pose(f):
    """lui subisce il bacio: lei gli tiene il mento e lo tira a se': lui si china verso di lei (non si ritrae), il mento sale, gli occhi si chiudono"""
    global EYES_CLOSED
    P = pb()
    lean = _ease(f/KISS_CONTACT)                                  # fino al contatto si china verso di lei
    lift = math.sin(min(1.0, f/12.0)*math.pi)*(1 - 0.4*_ease((f - 12)/6.0))
    EYES_CLOSED = f >= KISS_CONTACT - 2
    hands_on_hips(P)
    for s, sg in (("L", 1), ("R", -1)):                            # le mani lasciano i fianchi e si aprono un poco, come chi si lascia andare
        P["upper_arm."+s].rotation_euler = (R(8 - 24*lift), 0, R(sg*(-15 - 18*lift)))
        P["forearm."+s].rotation_euler = (R(-25 + 8*lift), 0, R(sg*(80 - 50*_ease(f/6.0))))
        P["hand."+s].rotation_euler = (0, 0, R(sg*-55*(1 - _ease(f/6.0))))
    P["spine"].rotation_euler = (R(7*lean), 0, 0); P["chest"].rotation_euler = (R(4*lean), 0, 0)
    P["head"].rotation_euler = (R(-4 - 8*lean), 0, 0)             # mento in su, ma la testa va verso di lei


def _arms_down(P, s_amount=1.0):
    """braccia lungo i fianchi, appena staccate: posa ferma del ragazzo"""
    for s, sg in (("L", 1), ("R", -1)):
        P["upper_arm."+s].rotation_euler = (R(6), 0, R(sg*-12)); P["forearm."+s].rotation_euler = (R(-10), 0, 0); P["hand."+s].rotation_euler = (0, 0, 0)


def boy_hand_ready(t):
    """in piedi, braccia lungo i fianchi, respiro lento: posa di partenza prima che lei gli prenda la mano"""
    global EYES_CLOSED
    EYES_CLOSED = False
    P = pb(); br = (1 - math.cos(t))/2
    _arms_down(P)
    P["chest"].location = (0, 0.02*br, 0)
    P["head"].rotation_euler = (R(1.5*math.sin(t)), 0, 0)


HAND_TAKE_FRAMES, HAND_TAKE_FPS = 8, 10


def boy_hand_take(t):
    """lei gli prende la mano e la solleva: il suo braccio sinistro, lasciato lungo il fianco, si lascia portare in avanti e in alto (fotogrammi 3-7);
    la testa si gira appena verso di lei"""
    global EYES_CLOSED
    EYES_CLOSED = False
    f = (t/(2*math.pi) % 1.0)*HAND_TAKE_FRAMES
    P = pb(); _arms_down(P)
    u = _ease((f - 3.0)/4.0)                                      # il braccio segue la mano di lei dopo la presa
    P["upper_arm.L"].rotation_euler = (R(6 + (-72 - 6)*u), 0, R(-12 + (8 + 12)*u)); P["forearm.L"].rotation_euler = (R(-10 + (-18 + 10)*u), 0, 0)
    P["hand.L"].rotation_euler = (R(-10*u), 0, 0)
    P["head"].rotation_euler = (R(-1), R(-6*u), 0)


def boy_kissed(t):
    f = (t/(2*math.pi) % 1.0)*KISSED_FRAMES
    if f <= RELEASE_FROM:
        _kissed_pose(f)
    else:
        w = _ease((f - RELEASE_FROM)/(KISSED_FRAMES - 1 - RELEASE_FROM))
        blend_poses(lambda: _kissed_pose(RELEASE_FROM), lambda: boy_hand_ready(0.0), w)
        global EYES_CLOSED
        EYES_CLOSED = w < 0.4


def boy_walk_hand(t):
    """il passo di sempre, ma il braccio destro e' teso in avanti: tiene per mano la boss che gli fa strada"""
    walk(t)
    P = pb()
    P["upper_arm.L"].rotation_euler = (R(-72 + 3*math.sin(t)), 0, R(8)); P["forearm.L"].rotation_euler = (R(-18), 0, 0)
    P["hand.L"].rotation_euler = (R(-10), 0, 0)


BOY_EXTRA = {"kissed": boy_kissed, "walk_hand": boy_walk_hand, "hand_ready": boy_hand_ready, "hand_take": boy_hand_take}
if not any(a[0] == "kissed" for a in ANIMS):
    ANIMS += [("kissed", KISSED_FRAMES, KISSED_FPS, False), ("walk_hand", 8, 12.8, True)]
for _i, _a in enumerate(ANIMS):                         # ricaricare il file aggiorna la durata di kissed
    if _a[0] == "kissed": ANIMS[_i] = ("kissed", KISSED_FRAMES, KISSED_FPS, False)
if not any(a[0] == "hand_ready" for a in ANIMS):
    ANIMS += [("hand_ready", 6, 6.0, True)]
if not any(a[0] == "hand_take" for a in ANIMS):
    ANIMS += [("hand_take", HAND_TAKE_FRAMES, HAND_TAKE_FPS, False)]
