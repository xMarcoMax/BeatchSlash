@tool
extends "res://addons/godot_ai/testing/test_suite.gd"

# Limite di nemiche vive in campo (Formulas.max_alive).


func suite_name() -> String:
	return "max_alive"


func test_limit_grows_with_the_waves_up_to_the_cap() -> void:
	var formulas = load("res://Scripts/Autoload/Formulas.gd").new()
	assert_eq(formulas.max_alive(1), 6)
	assert_eq(formulas.max_alive(4), 7)
	assert_eq(formulas.max_alive(8), 8)
	assert_eq(formulas.max_alive(24), 12)
	assert_eq(formulas.max_alive(99), 12)
	# le boss non contano: nelle ondate con due boss (20, 25...) il limite è lo stesso delle altre
	assert_eq(formulas.max_alive(20), 11)
	assert_eq(formulas.max_alive(25), 12)
	assert_eq(formulas.max_alive(21), 11)
	formulas.free()


func test_boss_count_per_wave() -> void:
	assert_eq(EnemyClasses.boss_count(1), 0)
	assert_eq(EnemyClasses.boss_count(5), 1)
	assert_eq(EnemyClasses.boss_count(15), 1)
	assert_eq(EnemyClasses.boss_count(19), 0)
	assert_eq(EnemyClasses.boss_count(20), 2)
	assert_eq(EnemyClasses.boss_count(25), 2)
