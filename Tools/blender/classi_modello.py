"""Classi di nemica (varianti della nemica base) ricostruite dal proprio turnaround. Generico: i dati stanno nella ricetta.

Uso, dopo blender_pipeline.py, su base_personaggio.blend salvato come <classe>.blend (o su nemica.blend con FROM_BASE_MODEL):
    exec(open(os.path.join(BLEND_DIR, '<classe>_modello.py'), encoding='utf-8').read())
    make_class('body'); salvare; make_class('hair'); salvare; make_class('extras'); salvare
La ricetta esegue questo file e poi imposta:
    CLASS_NAME, GIRL_CONCEPT, girl_classify(rgb) -> zone (0 altro, 1 pelle, 2 capelli, 3 costume, 4 secondo colore del costume),
    PALETTES = {'Hair': [4 toni], 'Suit': [4 toni], 'Suit2': [4 toni, opzionale]},
    FRONT_HAIR_PATHS (ciocche sul viso: [(dx dal centro del fronte, riga, larghezza)], None = nessuna), PART_COLOR,
    BODY_VOLUMES (seno, glutei: come refine_enemy_body), STRAND_* (rilievo delle ciocche), class_extras(cc, rig, body, head).
Scala: la sagoma del concept puo' superare la testa (coda, chignon, oggetti), quindi K si fissa sul mento,
alla stessa quota del mento della nemica base: stessa testa e stessa altezza delle altre nemiche.
"""
exec(open(os.path.join(BLEND_DIR, 'nemica_modello.py'), encoding='utf-8-sig').read())

BASE_CONCEPT = GIRL_CONCEPT
base_classify = girl_classify
CLASS_NAME = 'class'
PALETTES = {}
FRONT_HAIR_PATHS = None
PART_COLOR = '#4b2a78'
BODY_VOLUMES = (0.065, 0.03)
FROM_BASE_MODEL = False  # True: il file aperto e' una copia di nemica.blend; corpo e testa approvati, ritoccati con BODY_VOLUMES
LEG_SLIM = 1.0          # larghezza delle gambe (fronte/retro) rispetto al concept, attorno all'asse di ogni gamba
SUIT_WINDOW = 6          # raggio in px del concept della finestra che decide la zona di un vertice
SUIT_THRESHOLD = 0.35    # quota della finestra oltre cui il vertice e' costume: costume largo, leggibile a 64 px
SUIT_SMOOTH = 2          # passaggi di media con i vicini: bordi del costume continui, niente punte
SUIT_SHRINK = 0.85       # x dei vertici verso il centro prima di leggere il fronte/retro (i fianchi non leggono il contorno)
class_extras = None
# Fasce del costume forzate dalla ricetta: (zona, 'front'|'back', riga da, riga a, |x| al centro alla prima riga,
# variazione di |x| per riga, mezza larghezza[, crescita della mezza larghezza per riga]), in px del concept, simmetriche
SUIT_BANDS = []
SUIT_FROM_CONCEPT = True # False: costume solo dalle fasce (il concept proiettato su un corpo ridisegnato lascia chiazze)
SUIT_BAND_SOFT = 0.0     # px del concept: bordo continuo delle fasce (0 = vertice dentro/fuori, bordo a scalini)
PRESERVE_VOLUME = False  # Armature del corpo con conservazione del volume (gomiti e spalle piegati senza afflosciarsi)
STRAP_HALF = 20          # fasce con mezza larghezza fino a questa (px del concept) valgono anche sulle spalle
HEAD_FIT = False        # True: la chioma usa la scala della testa (attaccatura-mento) allineata alla testa della base
CHIN_ROW = None          # riga del mento nel concept della classe, se il rilevamento automatico sbaglia (collo largo)
HAIRLINE_ROW = None      # riga dell'attaccatura nel concept della classe, se il rilevamento sbaglia (tiara o gioielli letti come pelle)
HAIR_XY_SCALE = 1.0      # chioma dal concept piu' larga (x) e profonda (y, meta' dell'effetto): concept con la testa piu' piccola di quella chibi della base
KEEP_BASE_HAIR = False   # True: chioma e ciocche della nemica base (file copia di nemica.blend), ricolorate dalla palette; la fase 'hair' non rifa nulla
BODY_LENGTHEN = 1.0      # statura: corpo dal collo in giu' (gambe, busto, braccia) piu' lungo in z; testa e chioma sul cranio restano quelle della base
NECK_Z = 1.30            # quota del collo nella base: sotto si allunga, sopra si trasla


def girl_face_rows(cc):
    """attaccatura e mento come per la nemica base, ma il collo stretto deve continuare per 15 righe sotto il mento:
    una bocca aperta (denti bianchi, labbra scure) restringe la pelle solo per poche righe e non va presa per il mento"""
    c = int(round(cc.cf)); col = cc.cls[:, c-3:c+4]
    hairline = next(py for py in range(cc.top, cc.foot) if (col[py] == 1).sum() >= 5)
    if HAIRLINE_ROW and cc.name == CLASS_NAME: hairline = HAIRLINE_ROW
    if CHIN_ROW and cc.name == CLASS_NAME:
        return hairline, CHIN_ROW
    chin = next(py for py in range(hairline + 60, cc.foot)
                if (col[py] == 0).sum() >= 4 and cc.fg[py, c]
                and all((cc.cls[py+k, c-40:c+41] == 1).sum() < 50 for k in (5, 10, 15)))
    return hairline, chin


def base_chin_height():
    """quota del mento della nemica base in unita' del rig"""
    cc = Concept(BASE_CONCEPT, GIRL_H, base_classify, 'enemy', axis_mask=girl_body_mask)
    _, chin = girl_face_rows(cc)
    return stretch_z((cc.foot - chin)/cc.K)


