"""Ricetta della Veloce (classe di nemica): turnaround, zone di colore, palette, ciocche, elastico della coda.
Dopo blender_pipeline.py, su base_personaggio.blend salvato come veloce.blend:
    exec(open(os.path.join(BLEND_DIR, 'veloce_modello.py'), encoding='utf-8').read())
    make_class('body'); salvare; make_class('hair'); salvare; make_class('extras'); salvare
"""
exec(open(os.path.join(BLEND_DIR, 'classi_modello.py'), encoding='utf-8-sig').read())

CLASS_NAME = 'enemy_fast'
GIRL_CONCEPT = os.path.normpath(os.path.join(BLEND_DIR, '../../Assets/ConceptArt/Enemies/enemy_fast_turnaround.png'))
# Biondo dorato, top e slip rossi con strisce bianche; pelle come le altre nemiche.
PALETTES = {'Hair': ['#7a4a10', '#c98f22', '#f6c445', '#fde08a'],
            'Suit': ['#5e1414', '#9c2323', '#d02c2a', '#ef6a5a'],
            'Suit2': ['#8a8790', '#c9c6cf', '#f2f0f2', '#ffffff']}
BODY_VOLUMES = (0.06, 0.035)             # fisico slanciato ma con curve leggibili a 64 px
LEG_SLIM = 0.85                          # gambe meno larghe di fronte/retro: a 64 px sembravano piu' larghe dei fianchi
HAIR_FALL_SCALE = -0.5                   # nella caduta la coda alta vola indietro (sopra il perno dell'osso 'hair')
HAIR_BEHIND = 0.5                        # chioma dietro il piano delle guance: di profilo il viso resta scoperto
STRAND_SCALE, STRAND_STRETCH, STRAND_DEPTH = 0.16, 9.0, 0.009
PART_COLOR = '#c98f22'
# Ciocche ai lati del viso (dx dal centro del fronte, riga, larghezza in px del concept)
FRONT_HAIR_PATHS = [[(-5, 190, 1), (-35, 205, 12), (-65, 235, 16), (-85, 275, 14), (-92, 320, 11), (-90, 360, 8), (-84, 392, 1)],
                    [(5, 190, 1), (35, 205, 12), (65, 235, 16), (85, 275, 14), (92, 320, 11), (90, 360, 8), (84, 392, 1)]]
# Spalline del top e strisce bianche di top e slip, misurate sul concept e larghe circa un pixel di sprite
SUIT_BANDS = [(3, 'front', 405, 452, 30, 0.25, 7), (3, 'back', 405, 462, 36, -0.3, 7),
              (4, 'front', 450, 480, 44, 0.1, 6), (4, 'back', 465, 495, 38, 0.0, 6),
              (4, 'front', 574, 600, 38, 0.6, 6), (4, 'back', 574, 602, 40, 0.5, 6)]
SCRUNCHIE_ROWS = 230     # sopra questa riga il rosso e' l'elastico della coda: conta come capelli (chioma piena)
SCRUNCHIE_FRONT, SCRUNCHIE_SIDE = (288, 158), (720, 163)    # centro dell'elastico: (colonna, riga) nel fronte e nel profilo


def girl_classify(c):
    r, g, b = c[..., 0], c[..., 1], c[..., 2]
    gr, br = g/np.maximum(r, 1e-3), b/np.maximum(r, 1e-3)
    red = (r > 0.45) & (gr < 0.35) & (br < 0.35)
    white = (r > 0.85) & (g > 0.85) & (b > 0.82)
    # biondo = verde alto rispetto al rosso; le iridi castane (verde basso) restano viso
    hair = (r > 0.6) & (((br < 0.36) & (gr > 0.6)) | (gr > 0.8)) & ~red & ~white
    skin = (r > 0.6) & ~hair & ~red & ~white & (gr > 0.5)
    rows = np.arange(c.shape[0])[:, None]
    hair |= red & (rows < SCRUNCHIE_ROWS)
    red &= rows >= SCRUNCHIE_ROWS
    return np.select([skin, hair, red, white], [1, 2, 3, 4], 0)


