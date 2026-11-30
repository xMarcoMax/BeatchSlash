"""
Colpo del Racchettone in semicerchio (Player) - da eseguire DENTRO Blender dopo blender_pipeline.py, concept_model.py e
racchettone_modello.py (servono pb, clear_pose, idle, walk, run, render_sprites, save_rgba, UPPER, SIZE, ORTHO, DIRY, DIAG, PROJ,
scene, world_to_camera_view).

Il braccio destro, teso in orizzontale all'altezza della spalla, spazza un semicerchio davanti alla ragazza da destra (lei)
a sinistra mentre il busto si torce; il Racchettone e' tenuto in pugno. Il colpo e' una sequenza di 8 fotogrammi come il lancio.
Come il lancio, esiste in due versioni: ferma (gambe in idle) e in movimento (gambe della camminata/corsa), e in 8 direzioni.

Celle da MELEE_CELL (80) pixel invece di 48: con il braccio teso di lato la racchetta esce dalla cella del Player. La scala dei
pixel e' la stessa (ORTHO cresce in proporzione).

Scia ("swish"): fa parte dello sprite. Per ogni fotogramma si campiona il percorso della lama (punta e radice) nei fotogrammi
precedenti, proiettato sulla camera, e si riempie la fascia tra i due percorsi con tre toni (bianco, azzurro chiaro, turchese
come la racchetta) che si assottiglia e scurisce con l'eta'. Parte dalla racchetta al fotogramma 2 e si dissolve negli ultimi
(TRAIL_LEN e TRAIL_SHIFT). Le parti della scia piu' vicine alla camera del corpo stanno davanti, le altre dietro.

Assi del braccio (dal rig): upper_arm.R rotation_euler = (X, Y, Z) con ordine XYZ: X alza il braccio in avanti (-90 = orizzontale),
poi Y lo fa ruotare attorno alla verticale (positivo = verso il lato destro di lei, negativo = verso il sinistro); la torsione del
busto (chest Y) positiva porta il braccio verso sinistra. Angolo effettivo di spazzata E (gradi, 0 = davanti, negativo = a destra
di lei, positivo = a sinistra) = tw - armY.

Le stesse pose alimentano player_contact_frames.py, che campiona la sagoma della lama per tutti i fotogrammi.
"""
import bpy, math, os
import numpy as np
from mathutils import Vector, Matrix

MELEE_FRAMES = 8
MELEE_CELL = 80
# per fotogramma: (E spazzata, tw torsione busto, rx alzata del braccio, fa piega del gomito, ul braccio sinistro, sp inclinazione busto,
#                  w quota di ritorno alla posa base: gli ultimi fotogrammi rientrano come nel lancio)
MELEE_KEYS = [
    (-100, -30, 75, 10, -20, 2, 0.0),
    (-105, -34, 78, 8, -25, 0, 0.0),
    (-85, -28, 82, 6, -15, -2, 0.0),
    (-42, -14, 84, 6, 5, -4, 0.0),
    (0, 0, 84, 8, 20, -4, 0.0),
    (42, 14, 84, 8, 25, -2, 0.0),
    (85, 28, 80, 10, 22, 0, 0.3),
    (70, 20, 70, 12, 10, 2, 0.8),
]
# Scia: lunghezza (in fotogrammi, all'indietro dalla racchetta) e spostamento di tono per fotogramma; passo di campionamento
TRAIL_LEN = [0, 0, 1.2, 2.0, 2.0, 2.0, 1.6, 0.9]
TRAIL_SHIFT = [0, 0, 0, 0, 0, 0, 0.45, 0.9]
TRAIL_STEP = 0.2
TRAIL_HEX = ("#fffdf5", "#bdf0f8", "#6fd6e6")
TRAIL_TONE_AT = (0.5, 1.2)          # eta' (in fotogrammi) oltre la quale la scia passa al tono successivo
TRAIL_BLADE_WIDTH = 0.27             # larghezza della lama (unita' del rig): la scia e' il volume spazzato dalla lama
TRAIL_FRONT_MARGIN = 0.08            # un campione sta davanti al corpo se e' piu' vicino alla camera del centro del corpo di almeno questo
BODY_CENTER = (0.0, 0.0, 0.9)
# Toni della racchetta (quelli di make_paddle): la scia davanti al corpo non si disegna sopra la racchetta
RACKET_HEX = ("#1f6f8a", "#2fa0b8", "#6fd6e6", "#b8f2f8", "#241c2a", "#3a3040", "#52475c", "#6e6378")
RACKET_TOLERANCE = 0.03


