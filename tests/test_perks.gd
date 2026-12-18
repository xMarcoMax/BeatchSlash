@tool
extends "res://addons/godot_ai/testing/test_suite.gd"

# Oggetti con effetto fisso (Perks): tabella dei livelli di Files/item_levels.csv, valori derivati e descrizioni dei livelli.


func suite_name() -> String:
	return "perks"


func setup() -> void:
	Perks.reset()


func teardown() -> void:
	Perks.reset()


func test_nothing_owned_changes_nothing() -> void:
	assert_eq(Perks.crit_chance(), 0.0, "Nessun critico")
	assert_false(Perks.roll_crit("ball"), "Nessun critico senza oggetto")
	assert_eq(Perks.cooldown_mult(), 1.0, "Ricariche invariate")
	assert_eq(Perks.fatigue_max_mult(), 1.0, "Fatica massima invariata")
	assert_eq(Perks.bars_max_mult(), 1.0, "Barre invariate")
	assert_eq(Perks.coin_bonus(), 0.0, "Nessun bonus monete")
	assert_eq(Perks.enemy_speed_mult(), 1.0, "Nemiche alla velocità normale")
	assert_eq(Perks.enemy_damage_mult(), 1.0, "Danno delle nemiche normale")
	assert_eq(Perks.extra_enemies(12), 0, "Nessuna nemica in più")
	assert_eq(Perks.damage_taken_mult(true), 1.0, "Baci a distanza normali")
	assert_eq(Perks.damage_taken_mult(false), 1.0, "Colpi da vicino normali")


func test_level_values_come_from_the_table() -> void:
	var expected := {
		"crit_charm": [[5.0, 10.0], [10.0, 15.0], [15.0, 20.0], [20.0, 30.0]],
		"aim_glasses": [[30.0, 0.0], [50.0, 0.0], [70.0, 0.0]],
		"sand_shrapnel": [[10.0, 10.0], [15.0, 20.0], [20.0, 30.0]],
		"ice_bottle": [[10.0, 0.0], [20.0, 0.0], [30.0, 0.0]],
		"champion_snack": [[2.0, 0.0], [5.0, 0.0], [10.0, 0.0]],
		"sun_cream_regen": [[0.5, 0.0], [1.0, 0.0], [1.5, 0.0]],
		"earplugs": [[10.0, 0.0], [20.0, 0.0], [30.0, 0.0]],
		"life_ring": [[10.0, 0.0], [20.0, 0.0], [30.0, 0.0]],
	}
	for id in expected:
		assert_eq(Perks.table_levels(id), expected[id].size(), id + ": numero di livelli")
		for level in expected[id].size():
			assert_eq(Perks.value(id, 1, level + 1), expected[id][level][0], "%s livello %d v1" % [id, level + 1])
			assert_eq(Perks.value(id, 2, level + 1), expected[id][level][1], "%s livello %d v2" % [id, level + 1])


func test_value_follows_the_owned_level_and_caps_at_the_last() -> void:
	assert_eq(Perks.value("crit_charm"), 0.0, "Non posseduto")
	Perks.set_level("crit_charm", 2)
	assert_eq(Perks.value("crit_charm"), 10.0, "Livello 2")
	assert_eq(Perks.crit_chance(), 0.10, "Probabilità del livello 2")
	Perks.set_level("crit_charm", 9)
	assert_eq(Perks.value("crit_charm"), 20.0, "Oltre l'ultimo livello vale l'ultimo")


func test_crit_applies_only_to_balls_bursts_and_melee() -> void:
	Perks.set_level("crit_charm", 4)
	for source in ["towel", "fragment", ""]:
		for i in 200:
			assert_false(Perks.roll_crit(source), "Mai critico: " + source)
	var hits := 0
	for i in 1000:
		if Perks.roll_crit("ball"):
			hits += 1
	assert_true(hits > 120 and hits < 280, "Circa il 20% dei colpi è critico (%d su 1000)" % hits)


func test_crit_health_share_stays_between_minimum_and_level_cap() -> void:
	Perks.set_level("crit_charm", 1)
	for i in 200:
		var share := Perks.crit_health_share()
		assert_true(share >= 0.10 and share <= 0.10 + 0.0001, "Livello 1: sempre il 10%")
	Perks.set_level("crit_charm", 4)
	for i in 200:
		var share := Perks.crit_health_share()
		assert_true(share >= 0.10 and share <= 0.30, "Livello 4: tra il 10% e il 30%")


func test_cooldown_multiplier_combines_bottle_and_bib() -> void:
	Perks.set_level("ice_bottle", 3)
	assert_true(is_equal_approx(Perks.cooldown_mult(), 0.7), "Borraccia livello 3: -30%")
	Perks.set_level("marathon_bib", 1)
	assert_true(is_equal_approx(Perks.cooldown_mult(), 0.805), "Con il Pettorale: 0,7 x 1,15")
	assert_eq(Perks.fatigue_max_mult(), 1.25, "Pettorale: Fatica massima x1,25")


func test_pacts_trade_an_advantage_for_a_drawback() -> void:
	Perks.set_level("gold_bar", 1)
	assert_true(is_equal_approx(Perks.coin_bonus(), 0.2), "Lingotto: monete +20%")
	assert_eq(Perks.enemy_speed_mult(), 1.1, "Lingotto: nemiche +10% di velocità")
	Perks.set_level("megaphone", 1)
	assert_true(is_equal_approx(Perks.coin_bonus(), 0.3), "Megafono si somma: +30%")
	assert_eq(Perks.extra_enemies(30), 3, "Megafono: 10% in più")
	assert_eq(Perks.extra_enemies(4), 1, "Megafono: almeno una")
	Perks.set_level("heart_cushions", 1)
	assert_eq(Perks.bars_max_mult(), 1.25, "Cuscini: barre x1,25")
	assert_eq(Perks.enemy_damage_mult(), 1.1, "Cuscini: danno delle nemiche +10%")


func test_damage_reduction_depends_on_the_attack_type() -> void:
	Perks.set_level("earplugs", 2)
	Perks.set_level("life_ring", 3)
	assert_true(is_equal_approx(Perks.damage_taken_mult(true), 0.8), "Tappi livello 2: -20% ai baci")
	assert_true(is_equal_approx(Perks.damage_taken_mult(false), 0.7), "Salvagente livello 3: -30% da vicino")


func test_reset_forgets_everything() -> void:
	Perks.set_level("gold_bar", 1)
	Perks.crit_count = 5
	Perks.reset()
	assert_false(Perks.has("gold_bar"), "Oggetti azzerati")
	assert_eq(Perks.crit_count, 0, "Critici azzerati")


func test_format_uses_the_italian_comma_only_for_decimals() -> void:
	assert_eq(Perks.format(5.0), "5", "Intero senza decimali")
	var old := TranslationServer.get_locale()
	TranslationServer.set_locale("it")
	assert_eq(Perks.format(0.5), "0,5", "Virgola in italiano")
	TranslationServer.set_locale("en")
	assert_eq(Perks.format(1.5), "1.5", "Punto in inglese")
	TranslationServer.set_locale(old)
