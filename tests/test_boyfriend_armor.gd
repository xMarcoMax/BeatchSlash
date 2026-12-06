@tool
extends "res://addons/godot_ai/testing/test_suite.gd"

const BoyfriendScript = preload("res://Scripts/boyfriend.gd")

func suite_name() -> String:
	return "boyfriend_armor"

func test_damage_taken() -> void:
	if Engine.is_editor_hint():
		skip("Boyfriend non è @tool: eseguire a runtime")
		return
	assert_true(is_equal_approx(BoyfriendScript.damage_taken(10, 0.0, 0.0), 10.0))
	assert_true(is_equal_approx(BoyfriendScript.damage_taken(13, 0.0, 0.615), 5.005))
	assert_true(is_equal_approx(BoyfriendScript.damage_taken(10, 0.5, 0.6), 2.0))
	assert_true(is_equal_approx(BoyfriendScript.damage_taken(1, 0.0, 0.123), 0.877))
	assert_true(is_equal_approx(BoyfriendScript.damage_taken(0, 0.0, 0.0), 0.0))

func test_armor_is_permanent() -> void:
	if Engine.is_editor_hint():
		skip("Boyfriend non è @tool: eseguire a runtime")
		return
	var boy = BoyfriendScript.new()
	for bar in ["Shield", "Health"]:
		for i in 5:
			boy._apply_bonus({"category": "Target", "effect": "armor", "sub_category": bar, "bonus": 0.123})
		boy._on_item_expired({"category": "Target", "effect": "guard", "sub_category": bar, "bonus": 0.5})
	assert_true(is_equal_approx(boy.armor_shield, 0.615))
	assert_true(is_equal_approx(boy.armor_health, 0.615))
	boy.free()
