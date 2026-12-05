"""Ricetta dell'Influencer (classe di nemica): turnaround, zone di colore, palette, occhiali da sole e smartphone.
Dopo blender_pipeline.py, su nemica.blend salvato come influencer.blend:
    exec(open(os.path.join(BLEND_DIR, 'influencer_modello.py'), encoding='utf-8').read())
    make_class('body'); salvare; make_class('hair'); salvare; make_class('extras'); salvare
"""
exec(open(os.path.join(BLEND_DIR, 'classi_modello.py'), encoding='utf-8-sig').read())

CLASS_NAME = 'enemy_influencer'
GIRL_CONCEPT = os.path.normpath(os.path.join(BLEND_DIR, '../../Assets/ConceptArt/Enemies/enemy_influencer_turnaround.png'))
# Biondo miele, bikini bianco con finiture dorate (secondo colore del costume); pelle come le altre nemiche.
# capelli piu' gialli e con meno blu della pelle (#faaf72): con toni miele vicini alla pelle la chioma si confondeva col corpo
PALETTES = {'Hair': ['#8a5a14', '#d4952e', '#f2c04e', '#fde39a'],
            'Suit': ['#8a8790', '#c9c6cf', '#f2f0f2', '#ffffff'],
            'Suit2': ['#7a4a08', '#c08214', '#eeb42a', '#fbe08a'],
            'Phone': ['#6a1638', '#b82566', '#ec4b92', '#f7a0c8'],
            'Lens': ['#141014', '#231a20', '#33272e', '#4a3a42'],
            'Frame': ['#8f8a9c', '#cfcad8', '#f2f0f6', '#ffffff']}
# Corpo della nemica base (nemica.blend), piu' formoso: dalle sagome del concept, coperte dalla chioma sulle spalle,
# usciva con spalle enormi e seno piatto. I volumi si sommano a quelli gia' presenti nella base.
FROM_BASE_MODEL = True
BODY_VOLUMES = (0.04, 0.06)        # in piu' della base: seno e glutei ben pronunciati come nel concept (volumi gaussiani morbidi)
HAIR_BEHIND = 0.4
STRAND_SCALE, STRAND_STRETCH, STRAND_DEPTH = 0.12, 5.0, 0.012     # onde morbide e lucide
PART_COLOR = '#c98e3c'
# Ciocche che incorniciano il viso (dx dal centro del fronte, riga, larghezza in px del concept)
# Ciuffo laterale del concept: dalla riga a destra del centro attraversa la fronte e scende sulla guancia sinistra;
# a destra le ciocche cadono dietro l'orecchio (dx dal centro del fronte, riga, larghezza in px del concept)
FRONT_HAIR_PATHS = [[(12, 186, 4), (-10, 191, 22), (-40, 206, 26), (-65, 226, 26), (-85, 252, 22), (-100, 288, 16), (-110, 330, 12), (-110, 372, 8), (-104, 402, 1)],
                    [(15, 188, 2), (40, 205, 14), (62, 236, 14), (75, 272, 12), (80, 310, 8), (78, 342, 1)]]
GLASSES_ROWS = 215       # sopra questa riga del concept ci sono solo chioma e occhiali: tutto capelli (chioma piena, attaccatura giusta)
# Bikini a laccetti: nel concept le coppe sono larghe circa 30 px (meno di 2 pixel di sprite); fasce allargate per i 64 px
SUIT_BANDS = [(3, 'front', 430, 510, 40, 0.0, 24, 0.15),          # coppe piene su tutto il seno, scollatura stretta al centro
              (3, 'front', 410, 446, 22, 0.5, 4), (3, 'back', 480, 500, 45, 0.0, 45),
              (3, 'front', 594, 632, 0, 0.0, 34), (3, 'front', 590, 602, 60, 0.0, 26), (3, 'back', 596, 640, 0, 0.0, 28),
              (4, 'front', 596, 610, 62, 0.0, 8)]
