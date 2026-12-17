extends Label

var artwork: TextureRect


func _ready() -> void:
	add_theme_color_override("font_color", Color.TRANSPARENT)
	add_theme_color_override("font_outline_color", Color.TRANSPARENT)
	add_theme_color_override("font_shadow_color", Color.TRANSPARENT)
	artwork = TextureRect.new()
	artwork.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	artwork.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	artwork.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(artwork)
	artwork.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	artwork.offset_left = 90.0
	artwork.offset_right = -90.0
	_update_artwork()


func _notification(what: int) -> void:
	if what == NOTIFICATION_TRANSLATION_CHANGED and is_node_ready():
		_update_artwork()


func _update_artwork() -> void:
	var language := "it" if TranslationServer.get_locale().begins_with("it") else "en"
	# Ogni titolo ha un'immagine per lingua (`_it`, `_en`), anche quando la parola è uguale
	var art := "tutorial"
	match text:
		"menu_options": art = "options"
		"menu_pause": art = "pause"
		"menu_victory": art = "victory"
		"Game Over!": art = "game_over"
		"settings_audio": art = "audio"
		"settings_video": art = "video"
		"settings_game": art = "game"
	artwork.texture = load("res://Assets/UI/menu_title_%s_%s.png" % [art, language])
