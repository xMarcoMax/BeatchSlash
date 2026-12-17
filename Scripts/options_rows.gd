extends RefCounted
## Costruttori delle righe di legno delle pagine Opzioni (etichetta a sinistra, controlli a destra, margine per i chiodi).

const ROW := preload("res://Scripts/menu_wood_row.gd")
const INK := Color(0.23, 0.105, 0.055)
const INK_SHADOW := Color(1, 0.72, 0.33, 0.8)
const PADDING := 70.0
const HEIGHT := 70.0
const DISABLED_DIM := Color(1, 1, 1, 0.45)


## Riga con margine sinistro ed etichetta tradotta; i controlli si aggiungono dopo con add_child e si chiude con `close`
static func row(label_key: String, label_width := 0.0, expand_label := false) -> HBoxContainer:
	var r: HBoxContainer = ROW.new()
	r.custom_minimum_size.y = HEIGHT
	r.add_theme_constant_override("separation", 8)
	r.add_child(_padding())
	var label := ink_label(label_key)
	label.name = "Label"
	label.custom_minimum_size.x = label_width
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	if expand_label:
		label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	r.add_child(label)
	return r


static func close(r: HBoxContainer) -> HBoxContainer:
	r.add_child(_padding())
	return r


static func ink_label(text: String, font_size := -1) -> Label:
	var label := Label.new()
	label.text = text
	label.theme_type_variation = &"BodyLabel"
	label.add_theme_color_override("font_color", INK)
	label.add_theme_color_override("font_shadow_color", INK_SHADOW)
	label.add_theme_constant_override("shadow_offset_x", 1)
	label.add_theme_constant_override("shadow_offset_y", 1)
	if font_size > 0:
		label.add_theme_font_size_override("font_size", font_size)
	return label


## Casella da spuntare, con una piccola etichetta sopra se `label_key` non è vuoto (come il Muto delle righe di volume).
## Restituisce [contenitore da aggiungere alla riga, casella]
static func check_box(label_key := "") -> Array:
	var column := VBoxContainer.new()
	column.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	column.add_theme_constant_override("separation", 0)
	if label_key != "":
		column.add_child(ink_label(label_key, 13))
	var box := CheckBox.new()
	box.set_script(preload("res://Scripts/menu_check_box.gd"))
	box.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	box.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	column.add_child(box)
	return [column, box]


static func option_button(min_width: float) -> OptionButton:
	var button := OptionButton.new()
	button.custom_minimum_size.x = min_width
	button.size_flags_horizontal = Control.SIZE_SHRINK_END
	button.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	return button


static func engraved_button(text_key: String) -> Button:
	var button := Button.new()
	button.set_script(preload("res://Scripts/menu_engraved_button.gd"))
	button.text = text_key
	button.custom_minimum_size.y = HEIGHT
	button.size_flags_vertical = Control.SIZE_EXPAND_FILL
	button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	return button


static func _padding() -> Control:
	var pad := Control.new()
	pad.custom_minimum_size.x = PADDING
	pad.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return pad
