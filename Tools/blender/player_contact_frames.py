"""Recipe for sampling the Racchettone blade from the same poses as its sprite atlases."""
from functools import partial
from pathlib import Path
import runpy

import bpy
from mathutils import Vector


def bake_contact_frames(pipeline, helper, settings):
    scene = pipeline["scene"]
    root, rig, camera, blade = (bpy.data.objects[name] for name in settings["objects"])
    view = bpy.context.view_layer
    cell = settings["cell"]
    release_action = rig.animation_data and rig.animation_data.action
    bones = [(bone, bone.rotation_mode, bone.matrix_basis.copy()) for bone in rig.pose.bones]
    root_rotation = root.rotation_euler.copy()
    camera_matrix = camera.matrix_world.copy()
    camera_type, camera_scale = camera.data.type, camera.data.ortho_scale
    render_size = scene.render.resolution_x, scene.render.resolution_y
    try:
        if rig.animation_data:
            rig.animation_data.action = None
        root.rotation_euler = (0, 0, 0)
        camera.data.type = "ORTHO"
        camera.data.ortho_scale = pipeline["ORTHO"] * cell / pipeline["SIZE"]
        pipeline["place_cam"](camera, pipeline["ELEV"], pipeline["TARGET_Z"])
        scene.render.resolution_x = scene.render.resolution_y = cell
        view.update()

        base, tip = (Vector(blade[name]) for name in settings["blade_markers"])
        axis = (tip - base).normalized()
        vertices = [vertex.co.copy() for vertex in blade.data.vertices
                    if (vertex.co - base).dot(axis) >= -settings["blade_base_margin"]]
        assert len(vertices) >= 3

        gait_steps = settings["gait_steps"]
        stances = [(pipeline["idle"], 0.0, True)]
        for name in settings["gaits"]:
            stances.extend((pipeline[name], pipeline["math"].tau * i / gait_steps, False) for i in range(gait_steps))
        poses = (partial(pipeline["pose_melee"], gait, phase, frame, static=static)
                 for gait, phase, static in stances for frame in range(settings["attack_frames"]))
        directions = helper["projected_pose_hulls"](scene, camera, root.matrix_world.translation, blade,
                                                    vertices, poses, settings["yaws"], cell, view.update)
        count = helper["write_frame_polygons"](settings["output"], settings["resource_script"], "polygons", directions)
        return {"polygons": count, "vertices": [min(map(len, direction)) for direction in directions]}
    finally:
        if rig.animation_data:
            rig.animation_data.action = release_action
        for bone, mode, transform in bones:
            bone.rotation_mode = mode
            bone.matrix_basis = transform
        root.rotation_euler = root_rotation
        camera.matrix_world = camera_matrix
        camera.data.type, camera.data.ortho_scale = camera_type, camera_scale
        scene.render.resolution_x, scene.render.resolution_y = render_size
        view.update()


def build(pipeline, helpers_directory, output):
    helper = runpy.run_path(str(Path(helpers_directory) / "sprite_pose_sampling.py"))
    settings = {
        "objects": ("Root", "Rig", "CamSprite", "Paddle"),
        "blade_markers": ("blade_root", "blade_tip"),
        "blade_base_margin": 0.045,
        "gaits": ("walk", "run"),
        "gait_steps": 8,
        "attack_frames": pipeline["MELEE_FRAMES"],
        "yaws": pipeline["DIRY"] + pipeline["DIAG"],
        "cell": pipeline["MELEE_CELL"],
        "resource_script": "res://Scripts/melee_contact_frames.gd",
        "output": output,
    }
    return bake_contact_frames(pipeline, helper, settings)
