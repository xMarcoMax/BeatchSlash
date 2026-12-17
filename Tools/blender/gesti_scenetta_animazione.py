"""
Gesti della protagonista per la scenetta introduttiva (ricette per abilita_animazione.py) - da eseguire dopo di esso, in personaggio.blend.

SURPRISE  sorpresa: sobbalzo all'indietro, le braccia si alzano ai lati della testa, poi rientrano.
SHOO      cenno di andarsene: braccio destro alzato di lato, la mano ondeggia (3 mezze oscillazioni), mano sinistra al fianco.
POINT     indicare: il braccio destro si tende in avanti verso il bersaglio con l'indice (prop IndexFinger) e resta teso.
TOSS      palla di sabbia: lancio in aria dal basso (rilascio al fotogramma TOSS_RELEASE), la guarda salire e scendere, la riprende
          (TOSS_CATCH) e la lancia in avanti dall'alto (rilascio al fotogramma TOSS_THROW, stesso gesto del lancio di gioco).
La palla non e' nel render (esce dalla cella): la disegna il gioco ai fotogrammi indicati.
Angoli in gradi, rotation_euler XYZ; upper_arm X negativo = braccio in avanti, Z = abduzione (destro positivo).
"""
import math

_REST = {"upper_arm.R": (-5, 0, 8), "forearm.R": (-15, 0, 0), "upper_arm.L": (-5, 0, -8), "forearm.L": (-15, 0, 0)}


def _smooth(x):
    x = min(max(x, 0.0), 1.0)
    return x * x * (3 - 2 * x)


def _mix(a, b, k):
    return {bone: tuple(x + (y - x) * k for x, y in zip(a[bone], b[bone])) for bone in a}


# ---- sorpresa -------------------------------------------------------------------------------------------------------------------
_SURP_UP = {"upper_arm.R": (-12, 0, 128), "forearm.R": (-10, 0, 22), "upper_arm.L": (-12, 0, -128), "forearm.L": (-10, 0, -22),
            "spine": (-6, 0, 0), "chest": (-3, 0, 0), "head": (-9, 0, 0)}
_SURP_REST = dict(_REST, spine=(2, 0, 0), chest=(1, 0, 0), head=(0, 0, 0))
SURPRISE_FRAMES = 12


def _surprise_keys():
    out = []
    for i in range(SURPRISE_FRAMES):
        k = _smooth(i / 2.0) if i <= 2 else (1.0 if i <= 7 else 1.0 - _smooth((i - 7) / 4.0))
        pose = _mix(_SURP_REST, _SURP_UP, k)
        if 3 <= i <= 7:                       # tremito leggero mentre resta sorpresa
            t = (i - 3) * math.pi
            pose["upper_arm.R"] = (pose["upper_arm.R"][0], 0, pose["upper_arm.R"][2] + 3 * math.cos(t))
            pose["upper_arm.L"] = (pose["upper_arm.L"][0], 0, pose["upper_arm.L"][2] - 3 * math.cos(t))
        out.append(pose)
    return out


SURPRISE = Gesture("surprise", keys=_surprise_keys())
SURPRISE_FPS = 12

# ---- cenno di andarsene --------------------------------------------------------------------------------------------------------
SHOO_FRAMES = 12


def _shoo_keys():
    out = []
    for i in range(SHOO_FRAMES):
        raise_k = _smooth(i / 2.0) if i <= 8 else 1.0 - _smooth((i - 8) / 3.0)
        wave = math.sin((i - 2) * math.pi * 0.9) if 2 <= i <= 8 else 0.0     # tre mezze oscillazioni
        up = {"upper_arm.R": (-12, 0, 125), "forearm.R": (-15, 0, 45 + 25 * wave), "upper_arm.L": (-3, 0, -12), "forearm.L": (-85, 0, 0),
              "head": (0, 3 * wave, 0), "spine": (2, 0, 0), "chest": (1, 0, 0)}
        rest = dict(_REST, head=(0, 0, 0), spine=(2, 0, 0), chest=(1, 0, 0))
        out.append(_mix(rest, up, raise_k))
    return out


