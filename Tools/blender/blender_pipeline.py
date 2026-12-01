"""
Pipeline sprite Player (Beatch Slash!) - da eseguire DENTRO Blender 5.x
con Tools/blender/personaggio.blend aperto (modello, rig 17 ossa,
action idle/walk/run, camera CamSprite, palla SandBall).

Uso (Blender MCP execute_blender_code oppure Text Editor > Run Script):
    exec(open(r"<percorso>/blender_pipeline.py").read())
    build_all()     # rigenera i due atlanti del Player nel progetto Godot

Stile: 48x48, nessun anti-aliasing (EEVEE 1 sample, filter 0), materiali toon a 4 toni
(ShaderToRGB -> ColorRamp CONSTANT -> Emission), contorno esterno 1px #3a1418,
occhi disegnati a pixel (2x3, riflesso alto-destra), ombra = proiezione verticale
del corpo, colore #3a1418 con alpha 97/255.
"""
import bpy, math, os, tempfile, numpy as np
from mathutils import Vector
from bpy_extras.object_utils import world_to_camera_view

# percorsi relativi al .blend (Tools/blender/) -> Assets/Characters/Player del progetto
BLEND_DIR = os.path.dirname(bpy.data.filepath)
PROJ = os.path.normpath(os.path.join(BLEND_DIR, "..", "..", "Assets", "Characters", "Player"))
TMP = tempfile.gettempdir()
SIZE, ELEV, ORTHO, TARGET_Z = 48, 25.0, 2.2, 0.9
ROOT_SCALE = globals().get('ROOT_SCALE', 1.0)   # statura: scala uniforme di Root nei render (una ricetta puo' alzarla, es. 1.12)
DIRY = [180, 0, 90, -90]          # N, S, E, W (rotazione di Root)
R = math.radians
scene = bpy.context.scene

def hx8(h):
    h = h.lstrip('#'); return np.array([int(h[i:i+2], 16)/255 for i in (0, 2, 4)])
OUTLINE = hx8("#3a1418"); SHADOW_RGB = hx8("#3a1418"); SHADOW_A = 97/255
SHADOW_HIDE = {"Hair", "FrontHair"}          # oggetti che non proiettano l'ombra a terra
EYE = {"D": hx8("#3b1d14"), "H": hx8("#fff6e8"), "B": hx8("#7a4127")}
EYE_VISIBILITY_THRESHOLD, EYE_SKIN_FIT = .12, False
ARM_CONTOURS = None
ARM_CONTOUR_MIN_SIN = .5     # contorno delle braccia nelle viste con |sin(yaw)| oltre questa soglia (-1 = tutte le viste)

# ---------- utilità immagine ----------
def grab(path):
    im = bpy.data.images.load(path, check_existing=False)
    w, h = im.size; a = np.array(im.pixels[:]).reshape(h, w, 4)[::-1]
    bpy.data.images.remove(im); return a

def save_rgba(a, path):
    h, w = a.shape[:2]
    o = bpy.data.images.new("tmpout", w, h, alpha=True)
    o.pixels = a[::-1].ravel().tolist()
    o.filepath_raw = path; o.file_format = 'PNG'; o.save(); bpy.data.images.remove(o)

def place_cam(cam, elev, target_z):
    e = R(elev); d = Vector((0, -math.cos(e), math.sin(e)))
    cam.location = Vector((0, 0, target_z)) + d*10
    cam.rotation_euler = (R(90) - e, 0, 0)

# ---------- viso disegnato a pixel ----------
def fit_eye_on_skin(rgb, alpha, x, y, pattern, mouth_y):
    h, w = len(pattern), len(pattern[0])
    skin = (alpha > 0) & (rgb[:, :, 0] > rgb[:, :, 1]*1.1)
    skin &= (rgb[:, :, 1] > rgb[:, :, 0]*.5) & (rgb[:, :, 2] < rgb[:, :, 0]*.75)
    choices = []
    for dy in range(-3, 1):
        for dx in range(-2, 3):
            xx, yy = x+dx, y+dy
            if xx < 0 or yy < 0 or xx+w > alpha.shape[1] or yy+h > alpha.shape[0]:
                continue
            if yy+h-1 <= mouth_y-2 and skin[yy:yy+h, xx:xx+w].all():
                choices.append((dx*dx+1.5*dy*dy, xx, yy))
    return min(choices)[1:] if choices else None


