"""Chioma a ciocche della protagonista, dal suo turnaround: rossa, lunga, folta e ondulata, con la riga in mezzo, grandi onde, orlo
irregolare a punte e una cortina che dalla riga incornicia il viso e scende dietro le spalle. Stessa tecnica di nemiche, boss e Influencer
(chioma_ciocche.py); i numeri della ricetta sono in `GIRL_HAIR` e ogni funzione prende i parametri, niente e' cablato nella logica.

Uso, con personaggio.blend aperto e dopo blender_pipeline.py (il corpo approvato non si ricostruisce: si sostituiscono solo 'Hair' e 'FrontHair'):
    exec(open(os.path.join(BLEND_DIR, 'player_ciocche.py'), encoding='utf-8').read())
    rebuild_girl_hair()                     # poi salvare personaggio.blend e rifare gli atlanti
    preview_dirs(png, scale=4)              # idle nelle 8 direzioni (S, SE, E, NE, N, NO, O, SO), per il confronto vecchia/nuova
"""
import bpy, bmesh, math, numpy as np
from mathutils import Vector
exec(open(os.path.join(BLEND_DIR, 'chioma_ciocche.py'), encoding='utf-8').read())

# ricetta della protagonista (spazio del rig; quote z in unita' del rig, 0 = piedi)
GIRL_HAIR = dict(
    chin_z=1.33,          # quota del mento (sopra segue la testa, sotto l'osso dei capelli)
    cap=1.12,             # scala della calotta sul cranio (dietro)
    cap_front=1.05,       # scala davanti, aderente al viso
    cap_z=0.80,           # appiattimento in altezza della calotta e delle ciocche sul cranio: la chioma piu' alta usciva dalla cella da 48 px
    scalp_z=0.62,         # idem per l'attaccatura delle ciocche (raggio verticale del cranio)
    hem=0.86,             # orlo medio dietro (fianchi, come nel turnaround)
    hem_jitter=0.10,      # variazione dell'orlo tra ciocca e ciocca (punte irregolari)
    layers=3, locks=17,   # strati e ciocche per strato dietro
    r0=0.068,             # raggio delle ciocche dietro
    flare=0.42,           # apertura verso le punte (chioma piu' larga in basso)
    wave_amp=0.058,       # ampiezza delle onde (x)
    wave_len=0.36,        # lunghezza d'onda (z)
    front_locks=0,        # ciocche davanti per lato (nel turnaround non ci sono: coprivano le braccia)
    front_end=1.0,        # quota delle punte delle ciocche davanti
    curtain=6,            # ciocche per lato che partono dalla riga e coprono la fronte scendendo ai lati del viso
    curtain_y=0.16,       # profondita' delle punte della cortina: dietro le spalle, come nel turnaround (-0.10 le portava davanti)
    curtain_end=1.06,     # quota delle punte della cortina (la prima; le altre scendono di 0.06 l'una)
)


