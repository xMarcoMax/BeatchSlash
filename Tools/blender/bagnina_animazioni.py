"""Pose della Bagnina (caricato in fondo a bagnina_modello.py).
Due attacchi: da vicino `flirt` (si accarezza il seno con le mani, facendole salire e scendere) e da lontano `kiss` (due baci di fila,
con le stesse pose dei primi due baci della boss: prima un braccio, poi l'altro; cuoricini ai fotogrammi KISS_RELEASE).
Camminata, idle, rossore e tristezza sono quelli della base."""

ATTACK_TIME = 2.0        # secondi tra due attacchi (Files/enemy_classes.csv): un ciclo di flirt (o di kiss) per attacco
CLASS_FLIRT_FRAMES = 16
CLASS_KISS_FRAME = 8     # fotogramma della carezza in cui parte il danno
KISS_FRAMES, KISS_FPS = 25, 10     # due baci e una pausa di circa 0,8 s (l'Influencer riposa circa 0,4 s): 2,5 secondi (Files/enemy_classes.csv, attack_time della Bagnina a distanza)
KISS_RELEASE = (5, 14)             # fotogrammi dei due cuoricini
FLIRT_ARM_CONTOUR_MIN_SIN = 0.0    # contorno interno delle braccia in tutte le viste: i gesti sul petto lo richiedono

# pose delle braccia: (omero X, Y, Z, avambraccio X, Y, Z) in gradi, come la boss (Z: lato destro positivo verso l'esterno)
ARM_R = {'rest': (-6, 0, 8, -20, 0, 0), 'bust': (-50, -30, 45, -120, 0, -40), 'bust_hi': (-56, -30, 45, -128, 0, -34), 'bust_lo': (-44, -30, 45, -112, 0, -46)}
ARM_L = {'rest': (-6, 0, -8, -20, 0, 0)}
for _k in ('bust', 'bust_hi', 'bust_lo'):
    ARM_L[_k] = tuple(-v if i in (1, 2, 4, 5) else v for i, v in enumerate(ARM_R[_k]))      # specchio del destro


def _mix(a, b, u):
    return tuple(x + (y - x)*u for x, y in zip(a, b))


def _smooth(u):
    return u*u*(3 - 2*u)


def _keys(keys, f):
    for (f0, v0), (f1, v1) in zip(keys, keys[1:]):
        if f0 <= f <= f1:
            u = _smooth((f - f0)/(f1 - f0)) if f1 > f0 else 0.0
            return _mix(v0, v1, u) if isinstance(v0, tuple) else v0 + (v1 - v0)*u
    return keys[-1][1]


def _arm(side, pose):
    P = pb(); ua, fa = pose[:3], pose[3:]
    P['upper_arm.' + side].rotation_euler = tuple(R(v) for v in ua); P['forearm.' + side].rotation_euler = tuple(R(v) for v in fa)


def _feet():
    global REST_FEET
    P = pb()
    if REST_FEET is None:
        clear_pose(); bpy.context.view_layer.update()
        REST_FEET = {s: P['foot.' + s].head.copy() for s in 'LR'}
    return REST_FEET


def class_pose_reset():
    return None


def class_flirt(t):
    """da vicino: le due mani sul seno, che salgono e scendono lentamente; peso su una gamba, sguardo da sotto le ciglia"""
    P = pb(); p = (t/(2*math.pi)) % 1.0; s = math.sin(2*math.pi*p); feet = _feet()
    P['hips'].location = (0.03 + 0.012*s, -0.012, 0)
    P['hips'].rotation_euler = (R(2), 0, R(-7 + 2*s))
    P['spine'].rotation_euler = (R(4), 0, R(5)); P['chest'].rotation_euler = (R(2), 0, R(3))
    P['head'].rotation_euler = (R(-3), 0, R(-6))
    P['thigh.L'].rotation_euler = (R(-4), 0, R(-5)); P['thigh.R'].rotation_euler = (R(-2), 0, R(7))
    P['shin.L'].rotation_euler = (R(16), 0, 0); P['shin.R'].rotation_euler = (R(10), 0, 0)
    pin_feet(feet)
    u = 0.5 - 0.5*math.cos(2*math.pi*p)                  # 0 = mani in basso, 1 = in alto
    _arm('R', _mix(ARM_R['bust_lo'], ARM_R['bust_hi'], u)); _arm('L', _mix(ARM_L['bust_lo'], ARM_L['bust_hi'], u))
    P['hair'].rotation_euler = (R(4 + 2*s), R(4*s), 0)