def stamp_face(rgb, alpha, cam, size):
    head = bpy.data.objects["Head"]; hc = head.matrix_world.translation
    cd = (cam.matrix_world.to_quaternion() @ Vector((0, 0, -1))).normalized()
    hcx = world_to_camera_view(scene, cam, hc).x*size
    vis = [bpy.data.objects[n].matrix_world.translation for n in ("Eye_L", "Eye_R")]
    vis = [(p, -((p-hc).normalized()).dot(cd)) for p in vis]
    vis = [(p, score) for p, score in vis if score > EYE_VISIBILITY_THRESHOLD]
    side = len(vis) == 1
    mouth = world_to_camera_view(scene, cam, bpy.data.objects["Mouth"].matrix_world.translation)
    stamps = []
    for p, score in vis:
        v = world_to_camera_view(scene, cam, p); cx, cy = v.x*size, (1-v.y)*size
        if side: pat = ["D", "D", "B"]; x0 = int(round(cx-0.5)) + (-1 if cx > hcx else 1)
        else:    pat = ["DH", "DD", "BB"]; x0 = int(round(cx-1))
        y0 = int(round(cy-1.5))
        if EYE_SKIN_FIT and side:
            if score > .75: pat = ["DH", "DD", "BB"]
            x0 = int(round(cx-len(pat[0])/2))
            point = fit_eye_on_skin(rgb, alpha, x0, y0, pat, round((1-mouth.y)*size))
            if point is None: continue
            x0, y0 = point
        written = 0
        for j, row in enumerate(pat):
            for i, ch in enumerate(row):
                x, y = x0+i, y0+j
                if 0 <= x < size and 0 <= y < size and alpha[y, x] > 0:
                    rgb[y, x] = EYE[ch]; written += 1
        stamps.append({"x": x0, "y": y0, "width": len(pat[0]), "written": written})
    p = bpy.data.objects["Mouth"].matrix_world.translation
    if -((p-hc).normalized()).dot(cd) > 0.2:                  # bocca 2 px rossa (1 px scuro sembrava un puntino nero)
        v = world_to_camera_view(scene, cam, p)
        x0, y = int(round(v.x*size-1)), int(round((1-v.y)*size))
        for x in (x0, x0+1):
            if 0 <= x < size and 0 <= y < size and alpha[y, x] > 0: rgb[y, x] = hx8("#c25a4a")
    return stamps

def foot_height():
    rig = bpy.data.objects["Rig"]; pb = rig.pose.bones
    return min((rig.matrix_world @ p).z for s in "LR" for p in (pb["foot."+s].head, pb["foot."+s].tail))

