extends HBoxContainer

const BOARD := preload("res://Assets/UI/ability_beam.png")


func _ready() -> void:
	resized.connect(queue_redraw)


func _draw() -> void:
	draw_texture_rect_region(BOARD, Rect2(Vector2.ZERO, size), Rect2(35, 517, 1184, 220))
