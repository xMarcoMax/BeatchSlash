"""Ricetta della Surfista (classe di nemica): corpo della nemica base piu' atletico, muta nera a maniche e gambe corte
con bordini turchesi, capelli castani bagnati e lunghi, tavola da surf turchese con striscia crema, cavigliera.
Dopo blender_pipeline.py, su nemica.blend salvato come surfista.blend:
    exec(open(os.path.join(BLEND_DIR, 'surfista_modello.py'), encoding='utf-8').read())
    make_class('body'); salvare; make_class('hair'); salvare; make_class('extras'); salvare
Le pose e gli atlanti stanno in surfista_animazioni.py (caricato in fondo a questo file).
"""
exec(open(os.path.join(BLEND_DIR, 'classi_modello.py'), encoding='utf-8-sig').read())

CLASS_NAME = 'enemy_surfer'
GIRL_CONCEPT = os.path.normpath(os.path.join(BLEND_DIR, '../../Assets/ConceptArt/Enemies/enemy_surfer_turnaround.png'))
PALETTES = {
            'Suit': ['#08080c', '#1c1c24', '#33333d', '#5a5a66'],
            'Suit2': ['#0a6a6c', '#16a4a2', '#34d8cc', '#9af4e8'],
            'Skin': ['#8a3e1c', '#c06738', '#e3874f', '#ffa063'],
            'Board': ['#06585a', '#0f8f8d', '#1fc4b8', '#62e0d2'],
            'BoardStripe': ['#a89c80', '#d8ceb0', '#f1ead2', '#fffaec'],
            'Leash': ['#0a0a0e', '#1c1c24', '#33333d', '#5a5a66']}
exec(open(os.path.join(BLEND_DIR, 'chioma_attaccatura.py'), encoding='utf-8').read())
PALETTES.update(strand_ramps(['#1a0a07', '#3a1a14', '#562b25', '#7a4636']))      # toni dell'atlante: 3a1a14, 562b25, 7a4636
FROM_BASE_MODEL = True
HEAD_SCALP_PAINT = False                        # l'attaccatura la fanno solo le ciocche
BODY_WIDEN = (1.04, 1.0)
LIMB_THICKEN = {'thigh.': 1.10, 'shin.': 1.06}      # cosce e polpacci forti del concept
BODY_VOLUMES = (0.015, 0.045)                       # in piu' della base: seno contenuto, glutei pieni
CHIN_ROW, HAIRLINE_ROW = 357, 222                   # righe del turnaround (viso, capelli lunghi e bagnati)
PART_COLOR = '#562b25'


def girl_classify(c):
    """zone del turnaround della Surfista: 1 pelle, 2 capelli castani, 3 muta nera, 4 turchese (bordini e tavola)"""
    r, g, b = c[..., 0], c[..., 1], c[..., 2]
    mx, mn = c.max(2), c.min(2); sat = mx - mn
    teal = (g > 0.45) & (b > 0.40) & (r < 0.5) & (g > r*1.5)
    skin = (r > 0.55) & (g > 0.28*r) & (g < 0.80*r) & (b < 0.62*r) & ~teal
    hair = (r > 0.22) & (r < 0.52) & (g < 0.62*r) & (g > 0.30*r) & (b > 0.30*r) & (b < 0.80*r) & ~teal & ~skin
    suit = (mx < 0.40) & (sat < 0.10) & ~hair
    return np.select([skin, hair, suit, teal], [1, 2, 3, 4], 0)


# ---------- muta: nera a maniche e gambe corte (bordini turchesi), scollo alto; mappa per vertice dalle quote del corpo ----------
SUIT_FROM_CONCEPT = False
SUIT_BANDS = []
SUIT_BAND_SOFT = 0.0
SUIT_NECK = 1.395          # z (coordinate locali del corpo): il collo resta pelle sopra questa quota, bordino turchese appena sotto
SLEEVE_HEM = 1.20          # orlo delle maniche corte (meta' del braccio, sull'omero)
LEG_HEM = 0.60             # orlo dei calzoncini (a meta' coscia, come nel concept)
TRIM = 0.040               # altezza del bordino turchese
HEM_SOFT = 0.010           # bordo continuo tra muta e pelle

_apply_base = apply_class_suit


