extends Control
## Chiodi di una tavola dei menù: due dischi sempre tondi, mai deformati dalla dimensione della tavola.
## Le tavole non hanno più i chiodi nel disegno: li disegna questo script con scala uniforme, anche quando la tavola
## (o un suo genitore) è scalata in modo diverso sui due assi, come nelle animazioni del menù principale.

const NAIL := preload("res://Assets/UI/menu_board_nail.png")
const ART_SCALE := 0.38
const INSET := 38.0


# Disegna i due chiodi sulla tavola di dimensione `board_size` dell'elemento `item`
static func draw_nails(item: CanvasItem, board_size: Vector2) -> void:
	var scale_on_screen := item.get_global_transform_with_canvas().get_scale().abs().max(Vector2(0.001, 0.001))
	var uniform := (scale_on_screen.x + scale_on_screen.y) * 0.5
	var nail_size := NAIL.get_size() * ART_SCALE * Vector2(uniform / scale_on_screen.x, uniform / scale_on_screen.y)
	for x in [INSET, board_size.x - INSET]:
		item.draw_texture_rect(NAIL, Rect2(Vector2(x, board_size.y * 0.5) - nail_size * 0.5, nail_size), false)


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	set_notify_transform(true)
	resized.connect(queue_redraw)


func _notification(what: int) -> void:
	if what == NOTIFICATION_TRANSFORM_CHANGED and is_inside_tree():
		queue_redraw()


func _draw() -> void:
	draw_nails(self, size)
