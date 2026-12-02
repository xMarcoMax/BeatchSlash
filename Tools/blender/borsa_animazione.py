"""
Gesto della Borsa di Conchiglie (ricetta per abilita_animazione.py) - da eseguire dopo di esso.

La protagonista regge il sacco davanti alla pancia con la mano sinistra (per il collo, bocca in su). Con la destra lo raggiunge (0), infila la
mano dentro (1) e la ritira piena, portandola verso il petto per prendere slancio (2); poi la lancia di rovescio, dal petto verso l'esterno:
al fotogramma 3 (SHELLS_KEY_FRAME) il braccio e' teso del tutto e le conchiglie partono, nei fotogrammi 4-5 il braccio disteso prosegue verso destra, poi
rientra (6-7). Gli angoli del braccio destro e della mano sinistra sono stati trovati con point_follow_search.py (bocca del sacco per i fotogrammi
0-1, punti scelti per gli altri), vedi Docs/BLENDER.md, sezione 21. Angoli in gradi, rotation_euler XYZ; upper_arm X negativo = braccio in avanti.
"""
SHELLS_KEY_FRAME = 3
_UA, _FA, _UL, _FL = "upper_arm.R", "forearm.R", "upper_arm.L", "forearm.L"
SHELLS = Gesture(
    "shells",
    keys=[
        {_UA: (-70, -34, 29), _FA: (-92, 0, 0), _UL: (-34, 38, -23), _FL: (-84, 0, 0), "spine": (5, 0, 0), "head": (-2, 0, 0)},
        {_UA: (-60, -40, 30), _FA: (-75, 0, 0), _UL: (-34, 38, -23), _FL: (-84, 0, 0), "spine": (9, 0, 0), "chest": (0, -8, 0), "head": (-4, 0, 0)},
        {_UA: (-63, -46, 17), _FA: (-67, 0, 0), _UL: (-34, 38, -23), _FL: (-84, 0, 0), "spine": (1, 0, 0), "chest": (0, -3, 0), "head": (0, 0, 0)},
        {_UA: (-50, 26, 26), _FA: (0, 0, 0), _UL: (-34, 38, -23), _FL: (-84, 0, 0), "spine": (-8, 0, 0), "chest": (0, 6, 0), "head": (3, 0, 0)},
        {_UA: (-49, 91, 11), _FA: (0, 0, 0), _UL: (-34, 38, -23), _FL: (-84, 0, 0), "spine": (-10, 0, 0), "chest": (0, 8, 0), "head": (4, 0, 0)},
        {_UA: (-46, 121, 26), _FA: (0, 0, 0), _UL: (-34, 38, -23), _FL: (-84, 0, 0), "spine": (-6, 0, 0), "chest": (0, 5, 0), "head": (2, 0, 0)},
        {_UA: (-46, 121, 26), _FA: (0, 0, 0), _UL: (-34, 38, -23), _FL: (-84, 0, 0), "spine": (-2, 0, 0), "chest": (0, 2, 0), "head": (0, 0, 0)},
        {_UA: (-46, 121, 26), _FA: (0, 0, 0), _UL: (-34, 38, -23), _FL: (-84, 0, 0), "spine": (0, 0, 0), "chest": (0, 0, 0), "head": (0, 0, 0)},
    ],
    back=[0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.3, 0.8],
    props=("ShellBag",),
)
