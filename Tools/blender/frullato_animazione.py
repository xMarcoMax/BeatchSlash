"""Ricetta del gesto e del bicchiere, usando Gesture e make_bucket della pipeline condivisa."""

SMOOTHIE_CUP = dict(
    name="Smoothie", bone="hand.R", axis="w", sign=-1.0, grip_at=0.07,
    offset=(0.0, -0.07, 0.0), r_bottom=0.045, r_top=0.075, height=0.17,
    rim_r=0.08, rim_h=0.016, handle_r=0.0,
    body_hex=("#a7144d", "#e43b70", "#ff82a0", "#ffc5d1"),
    handle_hex=("#c88c7a", "#f4cdb0", "#fff0d9", "#ffffff"),
    sand_hex=("#c88c7a", "#f4cdb0", "#fff0d9", "#ffffff"),
)

_UA, _FA = "upper_arm.R", "forearm.R"
SMOOTHIE = Gesture(
    "restore",
    keys=[
        {_UA: (-30, 0, 10), _FA: (-45, 0, 0), "head": (0, 0, 0)},
        {_UA: (-60, -5, 20), _FA: (-85, 0, -15), "head": (-4, 0, 0)},
        {_UA: (-90, -10, 30), _FA: (-110, 0, -30), "head": (-8, 0, 0)},
        {_UA: (-90, -10, 30), _FA: (-110, 0, -30), "head": (-12, 0, 0)},
        {_UA: (-90, -10, 30), _FA: (-110, 0, -30), "head": (-12, 0, 0)},
        {_UA: (-80, -8, 25), _FA: (-100, 0, -25), "head": (-5, 0, 0)},
        {_UA: (-55, -5, 15), _FA: (-70, 0, -10), "head": (0, 0, 0)},
        {_UA: (-20, 0, 8), _FA: (-30, 0, 0), "head": (0, 0, 0)},
    ],
    back=[0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.3, 0.8],
    props=("Smoothie",),
)
