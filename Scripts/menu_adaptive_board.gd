extends PanelContainer

const WOOD := preload("res://Assets/UI/menu_text_board_wood.png")
const NAIL := preload("res://Assets/UI/menu_board_nail.png")
const BOARD_SHADER := preload("res://Assets/Shaders/menu_adaptive_board.gdshader")
const ART_SCALE := 0.38
const TALL_HEIGHT := 130.0

# Dimensione minima della tavola; chi la crea può abbassarla prima di aggiungerla all'albero (tavole piccole, come il «Salta» tra le ondate)
var minimum_board_size := Vector2(220, 84)
var nails: Array[Sprite2D] = []


func _ready() -> void:
	var empty := StyleBoxEmpty.new()
	empty.content_margin_left = 62.0
	empty.content_margin_right = 62.0
	empty.content_margin_top = 18.0
	empty.content_margin_bottom = 18.0
	add_theme_stylebox_override("panel", empty)
	custom_minimum_size = custom_minimum_size.max(minimum_board_size)
	var board_material := ShaderMaterial.new()
	board_material.shader = BOARD_SHADER
	board_material.set_shader_parameter("wood", WOOD)
	material = board_material
	for i in 4:
		var nail := Sprite2D.new()
		nail.texture = NAIL
		nail.scale = Vector2.ONE * ART_SCALE
		add_child(nail)
		nails.append(nail)
	resized.connect(_update_board)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_update_board()


func _update_board() -> void:
	if nails.size() != 4:
		return
	material.set_shader_parameter("board_size", size)
	var tall := size.y >= TALL_HEIGHT
	# Nelle tavole basse i chiodi si rimpiccioliscono in proporzione (sempre tondi)
	var factor := clampf(size.y / 84.0, 0.6, 1.0)
	var inset := 38.0 * factor
	for i in 4:
		nails[i].visible = tall or i < 2
		nails[i].scale = Vector2.ONE * ART_SCALE * factor
		var x := inset if i % 2 == 0 else size.x - inset
		var y := (inset if i < 2 else size.y - inset) if tall else size.y * 0.5
		nails[i].position = Vector2(x, y)
	queue_redraw()


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color.WHITE)
