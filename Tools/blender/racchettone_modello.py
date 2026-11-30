"""
Racchettone (racchetta da beach tennis tenuta in mano) - da eseguire DENTRO Blender dopo blender_pipeline.py e concept_model.py
(servono hx8, toon_mat, new_obj, parent_to_bone, pb, clear_pose).

make_paddle() e' generico: una lama ellittica a prisma con fori scuri e un manico con impugnatura, in una sola mesh con tre
materiali, parentata a un osso e orientata lungo l'asse dell'osso a riposo. Tutti i valori sono parametri; la ricetta del
Racchettone di Beatch Slash! e' PADDLE_RECIPE in fondo al file.

Assi (a riposo, osso della mano rivolto in basso): d = lungo l'osso dalla testa alla coda (manico e lama proseguono oltre la mano),
w = larghezza della lama (perpendicolare a d, il piu' vicino all'asse Y del mondo), n = normale della lama (spessore).
"""
import bpy, math, bmesh
from mathutils import Vector


def _basis(rig, bone):
    p = rig.pose.bones[bone]
    head = rig.matrix_world @ p.head; tail = rig.matrix_world @ p.tail
    d = (tail - head).normalized()
    ref = Vector((0, 1, 0))
    w = (ref - d * ref.dot(d)).normalized()
    n = d.cross(w).normalized()
    return head, d, w, n


def _prism(bm, c, ax_a, ax_b, ax_n, ra, rb, th, seg, mat):
    """prisma a base ellittica: centro c, semiassi ra (lungo ax_a) e rb (lungo ax_b), spessore th lungo ax_n"""
    top, bot = [], []
    for i in range(seg):
        t = 2 * math.pi * i / seg
        p = c + ax_a * (ra * math.cos(t)) + ax_b * (rb * math.sin(t))
        top.append(bm.verts.new(p + ax_n * (th / 2))); bot.append(bm.verts.new(p - ax_n * (th / 2)))
    faces = [bm.faces.new(top), bm.faces.new(bot[::-1])]
    for i in range(seg):
        j = (i + 1) % seg
        faces.append(bm.faces.new((top[i], bot[i], bot[j], top[j])))
    for f in faces: f.material_index = mat
    return faces


def make_paddle(name="Paddle", rig_name="Rig", bone="hand.R", grip_at=0.05, handle=(-0.03, 0.23), handle_r=0.022,
                grip=(0.02, 0.17), grip_r=0.03, blade_len=0.36, blade_w=0.27, blade_th=0.03,
                holes=((0, .10), (-.07, .05), (.07, .05), (0, 0), (-.07, -.05), (.07, -.05), (0, -.10)), hole_r=0.022,
                blade_hex=("#1f6f8a", "#2fa0b8", "#6fd6e6", "#b8f2f8"), grip_hex=("#241c2a", "#3a3040", "#52475c", "#6e6378"),
                hole_hex="#3a1418", seg=20):
    """crea la racchetta e la parenta all'osso; ritorna l'oggetto. Distanze in unita' del rig, misurate lungo l'osso dalla sua testa:
    grip_at = punto del palmo, handle = (da, a) rispetto al palmo, grip = tratto con l'impugnatura, la lama inizia dove finisce il manico"""
    rig = bpy.data.objects[rig_name]
    head, d, w, n = _basis(rig, bone)
    base = head + d * grip_at
    mats = [toon_mat(name + "_Blade", list(blade_hex)), toon_mat(name + "_Grip", list(grip_hex)), flat_mat(name + "_Hole", hole_hex)]

    def build(bm):
        h0, h1 = handle
        _prism(bm, base + d * ((h0 + h1) / 2), w, n, d, handle_r, handle_r, h1 - h0, 8, 0)            # manico (materiale lama)
        g0, g1 = grip
        _prism(bm, base + d * ((g0 + g1) / 2), w, n, d, grip_r, grip_r, g1 - g0, 8, 1)                # impugnatura
        c = base + d * (h1 + blade_len / 2)
        _prism(bm, c, w, d, n, blade_w / 2, blade_len / 2, blade_th, seg, 0)                         # lama
        for hw, hs in holes:
            for side in (1, -1):
                _prism(bm, c + w * hw + d * hs + n * (side * (blade_th / 2 + 0.002)), w, d, n, hole_r, hole_r, 0.006, 10, 2)
        bmesh.ops.recalc_face_normals(bm, faces=bm.faces)

    o = new_obj(name, build)
    for m in mats: o.data.materials.append(m)
    # le facce erano create con material_index; ricalcolo dei poligoni non lo altera
    parent_to_bone(o, rig, bone)
    o.hide_render = True            # visibile solo nelle pose che la usano: le altre build restano identiche
    return o


def set_blade_points(o, rig_name="Rig", bone="hand.R", grip_at=0.05, handle_end=0.23, blade_len=0.36, root_margin=0.04):
    """memorizza nell'oggetto la radice e la punta della lama e la direzione della sua larghezza (proprieta' `blade_root`, `blade_tip`, `blade_width_axis`, coordinate locali a riposo):
    servono a disegnare la scia dello swing. I valori sono quelli di make_paddle (grip_at, fine del manico, lunghezza della lama);
    le coordinate locali di un oggetto creato in coordinate mondo e parentato senza spostarlo sono quelle del mondo a riposo"""
    rig = bpy.data.objects[rig_name]; clear_pose(); bpy.context.view_layer.update()
    head, d, w, n = _basis(rig, bone)
    base = head + d * grip_at
    o["blade_root"] = tuple(base + d * (handle_end + root_margin)); o["blade_tip"] = tuple(base + d * (handle_end + blade_len))
    o["blade_width_axis"] = tuple(w)        # direzione della larghezza della lama (versore)
    return o["blade_root"], o["blade_tip"]


# Ricetta del Racchettone di Beatch Slash!: lama turchese, manico e impugnatura scuri, sette fori
PADDLE_RECIPE = dict(name="Paddle", bone="hand.R")


def build_racchettone():
    clear_pose(); bpy.context.view_layer.update()
    if "Paddle" in bpy.data.objects: bpy.data.objects.remove(bpy.data.objects["Paddle"], do_unlink=True)
    o = make_paddle(**PADDLE_RECIPE)
    set_blade_points(o)
    return o
