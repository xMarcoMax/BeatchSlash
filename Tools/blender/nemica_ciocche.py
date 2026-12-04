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
BASE_CHIN_ROW, BASE_EYE_ROW, BASE_HEAD_SX = 398, 325, 0.0039   # righe del turnaround (fronte) e unita' del rig per px
BASE_TONES = ['#2a1240', '#4b2a78', '#7043a1', '#a97fd9']       # toni dell'atlante (i tre piu' chiari) per le ciocche alternate
_SPEC = {}
if 'hairline_hair_spec' not in globals():
    exec(open(os.path.join(BLEND_DIR, 'chioma_attaccatura.py'), encoding='utf-8').read())


def base_hair_spec(c, h, z_chin):
    """chioma della base dal turnaround: riga in mezzo, attaccatura letta dal concept, ciocche lisce e dritte che partono da li' e vanno
    all'indietro (stessa tecnica delle nuove classi: niente calotta ne' toppa dipinta, quindi niente «cuffia»)"""
    if 'Concept' not in globals(): exec(open(os.path.join(BLEND_DIR, 'nemica_modello.py'), encoding='utf-8-sig').read(), globals())
    cc = Concept(GIRL_CONCEPT, GIRL_H, girl_classify, 'enemy', axis_mask=girl_body_mask)
    hairline = hairline_from_concept(cc, face_row=BASE_EYE_ROW, rows=(165, 340), half=90, step=9)
    return hairline_hair_spec(c, h, z_chin, hairline, chin_row=BASE_CHIN_ROW, eye_row=BASE_EYE_ROW, sx=BASE_HEAD_SX, step=9, hem=BASE_HAIR_HEM,
                              hem_var=0.03, side_hem=0.86, fan=0.10, out_k=1.04, flare=0.05, side_flare=0.0, r0=0.047, side_r0=0.044, side_count=3,
                              wave=0.004, cap={'scale': 1.03, 'front': 0.78, 'back': -0.62}, store=_SPEC)


def rebuild_base_hair():
    if 'Concept' not in globals(): exec(open(os.path.join(BLEND_DIR, 'nemica_modello.py'), encoding='utf-8-sig').read(), globals())
    rig, head = bpy.data.objects['Rig'], bpy.data.objects['Head']
    for n in ('HairStrandsMap',):
        if n in bpy.data.objects: bpy.data.objects.remove(bpy.data.objects[n], do_unlink=True)
    ramps = strand_ramps(BASE_TONES)
    for name in ('HairHi', 'HairDark'):
        if name not in bpy.data.materials: toon_mat(name, ramps[name])
        set_ramp(next(n for n in bpy.data.materials[name].node_tree.nodes if n.type == 'VALTORGB'), ramps[name])
    info = build_hair_locks(rig, head, base_hair_spec, BASE_CHIN_Z)
    info['post'] = alternate_strand_materials(bpy.data.objects['Hair'], _SPEC['paths'], pattern=(0, 0, 1, 0, 0, 2))
    for f in head.data.polygons: f.material_index = 0           # testa tutta pelle: l'attaccatura la fanno le ciocche
    return info
