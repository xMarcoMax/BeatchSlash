extends VBoxContainer

const ROPE := preload("res://Assets/UI/menu_rope.png")
const KNOT := preload("res://Assets/UI/menu_rope_knot.png")
const NAILS := preload("res://Scripts/menu_board_nails.gd")


func _ready() -> void:
	set_notify_transform(true)
	resized.connect(queue_redraw)


func _notification(what: int) -> void:
	if what == NOTIFICATION_TRANSFORM_CHANGED and is_inside_tree():
		queue_redraw()


func _draw() -> void:
	var top := (get_global_transform_with_canvas().affine_inverse() * Vector2.ZERO).y
	var bottom := size.y + 18.0
	# Le corde passano dietro i chiodi delle tavole, così sembrano fissate a quelli
	for x in [NAILS.INSET, size.x - NAILS.INSET]:
		draw_texture_rect(ROPE, Rect2(x - 16.0, top, 32.0, bottom - top), true)
		draw_texture_rect(KNOT, Rect2(x - 24.0, size.y + 4.0, 48.0, 56.0), false)