# PROFILE_MATCH non serve: sulla mesh rada la spinta per riga creava creste (una pinna sulla schiena), i volumi gaussiani no
GLASSES_FRONT = (318, 172, 95)   # centro (colonna, riga) e mezza larghezza degli occhiali nel fronte
GLASSES_SHIFT = (-0.03, 0.08)     # (y, z) in piu': la chioma a ciocche con la calotta piu' alta ricopriva gli occhiali sulla testa
GLASSES_SIDE = 790               # colonna del bordo anteriore degli occhiali nel profilo
PHONE_SIZE = (0.12, 0.19, 0.035)                      # larghezza, altezza, spessore (un po' piu' del concept: leggibile a 64 px)
PHONE_PALM = 0.02                                     # spostamento verso il palmo (verso il corpo): le dita restano davanti
PHONE_RAISE = -0.03                                   # meta' superiore stretta tra le dita, meta' inferiore sporge sotto la mano


# ---------- chioma a ciocche dal turnaround: biondo miele, volume in cima, onde larghe che si aprono verso le punte, ciocca laterale ----------
HAIR_HEM = 0.97          # quota dell'orlo dietro (vita-fianchi)


def influencer_hair_spec(c, h, z_chin):
    sc = 1.12; paths = []
    def scalp(ang, el):
        return Vector((h.x*sc*math.sin(el)*math.sin(ang), c.y + h.y*sc*math.sin(el)*math.cos(ang), c.z + h.z*sc*math.cos(el)))
    def y_back(z):
        k = min(1.0, max(0.0, (c.z - 0.35 - z)/(c.z - 0.35 - HAIR_HEM)))
        return 0.13 + 0.22*k*k*(3 - 2*k)
    def radii(n, r0, taper_from=0.5):
        return [r0*(1.0 if i/(n - 1) < taper_from else max(0.3, 1 - (i/(n - 1) - taper_from)/(1 - taper_from)*0.75)) for i in range(n)]
    N = 17
    for layer in (0, 1, 2):
        for i in range(N):
            u = i/(N - 1)*2 - 1 + (layer*0.33/(N - 1)*2 if layer else 0)
            u = max(-1.0, min(1.0, u)); ang = u*math.radians(108); el0 = math.radians(16 + 42*abs(u))
            pts = [tuple(scalp(ang, el0 + (math.radians(100) - el0)*k/9)) for k in range(10)]
            ps = Vector(pts[-1]); z_end = HAIR_HEM - 0.06*(1 - abs(u)) + 0.09*math.sin(i*1.9 + layer*1.3) - 0.02
            flare = 0.42 + 0.08*math.sin(i*0.8)                     # le onde si aprono verso le punte: chioma piu' larga in basso
            for k in range(1, 31):
                t = k/30; z = ps.z + (z_end - ps.z)*t
                x = ps.x*(1 + flare*t) + 0.05*(0.3 + 0.7*t)*math.sin(2*math.pi*t*(ps.z - z_end)/0.24 + i*0.7 + layer*1.1)
                y = ps.y + (y_back(z) - ps.y)*min(1.0, t*2.0) + layer*0.03
                pts.append((x, y, z))
            paths.append({'pts': pts, 'r': radii(len(pts), 0.058 - 0.006*layer)})
    # ciocche davanti: 4 per lato, ondulate, fino sotto il seno
    for s in (-1, 1):
        for j in range(4):
            ang = s*math.radians(96 + 7*j); el0 = math.radians(50 + 4*j)
            pts = [tuple(scalp(ang, el0 + (math.radians(96) - el0)*k/8)) for k in range(9)]
            ps = Vector(pts[-1]); z_end = 1.08 - 0.06*j; x_end = s*(0.33 + 0.02*j)
            for k in range(1, 30):
                t = k/29; z = ps.z + (z_end - ps.z)*t
                x = ps.x + (x_end - ps.x)*t + s*0.05*math.sin(2*math.pi*t*1.6 + j*0.9)*t
                y = ps.y + (-0.12 - 0.02*j - ps.y)*min(1.0, t*1.8)
                pts.append((x, y, z))
            paths.append({'pts': pts, 'r': radii(len(pts), 0.05 - 0.004*j, 0.55)})
    # ciocca laterale: dalla riga sopra la fronte attraversa la fronte verso la guancia destra del personaggio (a sinistra di chi guarda) con un'onda
    pts = [tuple(scalp(math.pi + 0.55*k/8, math.radians(22 + 50*k/8))) for k in range(9)]
    ps = Vector(pts[-1])
    for k in range(1, 26):
        t = k/25; z = ps.z + (1.12 - ps.z)*t
        pts.append((ps.x - 0.03 + 0.06*math.sin(2*math.pi*t*1.3), ps.y + (-0.16 - ps.y)*min(1.0, t*1.6), z))
    paths.append({'pts': pts, 'r': radii(len(pts), 0.06)})
    return {'cap': {'scale': 1.13, 'front': 0.26, 'back': -0.6}, 'paths': paths, 'sides': 6}


