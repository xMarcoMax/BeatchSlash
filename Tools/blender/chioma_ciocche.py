"""Chioma a ciocche: nastri tubolari ondulati che partono dal cranio e scendono lungo il flusso dei capelli del turnaround, piu'
una calotta sul cranio. Generico: i percorsi arrivano dalla ricetta (funzione `HAIR_LOCKS(c, h, z_chin)` che restituisce
{'cap': {'scale', 'front', 'back'}, 'paths': [{'pts': [(x, y, z)], 'r': [raggio]}]} in coordinate mondo del rig).
Caricato da classi_modello.py (stesso namespace: usa bpy, bmesh, math, np, Vector, parent_to_bone).
Il visual hull riempie la sagoma e non da' onde, ciocche o punte; qui l'ondulazione e' nei percorsi.
"""


def lock_wave(p0, p1, length, amp, wavelength, phase=0.0, flare=0.0, steps=36):
    """percorso ondulato da p0 a p1 (coordinate mondo): onda sinusoidale laterale (asse x) con ampiezza crescente e apertura
    `flare` (frazione della x di partenza aggiunta alla fine). Restituisce le coordinate dei punti"""
    p0, p1 = Vector(p0), Vector(p1); out = []
    for i in range(steps):
        t = i/(steps - 1); p = p0.lerp(p1, t)
        a = amp*(0.35 + 0.65*t)*math.sin(2*math.pi*t*length/wavelength + phase)
        p.x += a + p0.x*flare*t
        out.append(tuple(p))
    return out


def catmull(points, samples=30):
    """Catmull-Rom spline through the control points (list of (x, y, z)): smooth path for a ponytail or a long wavy lock"""
    P = [Vector(p) for p in points]; ext = [P[0]*2 - P[1]] + P + [P[-1]*2 - P[-2]]; out = []; segs = len(P) - 1
    for s in range(samples):
        u = s/(samples - 1)*segs; i = min(int(u), segs - 1); f = u - i
        p0, p1, p2, p3 = ext[i], ext[i + 1], ext[i + 2], ext[i + 3]
        out.append(tuple(0.5*((2*p1) + (-p0 + p2)*f + (2*p0 - 5*p1 + 4*p2 - p3)*f*f + (-p0 + 3*p1 - 3*p2 + p3)*f**3)))
    return out


def helix_path(top, length, radius, turns, steps=28, phase=0.0, drift=(0.0, 0.0)):
    """curl: helix descending from `top` by `length` (z), `turns` turns of radius `radius`, optional horizontal drift (x, y) at the tip"""
    top = Vector(top); out = []
    for i in range(steps):
        t = i/(steps - 1); a = phase + 2*math.pi*turns*t
        out.append((top.x + radius*math.cos(a) + drift[0]*t, top.y + radius*math.sin(a) + drift[1]*t, top.z - length*t))
    return out


def loop_path(center, radius, tilt_x, tilt_z, steps=22, phase=0.0):
    """circle (a loop of a bun) around `center`, tilted: rotated by tilt_x about x and tilt_z about z (radians)"""
    from mathutils import Euler
    c = Vector(center); out = []
    for i in range(steps + 1):
        a = phase + 2*math.pi*i/steps
        p = Vector((radius*math.cos(a), radius*math.sin(a), 0.0)); p.rotate(Euler((tilt_x, 0.0, tilt_z)))
        out.append(tuple(c + p))
    return out


def tube_arrays(paths, sides=6):
    """vertici e facce di tubi lungo i percorsi, con raggio per punto e punta chiusa"""
    verts, faces, info = [], [], []
    for pi, path in enumerate(paths):
        P = [Vector(p) for p in path['pts']]; R = path['r']; n = len(P); base = len(verts); t = Vector((0, 0, -1))
        for i in range(n):
            t = (P[min(i + 1, n - 1)] - P[max(i - 1, 0)]).normalized()
            ref = Vector((0, 1, 0)) if abs(t.y) < 0.9 else Vector((1, 0, 0))
            u = t.cross(ref).normalized(); v = t.cross(u)
            for k in range(sides):
                a = 2*math.pi*k/sides; verts.append(P[i] + (u*math.cos(a) + v*math.sin(a))*R[i]); info.append((pi, i/(n - 1)))
        for i in range(n - 1):
            for k in range(sides):
                a0 = base + i*sides + k; a1 = base + i*sides + (k + 1) % sides
                faces.append((a0, a1, a1 + sides, a0 + sides))
        tip = len(verts); verts.append(P[-1] + t*R[-1]*0.8); info.append((pi, 1.0)); last = base + (n - 1)*sides
        for k in range(sides): faces.append((last + k, last + (k + 1) % sides, tip))
    return verts, faces, info


