"""Sprite delle classi di nemica: riusa nemica_pipeline.py (camminata, idle, caduta, pose della scenetta di game over)
con l'attacco della classe (class_flirt, CLASS_FLIRT_FRAMES, ATTACK_TIME della ricetta).

Uso, con <classe>.blend aperto:
    exec blender_pipeline.py, poi la ricetta <classe>_modello.py, poi nemica_pipeline.py e questo file;
    consumare build_enemy_steps() fino a StopIteration: scrive <CLASS_NAME>_spritesheet.png e <CLASS_NAME>_frames.tres
    in Assets/Characters/Enemy. Il ciclo di flirt dura ATTACK_TIME (FPS = CLASS_FLIRT_FRAMES/ATTACK_TIME), cosi' in gioco
    riparte a ogni attacco con il gesto chiave nello stesso fotogramma.
"""
SHEET_NAME, TRES_NAME = CLASS_NAME + '_spritesheet.png', CLASS_NAME + '_frames.tres'
HAIR_FALL_SCALE = globals().get('HAIR_FALL_SCALE', 1.0)


# Appoggio a terra: solo corpo e vestiti. La testa chibi e la chioma sono piu' spesse del busto: contandole, una nemica
# sdraiata restava sollevata sulla chioma con il corpo e le gambe per aria; cosi' la testa affonda appena nella sabbia
GROUND_OBJECTS = ('Body', 'Pareo')
_ground = {}


def _lowest_z():
    """quota piu' bassa delle mesh valutate (corpo deformato dall'armatura, chioma e accessori)"""
    bpy.context.view_layer.update(); dg = bpy.context.evaluated_depsgraph_get(); low = None
    for name in GROUND_OBJECTS:
        o = bpy.data.objects.get(name)
        if o is None or o.type != 'MESH' or o.hide_render: continue
        me = o.evaluated_get(dg).data; co = np.empty(len(me.vertices)*3, np.float32); me.vertices.foreach_get('co', co)
        z = (co.reshape(-1, 3) @ np.array(o.matrix_world)[2, :3]) + o.matrix_world[2][3]
        low = z.min() if low is None else min(low, z.min())
    return low


def settle(lift=0.0):
    """appoggia la posa sulla sabbia: sposta il bacino in altezza finche' il punto piu' basso del corpo sta alla quota
    dei piedi a riposo (+ `lift`, per un rimbalzo). Cosi' una caduta resta a terra qualunque cosa tocchi la sabbia
    (piedi, ginocchia, sedere, schiena, pancia) e vale sia da ferma sia in corsa"""
    if 'z' not in _ground:
        saved = [(b, b.rotation_euler.copy(), b.location.copy()) for b in pb()]
        clear_pose(); _ground['z'] = _lowest_z()
        for b, r, l in saved: b.rotation_euler, b.location = r, l
    P = pb()
    for _ in range(3):
        d = _lowest_z() - (_ground['z'] + lift)
        if abs(d) < 0.002: break
        x, y, z = P['hips'].location; P['hips'].location = (x, y - d, z)   # y locale del bacino = verso l'alto


def legs(thigh_x, spread, shin_x):
    """cosce (X: negativo = in avanti), apertura simmetrica verso l'esterno e stinchi (X: positivo = ginocchio piegato)"""
    return {'thigh.L': (thigh_x, 0, -spread), 'thigh.R': (thigh_x, 0, spread),
            'shin.L': (shin_x, 0, 0), 'shin.R': (shin_x, 0, 0)}


def arms(upper_x, raise_z, forearm_x):
    """braccia simmetriche: X dell'omero (negativo = in avanti), alzata laterale (positivo = verso l'alto), avambraccio X.
    Gli assi locali dell'omero sono ruotati attorno all'osso: la sola Z porta il braccio anche in avanti; l'alzata sul
    piano del corpo vuole anche X positivo, circa 0,6 volte l'alzata (misurato: alzata 45 -> X 35, 90 -> X 45)"""
    upper_x += 0.6*raise_z
    return {'upper_arm.L': (upper_x, 0, -raise_z), 'upper_arm.R': (upper_x, 0, raise_z),
            'forearm.L': (forearm_x, 0, 0), 'forearm.R': (forearm_x, 0, 0)}