def keys_at(fi):
    """valori della tabella MELEE_KEYS al fotogramma (anche frazionario, interpolato linearmente)"""
    fi = min(max(fi, 0.0), MELEE_FRAMES - 1.0); a = int(fi); b = min(a + 1, MELEE_FRAMES - 1); f = fi - a
    return tuple(x + (y - x) * f for x, y in zip(MELEE_KEYS[a], MELEE_KEYS[b]))


def melee_upper(keys):
    E, tw, rx, fa, ul, sp, w = keys
    P = pb()
    P["upper_arm.R"].rotation_euler = (R(-rx), R(tw - E), 0)
    P["forearm.R"].rotation_euler = (R(-fa), 0, 0)
    P["upper_arm.L"].rotation_euler = (R(ul), 0, R(-8)); P["forearm.L"].rotation_euler = (R(-30), 0, 0)
    P["chest"].rotation_euler = (P["chest"].rotation_euler.x, R(tw), 0)
    P["spine"].rotation_euler = (R(sp), P["spine"].rotation_euler.y, 0)
    P["head"].rotation_euler = (P["head"].rotation_euler.x, R(-tw * 0.5), 0)


def pose_melee(base_fn, t, fi, static=False):
    """gambe/base dalla fase t, busto e braccio dal fotogramma fi del colpo (anche frazionario); gli ultimi rientrano nella posa base"""
    P = pb(); clear_pose(); base_fn(t)
    snap = {b: tuple(P[b].rotation_euler) for b in UPPER}
    keys = keys_at(fi)
    melee_upper(keys)
    tw, w = keys[1], keys[6]
    if static: P["hips"].rotation_euler = (0, R(tw * 0.25), 0)
    if w > 0:
        for b in UPPER:
            r1 = tuple(P[b].rotation_euler)
            P[b].rotation_euler = tuple(a * (1 - w) + c * w for a, c in zip(r1, snap[b]))
    if static: P["hair"].rotation_euler = (R(8), R(-tw * 0.3), 0)


# ---------- scia ----------
def _over(dst, src):
    """sovrappone src a dst (float RGBA 0..1, alpha 'over')"""
    a = src[..., 3:4]; b = dst[..., 3:4]; out_a = a + b * (1 - a)
    rgb = np.where(out_a > 0, (src[..., :3] * a + dst[..., :3] * b * (1 - a)) / np.maximum(out_a, 1e-6), 0)
    return np.concatenate([rgb, out_a], axis=-1)


def _fill_triangle(img, a, b, c, color):
    """riempie (senza anti-aliasing) i pixel il cui centro sta nel triangolo a, b, c (coordinate in pixel, y verso il basso)"""
    h, w = img.shape[:2]
    x0, x1 = max(int(math.floor(min(a[0], b[0], c[0]))), 0), min(int(math.ceil(max(a[0], b[0], c[0]))), w - 1)
    y0, y1 = max(int(math.floor(min(a[1], b[1], c[1]))), 0), min(int(math.ceil(max(a[1], b[1], c[1]))), h - 1)
    if x1 < x0 or y1 < y0: return
    yy, xx = np.mgrid[y0:y1 + 1, x0:x1 + 1]; px, py = xx + 0.5, yy + 0.5
    def edge(p, q): return (q[0] - p[0]) * (py - p[1]) - (q[1] - p[1]) * (px - p[0])
    e1, e2, e3 = edge(a, b), edge(b, c), edge(c, a)
    inside = ((e1 >= 0) & (e2 >= 0) & (e3 >= 0)) | ((e1 <= 0) & (e2 <= 0) & (e3 <= 0))
    img[y0:y1 + 1, x0:x1 + 1][inside] = color


