"""
Gesti delle abilita' della protagonista (Player) - da eseguire DENTRO Blender dopo blender_pipeline.py e concept_model.py
(servono pb, clear_pose, idle, walk, run, render_sprites, save_rgba, UPPER, SIZE, ORTHO, DIRY, PROJ, R).

Un gesto e' una ricetta (`Gesture`): numero di fotogrammi, per ogni fotogramma gli angoli (gradi, rotation_euler XYZ) delle ossa
che il gesto comanda, la quota `w` di ritorno alla posa base (gli ultimi fotogrammi rientrano come nel lancio) e gli oggetti di scena
da mostrare (props). Le ossa non elencate seguono la posa base (camminata, corsa o idle): in movimento le gambe e il braccio non
coinvolti continuano il passo. Nessun valore di un'abilita' sta in questo file: le ricette stanno in un file per abilita'
(es. fischietto_animazione.py).

Come il lancio e il colpo, ogni gesto esiste in due versioni (ferma con le gambe in idle, in movimento con le gambe della camminata
e della corsa) e in 8 direzioni (DIRY = cardinali, DIAG = diagonali, due file ciascuna).
Atlante fermo: una riga per direzione, una colonna per fotogramma. Atlante in movimento: riga = azione*32 + direzione*8 + fase del
passo (azione 0 = camminata, 1 = corsa), colonna = fotogramma del gesto.

Uso:
    exec(open(os.path.join(TB, "abilita_animazione.py"), encoding="utf-8").read(), globals())
    exec(open(os.path.join(TB, "fischietto_animazione.py"), encoding="utf-8").read(), globals())   # definisce WHISTLE
    preview_gesture(WHISTLE)                                   # foglio di controllo
    gen = build_gesture_steps(WHISTLE, DIRY, "player_whistle_spritesheet.png", "player_moving_whistle.png")   # una posa per next()
"""
import bpy, math, os
import numpy as np


class Gesture:
    """name: nome dell'abilita'. keys: lista (un elemento per fotogramma) di dict {osso: (x, y, z) in gradi}. back: per fotogramma, quota di
    ritorno alla posa base (0 = tutto il gesto, 1 = tutta la base). props: nomi degli oggetti da mostrare nel render. cell: lato della cella
    in pixel (se diverso da SIZE della pipeline; la scala dei pixel resta la stessa). static_hips: torsione del bacino per la versione ferma.
    spin: per fotogramma, rotazione in piu' (gradi, attorno alla verticale) data al Root oltre alla direzione della riga: un gesto in cui la
    protagonista gira su se stessa (0 = direzione di partenza, 360 = giro completo). prepare: funzione prepare(i) chiamata dopo la posa del
    fotogramma i e prima del render, per muovere oggetti di scena che non seguono un osso (es. un telo simulato)."""
    def __init__(self, name, keys, back=None, props=(), cell=None, spin=None, prepare=None):
        self.name, self.keys, self.props, self.cell = name, keys, tuple(props), cell
        self.spin, self.prepare = spin, prepare
        self.back = back or [0.0] * len(keys)
        self.frames = len(keys)


def _lerp_keys(g, fi):
    fi = min(max(fi, 0.0), g.frames - 1.0); a = int(fi); b = min(a + 1, g.frames - 1); f = fi - a
    out = {}
    for bone in set(g.keys[a]) | set(g.keys[b]):
        va = g.keys[a].get(bone, g.keys[b].get(bone)); vb = g.keys[b].get(bone, va)
        out[bone] = tuple(x + (y - x) * f for x, y in zip(va, vb))
    return out, g.back[a] + (g.back[b] - g.back[a]) * f


def pose_gesture(g, base_fn, t, fi):
    """gambe e ossa non comandate dalla fase t della base; ossa comandate dal fotogramma fi (anche frazionario); gli ultimi fotogrammi
    rientrano nella posa base"""
    P = pb(); clear_pose(); base_fn(t)
    snap = {b: tuple(P[b].rotation_euler) for b in UPPER}
    keys, w = _lerp_keys(g, fi)
    for bone, (x, y, z) in keys.items():
        P[bone].rotation_euler = (R(x), R(y), R(z))
    if w > 0:
        for b in UPPER:
            r1 = tuple(P[b].rotation_euler)
            P[b].rotation_euler = tuple(a * (1 - w) + c * w for a, c in zip(r1, snap[b]))


