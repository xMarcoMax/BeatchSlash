"""Gesto del ragazzo rivolto a sinistra nella scenetta di vittoria.

Caricare dopo le pipeline del ragazzo, pose_keys.py e ragazzo_riposo.py.
"""

VICTORY_SCRATCH_KEYS = [
    (0, {"upper_arm.L": (8, 0, -15), "forearm.L": (-25, 0, 80), "hand.L": (0, 0, -55)}),
    (5, {"upper_arm.L": (20, 0, -85), "forearm.L": (-30, 0, 0), "hand.L": (0, 0, -20)}),
    (9, {"upper_arm.L": (30, 0, -140), "forearm.L": (-30, 0, -50), "hand.L": (0, 0, 0)}),
    (20, {"upper_arm.L": (30, 0, -140), "forearm.L": (-30, 0, -50), "hand.L": (0, 0, 0)}),
    (27, {"upper_arm.L": (8, 0, -15), "forearm.L": (-25, 0, 80), "hand.L": (0, 0, -55)}),
]

def build_victory_scratch():
    """Atlante laterale 64 px; stesso modello, scala e ombra del ragazzo."""
    global EYES_CLOSED
    rig = bpy.data.objects["Rig"]
    rig.animation_data_create()
    rig.animation_data.action = None
    bpy.data.objects["SandBall"].hide_render = True
    cells = []
    for frame in range(28):
        rest_pose("rest_scratch", 0)
        EYES_CLOSED = False
        keys = sample(VICTORY_SCRATCH_KEYS, frame)
        if 9 <= frame <= 20:
            x, y, z = keys["forearm.L"]
            keys["forearm.L"] = (x, y, z + 8 * math.sin((frame - 9) * math.pi / 3))
        apply_pose(pb(), keys, R)
        cells.append(render_sprites(yaws=[-90])[0])
    clear_pose()
    save_rgba(np.concatenate(cells, axis=1), os.path.join(PROJ, "boyfriend_victory_scratch.png"))