HAIR_LOCKS = influencer_hair_spec


def _frac(m, rad):
    S = np.pad(m.astype(float), ((1, 0), (1, 0))).cumsum(0).cumsum(1); H, W = m.shape
    y, x = np.arange(H), np.arange(W)
    y0, y1 = np.clip(y-rad, 0, H)[:, None], np.clip(y+rad+1, 0, H)[:, None]
    x0, x1 = np.clip(x-rad, 0, W)[None], np.clip(x+rad+1, 0, W)[None]
    return (S[y1, x1]-S[y0, x1]-S[y1, x0]+S[y0, x0])/((y1-y0)*(x1-x0))


def _small_components(m, min_area, step=3):
    """pezzi connessi di m con area < min_area (px del concept), cercati su una griglia ridotta di `step`"""
    s = m[::step, ::step]; H, W = s.shape
    lab = np.where(s, np.arange(H*W).reshape(H, W), -1); big = H*W + 1
    while True:
        cur = np.where(lab < 0, big, lab); new = cur.copy()
        for dy, dx in ((1, 0), (-1, 0), (0, 1), (0, -1)):
            new = np.minimum(new, np.where(np.roll(lab, (dy, dx), (0, 1)) < 0, big, np.roll(cur, (dy, dx), (0, 1))))
        new = np.where(lab < 0, -1, new)
        if (new == lab).all(): break
        lab = new
    ids, counts = np.unique(lab[lab >= 0], return_counts=True)
    small = np.isin(lab, ids[counts*step*step < min_area])
    return np.repeat(np.repeat(small, step, 0), step, 1)[:m.shape[0], :m.shape[1]] & m


def girl_classify(c):
    r, g, b = c[..., 0], c[..., 1], c[..., 2]
    gr, br, sat = g/np.maximum(r, 1e-3), b/np.maximum(r, 1e-3), c.max(2) - c.min(2)
    white = (c.min(2) > 0.78) & (sat < 0.14)
    gold = (r > 0.75) & (br < 0.15) & (gr > 0.5)
    pink = (gr < 0.45) & (br > 0.28)                      # telefono e labbra
    hair = (r > 0.55) & (((br < 0.40) & (gr > 0.5)) | ((gr > 0.82) & (br < 0.72) & (r > 0.9))) & ~gold & ~white & ~pink
    skin = (r > 0.6) & ~hair & ~gold & ~white & ~pink & (gr > 0.5)
    # riflessi miele della chioma quasi del colore della pelle: isole piccole di "pelle" in mezzo ai capelli
    streak = _small_components(skin, 5000) & (_frac(hair, 10) > 0.35)
    hair |= streak; skin &= ~streak
    rows = np.arange(c.shape[0])[:, None]
    top = rows < GLASSES_ROWS
    return np.where(top, 2, np.select([skin, hair, white, gold], [1, 2, 3, 4], 0))


