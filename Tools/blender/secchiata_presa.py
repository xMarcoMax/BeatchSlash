"""
Ricetta della presa a due mani della Secchiata di Sabbia: trova, per ogni fotogramma, gli angoli dei due bracci che tengono la mano
sinistra sul bordo della secchia. Usa il modulo generico point_follow_search.py della skill game-tools. Da eseguire in Blender dopo
blender_pipeline.py, concept_model.py, racchettone_modello.py, secchiata_modello.py, abilita_animazione.py e secchiata_animazione.py
(con la secchia costruita da build_secchia(), pose a riposo). Ritorna il dizionario dei risultati: i valori vanno copiati in
secchiata_animazione.py (ordine: upper_arm.R XYZ, forearm.R X, upper_arm.L XYZ, forearm.L X).

    exec(open(r"C:\\Users\\stefa\\.agent-knowledge\\game-tools\\scripts\\blender\\point_follow_search.py", encoding="utf-8").read(), globals())
    exec(open(os.path.join(TB, "secchiata_presa.py"), encoding="utf-8").read(), globals())
    res = solve_bucket_grip()
"""
import math
import bpy
from mathutils import Vector

# braccio destro voluto per fotogramma (upper_arm.R XYZ, forearm.R X) e angolo del polso destro (hand.R X); peso = quanto resta vicino
GRIP_RIGHT_ARM = {0: (26, -8, -12, -40), 1: (44, 1, -23, -34), 2: (-40, -18, 8, -19), 3: (-75, 0, 5, -10), 4: (-95, 0, 5, -5),
                  5: (-90, 0, 5, -5), 6: (-55, -4, 6, -10), 7: (-27, -2, 8, -52)}
GRIP_WRIST = {0: 0, 1: 0, 2: 0, 3: 25, 4: 55, 5: 55, 6: 20, 7: 0}
GRIP_WEIGHT = {0: 0.05, 1: 0.05, 2: 0.1, 3: 0.6, 4: 0.6, 5: 0.6, 6: 0.3, 7: 0.05}
GRIP_FREE = [("upper_arm.R", 0), ("upper_arm.R", 1), ("upper_arm.R", 2), ("forearm.R", 0),
             ("upper_arm.L", 0), ("upper_arm.L", 1), ("upper_arm.L", 2), ("forearm.L", 0)]


def solve_bucket_grip(ns=None, rim_r=None, iters=4000):
    ns = ns or globals()
    rig = bpy.data.objects["Rig"]; bucket = bpy.data.objects["Bucket"]; R = ns["BUCKET_RECIPE"]
    ns["clear_pose"](); bpy.context.view_layer.update()
    h, d, w, n = ns["_basis"](rig, R["bone"])
    ax = {"d": d, "w": w, "n": n}[R["axis"]] * R["sign"]
    c = h + d * (R["grip_at"] + R["offset"][0]) + w * R["offset"][1] + n * R["offset"][2]
    rim_world = c + ax * (R["height"] / 2) + n * (rim_r or R["rim_r"])        # bordo, sul lato verso il corpo
    rim_local = bucket.matrix_world.inverted() @ rim_world
    keys = ns["SAND_BURST"].keys
    skip = {"upper_arm.R", "forearm.R", "upper_arm.L", "forearm.L", "hand.R"}
    torso = ns["Gesture"]("tmp", [{b: v for b, v in k.items() if b not in skip} for k in keys], back=ns["SAND_BURST"].back)

    def set_frame(fi):
        ns["pose_gesture"](torso, ns["idle"], 0.0, float(fi))
        rig.pose.bones["hand.R"].rotation_mode = "XYZ"
        rig.pose.bones["hand.R"].rotation_euler = (math.radians(GRIP_WRIST[fi]), 0, 0)

    start = {fi: list(GRIP_RIGHT_ARM[fi]) + [-30, 0, 40, 0] for fi in GRIP_RIGHT_ARM}
    pinned = {fi: [(i, GRIP_RIGHT_ARM[fi][i], GRIP_WEIGHT[fi]) for i in range(4)] for fi in GRIP_RIGHT_ARM}
    res = ns["follow_point_search"](rig, "hand.L", lambda: bucket.matrix_world @ rim_local, sorted(GRIP_RIGHT_ARM), set_frame, GRIP_FREE,
                                    start, pinned=pinned, smooth=[4, 5, 6, 7], limits={3: (None, 5), 7: (None, 5)}, iters=iters)
    ns["clear_pose"]()
    return res