def stretch_z(z, factor=None, neck_z=None):
    """quota z dopo l'allungamento del corpo: sotto il collo moltiplicata per `factor`, sopra traslata (testa invariata)"""
    factor = BODY_LENGTHEN if factor is None else factor; neck_z = NECK_Z if neck_z is None else neck_z
    return z*factor if z <= neck_z else z + (factor - 1.0)*neck_z


def lengthen_body(body, rig, factor, neck_z=None, others=()):
    """corpo piu' alto: z sotto il collo moltiplicata per `factor` (gambe, busto, braccia), sopra il collo traslata; mesh del
    corpo, scheletro e mesh `others` non legate a un osso (es. chioma legata all'armatura) insieme. Gli oggetti legati a un
    osso (testa, occhi, ciocche frontali) seguono la traslazione dell'osso. Restituisce l'altezza totale dei vertici."""
    if factor == 1.0: return 0
    neck_z = NECK_Z if neck_z is None else neck_z
    for ob in (body, *others):
        sz = ob.scale.z
        for v in ob.data.vertices: v.co.z = stretch_z(v.co.z*sz, factor, neck_z)/sz
        ob.data.update()
    with bpy.context.temp_override(object=rig, active_object=rig, selected_objects=[rig], selected_editable_objects=[rig]):
        bpy.ops.object.mode_set(mode='EDIT')
        orig = {eb.name: (eb.head.copy(), eb.tail.copy()) for eb in rig.data.edit_bones}
        for eb in rig.data.edit_bones:
            h, t = orig[eb.name]
            eb.head = (h.x, h.y, stretch_z(h.z, factor, neck_z)); eb.tail = (t.x, t.y, stretch_z(t.z, factor, neck_z))
        bpy.ops.object.mode_set(mode='OBJECT')
    return round(max(v.co.z*body.scale.z for v in body.data.vertices), 3)


def class_k():
    """px del concept della classe per unita' del rig, con il mento alla quota della nemica base"""
    cc = Concept(GIRL_CONCEPT, GIRL_H, girl_classify, CLASS_NAME, axis_mask=girl_body_mask)
    _, chin = girl_face_rows(cc)
    return (cc.foot - chin)/base_chin_height()


def base_face_rows():
    """attaccatura e mento della nemica base in unita' del rig (z)"""
    cc = Concept(BASE_CONCEPT, GIRL_H, base_classify, 'enemy', axis_mask=girl_body_mask)
    hairline, chin = girl_face_rows(cc)
    return (cc.foot - hairline)/cc.K, (cc.foot - chin)/cc.K


def head_fit():
    """scala e base per la chioma quando il concept ha la testa in proporzione diversa dal corpo: la distanza
    attaccatura-mento del concept diventa quella della base e il mento cade alla quota del mento della base;
    gli assi delle viste restano quelli del corpo. Restituisce (K, foot, axes)."""
    body_cc = class_concept()
    hairline, chin = girl_face_rows(body_cc)
    z_hair, z_chin = base_face_rows()
    K = (chin - hairline)/(z_hair - z_chin)
    return K, chin + z_chin*K, (body_cc.cf, body_cc.cs, body_cc.cb)


def class_concept():
    return Concept(GIRL_CONCEPT, GIRL_H, girl_classify, CLASS_NAME, axis_mask=girl_body_mask, K=CONCEPT_K)


def refine_class_body(body, chest_amount, hip_amount):
    """volumi morbidi di seno e glutei, continui con il busto (come refine_enemy_body, con le quantita' della classe)"""
    for v in body.data.vertices:
        x, y, z = v.co.x, v.co.y, v.co.z*body.scale.z
        arm = sum(g.weight for g in v.groups if body.vertex_groups[g.group].name.startswith(('upper_arm.', 'forearm.', 'hand.')))
        chest = math.exp(-((abs(x)-0.09)/0.075)**2-((z-stretch_z(1.10))/0.085)**2)     # centri seguono l'allungamento del corpo
        hip = math.exp(-((abs(x)-0.10)/0.10)**2-((z-stretch_z(0.77))/0.10)**2)
        v.co.y += (1-arm)*(-chest_amount*chest*min(1, max(0, -y/0.06)) + hip_amount*hip*min(1, max(0, y/0.06)))
    body.data.update()


BODY_WIDEN = (1.0, 1.0)  # larghezza (x) e profondita' (y) del corpo rispetto alla base, testa esclusa (corpo robusto)


def widen_body(body, rig, sx, sy, neck_z=1.30, blend=0.08):
    """corpo piu' largo e profondo attorno all'asse verticale, mesh e scheletro insieme (le ossa spostate in Edit Mode
    non deformano la mesh a riposo, quindi le articolazioni restano dentro le braccia e le gambe allargate). Sopra
    neck_z il collo torna gradualmente alla misura della base, cosi' la testa (oggetto a parte) resta la stessa."""
    if (sx, sy) == (1.0, 1.0): return 0
    me = body.data; sz = body.scale.z
    for v in me.vertices:
        z = v.co.z*sz
        k = min(1.0, max(0.0, (neck_z + blend - z)/blend))          # 1 sotto il collo, 0 sopra
        v.co.x *= 1 + (sx - 1)*k; v.co.y *= 1 + (sy - 1)*k
    me.update()
    with bpy.context.temp_override(object=rig, active_object=rig, selected_objects=[rig], selected_editable_objects=[rig]):
        bpy.ops.object.mode_set(mode='EDIT')
        for eb in rig.data.edit_bones:
            for end in ('head', 'tail'):
                p = getattr(eb, end); k = min(1.0, max(0.0, (neck_z + blend - p.z)/blend))
                setattr(eb, end, (p.x*(1 + (sx - 1)*k), p.y*(1 + (sy - 1)*k), p.z))
        bpy.ops.object.mode_set(mode='OBJECT')
    return len(me.vertices)