def _mirror(pose):
    return tuple(-v if i in (1, 2, 4, 5) else v for i, v in enumerate(pose))


# Bacio a distanza (enemy_lifeguard_flirt_kiss.png). Corpo come i primi due baci della boss (prima versione, approvata): il busto ruota
# (`_KISS_YAW`, gradi) e la testa contro-ruota, gambe quasi tese, piccolo spostamento del bacino; tempi dei due baci e braccia a riposo
# invariati. Unica differenza: il braccio che manda il bacio passa dalla bocca e si distende in avanti all'altezza del petto con il gomito
# appena piegato (`ARM_BLOW_R`, cercato a griglia sulla mano; +20 gradi di apertura orizzontale (Y) perche' il braccio resti visibile da dietro e dai lati), non di lato come la boss. Il sinistro e' lo specchio del destro.
# Dal fotogramma 18 pausa a riposo in movimento: l'idle, raccordato al corpo del bacio con una dissolvenza di posa (`_kiss_weight`) in entrata e in uscita.
_KISS_YAW = [(0, 0), (1, 14), (2, 22), (3, 22), (4, 8), (5, -2), (6, -16), (7, -24), (9, -24), (10, -12), (11, -6), (12, 0), (13, 8), (14, 4), (18, 0), (KISS_FRAMES, 0)]
ARM_MOUTH_R = (-70, 30, 45, -110, 0, 20)
ARM_BLOW_R = (-85, 20, -10, -50, 0, 30)
ARM_MOUTH_L, ARM_BLOW_L = _mirror(ARM_MOUTH_R), _mirror(ARM_BLOW_R)
_KISS_R = [(0, ARM_R['rest']), (2, ARM_MOUTH_R), (3, ARM_MOUTH_R), (5, _mix(ARM_MOUTH_R, ARM_BLOW_R, 0.5)), (7, ARM_BLOW_R), (8, ARM_BLOW_R),
           (10, ARM_R['rest']), (KISS_FRAMES, ARM_R['rest'])]
_KISS_L = [(0, ARM_L['rest']), (8, ARM_L['rest']), (10, ARM_MOUTH_L), (12, _mix(ARM_MOUTH_L, ARM_BLOW_L, 0.5)), (14, ARM_BLOW_L), (15, ARM_BLOW_L),
           (17, ARM_L['rest']), (KISS_FRAMES, ARM_L['rest'])]


def _kiss_weight(f):
    """1 durante i due baci (0-17), scende a 0 al fotogramma 21 (idle puro) e risale a 1 al fotogramma 25 (= 0): il ciclo si chiude senza salti"""
    c = lambda u: _smooth(max(0.0, min(1.0, u)))
    return min(1.0, 1.0 - c((f - 17)/4.0) + c((f - 21)/4.0))


def _kiss_body(f):
    P = pb(); feet = _feet(); yaw = _keys(_KISS_YAW, f)
    P['hips'].location = (0.02*math.sin(2*math.pi*f/9.0) if f < 18 else 0.0, -0.006, 0)
    P['hips'].rotation_euler = (R(2), 0, 0)
    P['spine'].rotation_euler = (R(1), R(0.4*yaw), 0); P['chest'].rotation_euler = (R(1), R(0.6*yaw), 0)
    P['head'].rotation_euler = (R(-2), R(-yaw), 0)
    P['thigh.L'].rotation_euler = (R(-1), 0, 0); P['thigh.R'].rotation_euler = (R(-5), 0, R(2))
    P['shin.L'].rotation_euler = (R(2), 0, 0); P['shin.R'].rotation_euler = (R(8), 0, 0)
    pin_feet(feet)
    _arm('R', _keys(_KISS_R, f)); _arm('L', _keys(_KISS_L, f))
    P['hair'].rotation_euler = (R(5 + 2*math.sin(2*math.pi*f/KISS_FRAMES)), 0, R(-0.2*yaw))


