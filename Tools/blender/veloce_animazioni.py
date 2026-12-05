"""Pose di reazione della Veloce (caricato in fondo a veloce_modello.py): rossore (blush) e tristezza (sad).
Angoli delle mani cercati con arm_search.py:search_pose sulla posa del corpo (errore 1-3 cm). I piedi seguono pin_feet:
il bersaglio e' la caviglia (testa dell'osso foot), la punta si abbassa con foot X positivo.
"""


def _smooth(x):
    x = max(0.0, min(1.0, x)); return x*x*(3 - 2*x)


def _arm(P, side, a):
    P['upper_arm.'+side].rotation_euler = (R(a[0]), 0, R(a[1])); P['forearm.'+side].rotation_euler = (R(a[2]), 0, R(a[3]))


def _rest_feet():
    global REST_FEET
    P = pb()
    if REST_FEET is None:
        clear_pose(); bpy.context.view_layer.update()
        REST_FEET = {s: P["foot."+s].head.copy() for s in "LR"}
    return P


# ---------- blush: sulle punte, pugni sotto il mento, pausa con tremito, due saltelli, pausa ----------
class_blush_frames, class_blush_fps = 20, 10
FIST_R, FIST_L = (-50, -60, -140, 80), (-40, 70, -140, -80)     # pugni uniti sotto il mento, gomiti stretti
# due saltelli per fotogramma: piegamento, salita, apice, contatto piegato, salita, apice, atterraggio piegato.
# Apici a 0,3 s di distanza e contatto in un solo fotogramma piegato: con quattro fotogrammi per salto e il contatto
# dritto il tratto tra i due saltelli sembrava una pausa (indicazione dell'utente)
HOP_LIFT = {7: 0.6, 8: 1.0, 10: 0.6, 11: 1.0}
HOP_CROUCH = {6: 1.0, 9: 1.0, 12: 1.0, 13: 0.4}
HOP_SPAN = (6, 13)                      # fotogrammi dei saltelli; fuori: pausa con tremito
# la coda alta lascia solo 3 pixel sopra la testa nella cella: oltre 0,07 all'apice il codino usciva dal bordo superiore;
# la leggibilita' la da' l'escursione tra il piegamento (CROUCH) e l'apice
HOP_HEIGHT = 0.07
CROUCH = 0.05
TIPTOE = 0.035                          # caviglie alzate sulle punte


def class_blush(t):
    P = _rest_feet()
    f = round(((t/(2*math.pi)) % 1.0)*class_blush_frames) % class_blush_frames
    h, crouch = HOP_LIFT.get(f, 0.0), HOP_CROUCH.get(f, 0.0)
    v_late = HOP_LIFT.get(f - 1, 0.0) - HOP_LIFT.get(f - 2, 0.0)    # il codino segue la velocita' con un fotogramma di ritardo
    pause = 0.0 if HOP_SPAN[0] <= f <= HOP_SPAN[1] else 1.0
    tremble = 0.004*(-1)**f*pause            # leggero tremito nelle pause
    lift = HOP_HEIGHT*h
    P["hips"].location = (tremble, TIPTOE + lift - CROUCH*crouch, 0)
    P["spine"].rotation_euler = (R(2 + 4*crouch), 0, 0); P["chest"].rotation_euler = (R(2), 0, 0)
    P["head"].rotation_euler = (R(2), 0, R(6 + 1.5*(-1)**f*pause))
    up = Vector((0, 0, TIPTOE + lift))
    pin_feet({s: REST_FEET[s] + up for s in "LR"})
    for s in "LR":
        P["foot."+s].rotation_euler = (R(35 + 15*h), 0, 0)     # sulle punte, punte tese in volo
    _arm(P, 'R', FIST_R); _arm(P, 'L', FIST_L)
    # codino: negativo = giu' lungo la schiena, positivo = su; sale in discesa e ricade in ritardo
    P["hair"].rotation_euler = (R(max(-12.0, min(12.0, -14*v_late))), 0, 0)


# ---------- sad: testa china, mani dietro la schiena, peso a sinistra, la punta destra disegna un cerchio ----------
class_sad_frames, class_sad_fps = 16, 8
BACK_R, BACK_L = (30, -40, -50, 0), (30, 40, -50, 0)           # mani intrecciate dietro la schiena
TOE_CIRCLE = 0.05                       # raggio del cerchio disegnato dalla punta destra


def class_sad(t):
    P = _rest_feet()
    p = (t/(2*math.pi)) % 1.0
    a = 2*math.pi*p
    sigh = math.sin(math.pi*_smooth((p - 0.55)/0.35)) if p > 0.55 else 0.0
    # testa china di pochi gradi: con la camera dall'alto e la coda alta gia' a 10 gradi da davanti si vedeva solo la chioma;
    # l'abbattimento lo danno le spalle cadenti e l'inclinazione di lato
    P["hips"].location = (0.03, -0.01, 0)
    # niente inclinazioni laterali di bacino e busto: insieme alle mani dietro la schiena da davanti sparivano gli occhi
    P["spine"].rotation_euler = (R(4), 0, 0); P["chest"].rotation_euler = (R(5 - 3*sigh), 0, 0)
    P["head"].rotation_euler = (R(2 - 2*sigh), 0, R(-7))
    toe = REST_FEET['R'] + Vector((TOE_CIRCLE*math.cos(a) - 0.02, -0.04 + TOE_CIRCLE*math.sin(a), 0.05))
    pin_feet({'L': REST_FEET['L'], 'R': toe})
    P["foot.R"].rotation_euler = (R(45), 0, 0)
    _arm(P, 'R', BACK_R); _arm(P, 'L', BACK_L)
    P["hair"].rotation_euler = (R(-8 - 2*sigh), 0, 0)     # codino floscio
