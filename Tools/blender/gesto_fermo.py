"""
Atlante di un gesto della protagonista SOLO fermo (senza le 64 righe in movimento di build_gesture_steps), per gesti usati in scenette.
Da eseguire dopo abilita_animazione.py. Una posa per next(); solo StopIteration conferma il PNG scritto.

    exec(open(os.path.join(TB, "gesto_fermo.py"), encoding="utf-8").read(), globals())
    gen = build_still_gesture(SUNSCREEN, [DIRY[3]], "player_sunscreen_left.png")    # righe = direzioni richieste, colonne = fotogrammi
    for _ in gen: pass
"""
import numpy as np


def build_still_gesture(g, yaws, sheet_name, base_fn=None):
    base_fn = base_fn or idle
    rig = bpy.data.objects["Rig"]; rig.animation_data_create(); rig.animation_data.action = None
    n = len(yaws); border = 0
    with _Cell(g.cell):
        c = SIZE
        sheet = np.zeros((n * c, g.frames * c, 4))
        for i in range(g.frames):
            out = render_gesture(g, base_fn, 0.0, i, yaws)
            for d in range(n):
                sheet[d * c:(d + 1) * c, i * c:(i + 1) * c] = out[d]; border += _border_pixels(out[d])
            yield i
        clear_pose()
        save_rgba(sheet, os.path.join(PROJ, sheet_name))
    return sheet.shape, border
