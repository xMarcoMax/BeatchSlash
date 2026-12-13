@tool
extends "res://addons/godot_ai/testing/test_suite.gd"


func suite_name() -> String:
	return "menu_engraved_button"


func test_engraved_text_and_localization() -> void:
	if Engine.is_editor_hint():
		skip("Eseguire nel gioco tramite game_eval: il pulsante usa uno script runtime")
		return
	var button := _make_button()
	if button == null:
		return
	var ink := button.get_node_or_null("EngravedText") as Label
	assert_true(ink != null, "Il pulsante deve mostrare il testo inciso")
	if ink == null:
		return
	assert_eq(ink.mouse_filter, Control.MOUSE_FILTER_IGNORE, "Il testo non deve intercettare il mouse")
	assert_true(ink.get_theme_font("font") == button.get_theme_font("font"), "Il testo deve usare il font del pulsante")
	assert_eq(ink.get_theme_font_size("font_size"), button.get_theme_font_size("font_size"), "Il testo deve conservare la dimensione del pulsante")
	assert_true(ink.get_theme_color("font_color").a > 0.0, "Il testo deve essere visibile")
	assert_true(ink.get_theme_color("font_shadow_color").a > 0.0, "La luce dell'incisione deve essere visibile")
	assert_eq(ink.get_theme_constant("shadow_offset_x"), 1, "La luce deve restare accostata al testo verso destra")
	assert_eq(ink.get_theme_constant("shadow_offset_y"), 1, "La luce deve restare accostata al testo verso il basso")
	assert_eq(button.text, "menu_new_game", "Il pulsante deve conservare la chiave localizzata")
	assert_eq(ink.text, button.text, "Il testo inciso deve seguire il pulsante")
	var old_locale := TranslationServer.get_locale()
	for pair in [["it", "Indietro"], ["en", "Back"]]:
		TranslationServer.set_locale(pair[0])
		button.text = "menu_back"
		button.call("_process", 0.0)
		assert_eq(ink.text, button.text, "Il testo inciso deve seguire i cambi di testo")
		assert_eq(ink.tr(ink.text), pair[1], "Il testo inciso deve tradursi nella lingua corrente")
	TranslationServer.set_locale(old_locale)


func test_engraved_text_tracks_disabled_and_pressed_states() -> void:
	if Engine.is_editor_hint():
		skip("Eseguire nel gioco tramite game_eval: il pulsante usa uno script runtime")
		return
	var button := _make_button()
	if button == null:
		return
	var ink := button.get_node_or_null("EngravedText") as Label
	assert_true(ink != null, "Il pulsante deve mostrare il testo inciso")
	if ink == null:
		return
	var theme := button.theme
	var normal := ink.get_theme_color("font_color")
	button.disabled = true
	button.call("_process", 0.0)
	var disabled_color := ink.get_theme_color("font_color")
	assert_true(disabled_color.is_equal_approx(theme.get_color("font_disabled_color", "Button")), "Il testo disabilitato deve usare il colore previsto")
	assert_true(not disabled_color.is_equal_approx(normal), "Il testo disabilitato deve distinguersi dallo stato normale")
	button.disabled = false
	button.toggle_mode = true
	button.button_pressed = true
	button.call("_process", 0.0)
	assert_true(ink.get_theme_color("font_color").is_equal_approx(theme.get_color("font_pressed_color", "Button")), "Il testo premuto deve usare il colore previsto")
	assert_true(button.focus_mode != Control.FOCUS_NONE, "Il pulsante deve conservare il focus da tastiera")


func _make_button() -> Button:
	var script := load("res://Scripts/menu_engraved_button.gd") as GDScript
	assert_true(script != null, "Script del pulsante inciso mancante")
	if script == null:
		return null
	var button := script.new() as Button
	assert_true(button != null, "Il controllo inciso deve rimanere un Button")
	if button == null:
		return null
	track(button)
	button.theme = load("res://Assets/UI/menu_wood_theme.tres")
	button.text = "menu_new_game"
	button.position = Vector2(-1000, -1000)
	button.size = Vector2(400, 80)
	(Engine.get_main_loop() as SceneTree).root.add_child(button)
	return button
