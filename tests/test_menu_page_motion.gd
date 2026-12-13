@tool
extends "res://addons/godot_ai/testing/test_suite.gd"


func suite_name() -> String:
	return "menu_page_motion"


func test_motion_data_loaded_while_hidden() -> void:
	var panel := _panel(4)
	if panel == null:
		return
	var frames: Array = panel.get("frames")
	assert_true(not frames.is_empty(), "I dati del movimento devono essere caricati")
	assert_true(float(panel.get("fps")) > 0.0, "La frequenza deve essere positiva")
	if not frames.is_empty():
		assert_eq((frames[0] as Dictionary)["boards"].size(), 4, "Servono quattro tavole")
		assert_eq((frames[0] as Dictionary)["ropes"].size(), 2, "Servono due corde")


func test_hidden_page_waits_until_visible() -> void:
	for count in [2, 4]:
		var panel := _panel(count)
		if panel == null:
			return
		assert_true(not panel.get("initialized") and not panel.get("initializing"),
				"La pagina nascosta non deve acquisire posizioni premature")
		panel.show()
		assert_true(panel.get("initializing"), "La pagina visibile deve iniziare l'inizializzazione")
		assert_true(not panel.get("initialized"), "Il layout deve attendere i frame del contenitore")


func test_rows_follow_interpolated_motion() -> void:
	var panel := _prepared_panel(4)
	if panel == null:
		return
	var rows: Array = panel.get("rows")
	var fps: float = panel.get("fps")
	if fps <= 0.0 or rows.size() != 4:
		assert_true(false, "Fixture incompleta")
		return
	var starts: Array[Vector2] = []
	var ends: Array[Vector2] = []
	panel.set("elapsed", 0.0)
	panel.call("_process", 0.0)
	for row in rows:
		starts.append(row.position)
	panel.set("elapsed", 1.0 / fps)
	panel.call("_process", 0.0)
	for row in rows:
		ends.append(row.position)
	panel.set("elapsed", 0.5 / fps)
	panel.call("_process", 0.0)
	for i in rows.size():
		assert_true(starts[i].distance_to(ends[i]) > 0.0001, "La tavola %d deve muoversi" % i)
		assert_true(rows[i].position.distance_to(starts[i].lerp(ends[i], 0.5)) < 0.001,
				"La tavola %d deve interpolare tra i fotogrammi" % i)
		assert_true(rows[i].pivot_offset.is_equal_approx(rows[i].size * 0.5),
				"Il contenuto deve ruotare intorno al centro della tavola")


func test_rope_mapping_tracks_rows() -> void:
	for count in [2, 4]:
		var panel := _prepared_panel(count)
		if panel == null:
			return
		var frames: Array = panel.get("frames")
		var indices: Array = panel.get("source_indices")
		var rows: Array = panel.get("rows")
		var origins: Array = panel.get("origins")
		for i in count:
			var quad: Array = frames[0]["boards"][indices[i]]
			var source_y: float = (float(quad[0][1]) + float(quad[3][1])) * 0.5
			var mapped: Vector2 = panel.call("_map_rope", Vector2(400.0, source_y))
			var expected_y: float = origins[i].y + rows[i].size.y * 0.5
			assert_true(absf(mapped.y - expected_y) < 0.001,
					"La corda deve passare all'altezza della tavola %d" % i)
			assert_true(absf(mapped.x - panel.size.x * 0.5) < 0.001,
					"Il centro della corda deve restare al centro del pannello")


func _panel(count: int) -> VBoxContainer:
	var production := load("res://Scripts/menu_page_motion.gd") as GDScript
	assert_true(production != null, "Script del movimento mancante")
	if production == null:
		return null
	var tool_script := GDScript.new()
	tool_script.source_code = "@tool\n" + production.source_code
	var result := tool_script.reload()
	assert_eq(result, OK, "Impossibile compilare lo script nella fixture")
	if result != OK:
		return null
	var panel := VBoxContainer.new()
	track(panel)
	panel.set_script(tool_script)
	panel.size = Vector2(500, 334)
	panel.hide()
	for i in count:
		var row := Control.new()
		row.custom_minimum_size = Vector2(500, 70)
		panel.add_child(row)
	(Engine.get_main_loop() as SceneTree).root.add_child(panel)
	panel.set_process(false)
	return panel


func _prepared_panel(count: int) -> VBoxContainer:
	var panel := _panel(count)
	if panel == null:
		return null
	var rows: Array[Control] = []
	var origins: Array[Vector2] = []
	var indices: Array[int] = []
	for i in count:
		var row := panel.get_child(i) as Control
		row.size = Vector2(500, 70)
		row.position = Vector2(0, i * 80)
		row.pivot_offset = row.size * 0.5
		rows.append(row)
		origins.append(row.position)
		indices.append(roundi(float(i) * 3.0 / maxf(1.0, count - 1.0)))
	panel.set("rows", rows)
	panel.set("origins", origins)
	panel.set("source_indices", indices)
	panel.set("initialized", true)
	return panel
