@tool
extends "res://addons/godot_ai/testing/test_suite.gd"

class VisibleEnemy:
	extends RefCounted
	var hp := 1
	var seen := true
	func is_sprite_on_screen() -> bool:
		return seen

func suite_name() -> String:
	return "restore_ability"

func test_paid_restore_wait_cost_and_wave_restrictions() -> void:
	if Engine.is_editor_hint():
		skip("Richiede scena e autoload del gioco in esecuzione")
		return
	var old_currency = Global.currency
	var old_purchase = Global.is_in_purchase
	var old_sequence = Global.game_over_sequence
	var old_whistle = Global.whistle_left
	var level = load("res://Scenes/level.tscn").instantiate()
	track(level)
	level.process_mode = Node.PROCESS_MODE_DISABLED
	(Engine.get_main_loop() as SceneTree).root.add_child(level)
	var ability = level.player.abilities
	ability.definitions = AbilityCatalog.load_definitions()
	ability._levels["restore"] = 2
	ability._levels["whistle"] = 1
	Global.is_in_purchase = false
	Global.game_over_sequence = false
	Global.currency = 1000
	level.target.shield = level.target.max_shield - 1
	assert_true(ability.is_ready("restore"), "Usabile durante l'ondata quando manca moralità")
	ability._cooldowns["restore"] = 30.0
	ability._restore_paid_wait = 5.0
	assert_eq(ability.restore_fatigue_cost(), 12.5, "Il riuso anticipato costa metà Fatica anche ai livelli dispari")
	assert_false(ability.is_ready("restore"), "Il riuso a monete aspetta cinque secondi")
	ability._restore_paid_wait = 0.0
	ability.fatigue = 12.0
	assert_false(ability.is_ready("restore"), "Servono anche le 12,5 unità di Fatica")
	ability.fatigue = 12.5
	assert_true(ability.is_ready("restore"), "Pagabile dopo l'attesa con Fatica e monete")
	level.target.shield = level.target.max_shield - 20
	ability.fatigue = 25.0
	var price: int = ability.restore_price()
	ability._pending = {"id": "restore", "aim": Vector2.ZERO, "fatigue_cost": 12.5, "price": price}
	ability.apply_pending()
	assert_eq(Global.currency, 1000 - price, "Il riuso anticipato paga le monete")
	assert_eq(ability.fatigue, 27.5, "Ripristina il 15% e paga 12,5 Fatica")
	assert_eq(level.target.shield, level.target.max_shield - 5, "Il livello 2 ripristina il 15% della moralità")
	assert_eq(ability.restore_paid_wait(), 5.0, "Ogni uso riavvia l'attesa minima")
	level.target.shield = level.target.max_shield - 20
	ability.fatigue = ability.max_fatigue
	ability._pending = {"id": "restore", "aim": Vector2.ZERO, "fatigue_cost": 12.5, "price": price}
	ability.apply_pending()
	assert_eq(ability.fatigue, ability.max_fatigue - 12.5, "Il costo resta effettivo anche con Fatica piena")
	ability._restore_paid_wait = 0.0
	level.next_wave_timer.start(20.0)
	assert_false(ability.is_ready("restore"), "Il ripristino è vietato nella pausa fra ondate")
	assert_false(ability.is_ready("whistle"), "Il fischietto è vietato nella pausa fra ondate")
	level.next_wave_timer.stop()
	ability.fatigue = ability.max_fatigue
	level.target.shield = level.target.max_shield
	level.target.hp = level.target.max_hp
	assert_false(ability.is_ready("restore"), "Le tre barre piene bloccano il ripristino")
	level.free()
	Global.currency = old_currency
	Global.is_in_purchase = old_purchase
	Global.game_over_sequence = old_sequence
	Global.whistle_left = old_whistle

func test_restore_rings_follow_the_players_feet() -> void:
	if Engine.is_editor_hint():
		skip("Richiede scena e autoload del gioco in esecuzione")
		return
	var old_whistle = Global.whistle_left
	var player = load("res://Characters/player.tscn").instantiate()
	track(player)
	(Engine.get_main_loop() as SceneTree).root.add_child(player)
	RestoreEffect.show_on(player, true)
	var effect = player.get_child(player.get_child_count() - 1)
	var shape: CollisionShape2D = player.get_node("CollisionShape2D")
	assert_eq(effect.position.y, shape.position.y + (shape.shape as RectangleShape2D).size.y * 0.5,
		"Gli anelli partono dai piedi")
	var before: Vector2 = effect.global_position
	player.position += Vector2(30, 40)
	assert_true(effect.global_position.is_equal_approx(before + Vector2(30, 40)),
		"Gli anelli seguono i piedi mentre la protagonista si muove")
	player.free()
	Global.whistle_left = old_whistle

func test_whistle_counts_only_living_visible_enemies() -> void:
	if Engine.is_editor_hint():
		skip("BeachAbilities richiede gli autoload del gioco")
		return
	var enemies := []
	for i in 5:
		enemies.append(VisibleEnemy.new())
	assert_true(BeachAbilities._enough_visible_enemies(enemies), "Cinque nemiche visibili sbloccano il primo fischio")
	enemies[0].seen = false
	assert_false(BeachAbilities._enough_visible_enemies(enemies), "Una nemica fuori schermo non conta")
	enemies[0].seen = true
	enemies[0].hp = 0
	assert_false(BeachAbilities._enough_visible_enemies(enemies), "Una nemica sconfitta non conta")