def girl_hair_spec(c, h, z_chin, p=None):
    p = p or GIRL_HAIR; sc = p['cap']; paths = []
    def scalp(ang, el, k=None):
        k = sc if k is None else k
        return Vector((h.x*k*math.sin(el)*math.sin(ang), c.y + h.y*k*math.sin(el)*math.cos(ang), c.z + h.z*k*p.get('scalp_z', 1.0)*math.cos(el)))
    def y_back(z):
        k = min(1.0, max(0.0, (c.z - 0.35 - z)/(c.z - 0.35 - p['hem'])))
        return 0.13 + 0.22*k*k*(3 - 2*k)
    def radii(n, r0, taper_from=0.55):
        return [r0*(1.0 if i/(n - 1) < taper_from else max(0.30, 1 - (i/(n - 1) - taper_from)/(1 - taper_from)*0.72)) for i in range(n)]
    N, L = p['locks'], p['layers']
    for layer in range(L):
        for i in range(N):
            u = i/(N - 1)*2 - 1 + (layer*0.33/(N - 1)*2 if layer else 0)
            u = max(-1.0, min(1.0, u)); ang = u*math.radians(106); el0 = math.radians(16 + 42*abs(u))
            pts = [tuple(scalp(ang, el0 + (math.radians(100) - el0)*k/9)) for k in range(10)]
            ps = Vector(pts[-1])
            z_end = p['hem'] - 0.05*(1 - abs(u)) + p['hem_jitter']*math.sin(i*1.9 + layer*1.3) - 0.02
            flare = p['flare'] + 0.06*math.sin(i*0.8)
            for k in range(1, 31):
                t = k/30; z = ps.z + (z_end - ps.z)*t
                x = ps.x*(1 + flare*t) + p['wave_amp']*(0.3 + 0.7*t)*math.sin(2*math.pi*t*(ps.z - z_end)/p['wave_len'] + i*0.7 + layer*1.1)
                y = ps.y + (y_back(z) - ps.y)*min(1.0, t*2.0) + layer*0.03
                pts.append((x, y, z))
            paths.append({'pts': pts, 'r': radii(len(pts), p['r0'] - 0.006*layer)})
    # ciocche davanti: partono sopra le tempie (mai dalle righe del viso, altrimenti coprono gli occhi) e scendono sulle spalle
    for s in (-1, 1):
        for j in range(p['front_locks']):
            ang = s*math.radians(98 + 7*j); el0 = math.radians(48 + 4*j)
            pts = [tuple(scalp(ang, el0 + (math.radians(96) - el0)*k/8)) for k in range(9)]
            ps = Vector(pts[-1]); z_end = p['front_end'] - 0.07*j; x_end = s*(0.40 + 0.03*j)
            for k in range(1, 30):
                t = k/29; z = ps.z + (z_end - ps.z)*t
                x = ps.x + (x_end - ps.x)*t + s*p['wave_amp']*math.sin(2*math.pi*t*1.5 + j*0.9)*t
                y = ps.y + (-0.12 - 0.02*j - ps.y)*min(1.0, t*1.8)
                pts.append((x, y, z))
            paths.append({'pts': pts, 'r': radii(len(pts), 0.05 - 0.004*j, 0.55)})
    # cortina: dalla riga in mezzo le ciocche passano sulla fronte, scendono alle tempie e poi ai lati del viso sulle spalle
    kf = p['cap_front'] + 0.035
    for s in (-1, 1):
        for j in range(p['curtain']):
            el0 = math.radians(12 + 9*j); d0 = 0.10 + 0.04*j; d1 = math.radians(74 + 4*j); el1 = math.radians(80 + 3*j)
            pts = []
            for k in range(11):
                t = k/10; pts.append(tuple(scalp(math.pi - s*(d0 + (d1 - d0)*t**0.85), el0 + (el1 - el0)*t**1.3, kf)))
            ps = Vector(pts[-1]); z_end = p.get('curtain_end', p['front_end'] + 0.03) - 0.06*j; x_end = s*(0.36 + 0.035*j)
            for k in range(1, 26):
                t = k/25; z = ps.z + (z_end - ps.z)*t
                x = ps.x + (x_end - ps.x)*t + s*p['wave_amp']*math.sin(2*math.pi*t*1.4 + j*1.1)*t
                y = ps.y + (p.get('curtain_y', -0.10) + 0.015*j - ps.y)*min(1.0, t*1.6)
                pts.append((x, y, z))
            paths.append({'pts': pts, 'r': radii(len(pts), 0.062 - 0.004*j, 0.5)})
    return {'cap': {'scale': sc, 'scale_front': p['cap_front'], 'scale_z': p['cap_z'], 'painted': True, 'front': 0.26, 'back': -0.6}, 'paths': paths, 'sides': 6}


def rebuild_girl_hair(p=None):
    """sostituisce 'Hair' e 'FrontHair' con la chioma a ciocche (corpo e testa restano quelli approvati)"""
    p = p or GIRL_HAIR
    rig, head = bpy.data.objects['Rig'], bpy.data.objects['Head']
    return build_hair_locks(rig, head, lambda c, h, z: girl_hair_spec(c, h, z, p), p['chin_z'])


def preview_dirs(out_path, scale=4, pose=None, yaws=(0, 45, 90, 135, 180, -135, -90, -45)):
    """posa `pose(t)` (predefinita idle) nelle direzioni `yaws` (gradi di Root) affiancate, ingrandite su fondo grigio"""
    (pose or idle)(0.0)
    out = render_sprites(list(yaws), shadow=True)
    bg = np.array([0.55, 0.55, 0.58]); row = []
    for img in out:
        a = img[..., 3:4]; row.append(np.concatenate([img[..., :3]*a + bg*(1 - a), np.ones_like(a)], 2))
    sheet = np.concatenate(row, 1)
    save_rgba(np.repeat(np.repeat(sheet, scale, 0), scale, 1), out_path)
    clear_pose()
    return out_path


