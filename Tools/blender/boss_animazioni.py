"""Animazioni della boss Miss Spiaggia: idle da regina, camminata da modella, carezza (attacco da vicino) e triplo bacio
(attacco da lontano). Caricato in fondo a boss_modello.py (stesso namespace: usa pb, R, pin_feet, walk_e, REST_FEET).

Pose di partenza dalla posa Regina: mano destra tra i capelli, sinistra sul fianco/gluteo. Ossa della chioma: hair, hair2, hair3.
Il busto non gira mai sul piano verticale rispetto alla testa: la testa contro-ruota, cosi' il timbro degli occhi resta stabile.
Gambe quasi tese in ogni posa (bacino al massimo 1 cm piu' in basso, ginocchia sotto i 15 gradi): sul corpo piu' lungo
un bacino basso con le ginocchia piegate sembrava uno squat.
"""
ATTACK_TIME = 1.8          # secondi del ciclo della carezza (Files/enemy_classes.csv, boss_melee)
CLASS_FLIRT_FRAMES = 12    # fotogrammi della carezza
CLASS_KISS_FRAME = 3       # fotogramma della carezza in cui parte il danno (mano sul seno)
KISS_FRAMES, KISS_FPS = 36, 10     # triplo bacio: 3,6 secondi (i tre baci, le braccia aperte, il ritorno e la pausa)
KISS_RELEASE = (5, 12, 19)         # fotogrammi dei tre cuoricini: a meta' rotazione verso destra, a meta' verso sinistra, a braccia tese
class_walk_frames, class_walk_fps = 12, 12
class_idle_frames, class_idle_fps = 12, 7
class_dead_fps = 15               # morte: 20 fotogrammi in circa 1,3 s

# Pose delle braccia: (omero X, Y, Z, avambraccio X, Y, Z) in gradi (X negativo = in avanti, Z: lato destro positivo verso l'esterno).
# Mano tra i capelli e mano sul fianco: quelle verificate della nemica base. Seno, gluteo e bocca: cercati a griglia sulla mano
# con gomito aperto (arm_search.py); gluteo sul lato esterno, perche' di fronte e di lato si legge, da dietro lo copre la chioma.
ARM_R = {'hair': (-10, 0, 100, 0, 0, 85), 'hair_up': (-10, 0, 116, 0, 0, 97), 'rest': (-6, 0, 8, -20, 0, 0),
         'mouth': (-70, 30, 45, -110, 0, 20), 'out': (-25, 0, 90, -8, 0, 0), 'wide': (-20, 0, 88, -10, 0, 0),
         'bust_r': (-50, -30, 45, -120, 0, -40), 'bust_l': (-60, 0, 30, -120, 0, 80)}
ARM_L = {'hip': (-8, 0, -42, -10, 0, 95), 'rest': (-6, 0, -8, -20, 0, 0), 'mouth': (-70, -30, -45, -110, 0, -20),
         'out': (-25, 0, -90, -8, 0, 0), 'wide': (-20, 0, -88, -10, 0, 0),
         'glute_up': (10, 40, 0, 0, 0, 60), 'glute_dn': (10, 0, 0, 0, 0, 30)}


def _mix(a, b, u):
    return tuple(x + (y - x)*u for x, y in zip(a, b))


def _smooth(u):
    return u*u*(3 - 2*u)


def _keys(keys, f):
    """interpolazione morbida tra chiavi [(fotogramma, valore)] (valore numero o tupla)"""
    for (f0, v0), (f1, v1) in zip(keys, keys[1:]):
        if f0 <= f <= f1:
            u = _smooth((f - f0)/(f1 - f0)) if f1 > f0 else 0.0
            return _mix(v0, v1, u) if isinstance(v0, tuple) else v0 + (v1 - v0)*u
    return keys[-1][1]