def build_scrunchie(cc, rig, head, major=0.05, minor=0.022, axis=(0, 0.45, 0.89), segments=(16, 6)):
    """elastico rosso alla base della coda: toro attorno all'asse della coda, legato alla testa"""
    old = bpy.data.objects.get('Scrunchie')
    if old: bpy.data.objects.remove(old, do_unlink=True)
    center = Vector(((SCRUNCHIE_FRONT[0]-cc.cf)/cc.K, (cc.cs-SCRUNCHIE_SIDE[0])/cc.K, (cc.foot-(SCRUNCHIE_FRONT[1]+SCRUNCHIE_SIDE[1])/2)/cc.K))
    w = Vector(axis).normalized(); u = w.orthogonal().normalized(); v = w.cross(u)
    verts, faces = [], []
    n1, n2 = segments
    for i in range(n1):
        a = 2*math.pi*i/n1; ring = u*math.cos(a) + v*math.sin(a)
        for j in range(n2):
            b = 2*math.pi*j/n2
            verts.append(center + ring*(major + minor*math.cos(b)) + w*(minor*math.sin(b)))
    for i in range(n1):
        for j in range(n2):
            faces.append((i*n2+j, i*n2+(j+1) % n2, ((i+1) % n1)*n2+(j+1) % n2, ((i+1) % n1)*n2+j))
    mesh = bpy.data.meshes.new('Scrunchie'); mesh.from_pydata([tuple(p) for p in verts], [], faces); mesh.update()
    ob = bpy.data.objects.new('Scrunchie', mesh); head.users_collection[0].objects.link(ob)
    mesh.materials.append(bpy.data.materials['Suit'])
    for f in mesh.polygons: f.use_smooth = True
    parent_to_bone(ob, rig, 'head')
    return [round(x, 4) for x in center]


# ---------- chioma a ciocche dal turnaround: coda alta e voluminosa che sale dall'elastico, poi ricade dietro; frangia e ciocche ai lati ----------
def fast_hair_spec(c, h, z_chin):
    cc = class_concept()
    root = Vector(((SCRUNCHIE_FRONT[0] - cc.cf)/cc.K, (cc.cs - SCRUNCHIE_SIDE[0])/cc.K, (cc.foot - (SCRUNCHIE_FRONT[1] + SCRUNCHIE_SIDE[1])/2)/cc.K))
    sc = 1.10; paths = []
    def scalp(ang, el):
        return Vector((h.x*sc*math.sin(el)*math.sin(ang), c.y + h.y*sc*math.sin(el)*math.cos(ang), c.z + h.z*sc*math.cos(el)))
    def radii(n, r0, taper_from=0.5):
        return [r0*(1.0 if i/(n - 1) < taper_from else max(0.25, 1 - (i/(n - 1) - taper_from)/(1 - taper_from)*0.8)) for i in range(n)]
    # coda: spline dal centro dell'elastico, su, indietro e giu' (profilo del concept: cima 0,2 sopra l'elastico, 0,43 dietro, punta 0,83 sotto)
    ctrl = [(0, 0, 0), (0, 0.10, 0.20), (0, 0.30, 0.15), (0, 0.42, -0.10), (0, 0.43, -0.45), (0, 0.38, -0.75), (0, 0.32, -0.88)]
    spine = catmull([tuple(root + Vector(q)) for q in ctrl], 34)
    tail_w = lambda t: min(1.0, max(0.0, (t - 0.06)/0.22))              # peso dell'osso 'hair': 0 all'elastico, 1 dopo il primo quarto
    M = 11
    for layer in (0, 1):
        for i in range(M):
            u = i/(M - 1)*2 - 1
            pts = []
            for k, p in enumerate(spine):
                t = k/(len(spine) - 1); belly = math.sin(math.pi*min(1.0, t*1.12))**0.8   # la coda si apre a meta' e si richiude in punta
                pts.append((p[0] + u*0.13*belly + 0.012*math.sin(2*math.pi*t*1.6 + i), p[1] + 0.03*abs(u)*belly + layer*0.045*belly, p[2]))
            paths.append({'pts': pts, 'r': radii(len(pts), 0.075 - 0.02*abs(u) - 0.01*layer, 0.62), 'hw': tail_w})
    # capelli tirati verso l'elastico: ciocche corte dal cranio (tutto attorno) che convergono sulla radice della coda
    for i in range(10):
        ang = 2*math.pi*i/10 + 0.3; start = scalp(ang, math.radians(78))
        pts = [tuple(start.lerp(root, (k/8)**0.9) + Vector((0, 0, 0.03*math.sin(math.pi*k/8)))) for k in range(9)]
        paths.append({'pts': pts, 'r': [0.04]*len(pts)})
    # frangia a ciocche appuntite, spazzata verso la guancia sinistra di chi guarda (destra del personaggio), e ciocche davanti alle orecchie
    for j in range(4):
        pts = [tuple(scalp(math.pi - 0.18*j - 0.55*k/7, math.radians(26 + 40*k/7 + 5*j))) for k in range(8)]
        ps = Vector(pts[-1]); ps_end = Vector((ps.x - 0.06, ps.y - 0.03, c.z + 0.02 - 0.03*j))
        for k in range(1, 8): pts.append(tuple(ps.lerp(ps_end, k/7)))
        paths.append({'pts': pts, 'r': radii(len(pts), 0.04, 0.4)})
    for s in (-1, 1):
        pts = [tuple(scalp(s*math.radians(100), math.radians(48 + 6*k))) for k in range(8)]
        ps = Vector(pts[-1])
        for k in range(1, 12):
            t = k/11; pts.append((s*(abs(ps.x) + 0.005*t), ps.y - 0.02*t, ps.z - (ps.z - (z_chin - 0.02))*t))
        paths.append({'pts': pts, 'r': radii(len(pts), 0.036, 0.6)})
    return {'cap': {'scale': 1.10, 'front': 0.12, 'back': -0.55}, 'paths': paths, 'sides': 6}


