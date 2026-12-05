"""Pose di reazione della Pesante (caricato in fondo a pesante_modello.py): rossore (blush) e tristezza (sad).
Corpo allargato: la mano visibile sta 10-15 cm fuori dall'osso, quindi gli angoli sono cercati sul baricentro della mano
sulla mesh (arm_search.py: mesh_point + search_pose(point=...)), errore 0,3-2 cm. Il nodo del pareo e' sul fianco sinistro.
Nessuna rotazione verticale di testa, busto o bacino (timbro degli occhi).
"""


def _smooth(x):
    x = max(0.0, min(1.0, x)); return x*x*(3 - 2*x)


def _arm(P, side, a):
    P['upper_arm.'+side].rotation_euler = (R(a[0]), 0, R(a[1])); P['forearm.'+side].rotation_euler = (R(a[2]), 0, R(a[3]))


def _mix(a, b, u):
    return [x + (y - x)*u for x, y in zip(a, b)]


def _rest_feet():
    global REST_FEET
    P = pb()
    if REST_FEET is None:
        clear_pose(); bpy.context.view_layer.update()
        REST_FEET = {s: P["foot."+s].head.copy() for s in "LR"}
    return P


def mask_suit_on_arms(threshold=0.25):
    """esclude dal costume i vertici con peso sulle braccia sopra `threshold` (attributo suit_arm del materiale):
    con la sola soglia 0,5 le spalline sulla spalla seguivano il braccio alzato davanti al corpo e diventavano strisce
    blu sul braccio fino al viso. Idempotente; a riposo il costume non cambia (le braccia lungo i fianchi lo coprono)"""
    import numpy as np
    b = bpy.data.objects.get('Body')
    if b is None or 'suit_arm' not in b.data.attributes: return 0
    me = b.data
    groups = {b.vertex_groups[n].index for n in ('upper_arm.L', 'upper_arm.R', 'forearm.L', 'forearm.R', 'hand.L', 'hand.R')
              if n in b.vertex_groups}
    w = np.array([sum(g.weight for g in v.groups if g.group in groups) for v in me.vertices])
    sa = np.zeros(len(me.vertices)); me.attributes['suit_arm'].data.foreach_get('value', sa)
    new = np.where(w > threshold, 1.0, sa)
    me.attributes['suit_arm'].data.foreach_set('value', new); me.update()
    return int((new != sa).sum())


mask_suit_on_arms()

KNOT_HOLD = (-30, 0, -30, 0)          # mano sinistra sul nodo del pareo (upper_arm X, Z; forearm X, Z)

# ---------- blush: «ma proprio io?», peso che passa da un piede all'altro, mano aperta sul petto ----------
class_blush_frames, class_blush_fps = 16, 8       # 2 s: un secondo per lato
CHEST_HAND = (-80, -20, -90, 20)      # mano destra aperta al centro del petto, 4 cm davanti


def class_blush(t):
    P = _rest_feet()
    p = (t/(2*math.pi)) % 1.0
    sway = math.sin(2*math.pi*p)
    press = abs(sway)                  # preme appena sul petto quando il peso arriva su un piede
    # dondolio piccolo del bacino, compensato da busto e petto (spalle in bolla): con lo spostamento pieno e i piedi
    # fermi le gambe si inclinavano e da davanti tutto il corpo pendeva da un lato (lezione dell'attacco)
    P["hips"].location = (0.015*sway, -0.012, 0)
    P["hips"].rotation_euler = (R(2), 0, R(4*sway))
    P["spine"].rotation_euler = (R(2), 0, R(-3*sway)); P["chest"].rotation_euler = (R(-2), 0, R(-1.5*sway))   # spalle un po' alzate
    P["head"].rotation_euler = (R(-2), 0, R(5*sway))          # testa inclinata che cambia lato col dondolio
    pin_feet(REST_FEET)
    _arm(P, 'R', (CHEST_HAND[0], CHEST_HAND[1], CHEST_HAND[2] - 6*press, CHEST_HAND[3]))
    _arm(P, 'L', KNOT_HOLD)


# ---------- sad: curva, si asciuga l'occhio destro col dorso del pugno, sinistra sul nodo, sussulto di spalle ----------
# Come nell'immagine: gomito davanti, all'altezza del petto, avambraccio in su e dorso del pugno sotto l'occhio; la testa si
# china e si inclina verso il pugno (le braccia chibi non arrivano all'occhio con il gomito basso: 17 cm). La prima versione,
# con l'omero a -130 e il gomito sopra la testa, sembrava un braccio non suo che compariva sopra la testa (utente).
# Strofinio piccolo, su e giu' (non di lato), interpolato sul percorso di rotazione piu' breve (pose_keys.slerp_euler).
exec(open(os.path.join(os.path.expanduser('~'), '.agent-knowledge', 'game-tools', 'scripts', 'blender', 'pose_keys.py'),
          encoding='utf-8').read().split("if __name__")[0])
class_sad_frames, class_sad_fps = 16, 8
EYE_A = (-120, -40, -140, 100)        # pugno sotto l'occhio destro, gomito davanti (cercato sulla mesh, 7 cm dal bersaglio)
EYE_B = (-120, -40, -128, 100)        # strofinio: il pugno scende e risale di qualche centimetro


def _arm_slerp(P, side, a, b, u):
    for bone, ea, eb in (('upper_arm.', (a[0], 0, a[1]), (b[0], 0, b[1])), ('forearm.', (a[2], 0, a[3]), (b[2], 0, b[3]))):
        P[bone + side].rotation_euler = tuple(R(v) for v in slerp_euler(ea, eb, u))


def class_sad(t):
    P = _rest_feet()
    p = (t/(2*math.pi)) % 1.0
    rub = (1 - math.cos(2*math.pi*2*p/0.5))/2 if p < 0.5 else 0.0        # due strofinii nella prima meta'
    hitch = math.exp(-((p - 0.72)/0.05)**2)                               # sussulto da tirata su col naso
    P["hips"].location = (0.015, -0.012 + 0.008*hitch, 0)
    P["hips"].rotation_euler = (R(2), 0, R(3))
    P["spine"].rotation_euler = (R(9), 0, 0); P["chest"].rotation_euler = (R(7 - 4*hitch), 0, 0)
    P["head"].rotation_euler = (R(16 - 3*hitch), 0, R(-18))
    pin_feet(REST_FEET)
    _arm_slerp(P, 'R', EYE_A, EYE_B, rub)
    _arm(P, 'L', KNOT_HOLD)
