"""
Fischietto da bagnino (tenuto in pugno) - da eseguire DENTRO Blender dopo blender_pipeline.py, concept_model.py e
racchettone_modello.py (servono toon_mat, flat_mat, new_obj, parent_to_bone, _basis, _prism).

make_whistle() e' generico: corpo ellittico, bocchino cilindrico e foro scuro in una sola mesh con tre materiali, parentata a un osso e
orientata sulla base dell'osso a riposo (d = lungo l'osso, w = perpendicolare, n = normale). Tutti i valori sono parametri; la ricetta del
Fischietto di Beatch Slash! e' WHISTLE_RECIPE. L'oggetto e' hide_render nel .blend salvato: solo i gesti che lo usano lo mostrano.
"""
import bpy, math, bmesh
from mathutils import Vector


def make_whistle(name="Whistle", rig_name="Rig", bone="hand.R", grip_at=0.07, side=1.0, body_len=0.05, body_h=0.03, body_th=0.04,
                 mouth_len=0.045, mouth_r=0.014, hole_r=0.011, seg=14,
                 body_hex=("#8c2328", "#c73633", "#ee4b45", "#ff7970"), mouth_hex=("#a39aa6", "#d2cbd6", "#f2eef4", "#ffffff"),
                 hole_hex="#3a1418"):
    """crea il fischietto e lo parenta all'osso; ritorna l'oggetto. grip_at = distanza dalla testa dell'osso lungo d; side = +1 o -1: da che
    parte (lungo w) sporge il bocchino"""
    rig = bpy.data.objects[rig_name]
    head, d, w, n = _basis(rig, bone)
    c0 = head + d * grip_at
    mats = [toon_mat(name + "_Body", list(body_hex)), toon_mat(name + "_Mouth", list(mouth_hex)), flat_mat(name + "_Hole", hole_hex)]

    def build(bm):
        _prism(bm, c0, w, d, n, body_len, body_h, body_th, seg, 0)                                   # corpo
        _prism(bm, c0 + w * (side * (body_len + mouth_len / 2 - 0.01)), d, n, w, mouth_r, mouth_r, mouth_len, 8, 1)   # bocchino
        _prism(bm, c0 + n * (body_th / 2 + 0.002), w, d, n, hole_r, hole_r, 0.006, 8, 2)            # foro
        bmesh.ops.recalc_face_normals(bm, faces=bm.faces)

    o = new_obj(name, build)
    for m in mats: o.data.materials.append(m)
    parent_to_bone(o, rig, bone)
    o.hide_render = True
    return o


# Ricetta del Fischietto di Beatch Slash!: corpo e bocchino turchesi come l'icona dell'abilità (i capelli della protagonista sono rossi: il rosso non si vedrebbe), ingrandito per leggersi a 48 px.
# Gli atlanti esistenti sono stati ricolorati con Tools/pixelorama/whistle_recolor.py (stessi toni): rifare il gesto in Blender dà lo stesso colore.
WHISTLE_RECIPE = dict(name="Whistle", bone="hand.R", grip_at=0.10, side=1.0, body_len=0.07, body_h=0.04, body_th=0.05, mouth_len=0.06,
                      mouth_r=0.02, hole_r=0.014, body_hex=("#027785", "#03a8b5", "#31f1e2", "#fdfce5"), mouth_hex=("#027785", "#0295aa", "#0dd7ca", "#fdfce5"))


def build_fischietto():
    clear_pose(); bpy.context.view_layer.update()
    if "Whistle" in bpy.data.objects: bpy.data.objects.remove(bpy.data.objects["Whistle"], do_unlink=True)
    return make_whistle(**WHISTLE_RECIPE)