def _fill_hull(img, pts, color):
    """riempie l'inviluppo convesso dei punti (catena monotona di Andrew)"""
    P = sorted(set((round(x, 3), round(y, 3)) for x, y in pts))
    if len(P) < 3: return
    def cross(o, a, b): return (a[0] - o[0]) * (b[1] - o[1]) - (a[1] - o[1]) * (b[0] - o[0])
    lower, upper = [], []
    for p in P:
        while len(lower) >= 2 and cross(lower[-2], lower[-1], p) <= 0: lower.pop()
        lower.append(p)
    for p in reversed(P):
        while len(upper) >= 2 and cross(upper[-2], upper[-1], p) <= 0: upper.pop()
        upper.append(p)
    hull = lower[:-1] + upper[:-1]
    for j in range(1, len(hull) - 1): _fill_triangle(img, hull[0], hull[j], hull[j + 1], color)


def _racket_mask(img):
    """pixel opachi dello sprite con i toni della racchetta (blu e scuri del manico)"""
    m = np.zeros(img.shape[:2], bool)
    for h in RACKET_HEX:
        m |= (np.abs(img[..., :3] - hx8(h)) <= RACKET_TOLERANCE).all(axis=-1)
    return m & (img[..., 3] > 0.5)


def _blade_points():
    """radice, punta e asse della larghezza della lama in coordinate locali dell'oggetto Paddle (proprieta' di set_blade_points)"""
    o = bpy.data.objects["Paddle"]
    return Vector(o["blade_root"]), Vector(o["blade_tip"]), Vector(o["blade_width_axis"])


def trail_samples(i, base_fn, t, static):
    """posizioni (punta, radice, mezza larghezza) della lama in coordinate del mondo con la ragazza a yaw 0, ai campioni all'indietro
    dal fotogramma i fino a TRAIL_LEN[i]; da campionare una volta per fotogramma (le altre direzioni sono rotazioni attorno alla verticale)"""
    length = TRAIL_LEN[i]
    if length <= 0: return None
    paddle = bpy.data.objects["Paddle"]; bpy.data.objects["Root"].rotation_euler = (0, 0, 0)
    root_l, tip_l, wax_l = _blade_points()
    samples = []
    for k in range(max(1, int(round(length / TRAIL_STEP))) + 1):
        pose_melee(base_fn, t, i - k * TRAIL_STEP, static); bpy.context.view_layer.update()
        mw = paddle.matrix_world
        samples.append((mw @ tip_l, mw @ root_l, (mw.to_3x3() @ wax_l).normalized() * (TRAIL_BLADE_WIDTH / 2)))
    return samples


def trail_layers(i, yaw, samples):
    """(dietro, davanti): due immagini float RGBA della scia del fotogramma i, viste dalla camera con la ragazza ruotata di yaw"""
    length, shift = TRAIL_LEN[i], TRAIL_SHIFT[i]
    cam = bpy.data.objects["CamSprite"]
    rot = Matrix.Rotation(R(yaw), 3, 'Z')
    steps = len(samples) - 1
    forward = cam.matrix_world.to_quaternion() @ Vector((0, 0, -1)); cam_loc = cam.matrix_world.translation
    ref = (Vector(BODY_CENTER) - cam_loc).dot(forward)
    def pix(p):
        c = world_to_camera_view(scene, cam, p); return (c.x * SIZE, (1 - c.y) * SIZE)
    layers = [np.zeros((SIZE, SIZE, 4)), np.zeros((SIZE, SIZE, 4))]   # dietro, davanti
    colors = [np.append(hx8(h), 1.0) for h in TRAIL_HEX]
    def outline(k):
        """i quattro angoli della lama al campione k, rimpiccioliti con l'eta' (la scia si assottiglia verso la coda)"""
        tip, rt, half = (rot @ v for v in samples[k])
        w = max(0.0, 1.0 - k * TRAIL_STEP / length)
        rt = tip + (rt - tip) * (0.25 + 0.75 * w); half = half * w
        return [tip + half, tip - half, rt - half, rt + half]
    for k in range(steps - 1, -1, -1):                 # dal piu' vecchio al piu' recente
        pts3 = outline(k) + outline(k + 1)
        age = (k + 0.5) * TRAIL_STEP + shift
        tone = 0 if age < TRAIL_TONE_AT[0] else (1 if age < TRAIL_TONE_AT[1] else 2)
        depth = sum((p - cam_loc).dot(forward) for p in pts3) / len(pts3)
        front = depth < ref - TRAIL_FRONT_MARGIN
        _fill_hull(layers[1 if front else 0], [pix(p) for p in pts3], colors[tone])
    return layers


