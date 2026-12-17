@tool
extends "res://addons/godot_ai/testing/test_suite.gd"

var previous_locale: String


func suite_name() -> String:
	return "menu_title"


func setup() -> void:
	previous_locale = TranslationServer.get_locale()


func teardown() -> void:
	TranslationServer.set_locale(previous_locale)


func test_options_artwork_follows_language() -> void:
	TranslationServer.set_locale("it")
	var title := _make_title("menu_options")
	if title == null:
		return
	_assert_artwork(title, "res://Assets/UI/menu_title_options_it.png")
	TranslationServer.set_locale("en")
	_assert_artwork(title, "res://Assets/UI/menu_title_options_en.png")
	TranslationServer.set_locale("it")
	_assert_artwork(title, "res://Assets/UI/menu_title_options_it.png")


func test_every_title_has_a_picture_per_language() -> void:
	for key in ["menu_options", "menu_pause", "menu_victory", "menu_tutorial", "Game Over!", "settings_audio", "settings_video", "settings_game"]:
		for language in ["it", "en"]:
			TranslationServer.set_locale(language)
			var title := _make_title(key)
			if title == null:
				return
			var image := title.get("artwork") as TextureRect
			assert_true(image != null and image.texture != null and image.texture.resource_path.ends_with("_%s.png" % language),
					"Titolo %s senza immagine %s" % [key, language])


func _assert_artwork(title: Label, expected_path: String) -> void:
	var image := title.get("artwork") as TextureRect
	assert_true(image != null and image.texture != null, "Titolo grafico mancante")
	if image != null and image.texture != null:
		assert_eq(image.texture.resource_path, expected_path, "Titolo grafico errato per la lingua")


func _make_title(key: String) -> Label:
	var source := FileAccess.get_file_as_string("res://Scripts/menu_title.gd")
	assert_true(not source.is_empty(), "Script del titolo mancante")
	if source.is_empty():
		return null
	# La suite gira nell'editor: usa lo stesso sorgente come @tool solo in memoria.
	var tool_script := GDScript.new()
	tool_script.source_code = "@tool\n" + source
	var result := tool_script.reload()
	assert_eq(result, OK, "Impossibile caricare lo script del titolo nella fixture")
	if result != OK:
		return null
	var title := Label.new()
	title.text = key
	title.set_script(tool_script)
	track(title)
	(Engine.get_main_loop() as SceneTree).root.add_child(title)
	return title
