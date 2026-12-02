"""
Gesto del Fischietto da Bagnino (ricetta per abilita_animazione.py) - da eseguire dopo di esso.

La mano destra porta il fischietto alla bocca mentre inspira con la testa indietro (0-2), poi fischia con la testa in avanti che trema (3-5, il
fotogramma 3 e' quello in cui parte l'effetto: WHISTLE_KEY_FRAME) e riabbassa il braccio (6-7). Angoli in gradi, rotation_euler XYZ;
upper_arm.R X negativo = braccio in avanti. Il bersaglio del polso alla bocca e' stato trovato con arm_search.py.
"""
WHISTLE_KEY_FRAME = 3
# osso: (x, y, z) per fotogramma
_UA, _FA = "upper_arm.R", "forearm.R"
_AT_MOUTH = {_UA: (-90, -10, 30), _FA: (-110, 0, -30)}
# head: X positivo = testa in avanti/giu', Y = torsione. Prima inspira (testa indietro mentre la mano sale), poi al fischio la testa va in
# avanti verso il fischietto e trema un poco per lo sforzo (3-5), poi si rilassa.
WHISTLE = Gesture(
    "whistle",
    keys=[
        {_UA: (-30, 0, 10), _FA: (-45, 0, 0), "head": (0, 0, 0), "spine": (0, 0, 0)},
        {_UA: (-60, -5, 20), _FA: (-85, 0, -15), "head": (-6, 0, 0), "spine": (-3, 0, 0)},
        dict(_AT_MOUTH, head=(-10, 0, 0), spine=(-5, 0, 0)),
        dict(_AT_MOUTH, head=(7, 3, 0), spine=(4, 0, 0)),
        dict(_AT_MOUTH, head=(10, -3, 0), spine=(5, 0, 0)),
        dict(_AT_MOUTH, head=(7, 3, 0), spine=(4, 0, 0)),
        {_UA: (-55, -5, 15), _FA: (-70, 0, -10), "head": (3, 0, 0), "spine": (2, 0, 0)},
        {_UA: (-20, 0, 8), _FA: (-30, 0, 0), "head": (0, 0, 0), "spine": (0, 0, 0)},
    ],
    back=[0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.3, 0.8],
    props=("Whistle",),
)