def render_melee(base_fn, t, i, static=False, yaws=DIRY):
    """un fotogramma del colpo nelle direzioni richieste (Racchettone visibile, palla nascosta, scia attaccata alla lama)"""
    paddle = bpy.data.objects["Paddle"]; ball = bpy.data.objects["SandBall"]
    ball.hide_render = True; paddle.hide_render = False
    try:
        pose_melee(base_fn, t, float(i), static)
        out = render_sprites(yaws)
        if TRAIL_LEN[i] > 0:
            samples = trail_samples(i, base_fn, t, static)
            for d, yaw in enumerate(yaws):
                layers = trail_layers(i, yaw, samples)
                layers[1][_racket_mask(out[d])] = 0          # la scia davanti non copre la racchetta
                out[d] = _over(_over(layers[0], out[d]), layers[1])
            bpy.data.objects["Root"].rotation_euler = (0, 0, 0); bpy.context.view_layer.update()
        return out
    finally:
        paddle.hide_render = True


class _MeleeCell:
    """cella del colpo (MELEE_CELL px) con la stessa scala dei pixel: SIZE e ORTHO globali della pipeline cambiano per la durata"""
    def __enter__(self):
        global SIZE, ORTHO
        self.old = (SIZE, ORTHO); SIZE = MELEE_CELL; ORTHO = self.old[1] * MELEE_CELL / self.old[0]
    def __exit__(self, *exc):
        global SIZE, ORTHO
        SIZE, ORTHO = self.old


def preview_melee(base_fn=None, t=0.0, static=True, yaws=DIRY, scale=2, name="melee_preview.png"):
    """foglio di controllo: una riga per direzione, un fotogramma per colonna, ingrandito"""
    base_fn = base_fn or idle
    with _MeleeCell():
        cells = [[None] * MELEE_FRAMES for _ in yaws]
        for i in range(MELEE_FRAMES):
            out = render_melee(base_fn, t, i, static, yaws)
            for d in range(len(yaws)): cells[d][i] = out[d]
        sheet = np.concatenate([np.concatenate(row, axis=1) for row in cells], axis=0)
    big = np.kron(sheet, np.ones((scale, scale, 1)))
    path = os.path.join(os.environ.get("TEMP", r"C:\Temp"), name)
    save_rgba(big, path); clear_pose()
    return path


def build_melee_steps(yaws=DIRY, sheet_name="player_melee_spritesheet.png", mt_name="player_moving_melee.png"):
    """Una posa per next() (come build_steps): atlante fermo (una riga per direzione, 8 colonne) e atlante in movimento
    (riga = azione*32 + direzione*8 + fase del passo, colonna = fotogramma del colpo; azioni: camminata, corsa), celle MELEE_CELL.
    Ritorna (forma atlante fermo, forma atlante in movimento, pixel opachi sul bordo delle celle: deve essere 0)."""
    rig = bpy.data.objects["Rig"]; rig.animation_data_create(); rig.animation_data.action = None
    n = len(yaws); border = 0
    with _MeleeCell():
        c = SIZE
        sheet = np.zeros((n * c, MELEE_FRAMES * c, 4))
        for i in range(MELEE_FRAMES):
            out = render_melee(idle, 0.0, i, static=True, yaws=yaws)
            for d in range(n):
                sheet[d * c:(d + 1) * c, i * c:(i + 1) * c] = out[d]
                border += _border_pixels(out[d])
            yield 'melee', i
        mt = np.zeros((64 * c, MELEE_FRAMES * c, 4))
        for ai, fn in enumerate((walk, run)):
            for g in range(8):
                for i in range(MELEE_FRAMES):
                    out = render_melee(fn, g / 8 * 2 * math.pi, i, yaws=yaws)
                    for d in range(n):
                        r = ai * 32 + d * 8 + g; mt[r * c:(r + 1) * c, i * c:(i + 1) * c] = out[d]
                        border += _border_pixels(out[d])
                    yield 'moving_melee', ai, g, i
        bpy.data.objects["Paddle"].hide_render = True; clear_pose()
        save_rgba(sheet, os.path.join(PROJ, sheet_name))
        save_rgba(mt, os.path.join(PROJ, mt_name))
    return sheet.shape, mt.shape, border


def _border_pixels(img):
    a = img[..., 3] > 0.5
    return int(a[0].sum() + a[-1].sum() + a[:, 0].sum() + a[:, -1].sum())
