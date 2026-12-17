extends CheckBox
## Casella delle tavole dei menù: un incavo nel legno (come la scanalatura degli slider) con una spunta color crema quando
## è attiva. Sostituisce l'icona del tema, che sulla tavola sembrava un disegno appoggiato.

const SIZE_PX := 24.0
const GROOVE := Color(0.24, 0.085, 0.025)
const RIM := Color(0.65, 0.32, 0.1)
const CHECK := Color(1.0, 0.89, 0.66)
const HOVER_GROOVE := Color(0.33, 0.13, 0.04)

var _groove := StyleBoxFlat.new()


func _ready() -> void:
	custom_minimum_size = Vector2(SIZE_PX, SIZE_PX)
	# L'icona standard resta ma invisibile: la casella la disegna `_draw`
	for icon in ["checked", "unchecked", "checked_disabled", "unchecked_disabled"]:
		add_theme_icon_override(icon, ImageTexture.create_from_image(Image.create_empty(1, 1, false, Image.FORMAT_RGBA8)))
	_groove.set_corner_radius_all(5)
	_groove.set_border_width_all(2)
	_groove.border_width_top = 1
	_groove.border_color = RIM
	toggled.connect(func(_on): queue_redraw())
	mouse_entered.connect(queue_redraw)
	mouse_exited.connect(queue_redraw)


func _draw() -> void:
	var box := Rect2((size - Vector2(SIZE_PX, SIZE_PX)) * 0.5, Vector2(SIZE_PX, SIZE_PX))
	_groove.bg_color = HOVER_GROOVE if is_hovered() and not disabled else GROOVE
	draw_style_box(_groove, box)
	if button_pressed:
		var c := box.get_center()
		var k := SIZE_PX / 30.0
		var tick := PackedVector2Array([c + Vector2(-8, 0) * k, c + Vector2(-2, 7) * k, c + Vector2(9, -8) * k])
		draw_polyline(tick, Color(0, 0, 0, 0.35), 5.0 * k, true)
		draw_polyline(tick, CHECK, 3.5 * k, true)