LIMB_THICKEN = {}        # {prefisso delle ossa: fattore}: spessore degli arti attorno al loro osso (es. braccia robuste)


def thicken_limbs(body, rig, factors):
    """arti piu' spessi in tutte le direzioni attorno all'asse dell'osso a riposo (punto piu' vicino sul segmento):
    allargare il corpo in x e y non ingrossa un braccio alzato, il cui spessore visto di fronte e' l'asse z"""
    if not factors: return 0
    bones = {b.name: (rig.matrix_world @ b.head_local, rig.matrix_world @ b.tail_local) for b in rig.data.bones}
    groups = {g.index: g.name for g in body.vertex_groups}
    moved = 0; sz = body.scale.z
    for v in body.data.vertices:
        # spinta di ogni osso pesata con la sua quota del peso totale: dove braccio e busto si dividono il vertice
        # la spinta sfuma (con il solo osso di peso massimo la spalla faceva un gradino, una "palla")
        total = sum(g.weight for g in v.groups)
        p = Vector((v.co.x, v.co.y, v.co.z*sz)); d = Vector((0, 0, 0)); hit = False
        for g in v.groups:
            gname = groups[g.group]
            k = next((f for prefix, f in factors.items() if gname.startswith(prefix)), None)
            if k is None or gname not in bones or total <= 0: continue
            a, b = bones[gname]; ab = b - a
            t = max(0.0, min(1.0, (p - a).dot(ab)/ab.length_squared)); q = a + ab*t
            d += (p - q)*(k - 1)*g.weight/total; hit = True
        if not hit: continue
        p = p + d
        v.co = (p.x, p.y, p.z/sz); moved += 1
    body.data.update()
    return moved


def slim_legs(body, rig, factor):
    """gambe piu' sottili in larghezza (x) attorno all'asse di ogni coscia, sfumate con i pesi delle ossa delle gambe:
    a 64 px viste di fronte/retro gambe larghe quanto i fianchi fanno sembrare la figura larga in basso"""
    if factor == 1.0: return 0
    leg = {g.index: g.name[-1] for g in body.vertex_groups if g.name.startswith(('thigh.', 'shin.', 'foot.'))}
    axis = {s: (rig.matrix_world @ rig.data.bones['thigh.' + s].head_local).x for s in 'LR'}
    moved = 0
    for v in body.data.vertices:
        w = {'L': 0.0, 'R': 0.0}
        for g in v.groups:
            if g.group in leg: w[leg[g.group]] += g.weight
        side = max(w, key=w.get)
        if w[side] > 0:
            k = 1 - (1 - factor)*min(1.0, w[side])
            v.co.x = axis[side] + (v.co.x - axis[side])*k; moved += 1
    body.data.update()
    return moved


PROFILE_MATCH = []       # [(riga da, riga a, 'front'|'back', riga rif. da, riga rif. a)]: seno/glutei alla profondita' del profilo


def match_profile(cc, body, ranges, arm_limit=0.3, smooth=6, blend=15):
    """porta il corpo alla profondita' del profilo del concept (pelle + costume, senza capelli) nelle righe indicate:
    davanti (seno) o dietro (glutei). L'allineamento tra concept e modello si prende sulle righe di riferimento
    (pancia o cosce), dove la sagoma e' scoperta. Sposta solo verso l'esterno, piu' forte in superficie, braccia escluse."""
    me = body.data; n = len(me.vertices)
    co = np.empty(n*3); me.vertices.foreach_get('co', co); co = co.reshape(n, 3)
    arm_groups = {g.index for g in body.vertex_groups if g.name.startswith(('upper_arm.', 'forearm.', 'hand.'))}
    arm = np.array([sum(g.weight for g in v.groups if g.group in arm_groups) for v in me.vertices])
    rows = cc.foot - co[:, 2]*body.scale.z*cc.K
    mask = girl_body_mask(cc); s0, s1 = cc.views['side']
    def concept_y(r, front):
        xs = np.where(mask[int(r), s0:s1+1])[0]
        if not len(xs): return np.nan
        px = (xs.max() if front else xs.min()) + s0
        # vale solo se oltre il bordo c'e' lo sfondo: dove la chioma copre il corpo il bordo sarebbe quello dei capelli
        if cc.fg[int(r), px + (6 if front else -6)]: return np.nan
        return (cc.cs - px)/cc.K
    def model_y(r, front):
        m = (np.abs(rows - r) < 3) & (arm < arm_limit)
        if not m.any(): return np.nan
        return co[m, 1].min() if front else co[m, 1].max()
    moved = {}
    for r0, r1, where, ref0, ref1 in ranges:
        front = where == 'front'
        off = np.nanmedian([concept_y(r, front) - model_y(r, front) for r in range(ref0, ref1 + 1, 2)])
        rr = np.arange(r0, r1 + 1)
        d = np.array([concept_y(r, front) - off - model_y(r, front) for r in rr])
        d = np.nan_to_num(d); d = np.minimum(d, 0) if front else np.maximum(d, 0)          # solo verso l'esterno
        k = np.exp(-0.5*(np.arange(-3*smooth, 3*smooth + 1)/smooth)**2); k /= k.sum()
        d = np.convolve(np.pad(d, 3*smooth, mode='edge'), k, mode='valid')
        # raccordo a zero sui bordi della zona: senza, la spinta partiva di colpo e lasciava uno scalino
        u = np.clip(np.minimum(rr - r0, r1 - rr)/blend, 0, 1); d *= u*u*(3 - 2*u)
        sel = (rows >= r0) & (rows <= r1) & (arm < arm_limit) & ((co[:, 1] < 0) if front else (co[:, 1] > 0))
        for i in np.where(sel)[0]:
            surface = model_y(rows[i], front)
            w = min(1.0, max(0.0, co[i, 1]/surface)) if surface else 0.0       # 1 in superficie, 0 al centro del corpo
            me.vertices[int(i)].co.y += float(np.interp(rows[i], rr, d))*w*w
        moved[where] = round(float(np.abs(d).max()), 4)
    me.update()
    return moved


