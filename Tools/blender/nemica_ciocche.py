"""Chioma a ciocche della nemica base, dal suo turnaround: viola, lunga e liscia fino ai fianchi, riga in mezzo, due ciocche per lato
che incorniciano il viso e scendono dritte lungo le spalle. Stessa tecnica di boss e Influencer (chioma_ciocche.py).

Uso, con nemica.blend aperto e dopo blender_pipeline.py:
    exec(open(os.path.join(BLEND_DIR, 'nemica_ciocche.py'), encoding='utf-8').read())
    rebuild_base_hair()         # poi salvare nemica.blend e rifare l'atlante con nemica_pipeline.py (build_enemy_steps)
Rimuove 'Hair' e 'FrontHair' della versione a visual hull e costruisce la nuova chioma (osso 'hair' unico: le animazioni della base
muovono solo quello).
"""
import bpy, bmesh, math, numpy as np
from mathutils import Vector
exec(open(os.path.join(BLEND_DIR, 'chioma_ciocche.py'), encoding='utf-8').read())

BASE_HAIR_HEM = 0.80     # orlo della chioma dietro (fianchi, come la chioma precedente della base)
BASE_CHIN_Z = 1.31       # quota del mento della nemica base (pesi: sopra segue la testa, sotto l'osso dei capelli)


def base_hair_spec(c, h, z_chin):
    sc = 1.04; paths = []
    def scalp(ang, el):
        return Vector((h.x*sc*math.sin(el)*math.sin(ang), c.y + h.y*sc*math.sin(el)*math.cos(ang), c.z + h.z*sc*math.cos(el)))
    def y_back(z):
        k = min(1.0, max(0.0, (c.z - 0.35 - z)/(c.z - 0.35 - BASE_HAIR_HEM)))
        return 0.13 + 0.22*k*k*(3 - 2*k)
    def radii(n, r0, taper_from=0.7):
        return [r0*(1.0 if i/(n - 1) < taper_from else max(0.35, 1 - (i/(n - 1) - taper_from)/(1 - taper_from)*0.65)) for i in range(n)]
    N = 15
    for layer in (0, 1):
        for i in range(N):
            u = i/(N - 1)*2 - 1 + (0.5/(N - 1)*2 if layer else 0)
            u = max(-1.0, min(1.0, u)); ang = u*math.radians(100); el0 = math.radians(16 + 40*abs(u))
            pts = [tuple(scalp(ang, el0 + (math.radians(100) - el0)*k/9)) for k in range(10)]
            ps = Vector(pts[-1]); z_end = BASE_HAIR_HEM - 0.03*(1 - abs(u)) + 0.015*math.sin(i*2.3 + layer) - 0.01
            for k in range(1, 28):
                t = k/27; z = ps.z + (z_end - ps.z)*t
                x = ps.x*(1 + 0.05*t) + 0.004*math.sin(2*math.pi*t*1.2 + i)           # liscia: quasi nessuna onda
                y = ps.y + (y_back(z) - ps.y)*min(1.0, t*2.2) + layer*0.035
                pts.append((x, y, z))
            paths.append({'pts': pts, 'r': radii(len(pts), 0.047 - 0.005*layer)})
    # dalla riga in mezzo: due ciocche per lato coprono i bordi della fronte e scendono dritte ai lati del viso e lungo le spalle
    for s in (-1, 1):
        for j in range(3):
            pts = [tuple(scalp(math.pi + s*(0.25 + 1.3*k/10 + 0.08*j), math.radians(24 + 64*(k/10)**2.5 + 2*j))) for k in range(11)]   # sopra le tempie, mai sugli occhi
            ps = Vector(pts[-1]); z_end = 0.86 - 0.03*j; x_end = s*(0.345 + 0.01*j)
            for k in range(1, 30):
                t = k/29; z = ps.z + (z_end - ps.z)*t
                x = ps.x + (x_end - ps.x)*t + s*0.004*math.sin(2*math.pi*t*1.1 + j)
                y = ps.y + (0.05 - ps.y)*min(1.0, t*1.6)
                pts.append((x, y, z))
            paths.append({'pts': pts, 'r': radii(len(pts), 0.042 - 0.003*j, 0.75)})
    return {'cap': {'scale': 1.03, 'front': 0.24, 'back': -0.62}, 'paths': paths, 'sides': 6}


def rebuild_base_hair():
    rig, head = bpy.data.objects['Rig'], bpy.data.objects['Head']
    for n in ('HairStrandsMap',):
        if n in bpy.data.objects: bpy.data.objects.remove(bpy.data.objects[n], do_unlink=True)
    return build_hair_locks(rig, head, base_hair_spec, BASE_CHIN_Z)
