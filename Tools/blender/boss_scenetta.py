"""Animazioni della boss Miss Spiaggia per la scenetta di game over. Caricato in fondo a boss_animazioni.py (stesso namespace: usa pb, R,
pin_feet, _feet, _arm, _keys, _mix, _torso, hair_flow, ARM_R, ARM_L, CLASS_EXTRA_GROUPS).

Brief (piano boss, sezione 8; indicazioni dell'utente):
- `rage` (boss tra le perdenti): si dispera e sbatte i piedi a terra con le braccia che accompagnano ogni colpo (quattro colpi, destra e
  sinistra), poi resta a guardare il ragazzo arrabbiata e non triste: braccia tese verso il basso, appena piegata in avanti, sguardo di
  ghiaccio e frustrazione. Una volta sola: l'ultimo fotogramma resta fino alla fine della scenetta.
- `shock_idle` (boss tra le perdenti, dall'inizio della scenetta fino al bacio del ragazzo alla vincitrice): incredula e sconvolta perche' un'altra
  l'ha battuta. Brief: loop, otto direzioni (guarda il ragazzo che si muove); si prende la testa tra le mani (alle tempie), gomiti larghi, busto appena
  indietro (rinculo) con il mento in su, gambe tese e piedi fermi; tremito leggero (spalle, mani, testa); viso con sopracciglia alte e bocca
  aperta a "O" (`FACE_MODE` 'shock'). Fasi della pipeline non toccate: modello, UV, materiali, esportazione (il personaggio e' quello approvato).
- (seguiranno `react`, `kiss_boy`, `walk_hand`: vedi le funzioni in fondo quando esistono.)
Lo sguardo e' fatto di pochi pixel: `FACE_MODE` ('angry', ...) cambia il timbro degli occhi dopo `stamp_face` (vedi `install_expressions`, chiamata
in fondo a classi_pipeline.py).
Tutte le pose a gambe quasi tese; i piedi sono ancorati con `pin_feet` (IK), il piede che batte e' un bersaglio che sale e scende.
"""
from mathutils import Vector

FACE_MODE = None            # None | 'angry' | 'closed' (occhi chiusi sorridenti)
RAGE_FRAMES, RAGE_FPS = 20, 12

# Pose delle braccia (omero X,Y,Z, avambraccio X,Y,Z): stesso formato di ARM_R / ARM_L. Il pugno stretto non c'e' a 64 px: conta la linea del braccio.
RAGE_ARM = {'R': {'wind': (-55, 0, 38, -105, 0, 0), 'slam': (6, 0, 12, -4, 0, 0), 'stand': (-2, 0, 5, -8, 0, 0)},
            'L': {'wind': (-55, 0, -38, -105, 0, 0), 'slam': (6, 0, -12, -4, 0, 0), 'stand': (-2, 0, -5, -8, 0, 0)}}
# Piede che batte: (fotogramma in cui si alza, fotogramma dell'impatto). Destro, sinistro, destro, sinistro.
RAGE_STOMPS = [('R', 2.0, 4.0), ('L', 5.0, 7.0), ('R', 8.0, 10.0), ('L', 11.0, 13.0)]
FOOT_LIFT, FOOT_FORWARD = 0.30, 0.08      # unita' del rig


def _pulse(f, centre, width):
    """1 al centro, 0 a `width` fotogrammi di distanza (triangolo smussato)"""
    u = max(0.0, 1.0 - abs(f - centre)/width)
    return u*u*(3 - 2*u)


