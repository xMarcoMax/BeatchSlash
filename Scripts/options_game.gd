extends "res://Scripts/options_page.gd"
## Gioco: lingua e nascondere i valori di danno.

var _language: OptionButton


func _build() -> void:
	var language_row := ROWS.row("settings_language", 0.0, true)
	_language = ROWS.option_button(155.0)
	_language.add_item("settings_auto_language")
	_language.add_item("settings_italian")
	_language.add_item("settings_english")
	_language.select(["auto", "it", "en"].find(Global.language_preference))
	_language.item_selected.connect(func(index: int): Global.set_language(["auto", "it", "en"][index]))
	language_row.add_child(_language)
	box.add_child(ROWS.close(language_row))
	var damage_row := ROWS.row("settings_hide_damage", 0.0, true)
	var check := ROWS.check_box()
	var check_box: CheckBox = check[1]
	check_box.button_pressed = Settings.hide_damage_numbers
	check_box.toggled.connect(Settings.set_hide_damage_numbers)
	damage_row.add_child(check[0])
	box.add_child(ROWS.close(damage_row))
