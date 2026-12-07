"""Ricetta: rifa tutti gli atlanti della protagonista (lancio, colpo del Racchettone, gesti delle abilita', camminata all'indietro, pianto)
con il modello attuale di personaggio.blend, in background (lanciatore generico game-tools/scripts/blender/background_jobs.py).

Uso, con personaggio.blend aperto (salvato):
    exec(open(r"<Tools/blender>/player_atlanti.py", encoding="utf-8").read(), globals())
    start_player_build()                  # tutti i gruppi; start_player_build(only=["throw", "melee"]) per alcuni
    job_status()                          # da richiamare a ogni controllo; StopIteration (done) conferma i PNG scritti
Gruppi: throw, melee, whistle, sand_burst, towel, restore, backwalk, cry, victory. Ogni gruppo con atlanti cardinali e diagonali dove previsto.
Dopo whistle va riapplicato il ricolore del fischietto (Tools/pixelorama/whistle_recolor.py); victory rende anche l'esultanza.
Un solo namespace (`NS`) con la pipeline, la chioma a catena di ossa (install_hair_follow) e i gesti: i generatori lo condividono.
"""
import bpy, os, runpy

GAME_TOOLS = r"C:\Users\stefa\.agent-knowledge\game-tools\scripts"
LOAD_ORDER = ["blender_pipeline.py", "concept_model.py", "racchettone_modello.py", "racchettone_animazione.py", "abilita_animazione.py",
              "fischietto_animazione.py", "secchiata_modello.py", "secchiata_animazione.py", "telo_animazione.py", "frullato_animazione.py",
              "vittoria_animazione.py", "player_ciocche.py"]
GESTURES = {"whistle": "WHISTLE", "sand_burst": "SAND_BURST", "towel": "TOWEL", "restore": "SMOOTHIE"}   # gruppo -> ricetta Gesture
GROUPS = ["throw", "melee", "whistle", "sand_burst", "towel", "restore", "backwalk", "cry", "victory"]


def load_player_namespace(tb=None):
    tb = tb or os.path.dirname(bpy.data.filepath); ns = {"__name__": "player_ns"}
    for f in LOAD_ORDER: exec(open(os.path.join(tb, f), encoding="utf-8").read(), ns)
    exec(open(os.path.join(GAME_TOOLS, "blender", "rig_helpers.py"), encoding="utf-8").read(), ns)   # add_bone_digit (dito della vittoria)
    if "Smoothie" not in bpy.data.objects: ns["make_bucket"](**ns["SMOOTHIE_CUP"])       # bicchiere del Frullato (hide_render)
    if "IndexFinger" not in bpy.data.objects: ns["make_index_finger"]()
    ns["install_hair_follow"]()
    return ns


def player_jobs(ns, only=None):
    only = only or GROUPS; D, G = ns["DIRY"], ns["DIAG"]; jobs = []
    def pair(g, build, names_c, names_d):
        jobs.append((g + "_cardinal", lambda: build(D, *names_c))); jobs.append((g + "_diagonal", lambda: build(G, *names_d)))
    if "throw" in only:
        pair("throw", ns["build_steps"], ("player_spritesheet.png", "player_moving_throw.png"),
             ("player_diagonals_spritesheet.png", "player_diagonals_moving_throw.png"))
    if "melee" in only:
        pair("melee", ns["build_melee_steps"], ("player_melee_spritesheet.png", "player_moving_melee.png"),
             ("player_diagonals_melee_spritesheet.png", "player_diagonals_moving_melee.png"))
    for g, var in GESTURES.items():
        if g in only:
            rec = ns[var]; b = lambda y, s, m, rec=rec: ns["build_gesture_steps"](rec, y, s, m)
            pair(g, b, ("player_%s_spritesheet.png" % g, "player_moving_%s.png" % g),
                 ("player_diagonals_%s_spritesheet.png" % g, "player_diagonals_moving_%s.png" % g))
    if "backwalk" in only:
        mod = runpy.run_path(os.path.join(os.path.dirname(bpy.data.filepath), "player_backwalk.py"))
        jobs.append(("backwalk", lambda: mod["build"](ns, os.path.join(GAME_TOOLS, "blender"), os.path.join(GAME_TOOLS, "godot"), ns["PROJ"])))
    if "cry" in only:
        def cry():
            ns["build_cry"](); yield "cry"
        jobs.append(("cry", cry))
    if "victory" in only:
        def victory():
            ns["build_victory_gestures"](); yield "victory"
        jobs.append(("victory", victory))
    return jobs


def start_player_build(only=None, slice_s=20.0):
    exec(open(os.path.join(GAME_TOOLS, "blender", "background_jobs.py"), encoding="utf-8").read(), globals())
    ns = load_player_namespace(); bpy.app.driver_namespace["_player_ns"] = ns      # il namespace deve restare vivo finche' girano i generatori
    return start_jobs(player_jobs(ns, only), slice_s=slice_s, key="_player_build")