# ---------- render di una posa in 4 direzioni ----------
def render_sprites(yaws=DIRY, frame=None, shadow=True):
    global LAST_EYE_STAMPS, LAST_ARM_CONTOUR_PIXELS, ARM_CONTOURS
    r = scene.render; cam = bpy.data.objects["CamSprite"]; scene.camera = cam
    cam.data.type = 'ORTHO'; cam.data.ortho_scale = ORTHO; place_cam(cam, ELEV, TARGET_Z)
    r.resolution_x = r.resolution_y = SIZE; r.resolution_percentage = 100
    r.film_transparent = True; scene.view_settings.view_transform = 'Standard'
    scene.eevee.taa_render_samples = 1; r.filter_size = 0.0
    root = bpy.data.objects["Root"]
    if frame is not None: scene.frame_set(frame)
    bpy.context.view_layer.update()
    h = max(0.0, foot_height() - 0.045); k = max(0.6, 1.15 - 2.4*h)   # ombra più piccola se in aria
    out = []
    for yaw in yaws:
        root.rotation_euler = (0, 0, R(yaw)); root.scale = (ROOT_SCALE,)*3; bpy.context.view_layer.update()
        r.use_freestyle = False
        r.filepath = os.path.join(TMP, "_sprite_tmp.png"); bpy.ops.render.render(write_still=True)
        a = grab(r.filepath); op = a[..., 3] > 0.5; rgb = a[..., :3].copy()
        LAST_ARM_CONTOUR_PIXELS = 0
        if abs(math.sin(R(yaw))) > ARM_CONTOUR_MIN_SIN:
            if ARM_CONTOURS is None:
                module = {}
                exec(open(os.path.join(BLEND_DIR, 'sprite_contours.py'), encoding='utf-8').read(), module)
                ARM_CONTOURS = module['ArmContours'](scene)
            lines = ARM_CONTOURS.mask(os.path.join(TMP, '_sprite_arm_lines.png'), grab)
            inside = np.zeros_like(op)
            inside[1:-1, 1:-1] = (op[1:-1, 1:-1] & op[:-2, 1:-1] & op[2:, 1:-1]
                                  & op[1:-1, :-2] & op[1:-1, 2:])
            lines &= inside
            rgb[lines] = OUTLINE
            LAST_ARM_CONTOUR_PIXELS = int(lines.sum())
        LAST_EYE_STAMPS = stamp_face(rgb, op.astype(float), cam, SIZE)
        nb = np.zeros_like(op)
        nb[1:] |= op[:-1]; nb[:-1] |= op[1:]; nb[:, 1:] |= op[:, :-1]; nb[:, :-1] |= op[:, 1:]
        ol = nb & ~op; rgb[ol] = OUTLINE; body = op | ol; alpha = body.astype(float)
        if shadow:
            # l'ombra la fa il corpo: una chioma voluminosa proiettata diventerebbe un grande semicerchio
            hid = [o for o in bpy.data.objects if o.name in SHADOW_HIDE and not o.hide_render]
            for o in hid: o.hide_render = True
            root.scale = (k*ROOT_SCALE, k*ROOT_SCALE, 0.002); bpy.context.view_layer.update()
            bpy.ops.render.render(write_still=True)
            sm = grab(r.filepath)[..., 3] > 0.5; root.scale = (ROOT_SCALE,)*3
            for o in hid: o.hide_render = False
            sh = sm & ~body; rgb[sh] = SHADOW_RGB; alpha[sh] = SHADOW_A
        f = np.concatenate([rgb, alpha[..., None]], axis=2); f[alpha == 0] = 0; out.append(f)
    root.rotation_euler = (0, 0, 0); root.scale = (ROOT_SCALE,)*3; bpy.context.view_layer.update()
    return out

# ---------- pose ----------
def pb(): return bpy.data.objects["Rig"].pose.bones
def clear_pose():
    for b in pb(): b.rotation_mode = 'XYZ'; b.rotation_euler = (0, 0, 0); b.location = (0, 0, 0); b.scale = (1, 1, 1)
# Convenzioni: ossa che puntano in basso (cosce, braccia): rotazione X negativa = in avanti.
# Abduzione coscia sinistra verso l'esterno = Z negativa (destra: positiva).
def idle(t):
    P = pb(); br = (1 - math.cos(t))/2
    P["chest"].location = (0, 0.045*br, 0)                     # solo il busto respira, piedi fermi
    P["spine"].rotation_euler = (R(1.5*math.sin(t)), 0, 0)
    P["head"].rotation_euler = (R(-2*math.sin(t-0.6)), 0, 0)
    for s, sg in (("L", 1), ("R", -1)):
        P["upper_arm."+s].rotation_euler = (R(-2+3*math.sin(t)), 0, R(sg*-(3+3*br)))
        P["forearm."+s].rotation_euler = (R(-10-4*br), 0, 0)
    P["hair"].rotation_euler = (R(4+4*math.sin(t-1.0)), 0, 0)

