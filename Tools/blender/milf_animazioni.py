"""Pose della MILF (caricato in fondo a milf_modello.py).
Attacco: bacio con entrambe le mani: porta le mani alle labbra, poi le apre in avanti con i palmi verso l'alto e lancia il bacio;
un cuoricino parte da CLASS_KISS_FRAME (in gioco, tra le due mani). Camminata, idle, rossore e tristezza sono quelli della base."""

ATTACK_TIME = 2.4        # secondi tra due baci (Files/enemy_classes.csv): un ciclo di flirt per bacio
CLASS_FLIRT_FRAMES = 16
CLASS_KISS_FRAME = 6     # fotogramma del bacio lanciato: le mani si aprono, in gioco il cuoricino parte qui
FLIRT_ARM_CONTOUR_MIN_SIN = -1

# angoli del braccio sinistro cercati a griglia sulla posizione di hand.L (errore 3-4 cm): (upper_arm X, Z; forearm X, Z);
# il destro e' lo specchio (Z cambia segno)
ARM_REST = (-4, -8, -12, 0)
ARM_LIPS = (-90, -30, -90, 40)        # mano alla bocca, gomito basso
ARM_OUT = (-70, -10, -60, -40)        # braccio teso in avanti, palmo in alto
KISS_KEYS = [(0.0, ARM_REST), (0.14, ARM_LIPS), (0.26, ARM_LIPS), (0.38, ARM_OUT), (0.84, ARM_OUT), (1.0, ARM_REST)]


def _smooth(x):
    x = max(0.0, min(1.0, x)); return x*x*(3 - 2*x)


def _interp(keys, p):
    for (p0, a), (p1, b) in zip(keys, keys[1:]):
        if p0 <= p <= p1:
            u = _smooth((p - p0)/(p1 - p0)); return [x + (y - x)*u for x, y in zip(a, b)]
    return list(keys[-1][1])


def class_pose_reset():
    return None


def class_flirt(t):
    global REST_FEET
    P = pb()
    if REST_FEET is None:
        clear_pose(); bpy.context.view_layer.update()
        REST_FEET = {s: P["foot."+s].head.copy() for s in "LR"}
    p = (t/(2*math.pi)) % 1.0
    sway = math.sin(2*math.pi*p)
    lean = _smooth((p - 0.40)/0.16) - _smooth((p - 0.84)/0.14)          # il busto si protende quando apre le mani
    # peso su una gamba, fianco in fuori; niente rotazioni attorno all'asse verticale (il timbro degli occhi non cambia forma)
    P["hips"].location = (0.03 + 0.012*sway, -0.015, 0)
    P["hips"].rotation_euler = (R(2), 0, R(-8 + 2*sway))
    P["spine"].rotation_euler = (R(3 + 8*lean), 0, R(6)); P["chest"].rotation_euler = (R(1 + 4*lean), 0, R(3))
    P["head"].rotation_euler = (R(-3 + 4*lean), 0, R(-7))
    P["thigh.L"].rotation_euler = (R(-6), 0, R(-6)); P["thigh.R"].rotation_euler = (R(-2), 0, R(8))
    P["shin.L"].rotation_euler = (R(18), 0, 0); P["shin.R"].rotation_euler = (R(12), 0, 0)
    # al bacio alza la gamba destra all'indietro con il ginocchio a 90 gradi (la posa della panterona seduttrice)
    leg = _smooth((p - 0.32)/0.08) - _smooth((p - 0.80)/0.10)
    targets = {'L': REST_FEET['L'], 'R': REST_FEET['R'] + Vector((0.0, 0.15*leg, 0.17*leg))}
    pin_feet(targets)
    ux, uz, fx, fz = _interp(KISS_KEYS, p)
    P["upper_arm.L"].rotation_euler = (R(ux), 0, R(uz)); P["forearm.L"].rotation_euler = (R(fx), 0, R(fz))
    P["upper_arm.R"].rotation_euler = (R(ux), 0, R(-uz)); P["forearm.R"].rotation_euler = (R(fx), 0, R(-fz))
    P["hair"].rotation_euler = (R(4 + 3*lean), R(4*sway), 0)


