"""Morte della boss Miss Spiaggia: svenimento da diva. Caricato in fondo a boss_animazioni.py (stesso namespace).

Sequenza (20 fotogrammi, 12 FPS, una volta, l'ultimo resta a terra): colpita porta il dorso della mano alla fronte e l'altra al petto,
la tiara le scivola via, rimbalza sulla sabbia e rotola accanto a lei; le cedono le ginocchia, cade in ginocchio, si abbandona
all'indietro con le braccia aperte e resta a terra su un fianco del bacino, con un ginocchio piegato in su da pin-up; solleva la testa e
manda un ultimo bacio al ragazzo con la mano destra (cuoricino al fotogramma DEAD_KISS_FRAME).
Pose chiave: dizionari {osso: (x, y, z)} come class_fall_frames della ricetta; interpolate in 20 fotogrammi.
"""
FALL_KEYS_FRAMES = 20
exec(open(os.path.join(BLEND_DIR, 'arm_search.py'), encoding='utf-8').read())     # search_pose


def _arms(r=None, l=None):
    """dizionario delle ossa delle braccia da pose (omero X, Y, Z, avambraccio X, Y, Z)"""
    d = {}
    if r: d['upper_arm.R'], d['forearm.R'] = r[:3], r[3:]
    if l: d['upper_arm.L'], d['forearm.L'] = l[:3], l[3:]
    return d