def keyed_fall(frames, i):
    """posa i della caduta della classe: {osso: (x, y, z) gradi, 'forward': passo avanti del bacino, 'lift': rimbalzo,
    'pin': piedi fermi dove stavano a riposo, 'drop': quanto scende il bacino con i piedi fermi}. Con 'pin' le cosce e gli
    stinchi li decide l'IK (le ginocchia cedono sotto il peso); senza, la posa viene appoggiata sulla sabbia da settle().
    Una caduta con le gambe tese e i piedi che si spostano sembra una sagoma che scivola: le prime pose vanno con 'pin'"""
    global REST_FEET
    f = frames[i]; P = pb()
    if f.get('pin') and REST_FEET is None:
        clear_pose(); bpy.context.view_layer.update()
        REST_FEET = {s: P["foot."+s].head.copy() for s in "LR"}
    for bone, rot in f.items():
        if bone in ('forward', 'lift', 'pin', 'drop', 'extra'): continue
        P[bone].rotation_euler = tuple(R(v) for v in rot)
    P['hips'].location = (0, -f.get('drop', 0.0), f.get('forward', 0.0))   # y locale del bacino = in alto, z = in avanti
    if f.get('pin'):
        pin_feet(REST_FEET)
    else:
        settle(f.get('lift', 0.0))
    hook = globals().get('class_fall_extra')     # la ricetta completa la posa (es. un accessorio che cade)
    if hook: hook(i)


def class_fall(i):
    """caduta della classe (class_fall_frames() della ricetta: 8 pose chiave, funzione perche' usa legs/arms di questo
    file, eseguito dopo la ricetta) o quella della nemica base; nella caduta base la
    rotazione della chioma e' scalata dalla ricetta: una coda alta sta sopra il perno dell'osso 'hair' (nuca) e con lo
    stesso angolo cadrebbe in avanti sul viso invece di volare indietro"""
    frames = globals().get('class_fall_frames')
    if frames:
        return keyed_fall(frames(), i)
    fall(i)
    hair = pb()["hair"]; x, y, z = hair.rotation_euler; hair.rotation_euler = (x*HAIR_FALL_SCALE, y, z)


def _with_reset(fn):
    """posa preceduta dal reset della ricetta (accessori nella posizione di riposo), se la ricetta lo definisce"""
    reset, post = globals().get('class_pose_reset'), globals().get('class_pose_post')
    if not reset and not post: return fn
    def posed(t):
        if reset: reset()
        fn(t)
        if post: post()          # dopo la posa: ricetta che completa la posa (es. chioma a catena di ossa)
    return posed


# La ricetta puo' sostituire camminata, idle, rossore e tristezza (class_walk, class_idle, class_blush, class_sad, ognuna
# con <nome>_frames e <nome>_fps; predefiniti: le pose della base) e
# aggiungere gruppi in coda (CLASS_EXTRA_GROUPS = [(nome, posa, fotogrammi, FPS, loop)], es. un secondo attacco)
_FALL_N = len(globals()['class_fall_frames']()) if globals().get('class_fall_frames') else FALL_FRAMES   # fotogrammi della morte: quelli della ricetta
GROUPS = [('walk', _with_reset(globals().get('class_walk', walk_e)), globals().get('class_walk_frames', 8), globals().get('class_walk_fps', 8), True),
          ('flirt', class_flirt, CLASS_FLIRT_FRAMES, round(CLASS_FLIRT_FRAMES/ATTACK_TIME, 3), True),
          ('idle', _with_reset(globals().get('class_idle', idle)), globals().get('class_idle_frames', 6), globals().get('class_idle_fps', 5), True),
          ('dead', _with_reset(lambda t: class_fall(round(t/(2*math.pi)*_FALL_N) % _FALL_N)), _FALL_N, globals().get('class_dead_fps', 12), False),
          ('blush', _with_reset(globals().get('class_blush', blush)), globals().get('class_blush_frames', 8), globals().get('class_blush_fps', 8), True),
          ('sad', _with_reset(globals().get('class_sad', sad)), globals().get('class_sad_frames', 6), globals().get('class_sad_fps', 4), True)]
GROUPS += [(n, _with_reset(fn), frames, fps, loop) for n, fn, frames, fps, loop in globals().get('CLASS_EXTRA_GROUPS', [])]
# gruppi con il contorno delle braccia del flirt (la ricetta puo' sceglierli: due gruppi in sequenza, es. sad_in e sad,
# devono averlo uguale o al passaggio il contorno compare o sparisce di colpo)
CLASS_CONTOUR_GROUPS = globals().get('CLASS_CONTOUR_GROUPS', ('flirt',) + tuple(g[0] for g in globals().get('CLASS_EXTRA_GROUPS', [])))

