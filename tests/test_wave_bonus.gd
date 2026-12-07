@tool
extends "res://addons/godot_ai/testing/test_suite.gd"

# Bonus di fine ondata (WaveBonus): quota dalle barre e bonus "mai colpito".


func suite_name() -> String:
	return "wave_bonus"


func test_end_of_wave_rate_follows_the_bars() -> void:
	assert_eq(WaveBonus.rate(100, 100, 100, 100), 0.5, "Barre piene")
	assert_eq(WaveBonus.rate(100, 100, 99, 100), 0.25, "Moralità appena sotto il massimo")
	assert_eq(WaveBonus.rate(100, 100, 51, 100), 0.25, "Moralità oltre il 50%")
	assert_eq(WaveBonus.rate(100, 100, 50, 100), 0.1, "Moralità esattamente al 50%")
	assert_eq(WaveBonus.rate(100, 100, 1, 100), 0.1, "Moralità quasi a zero")
	assert_eq(WaveBonus.rate(100, 100, 0, 100), 0.0, "Moralità a zero")


func test_rates_use_the_raised_maximums() -> void:
	assert_eq(WaveBonus.rate(125, 125, 150, 150), 0.5, "Barre piene ai massimi aumentati")
	assert_eq(WaveBonus.rate(120, 125, 9, 125), 0.1, "Moralità positiva anche con fedeltà parziale")
	assert_eq(WaveBonus.rate(120, 125, 9, 150), 0.1, "Valori dell'ondata registrata")
	assert_eq(WaveBonus.rate(100, 125, 150, 150), 0.25, "Fedeltà al massimo base e moralità piena")
	assert_eq(WaveBonus.rate(125, 125, 100, 150), 0.25, "Fedeltà piena e moralità al massimo base")
	assert_eq(WaveBonus.rate(120, 125, 75, 150), 0.1, "Soglia del 50% calcolata sul massimo attuale")
	assert_eq(WaveBonus.rate(120, 125, 76, 150), 0.25, "Moralità oltre metà del massimo attuale")
	assert_eq(WaveBonus.rate(120, 125, 0, 150), 0.0, "Nessun bonus ondata a moralità zero")


func test_clean_bonus_needs_no_hits_and_no_full_bars() -> void:
	assert_eq(WaveBonus.clean_rate(0.0, true), 0.2, "Mai colpito senza bonus di fine ondata")
	assert_eq(WaveBonus.clean_rate(0.25, true), 0.2, "Mai colpito con moralità sotto il massimo")
	assert_eq(WaveBonus.clean_rate(0.1, true), 0.2, "Mai colpito con moralità bassa")
	assert_eq(WaveBonus.clean_rate(0.5, true), 0.0, "Barre piene: il bonus più alto basta")
	assert_eq(WaveBonus.clean_rate(0.25, false), 0.0, "Colpito almeno una volta")
	assert_eq(WaveBonus.clean_rate(0.0, false), 0.0, "Colpito e senza bonus")


func test_the_two_shares_add_up_on_the_same_base() -> void:
	# 100 monete guadagnate: +25% di fine ondata e +20% mai colpito = 45 monete in totale
	var total = roundi(100 * (WaveBonus.rate(100, 100, 80, 100) + WaveBonus.clean_rate(0.25, true)))
	assert_eq(total, 45, "Monete extra totali")


func test_boss_bonus_is_added_at_every_morale_level() -> void:
	if Engine.is_editor_hint():
		skip("Il livello e gli autoload richiedono il gioco in esecuzione")
		return
	var level = load("res://Scenes/level.tscn").instantiate()
	var boy = level.get_node("Boyfriend")
	level.target = boy
	level.wave = 30 # l'ultima ondata accredita il bonus senza aprire il popup
	level.wave_currency = 100
	boy.max_hp = 100
	boy.max_shield = 100
	boy.hp = 100
	var old_currency = Global.currency
	for case in [
		{"shield": 100, "clean": true, "boss": true, "expected": 70},
		{"shield": 80, "clean": false, "boss": true, "expected": 45},
		{"shield": 80, "clean": true, "boss": true, "expected": 65},
		{"shield": 40, "clean": false, "boss": true, "expected": 30},
		{"shield": 0, "clean": false, "boss": true, "expected": 20},
		{"shield": 80, "clean": false, "boss": false, "expected": 25},
	]:
		boy.shield = case.shield
		level.wave_was_hit = not case.clean
		level.wave_boss_defeated = case.boss
		Global.currency = 0
		level._award_wave_bonus()
		assert_eq(Global.currency, case.expected, "Bonus per il caso %s" % case)
	Global.currency = old_currency
	level.free()


func test_healing_a_hit_does_not_restore_the_clean_bonus() -> void:
	if Engine.is_editor_hint():
		skip("Il livello e gli autoload richiedono il gioco in esecuzione")
		return
	var level = load("res://Scenes/level.tscn").instantiate()
	var boy = level.get_node("Boyfriend")
	level.target = boy
	boy.max_hp = 100
	boy.max_shield = 100
	boy.hp = 100
	boy.shield = 80
	var old_sequence = Global.game_over_sequence
	Global.game_over_sequence = false
	level._remember_wave_start()
	level._on_wave_attack(0, null)
	assert_false(level.wave_was_hit, "Un attacco senza danno non conta come colpo")
	assert_eq(level.wave_clean_bonus_rate(), 0.2, "Il bonus vale prima del colpo")
	level._on_wave_attack(10, null)
	boy.shield = 70
	boy.set_shield(10)
	assert_eq(boy.shield, 80, "La cura ripristina la moralità iniziale")
	assert_true(level.wave_was_hit, "Il colpo resta registrato dopo la cura")
	assert_eq(level.wave_clean_bonus_rate(), 0.0, "Curarsi non ripristina il bonus mai colpito")
	level._remember_wave_start()
	assert_eq(level.wave_clean_bonus_rate(), 0.2, "Il bonus torna disponibile alla nuova ondata")
	Global.game_over_sequence = old_sequence
	level.free()