HAIR_LOCKS = fast_hair_spec


def class_extras(cc, rig, body, head):
    root = build_scrunchie(cc, rig, head)
    if HAIR_LOCKS: return {'scrunchie': root}     # i pesi della coda li da' la chioma a ciocche (funzione 'hw' dei percorsi della coda)
    # la coda oscilla con l'osso 'hair' (frusta nell'attacco), legata alla testa vicino all'elastico
    return {'scrunchie': root, 'tail_vertices': weight_tail(rig, root)}


# ---------- attacco (flirt): bacio lanciato con la mano, rimbalzo, coda che frusta ----------
ATTACK_TIME = 0.7        # secondi tra due attacchi (Files/enemy_classes.csv): un ciclo di flirt per attacco
CLASS_FLIRT_FRAMES = 8
CLASS_KISS_FRAME = 4           # fotogramma in cui il braccio e' disteso verso il ragazzo (bacio lanciato)
# Braccio destro: (fase 0..1, upper_arm X, Z, forearm X); tra due chiavi interpolazione morbida. Angoli cercati
# a griglia sulla posizione di hand.R: mano davanti al marcatore Mouth (errore 1 cm), poi braccio teso in avanti
# all'altezza della bocca (il bacio parte dalle labbra, non dal petto)
KISS_KEYS = [(0.0, -10, 8, -30), (0.25, -80, 30, -100), (0.375, -82, 30, -98), (0.5, -100, -10, -10),
             (0.625, -98, -10, -12), (1.0, -10, 8, -30)]


def kiss_arm(p):
    for (p0, *a), (p1, *b) in zip(KISS_KEYS, KISS_KEYS[1:]):
        if p0 <= p <= p1:
            u = (p - p0)/(p1 - p0); u = u*u*(3 - 2*u)
            return [x + (y - x)*u for x, y in zip(a, b)]
    return KISS_KEYS[-1][1:]