def walk(t):
    P = pb(); s, c = math.sin(t), math.cos(t)
    P["hips"].location = (0, 0.035*abs(s)-0.02, 0); P["hips"].rotation_euler = (0, R(3*s), 0)
    P["spine"].rotation_euler = (R(7), R(-5*s), 0); P["chest"].rotation_euler = (0, R(-4*s), 0)
    P["head"].rotation_euler = (R(-5), R(2*s), 0)
    P["thigh.L"].rotation_euler = (R(-32*s), 0, R(-1.5)); P["thigh.R"].rotation_euler = (R(32*s), 0, R(1.5))
    P["shin.L"].rotation_euler = (R(10+62*max(0, c)), 0, 0); P["shin.R"].rotation_euler = (R(10+62*max(0, -c)), 0, 0)
    P["foot.L"].rotation_euler = (R(-10*s), 0, 0); P["foot.R"].rotation_euler = (R(10*s), 0, 0)
    P["upper_arm.L"].rotation_euler = (R(30*s), 0, R(-6)); P["upper_arm.R"].rotation_euler = (R(-30*s), 0, R(6))
    P["forearm.L"].rotation_euler = (R(-35-15*max(0, -s)), 0, 0); P["forearm.R"].rotation_euler = (R(-35-15*max(0, s)), 0, 0)
    P["hair"].rotation_euler = (R(12+7*math.sin(2*t-1.2)), R(5*math.sin(t-0.9)), 0)

def run(t):
    P = pb(); s, c = math.sin(t), math.cos(t)
    P["hips"].location = (0, 0.06*abs(s)-0.035, -0.02); P["hips"].rotation_euler = (0, R(4*s), 0)
    P["spine"].rotation_euler = (R(14), R(-7*s), 0); P["chest"].rotation_euler = (R(3), R(-5*s), 0)
    P["head"].rotation_euler = (R(-12), R(3*s), 0)
    P["thigh.L"].rotation_euler = (R(-46*s), 0, R(-1.5)); P["thigh.R"].rotation_euler = (R(46*s), 0, R(1.5))
    P["shin.L"].rotation_euler = (R(15+85*max(0, c)), 0, 0); P["shin.R"].rotation_euler = (R(15+85*max(0, -c)), 0, 0)
    P["foot.L"].rotation_euler = (R(-15*s), 0, 0); P["foot.R"].rotation_euler = (R(15*s), 0, 0)
    P["upper_arm.L"].rotation_euler = (R(45*s), 0, R(-10)); P["upper_arm.R"].rotation_euler = (R(-45*s), 0, R(10))
    P["forearm.L"].rotation_euler = (R(-70-15*max(0, -s)), 0, 0); P["forearm.R"].rotation_euler = (R(-70-15*max(0, s)), 0, 0)
    P["hair"].rotation_euler = (R(26+9*math.sin(2*t-1.2)), R(7*math.sin(t-0.9)), 0)

# Lancio (braccio destro): (uaR X, uaR Z, faR X, uaL X, chest Y, spine X, head X)
KEYS = [(5, 8, -15, -5, 0, 2, 0), (95, 38, 35, -30, -22, -4, 3), (160, 48, 80, -45, -32, -7, 5),
        (-120, 12, -10, 35, 24, 13, -4), (-60, 8, -20, 22, 26, 15, -4), (-12, 8, -15, 6, 10, 6, -2)]
# Dalla sinistra il destro è lontano: alzarlo sopra la chioma, senza scambiarlo col sinistro.
KEYS_LEFT = [(5, 8, -15, -5, 0, 2, 0), (115, 8, 15, -12, -18, -4, -12),
             (180, -20, 0, -18, -25, -7, -18), (-120, 12, -10, 12, 24, 13, -4),
             (-60, 8, -20, 8, 26, 15, -4), (-12, 8, -15, 6, 10, 6, -2)]
P_THROW = [0.5, 1.2, 2.0, 3.0, 3.7, 4.4, 5.2, 5.75]    # 8 frame, rilascio all'indice 3, poi rientro
BALL_FRAMES = {0, 1, 2}
UPPER = ["upper_arm.L", "upper_arm.R", "forearm.L", "forearm.R", "chest", "spine", "head", "hips"]