def class_rage(t):
    P = pb(); f = (t/(2*math.pi) % 1.0)*RAGE_FRAMES
    global FACE_MODE
    FACE_MODE = 'angry'
    feet = _feet(); targets = {s: feet[s].copy() for s in 'LR'}
    impact = 0.0; wind = 0.0; lifts = {'L': 0.0, 'R': 0.0}
    for side, up, hit in RAGE_STOMPS:
        impact = max(impact, _pulse(f, hit, 1.3))
        lifts[side] = max(lifts[side], _keys([(up - 0.5, 0.0), (hit - 0.7, 1.0), (hit, 0.0)], f))   # sale e poi scende di colpo sull'impatto
        wind = max(wind, _pulse(f, hit - 1.0, 1.0))                        # le braccia si caricano un fotogramma prima dell'impatto
    for side in 'LR':
        # il piede si alza e va un poco avanti, poi scende di colpo sul punto di riposo
        targets[side] = feet[side] + Vector((0, -FOOT_FORWARD*lifts[side], FOOT_LIFT*lifts[side]))
    settle = 1.0 if f >= 14 else 0.0                                        # dal fotogramma 14: posa arrabbiata tenuta
    breathe = 0.5 + 0.5*math.sin((f - 14)*0.9) if f >= 14 else 0.0
    lean = 14.0 - 12.0*wind + 10.0*impact + 2.0*breathe*settle              # in avanti ad ogni colpo, indietro quando si carica
    drop = 0.045*impact
    P['hips'].location = (0.015*math.sin(f*1.7)*(1 - settle), -drop, 0)
    shake = math.sin(f*2.4)*(1 - settle)                                     # si scuote tutta mentre sbatte i piedi
    # la testa compensa il busto: una testa chibi china dal punto di vista alto nasconde il viso
    _torso((2, 0, 4*shake), (lean*0.5, 0, 0), (lean*0.5, 0, 0), head_x=-lean + 6 + 3*impact, head_z=5*shake, yaw=6*shake)
    P['thigh.L'].rotation_euler = (R(-2), 0, R(1)); P['thigh.R'].rotation_euler = (R(-2), 0, R(-1))
    P['shin.L'].rotation_euler = (R(6), 0, 0); P['shin.R'].rotation_euler = (R(6), 0, 0)
    pin_feet(targets)
    for side in 'LR':
        a = RAGE_ARM[side]
        pose = _mix(_mix(a['stand'], a['wind'], wind), a['slam'], impact) if not settle else _mix(a['slam'], a['stand'], min(1.0, (f - 14)/2.0))
        _arm(side, pose)
    hair_flow(t*RAGE_FRAMES/8.0, pitch=6 + 14*impact, swing=2.5 + 2*impact, side=2, lag=0.8, drag=(10*impact - 4*wind, 0))


CLASS_EXTRA_GROUPS.append(('rage', class_rage, RAGE_FRAMES, RAGE_FPS, False))


RAGE_IDLE_FRAMES, RAGE_IDLE_FPS = 12, 8


def class_rage_idle(t):
    """resta a guardare il ragazzo arrabbiata (partendo dalla posa finale di `rage`): braccia tese in basso, busto in avanti, respiro lento, la testa
    segue appena il ragazzo, la chioma ondeggia; i piedi restano a terra. In loop."""
    P = pb(); f = (t/(2*math.pi) % 1.0)*RAGE_IDLE_FRAMES; ph = 2*math.pi*f/RAGE_IDLE_FRAMES
    global FACE_MODE
    FACE_MODE = 'angry'
    feet = _feet(); targets = {s_: feet[s_].copy() for s_ in 'LR'}
    breathe = 0.5 - 0.5*math.cos(ph)
    lean = 14.0 + 2.0*breathe
    P['hips'].location = (0.004*math.sin(ph), -0.004*breathe, 0)
    _torso((2, 0, 0), (lean*0.5, 0, 0), (lean*0.5, 0, 0), head_x=-lean + 6, head_z=3*math.sin(ph*1.0 + 0.6), yaw=0)
    P['thigh.L'].rotation_euler = (R(-2), 0, R(1)); P['thigh.R'].rotation_euler = (R(-2), 0, R(-1))
    P['shin.L'].rotation_euler = (R(6), 0, 0); P['shin.R'].rotation_euler = (R(6), 0, 0)
    pin_feet(targets)
    for side in 'LR':
        _arm(side, RAGE_ARM[side]['stand'])
    hair_flow(ph + 1.0, pitch=6, swing=2.0, side=1.5, lag=0.8, drag=(0, 0))