def _arm(side, pose):
    P = pb(); ua, fa = pose[:3], pose[3:]
    P['upper_arm.' + side].rotation_euler = tuple(R(v) for v in ua); P['forearm.' + side].rotation_euler = tuple(R(v) for v in fa)


def _feet():
    global REST_FEET
    P = pb()
    if REST_FEET is None:
        clear_pose(); bpy.context.view_layer.update()
        REST_FEET = {s: P['foot.' + s].head.copy() for s in 'LR'}
    return REST_FEET


def _torso(hips, spine, chest, head_x=0.0, head_z=0.0, yaw=0.0):
    """bacino, busto e testa: `yaw` (gradi, positivo = verso la sua sinistra) ruota busto e spalle, la testa contro-ruota"""
    P = pb()
    P['hips'].rotation_euler = (R(hips[0]), R(hips[1]), R(hips[2]))
    P['spine'].rotation_euler = (R(spine[0]), R(spine[1] + 0.4*yaw), R(spine[2]))
    P['chest'].rotation_euler = (R(chest[0]), R(chest[1] + 0.6*yaw), R(chest[2]))
    P['head'].rotation_euler = (R(head_x), R(-(hips[1] + spine[1] + chest[1] + yaw)), R(head_z))


def hair_flow(t, pitch=6.0, swing=3.0, side=2.5, lag=0.9, drag=(0.0, 0.0)):
    """chioma fluida: tre ossi in catena, ognuno in ritardo di fase rispetto al precedente e con ampiezza crescente verso le punte;
    `drag` = (avanti/indietro, di lato) in gradi aggiunti per l'inerzia del movimento del corpo"""
    P = pb()
    for i, name in enumerate(('hair', 'hair2', 'hair3')):
        a = (i + 1)*0.55; ph = t - i*lag
        P[name].rotation_euler = (R((pitch if i == 0 else 0.0) + swing*a*math.sin(ph) + drag[0]*a),
                                  0, R(side*a*math.sin(ph + 0.9) + drag[1]*a))


def class_pose_post():
    """dopo ogni posa derivata dalla base (caduta, rossore, tristezza) la chioma scorre: le ossa 2 e 3 seguono la 1 a meta' ampiezza"""
    P = pb()
    if abs(P['hair2'].rotation_euler.x) + abs(P['hair3'].rotation_euler.x) < 1e-6:
        x, y, z = P['hair'].rotation_euler
        P['hair2'].rotation_euler = (x*0.45, 0, z*0.45); P['hair3'].rotation_euler = (x*0.45, 0, z*0.45)


def _caress_arms(t, stroke=1.0):
    """braccia della posa Regina in movimento: la destra accarezza i capelli (sale e scende), la sinistra scivola sul gluteo"""
    a = 0.5 + 0.5*math.sin(t - 0.6)                                   # destra: dalla tempia verso l'alto, avanti e indietro
    b = 0.5 + 0.5*math.sin(t + 1.4)                                   # sinistra: dal fianco alla parte alta della coscia
    _arm('R', _mix(ARM_R['hair'], ARM_R['hair_up'], a*stroke))
    _arm('L', _mix(ARM_L['glute_up'], ARM_L['glute_dn'], b*stroke))


def _queen(t, sway=1.0, lean=0.0, arms=True):
    """posa Regina (base di idle e pause): peso su una gamba, bacino in fuori in S, mano destra tra i capelli, sinistra sul gluteo"""
    P = pb(); s, c = math.sin(t), math.cos(t); br = (1 - math.cos(t))/2
    feet = _feet()
    P['hips'].location = (0.03*s*sway, -0.004*c*c, 0)                       # in piedi, gambe quasi tese: niente squat
    _torso((2, 0, -6*s*sway), (1 + lean + 1.0*br, 0, 7*s*sway), (1 + 1.0*br, 0, 3*s*sway), head_x=-2, head_z=-5*s*sway + 5*math.sin(t + 0.8))
    P['thigh.L'].rotation_euler = (R(-1), 0, 0); P['thigh.R'].rotation_euler = (R(-5), 0, R(2))   # peso sulla sinistra, destra appena avanti
    P['shin.L'].rotation_euler = (R(2), 0, 0); P['shin.R'].rotation_euler = (R(8), 0, 0)
    pin_feet(feet)
    if arms: _caress_arms(t)
    hair_flow(t, pitch=6 + 3*(0.5 + 0.5*math.sin(t - 0.6)), drag=(0, 3*s))