def apply_class_suit(cc, body):
    info = _apply_base(cc, body)       # crea BodyMat, rest_co e suit_arm; zone a zero perche' SUIT_FROM_CONCEPT e' falso
    me = body.data; n = len(me.vertices)
    co = np.empty(n*3); me.vertices.foreach_get('co', co); co = co.reshape(n, 3)
    names = {g.index: g.name for g in body.vertex_groups}
    weight = lambda prefix: np.array([sum(g.weight for g in v.groups if names[g.group].startswith(prefix)) for v in me.vertices])
    arm, leg = weight(('upper_arm.', 'forearm.', 'hand.')), weight(('thigh.', 'shin.', 'foot.'))
    z = co[:, 2]
    soft = lambda d: np.clip(0.5 + d/HEM_SOFT, 0.0, 1.0)            # d > 0 dentro
    # busto e bacino: dal collo in giu'; maniche: solo l'omero sopra l'orlo; gambe: solo la coscia sopra l'orlo
    torso = (arm < 0.5) & (leg < 0.5)
    sleeve = (arm >= 0.5) & (z >= SLEEVE_HEM - 0.2)
    shorts = (leg >= 0.5) & (z >= LEG_HEM - 0.2)
    cut = np.where(arm >= 0.5, SLEEVE_HEM, np.where(leg >= 0.5, LEG_HEM, -9.0))
    inside = np.where(torso, 1.0, soft(z - cut))
    inside = np.minimum(inside, soft(SUIT_NECK - z))
    trim = np.zeros(n)
    hem_dist = np.where(torso, 9.0, z - cut)                          # distanza sopra l'orlo (maniche e gambe)
    trim = np.maximum(trim, np.where(~torso, soft(TRIM - hem_dist) * soft(hem_dist), 0.0))
    neck = soft(z - (SUIT_NECK - TRIM)) * soft(SUIT_NECK - z)         # anello turchese attorno al collo
    trim = np.maximum(trim, np.where(torso, neck, 0.0))
    trim = np.minimum(trim, inside)
    suit_w = me.attributes['suit_w']; suit_w2 = me.attributes['suit_w2']; arms = me.attributes['suit_arm']
    suit_w.data.foreach_set('value', inside); suit_w2.data.foreach_set('value', trim)
    cover = inside > SUIT_THRESHOLD
    arms.data.foreach_set('value', np.where(cover & (arm >= 0.5), 0.0, np.array([a.value for a in arms.data])))
    me.update()
    info.update({'suit': int(cover.sum()), 'trim': int((trim > SUIT_THRESHOLD).sum())})
    return info


# ---------- chioma a ciocche: castana, bagnata, tirata indietro dall'attaccatura a V (riga e larghezza lette dal turnaround) ----------
# Ogni ciocca parte dall'attaccatura del turnaround, segue la curva del cranio a x costante (lisce, parallele, un po' piu'
# vicine verso la nuca) e poi scende lunga sulla schiena. Niente calotta liscia a vista: le ciocche coprono tutto il cranio.
# Ai lati la chioma parte da dietro l'orecchio e cade ai due lati del collo, come nel turnaround.
HAIR_HEM = 1.00             # quota dell'orlo dietro (meta' schiena)
HAIR_FAN = 0.30             # apertura a ventaglio delle ciocche dall'attaccatura alla nuca
HAIR_SIDE_HEM = 1.20        # quota dell'orlo delle ciocche ai lati del collo (davanti)
CONCEPT_CHIN_ROW, CONCEPT_EYE_ROW = 357, 292     # righe del turnaround (fronte): mento e occhi
HEAD_SX = 0.0033            # unita' del rig per px del turnaround in orizzontale (occhi a +-0,138)
HAIRLINE_STEP = 9           # px del turnaround tra due ciocche sull'attaccatura


exec(open(os.path.join(BLEND_DIR, 'chioma_attaccatura.py'), encoding='utf-8').read())
_SPEC = {}


def surfer_hair_spec(c, h, z_chin):
    hairline = hairline_from_concept(class_concept(), face_row=300, step=HAIRLINE_STEP)
    return hairline_hair_spec(c, h, z_chin, hairline, chin_row=CONCEPT_CHIN_ROW, eye_row=CONCEPT_EYE_ROW, sx=HEAD_SX, step=HAIRLINE_STEP,
                              hem=HAIR_HEM, side_hem=HAIR_SIDE_HEM, fan=HAIR_FAN, store=_SPEC)


def surfer_hair_post(hair):
    return alternate_strand_materials(hair, _SPEC['paths'])


HAIR_POST = surfer_hair_post
HAIR_LOCKS = surfer_hair_spec


# ---------- tavola da surf e cavigliera ----------
BOARD_LENGTH, BOARD_WIDTH, BOARD_THICK = 1.45, 0.30, 0.05   # unita' del rig: piantata arriva alla bocca, come nelle pose di reazione
# (lunga 0,98 arrivava alla vita: non poteva farle da schermo ne' reggerle la fronte; scelta dell'utente)
BOARD_STRIPE = 0.16                                          # mezza larghezza della striscia crema (frazione della mezza larghezza della tavola)
BOARD_GRID = (22, 6)


