"""Ricetta della Pesante (classe di nemica): corpo della nemica base allargato come nel concept, chignon e ricci
castano scuro, costume intero blu reale, pareo crema annodato al fianco sinistro.
Dopo blender_pipeline.py, su nemica.blend salvato come pesante.blend:
    exec(open(os.path.join(BLEND_DIR, 'pesante_modello.py'), encoding='utf-8').read())
    make_class('body'); salvare; make_class('hair'); salvare; make_class('extras'); salvare
"""
exec(open(os.path.join(BLEND_DIR, 'classi_modello.py'), encoding='utf-8-sig').read())

CLASS_NAME = 'enemy_heavy'
GIRL_CONCEPT = os.path.normpath(os.path.join(BLEND_DIR, '../../Assets/ConceptArt/Enemies/enemy_heavy_turnaround.png'))
PALETTES = {'Hair': ['#2a140a', '#55291a', '#8a4a2c', '#b8754e'],
            'Suit': ['#0e1650', '#1c2c94', '#2c44cc', '#5b74ea'],
            'Suit2': ['#0e1650', '#1c2c94', '#2c44cc', '#5b74ea'],
            'Pareo': ['#9c8762', '#d8c49c', '#f1e2c2', '#fff7e6']}
# Corpo della nemica base (nemica.blend) allargato del 38% e piu' profondo: dalle sagome del concept, coperte da pareo
# e ricci, il corpo uscirebbe deformato. Testa uguale alle altre nemiche.
FROM_BASE_MODEL = True
BODY_WIDEN = (1.38, 1.25)
LIMB_THICKEN = {'upper_arm.': 1.15, 'forearm.': 1.12}  # braccia robuste anche alzate (allargando il corpo restavano sottili in altezza); con 1,3 piegate sembravano gonfie
BODY_VOLUMES = (0.04, 0.05)          # in piu' della base: seno e glutei pieni
HAIR_BEHIND = 0.4
STRAND_SCALE, STRAND_STRETCH, STRAND_DEPTH = 0.08, 2.0, 0.014     # ricci: rilievo corto e marcato
PART_COLOR = '#55291a'
# Ricci che incorniciano il viso fino alle spalle (dx dal centro del fronte, riga, larghezza in px del concept)
# Chioma a parti (il visual hull dava un blocco liscio fino alla nuca, da 'vecchia'): capelli tirati sul cranio, grande
# chignon tondo di boccoli in cima, riccioli a spirale ai lati del viso e sulla nuca. Unita' relative alla testa.
HAIR_PARTS = {'cap_scale': 1.07, 'cap_front': 0.12, 'cap_back': -0.6, 'resolution': 0.012,
              'bun': ((0.0, 0.15, 1.25), 0.85, 8),      # 1,15 era troppo grande rispetto alla testa
              'curls': [((-0.92, -0.25, 0.05), 1.3, 2.5, 0.12, 0.17), ((0.92, -0.25, 0.05), 1.3, 2.5, 0.12, 0.17),
                        ((-0.55, 0.75, -0.35), 0.9, 2.0, 0.1, 0.15), ((0.55, 0.75, -0.35), 0.9, 2.0, 0.1, 0.15),
                        ((0.0, 0.95, -0.45), 0.7, 2.0, 0.1, 0.15)]}
# Costume intero: dal concept (blu); sotto il pareo il concept non lo mostra, quindi lo slip si completa con una fascia
# Costume intero tutto a fasce (righe del concept con la scala del corpo): proiettato sul corpo allargato, il costume del
# concept cadeva fuori dal busto. Davanti scollo a V (fianchi da 395, centro da 402 allargandosi verso il basso: il seno
# della Pesante sta al centro tra le righe 400 e 440), dietro scollo (centro da 470), spalline.
SUIT_FROM_CONCEPT = False             # solo fasce: il concept proiettato sul corpo allargato lasciava chiazze blu
SUIT_BAND_SOFT = 10.0                 # bordi del costume continui (px del concept)
PRESERVE_VOLUME = True                # gomiti e spalle piegati senza afflosciarsi (dual quaternion)
SUIT_BANDS = [(3, 'front', 395, 600, 125, 0.0, 90), (3, 'front', 402, 600, 0, 0.0, 4, 1.7), (3, 'front', 352, 398, 70, 0.0, 16),
              (3, 'back', 400, 600, 125, 0.0, 90), (3, 'back', 470, 600, 0, 0.0, 40), (3, 'back', 352, 402, 65, 0.0, 16)]
