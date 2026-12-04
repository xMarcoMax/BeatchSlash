"""Pose della Surfista (caricato in fondo a surfista_modello.py).
Stati della tavola (oggetto 'Board', figlio di Root, piazzata a ogni posa da class_pose_post):
  'carry' sotto il braccio destro, in orizzontale, naso avanti (camminata, idle);
  'plant' piantata in verticale nella sabbia a destra del corpo, coda a terra e naso in alto (flirt, blush, sad);
  'between' a meta' tra le due (gruppo plant: la tavola passa dalla mano alla sabbia);
  'fall' si ribalta verso l'esterno e resta distesa sulla sabbia (morte).
Gruppi: walk, flirt (ciclo d'attacco: si appoggia alla tavola, poi si volta e fa lo squat), plant (una volta, all'arrivo),
idle, dead, blush, sad."""
from mathutils import Matrix, Vector, Quaternion

ATTACK_TIME = 3.6        # secondi tra due attacchi (Files/enemy_classes.csv): un ciclo di flirt per attacco
CLASS_FLIRT_FRAMES = 36
CLASS_KISS_FRAME = 12    # fotogramma dell'attacco: la mano sul seno, in discesa
CLASS_PLANT_FRAMES = 10
FLIRT_ARM_CONTOUR_MIN_SIN = -1

# tavola in mano: il braccio destro scende lungo il fianco, la mano regge il bordo inferiore a meta' tavola
CARRY_ARM = {'upper_arm.R': (-6, 0, 4), 'forearm.R': (-16, 0, 6)}
CARRY_TILT = -24                          # gradi attorno all'asse lungo: la faccia della tavola guarda un po' verso l'esterno
CARRY_OFFSET = (-0.03, -0.03, -0.115)    # dal polso al centro della tavola (spazio mondo, a riposo): la mano sta SOPRA la tavola, cosi' si vede che la regge
PLANT_AT = (-0.37, -0.14)                 # x, y del piede della tavola piantata (spazio Root)
PLANT_SINK = 0.03                         # quanto la coda affonda nella sabbia
_HOLD = {}
_BOARD = {'mode': 'plant', 'p': 0.0}


def _hand_matrix():
    rig = bpy.data.objects['Rig']; bpy.context.view_layer.update()
    return rig.matrix_world @ rig.pose.bones['hand.R'].matrix


def _carry_target():
    """matrice mondo della tavola portata, con il braccio nella posa CARRY_ARM a riposo"""
    P = pb(); saved = {b.name: (b.rotation_euler.copy(), b.location.copy()) for b in P}
    clear_pose()
    for name, ang in CARRY_ARM.items(): P[name].rotation_euler = tuple(R(v) for v in ang)
    hand = _hand_matrix()
    c = hand.translation + Vector(CARRY_OFFSET)
    M = Matrix.Translation(c) @ Matrix.Rotation(R(CARRY_TILT), 4, 'Y')
    for name, (rot, loc) in saved.items(): P[name].rotation_euler, P[name].location = rot, loc
    return hand, M


def _hold():
    if 'm' not in _HOLD:
        hand, M = _carry_target(); _HOLD['m'] = hand.inverted() @ M
    return _HOLD['m']


def _planted():
    """matrice mondo della tavola in piedi: asse lungo in alto (naso su), faccia verso il davanti (-y)"""
    L = BOARD_LENGTH/2
    rot = Matrix(((-1, 0, 0), (0, 0, -1), (0, -1, 0))).transposed().to_4x4()     # colonne = immagini di x, y, z locali
    return Matrix.Translation((PLANT_AT[0], PLANT_AT[1], L - PLANT_SINK)) @ rot


def _fallen(tip, bounce=0.0):
    """tavola ribaltata verso l'esterno (-x) di `tip` gradi attorno al piede, poi distesa sulla sabbia"""
    pivot = Vector((PLANT_AT[0], PLANT_AT[1], 0.0))
    M = Matrix.Translation(pivot) @ Matrix.Rotation(-R(tip), 4, 'Y') @ Matrix.Translation(-pivot) @ _planted()
    lay = max(0.0, (tip - 80)/10) if tip > 80 else 0.0
    M.translation.z += BOARD_THICK*0.4*min(1.0, lay) + bounce
    return M


def _lerp_matrix(A, B, u):
    qa, qb = A.to_quaternion(), B.to_quaternion()
    return Matrix.Translation(A.translation.lerp(B.translation, u)) @ qa.slerp(qb, u).to_matrix().to_4x4()


def place_board():
    board = bpy.data.objects.get('Board')
    if board is None: return
    mode, p = _BOARD['mode'], _BOARD['p']
    if mode == 'carry':
        M = _hand_matrix() @ _hold()
    elif mode == 'plant':
        M = _planted()
    elif mode == 'between':           # dalla mano alla sabbia: sale in avanti e si pianta
        A, B = _hand_matrix() @ _hold(), _planted()
        M = _lerp_matrix(A, B, p*p*(3 - 2*p)); M.translation.z += 0.18*math.sin(math.pi*p)
    else:                             # 'fall'
        M = _fallen(p*90.0)
    board.matrix_world = M