def class_kiss(t):
    """da lontano: due baci di fila (prima con il braccio destro, poi con il sinistro), cuoricini ai fotogrammi KISS_RELEASE, poi una breve
    pausa in movimento (idle) fino alla fine del ciclo"""
    f = (t/(2*math.pi) % 1.0)*KISS_FRAMES; w = _kiss_weight(f)
    clear_pose(); _kiss_body(f)
    if w >= 1.0:
        return
    snap = {b.name: (b.location.copy(), b.rotation_euler.copy()) for b in pb()}
    clear_pose(); idle(2*math.pi*2*f/KISS_FRAMES)               # due respiri nel ciclo: si richiude senza salti
    for b in pb():
        loc, rot = snap[b.name]
        b.location = tuple(w*a + (1 - w)*c for a, c in zip(loc, b.location))
        b.rotation_euler = tuple(w*a + (1 - w)*c for a, c in zip(rot, b.rotation_euler))


CLASS_EXTRA_GROUPS = [('kiss', class_kiss, KISS_FRAMES, KISS_FPS, True)]


# ---------- morte (come quella della boss: 20 fotogrammi a 15 FPS): colpita, le cedono le ginocchia, in ginocchio, si abbandona sul fianco ----------
# Il fischietto le scivola via dal collo mentre e' ancora in piedi (fotogramma 2) e la tracolla si slaccia mentre si abbassa (fotogramma 4):
# cadono verticalmente davanti a lei, rimbalzano e restano sulla sabbia, come la tiara della boss. Poi lei cade sul fianco destro.
# La mano destra resta sul petto fino al crollo (un braccio che si estende e torna sembrava che slacciasse lei la tracolla, che invece cede da sola).
class_dead_fps = 15
FALL_KEYS_FRAMES = 20
exec(open(os.path.join(BLEND_DIR, 'arm_search.py'), encoding='utf-8').read())     # search_pose


def _arms(r=None, l=None):
    d = {}
    if r: d['upper_arm.R'], d['forearm.R'] = r[:3], r[3:]
    if l: d['upper_arm.L'], d['forearm.L'] = l[:3], l[3:]
    return d


