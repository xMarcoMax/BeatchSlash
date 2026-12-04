"""Ricetta della Bagnina (classe di nemica): corpo della nemica base atletico e formoso, costume intero rosso a V profondo con
dietro a perizoma, tracolla nera con salvagente rosso e bianco sul fianco sinistro, fischietto al collo, capelli neri con
riga laterale e lunga treccia davanti alla spalla destra.
Dopo blender_pipeline.py, su nemica.blend salvato come bagnina.blend:
    exec(open(os.path.join(BLEND_DIR, 'bagnina_modello.py'), encoding='utf-8').read())
    make_class('body'); salvare; make_class('hair'); salvare; make_class('extras'); salvare
Le pose stanno in bagnina_animazioni.py (caricato in fondo a questo file).
"""
exec(open(os.path.join(BLEND_DIR, 'classi_modello.py'), encoding='utf-8-sig').read())
exec(open(os.path.join(BLEND_DIR, 'chioma_attaccatura.py'), encoding='utf-8').read())
from mathutils import Matrix

CLASS_NAME = 'enemy_lifeguard'
GIRL_CONCEPT = os.path.normpath(os.path.join(BLEND_DIR, '../../Assets/ConceptArt/Enemies/enemy_lifeguard_turnaround.png'))
PALETTES = {'Suit': ['#3a0408', '#8a0c12', '#e01420', '#ff5a5a'],
            'Suit2': ['#3a0408', '#8a0c12', '#e01420', '#ff5a5a'],
            'Skin': ['#7a3c10', '#b86a22', '#e08c38', '#ffb05a'],
            'Strap': ['#0a0a0e', '#1c1c24', '#33333d', '#5a5a66'],
            'BuoyBand': ['#a0a0b0', '#d8d8e8', '#f4f4fa', '#ffffff'],
            'Whistle': ['#5a5a6a', '#9a9aaa', '#c8c8d8', '#ffffff']}
PALETTES.update(strand_ramps(['#050507', '#14141a', '#26262e', '#454550']))      # toni dell'atlante: 14141a, 26262e, 454550
FROM_BASE_MODEL = True
HEAD_SCALP_PAINT = False                        # l'attaccatura la fanno solo le ciocche
BODY_WIDEN = (1.05, 1.02)
LIMB_THICKEN = {'upper_arm.': 1.08, 'forearm.': 1.05, 'thigh.': 1.10, 'shin.': 1.06}     # braccia e gambe forti del concept
BODY_VOLUMES = (0.05, 0.055)
CHIN_ROW, HAIRLINE_ROW = 348, 205               # righe del turnaround (fronte)
CONCEPT_CHIN_ROW, CONCEPT_EYE_ROW, HEAD_SX = 348, 283, 0.0043
PART_COLOR = '#14141a'


def girl_classify(c):
    """zone del turnaround della Bagnina: 1 pelle ambrata, 2 capelli neri, 3 costume rosso"""
    r, g, b = c[..., 0], c[..., 1], c[..., 2]
    gr, br = g/np.maximum(r, 1e-3), b/np.maximum(r, 1e-3)
    red = (r > 0.55) & (gr < 0.34) & (br < 0.34)
    skin = (r > 0.5) & (gr >= 0.38) & (gr < 0.85) & (br < 0.55) & ~red
    hair = (c.max(2) < 0.34) & ~red
    return np.select([skin, hair, red], [1, 2, 3], 0)


# ---------- costume intero a V profondo, dietro a perizoma: regioni sul corpo (coordinate locali del corpo), non bande del turnaround ----------
# Il torso del corpo base e' stretto e le braccia pesano sui fianchi gia' oltre |x| 0,1: le fasce lette dal turnaround lasciavano
# chiazze. Qui il costume e' tutto il torso non pesato sulle braccia, tra l'orlo delle gambe (sgambato alto) e il collo, con la V
# davanti, la schiena aperta (restano due bretelle sottili) e il dietro a perizoma.
SUIT_FROM_CONCEPT = False
SUIT_BANDS = []
SUIT_BAND_SOFT = 0.0
V_BOTTOM, V_SLOPE = 1.00, 0.20       # fondo della V davanti (z) e quanto si apre per ogni unita' di z
NECK_TOP, STRAP_X = 1.30, (0.082, 0.118)   # sopra NECK_TOP resta solo il laccio, tra queste |x|
BACK_OPEN = 1.04                     # dietro, sopra questa z solo le bretelle
LEG_CUT = (0.78, 0.95)               # orlo gamba davanti: z = LEG_CUT[0] + LEG_CUT[1]*|x| (sgambato alto sui fianchi)
THONG = (0.040, 0.45)                # dietro: semi-larghezza del perizoma = THONG[0] + THONG[1]*(z - 0.77)
HEM_SOFT = 0.010
_apply_base = apply_class_suit


