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
	assert_eq(WaveBonus.rate(99, 100, 100, 100), 0.0, "Fedeltà sotto il massimo")


func test_clean_bonus_needs_untouched_bars_and_no_full_bars() -> void:
	assert_eq(WaveBonus.clean_rate(0.0, true), 0.3, "Mai colpito senza bonus di fine ondata")
	assert_eq(WaveBonus.clean_rate(0.25, true), 0.3, "Mai colpito con moralità sotto il massimo")
	assert_eq(WaveBonus.clean_rate(0.1, true), 0.3, "Mai colpito con moralità bassa")
	assert_eq(WaveBonus.clean_rate(0.5, true), 0.0, "Barre piene: il bonus più alto basta")
	assert_eq(WaveBonus.clean_rate(0.25, false), 0.0, "Colpito almeno una volta")
	assert_eq(WaveBonus.clean_rate(0.0, false), 0.0, "Colpito e senza bonus")


func test_the_two_shares_add_up_on_the_same_base() -> void:
	# 100 monete guadagnate: +25% di fine ondata e +30% mai colpito = 55 monete in totale
	var total = roundi(100 * (WaveBonus.rate(100, 100, 80, 100) + WaveBonus.clean_rate(0.25, true)))
	assert_eq(total, 55, "Monete extra totali")