_BUOY_L = (-20, 0, 20, 0, 0, -40)        # la mano sinistra va al salvagente mentre la tracolla cede (angoli cercati sulla mano)
_LOST_L = (-30, 0, -10, -25, 0, 0)       # l'ha perso: il braccio cade lungo il corpo
_FALL_POSES = [
    (0, {'pin': True, 'hips': (0, 0, 0), 'spine': (0, 0, 0), 'chest': (0, 0, 0), 'head': (0, 0, 0),
         'thigh.L': (-1, 0, 0), 'thigh.R': (-5, 0, 2), 'shin.L': (2, 0, 0), 'shin.R': (8, 0, 0), 'hair': (6, 0, 0),
         **_arms(ARM_R['bust'], _BUOY_L)}),
    (3, {'pin': True, 'drop': 0.03, 'hips': (-4, 0, 0), 'spine': (-8, 0, 0), 'chest': (-6, 0, 0), 'head': (-14, 0, 8),
         'thigh.L': (-6, 0, 0), 'thigh.R': (-8, 0, 2), 'shin.L': (14, 0, 0), 'shin.R': (14, 0, 0), 'hair': (14, 0, 4),
         **_arms(ARM_R['bust'], _BUOY_L)}),
    (6, {'pin': True, 'drop': 0.22, 'hips': (-6, 0, 0), 'spine': (-6, 0, 0), 'chest': (-6, 0, 0), 'head': (-16, 0, 10),
         'thigh.L': (-24, 0, 3), 'thigh.R': (-24, 0, -3), 'shin.L': (60, 0, 0), 'shin.R': (60, 0, 0), 'hair': (18, 0, 6),
         **_arms(ARM_R['bust'], _LOST_L)}),
    (9, {'hips': (0, 0, 0), 'spine': (-8, 0, 0), 'chest': (-8, 0, 0), 'head': (-18, 0, 8),
         'thigh.L': (0, 0, 3), 'thigh.R': (0, 0, -3), 'shin.L': (100, 0, 0), 'shin.R': (100, 0, 0), 'foot.L': (40, 0, 0), 'foot.R': (40, 0, 0),
         'hair': (10, 0, 0), **_arms(ARM_R['bust'], _LOST_L)}),
    (12, {'hips': (-6, 0, 38), 'spine': (-4, 0, 6), 'chest': (-4, 0, 6), 'head': (-10, 0, 14),
          'thigh.L': (-14, 0, 4), 'thigh.R': (-14, 0, -4), 'shin.L': (95, 0, 0), 'shin.R': (95, 0, 0), 'foot.L': (30, 0, 0), 'foot.R': (30, 0, 0),
          'hair': (18, 0, 10), **_arms(ARM_R['bust'], _LOST_L)}),
    (14, {'hips': (-8, 0, 70), 'spine': (-4, 0, 8), 'chest': (-4, 0, 8), 'head': (-8, 0, 14), 'lift': 0.02,
          'thigh.L': (-30, 0, 4), 'thigh.R': (-22, 0, 6), 'shin.L': (85, 0, 0), 'shin.R': (80, 0, 0), 'foot.L': (20, 0, 0), 'foot.R': (20, 0, 0),
          'hair': (20, 0, 18), 'extra': ('leg.L', 'leg.R', 'arm'), **_arms((-45, 0, 15, -8, 0, 0), (-20, 0, -30, -20, 0, 0))}),
    (17, {'hips': (-4, 0, 86), 'spine': (-2, 0, 8), 'chest': (-2, 0, 8), 'head': (-6, 0, 10),
          'thigh.L': (-50, 0, 0), 'thigh.R': (-34, 0, 8), 'shin.L': (75, 0, 0), 'shin.R': (62, 0, 0), 'foot.L': (10, 0, 0), 'foot.R': (10, 0, 0),
          'hair': (20, 0, 22), 'extra': ('leg.L', 'leg.R', 'arm'), **_arms((-80, 0, 12, -5, 0, 0), (-6, 0, -14, -20, 0, 0))}),
    (19, {'hips': (-4, 0, 88), 'spine': (-2, 0, 8), 'chest': (-2, 0, 8), 'head': (-6, 0, 10),
          'thigh.L': (-50, 0, 0), 'thigh.R': (-34, 0, 8), 'shin.L': (75, 0, 0), 'shin.R': (62, 0, 0), 'foot.L': (10, 0, 0), 'foot.R': (10, 0, 0),
          'hair': (20, 0, 24), 'extra': ('leg.L', 'leg.R', 'arm'), **_arms((-80, 0, 12, -5, 0, 0), (-6, 0, -14, -20, 0, 0))}),
]


def _blend_pose(a, b, u):
    out = {}
    for k in set(a) | set(b):
        va, vb = a.get(k), b.get(k)
        if k == 'extra': out[k] = vb if (u >= 0.5 and vb is not None) else (va if va is not None else vb)
        elif k == 'pin': out[k] = bool(va and vb) if (va is not None and vb is not None) else bool(va)
        elif va is None or vb is None: out[k] = va if vb is None else vb
        elif isinstance(va, tuple): out[k] = tuple(x + (y - x)*u for x, y in zip(va, vb))
        else: out[k] = va + (vb - va)*u
    return out


def class_fall_frames():
    """20 pose (una per fotogramma): interpolazione morbida tra le pose chiave; i piedi restano fermi (IK) finche' entrambe le chiavi li vogliono"""
    frames = []
    for i in range(FALL_KEYS_FRAMES):
        (f0, a), (f1, b) = next(((p, q) for p, q in zip(_FALL_POSES, _FALL_POSES[1:]) if p[0] <= i <= q[0]), (_FALL_POSES[-2], _FALL_POSES[-1]))
        u = _smooth((i - f0)/(f1 - f0)) if f1 > f0 else 1.0
        f = _blend_pose(a, b, u)
        if not f.get('pin'): f.pop('drop', None)
        frames.append(f)
    return frames


# ---------- appoggio a terra: gambe e braccio inferiore toccano davvero la sabbia (come la boss) ----------
GROUND_Z = 0.05          # quota dei punti di contatto (centro di ginocchio, caviglia, gomito e mano) sopra la sabbia


