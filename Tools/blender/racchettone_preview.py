"""
Anteprime animate (GIF) del colpo del Racchettone come si vede in gioco (la scia fa parte degli sprite), nelle 8 direzioni a rosa
dei venti. Per valutare l'animazione senza avviare il gioco.

    python Tools/blender/racchettone_preview.py <cartella_di_uscita> [--scale 2] [--bg e3c084]

Scrive melee_fermo.gif (livello di velocita' 0: ciclo 1,2 s), melee_veloce.gif (livello 2: 0,5 s) e melee_camminando.gif (colpo durante
la camminata, livello 0). Legge gli atlanti da Assets/Characters/Player/. I parametri del gioco sono costanti qui sotto e vanno
tenuti uguali a Scripts/player.gd (MELEE_CYCLE_TIMES) e a racchettone_animazione.py (MELEE_CELL).
"""
import argparse, os
import numpy as np
from PIL import Image

ROOT = os.path.normpath(os.path.join(os.path.dirname(__file__), "..", ".."))
PLAYER = os.path.join(ROOT, "Assets", "Characters", "Player")
CELL, FRAMES = 80, 8
CYCLES = [1.2, 0.8, 0.5]
CARDINAL = ["up", "down", "right", "left"]                      # righe degli atlanti cardinali (DIRY)
DIAGONAL = ["up_right", "up_left", "down_right", "down_left"]   # righe degli atlanti diagonali (DIAG)
COMPASS = {"up_left": (0, 0), "up": (1, 0), "up_right": (2, 0), "left": (0, 1), "right": (2, 1),
           "down_left": (0, 2), "down": (1, 2), "down_right": (2, 2)}


def load(name):
    return np.array(Image.open(os.path.join(PLAYER, name)).convert("RGBA"))


def over(dst, src, x, y):
    """sovrappone src (RGBA) a dst con alpha 'over'; (x, y) = angolo in alto a sinistra"""
    h, w = src.shape[:2]
    reg = dst[y:y + h, x:x + w].astype(float); s = src.astype(float)
    a = s[..., 3:4] / 255; b = reg[..., 3:4] / 255
    out_a = a + b * (1 - a)
    rgb = np.where(out_a > 0, (s[..., :3] * a + reg[..., :3] * b * (1 - a)) / np.maximum(out_a, 1e-6), 0)
    dst[y:y + h, x:x + w] = np.concatenate([rgb, out_a * 255], axis=-1).astype(np.uint8)


def static_cell(direction, f):
    names, sheet = (CARDINAL, STATIC_C) if direction in CARDINAL else (DIAGONAL, STATIC_D)
    r = names.index(direction)
    return sheet[r * CELL:(r + 1) * CELL, f * CELL:(f + 1) * CELL]


def moving_cell(direction, f, gait):
    names, sheet = (CARDINAL, MOVING_C) if direction in CARDINAL else (DIAGONAL, MOVING_D)
    row = names.index(direction) * 8 + gait            # azione 0 = camminata
    return sheet[row * CELL:(row + 1) * CELL, f * CELL:(f + 1) * CELL]


def make_gif(path, cycle, moving, scale, bg):
    """un GIF a rosa dei venti: il colpo ripetuto, un fotogramma ogni cycle / 8 secondi"""
    frames, durations = [], []
    dt = cycle / FRAMES
    for f in range(FRAMES):
        sheet = np.zeros((3 * CELL, 3 * CELL, 4), np.uint8); sheet[...] = bg
        for d, (cx, cy) in COMPASS.items():
            gait = int(f * dt * 8) % 8
            cell = moving_cell(d, f, gait) if moving else static_cell(d, f)
            over(sheet, cell, cx * CELL, cy * CELL)
        img = Image.fromarray(sheet).resize((3 * CELL * scale, 3 * CELL * scale), Image.NEAREST).convert("RGB")
        frames.append(img); durations.append(max(int(round(dt * 1000 / 10)) * 10, 20))
    durations[-1] += 300       # pausa breve alla fine del ciclo
    frames[0].save(path, save_all=True, append_images=frames[1:], duration=durations, loop=0, optimize=False)


if __name__ == "__main__":
    ap = argparse.ArgumentParser()
    ap.add_argument("out"); ap.add_argument("--scale", type=int, default=2); ap.add_argument("--bg", default="e3c084")
    a = ap.parse_args()
    STATIC_C, STATIC_D = load("player_melee_spritesheet.png"), load("player_diagonals_melee_spritesheet.png")
    MOVING_C, MOVING_D = load("player_moving_melee.png"), load("player_diagonals_moving_melee.png")
    bg = tuple(int(a.bg[i:i + 2], 16) for i in (0, 2, 4)) + (255,)
    os.makedirs(a.out, exist_ok=True)
    make_gif(os.path.join(a.out, "melee_fermo.gif"), CYCLES[0], False, a.scale, bg)
    make_gif(os.path.join(a.out, "melee_veloce.gif"), CYCLES[2], False, a.scale, bg)
    make_gif(os.path.join(a.out, "melee_camminando.gif"), CYCLES[0], True, a.scale, bg)
    print("ok", a.out)
