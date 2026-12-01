"""Ricetta della boss Miss Spiaggia (classe di nemica): turnaround, zone di colore, palette, statura, gioielli, capelli a catena
di ossa e animazioni (camminata da passerella, idle da regina, carezza, triplo bacio).
Dopo blender_pipeline.py, su nemica.blend salvato come boss.blend:
    exec(open(os.path.join(BLEND_DIR, 'boss_modello.py'), encoding='utf-8').read())
    make_class('body'); salvare; make_class('hair'); salvare; make_class('extras'); salvare
"""
exec(open(os.path.join(BLEND_DIR, 'classi_modello.py'), encoding='utf-8-sig').read())

CLASS_NAME = 'enemy_boss'
GIRL_CONCEPT = os.path.normpath(os.path.join(BLEND_DIR, '../../Assets/ConceptArt/Enemies/enemy_boss_turnaround.png'))
BODY_LENGTHEN = 1.15     # statura: corpo dal collo in giu' piu' lungo del 15% (2,13 in tutto contro 1,92 della base e 2,23 del ragazzo), stessa testa
TARGET_Z = 1.0           # centro della camera sulla figura piu' alta (come il ragazzo)
KEEP_BASE_HAIR = False   # chioma dal turnaround della boss (visual hull), non quella della base
CHIN_ROW, HAIRLINE_ROW = 290, 145     # le labbra magenta non sono pelle (mento letto troppo in alto) e la tiara si legge come pelle (attaccatura troppo in alto)
HAIR_XY_SCALE = 1.56     # la testa del concept e' piu' piccola di quella chibi: la chioma larga quanto la testa del modello (200 px del concept = 0,65)
BODY_WIDEN = (1.06, 1.06)  # fianchi e cosce piu' pieni, braccia e collo come la base
# Capelli nero-blu notte con riflessi blu, top e slip viola, anelli e gioielli oro (secondo colore del costume).
# Pelle piu' dorata e calda delle altre nemiche (turnaround approvato).
HAIR_CHAIN = 3                   # chioma a tre ossa in catena (hair, hair2, hair3): scorre come un fluido
HAIR_TIP = (0.0, 0.19, 0.90)     # fine dell'ultimo osso: l'orlo della chioma sui fianchi
PALETTES = {'Hair': ['#05050b', '#0b0f2a', '#16226a', '#3454b4'],
            'Suit': ['#3a1670', '#6a30b4', '#9a58e8', '#cfa2fa'],
            'Suit2': ['#7a4a08', '#c08214', '#eeb42a', '#fbe08a'],
            'Skin': ['#a8501f', '#d9792f', '#eba04a', '#f7c98a']}
FROM_BASE_MODEL = True   # corpo della nemica base, ritoccato con i volumi della boss: la chioma copre spalle e braccia nel concept
BODY_VOLUMES = (0.09, 0.10)   # seno e glutei in piu' della base (misure delle pose approvate: seno pieno, glutei tondi)
# Micro-bikini: nel concept le coppe e lo slip sono sottili (meno di 2 pixel di sprite, 1 pixel = circa 21 px del concept):
# fasce allargate per i 64 px, sempre senza fili (solo le due coppe unite dall'anello centrale e lo slip con due anelli)
SUIT_FROM_CONCEPT = False
SUIT_BAND_SOFT = 6
SUIT_BANDS = [(3, 'front', 344, 418, 40, 0.0, 42),                   # coppe piene, scollatura stretta al centro
              (4, 'front', 372, 394, 0, 0.0, 9),                     # anello d'oro tra le coppe
              (3, 'front', 486, 566, 0, 0.0, 74, -1.0),              # slip a triangolo
              (4, 'front', 484, 498, 66, 0.0, 7),                    # anelli d'oro ai fianchi
              (3, 'back', 494, 516, 0, 0.0, 78), (3, 'back', 514, 552, 0, 0.0, 40, -0.95)]
PART_COLOR = '#26398a'
STRAND_SCALE, STRAND_STRETCH, STRAND_DEPTH = 0.2, 4.0, 0.018      # onde larghe: capelli mossi come nel turnaround
HAIR_BLUR = 1                    # sfumatura del volume: con 0 la chioma usciva come un guscio sottile e sfrangiato
HAIR_BEHIND = 0.3


