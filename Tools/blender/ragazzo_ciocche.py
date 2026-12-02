"""Chioma a ciocche del ragazzo, dal suo turnaround: capelli corti castani, ciuffo spazzato in alto e all'indietro con la riga di lato,
lati corti, nuca con ciocche a punta. Stessa tecnica di nemiche e protagonista (chioma_ciocche.py); i numeri sono in `BOY_HAIR`.
La barba resta dipinta sul viso (materiale dei capelli della testa) e la calotta ne segue il bordo (`painted`).

Uso, con ragazzo.blend aperto e dopo blender_pipeline.py e ragazzo_pipeline.py (il corpo approvato non si ricostruisce):
    exec(open(os.path.join(BLEND_DIR, 'ragazzo_ciocche.py'), encoding='utf-8').read())
    rebuild_boy_hair()                      # poi salvare ragazzo.blend e rifare l'atlante con build_boyfriend
    preview_boy_dirs(png, scale=4)          # idle nelle 8 direzioni
"""
import bpy, bmesh, math, numpy as np
from mathutils import Vector
exec(open(os.path.join(BLEND_DIR, 'chioma_ciocche.py'), encoding='utf-8').read())

BOY_HAIR = dict(
    material='BoyHair',
    chin_z=1.34,          # quota del mento (rig locale): sopra tutto segue la testa
    cap=1.07, cap_front=1.02, cap_z=0.92,
    quiff=9,              # ciocche del ciuffo, da un lato all'altro
    quiff_lift=0.07,      # quanto il ciuffo sale sopra il cranio sul davanti
    quiff_sweep=0.05,     # quanto e' spinto all'indietro
    back_locks=11,        # ciocche della nuca e della corona
    side_locks=3,         # ciocche per lato sopra le orecchie
    r0=0.05,              # raggio delle ciocche
)


def boy_hair_spec(c, h, z_chin, p=None):
    p = p or BOY_HAIR; sc = p['cap']; paths = []
    def scalp(az, el, k=None):
        k = sc if k is None else k
        return Vector((h.x*k*math.sin(el)*math.sin(az), c.y + h.y*k*math.sin(el)*math.cos(az), c.z + h.z*k*math.cos(el)))
    def radii(n, r0, taper_from=0.35):
        return [r0*(1.0 if i/(n - 1) < taper_from else max(0.25, 1 - (i/(n - 1) - taper_from)/(1 - taper_from)*0.8)) for i in range(n)]
    # ciuffo: meridiani dal bordo della fronte alla corona; il davanti sale e si piega all'indietro
    for i in range(p['quiff']):
        u = i/(p['quiff'] - 1)*2 - 1; phi = u*math.radians(48)
        pts = []
        for k in range(15):
            s = k/14*2 - 1                                     # -1 fronte, 0 cima, +1 dietro
            el = math.radians(43)*abs(s)**1.1 if s < 0 else math.radians(38)*s
            az = math.pi - phi if s < 0 else phi*(1 - s*0.4)
            el = max(el, math.radians(16)*abs(u)*(1 - abs(s)))        # i meridiani non convergono tutti sul polo: niente punta in cima
            q = scalp(az, el, p['cap_front'] + 0.03 + 0.03*(1 - abs(s)))
            fr = max(0.0, -s)                                  # solo sul davanti
            q.z += p['quiff_lift']*fr**0.8*(1 - 0.5*abs(u)); q.y += p['quiff_sweep']*fr
            pts.append(tuple(q))
        paths.append({'pts': pts, 'r': radii(len(pts), p['r0'] + 0.005*(1 - abs(u)), 0.55)})
    # lati: dalla tempia verso l'orecchio, corti
    for sd in (-1, 1):
        for j in range(p['side_locks']):
            az = math.pi - sd*math.radians(66 + 9*j); pts = []
            for k in range(9):
                t = k/8; pts.append(tuple(scalp(az + sd*0.0, math.radians(52 + 24*t), sc)))
            paths.append({'pts': pts, 'r': radii(len(pts), p['r0'] - 0.006, 0.4)})
    # nuca e corona: ciocche a punta che scendono dalla cima verso il collo
    for i in range(p['back_locks']):
        u = i/(p['back_locks'] - 1)*2 - 1; az = u*math.radians(80); pts = []
        for k in range(12):
            t = k/11; pts.append(tuple(scalp(az, math.radians(20 + 62*t + 6*abs(u)), sc - 0.02*t)))
        paths.append({'pts': pts, 'r': radii(len(pts), p['r0'] + 0.004, 0.4)})
    return {'cap': {'scale': sc, 'scale_front': p['cap_front'], 'scale_z': p['cap_z'], 'painted': True, 'front': 0.26, 'back': -0.6},
            'paths': paths, 'sides': 6, 'material': p['material']}


def rebuild_boy_hair(p=None):
    """sostituisce 'Hair' (e 'FrontHair') con la chioma a ciocche; testa, corpo e barba dipinta restano quelli attuali"""
    p = p or BOY_HAIR
    rig, head = bpy.data.objects['Rig'], bpy.data.objects['Head']
    return build_hair_locks(rig, head, lambda c, h, z: boy_hair_spec(c, h, z, p), p['chin_z'])


def preview_boy_dirs(out_path, scale=4, pose=None, yaws=(0, 45, 90, 135, 180, -135, -90, -45)):
    """posa `pose(t)` (predefinita idle del ragazzo) nelle direzioni `yaws`, ingrandita su fondo grigio"""
    (pose or boy_idle)(0.0)
    out = render_sprites(list(yaws), shadow=True)
    bg = np.array([0.55, 0.55, 0.58]); row = []
    for img in out:
        a = img[..., 3:4]; row.append(np.concatenate([img[..., :3]*a + bg*(1 - a), np.ones_like(a)], 2))
    save_rgba(np.repeat(np.repeat(np.concatenate(row, 1), scale, 0), scale, 1), out_path)
    clear_pose()
    return out_path