def zone_weights(cc, body, codes, r=SUIT_WINDOW, passes=SUIT_SMOOTH, shrink=SUIT_SHRINK):
    """per ogni vertice a riposo la quota di pixel di ciascuna zona in `codes` nella vista frontale (vertici rivolti
    avanti) o posteriore, poi media con i vicini. Il profilo non si usa: di lato il braccio copre il busto. I fianchi
    prendono il bordo del fronte o del retro, con x ridotta di `shrink` per non leggere il contorno. {codice: array}"""
    me = body.data; n = len(me.vertices)
    co = np.empty(n*3); me.vertices.foreach_get('co', co); co = co.reshape(n, 3)
    nor = np.empty(n*3); me.vertices.foreach_get('normal', nor); nor = nor.reshape(n, 3)
    z = co[:, 2]*body.scale.z
    py = np.clip(np.round(cc.foot - z*cc.K).astype(int), 0, cc.cls.shape[0]-1)
    px = np.where(nor[:, 1] <= 0, cc.cf + co[:, 0]*shrink*cc.K, cc.cb - co[:, 0]*shrink*cc.K)
    px = np.clip(np.round(px).astype(int), 0, cc.cls.shape[1]-1)
    edges = np.empty(len(me.edges)*2, int); me.edges.foreach_get('vertices', edges); edges = edges.reshape(-1, 2)
    deg = np.bincount(edges.ravel(), minlength=n).astype(float)
    out = {}
    for code in codes:
        m = (cc.cls == code).astype(float)
        S = np.pad(m, ((1, 0), (1, 0))).cumsum(0).cumsum(1)          # immagine integrale
        y0, y1 = np.clip(py-r, 0, m.shape[0]), np.clip(py+r+1, 0, m.shape[0])
        x0, x1 = np.clip(px-r, 0, m.shape[1]), np.clip(px+r+1, 0, m.shape[1])
        w = (S[y1, x1]-S[y0, x1]-S[y1, x0]+S[y0, x0])/np.maximum((y1-y0)*(x1-x0), 1)
        for _ in range(passes):
            acc = np.zeros(n); np.add.at(acc, edges[:, 0], w[edges[:, 1]]); np.add.at(acc, edges[:, 1], w[edges[:, 0]])
            w = 0.5*w + 0.5*acc/np.maximum(deg, 1)
        out[code] = w
    return out


def scale_bands(bands, xs):
    """SUIT_BANDS con le misure orizzontali moltiplicate per `xs`: il corpo chibi della base e' piu' largo del corpo del turnaround
    (px del concept per unita' del rig dall'altezza), quindi le fasce lette dal concept vanno allargate per coprire lo stesso tratto di corpo"""
    return [(z, v, r0, r1, x0*xs, sl*xs, half*xs, *[g*xs for g in grow]) for z, v, r0, r1, x0, sl, half, *grow in bands]