CLASS_EXTRA_GROUPS.append(('rage_idle', class_rage_idle, RAGE_IDLE_FRAMES, RAGE_IDLE_FPS, True))


# ---------- reazione al cuoricino del ragazzo (boss vincente) ----------
# Da diva che sa di aver vinto: con il dorso della mano destra solleva i capelli verso l'alto, gira la testa dalla parte opposta alla mano
# (verso la sua sinistra), occhi chiusi e sorriso. Lenta e consapevole, niente rossore. Il gesto parte nel momento in cui il cuoricino la colpisce;
# dopo la posa da diva (fotogrammi 4-8) si volta di nuovo verso di lui e riapre gli occhi (8-14), cosi' la camminata che segue parte da una posa neutra.
REACT_FRAMES, REACT_FPS = 16, 10
ARM_R_FLIP = (-18, 0, 128, -8, 0, 104)     # braccio destro alto: il dorso della mano solleva la chioma
_REACT_ARM_R = [(0, ARM_R['hair']), (4, ARM_R_FLIP), (8, ARM_R_FLIP), (14, ARM_R['hair']), (15, ARM_R['hair'])]            # il gesto parte dal primo fotogramma: il cuoricino l'ha appena colpita
_REACT_ARM_L = [(0, ARM_L['glute_up']), (5, ARM_L['hip']), (8, ARM_L['hip']), (14, ARM_L['glute_up']), (15, ARM_L['glute_up'])]
_REACT_TURN = [(0, 0.0), (4, 34.0), (8, 38.0), (14, 0.0), (15, 0.0)]        # rotazione della testa (Y): il segno positivo, con lei che guarda a sinistra, mostra il viso
_REACT_CHIN = [(0, -2.0), (5, -8.0), (8, -9.0), (14, -2.0), (15, -2.0)]      # testa in su: il mento si alza
_REACT_TILT = [(0, 0.0), (5, 7.0), (8, 8.0), (14, 0.0), (15, 0.0)]          # inclinazione verso la spalla della mano


def class_react(t):
    P = pb(); f = (t/(2*math.pi) % 1.0)*REACT_FRAMES
    global FACE_MODE
    FACE_MODE = 'closed' if 1.5 <= f <= 10.5 else None       # gli occhi si riaprono quando si volta di nuovo verso di lui
    feet = _feet()
    lift = _keys([(0, 0.0), (4, 1.0), (8, 1.0), (14, 0.0), (15, 0.0)], f)                     # quanto e' avanzata la posa da diva
    P['hips'].location = (0.03*lift, -0.004, 0)
    _torso((2, 0, -6*lift), (1, 0, 7*lift), (1 - 1.5*lift, 0, 3*lift), head_x=_keys(_REACT_CHIN, f), head_z=_keys(_REACT_TILT, f))
    P['head'].rotation_euler = (P['head'].rotation_euler.x, R(_keys(_REACT_TURN, f)), P['head'].rotation_euler.z)
    P['thigh.L'].rotation_euler = (R(-1), 0, 0); P['thigh.R'].rotation_euler = (R(-5), 0, R(2))
    P['shin.L'].rotation_euler = (R(2), 0, 0); P['shin.R'].rotation_euler = (R(8), 0, 0)
    pin_feet(feet)
    _arm('R', _keys(_REACT_ARM_R, f)); _arm('L', _keys(_REACT_ARM_L, f))
    flip = _pulse(f, 3.0, 3.0)                                            # la chioma sale con il braccio e ricade piano
    hair_flow(t*REACT_FRAMES/8.0, pitch=6 + 22*lift, swing=2.0 + 3*flip, side=2.5, lag=0.8, drag=(14*flip, 8*lift))


