"""Ricerca a griglia degli angoli delle ossa che portano un punto di un osso (mano, polso...) su un bersaglio. Generico:
nessun nome di personaggio, osso o valore dentro la logica; i dati arrivano come parametri.

Uso (dopo aver aperto il .blend con il rig):
    exec(open(os.path.join(BLEND_DIR, 'arm_search.py'), encoding='utf-8').read())
    best = search_pose(rig, 'hand.R', (x, y, z), [('upper_arm.R', 0, [-90, -60, -30]), ('upper_arm.R', 2, [0, 30, 60]),
                                                   ('forearm.R', 0, [-120, -80, -40])], limit=5)
    # ogni riga: (errore in unita' del rig, {(osso, asse): gradi})
Gli assi sono quelli di rotation_euler (0 = X, 1 = Y, 2 = Z) con ordine XYZ; il punto misurato e' il centro dell'osso
(`point='mid'`), la testa (`'head'`), la coda (`'tail'`) oppure un punto fisso nello spazio dell'osso (una tupla x, y, z):
quando la mano visibile della mesh non sta sull'osso (corpo allargato, braccia ingrossate), `mesh_point(rig, mesh, bone)`
da' il baricentro dei vertici legati all'osso, da passare come `point`. Gli altri ossi restano come sono.
"""
import itertools, math
import bpy


def _point(rig, bone, point):
    from mathutils import Vector
    pb = rig.pose.bones[bone]
    if not isinstance(point, str):
        return rig.matrix_world @ (pb.matrix @ Vector(point))
    p = {'head': pb.head, 'tail': pb.tail, 'mid': (pb.head + pb.tail)/2}[point]
    return rig.matrix_world @ p


def mesh_point(rig, mesh_obj, bone, min_weight=0.5):
    """baricentro dei vertici di `mesh_obj` con peso > `min_weight` sull'osso, nella posa attuale, espresso nello spazio
    dell'osso: resta valido in ogni posa (la parte della mesh segue l'osso come un corpo rigido)"""
    from mathutils import Vector
    vg = mesh_obj.vertex_groups[bone].index
    idx = [v.index for v in mesh_obj.data.vertices if any(g.group == vg and g.weight > min_weight for g in v.groups)]
    bpy.context.view_layer.update()
    ev = mesh_obj.evaluated_get(bpy.context.evaluated_depsgraph_get()); me = ev.to_mesh()
    c = sum((mesh_obj.matrix_world @ me.vertices[i].co for i in idx), Vector()) / len(idx)
    ev.to_mesh_clear()
    local = (rig.matrix_world @ rig.pose.bones[bone].matrix).inverted() @ c
    return tuple(local)


def search_pose(rig, probe_bone, target, grid, point='mid', limit=5, base=None, also=()):
    """grid: [(osso, asse, [gradi...]), ...]; `base` = {(osso, asse): gradi} gia' applicati prima della ricerca;
    `also` = [(osso, punto, bersaglio, peso)]: altri punti da avvicinare (es. il gomito aperto verso l'esterno, o la coda
    della mano per fissarne la direzione). Prova tutte le combinazioni e restituisce le `limit` migliori come
    [(errore, {(osso, asse): gradi})]."""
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