HAIR_ROWS = 370                       # la chioma (chignon e ricci) finisce sopra questa riga
HEAD_FIT = True                       # testa piu' piccola del corpo nel concept: chioma con la scala della testa
CHIN_ROW = 338                        # il collo largo inganna il rilevamento automatico del mento
PAREO_ROWS = (548, 708)               # vita e orlo del pareo (righe del concept, davanti)
PAREO_MARGIN, PAREO_FLARE = 0.02, 0.06   # distanza dal corpo alla vita e allargamento all'orlo (unita' del rig)
PAREO_OPEN = 0.0                         # niente apertura: di fronte spezzava il pareo in due pezzi; la coscia si scopre con l'orlo
PAREO_RISE = 0.26                        # quanto sale l'orlo sulla gamba destra (orlo in diagonale, telo unito)


# ---------- chioma a ciocche dal turnaround: chignon di anelli in cima, capelli tirati su, boccoli ai lati del viso e sulla nuca ----------
def heavy_hair_spec(c, h, z_chin):
    sc = 1.08; paths = []; head_only = lambda t: 0.0       # tutto sulla testa (nessun osso dei capelli, come prima)
    def scalp(ang, el):
        return Vector((h.x*sc*math.sin(el)*math.sin(ang), c.y + h.y*sc*math.sin(el)*math.cos(ang), c.z + h.z*sc*math.cos(el)))
    B = Vector((0.0, c.y + 0.06, c.z + h.z*1.0 + 0.10))      # centro del chignon
    paths.append({'pts': [tuple(B + Vector((0, 0, z))) for z in (-0.13, 0.0, 0.11)], 'r': [0.12, 0.14, 0.10], 'hw': head_only})
    for j in range(6):                                          # anelli che si avvolgono: il chignon e' un nodo di matasse
        paths.append({'pts': loop_path(B + Vector((0.02*math.sin(j*2.1), 0.0, 0.03*math.cos(j*1.7))), 0.125 + 0.015*math.sin(j*1.3), 0.45*j, 0.9*j, 22, j),
                      'r': [0.058]*23, 'hw': head_only})
    # capelli tirati su verso il chignon, ondulati
    for i in range(14):
        ang = 2*math.pi*i/14 + 0.2; start = scalp(ang, math.radians(88 - 12*(i % 3)))
        pts = [tuple(start.lerp(B, (k/9)) + Vector((0.025*math.sin(2*math.pi*k/9*1.5 + i), 0.02*math.sin(i + k), 0))) for k in range(10)]
        paths.append({'pts': pts, 'r': [0.046]*len(pts), 'hw': head_only})
    # boccoli davanti, ai lati del viso: eliche corte che arrivano alle spalle
    for s in (-1, 1):
        for j in range(4):
            top = scalp(s*math.radians(98 + 5*j), math.radians(66 + 7*j))
            paths.append({'pts': helix_path(top, 0.36 + 0.05*j, 0.042, 3.2, 28, phase=j*1.3, drift=(s*0.01, -0.02)), 'r': [0.034]*28, 'hw': head_only})
    # boccoli dietro, sulla nuca
    for i in range(6):
        u = i/5*2 - 1; top = scalp(u*math.radians(95) + 0.0, math.radians(95))
        paths.append({'pts': helix_path(top + Vector((0, 0.03, -0.02)), 0.22 + 0.04*math.sin(i*1.9), 0.045, 2.6, 28, phase=i*0.9), 'r': [0.036]*28, 'hw': head_only})
    return {'cap': {'scale': 1.08, 'front': 0.16, 'back': -0.45}, 'paths': paths, 'sides': 6}


HAIR_LOCKS = heavy_hair_spec