_BROW_L = (-160, 0, 10, -40, 0, 20)       # dorso della mano sinistra alla tempia (cercato sulla mesh come nella caduta dell'Influencer)
_FALL_POSES = [
    # (fotogramma, posa)
    (0, {'pin': True, 'hips': (0, 0, 0), 'spine': (0, 0, 0), 'chest': (0, 0, 0), 'head': (0, 0, 0),
         'thigh.L': (-1, 0, 0), 'thigh.R': (-5, 0, 2), 'shin.L': (2, 0, 0), 'shin.R': (8, 0, 0), 'hair': (6, 0, 0),
         **_arms(ARM_R['hair'], ARM_L['glute_up'])}),
    (3, {'pin': True, 'drop': 0.03, 'hips': (-4, 0, 0), 'spine': (-8, 0, 0), 'chest': (-6, 0, 0), 'head': (-14, 0, 8),
         'thigh.L': (-6, 0, 0), 'thigh.R': (-8, 0, 2), 'shin.L': (14, 0, 0), 'shin.R': (14, 0, 0), 'hair': (14, 0, 4),
         **_arms(ARM_R['bust_r'], _BROW_L)}),
    (6, {'pin': True, 'drop': 0.22, 'hips': (-6, 0, 0), 'spine': (-6, 0, 0), 'chest': (-6, 0, 0), 'head': (-16, 0, 10),
         'thigh.L': (-24, 0, 3), 'thigh.R': (-24, 0, -3), 'shin.L': (60, 0, 0), 'shin.R': (60, 0, 0), 'hair': (18, 0, 6),
         **_arms((-20, 0, 50, -15, 0, 0), _BROW_L)}),
    (9, {'hips': (0, 0, 0), 'spine': (-8, 0, 0), 'chest': (-8, 0, 0), 'head': (-18, 0, 8),
         'thigh.L': (0, 0, 3), 'thigh.R': (0, 0, -3), 'shin.L': (100, 0, 0), 'shin.R': (100, 0, 0), 'foot.L': (40, 0, 0), 'foot.R': (40, 0, 0),
         'hair': (10, 0, 0), **_arms(ARM_R['bust_r'], _BROW_L)}),
    (12, {'hips': (-6, 0, 38), 'spine': (-4, 0, 6), 'chest': (-4, 0, 6), 'head': (-10, 0, 14),
          'thigh.L': (-14, 0, 4), 'thigh.R': (-14, 0, -4), 'shin.L': (95, 0, 0), 'shin.R': (95, 0, 0), 'foot.L': (30, 0, 0), 'foot.R': (30, 0, 0),
          'hair': (18, 0, 10), **_arms((-25, 0, 70, -10, 0, 0), _BROW_L)}),
    (14, {'hips': (-8, 0, 70), 'spine': (-4, 0, 8), 'chest': (-4, 0, 8), 'head': (-8, 0, 14), 'lift': 0.02,
          'thigh.L': (-30, 0, 4), 'thigh.R': (-22, 0, 6), 'shin.L': (85, 0, 0), 'shin.R': (80, 0, 0), 'foot.L': (20, 0, 0), 'foot.R': (20, 0, 0),
          'hair': (20, 0, 18), 'extra': ('leg.L', 'leg.R', 'arm'), **_arms((-20, 0, 30, -20, 0, 0), (-20, 0, -30, -20, 0, 0))}),
    (17, {'hips': (-4, 0, 86), 'spine': (-2, 0, 8), 'chest': (-2, 0, 8), 'head': (-6, 0, 10),
          'thigh.L': (-50, 0, 0), 'thigh.R': (-34, 0, 8), 'shin.L': (75, 0, 0), 'shin.R': (62, 0, 0), 'foot.L': (10, 0, 0), 'foot.R': (10, 0, 0),
          'hair': (20, 0, 22), 'extra': ('leg.L', 'leg.R', 'arm'), **_arms((-6, 0, 14, -20, 0, 0), (-6, 0, -14, -20, 0, 0))}),
    (19, {'hips': (-4, 0, 88), 'spine': (-2, 0, 8), 'chest': (-2, 0, 8), 'head': (-6, 0, 10),
          'thigh.L': (-50, 0, 0), 'thigh.R': (-34, 0, 8), 'shin.L': (75, 0, 0), 'shin.R': (62, 0, 0), 'foot.L': (10, 0, 0), 'foot.R': (10, 0, 0),
          'hair': (20, 0, 24), 'extra': ('leg.L', 'leg.R', 'arm'), **_arms((-6, 0, 14, -20, 0, 0), (-6, 0, -14, -20, 0, 0))}),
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


# ---------- tiara che scivola, rimbalza e rotola ----------
_TIARA = {}
# (fotogramma: centro nello spazio di Root (x, y, z o 'rest' + dz), rotazione in gradi attorno al centro)
_TIARA_FALL = {3: ((0.0, -0.10, 'rest', -0.03), (-15, 0, 0)), 4: ((0.05, -0.22, 'rest', -0.25), (-35, 0, 8)),
               5: ((0.12, -0.30, 'rest', -0.70), (-60, 0, 20)), 6: ((0.20, -0.34, 'rest', -1.20), (-85, 0, 30)),
               7: ((0.28, -0.34, 'rest', -1.75), (-100, 0, 38)), 8: ((0.35, -0.34, 0.03), (-85, 0, 45)),
               9: ((0.42, -0.34, 0.14), (-130, 0, 55)), 10: ((0.50, -0.32, 0.03), (-95, 0, 70)), 11: ((0.52, -0.30, 0.03), (-90, 0, 80))}


def _tiara_objs():
    return [bpy.data.objects[n] for n in ('Tiara', 'TiaraGems') if n in bpy.data.objects]


def _tiara_home():
    if not _TIARA:
        from mathutils import Vector
        objs = _tiara_objs()
        for o in objs: _TIARA[o.name] = (o.parent, o.parent_type, o.parent_bone, o.matrix_parent_inverse.copy(), o.matrix_basis.copy())
        pts = [Vector(v.co) for o in objs for v in o.data.vertices]
        _TIARA['center'] = sum(pts, Vector())/max(1, len(pts))
    return _TIARA


def tiara_attach():
    """la tiara torna sulla testa (legata all'osso come nel modello)"""
    home = _tiara_home()
    for o in _tiara_objs():
        parent, ptype, pbone, mpi, mb = home[o.name]
        o.parent = parent; o.parent_type = ptype; o.parent_bone = pbone; o.matrix_parent_inverse = mpi; o.matrix_basis = mb


def tiara_place(pos, euler_deg):
    """tiara staccata: figlia di Root (gira con le otto direzioni), centro in `pos` (spazio di Root) e ruotata attorno al centro"""
    from mathutils import Matrix, Euler
    home = _tiara_home(); c = home['center']; root = bpy.data.objects['Root']
    m = Matrix.Translation(pos) @ Euler(tuple(math.radians(a) for a in euler_deg)).to_matrix().to_4x4() @ Matrix.Translation(-c)
    for o in _tiara_objs():
        o.parent = root; o.parent_type = 'OBJECT'; o.matrix_parent_inverse = Matrix.Identity(4); o.matrix_basis = m


def class_pose_reset():
    if _tiara_objs(): tiara_attach()


def class_fall_extra(i):
    """dopo la posa del fotogramma i: la tiara scivola, cade, rimbalza e resta sulla sabbia"""
    from mathutils import Vector
    keys = [k for k in _TIARA_FALL if k <= i]
    if not keys: return
    (x, y, z, *dz), rot = _TIARA_FALL[max(keys)]
    c = _tiara_home()['center']
    tiara_place(Vector((x, y, (c.z + dz[0]) if z == 'rest' else z)), rot)


# ---------- appoggio a terra: gambe e braccio inferiore toccano davvero la sabbia ----------
GROUND_Z = 0.05          # quota dei punti di contatto (centro di ginocchio, caviglia, gomito e mano) sopra la sabbia


def _apply(rig, name, axis, deg):
    e = list(rig.pose.bones[name].rotation_euler); e[axis] = math.radians(deg); rig.pose.bones[name].rotation_euler = e


def _ground_leg(rig, side):
    """cerca cosce e stinco che portano ginocchio e caviglia alla quota della sabbia restando vicini a dove sono"""
    P = rig.pose.bones; bpy.context.view_layer.update()
    knee = rig.matrix_world @ P['shin.' + side].head; ankle = rig.matrix_world @ P['shin.' + side].tail
    cur = {'x': math.degrees(P['thigh.' + side].rotation_euler.x), 'z': math.degrees(P['thigh.' + side].rotation_euler.z), 's': math.degrees(P['shin.' + side].rotation_euler.x)}
    grid = [('thigh.' + side, 0, [cur['x'] + d for d in (-40, -30, -20, -10, 0, 10, 20, 30)]), ('thigh.' + side, 2, [cur['z'] + d for d in (-30, -15, 0, 15, 30)]),
            ('shin.' + side, 0, [max(0, cur['s'] + d) for d in (-40, -30, -20, -10, 0, 10, 20)])]
    best = search_pose(rig, 'shin.' + side, (ankle.x, ankle.y, GROUND_Z), grid, point='tail', limit=1,
                       also=[('shin.' + side, 'head', (knee.x, knee.y, GROUND_Z + 0.03), 1.0)])[0][1]
    for (name, axis), deg in best.items(): _apply(rig, name, axis, deg)


def _ground_arm(rig):
    """le braccia si distendono sulla sabbia (prima il piu' basso): mano e gomito alla quota del suolo"""
    P = rig.pose.bones; bpy.context.view_layer.update()
    for side in sorted('LR', key=lambda s: (rig.matrix_world @ P['forearm.' + s].tail).z):    # prima il piu' basso
        _ground_one_arm(rig, side)


def _ground_one_arm(rig, side):
    P = rig.pose.bones; bpy.context.view_layer.update()
    hand = rig.matrix_world @ P['forearm.' + side].tail; elbow = rig.matrix_world @ P['forearm.' + side].head
    ua = P['upper_arm.' + side].rotation_euler; fa = P['forearm.' + side].rotation_euler
    grid = [('upper_arm.' + side, 0, [math.degrees(ua.x) + d for d in (-60, -40, -20, 0, 20, 40)]), ('upper_arm.' + side, 2, [math.degrees(ua.z) + d for d in (-45, -30, -15, 0, 15, 30, 45)]),
            ('forearm.' + side, 0, [math.degrees(fa.x) + d for d in (-60, -40, -20, 0, 20, 40)])]
    best = search_pose(rig, 'forearm.' + side, (hand.x, hand.y, GROUND_Z), grid, point='tail', limit=1,
                       also=[('forearm.' + side, 'head', (elbow.x, elbow.y, GROUND_Z + 0.04), 1.0)])[0][1]
    for (name, axis), deg in best.items(): _apply(rig, name, axis, deg)


_class_fall_extra_tiara = class_fall_extra


def class_fall_extra(i):
    """dopo la posa del fotogramma i: gambe e braccio inferiore appoggiati alla sabbia (secondo 'extra' della posa) e la tiara che cade"""
    limbs = class_fall_frames()[i].get('extra') or ()
    rig = bpy.data.objects['Rig']
    for s in 'LR':
        if 'leg.' + s in limbs: _ground_leg(rig, s)
    if 'arm' in limbs: _ground_arm(rig)
    if limbs: settle(class_fall_frames()[i].get('lift', 0.0))          # il bacino si riappoggia dopo aver spostato gli arti
    _class_fall_extra_tiara(i)