SHOO = Gesture("shoo", keys=_shoo_keys())
SHOO_FPS = 12

# ---- indicare -------------------------------------------------------------------------------------------------------------------
POINT_FRAMES = 10


def _point_keys():
    out = []
    reach = {"upper_arm.R": (-90, 0, 12), "forearm.R": (-3, 0, 0), "hand.R": (0, 0, 0), "upper_arm.L": (3, 0, -10), "forearm.L": (-30, 0, 0),
             "spine": (3, 0, 0), "chest": (1, 0, 0), "head": (2, 0, 0)}
    rest = dict(_REST, **{"hand.R": (0, 0, 0), "spine": (2, 0, 0), "chest": (1, 0, 0), "head": (0, 0, 0)})
    for i in range(POINT_FRAMES):
        k = _smooth(i / 3.0)
        pose = _mix(rest, reach, k)
        if i > 3:                              # braccio fermo che galleggia appena
            s = math.sin((i - 3) * 1.3)
            pose["upper_arm.R"] = (-90 + 2 * s, 0, 12)
            pose["head"] = (2 + 0.8 * s, 0, 0)
        out.append(pose)
    return out


POINT = Gesture("point", keys=_point_keys(), props=("IndexFinger",))
POINT_FPS = 12

# ---- palla di sabbia in aria e lancio -----------------------------------------------------------------------------------------
TOSS_RELEASE, TOSS_CATCH, TOSS_THROW = 5, 10, 15      # fotogrammi di rilascio, ripresa e lancio
# (uaR X, uaR Z, faR X, uaL X, chest Y, spine X, head X): stessa forma di KEYS del lancio di gioco
_TOSS = [
    (10, 15, -30, -5, 0, 3, 2),        # 0 la palla in mano, braccio lungo il fianco
    (10, 18, -35, -5, 0, 4, 4),        # 1 carica
    (-5, 50, -25, -5, 0, 1, -2),       # 2 il braccio sale di lato
    (-10, 90, -15, -5, 0, -2, -8),     # 3 sale
    (-12, 115, -10, -5, 0, -4, -12),   # 4 quasi in alto
    (-12, 128, -5, -5, 0, -5, -15),    # 5 rilascio: braccio in alto, testa indietro
    (-12, 130, -5, -5, 0, -5, -16),    # 6 guarda la palla salire
    (-12, 125, -8, -5, 0, -4, -15),    # 7 la palla scende
    (-12, 105, -20, -5, 0, -2, -10),   # 8 si prepara a riprenderla
    (-15, 70, -40, -5, 0, 0, -4),      # 9 mano che scende
    (-20, 35, -50, -5, 0, 2, 2),       # 10 ripresa
    (-5, 12, -20, -5, 0, 3, 2),        # 11 palla in mano, pronta
]


def _throw_row(p):
    i = min(int(p), len(KEYS) - 2); f = p - i
    return [a + (b - a) * f for a, b in zip(KEYS[i], KEYS[i + 1])]


def _toss_pose(row, spine_head=True):
    uar_x, uar_z, far_x, ual_x, tw, sp, hd = row
    return {"upper_arm.R": (uar_x, 0, uar_z), "forearm.R": (far_x, 0, 0), "upper_arm.L": (ual_x, 0, -8), "forearm.L": (-30, 0, 0),
            "chest": (1, tw, 0), "spine": (sp, 0, 0), "head": (hd, -tw * 0.5, 0)}


def _toss_keys():
    out = [_toss_pose(r) for r in _TOSS]
    out += [_toss_pose(_throw_row(min(p, 5.0))) for p in P_THROW]         # i fotogrammi 12-19 sono il lancio di gioco (rilascio al 15)
    return out


TOSS = Gesture("sand_toss", keys=_toss_keys(), back=[0.0] * 18 + [0.5, 0.9])
TOSS_FPS = 10