def apply_class_suit(cc, body):
    """costume dalle zone del concept: attributi per vertice suit_w (zona 3) e suit_w2 (zona 4) sul corpo a riposo;
    il materiale continuo BodyMat mescola le rampe toon di Skin, Suit e Suit2 oltre SUIT_THRESHOLD. Braccia escluse."""
    me = body.data
    rest = me.attributes.get('rest_co') or me.attributes.new('rest_co', 'FLOAT_VECTOR', 'POINT')
    arms = me.attributes.get('suit_arm') or me.attributes.new('suit_arm', 'FLOAT', 'POINT')
    arm_groups = {g.index for g in body.vertex_groups if g.name.startswith(('upper_arm.', 'forearm.', 'hand.'))}
    for v in me.vertices:
        rest.data[v.index].vector = (v.co.x, v.co.y, v.co.z*body.scale.z)
        arms.data[v.index].value = sum(g.weight for g in v.groups if g.group in arm_groups)
    weights = zone_weights(cc, body, (3, 4)) if SUIT_FROM_CONCEPT else {3: np.zeros(len(me.vertices)), 4: np.zeros(len(me.vertices))}
    # Fasce della ricetta (spalline, strisce): nel concept sono piu' strette di un pixel di sprite e si perderebbero.
    n = len(me.vertices); co = np.empty(n*3); me.vertices.foreach_get('co', co); co = co.reshape(n, 3)
    facing_front = co[:, 1] <= 0      # meta' davanti del corpo: con la normale la parte alta del seno (rivolta in su) restava pelle
    row = cc.foot - co[:, 2]*body.scale.z*cc.K; ax = np.abs(co[:, 0])*cc.K
    for code, view, r0, r1, x0, slope, half, *grow in SUIT_BANDS:
        side = facing_front if view == 'front' else ~facing_front
        half_row = half + (grow[0] if grow else 0.0)*(row - r0)          # mezza larghezza che cresce con la riga (triangoli)
        inside = np.minimum(np.minimum(row - r0, r1 - row), half_row - np.abs(ax - (x0 + slope*(row - r0))))
        if SUIT_BAND_SOFT > 0:      # quanto il vertice e' dentro la fascia: interpolato sulle facce da' un bordo continuo
            value = np.where(side, np.clip(0.5 + inside/SUIT_BAND_SOFT, 0.0, 1.0), 0.0)
        else:
            value = (side & (inside > 0)).astype(float)
        band = value > SUIT_THRESHOLD
        weights[code] = np.maximum(weights[code], value)
        if half <= STRAP_HALF:      # fascia stretta (spallina, laccio) sulla spalla: costume anche dove pesa il braccio
            narrow = band & (np.broadcast_to(half_row, band.shape) <= STRAP_HALF)   # solo dove la fascia e' ancora stretta
            for i in np.where(narrow)[0]: arms.data[int(i)].value = 0.0
    for code, name in ((3, 'suit_w'), (4, 'suit_w2')):
        a = me.attributes.get(name) or me.attributes.new(name, 'FLOAT', 'POINT')
        a.data.foreach_set('value', weights[code])

    mat = bpy.data.materials.get('BodyMat') or bpy.data.materials.new('BodyMat')
    mat.use_nodes = True
    nodes, links = mat.node_tree.nodes, mat.node_tree.links
    nodes.clear()

    def math_node(op, a, b=0):
        node = nodes.new('ShaderNodeMath'); node.operation = op
        for socket, value in zip(node.inputs, (a, b)):
            if isinstance(value, (int, float)): socket.default_value = value
            else: links.new(value, socket)
        return node.outputs[0]

    def attr(name):
        node = nodes.new('ShaderNodeAttribute'); node.attribute_name = name; return node.outputs['Fac']

    bare = math_node('LESS_THAN', attr('suit_arm'), 0.5)
    mask1 = math_node('MULTIPLY', math_node('GREATER_THAN', attr('suit_w'), SUIT_THRESHOLD), bare); mask1.node.name = 'SuitMask'
    mask2 = math_node('MULTIPLY', math_node('GREATER_THAN', attr('suit_w2'), SUIT_THRESHOLD), bare); mask2.node.name = 'Suit2Mask'
    diffuse = nodes.new('ShaderNodeBsdfDiffuse')
    diffuse.inputs['Color'].default_value = next(n for n in bpy.data.materials['Skin'].node_tree.nodes if n.type == 'BSDF_DIFFUSE').inputs['Color'].default_value
    light = nodes.new('ShaderNodeShaderToRGB'); links.new(diffuse.outputs[0], light.inputs[0])
    ramps = []
    for source in ('Skin', 'Suit', 'Suit2'):
        material = bpy.data.materials.get(source) or bpy.data.materials['Suit']
        ramp = nodes.new('ShaderNodeValToRGB'); ramp.name = source + 'Palette'
        original = next(n for n in material.node_tree.nodes if n.type == 'VALTORGB').color_ramp
        ramp.color_ramp.interpolation = original.interpolation
        for i, element in enumerate(original.elements):
            target = ramp.color_ramp.elements[i] if i < 2 else ramp.color_ramp.elements.new(element.position)
            target.position = element.position; target.color = element.color
        links.new(light.outputs['Color'], ramp.inputs[0]); ramps.append(ramp)
    mix1 = nodes.new('ShaderNodeMixRGB'); links.new(mask1, mix1.inputs[0])
    links.new(ramps[0].outputs['Color'], mix1.inputs[1]); links.new(ramps[1].outputs['Color'], mix1.inputs[2])
    mix2 = nodes.new('ShaderNodeMixRGB'); links.new(mask2, mix2.inputs[0])
    links.new(mix1.outputs[0], mix2.inputs[1]); links.new(ramps[2].outputs['Color'], mix2.inputs[2])
    emission = nodes.new('ShaderNodeEmission'); links.new(mix2.outputs[0], emission.inputs[0])
    output = nodes.new('ShaderNodeOutputMaterial'); links.new(emission.outputs[0], output.inputs['Surface'])
    me.materials.clear(); me.materials.append(mat)
    for face in me.polygons: face.material_index = 0
    me.update()
    return {name: int((weights[code] > SUIT_THRESHOLD).sum()) for code, name in ((3, 'suit_w'), (4, 'suit_w2'))}


apply_girl_suit = apply_class_suit


def build_front_hair(cc, head, rig):
    if FRONT_HAIR_PATHS:
        paths = [[(cc.cf + dx, row, width) for dx, row, width in path] for path in FRONT_HAIR_PATHS]
        _front_hair(cc, head, rig, paths=paths, part_color=PART_COLOR)


def weight_tail(rig, root, reach=0.22, start=0.04, behind=0.02, skull=1.2):
    """coda o ciocca lunga che parte da `root` (punto mondo) all'indietro: il peso dell'osso 'hair' sale da 0 a 1
    tra `start` e `start+reach` di distanza dalla radice, cosi' la coda oscilla con 'hair' senza staccarsi alla base.
    Restano alla testa i vertici dentro l'ellissoide della testa allargato `skull` volte (la chioma sul cranio)."""
    hair = bpy.data.objects['Hair']; root = Vector(root); mw = hair.matrix_world
    head = bpy.data.objects['Head']
    hv = np.array([(head.matrix_world @ v.co)[:] for v in head.data.vertices])
    center, radii = (hv.max(0) + hv.min(0))/2, (hv.max(0) - hv.min(0))/2*skull
    gh, gt = hair.vertex_groups['head'], hair.vertex_groups['hair']
    moved = 0
    for v in hair.data.vertices:
        p = mw @ v.co
        if p.y < root.y - behind or (((np.array(p[:]) - center)/radii)**2).sum() < 1: continue
        w = min(1.0, max(0.0, ((p - root).length - start)/reach))
        try: old = gt.weight(v.index)
        except RuntimeError: old = 0.0
        if w > old:
            gt.add([v.index], w, 'REPLACE'); gh.add([v.index], 1.0 - w, 'REPLACE'); moved += 1
    return moved


