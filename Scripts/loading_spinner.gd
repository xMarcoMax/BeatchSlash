class_name LoadingSpinner
extends Control
## Indicatore di caricamento: arco che ruota, in basso a destra sullo schermo nero.

const SIZE := 56.0
const COLOR := Color(1.0, 0.82, 0.45)

func _init() -> void:
	custom_minimum_size = Vector2(SIZE, SIZE)
	mouse_filter = Control.MOUSE_FILTER_IGNORE

func _ready() -> void:
	set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	offset_left = -SIZE - 36.0
	offset_top = -SIZE - 36.0
	offset_right = -36.0
	offset_bottom = -36.0

func _process(_delta: float) -> void:
	queue_redraw()

func _draw() -> void:
	var start := Time.get_ticks_msec() / 1000.0 * TAU * 0.9
	draw_arc(Vector2(SIZE, SIZE) * 0.5, SIZE * 0.42, start, start + TAU * 0.7, 32, COLOR, 7.0, true)