def class_idle(t):
    _queen(t)


def class_walk(t):
    """passerella: cadenza di 2 passi al secondo; busto, spalle e testa restano fermi (le rotazioni del bacino sono compensate da spina,
    petto e testa, somma zero) e si muove solo il bacino: rotazione 8 gradi, inclinazione 4, spostamento laterale 3 cm; passo lungo e
    disteso con i piedi vicini alla linea mediana (cosce +-28 gradi, ginocchio poco alzato); mano destra che accarezza lenta i capelli,
    sinistra che scivola sul gluteo"""
    walk_e(t); P = pb(); s, c = math.sin(t), math.cos(t)
    P['hips'].rotation_euler = (R(1), R(8*s), R(-4*s))
    P['hips'].location = (0.03*s, 0.008*abs(s) - 0.012, 0)
    P['spine'].rotation_euler = (R(2), R(-4.8*s), R(2.4*s)); P['chest'].rotation_euler = (R(0), R(-3.2*s), R(1.6*s))    # somma con il bacino: zero
    P['head'].rotation_euler = (R(-2), 0, 0)
    P['thigh.L'].rotation_euler = (R(-28*s), 0, R(4)); P['thigh.R'].rotation_euler = (R(28*s), 0, R(-4))
    P['shin.L'].rotation_euler = (R(6 + 30*max(0, c)), 0, 0); P['shin.R'].rotation_euler = (R(6 + 30*max(0, -c)), 0, 0)
    P['foot.L'].rotation_euler = (R(-8*s), 0, 0); P['foot.R'].rotation_euler = (R(8*s), 0, 0)
    _caress_arms(t*0.5, stroke=0.6)
    hair_flow(t, pitch=10, swing=2.5, side=2, lag=0.8, drag=(0, 1.0*s))


def class_flirt(t):
    """carezza (attacco da vicino): mano destra sul seno che passa da un seno all'altro stringendolo, sinistra che scivola dal gluteo alla coscia"""
    P = pb(); p = (t/(2*math.pi)) % 1.0; s = math.sin(2*math.pi*p)
    feet = _feet(); k = 0.5 - 0.5*math.cos(2*math.pi*p)          # 0 = seno destro, 1 = seno sinistro
    P['hips'].location = (0.035*s, -0.008, 0)
    _torso((2, 0, -7*s), (3, 0, 8*s), (2, 0, 4*s), head_x=3, head_z=-5*s)    # leggermente in avanti, sguardo da sotto le ciglia
    P['thigh.L'].rotation_euler = (R(-1), 0, 0); P['thigh.R'].rotation_euler = (R(-10), 0, R(4))   # una gamba incrociata davanti
    P['shin.L'].rotation_euler = (R(2), 0, 0); P['shin.R'].rotation_euler = (R(14), 0, 0)
    pin_feet(feet)
    squeeze = 3*math.sin(4*math.pi*p)                                 # la mano preme il seno: piccolo movimento in avanti
    right = list(_mix(ARM_R['bust_r'], ARM_R['bust_l'], k)); right[3] += squeeze
    _arm('R', tuple(right))
    _arm('L', _mix(ARM_L['glute_up'], ARM_L['glute_dn'], 0.5 - 0.5*math.cos(2*math.pi*p + 1.0)))
    hair_flow(t, pitch=8, swing=3.5, side=3.0, drag=(2*k, 2*s))


