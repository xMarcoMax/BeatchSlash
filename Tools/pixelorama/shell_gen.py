"""Genera l'atlante delle conchiglie della Borsa di Conchiglie: varianti piccole e fotogrammi della scomparsa sotto la sabbia.

Stesso stile dei props (props_gen.py: pixel d'arte, 4 toni per materiale, luce in alto a sinistra, contorno 1 px #3a1418, nessun
anti-aliasing); usa Cv, PAL e outline di props_gen.py. Le conchiglie sono disegnate da capo, non ricavate dai props esistenti, ma con le
stesse palette. Nessuna ombra nella cella: la disegna il gioco (le conchiglie in volo non ne hanno una al posto giusto).

Atlante: una riga per variante, colonne = fotogramma 0 (conchiglia ferma) e fotogrammi 1..SINK_FRAMES (la sabbia la ricopre dal basso,
alla fine resta solo un cumulo che poi si dissolve nel gioco). Celle CELL_W x CELL_H, punto d'appoggio (FEET_X, FEET_Y).

Uso:  python shell_gen.py <cartella_di_uscita>
Scrive shells.png (art a 1 px, da esportare identico con Pixelorama), shells.json (celle, punto d'appoggio, righe e colonne) e
shells_preview_x6.png (anteprima su sabbia).
Dipendenze: pillow, numpy.
"""
import json
import math
import os
import sys

import numpy as np
from PIL import Image

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import props_gen as pg  # noqa: E402

CELL_W, CELL_H = 14, 12
FEET_X, FEET_Y = 7, 10
SINK_FRAMES = 4
# Di quanti pixel e' sprofondata la conchiglia a ogni fotogramma di scomparsa, e semi-larghezza del cumulo di sabbia sopra di lei
SINK_DEPTHS = (2, 4, 6, 9)
MOUND_RX = (5.0, 5.0, 4.2, 2.6)
# Segni scuri sulle conchiglie (nervature, spirali): piu' scuri dei toni della palette per restare leggibili a 10 px
DARK = (0x7a, 0x52, 0x38)


def cv():
    return pg.Cv(CELL_W, CELL_H, bx=FEET_X, by=FEET_Y)


def spiral(pal_name="shell"):
    c = cv()
    pal = pg.PAL[pal_name]
    cx, cy = c.bx, c.by - 3.5
    c.shade(c.mask_ellipse(cx, cy, 4.8, 3.8), pal)
    for t in np.linspace(0, 4 * math.pi, 60):
        r = 0.5 + t * 0.32
        c.px(cx - 0.5 + math.cos(t) * r, cy + math.sin(t) * r * 0.8, DARK)
    c.px(cx + 2, cy - 2, pal[3])
    return c


def cone():
    c = cv()
    pal = pg.PAL["shell"]
    c.shade(c.mask_poly([(c.bx - 3.5, c.by - 1), (c.bx + 0.5, c.by - 8), (c.bx + 3.5, c.by - 1)]), pal)
    for yy in (-2, -4, -6):
        c.line(c.bx - 2.5 + (yy + 2) * -0.25, c.by + yy, c.bx + 2 - (yy + 2) * 0.2, c.by + yy + 1, DARK)
    c.paint(c.mask_ellipse(c.bx - 1, c.by - 1, 2.4, 1.1), pg.PAL["pink"][2])
    return c


def scallop(pal_name="pink"):
    """Conchiglia a ventaglio: semicerchio con nervature che partono dalla cerniera."""
    c = cv()
    pal = pg.PAL[pal_name]
    hx_, hy_ = c.bx, c.by - 0.5
    fan = c.mask_ellipse(hx_, hy_, 5.4, 5.6) & (c.yy <= hy_)
    c.shade(fan, pal, cx=hx_, cy=hy_ - 2.5, bias=0.1)
    for ang in np.linspace(205, 335, 7):
        a = math.radians(ang)
        c.line(hx_, hy_ - 0.5, hx_ + math.cos(a) * 5.0, hy_ + math.sin(a) * 5.2, pal[0])
    c.paint(c.mask_poly([(hx_ - 2, hy_ + 0.5), (hx_ + 2, hy_ + 0.5), (hx_, hy_ - 1.5)]), pal[1])
    return c


