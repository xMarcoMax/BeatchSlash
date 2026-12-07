"""Pose della protagonista nella sequenza di vittoria: esultanza (CHEER) e rimprovero (SCOLD).

Caricare dopo blender_pipeline.py, abilita_animazione.py e game-tools/scripts/blender/rig_helpers.py in personaggio.blend.
Il dito IndexFinger e' salvato nel .blend; make_index_finger() lo ricrea.
"""

# Esultanza (vista S): saltello con preparazione, stacco, volo, atterraggio e posa con il braccio destro alzato.
# Le gambe piegano a terra (accovacciata e atterraggio, bacino abbassato in prepare); l'altezza del salto la da' il gioco
# (victory_sequence.gd, CHEER_PHASES), quindi i fotogrammi in aria hanno i piedi alla quota di riposo.
# Braccio alzato: abduzione Z 128 con avambraccio appena piegato; oltre 150 la mano passa davanti al viso. Il braccio scatta in alto
# allo stacco: una posa intermedia orizzontale sembra un braccio che si allunga.
_ARM_UP = {"upper_arm.R": (-10, 0, 128), "forearm.R": (0, 0, 20)}
_ARMS_BACK = {"upper_arm.R": (30, 0, 15), "upper_arm.L": (30, 0, -15), "forearm.R": (-20, 0, 0), "forearm.L": (-20, 0, 0)}
_FREE_ARM = {"upper_arm.L": (10, 0, -30), "forearm.L": (-20, 0, 0)}

def _knees(th, sh, splay=8):
    """gambe piegate con i piedi piatti: coscia avanti th, tibia indietro sh, piede che compensa"""
    return {"thigh.L": (-th, 0, -splay), "thigh.R": (-th, 0, splay), "shin.L": (sh, 0, 0), "shin.R": (sh, 0, 0),
            "foot.L": (th - sh, 0, 0), "foot.R": (th - sh, 0, 0)}

def _drop(th, sh):
    """abbassamento del bacino che tiene i piedi a terra con le gambe piegate (lunghezze di coscia e tibia del rig)"""
    return 0.28*(1 - math.cos(math.radians(th))) + 0.335*(1 - math.cos(math.radians(sh - th)))

_AIR_LEGS = {"thigh.L": (-25, 0, -4), "thigh.R": (-10, 0, 4), "shin.L": (55, 0, 0), "shin.R": (35, 0, 0),
             "foot.L": (20, 0, 0), "foot.R": (20, 0, 0)}
CHEER_KEYS = [   # (ossa, piegamento delle ginocchia (coscia, tibia) per l'abbassamento del bacino)
    (dict(_knees(18, 36, 4), spine=(5, 0, 0), **_ARMS_BACK), (18, 36)),          # 0 comincia a piegarsi
    (dict(_knees(35, 70), spine=(10, 0, 0), head=(-4, 0, 0), **_ARMS_BACK), (35, 70)),              # 1 accovacciata
    (dict({"foot.L": (25, 0, 0), "foot.R": (25, 0, 0)}, spine=(-4, 0, 0), **_ARM_UP, **_FREE_ARM), None),    # 2 stacco: gambe tese
    (dict(_AIR_LEGS, spine=(-4, 0, 0), **_ARM_UP, **_FREE_ARM), None),                              # 3 in aria
    (dict(_AIR_LEGS, spine=(-2, 0, 0), **_ARM_UP, **_FREE_ARM), None),                              # 4 culmine
    (dict({"thigh.L": (-10, 0, -3), "thigh.R": (-5, 0, 3), "shin.L": (20, 0, 0), "shin.R": (12, 0, 0)},
          **_ARM_UP, **_FREE_ARM), None),                                                           # 5 scende, gambe che si distendono
    (dict(_knees(22, 44), spine=(8, 0, 0), **_ARM_UP, **_FREE_ARM), (22, 44)),                      # 6 atterraggio
    (dict(_knees(8, 16, 4), spine=(2, 0, 0), **_ARM_UP, **_FREE_ARM), (8, 16)),                     # 7 si rialza
    (dict(_FREE_ARM, **{"upper_arm.R": (-10, 0, 128), "forearm.R": (0, 0, 28)}), None),             # 8 posa, pugno piu' chiuso
]

def _cheer_prepare(i):
    bent = CHEER_KEYS[i][1]
    pb()["hips"].location = (0, -_drop(*bent) if bent else 0.0, 0)   # l'osso hips punta in alto: la Y locale e' la verticale

CHEER = Gesture("victory_cheer", keys=[k for k, _ in CHEER_KEYS], prepare=_cheer_prepare)

# Rimprovero di profilo: braccio fermo, avambraccio e polso battono l'indice (1-2 px); a ogni colpo busto e testa vanno
# appena in avanti, cosi' il corpo accompagna il gesto senza restare una statua.
# L'avambraccio resta quasi verticale: steso in avanti, braccio e dito sembrano un bastone che si allunga.
SCOLD_BODY = {"upper_arm.L": (8, 0, -15), "forearm.L": (-25, 0, 80), "hand.L": (0, 0, -55),
              "upper_arm.R": (-45, 0, 10)}
# per fotogramma: (forearm.R X, hand.R X, spine X, chest X, head X)
SCOLD_WAG = [(-95, -25, 11, 5, 0), (-90, -22, 12, 6, 1), (-84, -18, 13, 7, 3),
             (-80, -12, 14, 8, 5), (-84, -18, 13, 7, 3), (-90, -22, 12, 6, 1)]
# L'osso hair compensa il 60% dell'inclinazione in piu' rispetto al primo fotogramma: senza, la chioma cambia forma a ogni
# colpo e sfarfalla; con la compensazione intera resta rigida.
SCOLD_HAIR_FOLLOW = -0.6

def _scold_hair(sp, ch, hd):
    w = SCOLD_WAG[0]
    return (0.63 + SCOLD_HAIR_FOLLOW * ((sp - w[2]) + (ch - w[3]) + (hd - w[4])), 0, 0)   # 0.63 = hair di idle(0)
# Indice: cilindro sulla punta di hand.R (add_bone_digit di game-tools/scripts/blender/rig_helpers.py)
FINGER = dict(bone="hand.R", name="IndexFinger", material="Skin", y0=-0.03, y1=0.07, radius=0.024)

def make_index_finger():
    rig = bpy.data.objects["Rig"]
    f = dict(FINGER); f["material"] = bpy.data.materials[f["material"]]
    return add_bone_digit(rig, **f)

SCOLD = Gesture("victory_scold", props=[FINGER["name"]], keys=[
    dict(SCOLD_BODY, **{"forearm.R": (fa, 0, 0), "hand.R": (hx, 0, 0), "spine": (sp, 0, 0), "chest": (ch, 0, 0), "head": (hd, 0, 0),
                        "hair": _scold_hair(sp, ch, hd)})
    for fa, hx, sp, ch, hd in SCOLD_WAG])

def build_victory_gestures(only=None):
    """Render delle due viste usate nella scena, senza atlanti di movimento. only: nomi dei gesti da rendere
    (es. ["victory_scold"]); senza, li rende tutti e due e riscrive anche player_victory_cheer.png."""
    import shutil
    rig = bpy.data.objects["Rig"]
    rig.animation_data_create()
    rig.animation_data.action = None
    for gesture, yaw, name in ((CHEER, 0, "player_victory_cheer.png"),
                               (SCOLD, 90, "player_victory_scold.png")):
        if only and gesture.name not in only:
            continue
        preview = preview_gesture(gesture, yaws=[yaw], scale=1, name=name)
        shutil.copyfile(preview, os.path.join(PROJ, name))
