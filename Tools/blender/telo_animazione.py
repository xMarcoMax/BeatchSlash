"""
Gesto del Telo Schioccante (ricetta per abilita_animazione.py) - da eseguire dopo di esso (e dopo telo_modello.py).

La protagonista tiene i due capi del telo davanti al petto e gira su se stessa di 360 gradi in 8 fotogrammi, con partenza e arresto dolci
(`spin`); le mani salgono mentre il giro accelera e il telo la segue (un effetto del gioco, Scripts/towel_whip.gd). L'effetto parte al fotogramma 3
(TOWEL_KEY_FRAME). Angoli in gradi, rotation_euler XYZ.
"""
TOWEL_KEY_FRAME = 3
_UA, _FA, _UL, _FL = "upper_arm.R", "forearm.R", "upper_arm.L", "forearm.L"
TOWEL_YAW_STEPS = [0, 30, 80, 140, 205, 270, 330, 360]
TOWEL = Gesture(
    "towel",
    keys=[
        {_UA: (-35, -22, 8), _FA: (-67, 0, 0), _UL: (-43, 28, -26), _FL: (-67, 0, 0)},
        {_UA: (-40, -19, 7), _FA: (-82, 0, 0), _UL: (-44, 21, -22), _FL: (-83, 0, 0)},
        {_UA: (-60, -12, 7), _FA: (-89, 0, 0), _UL: (-61, 8, -21), _FL: (-88, 0, 0)},
        {_UA: (-68, -10, 1), _FA: (-86, 0, 0), _UL: (-68, 4, -20), _FL: (-86, 0, 0)},
        {_UA: (-68, -10, 1), _FA: (-86, 0, 0), _UL: (-68, 4, -20), _FL: (-86, 0, 0)},
        {_UA: (-68, -10, 1), _FA: (-86, 0, 0), _UL: (-68, 4, -20), _FL: (-86, 0, 0)},
        {_UA: (-53, -14, 14), _FA: (-89, 0, 0), _UL: (-54, 12, -27), _FL: (-89, 0, 0)},
        {_UA: (-41, -24, 20), _FA: (-76, 0, 0), _UL: (-41, 24, -20), _FL: (-76, 0, 0)},
    ],
    back=[0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.3, 0.7],
    spin=TOWEL_YAW_STEPS,
)