def class_pose_reset():
    rig = bpy.data.objects['Rig']; rig.rotation_euler = (0, 0, 0)
    _BOARD['mode'], _BOARD['p'] = 'plant', 0.0


def class_pose_post():
    place_board()


def _carry_arm():
    P = pb()
    for name, ang in CARRY_ARM.items(): P[name].rotation_euler = tuple(R(v) for v in ang)


def class_walk(t):
    """passo della base; il braccio destro regge la tavola (non oscilla), il sinistro cammina"""
    walk_e(t); _carry_arm(); _BOARD['mode'] = 'carry'


def class_idle(t):
    idle(t); _carry_arm(); _BOARD['mode'] = 'carry'


# ---------- attacco: appoggiata alla tavola piantata (A), poi di spalle in uno squat profondo (B) ----------
LEAN_ARM = {'upper_arm.R': (20, 0, 15), 'forearm.R': (-100, 0, -30)}      # avambraccio destro appoggiato in cima alla tavola (cercato sulla mesh)
HAIR_ARM = lambda a: {'upper_arm.L': (-10, 0, -(100 + 12*a)), 'forearm.L': (0, 0, -(85 + 10*a))}     # mano sinistra tra i capelli
SQUAT_DROP, SQUAT_BACK = 0.30, -0.13      # bacino giu' e indietro nello squat (y locale = alto, z = avanti)


def _smooth(x):
    x = max(0.0, min(1.0, x)); return x*x*(3 - 2*x)


def _set(P, bone, rot): P[bone].rotation_euler = tuple(R(v) for v in rot)


# angoli della mano sinistra (omero X, Z; avambraccio X, Z) cercati con la posa dell'immagine addosso, per i punti del corpo lungo cui si accarezza
# (chiavi: capelli, guancia, collo, seno, vita, fianco, coscia); compilati da STROKE_KEYS dopo la ricerca
STROKE_KEYS = [(-10, -112, 0, -97), (-50, -100, -30, -100), (-75, -40, -110, 0), (-60, -40, -120, -60), (-10, 0, -130, -60), (15, 15, -70, 10), (0, 25, -20, -10)]


def lean_pose(P, p):
    """posa dell'immagine: appoggiata alla tavola con l'avambraccio destro, peso su una gamba (l'altra piegata indietro), bacino che
    ondeggia piano, schiena inarcata, testa inclinata. Restituisce l'ondeggiamento s."""
    s = math.sin(2*math.pi*p*2)
    P["hips"].location = (0.03 + 0.02*s, -0.02, 0)
    P["hips"].rotation_euler = (R(2), R(6*s), R(-10 + 3*s))
    P["spine"].rotation_euler = (R(-3), R(-5*s), R(10)); P["chest"].rotation_euler = (R(-2), R(-3*s), R(5))
    P["head"].rotation_euler = (R(-3), 0, R(-8 + 3*math.sin(2*math.pi*p*2 + 0.8)))
    # gamba d'appoggio (sinistra) ferma, la destra piegata indietro con il piede sollevato, come nell'immagine
    pin_feet({'L': REST_FEET['L'], 'R': REST_FEET['R'] + Vector((0.03, 0.14, 0.09))})
    for bone, ang in LEAN_ARM.items(): _set(P, bone, ang)
    return s


def stroke_arm(u):
    """mano sinistra lungo STROKE_KEYS: u in 0..1 percorre capelli -> coscia, interpolazione morbida tra le chiavi"""
    n = len(STROKE_KEYS) - 1; k = min(int(u*n), n - 1); f = u*n - k; f = f*f*(3 - 2*f)
    a, b = STROKE_KEYS[k], STROKE_KEYS[k + 1]
    ux, uz, fx, fz = [a[i] + (b[i] - a[i])*f for i in range(4)]
    return {'upper_arm.L': (ux, 0, uz), 'forearm.L': (fx, 0, fz)}


def class_flirt(t):
    """ciclo d'attacco (36 fotogrammi, 10 FPS, 3,6 s) nella posa dell'immagine: la mano sinistra parte dai capelli, scende lenta sul
    viso, sul collo, sul seno, sul fianco e sulla coscia e risale; l'avambraccio destro resta appoggiato alla tavola. Il danno cade
    sul seno in discesa (fotogramma 12)."""
    global REST_FEET
    P = pb(); rig = bpy.data.objects['Rig']
    if REST_FEET is None:
        clear_pose(); rig.rotation_euler = (0, 0, 0); bpy.context.view_layer.update()
        REST_FEET = {s: P["foot."+s].head.copy() for s in "LR"}
    p = (t/(2*math.pi)) % 1.0
    s = lean_pose(P, p)
    # percorso su e giu': pausa breve ai capelli, discesa 0.08-0.50, pausa alla coscia, risalita 0.58-0.92
    if p < 0.08: u = 0.0
    elif p < 0.50: u = _smooth((p - 0.08)/0.42)
    elif p < 0.58: u = 1.0
    elif p < 0.92: u = 1.0 - _smooth((p - 0.58)/0.34)
    else: u = 0.0
    for bone, ang in stroke_arm(u).items(): _set(P, bone, ang)
    P["hair"].rotation_euler = (R(5 + 2*s), R(6*s), 0)
    _BOARD['mode'] = 'plant'; place_board()          # il gruppo non passa da _with_reset: piazza da solo la tavola


