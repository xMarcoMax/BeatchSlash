extends HBoxContainer

const BOARD := preload("res://Assets/UI/menu_board_wood.png")
const NAILS := preload("res://Scripts/menu_board_nails.gd")


func _ready() -> void:
	set_notify_transform(true)
	resized.connect(queue_redraw)


func _notification(what: int) -> void:
	if what == NOTIFICATION_TRANSFORM_CHANGED and is_inside_tree():
		queue_redraw()


func _draw() -> void:
	draw_texture_rect(BOARD, Rect2(Vector2.ZERO, size), false)
	NAILS.draw_nails(self, size)