def _apply(rig, name, axis, deg):
    e = list(rig.pose.bones[name].rotation_euler); e[axis] = math.radians(deg); rig.pose.bones[name].rotation_euler = e


def _ground_leg(rig, side):
    P = rig.pose.bones; bpy.context.view_layer.update()
    knee = rig.matrix_world @ P['shin.' + side].head; ankle = rig.matrix_world @ P['shin.' + side].tail
    cur = {'x': math.degrees(P['thigh.' + side].rotation_euler.x), 'z': math.degrees(P['thigh.' + side].rotation_euler.z), 's': math.degrees(P['shin.' + side].rotation_euler.x)}
    grid = [('thigh.' + side, 0, [cur['x'] + d for d in (-40, -30, -20, -10, 0, 10, 20, 30)]), ('thigh.' + side, 2, [cur['z'] + d for d in (-30, -15, 0, 15, 30)]),
            ('shin.' + side, 0, [max(0, cur['s'] + d) for d in (-40, -30, -20, -10, 0, 10, 20)])]
    best = search_pose(rig, 'shin.' + side, (ankle.x, ankle.y, GROUND_Z), grid, point='tail', limit=1,
                       also=[('shin.' + side, 'head', (knee.x, knee.y, GROUND_Z + 0.03), 1.0)])[0][1]
    for (name, axis), deg in best.items(): _apply(rig, name, axis, deg)


def _ground_one_arm(rig, side):
    P = rig.pose.bones; bpy.context.view_layer.update()
    hand = rig.matrix_world @ P['forearm.' + side].tail; elbow = rig.matrix_world @ P['forearm.' + side].head
    ua = P['upper_arm.' + side].rotation_euler; fa = P['forearm.' + side].rotation_euler
    grid = [('upper_arm.' + side, 0, [math.degrees(ua.x) + d for d in (-60, -40, -20, 0, 20, 40)]), ('upper_arm.' + side, 2, [math.degrees(ua.z) + d for d in (-45, -30, -15, 0, 15, 30, 45)]),
            ('forearm.' + side, 0, [math.degrees(fa.x) + d for d in (-60, -40, -20, 0, 20, 40)])]
    best = search_pose(rig, 'forearm.' + side, (hand.x, hand.y, GROUND_Z), grid, point='tail', limit=1,
                       also=[('forearm.' + side, 'head', (elbow.x, elbow.y, GROUND_Z + 0.04), 1.0)])[0][1]
    for (name, axis), deg in best.items(): _apply(rig, name, axis, deg)


def _ground_arm(rig):
    P = rig.pose.bones; bpy.context.view_layer.update()
    for side in sorted('LR', key=lambda s: (rig.matrix_world @ P['forearm.' + s].tail).z):    # prima il piu' basso
        _ground_one_arm(rig, side)


# ---------- accessori che cadono: fischietto con catenina; tracolla con salvagente (un solo blocco rigido) ----------
exec(open(os.path.join(BLEND_DIR, 'detachable_props.py'), encoding='utf-8').read())
SAND_Z = 0.01                 # quota della sabbia nello spazio di Root (punto piu' basso dell'accessorio a terra)
# per gruppo: oggetti, fotogramma del distacco, atterraggio (x, y) nello spazio di Root, chiavi (fotogramma, (u, h, 0), rotazione in gradi attorno al centro):
# u = quota del percorso orizzontale verso l'atterraggio, h = distanza da terra in frazione di quella di partenza (primo impatto h = 0, poi un piccolo rimbalzo)
FALL_PROPS = {
    'whistle': dict(names=('Whistle', 'WhistleChain'), detach=2, land=(-0.12, -0.45),
                    keys=[(2, (0, 1, 0), (0, 0, 0)), (3, (0.06, 0.97, 0), (-20, 0, 5)), (4, (0.15, 0.85, 0), (-50, 0, 15)), (5, (0.28, 0.62, 0), (-90, 0, 25)),
                          (6, (0.42, 0.33, 0), (-130, 0, 35)), (7, (0.55, 0.0, 0), (-160, 0, 45)), (8, (0.75, 0.05, 0), (-200, 0, 55)),
                          (9, (0.9, 0.0, 0), (-220, 0, 60)), (10, (1, 0.0, 0), (-230, 0, 62))]),
    'buoy': dict(names=('Strap', 'Buoy'), detach=4, land=(0.45, -0.50),
                 keys=[(4, (0, 1, 0), (0, 0, 0)), (5, (0.10, 0.92, 0), (10, 0, 5)), (6, (0.25, 0.72, 0), (30, 0, 12)), (7, (0.45, 0.40, 0), (55, 0, 20)),
                       (8, (0.65, 0.0, 0), (80, 0, 28)), (9, (0.80, 0.10, 0), (88, 0, 32)), (10, (0.90, 0.0, 0), (90, 0, 34)),
                       (11, (0.97, 0.03, 0), (90, 0, 35)), (12, (1, 0.0, 0), (90, 0, 35))]),
}
_PROPS = {}


