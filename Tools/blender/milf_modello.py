"""Ricetta della MILF (classe di nemica): corpo della nemica base formoso, bikini retro bordeaux (reggiseno a triangolo,
slip a vita alta sgambato, dietro a perizoma), collana di perle, orecchini di perle, chioma ramata voluminosa a caschetto
scalato con grande ciuffo da una riga laterale e punte arricciate in fuori.
Dopo blender_pipeline.py, su nemica.blend salvato come milf.blend:
    exec(open(os.path.join(BLEND_DIR, 'milf_modello.py'), encoding='utf-8').read())
    make_class('body'); salvare; make_class('hair'); salvare; make_class('extras'); salvare
Le pose stanno in milf_animazioni.py (caricato in fondo a questo file).
"""
exec(open(os.path.join(BLEND_DIR, 'classi_modello.py'), encoding='utf-8-sig').read())

CLASS_NAME = 'enemy_milf'
GIRL_CONCEPT = os.path.normpath(os.path.join(BLEND_DIR, '../../Assets/ConceptArt/Enemies/enemy_milf_turnaround.png'))
PALETTES = {
            'Suit': ['#2a050c', '#5c0e1c', '#8a1a2c', '#c04058'],
            'Skin': ['#b8602e', '#e08a52', '#fca06a', '#ffc698'],
            'Pearl': ['#8a8aa0', '#c8c8da', '#eeeef8', '#ffffff']}
exec(open(os.path.join(BLEND_DIR, 'chioma_attaccatura.py'), encoding='utf-8').read())
PALETTES.update(strand_ramps(['#3a1208', '#7a2a10', '#a8441c', '#d27a40']))      # toni dell'atlante: 7a2a10, a8441c, d27a40
FROM_BASE_MODEL = True
HEAD_SCALP_PAINT = False                        # l'attaccatura la fanno solo le ciocche
BODY_WIDEN = (1.0, 1.0)
BODY_VOLUMES = (0.05, 0.04)                     # in piu' della base: formosa, meno dell'Influencer e della boss
CHIN_ROW, HAIRLINE_ROW = 355, 215               # righe del turnaround (fronte)
PART_COLOR = '#a8441c'


def girl_classify(c):
    """zone del turnaround della MILF: 1 pelle, 2 capelli ramati, 3 bikini bordeaux"""
    r, g, b = c[..., 0], c[..., 1], c[..., 2]
    gr, br = g/np.maximum(r, 1e-3), b/np.maximum(r, 1e-3)
    white = (c.min(2) > 0.80) & (c.max(2) - c.min(2) < 0.14)
    suit = (r > 0.25) & (r < 0.62) & (gr < 0.22) & ~white
    hair = (r > 0.30) & (gr >= 0.22) & (gr < 0.46) & (br < 0.34) & ~white
    skin = (r > 0.62) & (gr >= 0.46) & (gr < 0.85) & (br < 0.72) & ~white
    return np.select([skin, hair, suit], [1, 2, 3], 0)


# ---------- bikini retro: triangoli sottili sul seno, slip a vita alta ai lati con taglio sgambato, dietro perizoma ----------
SUIT_FROM_CONCEPT = False
SUIT_BAND_SOFT = 6.0
SUIT_BANDS = [
    # (zona, vista, riga da, riga a, |x| al centro alla prima riga, variazione per riga, mezza larghezza[, crescita per riga]) in px del turnaround;
    # allargate per i 64 px (come nel bikini dell'Influencer): le forme del turnaround restano, i pixel di costume sono visibili
    (3, 'front', 400, 490, 42, -0.10, 18, 0.25),       # coppe a triangolo: apice in alto sul laccio, base larga in basso
    (3, 'front', 376, 410, 27, 0.8, 6),                # lacci al collo
    (3, 'back', 376, 490, 52, 0.0, 7),                 # bretelle dietro
    (3, 'back', 474, 492, 0, 0.0, 62),                 # fascia sotto le scapole
    (3, 'front', 534, 584, 67, -1.08, 9, 0.45),        # slip: lato alto a V, gamba sgambata
    (3, 'front', 580, 626, 24, -0.35, 24, -0.25),
    (3, 'back', 534, 584, 67, -1.46, 6),               # dietro: cordino sui fianchi
    (3, 'back', 560, 628, 0, 0.0, 19, -0.2),           # triangolo del perizoma
]
SUIT_BANDS = scale_bands(SUIT_BANDS, 1.1)       # fasce un po' piu' larghe delle misure del turnaround (a 64 px i triangoli sottili sparirebbero)