def scale_hair_xy(hair, head, s):
    """chioma piu' larga di `s` in x e, a meta' effetto, piu' profonda in y attorno al centro della testa"""
    hv = np.array([(head.matrix_world @ v.co)[:] for v in head.data.vertices]); y0 = (hv[:, 1].min() + hv[:, 1].max())/2
    for v in hair.data.vertices:
        v.co.x *= s; v.co.y = y0 + (v.co.y - y0)*(1 + (s - 1)*0.5)
    hair.data.update()
    return len(hair.data.vertices)


HAIR_CHAIN = 1          # ossa della chioma lunga in catena (1 = il solo osso 'hair'): con piu' ossa la chioma si piega e scorre
HAIR_TIP = None         # punto (x, y, z) dove finisce l'ultimo osso della catena (None = la coda dell'osso 'hair' attuale)


def add_hair_chain(rig, hair, count, tip=None, bone='hair'):
    """divide l'osso `bone` in una catena di `count` ossa connesse (bone, bone2, bone3...) e ripartisce il suo peso sui vertici
    di `hair` secondo la quota lungo la catena (interpolazione lineare tra i centri dei segmenti), cosi' la chioma ondeggia
    a onde invece di ruotare rigida attorno alla nuca. Restituisce i nomi delle ossa."""
    if count < 2: return [bone]
    with bpy.context.temp_override(object=rig, active_object=rig, selected_objects=[rig], selected_editable_objects=[rig]):
        bpy.ops.object.mode_set(mode='EDIT')
        eb = rig.data.edit_bones; root = eb[bone]
        head = Vector(root.head); end = Vector(tip) if tip is not None else Vector(root.tail)
        names = [bone] + ['%s%d' % (bone, i + 1) for i in range(1, count)]
        pts = [head.lerp(end, i/count) for i in range(count + 1)]
        root.tail = pts[1]
        prev = root
        for i in range(1, count):
            nb = eb.new(names[i]); nb.head = pts[i]; nb.tail = pts[i + 1]; nb.roll = root.roll
            nb.parent = prev; nb.use_connect = True; nb.use_deform = True; prev = nb
        bpy.ops.object.mode_set(mode='OBJECT')
    axis = (end - head); length2 = axis.length_squared
    groups = [hair.vertex_groups.get(n) or hair.vertex_groups.new(name=n) for n in names]
    mw = hair.matrix_world; src = groups[0]
    for v in hair.data.vertices:
        try: w = src.weight(v.index)
        except RuntimeError: continue
        if w <= 0: continue
        t = min(1.0, max(0.0, ((mw @ v.co) - head).dot(axis)/length2))
        u = t*count - 0.5                                   # 0 = centro del primo segmento
        lo = min(count - 2, max(0, int(math.floor(u)))); f = min(1.0, max(0.0, u - lo))
        ws = [0.0]*count
        ws[lo], ws[lo + 1] = 1.0 - f, f
        for g, k in zip(groups, ws): g.add([v.index], w*k, 'REPLACE')
    return names


exec(open(os.path.join(BLEND_DIR, 'chioma_ciocche.py'), encoding='utf-8').read())
HAIR_LOCKS = None       # funzione della ricetta (c, h, z_chin) -> {'cap', 'paths'}: chioma a ciocche (chioma_ciocche.py) al posto del visual hull
HEAD_SCALP_PAINT = True  # False: la testa resta tutta pelle sotto la chioma a ciocche (niente toppa di capelli dipinta con bordo a scalini: l'attaccatura la fanno le ciocche)
HAIR_POST = None        # funzione della ricetta (hair_obj) chiamata dopo build_hair_locks: es. materiali alternati per far leggere le ciocche
HAIR_PARTS = None       # chioma costruita a parti (calotta, chignon, riccioli) invece del visual hull: vedi build_hair_parts


def metaball_mesh(name, balls, resolution=0.012, threshold=0.6):
    """mesh da metaball: balls = [(centro mondo, raggio)]; le sfere vicine si fondono in volumi morbidi"""
    mb = bpy.data.metaballs.new(name + '_mb'); mb.resolution = mb.render_resolution = resolution; mb.threshold = threshold
    ob = bpy.data.objects.new(name + '_mb', mb); bpy.context.scene.collection.objects.link(ob)
    for co, radius in balls:
        e = mb.elements.new(); e.type = 'BALL'; e.co = co; e.radius = radius
    bpy.context.view_layer.update()
    me = bpy.data.meshes.new_from_object(ob.evaluated_get(bpy.context.evaluated_depsgraph_get()))
    bpy.data.objects.remove(ob, do_unlink=True); bpy.data.metaballs.remove(mb)
    me.name = name
    return me


def helix(start, length, turns, radius, thickness, steps=18, taper=0.45, direction=(0, 0, -1), phase=0.0):
    """boccolo a spirale: sfere lungo un'elica che scende da `start` per `length`, sempre piu' sottile in fondo"""
    d = Vector(direction).normalized(); u = d.orthogonal().normalized(); v = d.cross(u)
    out = []
    for i in range(steps):
        t = i/(steps - 1); a = phase + 2*math.pi*turns*t
        p = Vector(start) + d*length*t + (u*math.cos(a) + v*math.sin(a))*radius*(1 - 0.3*t)
        out.append((p, thickness*(1 - taper*t)))
    return out


