"""GIF di controllo di un gesto: fermo, in camminata e in corsa, otto direzioni a rosa dei venti.
Uso: python gesture_gifs.py <radice progetto> <nome gesto (nome file)> <cartella uscita> <fps gesto> [fotogrammi]"""
import sys
from PIL import Image

root, name, out, fps = sys.argv[1], sys.argv[2], sys.argv[3], float(sys.argv[4])
total = int(sys.argv[5]) if len(sys.argv) > 5 else 8
P = root + "/Assets/Characters/Player/"
C, S = 48, 4
bg = (0xe3, 0xc0, 0x84, 255)
pos = {"up_left": (0, 0), "up": (1, 0), "up_right": (2, 0), "left": (0, 1), "right": (2, 1), "down_left": (0, 2), "down": (1, 2), "down_right": (2, 2)}


def load(f): return Image.open(P + f).convert("RGBA")


still_c, still_d = load(f"player_{name}_spritesheet.png"), load(f"player_diagonals_{name}_spritesheet.png")
mov_c, mov_d = load(f"player_moving_{name}.png"), load(f"player_diagonals_moving_{name}.png")
dirs = {"up": (0, 0), "down": (0, 1), "right": (0, 2), "left": (0, 3), "up_right": (1, 0), "up_left": (1, 1), "down_right": (1, 2), "down_left": (1, 3)}


def cell(img, row, col): return img.crop((col * C, row * C, (col + 1) * C, (row + 1) * C)).resize((C * S, C * S), Image.NEAREST)


def make(kind):
    frames = []
    for step in range(total * 2):
        gi = step % total
        t = step / fps
        gait = int(t * (12 if kind == "run" else 8)) % 8
        im = Image.new("RGBA", (3 * C * S, 3 * C * S), bg)
        for d, (diag, k) in dirs.items():
            if kind == "still":
                img = still_d if diag else still_c; row = k
            else:
                img = mov_d if diag else mov_c; row = (32 if kind == "run" else 0) + k * 8 + gait
            im.alpha_composite(cell(img, row, gi), (pos[d][0] * C * S, pos[d][1] * C * S))
        frames.append(im.convert("P", palette=Image.ADAPTIVE))
    frames[0].save(f"{out}/{name}_{kind}.gif", save_all=True, append_images=frames[1:], duration=int(1000 / fps), loop=0, disposal=2)


for kind in ("still", "walk", "run"):
    make(kind)
print("ok")