# Viste con il contorno delle braccia nel flirt (ricetta, default come le altre animazioni): un braccio piegato davanti
# al busto nelle viste frontali senza contorno si fonde con il petto
_ARM_MIN_SIN = ARM_CONTOUR_MIN_SIN
FLIRT_ARM_CONTOUR_MIN_SIN = globals().get('FLIRT_ARM_CONTOUR_MIN_SIN', _ARM_MIN_SIN)


def _contours(fn, min_sin):
    """posa che imposta anche la soglia del contorno delle braccia, letta da render_sprites al render successivo"""
    def posed(t):
        global ARM_CONTOUR_MIN_SIN
        ARM_CONTOUR_MIN_SIN = min_sin
        return fn(t)
    return posed


GROUPS = [(n, _contours(fn, FLIRT_ARM_CONTOUR_MIN_SIN if n in CLASS_CONTOUR_GROUPS else _ARM_MIN_SIN), *rest) for n, fn, *rest in GROUPS]


def preview_group(name, out_path, dirs=(1, 2, 6, 0), scale=4, frames=None):
    """i fotogrammi di un gruppo (tutti, o solo quelli in `frames`) in alcune direzioni (indici di DIR8), ingranditi, su fondo grigio"""
    global REST_FEET
    REST_FEET = None
    fn, n = next((g[1], g[2]) for g in GROUPS if g[0] == name)
    yaws = [DIR8[d] for d in dirs]; bg = np.array([0.55, 0.55, 0.58]); rows = [[] for _ in yaws]
    for f in (range(n) if frames is None else frames):
        out = render_pose(fn if fn else (lambda t, f=f: fall(f)), f/n*2*math.pi, yaws=yaws)
        for r, img in enumerate(out):
            a = img[..., 3:4]; rows[r].append(np.concatenate([img[..., :3]*a + bg*(1 - a), np.ones_like(a)], 2))
    sheet = np.concatenate([np.concatenate(r, 1) for r in rows], 0)
    save_rgba(np.repeat(np.repeat(sheet, scale, 0), scale, 1), out_path)
    clear_pose()
    return out_path


def bone_anchor_offsets(fn, frame, frames, bone='hand.L', point='tail', sprite_scale=4, sprite_offset=(0, -3)):
    """posizione di un osso (es. la mano che lancia il bacio) nel fotogramma `frame` della posa `fn`, per le 8 direzioni
    (ordine DIR8 = up, down, right, left, up_right, up_left, down_right, down_left), come offset in pixel di schermo
    dall'origine della nemica in Godot (AnimatedSprite2D centrato, scala `sprite_scale`, offset `sprite_offset`).
    Restituisce la stringa per il catalogo: 'x:y' separati da spazio."""
    from bpy_extras.object_utils import world_to_camera_view
    global REST_FEET
    REST_FEET = None
    cam = bpy.data.objects['CamSprite']; root = bpy.data.objects['Root']; rig = bpy.data.objects['Rig']
    cam.data.type = 'ORTHO'; cam.data.ortho_scale = ORTHO; place_cam(cam, ELEV, TARGET_Z)
    scene.render.resolution_x = scene.render.resolution_y = SIZE
    clear_pose(); fn(frame/frames*2*math.pi)
    out = []
    for yaw in DIR8:
        root.rotation_euler = (0, 0, R(yaw)); root.scale = (ROOT_SCALE,)*3; bpy.context.view_layer.update()
        pb_ =rig.pose.bones[bone]; p = rig.matrix_world @ (pb_.tail if point == 'tail' else pb_.head)
        u, v, _ = world_to_camera_view(scene, cam, p)
        px, py = u*SIZE, (1 - v)*SIZE
        out.append('%d:%d' % (round((px - SIZE/2 + sprite_offset[0])*sprite_scale), round((py - SIZE/2 + sprite_offset[1])*sprite_scale)))
    root.rotation_euler = (0, 0, 0); clear_pose()
    return ' '.join(out)

# La ricetta puo' aggiungere espressioni del viso (pochi pixel dopo il timbro degli occhi): avvolge stamp_face
if 'install_expressions' in globals(): install_expressions()
