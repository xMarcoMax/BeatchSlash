@tool
extends "res://addons/godot_ai/testing/test_suite.gd"

const CATALOG_PATH = "res://Tools/pixelorama/props_animation_catalog.json"
const FOOTPRINTS_PATH = "res://Tools/pixelorama/props.json"
const SCENES_DIR = "res://Objects/Props/"

func suite_name() -> String:
	return "prop_animations"


func _read_json(path: String) -> Dictionary:
	var file := FileAccess.open(path, FileAccess.READ)
	assert_true(file != null, "Impossibile aprire " + path)
	if file == null:
		return {}
	var data = JSON.parse_string(file.get_as_text())
	assert_true(data is Dictionary, "JSON non valido: " + path)
	return data if data is Dictionary else {}


func test_animated_props_and_collisions() -> void:
	if Engine.is_editor_hint():
		skip("Le animazioni dei props richiedono il runtime")
		return
	var catalog := _read_json(CATALOG_PATH)
	var footprints := _read_json(FOOTPRINTS_PATH)
	if catalog.is_empty() or footprints.is_empty():
		return
	var items: Array = catalog.get("items", [])
	assert_eq(items.size(), 24, "Tutte le 24 varianti animate sono nel catalogo")
	var scene_dir := OS.get_environment("PROP_ANIM_SCENES_DIR")
	if scene_dir.is_empty():
		scene_dir = SCENES_DIR
	if not scene_dir.ends_with("/"):
		scene_dir += "/"
	var seen := {}
	for item in items:
		var name: String = item["name"]
		assert_false(seen.has(name), "Nome ripetuto: " + name)
		seen[name] = true
		assert_true(footprints.has(name), "Metadati mancanti: " + name)
		if not footprints.has(name):
			continue
		var path := scene_dir + name + ".tscn"
		var scene := ResourceLoader.load(path, "PackedScene", ResourceLoader.CACHE_MODE_IGNORE_DEEP) as PackedScene
		assert_true(scene != null, "Scena mancante: " + path)
		if scene == null:
			continue
		var prop := scene.instantiate()
		track(prop)
		(Engine.get_main_loop() as SceneTree).root.add_child(prop)
		var body := prop.get_node_or_null("Sprite2D") as AnimatedSprite2D
		var stationary := prop.get_node_or_null("Stationary") as Sprite2D
		assert_true(body != null and stationary != null, name + ": corpo e parte fissa")
		if body == null or stationary == null:
			continue
		var shadow := body.get_node_or_null("Shadow") as AnimatedSprite2D
		assert_true(shadow != null, name + ": ombra animata")
		if shadow == null:
			continue
		assert_eq(stationary.position, body.position, name + ": posizione comune")
		assert_eq(stationary.scale, body.scale, name + ": scala comune")
		assert_eq(stationary.offset, body.offset, name + ": appoggio comune")
		assert_false(body.centered, name + ": corpo con appoggio esplicito")
		assert_eq(shadow.offset, body.offset, name + ": appoggio ombra")
		assert_eq(shadow.sprite_frames, body.sprite_frames, name + ": fotogrammi condivisi")
		assert_eq(body.animation, &"wind", name + ": animazione avviata")
		assert_false(body.is_playing(), name + ": pausa iniziale")
		assert_eq(shadow.animation, body.animation, name + ": animazione ombra")
		assert_eq(shadow.z_index, -1, name + ": ombra a terra")
		assert_false(shadow.z_as_relative, name + ": profondità ombra assoluta")
		assert_true(body.speed_scale >= 0.65 and body.speed_scale <= 0.8, name + ": velocità per istanza")
		var frames := body.sprite_frames
		assert_true(frames != null and frames.has_animation(&"wind"), name + ": animazione disponibile")
		if frames != null and frames.has_animation(&"wind"):
			var count := frames.get_frame_count(&"wind")
			assert_eq(count, 8, name + ": numero di fotogrammi")
			for frame in range(count):
				body.frame = frame
				assert_eq(shadow.frame, frame, name + ": ombra sincronizzata al fotogramma %d" % frame)
				if shadow.sprite_frames != null and shadow.animation == &"wind" and body.animation == &"wind" and frame < shadow.sprite_frames.get_frame_count(&"wind"):
					assert_eq(shadow.sprite_frames.get_frame_texture(shadow.animation, frame),
						frames.get_frame_texture(body.animation, frame), name + ": texture ombra")
		var collision := prop.get_node_or_null("CollisionPolygon2D") as CollisionPolygon2D
		var footprint: Array = footprints[name].get("footprint", [])
		assert_eq(collision != null, not footprint.is_empty(), name + ": presenza collisione")
		if collision != null and not footprint.is_empty():
			assert_true(prop is StaticBody2D and prop.is_in_group("solid_prop"), name + ": corpo solido")
			if prop is StaticBody2D:
				assert_eq(prop.collision_layer, 1, name + ": livello collisione")
				assert_eq(prop.collision_mask, 0, name + ": maschera collisione")
			var expected := PackedVector2Array()
			for point in footprint:
				expected.append(Vector2(float(point[0]) * 4.0, float(point[1]) * 4.0))
			assert_eq(collision.polygon, expected, name + ": impronta invariata")
			assert_eq(collision.position, Vector2(0, 52), name + ": posizione collisione invariata")
		prop.free()
