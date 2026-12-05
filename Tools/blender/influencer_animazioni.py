"""Pose di reazione dell'Influencer (caricato in fondo a influencer_modello.py): rossore (blush) e tristezza (sad).
Il telefono e' legato a hand.R e segue la mano. Gli occhiali restano sempre sulla testa. Nessuna rotazione di testa, busto
o bacino attorno all'asse verticale (in diagonale cambierebbe forma al timbro degli occhi). Angoli delle mani cercati con
arm_search.py:search_pose sulla posa del corpo, vicino alla posa chiave (errore 0,5-1 cm).
"""

# ---------- blush: telefono davanti a bocca e mento, mano sinistra sulla guancia, sbircia abbassando il telefono ----------
class_blush_frames, class_blush_fps = 12, 8
# mani cercate anche con la direzione: osso della mano verticale (avambraccio in su), cosi' lo schermo del telefono guarda
# avanti invece che di taglio, e davanti al viso di 10 cm (piu' vicine finivano dentro la chioma)
# (bersagli dal marcatore Mouth in posa: telefono 10 cm davanti alla bocca, mano sinistra 10 cm di lato e 5 cm sopra)
BLUSH_COVER = (-90, 20, -80, -30)      # braccio destro (upper_arm X, Z; forearm X, Z): telefono davanti alla bocca
BLUSH_PEEK = (-82, 20, -75, -70)       # telefono 5 cm piu' in basso: sbircia
BLUSH_CHEEK = (-98, -5, -85, 0)        # braccio sinistro: mano sulla guancia, vicina al telefono (piu' di lato la copriva la ciocca)
PHONE_TWIST = -60                      # torsione di hand.R (Y): senza, lo schermo guardava di lato e di fronte era una riga


def _bump(p, a, b, c, d):
    """0 prima di a, sale fino a b, resta 1 fino a c, scende fino a d"""
    s = lambda x: x*x*(3 - 2*x)
    if p <= a or p >= d: return 0.0
    if p < b: return s((p - a)/(b - a))
    if p <= c: return 1.0
    return s((d - p)/(d - c))


def _arm(P, side, a):
    P['upper_arm.'+side].rotation_euler = (R(a[0]), 0, R(a[1])); P['forearm.'+side].rotation_euler = (R(a[2]), 0, R(a[3]))


def _mix(a, b, u):
    return [x + (y - x)*u for x, y in zip(a, b)]


def _feet():
    global REST_FEET
    P = pb()
    if REST_FEET is None:
        clear_pose(); bpy.context.view_layer.update()
        REST_FEET = {s: P["foot."+s].head.copy() for s in "LR"}
    return P


def class_blush(t):
    P = _feet()
    p = (t/(2*math.pi)) % 1.0
    sway = math.sin(2*math.pi*p)
    peek = _bump(p, 0.30, 0.45, 0.62, 0.80)
    # peso su una gamba e fianco in fuori come nel flirt, dondolio piccolo; spalle strette
    P["hips"].location = (0.03 + 0.008*sway, -0.012, 0)
    P["hips"].rotation_euler = (R(2), 0, R(-7))
    P["spine"].rotation_euler = (R(4), 0, R(5)); P["chest"].rotation_euler = (R(2), 0, R(3))
    P["head"].rotation_euler = (R(4 - 3*peek), 0, R(-5 + 3*sway))      # testa che dondola, si alza appena quando sbircia
    pin_feet(REST_FEET)
    _arm(P, 'R', _mix(BLUSH_COVER, BLUSH_PEEK, peek))
    P['hand.R'].rotation_euler = (0, R(PHONE_TWIST), 0)
    _arm(P, 'L', BLUSH_CHEEK)
    P["hair"].rotation_euler = (R(4 + sway), R(3*sway), 0)


# ---------- sad: curva, testa china, telefono al petto con due mani, tre scorrimenti su e giu', poi sospiro ----------
class_sad_frames, class_sad_fps = 16, 8
# corsa del telefono di 10 cm (circa 2 pixel a 64 px: con 4 cm si muoveva di un pixel e non si leggeva)
SAD_R_LO, SAD_R_HI = (-70, 65, -130, 80), (-62, 50, -90, 40)      # braccio destro: telefono davanti al petto, basso e alto
SAD_WRIST = (-30, 0, -75)       # polso destro (hand.R X, Y, Z): telefono in verticale con lo schermo un po' verso l'alto
SAD_L_LO, SAD_L_HI = (-25, 60, -65, 10), (-30, 110, -80, -50)     # braccio sinistro: mano accanto al telefono
SAD_SCROLL = 0.625         # quota del ciclo con i tre scorrimenti (10 fotogrammi su 16), poi il sospiro


def class_sad(t):
    P = _feet()
    p = (t/(2*math.pi)) % 1.0
    up = (1 - math.cos(2*math.pi*3*p/SAD_SCROLL))/2 if p < SAD_SCROLL else 0.0
    sigh = math.sin(math.pi*(p - SAD_SCROLL)/(1 - SAD_SCROLL)) if p >= SAD_SCROLL else 0.0
    P["hips"].location = (0.02, -0.01, 0)
    P["hips"].rotation_euler = (R(1), 0, R(-4))
    # testa china solo di 8 gradi: con la camera dall'alto una testa piu' china nasconde il viso sotto la chioma
    P["spine"].rotation_euler = (R(6 - 2*sigh), 0, 0); P["chest"].rotation_euler = (R(5 - 3*sigh), 0, 0)
    P["head"].rotation_euler = (R(8 - 3*sigh), 0, R(3))
    pin_feet(REST_FEET)
    _arm(P, 'R', _mix(SAD_R_LO, SAD_R_HI, up))
    P['hand.R'].rotation_euler = tuple(R(v) for v in SAD_WRIST)
    _arm(P, 'L', _mix(SAD_L_LO, SAD_L_HI, up))
    P["hair"].rotation_euler = (R(5 - sigh), 0, 0)