# ---------- chioma a ciocche: caschetto voluminoso scalato, a cupola ----------
# Le ciocche scendono dal vertice del cranio lungo meridiani, si gonfiano fino a meta' altezza e poi rientrano verso il collo
# (le punte si chiudono a cupola, come nel turnaround); davanti un grande ciuffo si solleva sopra la fronte dalla riga laterale
# e poi scende verso sinistra (di chi guarda).
HAIR_PART_ANG = math.pi - 0.38       # azimut della riga: davanti (pi) un po' verso +x (a destra di chi guarda)
HAIR_END = {'back': 1.35, 'side': 1.33, 'front': 1.33}     # quote delle punte (dietro, ai lati, vicino al viso)
HAIR_BELL = (1.20, 1.46, 1.13)       # fattore di raggio: cima, punto piu' largo (a ~55% della lunghezza), punte (rientrano)
FACE_HALF_DEG = 68                   # semiampiezza della finestra del viso davanti (azimut dal davanti)


def milf_hair_spec(c, h, z_chin):
    paths = []
    FACE_HALF = math.radians(FACE_HALF_DEG)
    def skull(ang, el, k):
        return Vector((h.x*k*math.sin(el)*math.sin(ang), c.y + h.y*k*math.sin(el)*math.cos(ang), c.z + h.z*k*math.cos(el)))
    def radii(n, r0, taper=0.5):
        return [r0*(1.0 if i/(n - 1) < taper else max(0.12, 1 - (i/(n - 1) - taper)/(1 - taper)*0.88)) for i in range(n)]
    def smooth(x):
        x = max(0.0, min(1.0, x)); return x*x*(3 - 2*x)
    def profile(t, k_top, k_peak, k_tuck):
        """raggio relativo lungo la parte che pende: si gonfia fino al punto piu' largo, poi rientra verso il collo"""
        return k_top + (k_peak - k_top)*smooth(t/0.55) if t < 0.55 else k_peak + (k_tuck - k_peak)*smooth((t - 0.55)/0.45)
    def hang(ps, ang, z_end, k_top, k_peak, k_tuck, wave, i, front_pull=0.0):
        out = []
        for k in range(1, 25):
            t = k/24; kk = profile(t, k_top, k_peak, k_tuck)
            out.append((h.x*kk*math.sin(ang) + wave*math.sin(2*math.pi*t*1.3 + i*0.9), c.y + h.y*kk*0.9*math.cos(ang) + front_pull*t,
                        ps.z + (z_end - ps.z)*t))
        return out
    def drape(ang0, el0, z_end, i=0, layer=0, r0=0.075, k_peak=None, k_tuck=None, wave=0.008):
        k_top, k_peak_, k_tuck_ = HAIR_BELL[0], HAIR_BELL[1], HAIR_BELL[2]
        k_peak = k_peak_ if k_peak is None else k_peak; k_tuck = k_tuck_ if k_tuck is None else k_tuck
        pts = []
        for k in range(11):
            s_ = k/10; pts.append(tuple(skull(ang0, math.radians(el0 + (100 - el0)*s_), k_top + 0.02*layer)))
        pts += hang(Vector(pts[-1]), ang0, z_end, k_top, k_peak, k_tuck, wave, i)
        return {'pts': pts, 'r': radii(len(pts), r0 - 0.004*layer)}
    # 1) dietro e ai lati: ciocche larghe dal vertice lungo i meridiani, tutto attorno tranne la finestra del viso
    angs = [math.radians(a) for a in range(-112, 113, 14)]
    for layer in (0, 1):
        for i, a in enumerate(angs):
            a2 = a + (math.radians(7) if layer else 0.0)
            side = min(1.0, max(0.0, (abs(a2) - math.radians(60))/math.radians(50)))       # 0 dietro ... 1 vicino al viso
            end = HAIR_END['back'] + (HAIR_END['front'] - HAIR_END['back'])*side**1.2 + 0.03*math.sin(i*1.7 + layer)
            paths.append(drape(a2, 5 + 4*layer, end, i=i, layer=layer))
    # 2) lato della riga (a destra di chi guarda): dalla riga scende dietro la tempia fino all'orecchio e oltre
    for j in range(4):
        pts = []; el0, el1 = 10 + 5*j, 78 + 3*j; a0, a1 = HAIR_PART_ANG - 0.10*j, math.pi - FACE_HALF - 0.05*j
        for k in range(11):
            s_ = k/10; pts.append(tuple(skull(a0 + (a1 - a0)*s_, math.radians(el0 + (el1 - el0)*s_**0.9), 1.10 + 0.04*math.sin(math.pi*s_) + 0.014*j)))
        pts += hang(Vector(pts[-1]), a1, HAIR_END['front'] - 0.02*j, 1.14, HAIR_BELL[1], HAIR_BELL[2], 0.008, j)
        paths.append({'pts': pts, 'r': radii(len(pts), 0.07 - 0.004*j)})
    # 3) ciuffo grande: dalla riga sale sopra la fronte (volume), poi scende verso -x e finisce sulla guancia sinistra di chi guarda
    for j in range(5):
        s0 = j/4
        el0, el1 = 12 + 3*s0, 42 + 6*s0
        a_end = math.pi + FACE_HALF + 0.14 + 0.08*j
        pts = []
        for k in range(13):
            s_ = k/12; el = math.radians(el0 + (el1 - el0)*s_**0.8)
            lift = 0.20*math.sin(math.pi*min(1.0, s_*1.15))**1.2                      # si solleva sopra la fronte e poi ricade
            pts.append(tuple(skull(HAIR_PART_ANG + (a_end - HAIR_PART_ANG)*s_, el, 1.12 + lift + 0.012*j)))
        pts += hang(Vector(pts[-1]), a_end, HAIR_END['front'] - 0.02*j, 1.20, HAIR_BELL[1] + 0.02, HAIR_BELL[2], 0.008, 20 + j)
        paths.append({'pts': pts, 'r': radii(len(pts), 0.086 - 0.005*j, 0.45)})
    _SPEC['paths'] = paths
    return {'cap': {'scale': 1.03, 'front': 0.80, 'back': -0.9}, 'paths': paths, 'sides': 6}


