"""
Gesto della Secchiata di Sabbia (ricetta per abilita_animazione.py) - da eseguire dopo di esso.

La protagonista regge la secchia con due mani: la destra sotto il fondo, la sinistra sul bordo. Gli angoli dei due bracci sono stati
trovati con una ricerca che tiene la mano sinistra sul bordo in ogni fotogramma (Docs/BLENDER.md, sezione 21). Carica la secchia in basso
(0-1), la porta in avanti (2), la sabbia parte al fotogramma 3 (SAND_BURST_KEY_FRAME) con il polso che inclina la bocca in avanti (4-5), poi
le braccia rientrano (6-7). Il busto si piega all'indietro nella carica e in avanti al lancio. Angoli in gradi, rotation_euler XYZ;
upper_arm X negativo = braccio in avanti; hand.R X positivo = bocca della secchia in avanti.
"""
SAND_BURST_KEY_FRAME = 3
_UA, _FA, _UL, _FL, _HR = "upper_arm.R", "forearm.R", "upper_arm.L", "forearm.L", "hand.R"
SAND_BURST = Gesture(
    "sand_burst",
    keys=[
        {_UA: (27, -8, -12), _FA: (-40, 0, 0), _HR: (0, 0, 0), _UL: (-26, 9, 37), _FL: (0, 0, 0), "spine": (5, 0, 0), "head": (-2, 0, 0)},
        {_UA: (37, 6, -22), _FA: (-36, 0, 0), _HR: (0, 0, 0), _UL: (-18, 9, 37), _FL: (-1, 0, 0), "spine": (9, 0, 0), "chest": (0, -8, 0), "head": (-4, 0, 0)},
        {_UA: (-41, -25, 8), _FA: (-15, 0, 0), _HR: (0, 0, 0), _UL: (-22, -10, 39), _FL: (-81, 0, 0), "spine": (1, 0, 0), "chest": (0, -3, 0), "head": (0, 0, 0)},
        {_UA: (-75, -3, 5), _FA: (-10, 0, 0), _HR: (25, 0, 0), _UL: (-82, -6, 38), _FL: (-37, 0, 0), "spine": (-8, 0, 0), "chest": (0, 6, 0), "head": (3, 0, 0)},
        {_UA: (-95, -3, 5), _FA: (-5, 0, 0), _HR: (55, 0, 0), _UL: (-96, -12, 39), _FL: (-26, 0, 0), "spine": (-10, 0, 0), "chest": (0, 8, 0), "head": (4, 0, 0)},
        {_UA: (-90, -4, 5), _FA: (-5, 0, 0), _HR: (55, 0, 0), _UL: (-94, -15, 41), _FL: (-20, 0, 0), "spine": (-6, 0, 0), "chest": (0, 5, 0), "head": (2, 0, 0)},
        {_UA: (-55, -9, 6), _FA: (-10, 0, 0), _HR: (20, 0, 0), _UL: (-64, -12, 36), _FL: (-25, 0, 0), "spine": (-2, 0, 0), "chest": (0, 2, 0), "head": (0, 0, 0)},
        {_UA: (-26, -3, 6), _FA: (-30, 0, 0), _HR: (0, 0, 0), _UL: (-56, -4, 56), _FL: (-17, 0, 0), "spine": (0, 0, 0), "chest": (0, 0, 0), "head": (0, 0, 0)},
    ],
    back=[0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.3, 0.8],
    props=("Bucket",),
)
