"""
Ricetta: collega i due atlanti statici del colpo del Racchettone (player_melee_spritesheet.png, player_diagonals_melee_spritesheet.png)
alle animazioni `melee_<direzione>` di player_frames.tres, usando lo script generico della skill game-tools.

    python Tools/blender/racchettone_frames.py

Ogni atlante ha una riga per direzione (ordine DIRY = su, giu, destra, sinistra; DIAG = su-destra, su-sinistra, giu-destra,
giu-sinistra) e 8 colonne (i fotogrammi del colpo). Le animazioni non ripetono: il Player ne regola la velocita' dal codice.
"""
import os, sys

TOOLS = r"C:\Users\stefa\.agent-knowledge\game-tools\scripts\godot"
sys.path.insert(0, TOOLS)
from spriteframes_add_animation import add_region_animations

ROOT = os.path.normpath(os.path.join(os.path.dirname(__file__), "..", ".."))
TRES = os.path.join(ROOT, "Assets", "Characters", "Player", "player_frames.tres")
RES = "res://Assets/Characters/Player/"
FRAMES, CELL, FPS = 8, 80, 16
SETS = [
    ("player_melee_spritesheet.png", "melee_sheet", ["up", "down", "right", "left"]),
    ("player_diagonals_melee_spritesheet.png", "melee_diag_sheet", ["up_right", "up_left", "down_right", "down_left"]),
]

for png, ext_id, names in SETS:
    anims = {"melee_" + n: [(c, row) for c in range(FRAMES)] for row, n in enumerate(names)}
    add_region_animations(TRES, RES + png, ext_id, anims, CELL, FPS, False)
print("ok", [n for _, _, ns in SETS for n in ns])