_KISS_YAW = [(0, 0), (1, 14), (2, 22), (3, 22), (4, 8), (5, -2), (6, -16), (7, -24), (9, -24), (10, -12), (11, -6), (12, 0), (13, 12), (14, 24),
             (15, 24), (16, 12), (17, 0), (36, 0)]
# Apertura: dalla bocca alla posa aperta in 4 fotogrammi in tutti e tre i baci (il terzo, con due braccia, era un salto di 1 fotogramma)
_KISS_R = [(0, ARM_R['hair']), (2, ARM_R['mouth']), (3, ARM_R['mouth']), (5, _mix(ARM_R['mouth'], ARM_R['out'], 0.5)), (7, ARM_R['out']),
           (8, ARM_R['out']), (10, ARM_R['rest']), (14, ARM_R['rest']), (16, ARM_R['mouth']), (17, ARM_R['mouth']),
           (19, _mix(ARM_R['mouth'], ARM_R['wide'], 0.5)), (21, ARM_R['wide']), (27, ARM_R['wide']), (31, ARM_R['hair']), (36, ARM_R['hair'])]
_KISS_L = [(0, ARM_L['glute_up']), (8, ARM_L['glute_up']), (10, ARM_L['mouth']), (12, _mix(ARM_L['mouth'], ARM_L['out'], 0.5)), (14, ARM_L['out']),
           (15, ARM_L['out']), (16, ARM_L['mouth']), (17, ARM_L['mouth']), (19, _mix(ARM_L['mouth'], ARM_L['wide'], 0.5)), (21, ARM_L['wide']),
           (27, ARM_L['wide']), (31, ARM_L['glute_up']), (36, ARM_L['glute_up'])]


def class_kiss(t):
    """triplo bacio da regina: busto a sinistra, bacio largo con la destra girando a destra (braccio disteso all'esterno), poi con la
    sinistra girando a sinistra, infine due mani alla bocca e braccia aperte in avanti e all'esterno, mantenute prima di tornare alla posa
    Regina per la pausa. Cuoricini ai fotogrammi KISS_RELEASE."""
    P = pb(); f = (t/(2*math.pi) % 1.0)*KISS_FRAMES
    feet = _feet(); yaw = _keys(_KISS_YAW, f)
    lift = 0.5 - 0.5*math.cos(2*math.pi*f/30.0) if f < 30 else 0.0
    P['hips'].location = (0.02*math.sin(2*math.pi*f/KISS_FRAMES*2), -0.006, 0)
    _torso((2, 0, 0), (1 + 3*lift, 0, 0), (1 + 2*lift, 0, 0), head_x=-2, head_z=(-3*math.sin(2*math.pi*f/30.0) if f < 30 else 0.0), yaw=yaw)
    P['thigh.L'].rotation_euler = (R(-1), 0, 0); P['thigh.R'].rotation_euler = (R(-5), 0, R(2))
    P['shin.L'].rotation_euler = (R(2), 0, 0); P['shin.R'].rotation_euler = (R(8), 0, 0)
    pin_feet(feet)
    _arm('R', _keys(_KISS_R, f)); _arm('L', _keys(_KISS_L, f))
    hair_flow(t*KISS_FRAMES/8.0, pitch=7, swing=4, side=3, lag=0.8, drag=(0, -0.35*yaw))


CLASS_EXTRA_GROUPS = [('kiss', class_kiss, KISS_FRAMES, KISS_FPS, True)]
exec(open(os.path.join(BLEND_DIR, 'boss_morte.py'), encoding='utf-8').read())     # morte da diva
FLIRT_ARM_CONTOUR_MIN_SIN = 0.0        # contorno interno delle braccia in tutte le viste: i gesti sul petto e davanti al viso lo richiedono

exec(open(os.path.join(BLEND_DIR, 'boss_scenetta.py'), encoding='utf-8').read())     # scenetta di game over: rabbia, reazione, bacio
