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
CARRY_TILT = -90                          # gradi attorno all'asse lungo: portata sotto il braccio appoggiata sul bordo, faccia (con la striscia)
                                          # verso l'esterno e punta in avanti, come si porta una tavola; di piatto come un vassoio non aveva senso
                                          # e di lato si vedeva di taglio (utente)
CARRY_OFFSET = (-0.03, -0.03, -0.17)     # dal polso al centro della tavola (spazio mondo, a riposo): la mano regge il bordo superiore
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


def _carry_matrix():
    """tavola portata: segue la posizione della mano ma non la sua rotazione (orientamento fisso CARRY_TILT): seguendo la
    rotazione, i piccoli movimenti del braccio nell'idle la facevano allungare e accorciare di qualche pixel di lato"""
    M = _hand_matrix() @ _hold()
    return Matrix.Translation(M.translation) @ Matrix.Rotation(R(CARRY_TILT), 4, 'Y')


def _planted():
    """matrice mondo della tavola in piedi: asse lungo in alto (naso su), faccia verso il davanti (-y)"""
    L = BOARD_LENGTH/2
    rot = Matrix(((-1, 0, 0), (0, 0, -1), (0, -1, 0))).transposed().to_4x4()     # colonne = immagini di x, y, z locali
    return Matrix.Translation((PLANT_AT[0], PLANT_AT[1], L - PLANT_SINK)) @ rot


FALL_DIR = (-0.5, 0.866)   # la tavola si ribalta indietro e verso l'esterno (x, y del suolo), separata da lei che cade sul fianco sinistro
FALL_SLIDE, FALL_SLIDE_MID = 0.25, 0.15   # intanto il piede della tavola scivola verso di lei: cosi' la punta resta nella cella in ogni vista (0 pixel sul
                           # bordo). Dritta all'indietro da sud restava nascosta dietro le gambe; verso l'interno le finiva sotto il corpo


def _fallen(tip, bounce=0.0):
    """tavola ribaltata di `tip` gradi attorno al piede verso FALL_DIR, poi distesa sulla sabbia"""
    k = min(1.0, tip/90.0)
    sl = FALL_SLIDE*k + FALL_SLIDE_MID*math.sin(math.pi*k)   # piu' scivolamento a meta' caduta, dove la tavola sporge di piu' in diagonale
    pivot = Vector((PLANT_AT[0] + sl, PLANT_AT[1], 0.0))
    axis = Vector((-FALL_DIR[1], FALL_DIR[0], 0.0)).normalized()        # z x direzione: la cima va verso FALL_DIR
    M = (Matrix.Translation(pivot) @ Matrix.Rotation(R(tip), 4, axis) @ Matrix.Translation(-pivot)
         @ Matrix.Translation((sl, 0, 0)) @ _planted())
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
        M = _carry_matrix()
    elif mode == 'plant':
        M = _planted()
    elif mode == 'between':           # dalla mano alla sabbia: sale in avanti e si pianta
        A, B = _carry_matrix(), _planted()
        M = _lerp_matrix(A, B, p*p*(3 - 2*p)); M.translation.z += 0.18*math.sin(math.pi*p)
    else:                             # 'fall'
        M = _fallen(p*90.0)
    board.matrix_world = M


def class_pose_reset():
    _FACE['covered'] = False
    rig = bpy.data.objects['Rig']; rig.rotation_euler = (0, 0, 0); rig.location = (0, 0, 0)   # la sad la volta e la sposta verso la tavola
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
# mano destra che regge il bordo interno della tavola all'altezza del petto (cercata con search_pose, 0,9 cm): con la tavola lunga
# 1,45 (fino alla bocca) l'avambraccio non puo' piu' appoggiarsi sulla cima, che arrivava alla vita con la tavola da 0,98
LEAN_ARM = {'upper_arm.R': (-20, 0, -40), 'forearm.R': (-150, 0, -20)}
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
    return _fall_right_arm([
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
    ])


FACE_R = ((-140, 0, -20), (-10, 0, -20))  # braccio destro che passa sopra la testa e ricade sul viso (mano 8 cm davanti agli occhi, 2 cm)
FACE_FALL = {3: 0.3, 4: 0.6, 5: 0.9, 6: 1.0, 7: 1.0}   # quanto il braccio destro e' gia' passato dall'equilibrio al viso
FACE_COVERED_FROM = 6      # da questo fotogramma della caduta il braccio copre il viso: niente occhi timbrati (vedi install_expressions)
_FACE = {'covered': False}


