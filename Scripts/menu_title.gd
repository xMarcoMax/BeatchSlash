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
	var path := "res://Assets/UI/menu_title_tutorial.png"
	var language := "it" if TranslationServer.get_locale().begins_with("it") else "en"
	match text:
		"menu_options": path = "res://Assets/UI/menu_title_options_%s.png" % language
		"menu_pause": path = "res://Assets/UI/menu_title_pause_%s.png" % language
		"menu_victory": path = "res://Assets/UI/menu_title_victory_%s.png" % language
		"Game Over!": path = "res://Assets/UI/menu_title_game_over.png"
	artwork.texture = load(path)
