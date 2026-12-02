"""
Ricetta della presa del gesto della Borsa di Conchiglie: trova gli angoli del braccio sinistro (mano sul collo del sacco, fermo davanti alla
pancia) e del braccio destro (fotogrammi 0-1: la mano raggiunge e infila la bocca del sacco; 2-5: punti scelti per la presa di slancio e il lancio
di rovescio). Usa il modulo generico point_follow_search.py della skill game-tools. Da eseguire in Blender dopo blender_pipeline.py,
concept_model.py, racchettone_modello.py, secchiata_modello.py, abilita_animazione.py, borsa_modello.py e borsa_animazione.py, con il sacco
costruito da build_borsa() e le pose a riposo. Ritorna {"hold": angoli sinistra, "right": {fotogramma: risultato}}; i valori vanno copiati in
borsa_animazione.py (ordine: upper_arm XYZ, forearm X).

    exec(open(r"C:\\Users\\stefa\\.agent-knowledge\\game-tools\\scripts\\blender\\point_follow_search.py", encoding="utf-8").read(), globals())
    exec(open(os.path.join(TB, "borsa_presa.py"), encoding="utf-8").read(), globals())
    res = solve_bag_grip()
"""
import math
import bpy
from mathutils import Vector

# punti in coordinate del rig (x = lato sinistro, -y = avanti, z = altezza) per la mano sinistra e per la destra nei fotogrammi 2-5
BAG_HOLD_POINT = (0.02, -0.26, 0.98)
BAG_RIGHT_TARGETS = {2: (0.10, -0.22, 1.08), 3: (-0.374, -0.449, 1.116), 4: (-0.656, -0.216, 1.142), 5: (-0.718, -0.011, 1.193)}   # 3-5: braccio disteso: il centro della mano sta a 0,50 dalla spalla (braccio 0,44 + mezza mano)
# fotogrammi in cui l'avambraccio resta disteso (angolo voluto 0, peso): il braccio che lancia si allunga al massimo
BAG_STRAIGHT_FRAMES = {3: 0.6, 4: 0.6, 5: 0.6}
# fotogrammi 0 e 1: distanza dalla bocca lungo l'asse del sacco (positiva = sopra la bocca, negativa = dentro)
BAG_MOUTH_LIFT = {0: 0.12, 1: -0.01}
BAG_RIGHT_START = {0: [-60, 0, 20, -50], 1: [-60, 0, 20, -50], 2: [-50, 0, 20, -90], 3: [-90, -10, 10, -20], 4: [-90, -10, 10, -10], 5: [-90, -10, 10, -10]}


def solve_bag_grip(ns=None, iters=4000):
    ns = ns or globals()
    rig = bpy.data.objects["Rig"]; bag = bpy.data.objects["ShellBag"]; P = rig.pose.bones; R = ns["BAG_RECIPE"]
    keys = ns["SHELLS"].keys
    skip = {"upper_arm.R", "forearm.R", "upper_arm.L", "forearm.L", "hand.R", "hand.L"}
    torso = ns["Gesture"]("tmp", [{b: v for b, v in k.items() if b not in skip} for k in keys])
    set_torso = lambda fi: ns["pose_gesture"](torso, ns["idle"], 0.0, float(fi))
    hold_point = Vector(BAG_HOLD_POINT)
    left = [(bone, a) for bone, a in (("upper_arm.L", 0), ("upper_arm.L", 1), ("upper_arm.L", 2), ("forearm.L", 0))]
    res_l = ns["follow_point_search"](rig, "hand.L", lambda: hold_point, [0], set_torso, left, {0: [-30, 0, 15, -60]}, limits={3: (None, 5)}, iters=iters)
    hold = res_l[0]["values"]
    ns["clear_pose"](); bpy.context.view_layer.update()
    h, d, w, n = ns["_basis"](rig, R["bone"]); ax = {"d": d, "w": w, "n": n}[R["axis"]] * R["sign"]
    mouth = h + d * R["grip_at"] + ax * (R["neck_h"] / 2 + R["mouth_h"])
    inv = bag.matrix_world.inverted()
    mouth_local = inv @ mouth; ax_local = (inv.to_3x3() @ ax).normalized()
    cur = {"fi": 0}

    def target():
        fi = cur["fi"]
        if fi in BAG_MOUTH_LIFT: return bag.matrix_world @ (mouth_local + ax_local * BAG_MOUTH_LIFT[fi])
        return Vector(BAG_RIGHT_TARGETS[fi])

    def set_frame(fi):
        cur["fi"] = fi; set_torso(fi)
        for bone in ("upper_arm.L", "forearm.L"): P[bone].rotation_mode = "XYZ"
        P["upper_arm.L"].rotation_euler = tuple(math.radians(x) for x in hold[:3]); P["forearm.L"].rotation_euler = (math.radians(hold[3]), 0, 0)
        bpy.context.view_layer.update()

    right = [("upper_arm.R", 0), ("upper_arm.R", 1), ("upper_arm.R", 2), ("forearm.R", 0)]
    res_r = ns["follow_point_search"](rig, "hand.R", target, sorted(BAG_RIGHT_START), set_frame, right, BAG_RIGHT_START, smooth=[0, 1, 2, 3],
                                      smooth_weight=0.04, limits={3: (None, 5)}, iters=iters,
                                      pinned={fi: [(3, 0.0, w)] for fi, w in BAG_STRAIGHT_FRAMES.items()})
    ns["clear_pose"]()
    return {"hold": hold, "right": res_r, "hold_error": res_l[0]["error"]}