def girl_classify(c):
    r, g, b = c[..., 0], c[..., 1], c[..., 2]
    gr, br, sat = g/np.maximum(r, 1e-3), b/np.maximum(r, 1e-3), c.max(2) - c.min(2)
    suit = (b > r*1.5) & (b > 0.3)
    pareo = (r > 0.8) & (gr > 0.75) & (br > 0.55) & (sat > 0.12)       # crema: escluso dal corpo (e' un oggetto a parte)
    # castano anche nelle ombre scure, ma solo sopra le spalle: piu' in basso il marrone scuro e' il contorno del corpo
    rows = np.arange(c.shape[0])[:, None]
    hair = (r > 0.18) & (r < 0.85) & (gr < 0.56) & (br < 0.42) & ~suit & (rows < HAIR_ROWS)
    skin = (r > 0.6) & ~hair & ~suit & ~pareo & (gr > 0.55)
    return np.select([skin, hair, suit], [1, 2, 3], 0)


def build_pareo(cc, rig, body):
    """pareo crema avvolto sui fianchi: aperto davanti sulla gamba destra con l'orlo che sale in diagonale verso
    l'apertura, pieghe morbide, nodo con due code pendenti sul fianco sinistro (nel concept non e' una gonna chiusa).
    I pesi delle ossa vengono dal corpo (vertice piu' vicino), cosi' segue gambe e bacino nelle animazioni."""
    import bmesh
    from mathutils import kdtree
    old = bpy.data.objects.get('Pareo')
    if old: bpy.data.objects.remove(old, do_unlink=True)
    bpy.context.view_layer.update()
    me = body.data; sz = body.scale.z
    co = np.array([(v.co.x, v.co.y, v.co.z*sz) for v in me.vertices])
    arm = {g.index for g in body.vertex_groups if g.name.startswith(('upper_arm.', 'forearm.', 'hand.'))}
    not_arm = np.array([sum(g.weight for g in v.groups if g.group in arm) < 0.3 for v in me.vertices])
    z_top, z_bot = (cc.foot - PAREO_ROWS[0])/cc.K, (cc.foot - PAREO_ROWS[1])/cc.K
    rings, segs = 10, 36
    a_open = math.radians(-150)                          # punto piu' alto dell'orlo: davanti a destra (destra = -x, davanti = -y)
    def gap(a): return abs(math.atan2(math.sin(a - a_open), math.cos(a - a_open)))
    def body_radius(z, a):
        band = not_arm & (np.abs(co[:, 2] - z) < 0.03); pts = co[band]
        if not len(pts): return 0.2
        d = np.array([math.cos(a), math.sin(a)]); proj = pts[:, :2] @ d
        ang = np.abs(np.arctan2(pts[:, 1], pts[:, 0]) - a); ang = np.minimum(ang, 2*math.pi - ang)
        cone = ang < 0.35
        return proj[cone].max() if cone.any() else proj.max()
    verts, idx = [], {}
    for j in range(segs):
        a = 2*math.pi*j/segs
        hem = z_bot + PAREO_RISE*max(0.0, math.cos(gap(a)*0.9))**2      # orlo che sale verso l'apertura
        for i in range(rings):
            t = i/(rings - 1); z = z_top + (hem - z_top)*t
            rad = body_radius(z, a) + PAREO_MARGIN + PAREO_FLARE*t + 0.012*t*math.sin(7*a)
            idx[(i, j)] = len(verts); verts.append((rad*math.cos(a), rad*math.sin(a), z))
    faces = []
    for j in range(segs):
        j2 = (j + 1) % segs
        if gap(2*math.pi*(j + 0.5)/segs) < PAREO_OPEN: continue          # apertura sulla gamba destra
        for i in range(rings - 1):
            faces.append((idx[(i, j)], idx[(i, j2)], idx[(i + 1, j2)], idx[(i + 1, j)]))
    mesh = bpy.data.meshes.new('Pareo'); mesh.from_pydata(verts, [], faces); mesh.update()
    # nodo e due code sul fianco sinistro (+x, appena davanti)
    a_k = math.radians(-25); r_k = body_radius(z_top - 0.03, a_k) + PAREO_MARGIN + 0.015
    knot = Vector((r_k*math.cos(a_k), r_k*math.sin(a_k), z_top - 0.035))
    balls = [(knot, 0.06)]
    for side in (-1, 1):
        for k in range(1, 7):
            t = k/6
            balls.append((knot + Vector((0.02*t + 0.012*side, -0.015 + 0.03*side*t, -0.2*t)), 0.045*(1 - 0.5*t)))
    tail = metaball_mesh('PareoKnot', balls, 0.01)
    bm = bmesh.new(); bm.from_mesh(mesh); bm.from_mesh(tail); bm.to_mesh(mesh); bm.free(); bpy.data.meshes.remove(tail)
    mesh.materials.append(bpy.data.materials['Pareo'])
    for f in mesh.polygons: f.use_smooth = True
    ob = bpy.data.objects.new('Pareo', mesh); body.users_collection[0].objects.link(ob)
    # doppia faccia: l'interno del pareo si vede dall'orlo sollevato
    sol = ob.modifiers.new('Spessore', 'SOLIDIFY'); sol.thickness = 0.008
    # pesi solo da busto, bacino e gambe: copiati anche dalle braccia, il pareo seguiva la mano sul fianco e le braccia
    # nella camminata (tirato da un lato)
    keep = np.where(not_arm)[0]
    tree = kdtree.KDTree(len(keep))
    for i in keep: tree.insert(co[i], int(i))
    tree.balance()
    names = [g.name for g in body.vertex_groups]
    for nme in names: ob.vertex_groups.new(name=nme)
    for v in mesh.vertices:
        _, n, _ = tree.find(v.co)
        for g in me.vertices[n].groups:
            ob.vertex_groups[names[g.group]].add([v.index], g.weight, 'REPLACE')
    mod = ob.modifiers.new('Armature', 'ARMATURE'); mod.object = rig
    ob.parent = rig
    return {'z': [round(z_top, 3), round(z_bot, 3)], 'verts': len(mesh.vertices)}


