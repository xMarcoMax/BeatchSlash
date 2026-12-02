"""
Secchia di sabbia tenuta in mano - da eseguire DENTRO Blender dopo blender_pipeline.py, concept_model.py e racchettone_modello.py
(servono toon_mat, new_obj, parent_to_bone, _basis, _prism).

make_bucket() e' generico: secchia a tronco di cono con bordo, manico ad arco fatto di piccoli blocchi, sabbia in cima; una sola mesh con
quattro materiali, parentata a un osso e orientata sulla base dell'osso a riposo (d = lungo l'osso, w = perpendicolare, n = normale).
L'asse della secchia (verso l'apertura) e' uno dei tre assi di quella base (`axis` = 'd', 'w' o 'n', con `sign` +1 o -1). Tutti i valori
sono parametri; la ricetta della secchia di Beatch Slash! e' BUCKET_RECIPE. L'oggetto e' hide_render nel .blend salvato.
"""
import bpy, math, bmesh
from mathutils import Vector


def _ring(bm, c, u, v, r, seg):
    return [bm.verts.new(c + (u * math.cos(2 * math.pi * i / seg) + v * math.sin(2 * math.pi * i / seg)) * r) for i in range(seg)]


def _frustum(bm, c, axis, u, v, r_bottom, r_top, h, seg, mat):
    """tronco di cono con la base in c - axis*h/2 e la bocca in c + axis*h/2, chiuso su entrambi i lati"""
    bot = _ring(bm, c - axis * (h / 2), u, v, r_bottom, seg); top = _ring(bm, c + axis * (h / 2), u, v, r_top, seg)
    faces = [bm.faces.new(bot[::-1]), bm.faces.new(top)]
    for i in range(seg):
        j = (i + 1) % seg
        faces.append(bm.faces.new((bot[i], bot[j], top[j], top[i])))
    for f in faces: f.material_index = mat


def make_bucket(name="Bucket", rig_name="Rig", bone="hand.R", grip_at=0.10, offset=(0.0, 0.0, 0.0), axis="n", sign=1.0,
                r_bottom=0.07, r_top=0.095, height=0.12, rim_r=0.105, rim_h=0.022, handle_r=0.09, seg=14,
                body_hex=("#102a8a", "#1550d6", "#2f7bf0", "#8ec5ff"), handle_hex=("#b8301c", "#e8502c", "#ff7a3c", "#ffb070"),
                sand_hex=("#b8791c", "#e9a826", "#ffd04a", "#fff09a")):
    """crea la secchia e la parenta all'osso; ritorna l'oggetto. grip_at = distanza dalla testa dell'osso lungo d; offset = spostamento
    (d, w, n) del centro; handle_r = raggio dell'arco del manico; tutte le misure in unita' del rig"""
    rig = bpy.data.objects[rig_name]
    head, d, w, n = _basis(rig, bone)
    ax = {"d": d, "w": w, "n": n}[axis] * sign
    u = {"d": w, "w": d, "n": w}[axis]; v = ax.cross(u).normalized(); u = v.cross(ax).normalized()
    c = head + d * (grip_at + offset[0]) + w * offset[1] + n * offset[2]
    mats = [toon_mat(name + "_Body", list(body_hex)), toon_mat(name + "_Handle", list(handle_hex)), toon_mat(name + "_Sand", list(sand_hex))]

    def build(bm):
        _frustum(bm, c, ax, u, v, r_bottom, r_top, height, seg, 0)                                   # corpo
        top = c + ax * (height / 2)
        _frustum(bm, top - ax * (rim_h / 2), ax, u, v, r_top, rim_r, rim_h, seg, 0)                  # bordo
        _prism(bm, top - ax * 0.004, u, v, ax, r_top - 0.012, r_top - 0.012, 0.012, seg, 2)          # sabbia in cima
        for k in range(9):                                                                           # manico ad arco
            a = math.pi * k / 8
            pos = top + (u * math.cos(a) + ax * math.sin(a)) * handle_r
            _prism(bm, pos, v, u, ax, 0.013, 0.02, 0.02, 6, 1)
        bmesh.ops.recalc_face_normals(bm, faces=bm.faces)

    o = new_obj(name, build)
    for m in mats: o.data.materials.append(m)
    parent_to_bone(o, rig, bone)
    o.hide_render = True
    return o


# Ricetta della secchia di Beatch Slash!: blu con manico arancione e sabbia dorata (come l'icona dell'abilita'), ingrandita rispetto al vero
# per leggersi a 48 px; apertura verso l'alto e in avanti nel lancio (asse w negativo della mano). Tenuta a due mani: la destra sta sotto
# il fondo (il centro del palmo a 0,07 dalla testa dell'osso, fondo appoggiato al palmo: offset w = -(altezza/2 + 0,01)), la sinistra sul bordo
BUCKET_RECIPE = dict(name="Bucket", bone="hand.R", axis="w", sign=-1.0, grip_at=0.07, offset=(0.0, -0.12, 0.0), r_bottom=0.13, r_top=0.175,
                     height=0.22, rim_r=0.19, rim_h=0.035, handle_r=0.17)


def build_secchia(**overrides):
    clear_pose(); bpy.context.view_layer.update()
    if "Bucket" in bpy.data.objects: bpy.data.objects.remove(bpy.data.objects["Bucket"], do_unlink=True)
    return make_bucket(**dict(BUCKET_RECIPE, **overrides))
