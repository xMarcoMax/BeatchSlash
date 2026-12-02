"""Ricetta: rifa l'atlante del ragazzo (boyfriend_spritesheet.png e boyfriend_frames.tres) con il modello attuale di ragazzo.blend, in
background (lanciatore generico game-tools/scripts/blender/background_jobs.py).

Uso, con ragazzo.blend aperto (salvato):
    exec(open(r"<Tools/blender>/ragazzo_atlante.py", encoding="utf-8").read(), globals())
    start_boy_build()               # tutte le animazioni; start_boy_build(only=["idle", "walk"]) per alcune
    job_status("_boy_build")        # StopIteration (done) conferma atlante e .tres scritti
"""
import bpy, os

GAME_TOOLS = r"C:\Users\stefa\.agent-knowledge\game-tools\scripts"
LOAD_ORDER = ["blender_pipeline.py", "ragazzo_pipeline.py", "ragazzo_scenetta.py", "ragazzo_ciocche.py"]


def start_boy_build(only=None, slice_s=20.0):
    exec(open(os.path.join(GAME_TOOLS, "blender", "background_jobs.py"), encoding="utf-8").read(), globals())
    tb = os.path.dirname(bpy.data.filepath); ns = {"__name__": "boy_ns"}
    for f in LOAD_ORDER: exec(open(os.path.join(tb, f), encoding="utf-8").read(), ns)
    bpy.app.driver_namespace["_boy_ns"] = ns
    return start_jobs([("boyfriend", lambda: ns["build_boyfriend_steps"](only))], slice_s=slice_s, key="_boy_build")
