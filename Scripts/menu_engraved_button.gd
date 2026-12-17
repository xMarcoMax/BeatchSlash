extends Button

const LIGHT := Color(1.0, 0.77, 0.42, 0.95)
const STATES := ["font_color", "font_hover_color", "font_pressed_color", "font_disabled_color", "font_focus_color", "font_hover_pressed_color", "font_outline_color"]

const NAILS := preload("res://Scripts/menu_board_nails.gd")

var ink: Label
var nails: Control
var ink_colors: Dictionary = {}
var last_color := Color.TRANSPARENT


func _ready() -> void:
	for key in STATES:
		ink_colors[key] = get_theme_color(key)
	nails = Control.new()
	nails.name = "Nails"
	nails.set_script(NAILS)
	add_child(nails)
	ink = Label.new()
	ink.name = "EngravedText"
	ink.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ink.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	ink.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	ink.clip_text = true
	ink.text = text
	ink.add_theme_font_override("font", get_theme_font("font"))
	ink.add_theme_font_size_override("font_size", get_theme_font_size("font_size"))
	ink.add_theme_color_override("font_shadow_color", LIGHT)
	ink.add_theme_constant_override("shadow_offset_x", 1)
	ink.add_theme_constant_override("shadow_offset_y", 1)
	add_child(ink)
	ink.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for key in STATES:
		add_theme_color_override(key, Color.TRANSPARENT)
	_update_ink()


func _process(_delta: float) -> void:
	if ink.text != text:
		ink.text = text
	_update_ink()


func _update_ink() -> void:
	var key := "font_color"
	if disabled:
		key = "font_disabled_color"
	elif button_pressed:
		key = "font_hover_pressed_color" if is_hovered() else "font_pressed_color"
	elif is_hovered():
		key = "font_hover_color"
	elif has_focus():
		key = "font_focus_color"
	# I chiodi seguono lo stato della tavola come il disegno prima: più scuri se premuto o disabilitato, più chiari al passaggio
	nails.modulate = Color(0.65, 0.62, 0.58, 0.8) if disabled else (Color(0.82, 0.75, 0.65) if button_pressed else (Color(1.12, 1.08, 0.94) if is_hovered() else Color.WHITE))
	var color: Color = ink_colors[key]
	if color != last_color:
		ink.add_theme_color_override("font_color", color)
		ink.add_theme_color_override("font_shadow_color", Color(LIGHT, LIGHT.a * color.a))
		last_color = color
