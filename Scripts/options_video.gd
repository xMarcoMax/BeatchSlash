extends "res://Scripts/options_page.gd"
## Video: modalità dello schermo (schermo intero, schermo intero finestrato, finestra).

var _mode: OptionButton


func _build() -> void:
	var mode_row := ROWS.row("settings_window_mode", 80.0, true)
	_mode = ROWS.option_button(190.0)
	for key in ["settings_mode_fullscreen", "settings_mode_borderless", "settings_mode_windowed"]:
		_mode.add_item(key)
	_mode.select(Settings.window_mode)
	_mode.item_selected.connect(Settings.set_window_mode)
	mode_row.add_child(_mode)
	box.add_child(ROWS.close(mode_row))