def _fall_right_arm(frames):
    """il braccio destro passa dall'equilibrio (alzato di lato) al viso mentre cade, sul percorso di rotazione piu' breve: alzato
    verso il cielo, dall'alto si accorciava e spariva dietro la testa (utente)"""
    for i, u in FACE_FALL.items():
        f = frames[i]
        ua0 = f.get('upper_arm.R', frames[2]['upper_arm.R']); fa0 = f.get('forearm.R', frames[2]['forearm.R'])
        if i >= 6: ua0, fa0 = frames[5]['upper_arm.R'], frames[5]['forearm.R']
        f['upper_arm.R'] = tuple(slerp_euler(ua0, FACE_R[0], u)); f['forearm.R'] = tuple(slerp_euler(fa0, FACE_R[1], u))
    return frames


def class_fall_extra(i):
    _FACE['covered'] = i >= FACE_COVERED_FROM
    _BOARD['mode'], _BOARD['p'] = 'fall', min(1.0, i/5)       # la tavola tocca la sabbia al sesto fotogramma


CLASS_EXTRA_GROUPS = [('plant', class_plant, CLASS_PLANT_FRAMES, 16, False), ('sad_in', lambda t: class_sad_in(t), 16, 12, False)]
CLASS_CONTOUR_GROUPS = ('flirt', 'plant', 'sad_in', 'sad')    # stesso contorno delle braccia nei due gruppi della sconfitta


# ---------- pose di reazione: rossore (blush) e tristezza (sad) con la tavola piantata alla sua destra (PLANT_AT) ----------
# L'immagine del blush ha la tavola alla sua sinistra: qui e' specchiata, perche' in gioco la tavola piantata (flirt, plant) sta a
# destra e passando da un'animazione all'altra salterebbe di lato. Angoli cercati con arm_search.py:search_pose (0,7-1,4 cm);
# interpolazioni del braccio sul percorso di rotazione piu' breve (pose_keys.slerp_euler).
exec(open(os.path.join(os.path.expanduser('~'), '.agent-knowledge', 'game-tools', 'scripts', 'blender', 'pose_keys.py'),
          encoding='utf-8').read().split("if __name__")[0])


def _arm4(P, side, a, b=None, u=0.0):
    b = b or a
    for bone, ea, eb in (('upper_arm.', (a[0], 0, a[1]), (b[0], 0, b[1])), ('forearm.', (a[2], 0, a[3]), (b[2], 0, b[3]))):
        P[bone + side].rotation_euler = tuple(R(v) for v in slerp_euler(ea, eb, u))


def _feet():
    global REST_FEET
    P = pb()
    if REST_FEET is None:
        rig = bpy.data.objects['Rig']; clear_pose(); rig.rotation_euler = (0, 0, 0); rig.location = (0, 0, 0)
        bpy.context.view_layer.update()
        REST_FEET = {s: P["foot."+s].head.copy() for s in "LR"}
    return P


# blush: la tavola le fa da schermo sul lato destro, la mano destra la regge; con la sinistra si mette dietro l'orecchio una ciocca
# bagnata (sale, ricade, ripete lento); sguardo di lato, sorriso imbarazzato, spalle che si alzano appena, peso da una gamba all'altra
class_blush_frames, class_blush_fps = 16, 8
BLUSH_GRIP = (0, -30, -140, 0)                                 # mano destra sul bordo interno della tavola (1,2 cm)
BLUSH_EAR = ((-120, 0, -70, -80), (-120, 10, -80, -40))        # mano sinistra all'orecchio, la ciocca dietro (1,4 e 1,6 cm)


def class_blush(t):
    P = _feet(); p = (t/(2*math.pi)) % 1.0; s = math.sin(2*math.pi*p)
    tuck = (1 - math.cos(2*math.pi*p))/2
    P["hips"].location = (-0.02 + 0.012*s, -0.012, 0)
    P["hips"].rotation_euler = (R(2), 0, R(3*s))
    P["spine"].rotation_euler = (R(2), 0, R(-4)); P["chest"].rotation_euler = (R(-2 - 2*tuck), 0, 0)    # spalle che si alzano
    P["head"].rotation_euler = (R(4), 0, R(-8 + 2*s))
    pin_feet(REST_FEET)
    _arm4(P, 'R', BLUSH_GRIP)
    _arm4(P, 'L', BLUSH_EAR[0], BLUSH_EAR[1], tuck)
    P["hair"].rotation_euler = (R(4), R(2*s), 0)
    _BOARD['mode'] = 'plant'


# sad: voltata verso la tavola piantata (rotazione dell'oggetto Rig, come per voltarsi sul posto), un passo indietro, busto chino e
# fronte appoggiata al bordo della tavola (3 cm), il braccio sinistro la abbraccia sulla faccia davanti, il destro pende; respiro
# lento e capelli bagnati in avanti. In gioco la direzione e' fissa (di profilo a destra): logica nella Fase 2 del piano.
class_sad_frames, class_sad_fps = 12, 6
SAD_STEP_BACK = 0.20       # distanza dalla tavola: piu' vicina la fronte passava sopra la cima
SAD_BOW = (20, 16, 10)     # spine, chest, head X
SAD_HUG_L = (-120, 40, -10, 20)       # braccio sinistro attorno alla tavola (0,75 cm)
SAD_STROKE_L = (-105, 45, -15, 10)    # la mano scende di 13 cm sulla faccia della tavola: la accarezza per consolarsi (0,7 cm)


