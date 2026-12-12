@tool
extends "res://addons/godot_ai/testing/test_suite.gd"


func suite_name() -> String:
	return "menu_sea_motion"


func test_sea_materials_are_separate_and_synchronized() -> void:
	var beach := _make_beach()
	if beach == null:
		return
	var water := beach.get("water") as Sprite2D
	var foam := beach.get("foam") as Sprite2D
	assert_true(water != null and foam != null, "Livelli del mare mancanti")
	if water == null or foam == null:
		return
	var water_material := water.material as ShaderMaterial
	var foam_material := foam.material as ShaderMaterial
	assert_true(water_material != null and foam_material != null, "Materiali del mare mancanti")
	if water_material == null or foam_material == null:
		return
	assert_ne(water_material, foam_material, "Acqua e schiuma devono avere materiali distinti")
	assert_eq(water_material.shader.resource_path, "res://Assets/Shaders/menu_sea_motion.gdshader", "Shader delle linee d'acqua")
	assert_eq(foam_material.shader, water_material.shader, "Acqua e schiuma devono usare lo stesso shader")
	assert_true(float(water_material.get_shader_parameter("shimmer")) > 0.0, "I riflessi devono variare")
	assert_eq(float(foam_material.get_shader_parameter("shimmer")), 0.0, "La schiuma non deve sbiadire")
	for seconds in [0.0, 1.5, 6.0]:
		beach.set("elapsed", seconds)
		beach.call("_process", 0.0)
		var expected: float = TAU * float(seconds) / 6.0
		assert_true(absf(float(water_material.get_shader_parameter("cycle")) - expected) < 0.0001, "Fase acqua errata")
		assert_true(absf(float(foam_material.get_shader_parameter("cycle")) - expected) < 0.0001, "Fase schiuma errata")


func test_rock_foam_keeps_its_fixed_bottom() -> void:
	var beach := _make_beach()
	if beach == null:
		return
	var rocks: Array = beach.get("rock_foams")
	assert_eq(rocks.size(), 3, "Devono esistere tre schiume degli scogli")
	if rocks.size() != 3:
		return
	beach.set("elapsed", 1.5)
	beach.call("_process", 0.0)
	for entry in rocks:
		var sprite := entry["sprite"] as Sprite2D
		assert_true(sprite != null, "Schiuma dello scoglio mancante")
		if sprite == null:
			continue
		assert_true(sprite.material == null, "La schiuma dello scoglio non deve usare lo shader del mare")
		var fixed_bottom := sprite.position.y
		var initial_scale := sprite.scale.y
		beach.set("elapsed", 4.5)
		beach.call("_process", 0.0)
		assert_true(is_equal_approx(sprite.position.y, fixed_bottom), "Il bordo inferiore deve restare fermo")
		assert_true(sprite.scale.y > initial_scale, "La schiuma deve estendersi verso l'alto")
		beach.set("elapsed", 1.5)
		beach.call("_process", 0.0)


func _make_beach() -> Node2D:
	var source := FileAccess.get_file_as_string("res://Scripts/menu_beach.gd")
	assert_true(not source.is_empty(), "Script della spiaggia mancante")
	if source.is_empty():
		return null
	var tool_script := GDScript.new()
	tool_script.source_code = "@tool\n" + source
	var result := tool_script.reload()
	assert_eq(result, OK, "Impossibile caricare lo script della spiaggia nella fixture")
	if result != OK:
		return null
	var beach := Node2D.new()
	beach.set_script(tool_script)
	track(beach)
	(Engine.get_main_loop() as SceneTree).root.add_child(beach)
	beach.set_process(false)
	return beach