def _props_home():
    if 'home' not in _PROPS:
        _PROPS['home'] = remember_parenting([n for g in FALL_PROPS.values() for n in g['names']])
    return _PROPS['home']


def class_pose_reset():
    """prima di ogni posa: fischietto, tracolla e salvagente tornano al loro osso"""
    reattach(_props_home())


def class_fall_extra(i):
    """dopo la posa del fotogramma i: gambe e braccio inferiore appoggiati alla sabbia (secondo 'extra' della posa) e gli accessori che cadono"""
    limbs = class_fall_frames()[i].get('extra') or ()
    rig = bpy.data.objects['Rig']
    for side in 'LR':
        if 'leg.' + side in limbs: _ground_leg(rig, side)
    if 'arm' in limbs: _ground_arm(rig)
    if limbs: settle(class_fall_frames()[i].get('lift', 0.0))          # il bacino si riappoggia dopo aver spostato gli arti
    root = bpy.data.objects['Root']
    if i == 0: _PROPS.pop('start', None)
    for key, g in FALL_PROPS.items():
        names, det = g['names'], g['detach']
        if i < det: continue
        if i == det:
            _PROPS.setdefault('start', {})[key] = (matrices_in_space(names, root), centre_in_space(names, root), lowest_z(names, root))
            continue
        start, c0, low0 = _PROPS['start'][key]
        (u, h, _), rot = fall_keys(g['keys'], i)
        lx, ly = g['land']
        place(names, start, root, c0, (u*(lx - c0.x), u*(ly - c0.y), 0.0), rot, min_z=SAND_Z + h*(low0 - SAND_Z))


# ---------- pose di reazione: rossore (blush) e tristezza (sad) ----------
# Angoli (upper_arm X, Z; forearm X, Z) cercati con arm_search.py:search_pose sulla posa del corpo (errore 0,2-1 cm);
# interpolazioni fra pose del braccio sul percorso di rotazione piu' breve (quaternioni, pose_keys.slerp_euler).
exec(open(os.path.join(os.path.expanduser('~'), '.agent-knowledge', 'game-tools', 'scripts', 'blender', 'pose_keys.py'),
          encoding='utf-8').read().split("if __name__")[0])


def _arm4(P, side, a, b=None, u=0.0):
    b = b or a
    for bone, ea, eb in (('upper_arm.', (a[0], 0, a[1]), (b[0], 0, b[1])), ('forearm.', (a[2], 0, a[3]), (b[2], 0, b[3]))):
        P[bone + side].rotation_euler = tuple(R(v) for v in slerp_euler(ea, eb, u))


# blush: imbarazzo con un velo d'orgoglio; le due mani torcono la punta della treccia davanti al petto (lato destro),
# gomiti al corpo, testa inclinata in basso, ogni tanto uno sguardo altrove
class_blush_frames, class_blush_fps = 16, 8
BRAID_R = (-30, -70, -110, -40)       # mano destra sulla treccia (1 cm)
BRAID_L = (-100, -90, -40, 20)        # mano sinistra sulla treccia, poco piu' in basso (0,7 cm)