def _box(name, size, material, verts_fn=None):
    sx, sy, sz = (s/2 for s in size)
    v = [(x*sx, y*sy, z*sz) for x in (-1, 1) for y in (-1, 1) for z in (-1, 1)]
    f = [(0, 1, 3, 2), (4, 6, 7, 5), (0, 4, 5, 1), (2, 3, 7, 6), (0, 2, 6, 4), (1, 5, 7, 3)]
    mesh = bpy.data.meshes.new(name); mesh.from_pydata(v, [], f); mesh.update()
    mesh.materials.append(bpy.data.materials[material])
    return mesh


def _ellipse_disc(rx, rz, depth, center, n=16):
    """disco ellittico nel piano x-z, spessore lungo y: vertici e facce da accodare"""
    cx, cy, cz = center; verts = []; faces = []
    for side in (-1, 1):
        for k in range(n):
            a = 2*math.pi*k/n
            verts.append((cx + rx*math.cos(a), cy + side*depth/2, cz + rz*math.sin(a)))
    faces.append(tuple(range(n))[::-1]); faces.append(tuple(range(n, 2*n)))
    for k in range(n):
        faces.append((k, (k+1) % n, n + (k+1) % n, n + k))
    return verts, faces


def build_glasses(cc, rig, head):
    """occhiali da sole grandi: due lenti scure con montatura bianca e ponte, appoggiati sulla testa (come nel
    turnaround) e legati all'osso 'head'; l'attacco li porta sul naso cambiandone la trasformazione locale"""
    for n in ('Glasses',):
        old = bpy.data.objects.get(n)
        if old: bpy.data.objects.remove(old, do_unlink=True)
    lens_m, frame_m = bpy.data.materials['Lens'], bpy.data.materials['Frame']
    verts, faces, mats = [], [], []
    half = GLASSES_FRONT[2]/cc.K
    for sx in (-1, 1):
        for rx, rz, d, y, m in ((half*0.52, half*0.40, 0.012, 0.0, 1), (half*0.45, half*0.32, 0.012, -0.006, 0)):
            v, f = _ellipse_disc(rx, rz, d, (sx*half*0.5, y, 0))
            o = len(verts); verts += v; faces += [tuple(i + o for i in face) for face in f]; mats += [m]*len(f)
    v, f = _ellipse_disc(half*0.12, half*0.05, 0.012, (0, 0, half*0.12))
    o = len(verts); verts += v; faces += [tuple(i + o for i in face) for face in f]; mats += [1]*len(f)
    mesh = bpy.data.meshes.new('Glasses'); mesh.from_pydata(verts, [], faces); mesh.update()
    mesh.materials.append(lens_m); mesh.materials.append(frame_m)
    for poly, m in zip(mesh.polygons, mats): poly.material_index = m
    ob = bpy.data.objects.new('Glasses', mesh); head.users_collection[0].objects.link(ob)
    # sulla testa: centro sopra la fronte, lenti inclinate indietro (guardano in alto e in avanti)
    ob.location = ((GLASSES_FRONT[0]-cc.cf)/cc.K, (cc.cs-GLASSES_SIDE)/cc.K + 0.05 + GLASSES_SHIFT[0], (cc.foot-GLASSES_FRONT[1])/cc.K + GLASSES_SHIFT[1])
    ob.rotation_euler = (R(-25), 0, 0)      # poco inclinati: di fronte si leggono come occhiali, non come due puntini
    bpy.context.view_layer.update()
    parent_to_bone(ob, rig, 'head')
    return [round(x, 3) for x in ob.matrix_world.translation]