# ---------- caduta: sviene da diva, una mano alla tempia e una alle perle, le cedono le ginocchia e si adagia sul fianco ----------
def class_fall_frames():
    """8 pose chiave (12 FPS, l'ultima resta a terra): svenimento da diva come l'Influencer, il dorso della mano sinistra alla tempia
    (cercato sulla mesh); l'altro braccio resta rilassato lungo il fianco (niente braccio alzato); cade all'indietro e si ferma un po' sul fianco"""
    brow = {'upper_arm.L': (-160, 0, 10), 'forearm.L': (-40, 0, 20)}
    rest = lambda z=10: {'upper_arm.R': (-6, 0, z), 'forearm.R': (-16, 0, 0)}
    return [
        {'spine': (-4, 0, 0), 'head': (-12, 0, 8), 'upper_arm.L': (-100, 0, 10), 'forearm.L': (-80, 0, 10), **rest()},
        {'hips': (-4, 0, 4), 'spine': (-8, 0, 0), 'head': (-22, 0, 10), **brow, **legs(-6, 3, 14), **rest()},
        {'hips': (-8, 0, 6), 'spine': (-10, 0, 0), 'head': (-24, 0, 12), **brow, **legs(-20, 4, 45), **rest(12)},
        {'hips': (-28, 0, 8), 'spine': (-8, 0, 0), 'head': (-20, 0, 14), **brow, **legs(-24, 5, 50), **rest(16)},
        {'hips': (-55, 0, 10), 'spine': (-6, 0, 0), 'head': (-14, 0, 16), **brow, **legs(-18, 6, 35), **rest(20)},
        {'hips': (-84, 0, -6), 'spine': (-4, 0, 0), 'head': (-6, 0, 18), **brow, **legs(-8, 6, 18), **rest(24), 'forward': 0.05},
        {'hips': (-88, 0, -14), 'head': (-4, 0, 20), **brow, 'thigh.L': (-2, 0, -6), 'shin.L': (8, 0, 0), 'thigh.R': (-2, 0, 6), 'shin.R': (8, 0, 0), **rest(26), 'lift': 0.015},
        {'hips': (-89, 0, -18), 'head': (-2, 0, 22), **brow, 'thigh.L': (2, 0, -6), 'shin.L': (4, 0, 0), 'thigh.R': (2, 0, 6), 'shin.R': (4, 0, 0), **rest(26)},
    ]


# ---------- pose di reazione: rossore (blush) e tristezza (sad_in una volta, poi sad in ciclo) ----------
# Angoli cercati con arm_search.py:search_pose sulla posa del corpo. Nessuna rotazione verticale di testa, busto o bacino
# (timbro degli occhi): lo scuotere della testa e' un'inclinazione laterale.
ARM_REST_R = (ARM_REST[0], -ARM_REST[1], ARM_REST[2], -ARM_REST[3])


def _arm(P, side, a):
    P['upper_arm.'+side].rotation_euler = (R(a[0]), 0, R(a[1])); P['forearm.'+side].rotation_euler = (R(a[2]), 0, R(a[3]))


def _mix(a, b, u):
    return [x + (y - x)*u for x, y in zip(a, b)]


# interpolazione delle braccia fra pose lontane sul percorso di rotazione piu' breve (quaternioni, pose_keys.slerp_euler):
# per componenti, a meta' strada fra braccio a riposo e mano alla fronte il braccio usciva di lato in orizzontale
exec(open(os.path.join(os.path.expanduser('~'), '.agent-knowledge', 'game-tools', 'scripts', 'blender', 'pose_keys.py'),
          encoding='utf-8').read().split("if __name__")[0])


def _arm_slerp(P, side, a, b, u):
    """a, b = (upper_arm X, Z, forearm X, Z) in gradi"""
    for bone, ea, eb in (('upper_arm.', (a[0], 0, a[1]), (b[0], 0, b[1])), ('forearm.', (a[2], 0, a[3]), (b[2], 0, b[3]))):
        P[bone + side].rotation_euler = tuple(R(v) for v in slerp_euler(ea, eb, u))


def _rest_feet():
    global REST_FEET
    P = pb()
    if REST_FEET is None:
        clear_pose(); bpy.context.view_layer.update()
        REST_FEET = {s: P["foot."+s].head.copy() for s in "LR"}
    return P


# blush: anca in fuori, piede destro incrociato davanti, la destra ventaglia il viso, la sinistra rimette la ciocca
class_blush_frames, class_blush_fps = 16, 10
BLUSH_FAN = (-90, 20, -80, 80)         # mano destra aperta davanti al viso (3 cm)
BLUSH_EAR = (-110, 10, -90, -60)       # mano sinistra alla tempia, sulla ciocca (0,7 cm)
CROSS_FOOT = Vector((0.15, -0.08, 0.0))   # piede destro portato davanti al sinistro