def build_hair_parts(rig, head, parts):
    """chioma a parti, in unita' relative alla testa (centro c, mezze dimensioni h del suo ingombro):
    - calotta: la testa gonfiata di parts['cap_scale'], tenuta sopra l'attaccatura (davanti cap_front, dietro cap_back,
      in frazioni di h.z dal centro): capelli tirati sul cranio;
    - chignon: parts['bun'] = (centro relativo, raggio relativo a h.x, numero di boccoli): una sfera centrale e boccoli
      attorno, fusi a metaball (forma tonda e mossa);
    - riccioli: parts['curls'] = [(partenza relativa, lunghezza, giri, raggio dell'elica, spessore)] in unita' di h.x.
    Un solo oggetto 'Hair' (escluso dall'ombra a terra), materiale Hair, legato all'osso 'head'."""
    for n in ('Hair', 'FrontHair'):
        if n in bpy.data.objects: bpy.data.objects.remove(bpy.data.objects[n])
    bpy.context.view_layer.update()
    hv = np.array([(head.matrix_world @ v.co)[:] for v in head.data.vertices])
    c = Vector(((hv.max(0) + hv.min(0))/2).tolist()); h = Vector(((hv.max(0) - hv.min(0))/2).tolist())
    rel = lambda r: c + Vector((r[0]*h.x, r[1]*h.y, r[2]*h.z))
    balls = []
    bc, br, lobes = parts['bun']; centre = rel(bc); R = br*h.x
    balls.append((centre, R*0.85))
    for k in range(lobes):
        a = 2*math.pi*k/lobes
        off = Vector((math.cos(a)*0.62, math.sin(a)*0.55, 0.18*math.sin(3*a)))*R
        balls.append((centre + off, R*(0.55 + 0.08*math.sin(2*a + 1))))
    balls.append((centre + Vector((0, 0, 0.55*R)), R*0.6))
    for start, length, turns, radius, thick in parts.get('curls', []):
        balls += helix(rel(start), length*h.x, turns, radius*h.x, thick*h.x, phase=start[0]*3)
    me = metaball_mesh('Hair', balls, parts.get('resolution', 0.012))
    # calotta: copia della testa gonfiata, solo le facce sopra l'attaccatura (piu' bassa dietro e ai lati)
    import bmesh
    bm = bmesh.new(); bm.from_mesh(head.data); bm.transform(head.matrix_world)
    front_z, back_z = c.z + parts['cap_front']*h.z, c.z + parts['cap_back']*h.z
    kill = []
    for f in bm.faces:
        p = f.calc_center_median(); yb = min(1.0, max(0.0, ((p.y - c.y)/h.y + 1)/2))    # 0 davanti, 1 dietro
        if p.z < front_z + (back_z - front_z)*yb: kill.append(f)
    bmesh.ops.delete(bm, geom=kill, context='FACES')
    for v in bm.verts: v.co = c + (v.co - c)*parts['cap_scale']
    bm.from_mesh(me)                       # unisce la calotta al volume di chignon e riccioli
    bm.to_mesh(me); bm.free()
    me.materials.clear(); me.materials.append(bpy.data.materials['Hair'])
    for f in me.polygons: f.use_smooth = True; f.material_index = 0
    ob = bpy.data.objects.new('Hair', me); head.users_collection[0].objects.link(ob)
    parent_to_bone(ob, rig, 'head')
    return {'verts': len(me.vertices), 'head_c': [round(x, 3) for x in c], 'head_h': [round(x, 3) for x in h]}


def set_palettes():
    for name, colors in PALETTES.items():
        material = bpy.data.materials.get(name) or toon_mat(name, colors)
        set_ramp(next(n for n in material.node_tree.nodes if n.type == 'VALTORGB'), colors)


def preview_class(out_dir, compare_sheet=None, pose=None, scale=6):
    """anteprime (Docs/BLENDER.md §10): modello a 384 px nelle 4 direzioni senza viso timbrato, poi sprite 64x64
    con viso e ombra ingranditi `scale` volte; con `compare_sheet` (atlante della nemica base, idle = riga 16..19)
    sotto gli sprite della classe ci sono quelli della base. Restituisce i percorsi dei due PNG."""
    g = globals(); saved = {k: g[k] for k in ('SIZE', 'ORTHO', 'stamp_face')}
    clear_pose(); (pose or idle)(0.0); bpy.data.objects['SandBall'].hide_render = True
    bg = np.array([0.55, 0.55, 0.58])
    def flat(img):
        a = img[..., 3:4]; return np.concatenate([img[..., :3]*a + bg*(1-a), np.ones_like(a)], 2)
    try:
        g['SIZE'], g['ORTHO'], g['stamp_face'] = 384, 2.2, (lambda *a, **k: [])
        model = np.concatenate([flat(v) for v in render_sprites(DIRY, shadow=False)], 1)
        g['SIZE'], g['ORTHO'], g['stamp_face'] = 64, 2.2*64/48, saved['stamp_face']
        rows = [np.concatenate([flat(v) for v in render_sprites(DIRY)], 1)]
    finally:
        g.update(saved)
    if compare_sheet:
        sheet = grab(compare_sheet)
        rows.append(np.concatenate([flat(sheet[(16+d)*64:(17+d)*64, 0:64]) for d in range(4)], 1))
    sprites = np.concatenate(rows, 0)
    sprites = np.repeat(np.repeat(sprites, scale, 0), scale, 1)
    paths = (os.path.join(out_dir, CLASS_NAME + '_model_preview.png'), os.path.join(out_dir, CLASS_NAME + '_sprite_preview.png'))
    save_rgba(model, paths[0]); save_rgba(sprites, paths[1])
    clear_pose()
    return paths