def class_extras(cc, rig, body, head):
    return {'pareo': build_pareo(cc, rig, body)}


# ---------- attacco (flirt): posa da pin-up con un leggero colpo d'anca verso il ragazzo, mano che accarezza il ricciolo ----------
# Scelte dell'utente: colpo d'anca e busto solo accennati (piegamenti ampi o di lato la fanno sembrare storta);
# il braccio sinistro accarezza il ricciolo accanto al viso con un movimento in avanti.
ATTACK_TIME = 2.8        # secondi tra due attacchi (Files/enemy_classes.csv): un ciclo di flirt per attacco
CLASS_FLIRT_FRAMES = 14
CLASS_KISS_FRAME = 6     # fotogramma del colpo d'anca: in gioco l'attacco cade qui
HIP_POSE = (0, 0, -45, -45)        # mano destra sull'anca con il gomito in fuori (cercata sulla mesh deformata, 2,5 cm): upper_arm X, Z; forearm X, Z
# Mano sinistra al ricciolo accanto alla mascella, gomito aperto all'altezza della spalla (posa approvata dall'utente):
# con le braccia chibi la mano arriva al viso solo alzando il gomito; con il gomito basso resta all'altezza del petto.
# Cercata sulla mesh deformata: la punta dell'osso della mano sta 10-15 cm fuori dalla mano visibile. upper_arm X, Z; forearm X, Z
CURL_POSE = (30, -90, -160, 40)
FLIRT_ARM_CONTOUR_MIN_SIN = -1   # contorno delle braccia anche nelle viste frontali del flirt (classi_pipeline.py)
POP = 0.35               # ampiezza del colpo d'anca rispetto alla prima posa da pin-up (anca 10 cm, 16 gradi)