# ---------- chioma a ciocche dal turnaround: nero-blu notte, lunga fino ai fianchi, ondulata, ciocche davanti sulle spalle ----------
HAIR_HEM = 0.93          # quota dell'orlo della chioma dietro (fianchi, come nel turnaround)


def boss_hair_spec(c, h, z_chin):
    sc = 1.10; paths = []
    def scalp(ang, el):       # ang: azimut (0 = dietro, verso +y), el: angolo dalla verticale
        return Vector((h.x*sc*math.sin(el)*math.sin(ang), c.y + h.y*sc*math.sin(el)*math.cos(ang), c.z + h.z*sc*math.cos(el)))
    def y_back(z):            # la chioma segue la curva della schiena e dei glutei
        k = min(1.0, max(0.0, (c.z - 0.35 - z)/(c.z - 0.35 - HAIR_HEM)))
        return 0.13 + 0.24*k*k*(3 - 2*k)
    def radii(n, r0, taper_from=0.55):
        return [r0*(1.0 if i/(n - 1) < taper_from else max(0.3, 1 - (i/(n - 1) - taper_from)/(1 - taper_from)*0.75)) for i in range(n)]
    # ciocche dietro: due strati sfalsati, piu' lunghe al centro, orlo ondulato
    N = 15
    for layer in (0, 1):
        for i in range(N):
            u = i/(N - 1)*2 - 1 + (0.5/(N - 1)*2 if layer else 0)
            u = max(-1.0, min(1.0, u)); ang = u*math.radians(105); el0 = math.radians(18 + 40*abs(u))
            pts = [tuple(scalp(ang, el0 + (math.radians(100) - el0)*k/9)) for k in range(10)]
            ps = Vector(pts[-1]); z_end = HAIR_HEM - 0.05*(1 - abs(u)) + 0.07*math.sin(i*1.7 + layer*2.1) - 0.02
            flare = 0.18 + 0.05*math.sin(i*0.9)
            for k in range(1, 31):
                t = k/30; z = ps.z + (z_end - ps.z)*t
                x = ps.x*(1 + flare*t) + 0.03*(0.4 + 0.6*t)*math.sin(2*math.pi*t*(ps.z - z_end)/0.30 + i*0.8 + layer)
                y = ps.y + (y_back(z) - ps.y)*min(1.0, t*2.2) + layer*0.035
                pts.append((x, y, z))
            paths.append({'pts': pts, 'r': radii(len(pts), 0.052 - 0.006*layer)})
    # ciocche davanti: dalle tempie scendono ai lati del viso e davanti alle spalle fino al petto, ondulate
    for s in (-1, 1):
        for j in range(3):
            ang = s*math.radians(98 + 9*j); el0 = math.radians(52 + 4*j)
            pts = [tuple(scalp(ang, el0 + (math.radians(96) - el0)*k/8)) for k in range(9)]
            ps = Vector(pts[-1]); z_end = 1.20 - 0.07*j; x_end = s*(0.29 - 0.015*j)
            for k in range(1, 28):
                t = k/27; z = ps.z + (z_end - ps.z)*t
                x = ps.x + (x_end - ps.x)*t + s*0.03*math.sin(2*math.pi*t*1.3 + j)*t
                y = ps.y + (-0.15 - 0.02*j - ps.y)*min(1.0, t*1.8)
                pts.append((x, y, z))
            paths.append({'pts': pts, 'r': radii(len(pts), 0.042 - 0.004*j, 0.6)})
    return {'cap': {'scale': 1.07, 'front': 0.22, 'back': -0.62}, 'paths': paths, 'sides': 6}


HAIR_LOCKS = boss_hair_spec


def girl_classify(c):
    r, g, b = c[..., 0], c[..., 1], c[..., 2]
    gr, br = g/np.maximum(r, 1e-3), b/np.maximum(r, 1e-3)
    mx = c.max(2)
    suit = (r > 0.35) & (b > r*1.1) & (b > g*1.5)                       # viola: le sfumature blu dei capelli hanno rosso basso
    gold = (r > 0.7) & (gr >= 0.72) & (br < 0.42) & ~suit               # oro: verde alto e blu basso; il riflesso della pelle ha blu >= 0,5
    skin = (r > 0.6) & (gr > 0.45) & (gr < 0.9) & (br < 0.8) & ~gold & ~suit
    blue = (b > 0.4) & (r < 0.4) & (b > g*1.3)                          # riflessi blu dei capelli
    hair = ((mx < 0.62) | blue) & ~suit & ~(r > b*1.6) & ~skin & ~gold  # nero e blu notte; il contorno bruno ha rosso > blu
    return np.select([skin, hair, suit, gold], [1, 2, 3, 4], 0)


