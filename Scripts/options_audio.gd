extends "res://Scripts/options_page.gd"
## Audio: volume generale, musica ed effetti. Ogni riga ha slider, valore da 0 a 100 e Muto; silenziando una riga il suo
## slider si spegne (il valore resta e torna quando si toglie il muto).

const PREVIEW_DELAY := 0.15
const VOLUME_STEP := 5

var _preview_timer: Timer
var _rows := {}


func _build() -> void:
	_preview_timer = Timer.new()
	_preview_timer.one_shot = true
	_preview_timer.wait_time = PREVIEW_DELAY
	_preview_timer.timeout.connect(func(): Sfx.play(Sfx.PURCHASE))
	add_child(_preview_timer)
	for entry in [["Master", "settings_volume_master", false], ["Music", "settings_volume_music", false], ["SFX", "settings_volume_sfx", true]]:
		_add_volume_row(entry[0], entry[1], entry[2])


# `preview`: dopo un cambio si sente un effetto di prova (solo per gli effetti: la musica in corso fa già da riscontro, anche per il volume generale)
func _add_volume_row(bus: String, label_key: String, preview: bool) -> void:
	var row := ROWS.row(label_key, 78.0)
	var left := _arrow(false)
	row.add_child(left)
	var slider := HSlider.new()
	slider.max_value = 100
	slider.step = 1
	slider.value = Settings.volume[bus]
	slider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	slider.size_flags_vertical = Control.SIZE_FILL
	slider.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	row.add_child(slider)
	var right := _arrow(true)
	row.add_child(right)
	var number := ROWS.ink_label(str(Settings.volume[bus]))
	number.custom_minimum_size.x = 34
	number.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	number.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	row.add_child(number)
	var mute := ROWS.check_box("settings_mute")
	var mute_box: CheckBox = mute[1]
	mute_box.button_pressed = Settings.muted[bus]
	row.add_child(mute[0])
	box.add_child(ROWS.close(row))
	_rows[bus] = [slider, number, left, right]
	left.stepped.connect(func(): slider.value -= VOLUME_STEP)
	right.stepped.connect(func(): slider.value += VOLUME_STEP)
	_refresh(bus)
	slider.value_changed.connect(func(value: float):
		Settings.set_volume(bus, int(value))
		number.text = str(int(value))
		if preview and not Settings.muted[bus]:
			_preview_timer.start())
	mute_box.toggled.connect(func(on: bool):
		Settings.set_muted(bus, on)
		_refresh(bus))


func _arrow(points_right: bool) -> Button:
	var arrow := Button.new()
	arrow.set_script(preload("res://Scripts/menu_arrow_button.gd"))
	arrow.points_right = points_right
	return arrow


func _refresh(bus: String) -> void:
	var slider: HSlider = _rows[bus][0]
	var number: Label = _rows[bus][1]
	var on: bool = not Settings.muted[bus]
	slider.editable = on
	slider.focus_mode = Control.FOCUS_ALL if on else Control.FOCUS_NONE
	slider.modulate = Color.WHITE if on else ROWS.DISABLED_DIM
	number.modulate = slider.modulate
	for arrow: Button in [_rows[bus][2], _rows[bus][3]]:
		arrow.disabled = not on
		arrow.modulate = slider.modulate
