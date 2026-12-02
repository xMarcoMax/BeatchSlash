extends Node2D
class_name TowelRing

# The ground ring of the Telo Schioccante, owned by the TowelWhip and drawn at the same time as it: it opens from the protagonist as the
# towel unfolds, reaches the radius of the effect when the towel does (that is when the damage starts) and closes with it. A bright arc
# runs along it exactly where the tip of the towel is, so it turns the way she turns.
const RING_COLOR := Color(1.0, 0.5, 0.58)
const EDGE_COLOR := Color(1.0, 0.95, 0.82)
const TAIL_ANGLE := 4.0
const TAIL_STEPS := 28

var _radius := 0.0
var _head := 0.0
var _start_head := 0.0
var _unfolded := 0.0
var _closing := 0.0
var _striking := false
var _started := false

func _init():
	z_index = -1
	z_as_relative = false

# radius: of the ring now, in game pixels; head: screen angle of the tip of the towel; unfolded 0..1 while the towel opens;
# closing 0..1 while it folds back; striking: the towel is at full length and the damage is being dealt
func show_at(radius: float, head: float, unfolded: float, closing: float, striking: bool):
	if not _started:
		_started = true
		_start_head = head
	_radius = radius
	_head = head
	_unfolded = unfolded
	_closing = closing
	_striking = striking
	queue_redraw()

func _draw():
	if not _started:
		return
	var fade := 1.0 - 0.9 * smoothstep(0.0, 1.0, _closing)
	var band_alpha := 0.5 if _striking else 0.35
	var edge_alpha := 1.0 if _striking else 0.85
	# Two soft rings: the wide pink band and the thin cream edge
	draw_arc(Vector2.ZERO, _radius, 0.0, TAU, 96, Color(RING_COLOR, band_alpha * fade), lerpf(26.0, 6.0, _unfolded), true)
	draw_arc(Vector2.ZERO, _radius, 0.0, TAU, 96, Color(EDGE_COLOR, edge_alpha * fade), lerpf(7.0, 2.0, _unfolded), true)
	# The towel: a bright arc with a tail that fades behind it (she turns counter-clockwise on the screen, so behind is at larger angles)
	var tail := minf(TAIL_ANGLE, _start_head - _head)
	for step in TAIL_STEPS:
		var from_angle := _head + tail * float(step) / TAIL_STEPS
		var to_angle := _head + tail * float(step + 1) / TAIL_STEPS
		var strength := 1.0 - float(step) / TAIL_STEPS
		draw_arc(Vector2.ZERO, _radius, from_angle, to_angle, 6, Color(EDGE_COLOR, 0.9 * strength * fade), 4.0 + 12.0 * strength, true)
