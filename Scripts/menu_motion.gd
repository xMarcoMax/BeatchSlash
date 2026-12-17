extends Control

signal selected(index: int)

@export var labels: Array[String] = []
@export_file("*.json") var motion_path := "res://Files/menu_motion.json"

const BOARD := preload("res://Assets/UI/menu_board_wood.png")
const KNOT := preload("res://Assets/UI/menu_rope_knot.png")
const WOOD_THEME := preload("res://Assets/UI/menu_wood_theme.tres")
const NAILS := preload("res://Scripts/menu_board_nails.gd")
const ENGRAVED_BUTTON := preload("res://Scripts/menu_engraved_button.gd")
const BOARD_REGION := Rect2(0, 0, 1184, 220)
const REFERENCE_BOARD_WIDTH := 406.0
const MENU_BOARD_WIDTH := 520.0
const VERTICAL_SCALE := 458.0 / REFERENCE_BOARD_WIDTH
const MENU_OFFSET_Y := 53.0
const BUTTON_SIZE := Vector2(520, 78)

var frames: Array = []
var reference_size := Vector2(800, 800)
var fps := 24.0
var elapsed := 0.0
var buttons: Array[Button] = []
var pivots: Array[Node2D] = []


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	theme = WOOD_THEME
	var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(motion_path))
	frames = data["frames"]
	reference_size = Vector2(data["size"][0], data["size"][1])
	fps = float(data["fps"])
	for i in labels.size():
		var pivot := Node2D.new()
		add_child(pivot)
		pivots.append(pivot)
		var button := ENGRAVED_BUTTON.new()
		button.theme = WOOD_THEME
		button.text = labels[i]
		button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		var empty := StyleBoxEmpty.new()
		for style in ["normal", "hover", "pressed", "disabled"]:
			button.add_theme_stylebox_override(style, empty)
		button.pressed.connect(_button_pressed.bind(i))
		pivot.add_child(button)
		button.size = BUTTON_SIZE
		button.position = -BUTTON_SIZE * 0.5
		buttons.append(button)
	_update_buttons()


func _button_pressed(index: int) -> void:
	selected.emit(index)


func _process(delta: float) -> void:
	if frames.is_empty():
		return
	elapsed = fmod(elapsed + delta, frames.size() / fps)
	_update_buttons()
	queue_redraw()


func _frame() -> Dictionary:
	return frames[mini(int(elapsed * fps), frames.size() - 1)]


func _next_frame() -> Dictionary:
	return frames[(int(elapsed * fps) + 1) % frames.size()]


func _frame_blend() -> float:
	return fposmod(elapsed * fps, 1.0)


func _point(value: Array) -> Vector2:
	var point := Vector2(value[0], value[1]) - reference_size * 0.5
	return point * Vector2(MENU_BOARD_WIDTH / REFERENCE_BOARD_WIDTH, VERTICAL_SCALE) + size * 0.5 + Vector2(0, MENU_OFFSET_Y)


func _point_between(value_a: Array, value_b: Array, weight: float) -> Vector2:
	return _point(value_a).lerp(_point(value_b), weight)


func _update_buttons() -> void:
	if frames.is_empty():
		return
	var quads: Array = _frame()["boards"]
	var next_quads: Array = _next_frame()["boards"]
	var weight := _frame_blend()
	for i in mini(buttons.size(), quads.size()):
		var quad: Array = quads[i]
		var next_quad: Array = next_quads[i]
		var a := _point_between(quad[0], next_quad[0], weight)
		var b := _point_between(quad[1], next_quad[1], weight)
		var c := _point_between(quad[2], next_quad[2], weight)
		var d := _point_between(quad[3], next_quad[3], weight)
		var board_size := Vector2((a.distance_to(b) + d.distance_to(c)) * 0.5, (a.distance_to(d) + b.distance_to(c)) * 0.5)
		var pivot := pivots[i]
		pivot.position = (a + b + c + d) * 0.25
		pivot.rotation = (b - a).angle()
		pivot.scale = board_size / BUTTON_SIZE