def throw_upper(p, left_facing=False):
    P = pb(); i = min(int(p), len(KEYS)-2); f = p - i
    keys = KEYS_LEFT if left_facing else KEYS
    uaRx, uaRz, faRx, uaLx, tw, sp, hd = [a+(b-a)*f for a, b in zip(keys[i], keys[i+1])]
    P["upper_arm.R"].rotation_euler = (R(uaRx), 0, R(uaRz)); P["forearm.R"].rotation_euler = (R(faRx), 0, 0)
    P["upper_arm.L"].rotation_euler = (R(uaLx), 0, R(-8)); P["forearm.L"].rotation_euler = (R(-30), 0, 0)
    P["chest"].rotation_euler = (P["chest"].rotation_euler.x, R(tw), 0)
    P["spine"].rotation_euler = (R(sp), P["spine"].rotation_euler.y, 0)
    P["head"].rotation_euler = (R(hd), R(-tw*0.5), 0)
    if left_facing:
        reach = 1 + .06*max(0.0, 1-abs(p-2)/1.5)
        P["upper_arm.R"].scale.y = reach
        P["hand.R"].scale.y = 1/reach

def pose_combo(base_fn, t, i, static=False, left_facing=False):
    """gambe/base dalla fase t, busto dal frame i del lancio; gli ultimi frame rientrano nella posa base"""
    P = pb(); clear_pose(); base_fn(t)
    snap = {b: tuple(P[b].rotation_euler) for b in UPPER}
    p = P_THROW[i]; throw_upper(min(p, 5.0), left_facing)
    if static and p < 5.0: P["hips"].rotation_euler = (0, R(-6 if p < 3 else 4), 0)
    if p > 5.0:
        w = min(1.0, (p-5.0)/0.9)
        for b in UPPER:
            r1 = tuple(P[b].rotation_euler)
            P[b].rotation_euler = tuple(a*(1-w)+c*w for a, c in zip(r1, snap[b]))
    if static: P["hair"].rotation_euler = (R(6 + (6 if 3.0 <= p <= 5.0 else 2)), 0, 0)

def render_pose(fn, t, ball=False, yaws=DIRY):
    clear_pose(); fn(t); bpy.data.objects["SandBall"].hide_render = not ball
    return render_sprites(yaws)


def ball_lost_in_hair(img, bare):
    """True se la palla (pixel che cambiano tra img e bare) e' circondata dai capelli: di spalle la mano
    resta dietro la chioma e la palla sembrerebbe un puntino chiaro isolato in mezzo ai capelli."""
    m = np.any(img != bare, axis=-1) & (img[..., 3] > .9)      # solo pixel opachi: l'ombra a terra della palla e' semitrasparente
    if not m.any(): return False
    ring = np.zeros_like(m)
    ring[1:] |= m[:-1]; ring[:-1] |= m[1:]; ring[:, 1:] |= m[:, :-1]; ring[:, :-1] |= m[:, 1:]
    px = bare[ring & ~m]
    return len(px) > 0 and np.mean((px[:, 3] > .5) & (px[:, 0] > 1.5*px[:, 1])) >= .8

def render_throw(base_fn, t, i, static=False, yaws=DIRY):
    out = []
    ball = bpy.data.objects["SandBall"]
    for yaw in yaws:
        pose_combo(base_fn, t, i, static=static, left_facing=yaw == -90)
        ball.hide_render = i not in BALL_FRAMES
        img = render_sprites([yaw])[0]
        if i in BALL_FRAMES and abs(yaw) > 100:        # di spalle (N e diagonali nord): la palla puo' finire sui capelli
            ball.hide_render = True
            bare = render_sprites([yaw])[0]
            if ball_lost_in_hair(img, bare): img = bare
        out.append(img)
    return out


def check_left_throw():
    heights = []
    for i in (0, 2, 7):
        pose_combo(idle, 0, i, static=True, left_facing=True)
        bpy.context.view_layer.update()
        heights.append(pb()["hand.R"].tail.z)
    assert heights[1]-heights[0] > .7 and heights[1]-heights[2] > 1., heights
    pose_combo(idle, 0, 2, static=True)
    bpy.context.view_layer.update()
    feet = {s: pb()["foot."+s].head.copy() for s in "LR"}
    pose_combo(idle, 0, 2, static=True, left_facing=True)
    bpy.context.view_layer.update()
    assert pb()["hand.R"].tail.z > pb()["hand.L"].tail.z + .45
    assert all((pb()["foot."+s].head-feet[s]).length < 1e-6 for s in "LR")
    clear_pose(); idle(0)
    return {"hand_heights": heights, "feet_preserved": True}

