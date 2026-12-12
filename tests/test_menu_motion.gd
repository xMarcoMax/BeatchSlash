@tool
extends "res://addons/godot_ai/testing/test_suite.gd"


func suite_name() -> String:
	return "menu_motion"


func test_motion_data_and_buttons() -> void:
	var panel := _make_panel()
	if panel == null:
		return
	var frames: Array = panel.get("frames")
	var buttons: Array = panel.get("buttons")
	assert_true(not frames.is_empty(), "I dati del movimento devono essere caricati")
	assert_eq(buttons.size(), 4, "Il menu deve avere quattro pulsanti animati")
	if frames.is_empty() or buttons.size() != 4:
		return
	assert_eq((frames[0] as Dictionary)["boards"].size(), 4, "Ogni fotogramma deve contenere quattro tavole")
	assert_eq((frames[0] as Dictionary)["ropes"].size(), 2, "Ogni fotogramma deve contenere due corde")


func test_buttons_follow_motion_and_emit_index() -> void:
	var panel := _make_panel()
	if panel == null:
		return
	var buttons: Array = panel.get("buttons")
	var pivots: Array = panel.get("pivots")
	if buttons.size() != 4 or pivots.size() != 4 or (panel.get("frames") as Array).is_empty():
		assert_true(false, "Dati o pulsanti del menu mancanti")
		return
	panel.set("elapsed", 0.0)
	panel.call("_update_buttons")
	var positions: Array[Vector2] = []
	var rotations: Array[float] = []
	for pivot in pivots:
		positions.append(pivot.position)
		rotations.append(pivot.rotation)
	panel.set("elapsed", 2.0)
	panel.call("_update_buttons")
	for i in buttons.size():
		var moved: bool = pivots[i].position.distance_to(positions[i]) > 0.001 or absf(pivots[i].rotation - rotations[i]) > 0.0001
		assert_true(moved, "Il pulsante %d deve seguire la propria tavola" % i)
	var selected: Array[int] = []
	panel.connect("selected", func(index: int) -> void: selected.append(index))
	for button in buttons:
		button.emit_signal("pressed")
	assert_eq(selected, [0, 1, 2, 3], "Ogni pulsante deve emettere il proprio indice")


func test_interpolation_is_continuous_between_frames() -> void:
	var panel := _make_panel()
	if panel == null:
		return
	var a := [120.25, 235.75]
	var b := [341.0, 482.5]
	var expected_a: Vector2 = panel.call("_point", a)
	var expected_b: Vector2 = panel.call("_point", b)
	for weight in [0.0, 0.5, 1.0]:
		var actual: Vector2 = panel.call("_point_between", a, b, weight)
		assert_true(actual.distance_to(expected_a.lerp(expected_b, weight)) < 0.0001,
			"L'interpolazione deve rispettare estremi e punto intermedio")

	var pivots: Array = panel.get("pivots")
	var fps: float = panel.get("fps")
	if pivots.size() != 4 or fps <= 0.0:
		assert_true(false, "Perni o frequenza del menu mancanti")
		return
	panel.set("elapsed", 0.0)
	panel.call("_update_buttons")
	var start: Vector2 = pivots[0].position
	panel.set("elapsed", 1.0 / fps)
	panel.call("_update_buttons")
	var end: Vector2 = pivots[0].position
	panel.set("elapsed", 0.5 / fps)
	panel.call("_update_buttons")
	var halfway: Vector2 = pivots[0].position
	assert_true(start.distance_to(end) > 0.001, "I fotogrammi scelti devono avere posizioni diverse")
	assert_true(halfway.distance_to(start.lerp(end, 0.5)) < 0.001,
		"Il perno deve seguire una posizione intermedia, senza scatti tra fotogrammi")


func test_button_translation_keys() -> void:
	var panel := _make_panel()
	if panel == null:
		return
	var buttons: Array = panel.get("buttons")
	var expected := ["menu_new_game", "menu_options", "menu_tutorial", "menu_quit"]
	assert_eq(buttons.size(), expected.size(), "Numero di voci del menu errato")
	if buttons.size() != expected.size():
		return
	var file := FileAccess.open("res://Files/translations.csv", FileAccess.READ)
	assert_true(file != null, "Catalogo delle traduzioni mancante")
	if file == null:
		return
	var entries := {}
	var header := file.get_csv_line()
	var it := header.find("it")
	var en := header.find("en")
	assert_true(it >= 0 and en >= 0, "Il catalogo deve contenere italiano e inglese")
	if it < 0 or en < 0:
		return
	while not file.eof_reached():
		var row := file.get_csv_line()
		if row.size() > maxi(it, en):
			entries[row[0]] = row
	for i in expected.size():
		assert_eq(buttons[i].text, expected[i], "Chiave della voce %d errata" % i)
		assert_true(entries.has(expected[i]), "Traduzione mancante per %s" % expected[i])
		if entries.has(expected[i]):
			assert_true(not entries[expected[i]][it].is_empty() and not entries[expected[i]][en].is_empty(),
				"Servono entrambe le traduzioni di %s" % expected[i])


func _make_panel() -> Control:
	var packed := ResourceLoader.load("res://Scenes/main_menu.tscn", "", ResourceLoader.CACHE_MODE_IGNORE_DEEP) as PackedScene
	assert_true(packed != null, "Scena del menu mancante")
	if packed == null:
		return null
	var scene := packed.instantiate()
	var panel := scene.get_node_or_null("MotionPreview") as Control
	assert_true(panel != null, "Pannello animato mancante nella scena")
	if panel == null:
		scene.free()
		return null
	var scene_labels: Array[String] = []
	scene_labels.assign(panel.get("labels"))
	panel.get_parent().remove_child(panel)
	scene.free()
	track(panel)
	# I test girano nell'editor: usare lo stesso sorgente come script @tool solo in memoria.
	var production := load("res://Scripts/menu_motion.gd") as GDScript
	assert_true(production != null, "Script del menu animato mancante")
	if production == null:
		return null
	var tool_script := GDScript.new()
	tool_script.source_code = "@tool\n" + production.source_code
	var result := tool_script.reload()
	assert_eq(result, OK, "Impossibile caricare lo script del menu nella fixture")
	if result != OK:
		return null
	panel.set_script(tool_script)
	panel.set("labels", scene_labels)
	panel.set_anchors_preset(Control.PRESET_TOP_LEFT)
	panel.size = Vector2(1152, 648)
	(Engine.get_main_loop() as SceneTree).root.add_child(panel)
	panel.set_process(false)
	return panel
