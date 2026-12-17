"""Registra i gesti della scenetta nel SpriteFrames della protagonista (spriteframes_add_animation). Legge i PNG di gesti_scenetta_atlanti.py:
una riga per direzione (ordine GESTI_DIR8), un fotogramma per colonna, celle da 48 px. Animazioni `<gesto>_<direzione>`, non cicliche."""
import os, sys
from PIL import Image

sys.path.insert(0, r"C:\Users\stefa\.agent-knowledge\game-tools\scripts\godot")
from spriteframes_add_animation import add_region_animations

DIR8 = ["up", "down", "right", "left", "up_right", "up_left", "down_right", "down_left"]
root = os.path.normpath(os.path.join(os.path.dirname(__file__), "..", ".."))
folder = os.path.join(root, "Assets", "Characters", "Player")
tres = os.path.join(folder, "player_frames.tres")
# nome animazione, PNG, direzioni nel PNG, FPS
SETS = [("surprise", "player_surprise.png", DIR8, 12), ("shoo", "player_shoo.png", DIR8, 12),
        ("point", "player_point.png", DIR8, 12), ("sand_toss", "player_sand_toss_down.png", ["down"], 10)]
for anim, png, dirs, fps in SETS:
    frames = Image.open(os.path.join(folder, png)).size[0] // 48
    animations = {f"{anim}_{d}": [(i, row) for i in range(frames)] for row, d in enumerate(dirs)}
    add_region_animations(tres, "res://Assets/Characters/Player/" + png, anim + "_sheet", animations, 48, fps, False)
