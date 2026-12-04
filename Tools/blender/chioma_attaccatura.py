"""Chioma a ciocche che partono dall'attaccatura del turnaround e vanno all'indietro (generico: nessun nome di personaggio).

Uso, nella ricetta di una classe (dopo classi_modello.py / chioma_ciocche.py):
    exec(open(os.path.join(BLEND_DIR, 'chioma_attaccatura.py'), encoding='utf-8').read())
    HAIRLINE = hairline_from_concept(class_concept(), face_row=300)             # [(dx px dal centro del viso, riga della prima pelle)]
    def my_spec(c, h, z_chin): return hairline_hair_spec(c, h, z_chin, HAIRLINE, chin_row=357, eye_row=292, sx=0.0033, hem=1.0, side_hem=1.2, ...)
    HAIR_LOCKS = my_spec; HEAD_SCALP_PAINT = False
Ogni ciocca nasce sul punto dell'attaccatura, segue il meridiano del cranio a lunghezza d'arco regolare (le ciocche sul cranio non
tagliano la calotta), poi scende lunga. Il cranio non ha calotta liscia a vista davanti: con HEAD_SCALP_PAINT False la testa resta
pelle e l'attaccatura la fanno solo le ciocche (niente toppa colorata con bordo a scalini).
"""
import math
import numpy as np
from mathutils import Vector


def hairline_from_concept(cc, face_row=300, rows=(165, 330), half=80, step=9, run=10, skin=1):
    """attaccatura nella vista frontale del concept: per ogni colonna (dx dal centro del viso) la prima riga di pelle che dura `run` righe
    (i riflessi dei capelli non contano), poi media su 3 punti. Il centro del viso e' il centro della pelle alla riga `face_row`."""
    cls = cc.cls; cf = int(cc.cf)
    xs = np.where(cls[face_row, cf - 140:cf + 141] == skin)[0] + cf - 140
    fc = (xs.min() + xs.max())/2.0
    pts = []
    for dx in range(-half, half + 1, step):
        col = cls[rows[0]:rows[1], int(round(fc)) + dx] == skin
        ok = np.where(np.convolve(col.astype(int), np.ones(run, int), 'valid') == run)[0]
        if len(ok): pts.append((dx, rows[0] + int(ok[0])))
    r = np.array([p[1] for p in pts], float); smooth = np.convolve(np.pad(r, 1, mode='edge'), np.ones(3)/3, 'valid')
    return [(dx, float(v)) for (dx, _), v in zip(pts, smooth)]