def class_plant(t):
    """all'arrivo: la tavola passa dalla mano alla sabbia e il braccio si porta sulla tavola; una volta sola"""
    global REST_FEET
    P = pb(); p = min(1.0, (t/(2*math.pi))*CLASS_PLANT_FRAMES/(CLASS_PLANT_FRAMES - 1))
    if REST_FEET is None:
        clear_pose(); bpy.context.view_layer.update()
        REST_FEET = {s: P["foot."+s].head.copy() for s in "LR"}
    u = _smooth(p)
    idle(0.0)
    P["hips"].location = (0.03*u, -0.02*u, 0); P["hips"].rotation_euler = (R(2*u), 0, R(-9*u))
    P["spine"].rotation_euler = (R(4*u), 0, R(10*u)); P["chest"].rotation_euler = (R(2*u), 0, R(4*u))
    for sd, g in (("L", -1), ("R", 1)):
        P["thigh."+sd].rotation_euler = (R(-4*u), 0, R(g*u)); P["shin."+sd].rotation_euler = (R(18*u), 0, 0)
    pin_feet(REST_FEET)
    for bone in CARRY_ARM:
        c, l = CARRY_ARM[bone], LEAN_ARM[bone]
        _set(P, bone, tuple(c[i] + (l[i] - c[i])*u for i in range(3)))
    for bone, ang in HAIR_ARM(0.5).items():
        x, y, z = ang; _set(P, bone, (-10 + (x + 10)*u, 0, z*u))
    _BOARD['mode'], _BOARD['p'] = 'between', p


# ---------- morte: perde l'equilibrio come su una tavola, bracci a mulinello, e cade di lato nella sabbia (dal lato opposto alla tavola) ----------
def class_fall_frames():
    """8 pose chiave (12 FPS, l'ultima resta a terra): in assetto da surf, calma, con le braccia aperte per tenere l'equilibrio; un
    leggero ondeggiamento, poi si inclina e cade sul fianco sinistro (la tavola cade dall'altra parte) restando distesa con un braccio
    sopra la testa. Niente mulinello veloce delle braccia: sembrava da pazza."""
    bal = lambda z: {'upper_arm.L': (-8 + 0.6*z, 0, -z), 'upper_arm.R': (-8 + 0.6*z, 0, z), 'forearm.L': (-12, 0, 0), 'forearm.R': (-12, 0, 0)}
    return [
        {'spine': (4, 0, 0), 'head': (-8, 0, 0), **legs(-28, 14, 56), **bal(65), 'pin': True, 'drop': 0.08},                         # assetto da surf
        {'spine': (4, 0, -4), 'head': (-8, 0, 0), 'hips': (0, 0, -3), **legs(-32, 16, 64), **bal(72), 'pin': True, 'drop': 0.10},   # ondeggia appena
        {'spine': (3, 0, -10), 'head': (-9, 0, 0), 'hips': (0, 0, -12), **legs(-30, 16, 60), **bal(80), 'pin': True, 'drop': 0.10}, # perde l'equilibrio
        {'spine': (2, 0, -16), 'head': (-10, 0, 0), 'hips': (0, 0, -34), **legs(-22, 14, 40), **bal(86)},                           # si inclina e cade
        {'spine': (2, 0, -10), 'head': (-12, 0, 0), 'hips': (-10, 0, -62), **legs(-20, 12, 50), **bal(80)},
        {'spine': (0, 0, -6), 'head': (-10, 0, 0), 'hips': (-14, 0, -84), **legs(-26, 8, 60), **bal(60)},                           # tocca la sabbia sul fianco
        {'head': (-8, 0, 0), 'hips': (-14, 0, -88), 'thigh.L': (-40, 0, -6), 'shin.L': (70, 0, 0), 'thigh.R': (-30, 0, 8), 'shin.R': (50, 0, 0),
         'upper_arm.L': (-10, 0, -20), 'forearm.L': (-30, 0, 0), 'upper_arm.R': (-150, 0, 12), 'forearm.R': (-20, 0, 0), 'lift': 0.012},   # rimbalzo
        {'head': (-6, 0, 0), 'hips': (-14, 0, -89), 'thigh.L': (-44, 0, -6), 'shin.L': (76, 0, 0), 'thigh.R': (-34, 0, 8), 'shin.R': (56, 0, 0),
         'upper_arm.L': (-10, 0, -20), 'forearm.L': (-30, 0, 0), 'upper_arm.R': (-150, 0, 12), 'forearm.R': (-20, 0, 0)},                 # distesa, un braccio sopra la testa
    ]


def class_fall_extra(i):
    _BOARD['mode'], _BOARD['p'] = 'fall', min(1.0, i/5)       # la tavola tocca la sabbia al sesto fotogramma


CLASS_EXTRA_GROUPS = [('plant', class_plant, CLASS_PLANT_FRAMES, 12, False)]