def build_phone(cc, rig, body):
    """smartphone rosa stretto nella mano destra, legato all'osso 'hand.R'"""
    old = bpy.data.objects.get('Phone')
    if old: bpy.data.objects.remove(old, do_unlink=True)
    ob = bpy.data.objects.new('Phone', _box('Phone', (PHONE_SIZE[0], PHONE_SIZE[2], PHONE_SIZE[1]), 'Phone'))
    body.users_collection[0].objects.link(ob)
    # nel palmo della mano destra, a meta' dell'osso hand.R: sotto la punta delle dita sembrava sospeso, troppo in alto
    # finiva dentro la mano e ne restava un quadratino; la presa (dita sul bordo) si ritocca negli sprite in Pixelorama
    bpy.context.view_layer.update()
    hb = rig.pose.bones['hand.R']; mid = rig.matrix_world @ ((hb.head + hb.tail)/2)
    ob.location = (mid.x + PHONE_PALM, mid.y, mid.z + PHONE_RAISE)
    bpy.context.view_layer.update()
    parent_to_bone(ob, rig, 'hand.R')
    return [round(x, 3) for x in ob.matrix_world.translation]


def class_extras(cc, rig, body, head):
    return {'glasses': build_glasses(cc, rig, head), 'phone': build_phone(cc, rig, body)}


# ---------- attacco (flirt): telefono alzato verso il ragazzo come per un video, bacio con la mano sinistra ----------
# Gli occhiali restano sempre sulla testa: farli scendere sul naso sembrava un teletrasporto a 64 px (scelta dell'utente).
ATTACK_TIME = 2.0        # secondi tra due baci volanti (Files/enemy_classes.csv): un ciclo di flirt per bacio
CLASS_FLIRT_FRAMES = 16
CLASS_KISS_FRAME = 8     # fotogramma del bacio lanciato: in gioco il cuoricino parte qui
# Braccio sinistro: (fase 0..1, upper_arm X, Z, forearm X), angoli cercati a griglia sulla posizione di hand.L:
# riposo, mano alla bocca (1 cm), bacio teso verso il ragazzo all'altezza della bocca (5 cm)
# Ritorno: il gomito si piega mentre il braccio scende e a riposo il braccio resta dritto, vicino al fianco (teso e aperto,
# visto da nord e da sud, il braccio si allargava troppo verso l'esterno)
LEFT_KEYS = [(0.0, -3, -6, -8), (0.3, -80, -30, -100), (0.43, -82, -30, -98), (0.5, -100, 30, -10),
             (0.65, -98, 30, -12), (0.8, -45, 0, -70), (1.0, -3, -6, -8)]
PHONE_POSE = (-100, -40, -60)    # braccio destro: telefono alzato a destra del viso, puntato sul ragazzo (errore 3 cm)
_glasses_rest = {}


def _interp(keys, p):
    for (p0, *a), (p1, *b) in zip(keys, keys[1:]):
        if p0 <= p <= p1:
            u = (p - p0)/(p1 - p0); u = u*u*(3 - 2*u)
            return [x + (y - x)*u for x, y in zip(a, b)]
    return list(keys[-1][1:])


def class_pose_reset():
    """prima di ogni posa: nessun accessorio da riportare a riposo (occhiali fissi sulla testa)"""
    return None


