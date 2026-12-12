@tool
extends "res://addons/godot_ai/testing/test_suite.gd"


func suite_name() -> String:
	return "menu_adaptive_board"


func test_board_minimum_grows_with_content() -> void:
	var board := _make_board()
	if board == null:
		return
	var content := Control.new()
	content.custom_minimum_size = Vector2(30, 20)
	board.add_child(content)
	var short_size := board.get_combined_minimum_size()
	content.custom_minimum_size = Vector2(400, 160)
	var long_size := board.get_combined_minimum_size()
	assert_gt(long_size.x, short_size.x, "La tavola deve allargarsi con il contenuto")
	assert_gt(long_size.y, short_size.y, "La tavola deve alzarsi con il contenuto")
	assert_true(long_size.x >= 400 and long_size.y >= 160, "Il contenuto deve restare dentro la tavola")


func test_nails_change_at_height_threshold() -> void:
	var board := _make_board()
	if board == null:
		return
	var nails: Array = board.get("nails")
	assert_eq(nails.size(), 4, "La tavola deve avere quattro chiodi disponibili")
	if nails.size() != 4:
		return
	for height in [129.0, 130.0, 180.0]:
		board.size = Vector2(400, height)
		board.call("_update_board")
		var visible := 0
		for nail in nails:
			if nail.visible:
				visible += 1
		assert_eq(visible, 2 if height < 130.0 else 4, "Numero di chiodi errato a altezza %s" % height)
		if height >= 130.0:
			assert_true(nails[2].position.y > nails[0].position.y, "I chiodi inferiori devono stare sotto quelli superiori")


func _make_board() -> Control:
	var source := FileAccess.get_file_as_string("res://Scripts/menu_adaptive_board.gd")
	assert_true(not source.is_empty(), "Script della tavola mancante")
	if source.is_empty():
		return null
	# La suite gira nell'editor: usa lo stesso sorgente come @tool solo in memoria.
	var tool_script := GDScript.new()
	tool_script.source_code = "@tool\n" + source
	var result := tool_script.reload()
	assert_eq(result, OK, "Impossibile caricare lo script della tavola nella fixture")
	if result != OK:
		return null
	var board := PanelContainer.new()
	board.set_script(tool_script)
	track(board)
	(Engine.get_main_loop() as SceneTree).root.add_child(board)
	return board