CLASS_EXTRA_GROUPS.append(('react', class_react, REACT_FRAMES, REACT_FPS, False))


# ---------- bacio al ragazzo (boss vincente) ----------
# Lei lo ha conquistato: si avvicina, gli prende il mento con la mano sinistra (quella vicina alla camera quando guarda a sinistra), lo tira a se'
# (il braccio si piega e il busto si china) e lo bacia sulla bocca; appena le labbra si toccano (fotogramma KISSWIN_CONTACT) alza la gamba
# sinistra piegata all'indietro di 90 gradi. Occhi chiusi. Gli ultimi fotogrammi si sciolgono nella posa `hand_ready` (camminata mano nella mano).
KISSWIN_FRAMES, KISSWIN_FPS = 24, 10
KISSWIN_CONTACT = 9
KISSWIN_RELEASE = 16
ARM_L_REACH = (-112, 0, -10, -22, 0, 0)       # braccio sinistro alto e avanti: la mano arriva al mento di lui
ARM_L_PULL = (-100, 0, -10, -52, 0, 0)        # il gomito si piega: gli tira il mento verso di se'
ARM_R_SHOULDER = (-62, 0, 32, -72, 0, 0)      # destro avanti e in alto, la mano sulla spalla di lui
_KW_ARM_L = [(0, ARM_L['glute_up']), (5, ARM_L_REACH), (9, ARM_L_PULL), (23, ARM_L_PULL)]
_KW_ARM_R = [(0, ARM_R['hair']), (6, ARM_R_SHOULDER), (23, ARM_R_SHOULDER)]
_KW_LEAN = [(0, 0.0), (9, 1.0), (23, 1.0)]
_KW_LEG = [(0, 0.0), (9, 0.0), (12, 1.0), (23, 1.0)]


def blend_poses(fn_a, fn_b, w):
    """posa intermedia tra due pose (osso per osso, rotazioni e posizioni): transizione morbida tra due gruppi"""
    P = pb()
    def snap(fn):
        clear_pose(); fn()
        return {b.name: (tuple(b.rotation_euler), tuple(b.location)) for b in P}
    A = snap(fn_a); B_ = snap(fn_b)
    clear_pose()
    for b in P:
        (ra, la), (rb, lb) = A[b.name], B_[b.name]
        b.rotation_euler = tuple(x + (y - x)*w for x, y in zip(ra, rb)); b.location = tuple(x + (y - x)*w for x, y in zip(la, lb))


def _kiss_win_pose(f):
    P = pb()
    global FACE_MODE
    FACE_MODE = 'closed' if f >= KISSWIN_CONTACT - 3 else None
    feet = _feet(); targets = {s: feet[s].copy() for s in 'LR'}
    lean = _keys(_KW_LEAN, f); leg = _keys(_KW_LEG, f)
    sway = math.sin(2*math.pi*f/KISSWIN_FRAMES*2)*0.5
    P['hips'].location = (0.02*lean, -0.004, 0)
    _torso((2, 0, 0), (7*lean, 0, 0), (6*lean, 0, 0), head_x=-13*lean + 3, head_z=0)
    P['thigh.L'].rotation_euler = (R(-1), 0, 0); P['thigh.R'].rotation_euler = (R(-3), 0, R(2))
    P['shin.L'].rotation_euler = (R(2), 0, 0); P['shin.R'].rotation_euler = (R(4), 0, 0)
    # il piede sinistro sale e va indietro (il rig guarda verso -y): coscia indietro, stinco piegato a 90 gradi
    targets['L'] = feet['L'] + Vector((0, 0.30*leg, 0.32*leg + 0.015*sway*leg))
    pin_feet(targets)
    _arm('L', _keys(_KW_ARM_L, f)); _arm('R', _keys(_KW_ARM_R, f))
    hair_flow(f*2*math.pi/8.0, pitch=6 + 4*lean, swing=2.5, side=2.0, lag=0.8, drag=(2*lean, 3*lean))