def class_blush(t):
    P = pb(); p = (t/(2*math.pi)) % 1.0; s = math.sin(2*math.pi*p); feet = _feet()
    twist = math.sin(2*math.pi*2*p)                                   # due torsioni della treccia per ciclo
    away = math.sin(math.pi*_smooth(min(1.0, max(0.0, (p - 0.55)/0.3))))   # uno sguardo altrove nella seconda meta'
    P['hips'].location = (0.02 + 0.006*s, -0.015, 0)
    P['hips'].rotation_euler = (R(2), 0, R(-5 + s))
    P['spine'].rotation_euler = (R(4), 0, 0); P['chest'].rotation_euler = (R(3), 0, 0)             # spalle raccolte
    P['head'].rotation_euler = (R(6 - 2*away), 0, R(-8 + 9*away))
    P['thigh.L'].rotation_euler = (R(-4), 0, R(-2)); P['thigh.R'].rotation_euler = (R(-6), 0, R(3))   # ginocchia vicine
    P['shin.L'].rotation_euler = (R(12), 0, 0); P['shin.R'].rotation_euler = (R(16), 0, 0)
    pin_feet(feet)
    _arm4(P, 'R', (BRAID_R[0], BRAID_R[1], BRAID_R[2], BRAID_R[3] + 12*twist))
    _arm4(P, 'L', (BRAID_L[0], BRAID_L[1], BRAID_L[2], BRAID_L[3] - 12*twist))
    P['hair'].rotation_euler = (R(3), R(2*s), 0)


# sad: in piedi, spalle cadenti, guarda il fischietto e ci gioca con entrambe le mani come girandosi i pollici
# (indicazione dell'utente): le mani salgono e scendono in controfase attorno al fischietto, che tenuto fra le mani si
# solleva e si porta avanti (blocco rigido, la catenina resta al collo) e si inclina appena; un sospiro per ciclo
class_sad_frames, class_sad_fps = 16, 8
FIDDLE_R = ((-60, 70, -105, 50), (-63, 65, -125, 80))      # mano destra su e giu' (0,4 e 0,6 cm)
FIDDLE_L = ((-60, -60, -70, 100), (-57, -45, -45, 90))     # mano sinistra su e giu' (0,2 e 0,7 cm)
WHISTLE_HELD = (0.0, -0.05, 0.02)     # il fischietto tenuto: 5 cm avanti e 2 cm su rispetto al petto (~1 pixel: la catenina resta attaccata)


def _hold_whistle(tilt_deg):
    from mathutils import Matrix
    bpy.context.view_layer.update()
    for name in ('Whistle',):
        ob = bpy.data.objects[name]
        M = ob.matrix_world.copy(); c = M.translation.copy()
        rot = Matrix.Translation(c) @ Matrix.Rotation(R(tilt_deg), 4, 'X') @ Matrix.Translation(-c)
        ob.matrix_world = Matrix.Translation(Vector(WHISTLE_HELD)) @ rot @ M


def class_sad(t):
    P = pb(); p = (t/(2*math.pi)) % 1.0; feet = _feet()
    a = 2*math.pi*2*p                                   # due giri dei pollici per ciclo
    sigh = math.sin(math.pi*_smooth(min(1.0, max(0.0, (p - 0.6)/0.35))))
    P['hips'].location = (0.02, -0.015, 0)
    P['hips'].rotation_euler = (R(2), 0, R(-4))
    P['spine'].rotation_euler = (R(5), 0, 0); P['chest'].rotation_euler = (R(5 - 3*sigh), 0, 0)
    P['head'].rotation_euler = (R(10 - 2*sigh), 0, R(-5))       # china verso il fischietto, il viso resta visibile dall'alto
    P['thigh.L'].rotation_euler = (R(-4), 0, R(-5)); P['thigh.R'].rotation_euler = (R(-2), 0, R(7))
    P['shin.L'].rotation_euler = (R(14), 0, 0); P['shin.R'].rotation_euler = (R(8), 0, 0)
    pin_feet(feet)
    _arm4(P, 'R', FIDDLE_R[0], FIDDLE_R[1], (1 - math.sin(a))/2)
    _arm4(P, 'L', FIDDLE_L[0], FIDDLE_L[1], (1 + math.sin(a))/2)
    P['hair'].rotation_euler = (R(4 - sigh), 0, 0)
    _hold_whistle(8*math.cos(a))
