extends Control

signal back_requested

const HANGING_BOARDS = preload("res://Scripts/menu_hanging_boards.gd")

# Pagina per il menu di pausa: stesse voci, ma tavole e corde ferme come nel resto della pausa (senza il movimento del menù
# principale). Lo script della scatola va cambiato prima che la scena entri nell'albero, così quello animato non parte mai.
static func create_static() -> Control:
	var page: Control = load("res://Scenes/options.tscn").instantiate()
	page.get_node("VBoxContainer").set_script(HANGING_BOARDS)
	return page

@onready var main_volume = $VBoxContainer/VolumeOptions/HSlider
@onready var language_select: OptionButton = $VBoxContainer/LanguageOptions/LanguageSelect

func _ready():
	$VBoxContainer/Back.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	$VBoxContainer/LanguageOptions/LanguageSelect.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	$VBoxContainer/VolumeOptions/MuteOption/MuteVolume.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	main_volume.value = db_to_linear(AudioServer.get_bus_volume_db(0))
	language_select.add_item("settings_auto_language")
	language_select.add_item("settings_italian")
	language_select.add_item("settings_english")
	language_select.select(["auto", "it", "en"].find(Global.language_preference))
	language_select.item_selected.connect(_on_language_selected)

func _on_language_selected(index: int) -> void:
	Global.set_language(["auto", "it", "en"][index])

func _on_h_slider_value_changed(value):
	AudioServer.set_bus_volume_db(0, linear_to_db(main_volume.value))

func _on_mute_volume_toggled(toggled_on):
	AudioServer.set_bus_mute(0, toggled_on)

func _on_back_pressed():
	if back_requested.get_connections().is_empty():
		get_tree().change_scene_to_file("res://Scenes/main_menu.tscn")
	else:
		back_requested.emit()