def apply_class_suit(cc, body):
    info = _apply_base(cc, body)
    me = body.data; n = len(me.vertices)
    co = np.empty(n*3); me.vertices.foreach_get('co', co); co = co.reshape(n, 3)
    names = {g.index: g.name for g in body.vertex_groups}
    arm = np.array([sum(g.weight for g in v.groups if names[g.group].startswith(('upper_arm.', 'forearm.', 'hand.'))) for v in me.vertices])
    x, y, z = np.abs(co[:, 0]), co[:, 1], co[:, 2]
    front = y <= 0
    soft = lambda d: np.clip(0.5 + d/HEM_SOFT, 0.0, 1.0)          # d > 0 dentro
    # davanti: sopra il laccio, la V, sotto l'orlo delle gambe
    v_half = np.maximum(0.0, (z - V_BOTTOM)*V_SLOPE)
    top_front = np.where(z > NECK_TOP, np.minimum(soft(x - STRAP_X[0]), soft(STRAP_X[1] - x)), soft(x - v_half))
    leg_front = soft(z - (LEG_CUT[0] + LEG_CUT[1]*x))
    f = np.minimum(top_front, leg_front)
    # dietro: bretelle sopra BACK_OPEN, perizoma sotto
    top_back = np.where(z > BACK_OPEN, np.minimum(soft(x - STRAP_X[0]), soft(STRAP_X[1] - x)), 1.0)
    thong = soft(THONG[0] + THONG[1]*np.maximum(z - 0.77, 0.0) - x)*soft(z - 0.77)
    b_ = np.minimum(top_back, np.where(z > BACK_OPEN, 1.0, thong))
    w = np.where(front, f, b_)*soft(1.395 - z)                      # il collo resta pelle
    w = np.where(arm >= 0.5, 0.0, w)
    me.attributes['suit_w'].data.foreach_set('value', w); me.attributes['suit_w2'].data.foreach_set('value', np.zeros(n))
    me.update()
    info.update({'suit': int((w > SUIT_THRESHOLD).sum())})
    return info


# ---------- chioma: nera, riga laterale, volume ai lati del viso che rientra a cupola alle punte; la treccia e' un oggetto a parte ----------
HAIR_HEM, HAIR_SIDE_HEM = 1.27, 1.27
GATHER = (-0.14, 0.11, 1.26)          # dove tutti i capelli di dietro e del lato destro si raccolgono nella treccia
BELL = (1.12, 1.22, 1.00)           # raggio relativo del volume laterale: cima, punto piu' largo, punte (rientrano)
FACE_HALF_DEG = 64
_SPEC = {}


def lifeguard_hair_spec(c, h, z_chin):
    hairline = hairline_from_concept(class_concept(), face_row=CONCEPT_EYE_ROW, half=88, step=9)
    spec = hairline_hair_spec(c, h, z_chin, hairline, chin_row=CONCEPT_CHIN_ROW, eye_row=CONCEPT_EYE_ROW, sx=HEAD_SX, step=9, hem=HAIR_HEM,
                              hem_var=0.05, side_hem=HAIR_SIDE_HEM, fan=0.18, out_k=1.07, flare=-0.04, side_count=0, r0=0.046, drift=-0.10, gather=GATHER,
                              cap={'scale': 1.05, 'front': 0.78, 'back': -0.9})
    paths = spec['paths']; FACE_HALF = math.radians(FACE_HALF_DEG)
    def smooth(x):
        x = max(0.0, min(1.0, x)); return x*x*(3 - 2*x)
    def radius(t, k_top, k_peak, k_tuck):
        return k_top + (k_peak - k_top)*smooth(t/0.55) if t < 0.55 else k_peak + (k_tuck - k_peak)*smooth((t - 0.55)/0.45)
    def skull(ang, el, k):
        return Vector((h.x*k*math.sin(el)*math.sin(ang), c.y + h.y*k*math.sin(el)*math.cos(ang), c.z + h.z*k*math.cos(el)))
    # volume dietro e ai lati: ciocche larghe dal vertice, gonfie a meta' e rientranti verso le punte
    for layer in (0, 1):
        for i, a in enumerate(range(-112, 113, 14)):
            ang = math.radians(a + (7 if layer else 0))
            side = min(1.0, max(0.0, (abs(ang) - math.radians(60))/math.radians(50)))
            end = 1.20 + 0.14*max(0.0, min(1.0, (ang + 0.8)/1.6))      # orlo obliquo: basso a destra (verso la treccia), alto a sinistra
            pts = [tuple(skull(ang, math.radians(6 + 4*layer + (100 - 6 - 4*layer)*k/10), BELL[0] + 0.02*layer)) for k in range(11)]
            ps = Vector(pts[-1])
            free = max(0.0, min(1.0, (ang - 0.3)/0.9))          # 0 = si raccoglie nella treccia (dietro e lato destro), 1 = cade libera (lato sinistro)
            for k in range(1, 25):
                t = k/24; kk = radius(t, *BELL); g = (1.0 - free)*(max(0.0, (t - 0.15)/0.85)**1.1)
                x, y, z = h.x*kk*math.sin(ang), c.y + h.y*kk*0.9*math.cos(ang), ps.z + (end - ps.z)*t
                pts.append((x + (GATHER[0] - x)*g, y + (GATHER[1] - y)*g, z + (GATHER[2] - z)*g))
            n = len(pts); rr = [0.062*(1.0 if j/(n - 1) < 0.5 else max(0.45 if free < 0.5 else 0.14, 1 - (j/(n - 1) - 0.5)/0.5*0.86)) for j in range(n)]
            paths.append({'pts': pts, 'r': rr})
    _SPEC['paths'] = paths
    return spec