# ---------- costruzione degli atlanti nel formato del progetto ----------
DIAG = [135, -135, 45, -45]       # NE, NW, SE, SW (rotazione di Root)

def build_diagonals():
    """atlanti delle diagonali, stesso formato dei principali ma direzioni NE,NW,SE,SW"""
    return build_all(DIAG, "player_diagonals_spritesheet.png", "player_diagonals_moving_throw.png")

def build_all(yaws=DIRY, sheet_name="player_spritesheet.png", mt_name="player_moving_throw.png"):
    steps = build_steps(yaws, sheet_name, mt_name)
    while True:
        try: next(steps)
        except StopIteration as done: return done.value


def build_steps(yaws=DIRY, sheet_name="player_spritesheet.png", mt_name="player_moving_throw.png"):
    """Stessa build, una posa per next(): l'MCP puo' dividerla senza bloccare a lungo Blender."""
    rig = bpy.data.objects["Rig"]; rig.animation_data_create(); rig.animation_data.action = None
    ball = bpy.data.objects["SandBall"]
    groups = []   # Idle(6), Walk(8), Dash(8), Throw(8) x N,S,E,W
    for fn, n in ((idle, 6), (walk, 8), (run, 8)):
        arr = np.zeros((4, 8, SIZE, SIZE, 4))
        for f in range(n):
            out = render_pose(fn, f/n*2*math.pi, yaws=yaws)
            for d in range(4): arr[d, f] = out[d]
            yield fn.__name__, f
        groups.append(arr)
    arr = np.zeros((4, 8, SIZE, SIZE, 4))
    for i in range(8):
        out = render_throw(idle, 0.0, i, static=True, yaws=yaws)
        for d in range(4): arr[d, i] = out[d]
        yield 'throw', i
    groups.append(arr)
    sheet = np.zeros((16*SIZE, 8*SIZE, 4))
    for gi, a in enumerate(groups):
        for d in range(4):
            for c in range(8):
                r = gi*4+d; sheet[r*SIZE:(r+1)*SIZE, c*SIZE:(c+1)*SIZE] = a[d, c]
    # lanci in movimento: riga = azione*32 + dir*8 + fase passo, colonna = frame lancio
    mt = np.zeros((64*SIZE, 8*SIZE, 4))
    for ai, fn in enumerate((walk, run)):
        for g in range(8):
            for i in range(8):
                out = render_throw(fn, g/8*2*math.pi, i, yaws=yaws)
                for d in range(4):
                    r = ai*32+d*8+g; mt[r*SIZE:(r+1)*SIZE, i*SIZE:(i+1)*SIZE] = out[d]
                yield 'moving_throw', ai, g, i
    ball.hide_render = True; clear_pose()
    save_rgba(sheet, os.path.join(PROJ, sheet_name))
    save_rgba(mt, os.path.join(PROJ, mt_name))
    return sheet.shape, mt.shape


# ---------- pianto (scenetta di game over) ----------
# Solo verso il basso: mani sul viso, testa china, spalle scosse dai singhiozzi. Atlante a parte, una riga.
CRY_FRAMES, CRY_FPS = 6, 8.0

def cry(t):
    P = pb(); sob = abs(math.sin(t))
    P["chest"].location = (0, 0.02*sob, 0)
    P["spine"].rotation_euler = (R(8 + 2*sob), 0, 0)
    P["head"].rotation_euler = (R(10 + 2*sob), 0, R(2*math.sin(2*t)))
    for s, sg in (("L", 1), ("R", -1)):
        P["upper_arm."+s].rotation_euler = (R(-105 - 3*sob), 0, R(sg*-15))
        P["forearm."+s].rotation_euler = (R(-120), 0, 0)
    P["hair"].rotation_euler = (R(4 + 2*sob), 0, 0)

TEAR = hx8("#9fdcff")

