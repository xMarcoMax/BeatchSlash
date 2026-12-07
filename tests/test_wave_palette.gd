@tool
extends "res://addons/godot_ai/testing/test_suite.gd"


func suite_name() -> String:
	return "wave_palette"


func test_living_enemies_keep_distinct_looks_and_defeated_look_is_reusable() -> void:
	var level = load("res://Scripts/level.gd").new()
	for family in [["base", 7], ["heavy", 2], ["fast", 3], ["influencer", 2], ["surfer", 8], ["milf", 7], ["lifeguard_melee", 4], ["boss_melee", 2]]:
		var keys = []
		for i in family[1]:
			var id: String = family[0]
			if i % 2 and id == "lifeguard_melee":
				id = "lifeguard_ranged"
			elif i % 2 and id == "boss_melee":
				id = "boss_ranged"
			var look = level._choose_wave_look(EnemyClasses.by_id(id), false, keys)
			var key = level._look_key(look)
			assert_false(keys.has(key), "%s ripetuta all'indice %d" % [family[0], i])
			keys.append(key)
	var entry = EnemyClasses.by_id("boss_melee")
	var variants = EnemyPalette.boss_variants(EnemyClasses.atlas_look(entry))
	var occupied = []
	for i in range(1, variants.size()):
		occupied.append(level._look_key(variants[i]))
	var selected = level._choose_wave_look(entry, false, occupied)
	assert_eq(level._look_key(selected), level._look_key(variants[0]), "La combinazione liberata torna disponibile")
	level.free()