_SPEC = {}


def milf_hair_post(hair):
    """materiali alternati per ciocca (base, riflesso, base, scuro): le ciocche si leggono anche a 64 px"""
    me = hair.data; sides = 6
    me.materials.clear()
    for n in ('Hair', 'HairHi', 'HairDark'): me.materials.append(bpy.data.materials[n])
    tube = sum((len(p['pts']) - 1)*sides + sides for p in _SPEC['paths'])
    first = len(me.polygons) - tube; k = first; pattern = (0, 1, 0, 0, 2, 0)
    for i, p in enumerate(_SPEC['paths']):
        n = (len(p['pts']) - 1)*sides + sides
        for f in range(k, k + n): me.polygons[f].material_index = pattern[i % len(pattern)]
        k += n
    return {'tube_faces': tube}


HAIR_POST = milf_hair_post
HAIR_LOCKS = milf_hair_spec


# ---------- collana di perle e orecchini ----------
PEARL_R = 0.017
NECKLACE_CENTER, NECKLACE_R, NECKLACE_DROOP = (0.0, 0.0, 1.33), 0.112, 0.045


def _sphere(bm, center, r, seg=8, rings=6):
    bmesh.ops.create_uvsphere(bm, u_segments=seg, v_segments=rings, radius=r, matrix=Matrix.Translation(center))


def build_pearls(rig):
    for n in ('Pearls', 'Earrings'):
        old = bpy.data.objects.get(n)
        if old: bpy.data.objects.remove(old, do_unlink=True)
    bpy.context.view_layer.update()
    mat = bpy.data.materials['Pearl']
    out = {}
    bm = bmesh.new(); cx, cy, cz = NECKLACE_CENTER
    for i in range(19):
        a = math.pi*(1 + (i/18 - 0.5)*1.78)          # filo da dietro a sinistra, davanti, a dietro a destra (aperto dietro la nuca)
        x, y = math.sin(a)*NECKLACE_R, math.cos(a)*NECKLACE_R*0.95
        front = max(0.0, -math.cos(a))               # davanti la collana scende a V
        _sphere(bm, (x, cy + y, cz - NECKLACE_DROOP*front**2), PEARL_R)
    me = bpy.data.meshes.new('Pearls'); bm.to_mesh(me); bm.free(); me.materials.append(mat)
    for f in me.polygons: f.use_smooth = True
    ob = bpy.data.objects.new('Pearls', me); bpy.data.objects['Body'].users_collection[0].objects.link(ob)
    parent_to_bone(ob, rig, 'chest'); out['necklace'] = len(me.vertices)
    bm = bmesh.new()
    for s in (-1, 1): _sphere(bm, (s*0.322, 0.07, 1.46), 0.024)
    me = bpy.data.meshes.new('Earrings'); bm.to_mesh(me); bm.free(); me.materials.append(mat)
    for f in me.polygons: f.use_smooth = True
    ob = bpy.data.objects.new('Earrings', me); bpy.data.objects['Body'].users_collection[0].objects.link(ob)
    parent_to_bone(ob, rig, 'head'); out['earrings'] = len(me.vertices)
    return out


def class_extras(cc, rig, body, head):
    return build_pearls(rig)


from mathutils import Matrix
exec(open(os.path.join(BLEND_DIR, 'milf_animazioni.py'), encoding='utf-8').read())