def lifeguard_hair_post(hair):
    return alternate_strand_materials(hair, _SPEC['paths'])


HAIR_LOCKS = lifeguard_hair_spec
HAIR_POST = lifeguard_hair_post


# ---------- accessori: tracolla con salvagente, fischietto con catenina, treccia ----------
def _tube(name, pts, radius, material, bone, rig, sides=6, taper=False):
    old = bpy.data.objects.get(name)
    if old: bpy.data.objects.remove(old, do_unlink=True)
    verts, faces, _ = tube_arrays([{'pts': pts, 'r': [radius*(1.0 if not taper else max(0.4, 1 - 0.6*i/(len(pts) - 1))) for i in range(len(pts))]}], sides)
    me = bpy.data.meshes.new(name); me.from_pydata(verts, [], faces); me.update(); me.materials.append(bpy.data.materials[material])
    for f in me.polygons: f.use_smooth = True
    ob = bpy.data.objects.new(name, me); bpy.data.objects['Body'].users_collection[0].objects.link(ob)
    parent_to_bone(ob, rig, bone)
    return ob


def build_strap_and_buoy(rig):
    """tracolla nera dalla spalla destra, in diagonale sul petto e sulla schiena, al fianco sinistro; salvagente appeso al fianco"""
    bpy.context.view_layer.update()
    loop = [(-0.17, 0.02, 1.30), (-0.12, -0.15, 1.20), (-0.02, -0.19, 1.06), (0.11, -0.18, 0.92), (0.22, -0.10, 0.82), (0.25, 0.03, 0.80),
            (0.22, 0.14, 0.86), (0.10, 0.19, 1.00), (-0.03, 0.19, 1.14), (-0.14, 0.12, 1.27), (-0.17, 0.02, 1.30)]
    out = {'strap': len(_tube('Strap', loop, 0.018, 'Strap', 'spine', rig, sides=5).data.vertices)}
    # salvagente: capsula con fascia bianca al centro, appesa a un anello nel punto piu' basso della tracolla
    old = bpy.data.objects.get('Buoy')
    if old: bpy.data.objects.remove(old, do_unlink=True)
    bm = bmesh.new(); L, Rr = 0.25, 0.048
    for z0, z1, m in ((-L/2, -L*0.13, 0), (-L*0.13, L*0.13, 1), (L*0.13, L/2, 0)):
        geo = bmesh.ops.create_cone(bm, cap_ends=True, segments=12, radius1=Rr, radius2=Rr, depth=z1 - z0, matrix=Matrix.Translation((0, 0, (z0 + z1)/2)))['verts']
        for v in geo:
            for f in v.link_faces: f.material_index = m
    me = bpy.data.meshes.new('Buoy'); bm.to_mesh(me); bm.free()
    me.materials.append(bpy.data.materials['Suit']); me.materials.append(bpy.data.materials['BuoyBand'])
    for f in me.polygons: f.use_smooth = True
    ob = bpy.data.objects.new('Buoy', me); bpy.data.objects['Body'].users_collection[0].objects.link(ob)
    ob.location = (0.265, -0.05, 0.65); ob.rotation_euler = (R(8), 0, R(-6))
    bpy.context.view_layer.update(); parent_to_bone(ob, rig, 'hips')
    out['buoy'] = [round(v, 3) for v in ob.matrix_world.translation]
    return out