# ---------- gioielli: tiara a conchiglia con gemme, cerchi alle orecchie, bracciali e cavigliere (oro) ----------
GOLD, GEM = 'Suit2', 'Gem'            # materiale oro = secondo colore del costume (PALETTES), gemme magenta piatte
GEM_COLOR = '#e8307c'
TIARA_ELEVATION = 0.64                # quota del cerchio della tiara sul cranio (0 = equatore della testa, 1 = vertice)
TIARA_SPIKES = ((0, 0.17), (1, 0.13), (-1, 0.13), (2, 0.09), (-2, 0.09))      # (indice laterale, altezza della conchiglia)
TIARA_STEP = math.radians(26)         # distanza angolare tra due punte
HOOP_RADIUS, HOOP_TUBE = 0.062, 0.012
BRACELET_RADIUS, BRACELET_TUBE = 0.056, 0.014
ANKLET_RADIUS, ANKLET_TUBE = 0.066, 0.012


def _remove(*names):
    for n in names:
        o = bpy.data.objects.get(n)
        if o: bpy.data.objects.remove(o, do_unlink=True)


def _link(name, verts, faces, material):
    mesh = bpy.data.meshes.new(name); mesh.from_pydata(verts, [], faces); mesh.update(); mesh.materials.append(material)
    ob = bpy.data.objects.new(name, mesh); bpy.data.objects['Body'].users_collection[0].objects.link(ob)
    return ob


def _torus(name, center, axis, major, minor, material, segments=(20, 6)):
    """anello (toro) attorno a `axis`, centro `center` in coordinate mondo"""
    c = Vector(center); w = Vector(axis).normalized(); u = w.orthogonal().normalized(); v = w.cross(u)
    n1, n2 = segments; verts, faces = [], []
    for i in range(n1):
        a = 2*math.pi*i/n1; ring = u*math.cos(a) + v*math.sin(a)
        for j in range(n2):
            b = 2*math.pi*j/n2
            verts.append(c + ring*(major + minor*math.cos(b)) + w*(minor*math.sin(b)))
    for i in range(n1):
        for j in range(n2):
            faces.append((i*n2 + j, i*n2 + (j + 1) % n2, ((i + 1) % n1)*n2 + (j + 1) % n2, ((i + 1) % n1)*n2 + j))
    return _link(name, verts, faces, material)


def _head_box(head):
    pts = [head.matrix_world @ Vector(c) for c in head.bound_box]
    lo = Vector((min(p.x for p in pts), min(p.y for p in pts), min(p.z for p in pts)))
    hi = Vector((max(p.x for p in pts), max(p.y for p in pts), max(p.z for p in pts)))
    return (lo + hi)/2, (hi - lo)/2