def class_blush(t):
    P = _rest_feet()
    p = (t/(2*math.pi)) % 1.0
    sway = math.sin(2*math.pi*p)
    fan = math.sin(2*math.pi*4*p)                      # quattro piccole onde rapide per ciclo
    tuck = math.sin(math.pi*_smooth(p/0.6)) if p < 0.6 else 0.0    # la ciocca dietro l'orecchio, una volta per ciclo
    P["hips"].location = (0.03 + 0.006*sway, -0.012, 0)
    P["hips"].rotation_euler = (R(2), 0, R(-8))
    P["spine"].rotation_euler = (R(3), 0, R(6)); P["chest"].rotation_euler = (R(1), 0, R(3))
    P["head"].rotation_euler = (R(6), 0, R(-6 + 3*sway))       # mento basso, testa che dondola appena
    pin_feet({'L': REST_FEET['L'], 'R': REST_FEET['R'] + CROSS_FOOT})
    _arm(P, 'R', (BLUSH_FAN[0], BLUSH_FAN[1], BLUSH_FAN[2], BLUSH_FAN[3] + 14*fan))
    _arm(P, 'L', (BLUSH_EAR[0] + 10*tuck, BLUSH_EAR[1] + 8*tuck, BLUSH_EAR[2], BLUSH_EAR[3]))
    P["hair"].rotation_euler = (R(3), R(2*sway), 0)


# sad: «ah me tapina!». sad_in (una volta): due scosse della testa, poi il dorso della mano destra alla fronte (le braccia
# chibi arrivano alla tempia alta: 5 cm dalla fronte) con testa e busto indietro e la sinistra sul fianco; sad (ciclo):
# posa da diva tenuta con lieve ondeggiamento e respiro. In gioco: lose_anim = sad_in, lose_hold_anim = sad.
SAD_BROW = (-150, 10, -10, 20)
SAD_HIP = (40, 0, -120, -60)          # mano sinistra sul fianco, gomito indietro e in fuori (0,8 cm)
class_sad_frames, class_sad_fps = 12, 6
SAD_IN_FRAMES, SAD_IN_FPS = 14, 8
CLASS_EXTRA_GROUPS = [('sad_in', lambda t: class_sad_in(t), SAD_IN_FRAMES, SAD_IN_FPS, False)]
CLASS_CONTOUR_GROUPS = ('flirt', 'sad_in', 'sad')   # stesso contorno nei due gruppi della sconfitta (braccio alzato leggibile)


def _diva(P, w, sway=0.0, breath=0.0, shake=0.0):
    """w = 0 in piedi e afflitta a braccia lungo i fianchi, 1 posa da diva; sway/breath/shake piccoli movimenti"""
    P["hips"].location = (0.02*w + 0.008*sway, -0.012, 0)
    P["hips"].rotation_euler = (R(2), 0, R(-5*w))
    P["spine"].rotation_euler = (R(4 - 8*w), 0, 0); P["chest"].rotation_euler = (R(3 - 7*w - 1.5*breath), 0, 0)
    P["head"].rotation_euler = (R(6 - 14*w), 0, R(4*w + 2*sway + 8*shake))   # indietro solo di 8 gradi: la fronte resta sotto la mano
    _arm_slerp(P, 'R', ARM_REST_R, SAD_BROW, w); _arm_slerp(P, 'L', ARM_REST, SAD_HIP, w)
    P["hair"].rotation_euler = (R(4 - 6*w), 0, 0)


def class_sad_in(t):
    P = _rest_feet()
    p = (t/(2*math.pi)) % 1.0
    shake = math.sin(2*math.pi*2*p/0.5) if p < 0.5 else 0.0        # «tsk tsk»: due scosse nella prima meta'
    w = _smooth((p - 0.5)/0.43)                                     # all'ultimo fotogramma e' gia' la posa del ciclo
    _diva(P, w, shake=shake)
    pin_feet(REST_FEET)


def class_sad(t):
    P = _rest_feet()
    a = t % (2*math.pi)
    _diva(P, 1.0, sway=math.sin(a), breath=(1 - math.cos(a))/2)
    pin_feet(REST_FEET)
