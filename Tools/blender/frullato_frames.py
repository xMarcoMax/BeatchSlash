"""Ricetta degli atlanti statici del Frullato per spriteframes_add_animation."""
import os, sys

sys.path.insert(0, r"C:\Users\stefa\.agent-knowledge\game-tools\scripts\godot")
from spriteframes_add_animation import add_region_animations

root = os.path.normpath(os.path.join(os.path.dirname(__file__), "..", ".."))
tres = os.path.join(root, "Assets", "Characters", "Player", "player_frames.tres")
res = "res://Assets/Characters/Player/"
sets = [
    ("player_restore_spritesheet.png", "restore_sheet", ["up", "down", "right", "left"]),
    ("player_diagonals_restore_spritesheet.png", "restore_diag_sheet", ["up_right", "up_left", "down_right", "down_left"]),
]
for png, ext_id, directions in sets:
    animations = {"restore_" + name: [(frame, row) for frame in range(8)] for row, name in enumerate(directions)}
    add_region_animations(tres, res + png, ext_id, animations, 48, 14, False)