def hairline_hair_spec(c, h, z_chin, hairline, *, chin_row, eye_row, sx, step=9, eye_z=1.557, hem=1.0, hem_var=0.09, side_hem=1.2,
                       fan=0.30, out_k=1.07, flare=-0.10, side_flare=-0.04, r0=0.040, side_r0=0.045, side_count=5, side_x0=0.262,
                       wave=0.014, side_wave=None, x_clamp=0.30, drift=0.0, gather=None, gather_x=(-0.05, 0.20), cap=None, store=None):
    """spec per build_hair_locks. c, h = centro e mezze dimensioni della testa; hairline da hairline_from_concept; sx = unita' del rig per px
    in orizzontale, la scala verticale e' ricavata da mento e occhi (chin_row, eye_row del concept; z_chin e eye_z del modello);
    hem = quota dell'orlo dietro, side_hem = quota dell'orlo ai lati del collo, fan = apertura a ventaglio dall'attaccatura alla nuca,
    gather = punto (x, y, z) dove le punte delle ciocche convergono (treccia o coda); il peso va da 1 per le ciocche con x0 <= gather_x[0] a 0 per x0 >= gather_x[1]
    (le altre cadono libere); drift = spostamento laterale (unita' del rig, + = verso +x) accumulato dall'attaccatura alla nuca: la riga laterale (ciocche che scivolano da un lato).
    `store` (dict) riceve la lista dei percorsi per alternate_strand_materials."""
    sz = (eye_z - z_chin)/(chin_row - eye_row)
    paths = []
    side_wave = wave if side_wave is None else side_wave
    def radii(n, rr, taper_from=0.6):
        return [rr*(1.0 if i/(n - 1) < taper_from else max(0.28, 1 - (i/(n - 1) - taper_from)/(1 - taper_from)*0.75)) for i in range(n)]
    def strand(x0, z0, layer, i, long_end, fl, wv, rr, yf=None):
        x0 = max(-h.x*0.97, min(h.x*0.97, x0)); z0 = min(z0, c.z + h.z*0.97)
        pts = []; N = 24
        if yf is None:
            xe = max(-x_clamp, min(x_clamp, x0)); r0e = math.sqrt(max(1 - (xe/h.x)**2, 1e-4))
            th0 = math.asin(max(-1.0, min(1.0, (z0 - c.z)/(h.z*r0e))))
        else:                                                   # partenza dietro l'orecchio (y dato)
            r0e = math.sqrt(max(1 - (x0/h.x)**2, 1e-4)); th0 = math.acos(max(-1.0, min(1.0, -(yf - c.y)/(h.y*r0e))))
        for k in range(N):
            t = k/(N - 1); th = th0 + (math.pi - th0)*t
            x = max(-x_clamp, min(x_clamp, x0*(1 + fan*t) + drift*t))
            r = math.sqrt(max(1 - (x/h.x)**2, 1e-4))
            y = c.y - h.y*r*math.cos(th); z = c.z + h.z*r*math.sin(th)
            v = Vector((x, y, z)) - c; pts.append(tuple(c + v*(out_k + 0.015*layer)))
        ps = Vector(pts[-1])
        for k in range(1, 28):
            t = k/27; z = ps.z + (long_end - ps.z)*t
            kk = min(1.0, max(0.0, (c.z - 0.35 - z)/(c.z - 0.35 - long_end)))
            y = ps.y + (c.y + h.y*(1.06 + 0.20*kk*kk*(3 - 2*kk)) - ps.y)*min(1.0, t*1.6)*0.25
            xk = ps.x*(1 + fl*t) + wv*(0.3 + 0.7*t)*math.sin(2*math.pi*t*(ps.z - long_end)/0.22 + i*0.7 + layer*1.1)
            y = max(y, ps.y)
            if gather is not None:                               # le punte convergono sul punto di raccolta (treccia, coda)
                wgt = max(0.0, min(1.0, (gather_x[1] - x0)/(gather_x[1] - gather_x[0])))*(max(0.0, (t - 0.15)/0.85)**1.1)
                xk += (gather[0] - xk)*wgt; y += (gather[1] - y)*wgt; z += (gather[2] - z)*wgt
            pts.append((xk, y, z))
        return {'pts': pts, 'r': radii(len(pts), rr - 0.004*layer)}
    for layer in (0, 1):                                        # attaccatura: una ciocca per punto, due strati sfalsati
        for i, (dx, row) in enumerate(hairline):
            x0 = (dx + (step/2 if layer else 0))*sx; z0 = z_chin + (chin_row - row)*sz
            end = hem - hem_var*(1 - min(1.0, abs(x0)/0.25)) + 0.05*math.sin(i*1.9 + layer*1.3)
            paths.append(strand(x0, z0, layer, i, end, flare, wave, r0))
    for s in (-1, 1):                                           # lati: dall'altezza dell'orecchio, dietro di esso, ai lati del collo
        for j in range(side_count):
            x0 = s*(side_x0 + 0.012*j); ys = c.y - 0.02 + 0.03*j
            z0 = c.z + h.z*math.sqrt(max(1 - (x0/h.x)**2 - ((ys - c.y)/h.y)**2, 0.0)) - 0.02
            paths.append(strand(x0, z0, j % 2, 40 + j, side_hem - 0.03*j, side_flare, side_wave, side_r0, yf=ys))
    if store is not None: store['paths'] = paths
    return {'cap': cap or {'scale': 1.02, 'front': 0.75, 'back': -0.9}, 'paths': paths, 'sides': 6}


def alternate_strand_materials(hair, paths, names=('Hair', 'HairHi', 'HairDark'), pattern=(0, 1, 0, 2), sides=6):
    """materiali alternati per ciocca (pattern = indici in `names`): le ciocche si leggono anche a 64 px. Le facce dei tubi sono in
    coda alla mesh (prima la calotta), nell'ordine dei percorsi."""
    import bpy
    me = hair.data; me.materials.clear()
    for n in names: me.materials.append(bpy.data.materials[n])
    tube = sum((len(p['pts']) - 1)*sides + sides for p in paths)
    k = len(me.polygons) - tube
    for i, p in enumerate(paths):
        n = (len(p['pts']) - 1)*sides + sides
        for f in range(k, k + n): me.polygons[f].material_index = pattern[i % len(pattern)]
        k += n
    return {'tube_faces': tube}


def strand_ramps(tones, prefix='Hair'):
    """rampe dei tre materiali delle ciocche alternate usando SOLO i tre toni dell'atlante (t1, t2, t3; il piu' scuro t0 non compare):
    cosi' la ricolorazione per varianti (shader dei toni) funziona anche con ciocche chiare e scure.
    Ritorna {prefix: tones, prefix+'Hi': ..., prefix+'Dark': ...} da unire a PALETTES."""
    t0, t1, t2, t3 = tones
    return {prefix: [t0, t1, t2, t3], prefix + 'Hi': [t2, t2, t3, t3], prefix + 'Dark': [t1, t1, t1, t2]}
