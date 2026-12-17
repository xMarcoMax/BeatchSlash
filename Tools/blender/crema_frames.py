"""Registra la crema solare nel SpriteFrames della protagonista (spriteframes_add_animation). Atlante: una riga (sinistra), un fotogramma per colonna."""
import os, sys

sys.path.insert(0, r"C:\Users\stefa\.agent-knowledge\game-tools\scripts\godot")
from spriteframes_add_animation import add_region_animations

root = os.path.normpath(os.path.join(os.path.dirname(__file__), "..", ".."))
tres = os.path.join(root, "Assets", "Characters", "Player", "player_frames.tres")
png = os.path.join(root, "Assets", "Characters", "Player", "player_sunscreen_left.png")
from PIL import Image
frames = Image.open(png).size[0] // 48
add_region_animations(tres, "res://Assets/Characters/Player/player_sunscreen_left.png", "sunscreen_left_sheet",
                      {"sunscreen_left": [(i, 0) for i in range(frames)]}, 48, 10, True)