def stamp_tears(rgb, alpha, cam, size, frame):
    """al posto del viso (coperto dalle mani): una goccia per occhio, fuori dal bordo delle mani, che scende
    di un pixel a ogni frame e riparte ogni 3"""
    for n, side in (("Eye_L", 1), ("Eye_R", -1)):
        v = world_to_camera_view(scene, cam, bpy.data.objects[n].matrix_world.translation)
        cx, cy = v.x*size, (1-v.y)*size
        y = int(round(cy)) + 1 + frame % 3
        row = np.where(alpha[y] > 0)[0] if 0 <= y < size else []
        if not len(row): continue
        # colonna della goccia: un pixel dentro il contorno della sagoma, dal lato dell'occhio
        x = int(round(cx)) + (2 if cx > size/2 else -2)
        x = min(max(x, row.min() + 1), row.max() - 1)
        for dy in (0, 1):
            if 0 <= y+dy < size and alpha[y+dy, x] > 0: rgb[y+dy, x] = TEAR
    return []

def build_cry(png_name="player_cry.png", tres_name="player_frames.tres", anim="cry_down"):
    """Riga di CRY_FRAMES celle (yaw 0, verso il basso) senza viso timbrato (lo coprono le mani);
    aggiunge o sostituisce l'animazione `anim` nel .tres del Player con un ext_resource proprio."""
    global stamp_face
    base_stamp = stamp_face; cells = []
    try:
        bpy.data.objects["SandBall"].hide_render = True
        for f in range(CRY_FRAMES):
            stamp_face = lambda rgb, alpha, cam, size, f=f: stamp_tears(rgb, alpha, cam, size, f)
            cells.append(render_pose(cry, f/CRY_FRAMES*2*math.pi, yaws=[0])[0])
    finally:
        stamp_face = base_stamp; clear_pose()
    save_rgba(np.concatenate(cells, axis=1), os.path.join(PROJ, png_name))
    add_strip_animation(os.path.join(PROJ, tres_name), "res://Assets/Characters/Player/" + png_name,
                        anim, CRY_FRAMES, SIZE, CRY_FPS, True)
    return len(cells)

def add_strip_animation(tres_path, png_res, anim, count, cell, fps, loop):
    """Aggiunge a un SpriteFrames salvato da Godot un'animazione presa da una striscia orizzontale di celle,
    con un ext_resource dedicato; se l'animazione o i suoi sub_resource esistono già li sostituisce."""
    import re
    txt = open(tres_path, encoding="utf-8").read()
    rid = "strip_" + anim; prefix = "Strip_%s_" % anim
    txt = re.sub(r'\[ext_resource [^\n]*id="%s"\]\n' % rid, "", txt)
    txt = re.sub(r'\[sub_resource type="AtlasTexture" id="%s\d+"\]\n(?:[^\[\n][^\n]*\n)*\n?' % prefix, "", txt)
    txt = re.sub(r',\s*\{\s*"frames": \[[^\]]*\],\s*"loop": [^,]+,\s*"name": &"%s",\s*"speed": [^}]+\}' % anim, "", txt)
    ext = '[ext_resource type="Texture2D" path="%s" id="%s"]\n' % (png_res, rid)
    last_ext = list(re.finditer(r'\[ext_resource [^\n]*\]\n', txt))[-1]
    txt = txt[:last_ext.end()] + ext + txt[last_ext.end():]
    subs = "".join('[sub_resource type="AtlasTexture" id="%s%d"]\natlas = ExtResource("%s")\nregion = Rect2(%d, 0, %d, %d)\nfilter_clip = true\n\n'
                   % (prefix, f, rid, f*cell, cell, cell) for f in range(count))
    at = txt.index("[resource]"); txt = txt[:at] + subs + txt[at:]
    frames = ", ".join('{\n"duration": 1.0,\n"texture": SubResource("%s%d")\n}' % (prefix, f) for f in range(count))
    entry = ', {\n"frames": [%s],\n"loop": %s,\n"name": &"%s",\n"speed": %s\n}' % (frames, "true" if loop else "false", anim, float(fps))
    end = txt.rstrip().rindex("]"); txt = txt[:end] + entry + txt[end:]
    open(tres_path, "w", encoding="utf-8", newline="\n").write(txt)
