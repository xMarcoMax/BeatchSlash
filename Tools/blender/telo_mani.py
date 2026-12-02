"""
Ricetta: posizione delle mani della protagonista in ogni fotogramma del gesto del Telo Schioccante, per ogni direzione disegnata.
Il blocco `const HANDS` che stampa va incollato in Scripts/towel_whip.gd: il telo parte da quel punto fotogramma per fotogramma.

Da eseguire in Blender con personaggio.blend aperto, dopo blender_pipeline.py, concept_model.py, racchettone_modello.py,
abilita_animazione.py, telo_animazione.py e i moduli generici della skill game-tools bone_screen_offsets.py e point_follow_search.py:

    print(towel_hand_table())
"""
import bpy

# direzione disegnata -> rotazione del Root (stesse della pipeline: DIRY e DIAG)
DIRECTIONS = {"up": 180, "up_right": 135, "right": 90, "down_right": 45, "down": 0, "down_left": -45, "left": -90, "up_left": -135}
ORIGIN_PX = (SIZE / 2.0, SIZE / 2.0 + 3.0)   # l'origine del giocatore e' 3 px sotto il centro della cella (offset dello sprite (0, -3))


def towel_hand_table():
    cam = bpy.data.objects["CamSprite"]; root = bpy.data.objects["Root"]; rig = bpy.data.objects["Rig"]
    rig.animation_data_create(); rig.animation_data.action = None
    cam.data.type = 'ORTHO'; cam.data.ortho_scale = ORTHO
    place_cam(cam, ELEV, TARGET_Z)

    def pose(frame, yaw):
        pose_gesture(TOWEL, idle, 0.0, float(frame))
        root.rotation_euler = (0, 0, R(yaw + TOWEL.spin[frame])); root.scale = (ROOT_SCALE,) * 3
        bpy.context.view_layer.update()

    table = bone_screen_offsets(bpy.context.scene, cam, SIZE, ORIGIN_PX, DIRECTIONS, range(TOWEL.frames), pose,
                                lambda: (_centre(rig, "hand.R") + _centre(rig, "hand.L")) / 2)
    clear_pose(); root.rotation_euler = (0, 0, 0)
    return gdscript_vector2_table("HANDS", table, order=list(DIRECTIONS))