HAND_READY_FRAMES, HAND_READY_FPS = 8, 7
ARM_R_REACH = (26, 0, 14, -8, 0, 0)        # destro un poco indietro e in basso, la mano aperta verso di lui (e' alla sua destra quando guarda a destra-giu')
ARM_R_HOLD = (52, 0, 12, -8, 0, 0)         # destro all'indietro e sollevato: tiene per mano il ragazzo che la segue
HAND_TAKE_FRAMES, HAND_TAKE_FPS = 8, 10


def class_hand_ready(t):
    """in piedi con il braccio sinistro teso all'indietro a tenere la mano di lui: posa di arrivo del bacio e di partenza della camminata"""
    global FACE_MODE
    FACE_MODE = None
    _queen(t, sway=0.5, arms=False)
    _arm('R', ARM_R_REACH); _arm('L', ARM_L['glute_up'])


def class_kiss_win(t):
    f = (t/(2*math.pi) % 1.0)*KISSWIN_FRAMES
    if f <= KISSWIN_RELEASE:
        _kiss_win_pose(f)
    else:
        w = _smooth((f - KISSWIN_RELEASE)/(KISSWIN_FRAMES - 1 - KISSWIN_RELEASE))
        blend_poses(lambda: _kiss_win_pose(KISSWIN_RELEASE), lambda: class_hand_ready(0.0), w)
        global FACE_MODE
        FACE_MODE = 'closed' if w < 0.4 else None


CLASS_EXTRA_GROUPS.append(('kiss_win', class_kiss_win, KISSWIN_FRAMES, KISSWIN_FPS, False))


# ---------- camminata mano nella mano (boss vincente) ----------
# Lei apre la strada con la camminata da passerella di sempre e il braccio destro teso all'indietro: tiene per mano il ragazzo che la segue (a destra-giu' lui
# le sta alla destra). La sinistra continua a scivolare sul gluteo, come nella camminata normale.
def class_walk_hand(t):
    class_walk(t)
    s = math.sin(t)
    global FACE_MODE
    FACE_MODE = None
    _arm('R', _mix(ARM_R_HOLD, (58, 0, 10, -8, 0, 0), 0.5 + 0.5*s))


CLASS_EXTRA_GROUPS.append(('walk_hand', class_walk_hand, class_walk_frames, class_walk_fps, True))
CLASS_EXTRA_GROUPS.append(('hand_ready', class_hand_ready, HAND_READY_FRAMES, HAND_READY_FPS, True))

def class_hand_take(t):
    """lei prende la mano del ragazzo: il braccio destro, aperto all'indietro in basso, la afferra (fotogramma 3) e la solleva portandola con se' nella posa
    della camminata. Una volta sola; segue walk_hand."""
    f = (t/(2*math.pi) % 1.0)*HAND_TAKE_FRAMES
    global FACE_MODE
    FACE_MODE = None
    _queen(0.0, sway=0.5, arms=False)
    _arm('R', _keys([(0, ARM_R_REACH), (3, ARM_R_REACH), (7, ARM_R_HOLD)], f)); _arm('L', ARM_L['glute_up'])
    P = pb(); P['chest'].rotation_euler = (P['chest'].rotation_euler.x, P['chest'].rotation_euler.y, R(-3*_pulse(f, 3.0, 4.0)))


CLASS_EXTRA_GROUPS.append(('hand_take', class_hand_take, HAND_TAKE_FRAMES, HAND_TAKE_FPS, False))