def build_tiara(rig, head):
    """tiara a conchiglia sulla testa: arco d'oro sopra la fronte con cinque punte (la centrale piu' alta) e tre gemme"""
    _remove('Tiara', 'TiaraGems')
    center, half = _head_box(head)
    dz = half.z*TIARA_ELEVATION
    ring = math.sqrt(max(0.0, 1 - TIARA_ELEVATION**2))
    rx, ry = half.x*ring + 0.045, half.y*ring + 0.045          # sopra la chioma (spessore circa 3-4 cm)
    zc = center.z + dz + 0.01
    def at(a, lift=0.0, grow=0.0):
        return Vector((center.x + (rx + grow)*math.sin(a), center.y - (ry + grow)*math.cos(a) + 0.02, zc + lift))
    verts, faces = [], []
    n = 22; width = 0.026
    for i in range(n + 1):                                      # fascia: nastro di sezione rettangolare lungo l'arco
        a = math.radians(-78 + 156*i/n)
        for dr, dzz in ((-0.014, -0.012), (0.014, -0.012), (0.014, 0.014), (-0.014, 0.014)):
            p = at(a, dzz + 0.012*math.cos(a), dr); verts.append(p)
    for i in range(n):
        for k in range(4):
            a0, a1 = i*4 + k, i*4 + (k + 1) % 4
            faces.append((a0, a1, a1 + 4, a0 + 4))
    gems = []
    for idx, height in TIARA_SPIKES:                             # punte: piramidi sulla fascia
        a = idx*TIARA_STEP; base = len(verts)
        b = [at(a - 0.11, 0.0), at(a + 0.11, 0.0)]
        mid = at(a, 0.012*math.cos(a) + height, 0.0)
        for p in b: verts.append(p + Vector((0, 0, 0.012)))
        verts.append(mid)
        front = at(a, 0.012, 0.016); verts.append(front)
        faces += [(base, base + 1, base + 2), (base, base + 3, base + 2), (base + 1, base + 3, base + 2), (base, base + 1, base + 3)]
        if idx == 0: gems.append(at(a, 0.012*math.cos(a) + height*0.45, 0.026))
        elif abs(idx) == 1: gems.append(at(a, height*0.4 + 0.01, 0.022))
    gold = bpy.data.materials[GOLD]
    tiara = _link('Tiara', verts, faces, gold)
    gem_mat = bpy.data.materials.get(GEM) or flat_mat(GEM, GEM_COLOR)
    gv, gf = [], []
    for g in gems:                                               # gemme: ottaedri
        o = len(gv); r = 0.022
        gv += [g + Vector(d) for d in ((r, 0, 0), (-r, 0, 0), (0, r, 0), (0, -r, 0), (0, 0, r*1.3), (0, 0, -r*1.3))]
        gf += [(o + 4, o + 0, o + 2), (o + 4, o + 2, o + 1), (o + 4, o + 1, o + 3), (o + 4, o + 3, o + 0),
               (o + 5, o + 2, o + 0), (o + 5, o + 1, o + 2), (o + 5, o + 3, o + 1), (o + 5, o + 0, o + 3)]
    stones = _link('TiaraGems', gv, gf, gem_mat)
    for ob in (tiara, stones): parent_to_bone(ob, rig, 'head')
    return [len(verts), len(gems)]


def build_jewelry(rig, head):
    """cerchi alle orecchie (piano frontale), bracciali ai polsi e cavigliere alle caviglie, legati agli ossi"""
    _remove(*[n + s for n in ('Hoop', 'Bracelet', 'Anklet') for s in ('.L', '.R')])
    gold = bpy.data.materials[GOLD]
    center, half = _head_box(head)
    bones = rig.data.bones
    def world(p): return rig.matrix_world @ p
    for s, sx in (('L', 1), ('R', -1)):
        _torus('Hoop.' + s, (center.x + sx*(half.x + 0.004), center.y - 0.03, center.z - half.z*0.52), (0, 1, 0), HOOP_RADIUS, HOOP_TUBE, gold)
        fore, shin = bones['forearm.' + s], bones['shin.' + s]
        wrist = world(fore.tail_local); axis = world(fore.tail_local) - world(fore.head_local)
        _torus('Bracelet.' + s, wrist - axis.normalized()*0.035, axis, BRACELET_RADIUS, BRACELET_TUBE, gold)
        ankle = world(shin.tail_local); axis = world(shin.tail_local) - world(shin.head_local)
        _torus('Anklet.' + s, ankle - axis.normalized()*0.03, axis, ANKLET_RADIUS, ANKLET_TUBE, gold)
    bpy.context.view_layer.update()
    for s in 'LR':
        parent_to_bone(bpy.data.objects['Hoop.' + s], rig, 'head')
        parent_to_bone(bpy.data.objects['Bracelet.' + s], rig, 'forearm.' + s)
        parent_to_bone(bpy.data.objects['Anklet.' + s], rig, 'shin.' + s)
    return ['Hoop', 'Bracelet', 'Anklet']


def class_extras(cc, rig, body, head):
    bpy.context.view_layer.update()
    return {'tiara': build_tiara(rig, head), 'jewelry': build_jewelry(rig, head)}


# Animazioni (idle, camminata, carezza, triplo bacio): in un file a parte, stesso namespace
exec(open(os.path.join(BLEND_DIR, 'boss_animazioni.py'), encoding='utf-8').read())