def class_flirt(t):
    global REST_FEET
    P = pb()
    if REST_FEET is None:
        clear_pose(); bpy.context.view_layer.update()
        REST_FEET = {s: P["foot."+s].head.copy() for s in "LR"}
    p = (t/(2*math.pi)) % 1.0
    a = 2*math.pi*p
    # colpo d'anca: carica lenta verso destra, scatto verso sinistra al fotogramma del colpo, ritorno morbido
    k = CLASS_KISS_FRAME/CLASS_FLIRT_FRAMES
    pop = POP*(math.exp(-((p - k)/0.1)**2) - 0.35*math.exp(-((p - k + 0.22)/0.12)**2))
    flick = math.exp(-((p - k)/0.08)**2)                # scatto del ricciolo nel colpo
    # niente spostamento laterale del bacino: con i piedi fermi inclinava le gambe e, vista da davanti, tutto il corpo
    # pendeva da un lato; il colpo e' solo la rotazione del bacino, compensata da busto e petto (spalle in bolla)
    P["hips"].location = (0, -0.012 - 0.015*max(0.0, pop), 0)
    P["hips"].rotation_euler = (R(2), 0, R(16*pop))
    P["spine"].rotation_euler = (R(2 + 6*max(0.0, pop)), 0, R(-10*pop)); P["chest"].rotation_euler = (R(1 + 4*max(0.0, pop)), 0, R(-6*pop))
    P["head"].rotation_euler = (R(-3 - 3*flick), 0, R(10*pop))   # nessuna rotazione verticale (occhi)
    pin_feet(REST_FEET)
    P["upper_arm.R"].rotation_euler = (R(HIP_POSE[0]), 0, R(HIP_POSE[1])); P["forearm.R"].rotation_euler = (R(HIP_POSE[2]), 0, R(HIP_POSE[3]))
    ux, uz, fx, fz = CURL_POSE
    # la mano accarezza il ricciolo (due giri per ciclo) e nel colpo lo tira appena in avanti;
    # giri piccoli: con +-8 gradi a meta' ciclo l'avambraccio attraversava il petto
    P["upper_arm.L"].rotation_euler = (R(ux + 2*math.sin(2*a)), 0, R(uz - 3*flick))
    P["forearm.L"].rotation_euler = (R(fx + 3*math.cos(2*a)), 0, R(fz + 3*math.sin(2*a) - 4*flick))


# ---------- caduta (sconfitta): cade di peso all'indietro come un albero, a gambe divaricate, rimbalza e resta distesa ----------
# Scelte dell'utente: niente seduta prima di coricarsi, gambe mai unite, gambe distese a terra (non sollevate); a terra
# braccia appena aperte sotto le spalle (aperte all'altezza delle spalle sembrava una stella marina con le spalle alzate).
def class_fall_frames():
    """8 pose chiave (12 FPS, l'ultima resta a terra); ogni posa e' appoggiata sulla sabbia da settle().
    Cosce a X 0 o appena positivo: sulla schiena una coscia in avanti (X negativo) solleva le gambe"""
    return [
        {'spine': (-6, 0, 0), 'chest': (-4, 0, 0), 'head': (-12, 0, 0), **legs(0, 8, 0), **arms(-20, 35, -20), 'pin': True},                    # sussulto, braccia su
        {'hips': (-6, 0, 0), 'spine': (-2, 0, 0), 'head': (-8, 0, 0), **legs(-15, 9, 30), **arms(-20, 45, -25), 'drop': 0.07, 'pin': True},     # le ginocchia cedono sotto il peso
        {'hips': (-20, 0, 0), 'head': (-4, 0, 0), **legs(-35, 10, 60), **arms(-20, 50, -20), 'drop': 0.17, 'forward': -0.04, 'pin': True},   # giu' e indietro, piedi fermi
        {'hips': (-45, 0, 0), 'head': (-2, 0, 0), **legs(-35, 11, 60), **arms(-15, 45, -15), 'forward': -0.08},                               # cade all'indietro, ginocchia piegate
        {'hips': (-80, 0, 0), 'head': (4, 0, 0), **legs(-25, 12, 45), **arms(-10, 35, -10), 'forward': -0.08},                                # tonfo, le braccia ricadono
        {'hips': (-86, 0, 0), 'head': (8, 0, 0), **legs(-15, 13, 30), **arms(-8, 30, -15), 'forward': -0.08, 'lift': 0.03},                  # rimbalzo
        {'hips': (-89, 0, 0), 'head': (4, 0, 0), **legs(-5, 14, 15), **arms(-5, 20, -8), 'forward': -0.08},                                   # le gambe si distendono
        {'hips': (-89, 0, 0), 'head': (4, 0, 0), **legs(3, 14, 6), **arms(-5, 15, -5), 'forward': -0.08},                                     # distesa, braccia appena aperte
    ]


# pose di reazione (blush, sad)
exec(open(os.path.join(BLEND_DIR, 'pesante_animazioni.py'), encoding='utf-8').read())