def class_flirt(t):
    global REST_FEET
    P = pb()
    if REST_FEET is None:
        clear_pose(); bpy.context.view_layer.update()
        REST_FEET = {s: P["foot."+s].head.copy() for s in "LR"}
    p = (t/(2*math.pi)) % 1.0
    sway = math.sin(2*math.pi*p)
    reach = max(0.0, 1 - abs(p - 0.55)/0.2)            # quanto il busto accompagna il bacio
    # in piedi, peso su una gamba e fianco in fuori: posa da selfie, niente piegamenti
    P["hips"].location = (0.03 + 0.008*sway, -0.012, 0)
    # niente rotazioni attorno all'asse verticale: in diagonale facevano cambiare forma al timbro degli occhi
    P["hips"].rotation_euler = (R(2), 0, R(-7))
    P["spine"].rotation_euler = (R(3 + 4*reach), 0, R(5)); P["chest"].rotation_euler = (R(1 + 3*reach), 0, R(3))
    P["head"].rotation_euler = (R(-2 + 4*reach), 0, R(-6))
    pin_feet(REST_FEET)
    ux, uz, fx = _interp(LEFT_KEYS, p)
    P["upper_arm.L"].rotation_euler = (R(ux), 0, R(uz)); P["forearm.L"].rotation_euler = (R(fx), 0, 0)
    P["upper_arm.R"].rotation_euler = (R(PHONE_POSE[0] + 2*sway), 0, R(PHONE_POSE[1])); P["forearm.R"].rotation_euler = (R(PHONE_POSE[2]), 0, 0)
    P["hair"].rotation_euler = (R(4 + 2*sway), R(5*sway), 0)


# ---------- caduta (sconfitta): svenimento da diva, mano alla tempia, le cedono le ginocchia e cade all'indietro ----------
# Scelte dell'utente: deve vedersi che cade (non scivolare di lato), gambe distese a terra.
def class_fall_frames():
    """8 pose chiave (12 FPS, l'ultima resta a terra); mano sinistra alla tempia, la destra tiene ancora il telefono"""
    # dorso della mano alla tempia (cercata sulla mesh deformata, 3 cm): con le braccia chibi la fronte resta 20 cm fuori portata
    brow = {'upper_arm.L': (-160, 0, 10), 'forearm.L': (-40, 0, 20)}
    # braccio del telefono aperto di lato sul piano del corpo: la sola Z lo porterebbe anche in avanti (verso il cielo a terra)
    phone = lambda z, f=-10: {'upper_arm.R': (-10 + 0.6*max(z, 0), 0, z), 'forearm.R': (f, 0, 0)}
    return [
        {'spine': (-4, 0, 0), 'head': (-12, 0, 8), 'upper_arm.L': (-100, 0, 10), 'forearm.L': (-80, 0, 10), **phone(-10, -40)},     # la mano va alla tempia
        {'hips': (-4, 0, 4), 'spine': (-8, 0, 0), 'head': (-22, 0, 10), **brow, **legs(-6, 3, 14), **phone(-10, -30)},             # "ah!"
        {'hips': (-8, 0, 6), 'spine': (-10, 0, 0), 'head': (-24, 0, 12), **brow, **legs(-20, 4, 45), **phone(10, -20)},            # le cedono le ginocchia
        {'hips': (-28, 0, 8), 'spine': (-8, 0, 0), 'head': (-20, 0, 14), **brow, **legs(-24, 5, 50), **phone(20)},                 # cade all'indietro
        {'hips': (-55, 0, 10), 'spine': (-6, 0, 0), 'head': (-14, 0, 16), **brow, **legs(-18, 6, 35), **phone(40)},                # quasi a terra
        {'hips': (-84, 0, 10), 'spine': (-4, 0, 0), 'head': (-6, 0, 18), **brow, **legs(-8, 6, 18), **phone(55)},                  # tocca terra
        {'hips': (-88, 0, 8), 'head': (-4, 0, 20), **brow, 'thigh.L': (-2, 0, -6), 'shin.L': (8, 0, 0), 'thigh.R': (-14, 0, 8), 'shin.R': (28, 0, 0),
         **phone(60), 'lift': 0.015},                                                                                                # piccolo rimbalzo
        {'hips': (-89, 0, 8), 'head': (-2, 0, 22), **brow, 'thigh.L': (2, 0, -6), 'shin.L': (4, 0, 0), 'thigh.R': (-12, 0, 8), 'shin.R': (24, 0, 0),
         **phone(60)},                                                                                                               # svenuta, ginocchio appena piegato
    ]


# pose di reazione (blush, sad)
exec(open(os.path.join(BLEND_DIR, 'influencer_animazioni.py'), encoding='utf-8').read())
