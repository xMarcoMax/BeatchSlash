"""
Ricetta del gesto del Telo Schioccante: la protagonista gira su se stessa tenendo il telo con due mani, vicine, davanti al petto. Nello
sprite c'e' solo lei con le braccia (il telo, lungo fino al limite dell'area d'azione, e' un effetto disegnato dal gioco: Scripts/towel_whip.gd).
Da eseguire in Blender dopo blender_pipeline.py, concept_model.py, abilita_animazione.py, telo_animazione.py e il modulo generico
point_follow_search.py della skill game-tools.

    res = solve_towel_arms()     # angoli dei due bracci per fotogramma: vanno copiati in telo_animazione.py
    preview_gesture(TOWEL)       # foglio di controllo; build_gesture_steps(TOWEL, DIRY, ...) per gli atlanti
"""
import math
import bpy
from mathutils import Vector

# Giro completo in 8 fotogrammi con partenza e arresto dolci: gradi del Root per fotogramma (stessi valori di SPIN_DEGREES in towel_whip.gd)
TOWEL_YAW = [0, 30, 80, 140, 205, 270, 330, 360]
# Le mani tengono lo stesso capo del telo davanti al petto e salgono mentre il giro accelera: quota per fotogramma, distanza dal centro e avanti
TOWEL_HAND_Z = [1.0, 1.1, 1.25, 1.3, 1.3, 1.3, 1.2, 1.05]
TOWEL_HAND_X = 0.07
TOWEL_HAND_Y = -0.32


def solve_towel_arms(ns=None, iters=4000):
    """Per ciascun braccio, gli angoli (upper_arm XYZ, forearm X) che portano il centro della mano sul punto del fotogramma"""
    ns = ns or globals()
    rig = bpy.data.objects["Rig"]
    base = ns["Gesture"]("tmp", [{} for _ in range(8)])
    out = {}
    for side, sx in (("R", -1.0), ("L", 1.0)):
        cur = {"fi": 0}
        def target(sx=sx, cur=cur): return Vector((sx * TOWEL_HAND_X, TOWEL_HAND_Y, TOWEL_HAND_Z[cur["fi"]]))
        def set_frame(fi, cur=cur): cur["fi"] = fi; ns["pose_gesture"](base, ns["idle"], 0.0, float(fi)); bpy.context.view_layer.update()
        free = [("upper_arm." + side, 0), ("upper_arm." + side, 1), ("upper_arm." + side, 2), ("forearm." + side, 0)]
        out[side] = ns["follow_point_search"](rig, "hand." + side, target, range(8), set_frame, free,
                                              {fi: [-60, 0, 15 * -sx, -60] for fi in range(8)}, smooth=[0, 1, 2, 3], smooth_weight=0.04,
                                              limits={3: (None, 5)}, iters=iters)
    ns["clear_pose"]()
    return out