def head_closeup(out_path, yaws=(0, 45, 90), size=384, ortho=1.1, target_z=1.55, elev=None):
    """render ingrandito della testa (senza timbro del viso) nelle direzioni `yaws`, con la camera degli sprite, per giudicare la chioma"""
    r = bpy.context.scene.render; cam = bpy.data.objects['CamSprite']; root = bpy.data.objects['Root']
    cam.data.type = 'ORTHO'; cam.data.ortho_scale = ortho; place_cam(cam, ELEV if elev is None else elev, target_z)
    r.resolution_x = r.resolution_y = size; r.resolution_percentage = 100; r.film_transparent = True
    bpy.context.scene.view_settings.view_transform = 'Standard'; bpy.context.scene.eevee.taa_render_samples = 1
    idle(0.0); row = []; bg = np.array([0.55, 0.55, 0.58])
    for yaw in yaws:
        root.rotation_euler = (0, 0, math.radians(yaw)); bpy.context.view_layer.update()
        r.filepath = os.path.join(TMP, '_closeup_tmp.png'); bpy.ops.render.render(write_still=True)
        a = grab(r.filepath); al = a[..., 3:4]; row.append(np.concatenate([a[..., :3]*al + bg*(1 - al), np.ones_like(al)], 2))
    save_rgba(np.concatenate(row, 1), out_path); root.rotation_euler = (0, 0, 0); clear_pose()
    return out_path


GAME_TOOLS_BLENDER = r"C:\Users\stefa\.agent-knowledge\game-tools\scripts\blender"   # moduli generici (rig_helpers.py: add_hair_chain)
HAIR_FOLLOW = 0.45     # hair2 e hair3 ripetono la rotazione di hair in questa misura (la chioma scorre invece di ruotare rigida)


def add_girl_hair_chain(count=3, tip=None):
    """spezza l'osso 'hair' in una catena di `count` ossa e ripartisce i pesi di 'Hair' lungo l'asse (modulo generico rig_helpers.py)"""
    if 'add_hair_chain' not in globals():
        exec(open(os.path.join(GAME_TOOLS_BLENDER, 'rig_helpers.py'), encoding='utf-8').read(), globals())
    return add_hair_chain(bpy.data.objects['Rig'], bpy.data.objects['Hair'], count, tip)


def install_hair_follow(follow=None):
    """avvolge render_sprites (da richiamare dopo ogni exec di blender_pipeline.py): prima di ogni render hair2 e hair3 seguono hair"""
    global render_sprites, _render_sprites_base
    f = HAIR_FOLLOW if follow is None else follow
    if '_render_sprites_base' not in globals() or getattr(render_sprites, '_hair_follow', False) is False:
        _render_sprites_base = render_sprites
    base = _render_sprites_base
    def render_sprites(yaws=DIRY, frame=None, shadow=True):
        P = bpy.data.objects['Rig'].pose.bones
        if 'hair2' in P:
            r = P['hair'].rotation_euler
            for n in ('hair2', 'hair3'): P[n].rotation_euler = (r.x*f, 0, r.z*f)
        return base(yaws, frame, shadow)
    render_sprites._hair_follow = True
    globals()['render_sprites'] = render_sprites


def reset_hair_chain():
    """riporta l'osso 'hair' alla lunghezza intera (toglie hair2 e hair3) prima di ricostruire la chioma: add_girl_hair_chain lo spezza di nuovo"""
    rig = bpy.data.objects['Rig']
    if 'hair2' not in rig.data.bones: return False
    end = rig.data.bones['hair3'].tail_local.copy()
    with bpy.context.temp_override(object=rig, active_object=rig, selected_objects=[rig], selected_editable_objects=[rig]):
        bpy.ops.object.mode_set(mode='EDIT'); eb = rig.data.edit_bones
        for n in ('hair3', 'hair2'): eb.remove(eb[n])
        eb['hair'].tail = end; bpy.ops.object.mode_set(mode='OBJECT')
    return True