def class_sad(t):
    P = _feet(); p = (t/(2*math.pi)) % 1.0; b = (1 - math.cos(2*math.pi*p))/2
    rig = bpy.data.objects['Rig']
    c = Vector((PLANT_AT[0], -0.10)); d = c.normalized()
    rig.rotation_euler = (0, 0, -math.atan2(-d.x, -d.y))          # il davanti (-y) verso la tavola
    rig.location = (-d.x*SAD_STEP_BACK, -d.y*SAD_STEP_BACK, 0)
    sp, ch, hd = SAD_BOW
    P["spine"].rotation_euler = (R(sp + 1.5*b), 0, 0); P["chest"].rotation_euler = (R(ch - 2*b), 0, 0)   # respiro lento
    P["head"].rotation_euler = (R(hd), 0, 0)
    pin_feet(REST_FEET)
    stroke = (1 - math.cos(2*math.pi*2*p))/2                      # due carezze per ciclo (indicazione dell'utente: piu' viva)
    _arm4(P, 'L', SAD_HUG_L, SAD_STROKE_L, stroke)
    _arm4(P, 'R', (-(sp + ch) + 6, 4, -8, 0))                     # il braccio destro pende verso la sabbia
    P["hair"].rotation_euler = (R(8 + b), 0, 0)                   # capelli bagnati in avanti
    _BOARD['mode'] = 'plant'


# sad_in (una volta, 16 fotogrammi a 12 FPS; in gioco lose_anim = sad_in, lose_hold_anim = sad, direzione fissa lose_dir = up):
# fotogrammi 0-9 la pianta come in `plant` (se l'aveva gia' piantata la riprende di colpo: il primo fotogramma ha la tavola in
# mano), poi si volta verso la tavola, fa un passo indietro e appoggia la fronte: fusione di posa dall'ultima posa di `plant` alla
# prima della `sad` (ossa sul percorso di rotazione piu' breve, slerp_euler). Vista da `up` pianta la tavola di spalle e, voltandosi
# a destra, finisce di profilo verso destra come nell'immagine.
SAD_IN_PLANT = 10


def _snap(fn, t):
    rig = bpy.data.objects['Rig']; P = pb()
    clear_pose(); rig.rotation_euler = (0, 0, 0); rig.location = (0, 0, 0)
    fn(t)
    return ({b.name: (tuple(math.degrees(v) for v in b.rotation_euler), tuple(b.location)) for b in P},
            tuple(rig.rotation_euler), tuple(rig.location))


def class_sad_in(t):
    f = round((t/(2*math.pi))*16) % 16
    if f < SAD_IN_PLANT:
        return class_plant(2*math.pi*f/SAD_IN_PLANT)
    u = _smooth((f - (SAD_IN_PLANT - 1))/(16 - SAD_IN_PLANT))
    a_bones, a_rot, a_loc = _snap(class_plant, 2*math.pi*(SAD_IN_PLANT - 1)/SAD_IN_PLANT)
    b_bones, b_rot, b_loc = _snap(class_sad, 0.0)
    rig = bpy.data.objects['Rig']; P = pb()
    for name, (ra, la) in a_bones.items():
        rb, lb = b_bones[name]
        P[name].rotation_euler = tuple(R(v) for v in slerp_euler(ra, rb, u))
        P[name].location = tuple(x + (y - x)*u for x, y in zip(la, lb))
    rig.rotation_euler = tuple(x + (y - x)*u for x, y in zip(a_rot, b_rot))
    rig.location = tuple(x + (y - x)*u for x, y in zip(a_loc, b_loc))
    _BOARD['mode'], _BOARD['p'] = 'plant', 0.0


def install_expressions():
    """avvolge stamp_face (l'ultima versione, dopo nemica_pipeline.py; classi_pipeline.py la chiama in fondo): quando il braccio destro
    ricade sul viso nella caduta, gli occhi non si timbrano. Il braccio e' pelle sulla pelle del viso: con gli occhi disegnati sopra,
    a 64 px sembrava un viso scoperto e il braccio spariva (utente)"""
    global stamp_face, _stamp_face_cover_base
    if globals().get('_stamp_face_cover_base') is None:
        _stamp_face_cover_base = stamp_face
        def stamp_face(rgb, alpha, cam, size):
            return [] if _FACE['covered'] else _stamp_face_cover_base(rgb, alpha, cam, size)
        globals()['stamp_face'] = stamp_face