# ---------- stupore (boss perdente, prima del bacio) ----------
SHOCK_FRAMES, SHOCK_FPS = 12, 8
# Mani alle tempie, gomiti larghi: si prende la testa tra le mani (come 'hair' su entrambi i lati). Scartate: mani alle guance e alla bocca (davanti
# coprivano bocca e occhi, o restavano sul petto: il viso, che porta lo stupore, non si leggeva).
SHOCK_ARM = {'R': (-10, 0, 108, 0, 0, 90), 'L': (-10, 0, -108, 0, 0, -90)}


def class_shock_idle(t):
    """incredula e sconvolta: mani alle guance e alla bocca, busto appena indietro con il mento in su, gambe tese; tremito di spalle, mani e testa
    (tre oscillazioni per ciclo), respiro corto; viso con sopracciglia alte e bocca a 'O'. In loop."""
    P = pb(); f = (t/(2*math.pi) % 1.0)*SHOCK_FRAMES; ph = 2*math.pi*f/SHOCK_FRAMES
    global FACE_MODE
    FACE_MODE = 'shock'
    feet = _feet(); targets = {s_: feet[s_].copy() for s_ in 'LR'}
    shiver = math.sin(ph*3); gasp = 0.5 - 0.5*math.cos(ph)
    P['hips'].location = (0.004*shiver, 0, 0)
    _torso((2, 0, 0), (-3 - 1.0*gasp, 0, 1.2*shiver), (-3 - 1.0*gasp, 0, -1.2*shiver), head_x=4 + 1.0*gasp, head_z=2.5*math.sin(ph*3 + 0.8), yaw=0)
    P['thigh.L'].rotation_euler = (R(-2), 0, R(1)); P['thigh.R'].rotation_euler = (R(-2), 0, R(-1))
    P['shin.L'].rotation_euler = (R(6), 0, 0); P['shin.R'].rotation_euler = (R(6), 0, 0)
    pin_feet(targets)
    for side in 'LR':
        pose = list(SHOCK_ARM[side]); pose[3] += 2.5*math.sin(ph*3 + 1.6); pose[0] += 2.0*gasp
        _arm(side, tuple(pose))
    hair_flow(ph*1.0 + 0.5, pitch=4, swing=1.5, side=1.5, lag=0.8, drag=(-2*gasp, 0))


CLASS_EXTRA_GROUPS.append(('shock_idle', class_shock_idle, SHOCK_FRAMES, SHOCK_FPS, True))


# ---------- espressioni: pochi pixel dopo il timbro degli occhi ----------
if '_boss_reset_base' not in globals():      # una sola volta: ricaricare il file non deve far chiamare la funzione a se stessa
    _boss_reset_base = globals().get('class_pose_reset')


def class_pose_reset():
    """prima di ogni posa di ogni gruppo: espressione neutra (la posa che ne vuole una la imposta dopo)"""
    global FACE_MODE
    FACE_MODE = None
    if _boss_reset_base: _boss_reset_base()


def _is_skin(rgb, alpha, x, y):
    r, g, b = rgb[y, x]
    return alpha[y, x] > 0 and r > g*1.1 and g > r*.5 and b < r*.75


def _paint(rgb, alpha, x, y, colour, size):
    if 0 <= x < size and 0 <= y < size and _is_skin(rgb, alpha, x, y):
        rgb[y, x] = colour


def _skin_near(rgb, alpha, x, y, size):
    """colore di pelle piu' vicino sotto o sopra l'occhio (per cancellarne la riga)"""
    for dy in (1, 2, -1, -2, 3):
        yy = y + dy
        if 0 <= yy < size and _is_skin(rgb, alpha, x, yy): return rgb[yy, x].copy()
    return None


