"""
Gesto della crema solare (ricetta per abilita_animazione.py) - da eseguire dopo di esso, in personaggio.blend.

Di profilo verso sinistra (la chioma copre la schiena, di spalle il gesto non si vedrebbe). La mano sinistra spalma in sequenza: il braccio
destro teso in avanti (dal polso alla spalla e ritorno), collo e petto, pancia, coscia (busto piegato in avanti). Ogni tratto ha due pose di
fine corsa (A, B) fra cui la mano va avanti e indietro; fra un tratto e il successivo le pose si fondono in 3 fotogrammi. Ciclico: l'ultimo
tratto si fonde col primo. Angoli in gradi, rotation_euler XYZ; upper_arm X negativo = braccio in avanti.
La chioma compensa l'inclinazione del busto oltre quella del primo tratto (HAIR_FOLLOW), altrimenti diventa una massa orizzontale.
"""
import math

HAIR_FOLLOW = -0.55
BLEND_FRAMES = 3
_DEFAULT = {"upper_arm.R": (-20, 0, 8), "forearm.R": (-10, 0, 0), "upper_arm.L": (-10, 0, -5), "forearm.L": (-10, 0, 0),
            "hand.L": (0, 0, 0), "spine": (3, 0, 0), "chest": (1, 0, 0), "head": (8, 0, 0),
            "thigh.L": (0, 0, 0), "thigh.R": (0, 0, 0), "shin.L": (0, 0, 0), "shin.R": (0, 0, 0)}

# (nome, fotogrammi, corse, pose A, pose B)
_SEGMENTS = [
    ("braccio", 16, 2, {"upper_arm.R": (-88, 0, 12), "forearm.R": (-5, 0, 0), "upper_arm.L": (-50, 0, -5), "forearm.L": (-100, 0, 0),
                        "spine": (4, 0, 0), "head": (10, 0, 0)},
                       {"upper_arm.R": (-88, 0, 12), "forearm.R": (-5, 0, 0), "upper_arm.L": (-95, 0, -8), "forearm.L": (-15, 0, 0),
                        "spine": (4, 0, 0), "head": (10, 0, 0)}),
    ("collo e petto", 10, 2, {"upper_arm.L": (-30, 0, -10), "forearm.L": (-125, 0, 0), "head": (6, 0, 0)},
                             {"upper_arm.L": (-42, 0, -14), "forearm.L": (-142, 0, 0), "head": (2, 0, 0)}),
    ("pancia", 10, 2, {"upper_arm.L": (-8, 0, -6), "forearm.L": (-62, 0, 0)}, {"upper_arm.L": (-16, 0, -8), "forearm.L": (-80, 0, 0)}),
    ("coscia", 12, 2, {"upper_arm.R": (10, 0, 8), "upper_arm.L": (30, 0, -4), "forearm.L": (-12, 0, 0), "spine": (18, 0, 0), "chest": (5, 0, 0),
                       "head": (4, 0, 0), "thigh.L": (-16, 0, 0), "thigh.R": (-16, 0, 0), "shin.L": (24, 0, 0), "shin.R": (24, 0, 0)},
                      {"upper_arm.R": (10, 0, 8), "upper_arm.L": (44, 0, -4), "forearm.L": (-28, 0, 0), "spine": (18, 0, 0), "chest": (5, 0, 0),
                       "head": (4, 0, 0), "thigh.L": (-16, 0, 0), "thigh.R": (-16, 0, 0), "shin.L": (24, 0, 0), "shin.R": (24, 0, 0)}),
]


def _full(pose):
    return {b: tuple(pose.get(b, v)) for b, v in _DEFAULT.items()}


def _mix(a, b, k):
    return {bone: tuple(x + (y - x) * k for x, y in zip(a[bone], b[bone])) for bone in a}


def _with_hair(pose, ref_tilt):
    tilt = sum(pose[b][0] for b in ("spine", "chest", "head"))
    out = dict(pose)
    out["hair"] = (0.63 + HAIR_FOLLOW * (tilt - ref_tilt), 0, 0)
    return out


def _sunscreen_keys():
    segs = [(n, f, c, _full(a), _full(b)) for n, f, c, a, b in _SEGMENTS]
    ref_tilt = sum(segs[0][3][b][0] for b in ("spine", "chest", "head"))
    keys = []
    for si, (name, frames, strokes, a, b) in enumerate(segs):
        prev_end = segs[si - 1][3]          # fine corsa del tratto precedente (k = 0 a fine tratto)
        for f in range(frames):
            k = 0.5 - 0.5 * math.cos(2 * math.pi * strokes * f / frames)
            pose = _mix(a, b, k)
            if f < BLEND_FRAMES:
                w = (f + 1) / (BLEND_FRAMES + 1); w = w * w * (3 - 2 * w)
                pose = _mix(prev_end, pose, w)
            keys.append(_with_hair(pose, ref_tilt))
    return keys


SUNSCREEN = Gesture("sunscreen", keys=_sunscreen_keys())
SUNSCREEN_FPS = 10
