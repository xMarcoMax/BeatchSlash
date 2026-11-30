"""Recipe for the Player's directional backward walk, rendered with the existing sprite pipeline."""
import math
from pathlib import Path
import runpy

import bpy
import numpy as np


def backward_pose(pipeline, settings, phase):
    pipeline["clear_pose"]()
    pipeline[settings["base_cycle"]](-phase)
    bones = pipeline["pb"]()
    for name, angle in settings["pitch"].items():
        bones[name].rotation_euler.x = math.radians(angle)
    for names, factor in settings["stride"]:
        for name in names:
            bones[name].rotation_euler.x *= factor
    hips = bones[settings["hips"]]
    bpy.context.view_layer.update()
    # Keep the lowest foot on the same floor as the standing pose after shortening the stride.
    hips.location.y += settings["floor"] - pipeline["foot_height"]()


def build(pipeline, blender_helpers, godot_helpers, output_directory):
    renderer = runpy.run_path(str(Path(blender_helpers) / "sprite_pose_sampling.py"))
    spriteframes = runpy.run_path(str(Path(godot_helpers) / "spriteframes_add_animation.py"))
    settings = {
        "base_cycle": "walk",
        "pitch": {"spine": 1, "head": -1},
        "stride": [(("thigh.L", "thigh.R"), 0.82), (("shin.L", "shin.R"), 0.72),
                   (("foot.L", "foot.R"), 0.65), (("upper_arm.L", "upper_arm.R"), 0.55)],
        "hips": "hips",
    }
    frames = 8
    directions = ["up", "down", "right", "left", "up_right", "up_left", "down_right", "down_left"]
    yaws = pipeline["DIRY"] + pipeline["DIAG"]
    rig = bpy.data.objects["Rig"]
    if rig.animation_data:
        rig.animation_data.action = None
    for prop in ("Paddle", "SandBall"):
        bpy.data.objects[prop].hide_render = True
    pipeline["clear_pose"]()
    bpy.context.view_layer.update()
    settings["floor"] = pipeline["foot_height"]()

    def pose(phase):
        backward_pose(pipeline, settings, phase)

    cell = 56
    original_cell, original_ortho = pipeline["SIZE"], pipeline["ORTHO"]
    pipeline["SIZE"] = cell
    pipeline["ORTHO"] = original_ortho * cell / original_cell
    try:
        atlas = yield from renderer["render_cycle_sheet"](pose, pipeline["render_sprites"], yaws, frames)
    finally:
        pipeline["SIZE"], pipeline["ORTHO"] = original_cell, original_ortho
    cells = atlas.reshape(len(yaws), cell, frames, cell, 4).transpose(0, 2, 1, 3, 4)
    opaque = cells[..., 3] > 0.5
    assert opaque.any(axis=(2, 3)).all(), "An animation cell is empty"
    assert not (opaque[:, :, [0, -1], :].any() or opaque[:, :, :, [0, -1]].any()), "Sprite touches the cell edge"
    assert all(any(not np.array_equal(row[0], frame) for frame in row[1:]) for row in cells)

    output_directory = Path(output_directory)
    png = "player_backwalk.png"
    pipeline["save_rgba"](atlas, str(output_directory / png))
    animations = {"backwalk_" + name: [(frame, row) for frame in range(frames)]
                  for row, name in enumerate(directions)}
    spriteframes["add_region_animations"](str(output_directory / "player_frames.tres"),
                                         "res://Assets/Characters/Player/" + png,
                                         "backwalk_sheet", animations, cell, 8, True)
    return {"sheet": atlas.shape, "cycles": len(animations), "frames_per_cycle": frames}
