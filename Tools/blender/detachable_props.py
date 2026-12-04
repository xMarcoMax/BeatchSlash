"""Generic helpers for rigid props that come off a rig during a pose sequence (a tiara, a whistle, a bag that falls).

Load: exec(open('detachable_props.py', encoding='utf-8').read(), globals())     (needs bpy; Blender 5.x, verified 5.2.3 LTS)

The props stay parented to bones of the rig in every normal pose. For a falling sequence they are re-parented to a root object
(the one rotated by the per-direction renderer, so they turn with the 8 views) and given a rigid transform per frame.

- remember_parenting(names) -> home: parent, parent type, bone, parent-inverse and basis matrices of every prop.
- reattach(home): puts the props back exactly where `remember_parenting` found them. Call it at the start of every pose
  (a reset hook) and after the last render of the sequence, otherwise later renders in the same session show detached props.
- matrices_in_space(names, space_obj) -> {name: 4x4 in the space of `space_obj`}: capture it on the frame where the props are
  still attached and in their current pose, so the fall starts exactly where they were (no jump at the detach frame).
- centre_in_space(names, space_obj): mean of the vertices, a good pivot for the group rotation.
- lowest_z(names, space_obj): lowest vertex of the group in the space of `space_obj`.
- place(names, start, space_obj, centre, shift, euler_deg, min_z=None): rigid transform of the whole group: rotate about `centre` by
  `euler_deg` (XYZ degrees) and then move it by `shift` (all in the space of `space_obj`); `start` comes from matrices_in_space.
  With `min_z` the group is then lifted or lowered vertically so its lowest vertex is exactly at that height (a prop that lands
  lies on the ground whatever its rotation; a prop in the air gets its clearance above the ground).
- fall_keys(keys, frame): interpolates {frame: (shift_xyz, euler_deg_xyz)} with smoothstep between keys; before the first key the
  group is at rest (zero shift and rotation), after the last key it stays at the last key. A fall wants keys on the ground at
  the end and a small bounce (shift up then down) rather than a straight line.

No project names or values live here: object names, key tables and the root object are parameters.
"""
import math
import bpy
from mathutils import Matrix, Euler, Vector


def remember_parenting(names):
    out = {}
    for n in names:
        o = bpy.data.objects.get(n)
        if o is not None:
            out[n] = (o.parent, o.parent_type, o.parent_bone, o.matrix_parent_inverse.copy(), o.matrix_basis.copy())
    return out


def reattach(home):
    for n, (parent, ptype, pbone, mpi, mb) in home.items():
        o = bpy.data.objects[n]
        o.parent = parent; o.parent_type = ptype; o.parent_bone = pbone
        o.matrix_parent_inverse = mpi; o.matrix_basis = mb


def matrices_in_space(names, space_obj):
    bpy.context.view_layer.update()
    inv = space_obj.matrix_world.inverted()
    return {n: inv @ bpy.data.objects[n].matrix_world for n in names}


def centre_in_space(names, space_obj):
    bpy.context.view_layer.update()
    inv = space_obj.matrix_world.inverted()
    pts = [inv @ (o.matrix_world @ v.co) for o in (bpy.data.objects[n] for n in names) for v in o.data.vertices]
    return sum(pts, Vector())/max(1, len(pts))


def lowest_z(names, space_obj):
    bpy.context.view_layer.update()
    inv = space_obj.matrix_world.inverted()
    return min((inv @ (o.matrix_world @ v.co)).z for o in (bpy.data.objects[n] for n in names) for v in o.data.vertices)


def place(names, start, space_obj, centre, shift, euler_deg, min_z=None):
    m = Matrix.Translation(Vector(centre) + Vector(shift)) @ Euler(tuple(math.radians(a) for a in euler_deg)).to_matrix().to_4x4() @ Matrix.Translation(-Vector(centre))
    for n in names:
        o = bpy.data.objects[n]
        o.parent = space_obj; o.parent_type = 'OBJECT'
        o.matrix_parent_inverse = Matrix.Identity(4); o.matrix_basis = m @ start[n]
    if min_z is not None:
        d = min_z - lowest_z(names, space_obj)
        for n in names:
            o = bpy.data.objects[n]; o.matrix_basis = Matrix.Translation((0, 0, d)) @ o.matrix_basis


def fall_keys(keys, frame):
    """keys = [(frame, (sx, sy, sz), (rx, ry, rz)), ...] sorted by frame -> (shift, euler) at `frame`"""
    zero = ((0.0, 0.0, 0.0), (0.0, 0.0, 0.0))
    if not keys or frame < keys[0][0]: return zero
    for (f0, s0, r0), (f1, s1, r1) in zip(keys, keys[1:]):
        if f0 <= frame <= f1:
            u = (frame - f0)/(f1 - f0) if f1 > f0 else 1.0; u = u*u*(3 - 2*u)
            return (tuple(a + (b - a)*u for a, b in zip(s0, s1)), tuple(a + (b - a)*u for a, b in zip(r0, r1)))
    return (keys[-1][1], keys[-1][2])