func _draw() -> void:
	if frames.is_empty():
		return
	var frame := _frame()
	var next_frame := _next_frame()
	var weight := _frame_blend()
	var scale_factor := VERTICAL_SCALE
	var rope_shifts: Array = []
	for i in frame["ropes"].size():
		var rope: Array = frame["ropes"][i]
		var next_rope: Array = next_frame["ropes"][i]
		var path := PackedVector2Array()
		for j in rope.size():
			path.append(_point_between(rope[j], next_rope[j], weight))
		var shifts := _nail_shifts(path, i, weight)
		rope_shifts.append(shifts)
		for j in path.size():
			path[j].x += NAILS.shift_at(shifts, path[j].y)
		draw_polyline(path, Color("#63351c"), 14.0 * scale_factor, true)
		draw_polyline(path, Color("#b67a3e"), 9.8 * scale_factor, true)
		draw_polyline(path, Color("#ffe1a0"), 4.76 * scale_factor, true)
		_draw_fibers(path, scale_factor)
	for i in frame["knots"].size():
		var at := _point_between(frame["knots"][i], next_frame["knots"][i], weight)
		at.x += NAILS.shift_at(rope_shifts[i], at.y)
		var knot_size := Vector2(33.6, 39.2) * scale_factor
		draw_texture_rect(KNOT, Rect2(at - Vector2(knot_size.x * 0.5, knot_size.y * 0.25), knot_size), false)
	var uv := PackedVector2Array([
		BOARD_REGION.position / BOARD.get_size(),
		(BOARD_REGION.position + Vector2(BOARD_REGION.size.x, 0)) / BOARD.get_size(),
		BOARD_REGION.end / BOARD.get_size(),
		(BOARD_REGION.position + Vector2(0, BOARD_REGION.size.y)) / BOARD.get_size(),
	])
	for i in frame["boards"].size():
		var quad: Array = frame["boards"][i]
		var next_quad: Array = next_frame["boards"][i]
		var points := PackedVector2Array()
		for j in quad.size():
			points.append(_point_between(quad[j], next_quad[j], weight))
		var tint := Color.WHITE
		if i < buttons.size() and buttons[i].button_pressed:
			tint = Color(0.82, 0.75, 0.65)
		elif i < buttons.size() and buttons[i].is_hovered():
			tint = Color(1.12, 1.08, 0.94)
		draw_polygon(points, PackedColorArray([tint, tint, tint, tint]), uv, BOARD)


# Punto del chiodo `side` (0 sinistro, 1 destro) della tavola `board` nel fotogramma corrente
func _nail_point(board: int, side: int, weight: float) -> Vector2:
	var quad: Array = _frame()["boards"][board]
	var next_quad: Array = _next_frame()["boards"][board]
	var along := NAILS.INSET / BUTTON_SIZE.x
	if side == 1:
		along = 1.0 - along
	var top := _point_between(quad[0], next_quad[0], weight).lerp(_point_between(quad[1], next_quad[1], weight), along)
	var bottom := _point_between(quad[3], next_quad[3], weight).lerp(_point_between(quad[2], next_quad[2], weight), along)
	return top.lerp(bottom, 0.5)


# Spostamenti orizzontali (y, dx) che fanno passare la corda `rope` dai chiodi di ogni tavola
func _nail_shifts(path: PackedVector2Array, rope: int, weight: float) -> Array[Vector2]:
	var shifts: Array[Vector2] = []
	for board in buttons.size():
		shifts.append(NAILS.rope_shift(path, _nail_point(board, rope, weight)))
	return shifts


func _draw_fibers(path: PackedVector2Array, scale_factor: float) -> void:
	var spacing := 12.0 * scale_factor
	var remaining := spacing * 0.5
	var width := 14.0 * scale_factor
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