def sanddollar():
    c = cv()
    pal = pg.PAL["shell"]
    cx, cy = c.bx, c.by - 3.5
    c.shade(c.mask_ellipse(cx, cy, 4.8, 3.9), pal, steps=(-0.6, -0.2, 0.55))
    for i in range(5):
        a = math.radians(-90 + 72 * i)
        c.line(cx, cy, cx + math.cos(a) * 2.8, cy + math.sin(a) * 2.2, DARK)
    c.px(cx, cy, DARK)
    return c


def whelk():
    """Conchiglia allungata (buccino) distesa in diagonale, con tre fasce."""
    c = cv()
    pal = pg.PAL["cream"]
    pts = [(c.bx - 5, c.by - 1), (c.bx - 1, c.by - 5.5), (c.bx + 5, c.by - 2.5), (c.bx + 4, c.by - 0.5), (c.bx - 1, c.by - 0.2)]
    c.shade(c.mask_poly(pts), pal)
    for k in (-3, -0.5, 2):
        c.line(c.bx + k, c.by - 1, c.bx + k + 1.5, c.by - 4.2, DARK)
    c.paint(c.mask_ellipse(c.bx - 4, c.by - 1.2, 1.2, 0.9), pg.PAL["pink"][2])
    return c


VARIANTS = [
    ("spiral", lambda: spiral()),
    ("cone", cone),
    ("scallop", lambda: scallop()),
    ("sanddollar", sanddollar),
    ("spiral_pink", lambda: spiral("pink")),
    ("whelk", whelk),
]


def finish(c):
    c.outline()
    return c.a


def sunk(base, depth, rx):
    """La conchiglia sprofondata di `depth` pixel: la sabbia sul piano d'appoggio ne copre la parte bassa e un cumulo con contorno resta sopra."""
    c = pg.Cv(CELL_W, CELL_H, bx=FEET_X, by=FEET_Y)
    a = np.roll(base, depth, axis=0)
    a[:depth] = 0
    a[FEET_Y:] = 0
    c.a = a
    # Il contorno scuro rimasto in basso va via: lo rifa' il cumulo
    c.a[FEET_Y - 1:] = 0
    c.shade(c.mask_ellipse(FEET_X, FEET_Y - 0.5, rx, 1.8) & (c.yy <= FEET_Y), pg.PAL["sand"], bias=0.1)
    c.outline()
    return c.a


def build():
    rows = []
    for name, make in VARIANTS:
        base = finish(make())
        frames = [base] + [sunk(base, d, rx) for d, rx in zip(SINK_DEPTHS, MOUND_RX)]
        rows.append((name, frames))
    atlas = np.zeros((CELL_H * len(rows), CELL_W * (SINK_FRAMES + 1), 4), np.uint8)
    for r, (_, frames) in enumerate(rows):
        for k, f in enumerate(frames):
            atlas[r * CELL_H:(r + 1) * CELL_H, k * CELL_W:(k + 1) * CELL_W] = f
    meta = {
        "cell": [CELL_W, CELL_H], "feet": [FEET_X, FEET_Y], "frames": SINK_FRAMES + 1,
        "variants": [name for name, _ in rows],
    }
    return atlas, meta


def preview(atlas, scale=6):
    h, w = atlas.shape[:2]
    out = np.zeros((h, w, 4), np.uint8)
    out[...] = (*pg.PAL["sand"][2], 255)
    a = atlas[..., 3:4] / 255.0
    out[..., :3] = (atlas[..., :3] * a + out[..., :3] * (1 - a)).astype(np.uint8)
    return Image.fromarray(out).resize((w * scale, h * scale), Image.NEAREST)


if __name__ == "__main__":
    outdir = sys.argv[1] if len(sys.argv) > 1 else "."
    os.makedirs(outdir, exist_ok=True)
    atlas, meta = build()
    Image.fromarray(atlas).save(os.path.join(outdir, "shells.png"))
    preview(atlas).save(os.path.join(outdir, "shells_preview_x6.png"))
    with open(os.path.join(outdir, "shells.json"), "w", encoding="utf-8") as f:
        json.dump(meta, f, indent=1)
    print("ok", atlas.shape, meta["variants"], "alpha", np.unique(atlas[..., 3]))