def class_flirt(t):
    global REST_FEET
    P = pb()
    if REST_FEET is None:
        clear_pose(); bpy.context.view_layer.update()
        REST_FEET = {s: P["foot."+s].head.copy() for s in "LR"}
    p = (t/(2*math.pi)) % 1.0
    reach = max(0.0, 1 - abs(p - 0.55)/0.2)            # quanto il busto accompagna il bacio
    # un solo piegamento breve mentre porta la mano alla bocca (carica il bacio), poi gambe dritte: niente mezzo squat
    bounce = math.sin(math.pi*p/0.375) if p < 0.375 else 0.0
    P["hips"].location = (0.025*math.sin(2*math.pi*p), -0.04*bounce, 0)
    P["hips"].rotation_euler = (R(3), R(6*math.sin(2*math.pi*p)), R(-4*math.sin(2*math.pi*p)))
    P["spine"].rotation_euler = (R(4 + 6*reach), 0, R(3*math.sin(2*math.pi*p)))
    P["chest"].rotation_euler = (R(2 + 4*reach), R(-5*reach), 0)
    P["head"].rotation_euler = (R(-4 + 6*reach), R(4*reach), R(-8*(1 - reach)*math.sin(math.pi*min(1, p/0.4))))
    pin_feet(REST_FEET)
    ux, uz, fx = kiss_arm(p)
    P["upper_arm.R"].rotation_euler = (R(ux), 0, R(uz)); P["forearm.R"].rotation_euler = (R(fx), 0, 0)
    # braccio sinistro rilassato e appena aperto, gomito poco piegato (come nell'illustrazione di flirt): la mano sul
    # fianco della nemica base, su questo corpo sottile, piegava il gomito in modo innaturale
    P["upper_arm.L"].rotation_euler = (R(-6 - 3*bounce), 0, R(-16)); P["forearm.L"].rotation_euler = (R(-20 - 6*bounce), 0, 0)
    # coda in ritardo sul busto: angoli piccoli, il perno dell'osso 'hair' e' sulla nuca
    P["hair"].rotation_euler = (R(-6 - 8*reach), R(12*math.sin(2*math.pi*p - 1.2)), 0)


# ---------- caduta (sconfitta): sfinita, mani sulle ginocchia, in ginocchio e poi lunga a pancia in giu' ----------
# Vale da ferma e in corsa (nessuno slancio: una caduta da corsa non avrebbe senso se muore mentre attacca).
def class_fall_frames():
    """8 pose chiave (12 FPS, l'ultima resta a terra); ogni posa e' appoggiata sulla sabbia da settle().
    A pancia in giu' coscia appena in avanti (X negativo, verso la sabbia) e stinchi quasi dritti: con le cosce indietro
    e le ginocchia piegate restava "a U" con i piedi per aria; braccia lungo i fianchi, leggibili a 64 px"""
    return [
        {'hips': (4, 0, 0), 'spine': (10, 0, 0), 'chest': (5, 0, 0), 'head': (-22, 0, 0), **legs(-15, 3, 25), **arms(-15, 10, -30), 'hair': (-8, 0, 0)},  # si piega, sfinita, guarda avanti
        {'hips': (8, 0, 0), 'spine': (20, 0, 0), 'chest': (6, 0, 0), 'head': (-32, 0, 0), **legs(-30, 4, 50), **arms(-45, 5, -20)},                     # mani sulle ginocchia, ansima
        {'hips': (5, 0, 0), 'spine': (10, 0, 0), 'head': (-24, 0, 0), **legs(0, 6, 95), **arms(-30, 5, -20)},                                           # in ginocchio
        {'hips': (12, 0, 0), 'spine': (22, 0, 0), 'chest': (8, 0, 0), 'head': (-10, 0, 0), **legs(5, 6, 100), **arms(-10, 0, -10)},                    # si accascia
        {'hips': (45, 0, 0), 'spine': (12, 0, 0), 'head': (-14, 0, 0), **legs(4, 6, 70), **arms(-60, 10, -30), 'forward': 0.05},                        # cade in avanti, mani avanti
        {'hips': (75, 0, 0), 'spine': (4, 0, 0), 'head': (-16, 25, 0), **legs(0, 7, 30), **arms(-50, 12, -25), 'forward': 0.1},                        # sta per toccare
        {'hips': (88, 0, 0), 'head': (-14, 55, 0), **legs(-3, 8, 12), **arms(-15, 5, -15), 'hair': (-25, 0, 0), 'forward': 0.1, 'lift': 0.02},          # tonfo, la coda ricade lungo la schiena (con +20 usciva dalla cella)
        {'hips': (89, 0, 0), 'head': (-12, 60, 0), **legs(-3, 8, 6), **arms(5, -5, -10), 'hair': (-25, 0, 0), 'forward': 0.1},                         # distesa, braccia lungo i fianchi
    ]


# pose di reazione (blush, sad)
exec(open(os.path.join(BLEND_DIR, 'veloce_animazioni.py'), encoding='utf-8').read())