def make_class(stage='all'):
    """stage: 'body', 'hair', 'extras' (accessori della ricetta) o 'all'; una fase per chiamata MCP, salvando dopo ognuna"""
    global CONCEPT_K
    if stage == 'all':
        info = make_class('body'); info.update(make_class('hair')); info.update(make_class('extras'))
        return info
    CONCEPT_K = class_k()
    set_palettes()
    rig, body, head = (bpy.data.objects[n] for n in ('Rig', 'Body', 'Head'))
    if stage == 'extras':
        return {'extras': class_extras(class_concept(), rig, body, head) if class_extras else None, 'K': CONCEPT_K}
    if stage == 'body' and FROM_BASE_MODEL:
        # Corpo e testa della nemica base approvata (file aperto = copia di nemica.blend): dalle sagome di un concept
        # con chioma lunga sulle spalle il corpo usciva con spalle larghe e seno piatto. Qui solo volumi e costume.
        for n in ('Hair', 'FrontHair', 'SuitTies', 'Ref_Front', 'Ref_Side', 'Ref_Back'):
            if n in bpy.data.objects and not (KEEP_BASE_HAIR and n in ('Hair', 'FrontHair')): bpy.data.objects.remove(bpy.data.objects[n])
        hairline, chin = girl_face_rows(class_concept())
        info = {'hairline': hairline, 'chin': chin, 'from': 'nemica.blend'}
        info['lengthen'] = lengthen_body(body, rig, BODY_LENGTHEN, others=[bpy.data.objects['Hair']] if KEEP_BASE_HAIR else [])
        info['widen'] = widen_body(body, rig, *BODY_WIDEN)
        info['thicken'] = thicken_limbs(body, rig, LIMB_THICKEN)
        arm_mod = next((m for m in body.modifiers if m.type == 'ARMATURE'), None)
        if arm_mod: arm_mod.use_deform_preserve_volume = PRESERVE_VOLUME
        refine_class_body(body, *BODY_VOLUMES)
        info['legs'] = slim_legs(body, rig, LEG_SLIM)
        info['profile'] = match_profile(class_concept(), body, PROFILE_MATCH)
        info['suit'] = apply_class_suit(class_concept(), body)
        bpy.data.objects['SandBall'].hide_render = True
        info['K'] = CONCEPT_K
        return info
    global CONCEPT_FOOT, CONCEPT_AXES
    if stage == 'hair' and HAIR_LOCKS:
        cc = class_concept(); hairline, chin = girl_face_rows(cc)
        info = build_hair_locks(rig, head, HAIR_LOCKS, (cc.foot - chin)/cc.K)
        if HAIR_POST: info['post'] = HAIR_POST(bpy.data.objects['Hair'])
        if not HEAD_SCALP_PAINT:
            for f in head.data.polygons: f.material_index = 0
        if HAIR_CHAIN > 1: info['chain'] = add_hair_chain(rig, bpy.data.objects['Hair'], HAIR_CHAIN, HAIR_TIP)
        bpy.data.objects['SandBall'].hide_render = True
        info['K'] = CONCEPT_K
        return info
    if stage == 'hair' and KEEP_BASE_HAIR:
        chain = add_hair_chain(rig, bpy.data.objects['Hair'], HAIR_CHAIN, HAIR_TIP) if HAIR_CHAIN > 1 else ['hair']
        return {'hair': 'base', 'chain': chain, 'K': CONCEPT_K}   # chioma e ciocche della base, ricolorate da set_palettes()
    if stage == 'hair' and HEAD_FIT:
        CONCEPT_K, CONCEPT_FOOT, CONCEPT_AXES = head_fit()
    if stage == 'hair' and HAIR_PARTS:
        cc = Concept(GIRL_CONCEPT, GIRL_H, girl_classify, CLASS_NAME, axis_mask=girl_body_mask, K=CONCEPT_K, foot=CONCEPT_FOOT, axes=CONCEPT_AXES)
        hairline, chin = girl_face_rows(cc)
        paint_girl_scalp(cc, head, hairline, chin)
        CONCEPT_FOOT = CONCEPT_AXES = None
        info = {'hairline': hairline, 'chin': chin, 'parts': build_hair_parts(rig, head, HAIR_PARTS)}
        bpy.data.objects['SandBall'].hide_render = True
        return info
    info = make_girl(stage, concept_name=CLASS_NAME)
    CONCEPT_FOOT = CONCEPT_AXES = None
    if stage == 'hair':
        hair_obj = bpy.data.objects['Hair']
        if HAIR_XY_SCALE != 1.0: info['hair_xy'] = scale_hair_xy(hair_obj, head, HAIR_XY_SCALE)
        if HAIR_CHAIN > 1: info['chain'] = add_hair_chain(rig, hair_obj, HAIR_CHAIN, HAIR_TIP)
    if stage == 'hair' and HEAD_FIT:
        info['head_fit'] = [round(CONCEPT_K, 1)]
    if stage == 'body':
        # Mantiene il parent, ma consente al collo di avanzare nella posa seduta (come la nemica base).
        with bpy.context.temp_override(object=rig, active_object=rig, selected_objects=[rig], selected_editable_objects=[rig]):
            bpy.ops.object.mode_set(mode='EDIT')
            rig.data.edit_bones['head'].use_connect = False
            bpy.ops.object.mode_set(mode='OBJECT')
        refine_class_body(body, *BODY_VOLUMES)
        info['legs'] = slim_legs(body, rig, LEG_SLIM)
        info['suit'] = apply_class_suit(class_concept(), body)
    bpy.data.objects['SandBall'].hide_render = True
    info['K'] = CONCEPT_K
    return info
