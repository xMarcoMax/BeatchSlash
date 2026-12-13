@tool
extends "res://addons/godot_ai/testing/test_suite.gd"


func suite_name() -> String:
	return "menu_input"


func test_mouse_events_preserve_mouse_focus_after_keyboard_switch() -> void:
	if Engine.is_editor_hint():
		skip("Eseguire nel menu principale tramite game_eval: serve il focus GUI runtime")
		return
	var tree := Engine.get_main_loop() as SceneTree
	var menu = tree.current_scene
	assert_true(menu != null and menu.has_method("_focus_current_page"), "Aprire il menu principale")
	if menu == null or not menu.has_method("_focus_current_page"):
		return
	var previous_focus := tree.root.gui_get_focus_owner()
	var previous_navigation: bool = menu.keyboard_navigation
	var button := Button.new()
	track(button)
	menu.add_child(button)
	button.grab_focus()
	assert_true(button.has_focus(), "Il pulsante di prova deve ricevere il focus")

	menu.keyboard_navigation = true
	var motion := InputEventMouseMotion.new()
	motion.relative = Vector2(1, 0)
	menu._input(motion)
	assert_true(not button.has_focus(), "Il passaggio al mouse deve rilasciare il focus da tastiera")
	assert_true(not menu.keyboard_navigation, "Il mouse deve uscire dalla navigazione da tastiera")

	button.grab_focus()
	var mouse := InputEventMouseButton.new()
	mouse.button_index = MOUSE_BUTTON_LEFT
	for pressed in [true, false]:
		mouse.pressed = pressed
		menu._input(mouse)
		assert_true(button.has_focus(), "Il clic mouse deve conservare il focus durante pressione e rilascio")
	menu._input(motion)
	assert_true(button.has_focus(), "Il movimento del mouse non deve cancellare il focus acquisito dal mouse")

	button.release_focus()
	menu.keyboard_navigation = previous_navigation
	if is_instance_valid(previous_focus):
		previous_focus.grab_focus()