def apply_closed_smile(rgb, alpha, stamps, size):
    """FACE_MODE 'closed': occhi chiusi e sorridenti. L'occhio timbrato (due o tre righe) diventa una sola riga scura al centro, con le righe
    sopra e sotto riempite di pelle; la bocca rossa guadagna un pixel per lato, un pixel piu' in alto (sorriso)"""
    dark = EYE['D']
    for st in stamps:
        x0, y0, w = st['x'], st['y'], st['width']
        for x in range(x0, x0 + w):
            skin = _skin_near(rgb, alpha, x, y0 + 2, size)
            for y in (y0, y0 + 2):
                if skin is not None and 0 <= y < size and alpha[y, x] > 0: rgb[y, x] = skin
            if 0 <= y0 + 1 < size and alpha[y0 + 1, x] > 0: rgb[y0 + 1, x] = dark
    mouth = hx8('#c25a4a')
    ys, xs = np.nonzero((np.abs(rgb - mouth).sum(axis=2) < 0.02) & (alpha > 0))
    if len(xs):
        y = int(ys.max())
        left, right = int(xs.min()), int(xs.max())
        for x in (left - 1, right + 1):
            _paint(rgb, alpha, x, y - 1, mouth, size)


def apply_shock(rgb, alpha, stamps, size):
    """FACE_MODE 'shock': sopracciglia alte (una riga scura due pixel sopra l'occhio, dritta) e bocca aperta a 'O': i pixel della bocca diventano
    scuri e la riga sotto si scurisce (2x2 circa)"""
    dark = EYE['D']
    for st in stamps:
        x0, y0, w = st['x'], st['y'], st['width']
        for x in range(x0, x0 + w):
            _paint(rgb, alpha, x, y0 - 2, dark, size)
    mouth = hx8('#c25a4a')
    ys, xs = np.nonzero((np.abs(rgb - mouth).sum(axis=2) < 0.02) & (alpha > 0))
    for y, x in zip(ys, xs):
        rgb[y, x] = dark
    if len(xs):
        y = int(ys.max())
        for x in range(int(xs.min()), int(xs.max()) + 1):
            _paint(rgb, alpha, x, y + 1, dark, size)


def apply_expression(rgb, alpha, stamps, size):
    """FACE_MODE 'angry': la palpebra superiore dell'occhio e' scura (sguardo di ghiaccio) e il sopracciglio scende verso il naso"""
    if FACE_MODE == 'closed' and stamps:
        apply_closed_smile(rgb, alpha, stamps, size)
        return
    if FACE_MODE == 'shock' and stamps:
        apply_shock(rgb, alpha, stamps, size)
        return
    if FACE_MODE != 'angry' or not stamps: return
    dark = EYE['D']
    ordered = sorted(stamps, key=lambda s: s['x'])
    for k, st in enumerate(ordered):
        x0, y0, w = st['x'], st['y'], st['width']
        for x in range(x0, x0 + w):                                   # palpebra: la riga alta dell'occhio (con il riflesso) diventa scura
            if 0 <= x < size and 0 <= y0 < size and alpha[y0, x] > 0: rgb[y0, x] = dark
        inner = 1 if (len(ordered) == 2 and k == 0) else (-1 if len(ordered) == 2 else 0)   # verso il naso: a destra per l'occhio sinistro
        for i in range(w + (1 if inner else 0)):
            x = x0 + i if inner >= 0 else x0 - 1 + i
            _paint(rgb, alpha, x, y0 - 1, dark, size)
        if inner:                                                      # il lato esterno del sopracciglio sta un pixel piu' in alto
            _paint(rgb, alpha, x0 - 1 if inner > 0 else x0 + w, y0 - 2, dark, size)


def install_expressions():
    """avvolge stamp_face (l'ultima versione, dopo quella di nemica_pipeline.py): da chiamare dopo aver caricato classi_pipeline.py"""
    global stamp_face, _stamp_face_expr_base
    if globals().get('_stamp_face_expr_base') is None:
        _stamp_face_expr_base = stamp_face
        def stamp_face(rgb, alpha, cam, size):
            stamps = _stamp_face_expr_base(rgb, alpha, cam, size)
            apply_expression(rgb, alpha, stamps, size)
            return stamps
        globals()['stamp_face'] = stamp_face
