extends VBoxContainer

const MOTION := "res://Files/menu_motion.json"
const NAILS := preload("res://Scripts/menu_board_nails.gd")
const KNOT := preload("res://Assets/UI/menu_rope_knot.png")
const REFERENCE_WIDTH := 406.0

var frames: Array = []
var fps := 24.0
var elapsed := 0.0
var rows: Array[Control] = []
var origins: Array[Vector2] = []
var source_indices: Array[int] = []
var initialized := false
var initializing := false


func _ready() -> void:
	var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(MOTION))
	frames = data["frames"]
	fps = float(data["fps"])
	visibility_changed.connect(_start_when_visible)
	_start_when_visible()


func _start_when_visible() -> void:
	if initialized or initializing or not is_visible_in_tree():
		return
	initializing = true
	# Let the container finish laying out its children before retaining their positions.
	await get_tree().process_frame
	await get_tree().process_frame
	for child in get_children():
		if child is Control:
			rows.append(child)
			origins.append(child.position)
			child.pivot_offset = child.size * 0.5
	for i in rows.size():
		source_indices.append(roundi(float(i) * 3.0 / maxf(1.0, rows.size() - 1.0)))
	initialized = true
	initializing = false


func _process(delta: float) -> void:
	if not initialized or frames.is_empty():
		return
	elapsed = fmod(elapsed + delta, frames.size() / fps)
	var a: Dictionary = frames[int(elapsed * fps)]
	var b: Dictionary = frames[(int(elapsed * fps) + 1) % frames.size()]
	var weight := fposmod(elapsed * fps, 1.0)
	for i in rows.size():
		var source: int = source_indices[i]
		var quad: Array = a["boards"][source]
		var next: Array = b["boards"][source]
		var base: Array = frames[0]["boards"][source]
		var tl := _lerp_point(quad[0], next[0], weight)
		var tr := _lerp_point(quad[1], next[1], weight)
		var br := _lerp_point(quad[2], next[2], weight)
		var bl := _lerp_point(quad[3], next[3], weight)
		var center := (tl + tr + br + bl) * 0.25
		var base_center := (_point(base[0]) + _point(base[1]) + _point(base[2]) + _point(base[3])) * 0.25
		var base_width := (_point(base[0]).distance_to(_point(base[1])) + _point(base[3]).distance_to(_point(base[2]))) * 0.5
		var base_height := (_point(base[0]).distance_to(_point(base[3])) + _point(base[1]).distance_to(_point(base[2]))) * 0.5
		rows[i].position = origins[i] + (center - base_center) * (size.x / REFERENCE_WIDTH)
		rows[i].rotation = (tr - tl).angle()
		rows[i].scale = Vector2((tl.distance_to(tr) + bl.distance_to(br)) * 0.5 / base_width,
				(tl.distance_to(bl) + tr.distance_to(br)) * 0.5 / base_height)
	queue_redraw()


func _point(value: Array) -> Vector2:
	return Vector2(value[0], value[1])


func _lerp_point(a: Array, b: Array, weight: float) -> Vector2:
	return _point(a).lerp(_point(b), weight)


func _map_rope(point: Vector2) -> Vector2:
	var top := (get_global_transform_with_canvas().affine_inverse() * Vector2.ZERO).y
	var previous_source := 0.0
	var previous_target := top
	for i in rows.size():
		var quad: Array = frames[0]["boards"][source_indices[i]]
		var source_y := (_point(quad[0]).y + _point(quad[3]).y) * 0.5
		var target_y := origins[i].y + rows[i].size.y * 0.5
		if point.y <= source_y:
			var ratio := inverse_lerp(previous_source, source_y, point.y)
			return Vector2(size.x * 0.5 + (point.x - 400.0) * size.x / REFERENCE_WIDTH,
					lerpf(previous_target, target_y, ratio))
		previous_source = source_y
		previous_target = target_y
	return Vector2(size.x * 0.5 + (point.x - 400.0) * size.x / REFERENCE_WIDTH,
			previous_target + (point.y - previous_source) * size.x / REFERENCE_WIDTH)


func _draw() -> void:
	if not initialized or frames.is_empty() or rows.is_empty():
		return
	var frame: Dictionary = frames[int(elapsed * fps)]
	var next: Dictionary = frames[(int(elapsed * fps) + 1) % frames.size()]
	var weight := fposmod(elapsed * fps, 1.0)
	var factor := size.x / REFERENCE_WIDTH
	var rope_shifts: Array = []
	for i in frame["ropes"].size():
		var rope: Array = frame["ropes"][i]
		var next_rope: Array = next["ropes"][i]
		var path := PackedVector2Array()
		for j in rope.size():
			path.append(_map_rope(_lerp_point(rope[j], next_rope[j], weight)))
		var shifts: Array[Vector2] = []
		for row in rows:
			var inset: float = NAILS.INSET if i == 0 else row.size.x - NAILS.INSET
			shifts.append(NAILS.rope_shift(path, row.get_transform() * Vector2(inset, row.size.y * 0.5)))
		rope_shifts.append(shifts)
		for j in path.size():
			path[j].x += NAILS.shift_at(shifts, path[j].y)
		draw_polyline(path, Color("#63351c"), 14.0 * factor, true)
		draw_polyline(path, Color("#b67a3e"), 9.8 * factor, true)
		draw_polyline(path, Color("#ffe1a0"), 4.76 * factor, true)
		_draw_fibers(path, factor)
	for i in frame["knots"].size():
		var at := _map_rope(_lerp_point(frame["knots"][i], next["knots"][i], weight))
		at.x += NAILS.shift_at(rope_shifts[i], at.y)
		var knot_size := Vector2(33.6, 39.2) * factor
		draw_texture_rect(KNOT, Rect2(at - Vector2(knot_size.x * 0.5, knot_size.y * 0.25), knot_size), false)


func _draw_fibers(path: PackedVector2Array, factor: float) -> void:
	var spacing := 12.0 * factor
	var remaining := spacing * 0.5
	var width := 14.0 * factor
	for i in path.size() - 1:
		var delta := path[i + 1] - path[i]
		var length := delta.length()
		if length < 0.001:
			continue
		var tangent := delta / length
		var normal := Vector2(-tangent.y, tangent.x)
		while remaining <= length:
			var center := path[i] + tangent * remaining
			var offset := normal * width * 0.32 + tangent * width * 0.13
			draw_line(center - offset, center + offset, Color("#a36c38"), maxf(1.0, width * 0.11), true)
			remaining += spacing
		remaining -= length