def build_whistle(rig):
    """fischietto d'argento sul petto con la catenina sottile al collo"""
    bpy.context.view_layer.update()
    chain = [(-0.075, -0.13, 1.345), (-0.045, -0.17, 1.24), (0.0, -0.185, 1.14), (0.045, -0.17, 1.24), (0.075, -0.13, 1.345)]
    _tube('WhistleChain', chain, 0.007, 'Whistle', 'chest', rig, sides=4)
    old = bpy.data.objects.get('Whistle')
    if old: bpy.data.objects.remove(old, do_unlink=True)
    bm = bmesh.new()
    bmesh.ops.create_cube(bm, size=1.0, matrix=Matrix.Translation((0, -0.195, 1.11))@Matrix.Diagonal((0.055, 0.04, 0.075, 1.0)))
    me = bpy.data.meshes.new('Whistle'); bm.to_mesh(me); bm.free(); me.materials.append(bpy.data.materials['Whistle'])
    ob = bpy.data.objects.new('Whistle', me); bpy.data.objects['Body'].users_collection[0].objects.link(ob)
    parent_to_bone(ob, rig, 'chest')
    return {'whistle': [round(v, 3) for v in ob.matrix_world.translation]}


def build_braid(rig):
    """treccia a tre capi: tre tubi intrecciati attorno a una guida che parte da dietro l'orecchio destro e scende davanti alla spalla; elastico rosso"""
    for n in [o.name for o in bpy.data.objects if o.name.startswith('Braid')]: bpy.data.objects.remove(bpy.data.objects[n], do_unlink=True)
    bpy.context.view_layer.update()
    guide = [Vector(p) for p in ((-0.13, 0.11, 1.28), (-0.185, 0.03, 1.37), (-0.215, -0.07, 1.30), (-0.20, -0.14, 1.17), (-0.18, -0.16, 1.04), (-0.165, -0.16, 0.94))]   # dal punto di raccolta sopra la spalla destra, poi giu' sul petto, piu' all'interno
    # curva lisciata
    samples = []
    for i in range(48):
        u = i/47*(len(guide) - 1); k = min(int(u), len(guide) - 2); f = u - k
        p0, p1, p2, p3 = guide[max(k - 1, 0)], guide[k], guide[k + 1], guide[min(k + 2, len(guide) - 1)]
        samples.append(0.5*((2*p1) + (-p0 + p2)*f + (2*p0 - 5*p1 + 4*p2 - p3)*f*f + (-p0 + 3*p1 - 3*p2 + p3)*f**3))
    names = []
    for strand in range(3):
        pts = []
        for i, p in enumerate(samples):
            t = (samples[min(i + 1, len(samples) - 1)] - samples[max(i - 1, 0)]).normalized()
            ref = Vector((0, 1, 0)) if abs(t.y) < 0.9 else Vector((1, 0, 0))
            u = t.cross(ref).normalized(); v = t.cross(u)
            a = 2*math.pi*strand/3 + i*0.55
            pts.append(tuple(p + (u*math.cos(a) + v*math.sin(a))*0.042))
        names.append(_tube('Braid%d' % strand, pts, 0.050, ('Hair', 'HairHi', 'HairDark')[strand], 'hair', rig, sides=6, taper=True).name)
    # elastico rosso in fondo
    bm = bmesh.new(); bmesh.ops.create_cone(bm, cap_ends=False, segments=10, radius1=0.05, radius2=0.05, depth=0.035, matrix=Matrix.Translation(samples[-3]))
    me = bpy.data.meshes.new('BraidTie'); bm.to_mesh(me); bm.free(); me.materials.append(bpy.data.materials['Suit'])
    ob = bpy.data.objects.new('BraidTie', me); bpy.data.objects['Body'].users_collection[0].objects.link(ob); parent_to_bone(ob, rig, 'hair')
    return {'braid': names}


def class_extras(cc, rig, body, head):
    out = build_strap_and_buoy(rig); out.update(build_whistle(rig)); out.update(build_braid(rig))
    return out


exec(open(os.path.join(BLEND_DIR, 'bagnina_animazioni.py'), encoding='utf-8').read())
