extends Button
## Freccia piccola per le righe delle tavole (a sinistra o a destra di uno slider). Tenendola premuta ripete: emette `stepped`
## al primo contatto, dopo REPEAT_DELAY e poi ogni REPEAT_EVERY secondi.

signal stepped

const INK := Color(0.23, 0.105, 0.055)
const INK_HOVER := Color(0.42, 0.19, 0.06)
const SHADOW := Color(1, 0.72, 0.33, 0.8)
const REPEAT_DELAY := 0.4
const REPEAT_EVERY := 0.07

@export var points_right := true

var _timer: Timer


func _ready() -> void:
	custom_minimum_size = Vector2(22, 30)
	focus_mode = Control.FOCUS_ALL
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	var empty := StyleBoxEmpty.new()
	for style in ["normal", "hover", "pressed", "disabled", "hover_pressed"]:
		add_theme_stylebox_override(style, empty)
	_timer = Timer.new()
	_timer.one_shot = true
	_timer.timeout.connect(_repeat)
	add_child(_timer)
	button_down.connect(_press)
	button_up.connect(_timer.stop)
	mouse_entered.connect(queue_redraw)
	mouse_exited.connect(queue_redraw)


func _press() -> void:
	stepped.emit()
	_timer.start(REPEAT_DELAY)


func _repeat() -> void:
	if button_pressed and not disabled:
		stepped.emit()
		_timer.start(REPEAT_EVERY)


func _draw() -> void:
	var c := size * 0.5 + (Vector2(0, 1) if button_pressed else Vector2.ZERO)
	var dir := 1.0 if points_right else -1.0
	var tri := PackedVector2Array([c + Vector2(-5 * dir, -8), c + Vector2(-5 * dir, 8), c + Vector2(6 * dir, 0)])
	var shadow := PackedVector2Array()
	for p in tri:
		shadow.append(p + Vector2(1, 1))
	draw_colored_polygon(shadow, SHADOW)
	draw_colored_polygon(tri, INK_HOVER if is_hovered() and not disabled else INK)
	if has_focus():
		draw_polyline(PackedVector2Array([tri[0], tri[1], tri[2], tri[0]]), Color(1, 0.9, 0.55), 1.5)
