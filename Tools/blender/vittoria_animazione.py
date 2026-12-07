"""Pose di prova per la protagonista nella sequenza di vittoria.

Caricare dopo blender_pipeline.py e abilita_animazione.py in personaggio.blend.
"""

def _cheer_pose(arm, leg):
    return {"upper_arm.R": (0, 0, arm), "forearm.R": (0, 0, 0), "hand.R": (0, 0, 0),
            "upper_arm.L": (-15, 0, -20), "forearm.L": (-30, 0, 0),
            "thigh.L": (leg, 0, 0), "thigh.R": (-leg, 0, 0)}

CHEER = Gesture("victory_cheer", keys=[
    _cheer_pose(10, 0), _cheer_pose(40, -8), _cheer_pose(80, -18),
    _cheer_pose(110, -22), _cheer_pose(130, -18), _cheer_pose(130, -8),
    _cheer_pose(130, 0),
])

def _scold_pose(arm, fore, head):
    return {"spine": (17, 0, 0), "chest": (9, 0, 0), "head": (head, 0, 0),
            "upper_arm.L": (8, 0, -15), "forearm.L": (-25, 0, 80), "hand.L": (0, 0, -55),
            "upper_arm.R": (arm, 0, 10), "forearm.R": (fore, 0, 0), "hand.R": (0, 0, 0)}

SCOLD = Gesture("victory_scold", keys=[
    _scold_pose(-85, -60, -3), _scold_pose(-90, -60, -2),
    _scold_pose(-95, -60, 0), _scold_pose(-90, -60, -2),
    _scold_pose(-85, -60, -3), _scold_pose(-80, -60, -4),
])

def build_victory_gestures():
    """Render delle due viste usate nella scena, senza atlanti di movimento."""
    import shutil
    rig = bpy.data.objects["Rig"]
    rig.animation_data_create()
    rig.animation_data.action = None
    for gesture, yaw, name in ((CHEER, 0, "player_victory_cheer.png"),
                               (SCOLD, 90, "player_victory_scold.png")):
        preview = preview_gesture(gesture, yaws=[yaw], scale=1, name=name)
        shutil.copyfile(preview, os.path.join(PROJ, name))