def build_hair_locks(rig, head, spec_fn, z_chin):
    """oggetto 'Hair' = calotta + tubi delle ciocche; pesi head/hair come la chioma a visual hull (sopra il mento segue la testa,
    sotto l'osso dei capelli), legato all'armatura"""
    for n in ('Hair', 'FrontHair'):
        if n in bpy.data.objects: bpy.data.objects.remove(bpy.data.objects[n], do_unlink=True)
    bpy.context.view_layer.update()
    to_rig = rig.matrix_world.inverted() @ head.matrix_world       # coordinate locali del rig (la chioma e' figlia del rig: con un rig scalato non si somma la scala)
    hv = np.array([(to_rig @ v.co)[:] for v in head.data.vertices])
    c = Vector(((hv.max(0) + hv.min(0))/2).tolist()); h = Vector(((hv.max(0) - hv.min(0))/2).tolist())
    spec = spec_fn(c, h, z_chin)
    verts, faces, info = tube_arrays(spec['paths'], spec.get('sides', 6))
    me = bpy.data.meshes.new('Hair'); me.from_pydata(verts, [], faces); me.update()
    cap = spec['cap']; bm = bmesh.new(); bm.from_mesh(head.data); bm.transform(to_rig)
    front_z, back_z = c.z + cap['front']*h.z, c.z + cap['back']*h.z
    kill = []
    for f in bm.faces:
        p = f.calc_center_median(); yb = min(1.0, max(0.0, ((p.y - c.y)/h.y + 1)/2))
        if cap.get('painted'):                                 # il bordo della calotta segue il viso aperto dipinto sulla testa (materiale 0 = pelle)
            if f.material_index == 0: kill.append(f)
        elif p.z < front_z + (back_z - front_z)*yb: kill.append(f)
    bmesh.ops.delete(bm, geom=kill, context='FACES')
    s_front = cap.get('scale_front', cap['scale'])             # la calotta e' piu' aderente davanti (sul viso) e piu' voluminosa dietro
    for v in bm.verts:
        yb = min(1.0, max(0.0, ((v.co.y - c.y)/h.y + 1)/2)); v.co = c + (v.co - c)*(s_front + (cap['scale'] - s_front)*yb)
        v.co.z = c.z + (v.co.z - c.z)*cap.get('scale_z', 1.0)      # appiattisce la calotta in altezza (la cima deve restare nella cella dello sprite)
    n_cap = len(bm.verts); bm.from_mesh(me); bm.to_mesh(me); bm.free()
    me.materials.append(bpy.data.materials[spec.get('material', 'Hair')])
    for f in me.polygons: f.use_smooth = True
    hair = bpy.data.objects.new('Hair', me); head.users_collection[0].objects.link(hair)
    gh, gr = hair.vertex_groups.new(name='head'), hair.vertex_groups.new(name='hair')
    for v in hair.data.vertices:
        wr = min(1.0, max(0.0, (z_chin + 0.05 - v.co.z)/0.35))
        if v.index >= n_cap:                                  # percorso con funzione dei pesi (es. coda: peso dell'osso dei capelli dalla radice)
            pi, tt = info[v.index - n_cap]; fn = spec['paths'][pi].get('hw')
            if fn: wr = fn(tt)
        gh.add([v.index], 1.0 - wr, 'REPLACE'); gr.add([v.index], wr, 'REPLACE')
    hair.parent = rig
    a = hair.modifiers.new('Armature', 'ARMATURE'); a.object = rig
    return {'locks': len(spec['paths']), 'verts': len(me.vertices)}