def build_board(rig):
    """tavola lungo l'asse y locale (naso verso -y, davanti), faccia verso +z; striscia crema al centro, pinna sul fondo;
    origine al centro. Ritorna l'oggetto 'Board' (figlio di Root, senza ossa: la posa lo piazza di volta in volta)"""
    old = bpy.data.objects.get('Board')
    if old: bpy.data.objects.remove(old, do_unlink=True)
    nu, nv = BOARD_GRID; L, W, T = BOARD_LENGTH/2, BOARD_WIDTH/2, BOARD_THICK/2
    verts, faces, mat = [], [], []
    idx = {}
    for side in (1, -1):                     # faccia superiore e inferiore
        for i in range(nu + 1):
            u = i/nu*2 - 1                   # -1 naso ... +1 coda
            half = W*(1 - abs(u)**2.2)**0.55 if abs(u) < 1 else 0.0        # forma a fuso con punte arrotondate
            for j in range(-nv, nv + 1):
                v = j/nv
                x = v*half; rail = 1 - abs(v)**2.5
                z = side*T*(0.25 + 0.75*rail)*(1 - 0.55*abs(u)**3)
                idx[(side, i, j)] = len(verts); verts.append((x, u*L, z))
    for side in (1, -1):
        for i in range(nu):
            for j in range(-nv, nv):
                a, b, c, d = idx[(side, i, j)], idx[(side, i, j + 1)], idx[(side, i + 1, j + 1)], idx[(side, i + 1, j)]
                faces.append((a, b, c, d) if side == 1 else (d, c, b, a))
                mat.append(1 if (side == 1 and abs((j + 0.5)/nv) < BOARD_STRIPE*1.0 + 0.04) else 0)
    # bordo: le due facce coincidono ai lati (x = +-half in j = +-nv): chiudo i fianchi
    for i in range(nu):
        for j in (-nv, nv):
            a, b = idx[(1, i, j)], idx[(1, i + 1, j)]; c, d = idx[(-1, i + 1, j)], idx[(-1, i, j)]
            faces.append((a, b, c, d) if j == nv else (d, c, b, a)); mat.append(0)
    me = bpy.data.meshes.new('Board'); me.from_pydata(verts, [], faces); me.update()
    me.materials.append(bpy.data.materials['Board']); me.materials.append(bpy.data.materials['BoardStripe']); me.materials.append(bpy.data.materials['BoardStripe'])
    for f, m in zip(me.polygons, mat): f.material_index = m; f.use_smooth = True
    # pinna centrale: triangolo curvo sul fondo, vicino alla coda
    fin = [(0, L*0.72, -T), (0, L*0.86, -T), (0, L*0.90, -T - 0.075), (0, L*0.76, -T - 0.075)]
    base = len(me.vertices)
    bm = bmesh.new(); bm.from_mesh(me)
    vs = [bm.verts.new(p) for p in [(-0.006, y, z) for _, y, z in fin] + [(0.006, y, z) for _, y, z in fin]]
    bm.faces.new((vs[0], vs[1], vs[2], vs[3])); bm.faces.new((vs[7], vs[6], vs[5], vs[4]))
    for k in range(4): bm.faces.new((vs[k], vs[(k + 1) % 4], vs[4 + (k + 1) % 4], vs[4 + k]))
    for f in bm.faces:
        if f.index >= len(faces): f.material_index = 2
    bm.to_mesh(me); bm.free(); me.update()
    ob = bpy.data.objects.new('Board', me); bpy.data.objects['Body'].users_collection[0].objects.link(ob)
    ob.parent = bpy.data.objects['Root']
    return ob


def build_leash_cuff(rig):
    """cavigliera della tavola: fascia nera con bordino turchese attorno alla caviglia destra, legata all'osso 'shin.R'"""
    for n in ('Cuff',):
        old = bpy.data.objects.get(n)
        if old: bpy.data.objects.remove(old, do_unlink=True)
    bpy.context.view_layer.update()
    sb = rig.pose.bones['shin.R']; tail = rig.matrix_world @ sb.tail
    bm = bmesh.new()
    bmesh.ops.create_cone(bm, cap_ends=False, segments=14, radius1=0.062, radius2=0.062, depth=0.055)
    me = bpy.data.meshes.new('Cuff'); bm.to_mesh(me); bm.free()
    me.materials.append(bpy.data.materials['Leash'])
    for f in me.polygons: f.use_smooth = True
    ob = bpy.data.objects.new('Cuff', me); bpy.data.objects['Body'].users_collection[0].objects.link(ob)
    ob.location = (tail.x, tail.y + 0.01, tail.z + 0.05)
    bpy.context.view_layer.update(); parent_to_bone(ob, rig, 'shin.R')
    return [round(x, 3) for x in ob.matrix_world.translation]


def class_extras(cc, rig, body, head):
    return {'board': len(build_board(rig).data.vertices), 'cuff': build_leash_cuff(rig)}


exec(open(os.path.join(BLEND_DIR, 'surfista_animazioni.py'), encoding='utf-8').read())