def render_gesture(g, base_fn, t, i, yaws=DIRY):
    """un fotogramma del gesto nelle direzioni richieste, con gli oggetti di scena visibili (e la palla nascosta)"""
    props = [bpy.data.objects[n] for n in g.props]
    ball = bpy.data.objects.get("SandBall")
    if ball: ball.hide_render = True
    for o in props: o.hide_render = False
    try:
        pose_gesture(g, base_fn, t, float(i))
        if g.prepare: g.prepare(i)
        return render_sprites([y + g.spin[i] for y in yaws] if g.spin else yaws)
    finally:
        for o in props: o.hide_render = True


class _Cell:
    """cella del gesto: SIZE e ORTHO globali della pipeline cambiano per la durata (stessa scala dei pixel)"""
    def __init__(self, size): self.size = size
    def __enter__(self):
        global SIZE, ORTHO
        self.old = (SIZE, ORTHO)
        if self.size and self.size != SIZE: SIZE = self.size; ORTHO = self.old[1] * self.size / self.old[0]
    def __exit__(self, *exc):
        global SIZE, ORTHO
        SIZE, ORTHO = self.old


def _border_pixels(img):
    a = img[..., 3] > 0.5
    return int(a[0].sum() + a[-1].sum() + a[:, 0].sum() + a[:, -1].sum())


def preview_gesture(g, base_fn=None, t=0.0, yaws=DIRY, scale=2, name=None):
    """foglio di controllo: una riga per direzione, un fotogramma per colonna, ingrandito. Ritorna il percorso del PNG"""
    base_fn = base_fn or idle
    with _Cell(g.cell):
        cells = [[None] * g.frames for _ in yaws]
        for i in range(g.frames):
            out = render_gesture(g, base_fn, t, i, yaws)
            for d in range(len(yaws)): cells[d][i] = out[d]
        sheet = np.concatenate([np.concatenate(row, axis=1) for row in cells], axis=0)
    big = np.kron(sheet, np.ones((scale, scale, 1)))
    path = os.path.join(os.environ.get("TEMP", r"C:\Temp"), name or (g.name + "_preview.png"))
    save_rgba(big, path); clear_pose()
    return path


def build_gesture_steps(g, yaws=DIRY, sheet_name=None, mt_name=None):
    """Una posa per next(). Scrive l'atlante fermo e quello in movimento in PROJ. Ritorna (forma fermo, forma in movimento, pixel opachi
    sul bordo delle celle: deve essere 0). Solo StopIteration conferma che i PNG sono stati scritti."""
    sheet_name = sheet_name or f"player_{g.name}_spritesheet.png"; mt_name = mt_name or f"player_moving_{g.name}.png"
    rig = bpy.data.objects["Rig"]; rig.animation_data_create(); rig.animation_data.action = None
    n = len(yaws); border = 0
    with _Cell(g.cell):
        c = SIZE
        sheet = np.zeros((n * c, g.frames * c, 4))
        for i in range(g.frames):
            out = render_gesture(g, idle, 0.0, i, yaws)
            for d in range(n):
                sheet[d * c:(d + 1) * c, i * c:(i + 1) * c] = out[d]; border += _border_pixels(out[d])
            yield 'still', i
        mt = np.zeros((64 * c, g.frames * c, 4))
        for ai, fn in enumerate((walk, run)):
            for gait in range(8):
                for i in range(g.frames):
                    out = render_gesture(g, fn, gait / 8 * 2 * math.pi, i, yaws)
                    for d in range(n):
                        r = ai * 32 + d * 8 + gait; mt[r * c:(r + 1) * c, i * c:(i + 1) * c] = out[d]; border += _border_pixels(out[d])
                    yield 'moving', ai, gait, i
        clear_pose()
        save_rgba(sheet, os.path.join(PROJ, sheet_name)); save_rgba(mt, os.path.join(PROJ, mt_name))
    return sheet.shape, mt.shape, border
