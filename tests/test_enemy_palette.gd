@tool
extends "res://addons/godot_ai/testing/test_suite.gd"


func suite_name() -> String:
	return "enemy_palette"


func test_every_colour_has_three_tones_and_a_name() -> void:
	for list in [EnemyPalette.HAIR, EnemyPalette.COSTUME]:
		var names = []
		for entry in list:
			assert_eq(entry.tones.size(), 3)
			assert_false(names.has(entry.name), "nome ripetuto: " + entry.name)
			names.append(entry.name)


func test_pick_never_repeats_the_same_colour_on_hair_and_costume() -> void:
	for i in 200:
		var look = EnemyPalette.pick()
		assert_true(look.hair.name != look.costume.name, "stesso colore: " + look.hair.name)


func test_apply_sets_both_shader_parameters() -> void:
	var material = ShaderMaterial.new()
	var look = {"hair": EnemyPalette.HAIR[1], "costume": EnemyPalette.COSTUME[1]}
	EnemyPalette.apply(material, look)
	assert_eq(material.get_shader_parameter("hair_to").size(), 3)
	assert_eq(material.get_shader_parameter("costume_to")[2], look.costume.tones[2])


func test_original_is_the_atlas_colours() -> void:
	var look = EnemyPalette.original()
	assert_eq(look.hair.name, "viola")
	assert_eq(look.costume.name, "verde")
	assert_eq(look.costume.tones[1], Color("3db57d"))


func test_variants_cover_living_enemy_limits() -> void:
	assert_true(EnemyPalette.base_variants().size() >= 7)
	for pair in [["surfer", 8], ["milf", 7], ["lifeguard_melee", 4], ["lifeguard_ranged", 4]]:
		var entry = EnemyClasses.by_id(pair[0])
		var looks = EnemyPalette.variants(EnemyClasses.atlas_look(entry), entry.hair_variants, entry.costume_variants)
		assert_true(looks.size() >= pair[1], pair[0])


func test_boss_pairs_are_fixed() -> void:
	var own = EnemyClasses.atlas_look(EnemyClasses.by_id("boss_melee"))
	var looks = EnemyPalette.boss_variants(own)
	assert_eq(looks.size(), 4)
	assert_eq(looks[0], own)
	assert_eq(looks[1].hair.name, "biondo")
	assert_eq(looks[1].costume.name, "blu")
	assert_eq(looks[2].hair.name, "rosso")
	assert_eq(looks[2].costume.name, "verde")
	assert_eq(looks[3].hair.name, "castano")
	assert_eq(looks[3].costume.name, "bianco")


func test_original_class_pair_is_available() -> void:
	var entry = EnemyClasses.by_id("milf")
	var own = EnemyClasses.atlas_look(entry)
	assert_true(EnemyPalette.variants(own, entry.hair_variants, entry.costume_variants).has(own))
