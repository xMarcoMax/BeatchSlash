@tool
extends "res://addons/godot_ai/testing/test_suite.gd"

const EnemyScript = preload("res://Scripts/enemy.gd")

func suite_name() -> String:
	return "enemy_screen_visibility"

func test_only_visible_body_alpha_counts() -> void:
	if Engine.is_editor_hint():
		skip("Enemy non è @tool: eseguire il test a runtime")
		return
	var image := Image.create_empty(4, 4, false, Image.FORMAT_RGBA8)
	image.fill(Color.TRANSPARENT)
	image.set_pixel(1, 1, Color(1, 1, 1, 1))
	image.set_pixel(2, 1, Color(1, 1, 1, 0.38))
	var texture := ImageTexture.create_from_image(image)
	var pixels: PackedVector2Array = EnemyScript._visible_body_pixels(texture)
	assert_eq(pixels.size(), 1, "L'ombra semitrasparente non deve contare")
	assert_eq(pixels[0], Vector2(1, 1), "Deve contare il solo pixel del corpo")

func test_pixel_must_overlap_screen_even_when_rotated() -> void:
	if Engine.is_editor_hint():
		skip("Enemy non è @tool: eseguire il test a runtime")
		return
	var screen := Rect2(0, 0, 10, 10)
	assert_false(EnemyScript._pixel_intersects_screen(Transform2D.IDENTITY, Vector2(-1, 2), screen), "Il bordo senza sovrapposizione resta fuori")
	assert_true(EnemyScript._pixel_intersects_screen(Transform2D.IDENTITY, Vector2(-0.5, 2), screen), "Un pixel parzialmente visibile conta")
	var rotated := Transform2D(PI / 4.0, Vector2(-0.65, -0.9))
	assert_false(EnemyScript._pixel_intersects_screen(rotated, Vector2.ZERO, screen), "Il rettangolo del pixel ruotato non basta se il pixel resta fuori")

func test_camera_transform_and_hud_bands() -> void:
	if Engine.is_editor_hint():
		skip("Enemy non è @tool: eseguire il test a runtime")
		return
	var screen := EnemyScript._screen_between_bands(Rect2(0, 0, 100, 100), 10, 90)
	var camera := Transform2D(Vector2(2, 0), Vector2(0, 2), Vector2(40, 50))
	assert_false(EnemyScript._pixel_intersects_screen(camera, Vector2(0, -21), screen), "Il pixel coperto dalla fascia superiore non conta")
	assert_true(EnemyScript._pixel_intersects_screen(camera, Vector2(0, -15), screen), "Il pixel trasformato dalla camera dentro l'area visibile conta")
	assert_false(EnemyScript._pixel_intersects_screen(camera, Vector2(0, 21), screen), "Il pixel coperto dalla fascia inferiore non conta")
