@tool
extends "res://addons/godot_ai/testing/test_suite.gd"

# Catalogo delle classi di nemiche (Files/enemy_classes.csv) e scelta della classe di ogni nuova nemica (EnemyClasses.pick).

const DRAWS = 2000


func suite_name() -> String:
	return "enemy_classes"


func test_catalog_has_the_decided_values() -> void:
	var expected = {
		"base": [100.0, 1.0, 1.0, 1.4, 18, 1],
		"heavy": [60.0, 2.5, 2.5, 2.8, 36, 5],
		"fast": [210.0, 0.55, 0.5, 0.7, 13, 5],
		"influencer": [120.0, 0.6, 0.8, 2.0, 24, 7],
	}
	assert_eq(EnemyClasses.all().size(), expected.size(), "Numero di classi")
	for id in expected:
		var entry = EnemyClasses.by_id(id)
		var values = expected[id]
		assert_eq(entry.speed, values[0], id + " speed")
		assert_eq(entry.health_mult, values[1], id + " health_mult")
		assert_eq(entry.damage_mult, values[2], id + " damage_mult")
		assert_eq(entry.attack_time, values[3], id + " attack_time")
		assert_eq(entry.coins, values[4], id + " coins")
		assert_eq(entry.min_wave, values[5], id + " min_wave")
	assert_eq(EnemyClasses.base().placeholder_scale, 0.0, "La base usa gli sprite veri")
	assert_eq(EnemyClasses.by_id("heavy").knockback_mult, 0.4, "Spinta della Pesante")
	assert_eq(EnemyClasses.by_id("heavy").max_alive, 2, "Pesanti vive al massimo")
	assert_true(EnemyClasses.by_id("fast").weight > EnemyClasses.by_id("heavy").weight, "Piu' Veloci che Pesanti")
	assert_eq(EnemyClasses.by_id("influencer").attack, "kiss", "Attacco dell'Influencer")
	assert_eq(EnemyClasses.by_id("influencer").max_alive, 3, "Influencer vive al massimo")


func test_class_sprites_and_atlas_tones() -> void:
	var fast = EnemyClasses.by_id("fast")
	assert_true(ResourceLoader.exists(fast.frames), "SpriteFrames della Veloce: " + fast.frames)
	assert_eq(fast.attack_frame, 4, "Fotogramma del bacio della Veloce")
	assert_eq(fast.hair_tones.size(), 3, "Toni dei capelli della Veloce")
	var look = EnemyClasses.atlas_look(fast)
	assert_eq(look.costume.tones[1], Color("d02c2a"), "Tono medio del costume della Veloce")
	assert_true(EnemyClasses.atlas_look(EnemyClasses.base()).is_empty(), "La base usa i toni dell'atlante base")
	assert_eq(EnemyClasses.base().attack_frame, -1, "La base non sincronizza il flirt")
	var influencer = EnemyClasses.by_id("influencer")
	assert_eq(influencer.kiss_from.size(), EnemyClasses.DIRECTIONS.size(), "Un punto di partenza del bacio per direzione")
	assert_true(influencer.kiss_from[0].y < 0, "Il bacio parte sopra l'origine (dalla mano alzata)")
	assert_true(EnemyClasses.base().kiss_from.is_empty(), "La base non lancia baci")
	var material = ShaderMaterial.new()
	EnemyPalette.apply(material, EnemyPalette.original())
	assert_eq(material.get_shader_parameter("hair_from")[1], Color("7043a1"), "Toni di partenza della base")
	EnemyPalette.apply(material, look, look)
	assert_eq(material.get_shader_parameter("costume_from")[0], Color("9c2323"), "Toni di partenza della Veloce")


func test_class_colour_variants_are_natural() -> void:
	var heavy = EnemyClasses.by_id("heavy")
	assert_eq(heavy.hair_variants, ["nero", "ramato", "biondo"], "Capelli della Pesante oltre ai suoi")
	assert_eq(heavy.puff_scale, 1.25, "Sbuffo della Pesante")
	assert_eq(EnemyClasses.base().puff_scale, 0.0, "Sbuffo della base: scala della scena")
	assert_true(EnemyClasses.base().hair_variants.is_empty(), "La base usa le varianti di EnemyPalette.pick")
	for id in ["heavy", "fast", "influencer"]:
		var entry = EnemyClasses.by_id(id)
		var own = EnemyClasses.atlas_look(entry)
		var hair_seen = {}
		var costume_seen = {}
		for i in DRAWS:
			var look = EnemyPalette.pick_variant(own, entry.hair_variants, entry.costume_variants)
			hair_seen[look.hair.name] = true
			costume_seen[look.costume.name] = true
			assert_true(look.hair.name != look.costume.name, id + ": stesso colore su capelli e costume")
		var hair_expected = [id] + entry.hair_variants
		var costume_expected = [id] + entry.costume_variants
		hair_expected.sort()
		costume_expected.sort()
		var hair_names = hair_seen.keys()
		var costume_names = costume_seen.keys()
		hair_names.sort()
		costume_names.sort()
		assert_eq(hair_names, hair_expected, id + ": capelli propri e varianti, tutti e solo")
		assert_eq(costume_names, costume_expected, id + ": costume proprio e varianti, tutti e solo")


func test_special_chance_rises_from_wave_5_to_wave_15() -> void:
	assert_eq(EnemyClasses.special_chance(4), 0.0, "Ondata 4")
	assert_true(is_equal_approx(EnemyClasses.special_chance(5), 0.3), "Ondata 5")
	assert_true(is_equal_approx(EnemyClasses.special_chance(10), 0.4), "Ondata 10")
	assert_true(is_equal_approx(EnemyClasses.special_chance(15), 0.5), "Ondata 15")
	assert_true(is_equal_approx(EnemyClasses.special_chance(25), 0.5), "Ondata 25")


func test_only_base_before_wave_5() -> void:
	for wave in range(1, 5):
		assert_eq(_drawn(wave, {}, false), ["base"], "Ondata %d" % wave)


func test_first_of_wave_is_always_base() -> void:
	assert_eq(_drawn(20, {}, true), ["base"])


func test_influencer_only_from_wave_7() -> void:
	assert_false(_drawn(6, {}, false).has("influencer"), "Ondata 6")
	assert_true(_drawn(7, {}, false).has("influencer"), "Ondata 7")


func test_no_third_heavy() -> void:
	assert_false(_drawn(20, {"heavy": 2}, false).has("heavy"), "Con 2 Pesanti vive")


func test_no_fourth_influencer() -> void:
	var drawn = _drawn(20, {"influencer": 3}, false)
	assert_false(drawn.has("influencer"), "Con 3 Influencer vive")
	assert_true(drawn.has("heavy") and drawn.has("fast"), "Le altre speciali escono ancora")


func test_fast_is_born_in_a_group_of_two_and_never_alone() -> void:
	assert_eq(EnemyClasses.by_id("fast").min_group, 2, "La Veloce nasce a coppie")
	assert_eq(EnemyClasses.by_id("heavy").min_group, 1)
	assert_false(_drawn(20, {}, false, 1).has("fast"), "Con un solo posto libero non esce")
	assert_true(_drawn(20, {}, false, 2).has("fast"), "Con due posti liberi esce")


# Classi uscite in DRAWS estrazioni, senza ripetizioni
func _drawn(wave: int, alive: Dictionary, first: bool, slots_left := 999) -> Array:
	var ids = []
	for i in DRAWS:
		var id = EnemyClasses.pick(wave, alive, first, slots_left).id
		if not ids.has(id):
			ids.append(id)
	ids.sort()
	return ids
