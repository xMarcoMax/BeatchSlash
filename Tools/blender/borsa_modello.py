"""
Sacco di conchiglie tenuto in pugno per il collo - da eseguire DENTRO Blender dopo blender_pipeline.py, concept_model.py,
racchettone_modello.py e secchiata_modello.py (servono toon_mat, new_obj, parent_to_bone, _basis, _prism, _frustum).

make_shell_bag() e' generico: corpo a ellissoide, collo, bocca svasata, fascetta e conchiglie che spuntano, in una sola mesh con tre
materiali (stoffa, fascetta, conchiglie), parentata a un osso e orientata sulla base dell'osso a riposo (d = lungo l'osso, w =
perpendicolare, n = normale). L'asse del sacco (verso la bocca) e' uno dei tre assi di quella base (`axis` = 'd', 'w' o 'n', con `sign` +1
o -1); il corpo pende dal lato opposto alla bocca, la mano stringe il collo. Tutti i valori sono parametri; la ricetta del sacco di
Beatch Slash! e' BAG_RECIPE. L'oggetto e' hide_render nel .blend salvato: solo i gesti che lo usano lo mostrano.
"""
import bpy, math, bmesh
from mathutils import Vector


def _ellipsoid(bm, c, u, v, ax, rx, ry, rz, seg, rings, mat):
    """ellissoide con semiassi rx (lungo u), ry (lungo v), rz (lungo ax); i poli stanno lungo ax"""
    top = bm.verts.new(c + ax * rz); bot = bm.verts.new(c - ax * rz)
    rows = []
    for r in range(1, rings):
        phi = math.pi * r / rings
        rows.append([bm.verts.new(c + u * (rx * math.sin(phi) * math.cos(2 * math.pi * i / seg)) + v * (ry * math.sin(phi) * math.sin(2 * math.pi * i / seg))
                                  + ax * (rz * math.cos(phi))) for i in range(seg)])
    faces = []
    for i in range(seg):
        j = (i + 1) % seg
        faces.append(bm.faces.new((top, rows[0][j], rows[0][i])))
        faces.append(bm.faces.new((bot, rows[-1][i], rows[-1][j])))
        for r in range(len(rows) - 1):
            faces.append(bm.faces.new((rows[r][i], rows[r][j], rows[r + 1][j], rows[r + 1][i])))
    for f in faces: f.material_index = mat


def make_shell_bag(name="ShellBag", rig_name="Rig", bone="hand.R", grip_at=0.07, offset=(0.0, 0.0, 0.0), axis="w", sign=-1.0,
                   body_r=0.12, body_squash=0.85, neck_r=0.04, neck_h=0.05, mouth_r=0.075, mouth_h=0.035, band_h=0.022,
                   shells=((0.0, 0.0, 0.05, 0.045, 0.03, 0.22), (0.045, 0.02, 0.07, 0.035, 0.028, -0.4), (-0.04, -0.02, 0.06, 0.03, 0.026, 0.5)),
                   seg=14, body_hex=("#5a3318", "#8c5a2b", "#c28a4a", "#ecc07a"), band_hex=("#8c2328", "#c73633", "#ee4b45", "#ff7970"),
                   shell_hex=("#c8626a", "#f08c86", "#ffc0b0", "#fff0e0")):
    """crea il sacco e lo parenta all'osso; ritorna l'oggetto. grip_at = distanza dalla testa dell'osso lungo d (il collo); offset = spostamento
    (d, w, n) del collo; shells = (u, v, quota sopra la bocca, semiasse lungo ax, semiasse trasversale, rotazione in radianti attorno a v) di ogni
    conchiglia che spunta. Tutte le misure in unita' del rig"""
    rig = bpy.data.objects[rig_name]
    head, d, w, n = _basis(rig, bone)
    ax = {"d": d, "w": w, "n": n}[axis] * sign
    u = {"d": w, "w": d, "n": w}[axis]; v = ax.cross(u).normalized(); u = v.cross(ax).normalized()
    c = head + d * (grip_at + offset[0]) + w * offset[1] + n * offset[2]          # centro del collo
    mats = [toon_mat(name + "_Cloth", list(body_hex)), toon_mat(name + "_Band", list(band_hex)), toon_mat(name + "_Shells", list(shell_hex))]

    def build(bm):
        rz = body_r * body_squash
        _ellipsoid(bm, c - ax * (neck_h / 2 + rz * 0.9), u, v, ax, body_r, body_r, rz, seg, 7, 0)            # corpo
        # collo: dal corpo (largo) al bordo (stretto)
        _frustum(bm, c, ax, u, v, neck_r * 1.8, neck_r, neck_h, seg, 0)
        _frustum(bm, c + ax * (neck_h / 2 + mouth_h / 2), ax, u, v, neck_r, mouth_r, mouth_h, seg, 0)         # bocca svasata
        _frustum(bm, c + ax * (neck_h * 0.1), ax, u, v, neck_r + 0.008, neck_r + 0.008, band_h, seg, 1)         # fascetta
        top = c + ax * (neck_h / 2 + mouth_h)
        for su, sv, lift, ra, rb, rot in shells:                                                              # conchiglie che spuntano
            a = ax * math.cos(rot) + u * math.sin(rot); b = v.cross(a).normalized()
            _prism(bm, top + u * su + v * sv + ax * lift, a, b, v, ra, rb, 0.018, 8, 2)
        bmesh.ops.recalc_face_normals(bm, faces=bm.faces)

    o = new_obj(name, build)
    for m in mats: o.data.materials.append(m)
    parent_to_bone(o, rig, bone)
    o.hide_render = True
    return o


# Ricetta del sacco di Beatch Slash!: stoffa marrone scuro (la sabbia chiara si confonderebbe con la pelle), fascetta rossa come la corda
# dell'icona, conchiglie rosa e crema; ingrandito rispetto al vero per leggersi a 48 px. Tenuto con la sinistra davanti alla pancia, bocca verso l'alto.
BAG_RECIPE = dict(name="ShellBag", bone="hand.L", axis="w", sign=-1.0, grip_at=0.07, body_r=0.17, neck_r=0.05, neck_h=0.06, mouth_r=0.105,
                  mouth_h=0.045, band_h=0.03,
                  shells=((0.0, 0.0, 0.07, 0.085, 0.06, 0.2), (0.07, 0.03, 0.09, 0.07, 0.05, -0.5), (-0.065, -0.03, 0.08, 0.065, 0.05, 0.6)),
                  body_hex=("#3d2210", "#6b4020", "#98622e", "#c58a4a"), shell_hex=("#d4505e", "#f0828a", "#ffb4a8", "#fff0e6"))


def build_borsa(**overrides):
    clear_pose(); bpy.context.view_layer.update()
    if "ShellBag" in bpy.data.objects: bpy.data.objects.remove(bpy.data.objects["ShellBag"], do_unlink=True)
    return make_shell_bag(**dict(BAG_RECIPE, **overrides))
