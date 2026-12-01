"""Ricerca a griglia degli angoli delle ossa che portano un punto di un osso (mano, polso...) su un bersaglio. Generico:
nessun nome di personaggio, osso o valore dentro la logica; i dati arrivano come parametri.

Uso (dopo aver aperto il .blend con il rig):
    exec(open(os.path.join(BLEND_DIR, 'arm_search.py'), encoding='utf-8').read())
    best = search_pose(rig, 'hand.R', (x, y, z), [('upper_arm.R', 0, [-90, -60, -30]), ('upper_arm.R', 2, [0, 30, 60]),
                                                   ('forearm.R', 0, [-120, -80, -40])], limit=5)
    # ogni riga: (errore in unita' del rig, {(osso, asse): gradi})
Gli assi sono quelli di rotation_euler (0 = X, 1 = Y, 2 = Z) con ordine XYZ; il punto misurato e' il centro dell'osso
(`point='mid'`), la testa (`'head'`) o la coda (`'tail'`), in coordinate mondo. Gli altri ossi restano come sono.
"""
import itertools, math
import bpy


def _point(rig, bone, point):
    pb = rig.pose.bones[bone]
    p = {'head': pb.head, 'tail': pb.tail, 'mid': (pb.head + pb.tail)/2}[point]
    return rig.matrix_world @ p


def search_pose(rig, probe_bone, target, grid, point='mid', limit=5, base=None, also=()):
    """grid: [(osso, asse, [gradi...]), ...]; `base` = {(osso, asse): gradi} gia' applicati prima della ricerca;
    `also` = [(osso, punto, bersaglio, peso)]: altri punti da avvicinare (es. il gomito aperto verso l'esterno).
    Prova tutte le combinazioni e restituisce le `limit` migliori come [(errore, {(osso, asse): gradi})]."""
    from mathutils import Vector
    target = Vector(target); P = rig.pose.bones
    saved = {name: P[name].rotation_euler.copy() for name, _, _ in grid}
    for name, _, _ in grid: P[name].rotation_mode = 'XYZ'
    for (name, axis), deg in (base or {}).items():
        e = list(P[name].rotation_euler); e[axis] = math.radians(deg); P[name].rotation_euler = e
    found = []
    for combo in itertools.product(*[values for _, _, values in grid]):
        for (name, axis, _), deg in zip(grid, combo):
            e = list(P[name].rotation_euler); e[axis] = math.radians(deg); P[name].rotation_euler = e
        bpy.context.view_layer.update()
        err = (_point(rig, probe_bone, point) - target).length
        for bone, pt, tg, w in also: err += w*(_point(rig, bone, pt) - Vector(tg)).length
        found.append((err, {(n, a): d for (n, a, _), d in zip(grid, combo)}))
    found.sort(key=lambda r: r[0])
    for name, e in saved.items(): P[name].rotation_euler = e
    bpy.context.view_layer.update()
    return [(round(e, 4), c) for e, c in found[:limit]]
