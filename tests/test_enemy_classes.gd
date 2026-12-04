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
		"surfer": [190.0, 1.4, 2.6, 3.6, 34, 15],
		"milf": [110.0, 0.9, 1.4, 2.4, 34, 20],
		"lifeguard_melee": [205.0, 1.6, 1.3, 2.0, 40, 25],
		"lifeguard_ranged": [205.0, 1.6, 0.9, 2.5, 40, 25],
	}
	assert_eq(EnemyClasses.all().size(), expected.size() + 2, "Numero di classi (otto righe piu' le due della boss)")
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
	for id in ["heavy", "surfer", "boss_melee", "boss_ranged"]:
		assert_eq(EnemyClasses.by_id(id).knockback_mult, 0.0, id + ": nessun rinculo")
	for id in ["lifeguard_melee", "lifeguard_ranged"]:
		assert_eq(EnemyClasses.by_id(id).knockback_mult, 0.25, id + ": rinculo ridotto")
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


func test_boss_classes_and_aura_bonuses() -> void:
	for id in ["boss_melee", "boss_ranged"]:
		var entry = EnemyClasses.by_id(id)
		assert_eq(entry.boss, 1, id + " e' una boss")
		assert_eq(entry.min_wave, 5, id + " compare dall'ondata 5")
		assert_eq(entry.weight, 0.0, id + " non esce dal sorteggio normale")
		assert_eq(entry.health_mult, 3.0, id + " health_mult")
		assert_eq(entry.coins, 200, id + " coins")
		assert_eq(entry.ability_percent_mult, 0.25, id + " subisce un quarto del danno percentuale delle abilita'")
	assert_eq(EnemyClasses.by_id("boss_melee").attack, "melee", "Boss da vicino")
	assert_eq(EnemyClasses.by_id("boss_ranged").attack, "kiss", "Boss da lontano")
	assert_true(EnemyClasses.by_id("boss_ranged").damage_mult > EnemyClasses.by_id("influencer").damage_mult, "Piu' danno dell'Influencer da lontano")
	assert_true(EnemyClasses.by_id("boss_ranged").attack_time > EnemyClasses.by_id("influencer").attack_time, "Un po' meno frequente dell'Influencer")
	var seen := {}
	for i in DRAWS:
		assert_eq(EnemyClasses.pick(20, {}, false, 999).boss, 0, "pick non sceglie mai la boss")
		seen[EnemyClasses.pick_boss(20).id] = true
	assert_true(seen.has("boss_melee") and seen.has("boss_ranged"), "pick_boss sceglie entrambi i modi di attaccare")
	assert_eq(EnemyClasses.base().aura_damage, 1.15, "Aura della base: danno")
	assert_eq(EnemyClasses.by_id("heavy").aura_damage, 1.25, "Aura della Pesante: danno")
	assert_eq(EnemyClasses.by_id("fast").aura_speed, 1.2, "Aura della Veloce: velocita'")
	assert_eq(EnemyClasses.by_id("influencer").aura_rate, 1.25, "Aura dell'Influencer: frequenza dei baci")


func test_attack_columns_are_parsed() -> void:
	for id in ["base", "heavy", "fast", "influencer", "boss_melee"]:
		var entry = EnemyClasses.by_id(id)
		assert_eq(entry.attack_anim, "flirt", id + ": gruppo d'attacco predefinito")
		assert_true(entry.attack_frames.is_empty(), id + ": nessuna raffica")
	var ranged = EnemyClasses.by_id("boss_ranged")
	assert_eq(ranged.attack_anim, "kiss", "La boss a distanza attacca col gruppo kiss")
	assert_eq(ranged.attack_frames.size(), 3, "Tre cuoricini per raffica")


func test_winning_animation_columns() -> void:
	for id in ["base", "heavy", "fast", "influencer"]:
		var entry = EnemyClasses.by_id(id)
		assert_eq(entry.win_react_anim, "blush", id + ": arrossisce")
		assert_eq(entry.win_kiss_anim, "", id + ": e' lui ad avvicinarsi")
		assert_eq(entry.win_walk_anim, "", id + ": cammina da sola")
		assert_eq(entry.win_ready_anim, "", id + ": nessuna posa mano nella mano")
		assert_eq(entry.win_take_anim, "", id + ": nessuna presa della mano")
	var boss: SpriteFrames = ResourceLoader.load("res://Assets/Characters/Enemy/enemy_boss_frames.tres", "SpriteFrames", ResourceLoader.CACHE_MODE_IGNORE_DEEP)
	var boy: SpriteFrames = ResourceLoader.load("res://Assets/Characters/Boyfriend/boyfriend_frames.tres", "SpriteFrames", ResourceLoader.CACHE_MODE_IGNORE_DEEP)
	for id in ["boss_melee", "boss_ranged"]:
		var entry = EnemyClasses.by_id(id)
		assert_eq([entry.win_react_anim, entry.win_kiss_anim, entry.win_walk_anim, entry.win_ready_anim, entry.win_take_anim], ["react", "kiss_win", "walk_hand", "hand_ready", "hand_take"], id + ": scenetta da diva")
		for direction in ["up", "down", "right", "left", "up_right", "up_left", "down_right", "down_left"]:
			for group in ["react", "kiss_win", "walk_hand", "hand_ready", "hand_take"]:
				assert_true(boss.has_animation(group + "_" + direction), "Manca " + group + "_" + direction)
			for group in [GameOverSequence.BOY_KISSED, GameOverSequence.BOY_WALK_HAND, GameOverSequence.BOY_READY, GameOverSequence.BOY_TAKE]:
				assert_true(boy.has_animation(group + "_" + direction), "Il ragazzo non ha " + group + "_" + direction)


func test_losing_animation_columns() -> void:
	for id in ["base", "heavy", "fast", "influencer"]:
		var entry = EnemyClasses.by_id(id)
		assert_eq(entry.lose_anim, "sad", id + ": perde con la delusione di sempre")
		assert_eq(entry.lose_hold_anim, "", id + ": nessuna posa di attesa")
		assert_eq(entry.lose_wait_anim, "", id + ": nessuno stupore")
	var frames: SpriteFrames = ResourceLoader.load("res://Assets/Characters/Enemy/enemy_boss_frames.tres", "SpriteFrames", ResourceLoader.CACHE_MODE_IGNORE_DEEP)
	for id in ["boss_melee", "boss_ranged"]:
		var entry = EnemyClasses.by_id(id)
		assert_eq(entry.lose_anim, "rage", id + ": la boss perde arrabbiata")
		assert_eq(entry.lose_hold_anim, "rage_idle", id + ": poi resta arrabbiata a guardare")
		assert_eq(entry.lose_wait_anim, "shock_idle", id + ": prima resta sconvolta")
		for direction in ["up", "down", "right", "left", "up_right", "up_left", "down_right", "down_left"]:
			assert_true(frames.has_animation(entry.lose_anim + "_" + direction), "Manca " + entry.lose_anim + "_" + direction)
			assert_true(frames.has_animation(entry.lose_hold_anim + "_" + direction), "Manca " + entry.lose_hold_anim + "_" + direction)
			assert_false(frames.get_animation_loop(entry.lose_anim + "_" + direction), "rage non ripete")
			assert_true(frames.get_animation_loop(entry.lose_hold_anim + "_" + direction), "rage_idle ripete")
			assert_true(frames.has_animation(entry.lose_wait_anim + "_" + direction), "Manca " + entry.lose_wait_anim + "_" + direction)
			assert_true(frames.get_animation_loop(entry.lose_wait_anim + "_" + direction), "shock_idle ripete")


# Enemy non e' @tool: nell'editor la sua istanza e' un segnaposto, quindi la raffica si prova a runtime.
func _in_editor() -> bool:
	if Engine.is_editor_hint():
		skip("Enemy non e' @tool: eseguire il test a runtime")
		return true
	return false


# Nemica in un'arena con il ragazzo sotto di lei (direzione "down"), a raffica sul gruppo flirt
func _burst_enemy(frames: Array, offsets: Array) -> Node2D:
	var arena = Node2D.new()
	var boyfriend = CharacterBody2D.new()
	boyfriend.name = "Boyfriend"
	boyfriend.position = Vector2(0, 400)
	arena.add_child(boyfriend)
	var enemy = load("res://Characters/enemy.tscn").instantiate()
	arena.add_child(enemy)
	(Engine.get_main_loop() as SceneTree).root.add_child(arena)
	var entry = EnemyClasses.base().duplicate()
	entry.attack = "kiss"
	entry.attack_frames = frames
	entry.kiss_from = offsets
	entry.attack_time = 2.0
	enemy.set_spawn_values(boyfriend, 100, 10, entry)
	return enemy


func _hearts(enemy: Node2D) -> int:
	return enemy.get_parent().get_children().filter(func(n): return n is KissProjectile).size()


func test_kiss_offset_with_8_and_16_offsets() -> void:
	if _in_editor():
		return
	var eight = []
	var sixteen = []
	for i in 16:
		sixteen.append(Vector2(i, -i))
		if i < 8:
			eight.append(Vector2(i, -i))
	var enemy = _burst_enemy([2, 5], eight)
	var down = EnemyClasses.DIRECTIONS.find("down")
	assert_eq(enemy.kiss_offset(0), eight[down], "Con 8 offset il primo cuoricino")
	assert_eq(enemy.kiss_offset(1), eight[down], "Con 8 offset anche il secondo parte dallo stesso punto")
	enemy.enemy_class.kiss_from = sixteen
	assert_eq(enemy.kiss_offset(0), sixteen[down], "Con 16 offset il cuoricino 0 usa il blocco 0")
	assert_eq(enemy.kiss_offset(1), sixteen[8 + down], "Con 16 offset il cuoricino 1 usa il blocco 1")
	enemy.enemy_class.kiss_from = []
	assert_eq(enemy.kiss_offset(1), KissProjectile.FROM_OFFSET, "Senza offset: il punto della testa")
	enemy.get_parent().queue_free()


func test_burst_throws_each_heart_once_even_over_several_laps() -> void:
	if _in_editor():
		return
	var enemy = _burst_enemy([2, 5, 8], [])
	enemy.is_attacking = true
	enemy.attack()
	assert_eq(_hearts(enemy), 0, "Il primo cuoricino non parte subito")
	var frame_count = enemy.animations.sprite_frames.get_frame_count(enemy.animations.animation)
	for lap in 2:
		for f in frame_count:
			enemy.animations.frame = f
	assert_eq(_hearts(enemy), 3, "Tre cuoricini in due giri, ognuno una volta")
	enemy.attack()
	enemy.animations.frame = 11
	assert_eq(_hearts(enemy), 6, "Un fotogramma saltato lancia tutti i cuoricini rimasti")
	enemy.attack()
	enemy.hp = 0
	enemy.animations.frame = 5
	assert_eq(_hearts(enemy), 6, "Niente cuoricini a nemica morta")
	assert_true(enemy.burst_pending.is_empty(), "La lista si svuota")
	enemy.get_parent().queue_free()


func test_dead_kiss_columns_are_parsed() -> void:
	for id in ["base", "heavy", "fast", "influencer"]:
		var entry = EnemyClasses.by_id(id)
		assert_eq(entry.dead_kiss_frame, -1, id + ": nessun bacio in morte")
		assert_true(entry.dead_kiss_from.is_empty(), id + ": nessun punto di partenza")
		assert_eq(entry.dead_linger, 0.0, id + ": permanenza predefinita")


# Nemica di prova che lancia l'ultimo bacio al fotogramma 4 della caduta
func _dead_kiss_enemy(linger := 0.0) -> Node2D:
	var enemy = _burst_enemy([], [])
	var offsets = []
	for i in 8:
		offsets.append(Vector2(i, -i))
	enemy.enemy_class.dead_kiss_frame = 4
	enemy.enemy_class.dead_kiss_from = offsets
	enemy.enemy_class.dead_linger = linger
	return enemy


func test_dead_kiss_is_one_harmless_heart_at_the_right_frame() -> void:
	if _in_editor():
		return
	var enemy = _dead_kiss_enemy(3.5)
	var hits = []
	var sm = (Engine.get_main_loop() as SceneTree).root.get_node("SignalManager")
	var count_hit = func(d, a): hits.append(d)
	sm.attack_target.connect(count_hit)
	enemy.hp = 0
	enemy.dead()
	assert_eq(enemy.animations.animation, &"dead_down", "Cade guardando il ragazzo")
	assert_eq(enemy.dead_timer.wait_time, 3.5, "dead_linger cambia il DeadTimer")
	for f in 4:
		enemy.animations.frame = f
	assert_eq(_hearts(enemy), 0, "Nessun cuoricino prima del fotogramma del bacio")
	enemy.animations.frame = 4
	for f in [5, 6, 3, 4]:
		enemy.animations.frame = f
	assert_eq(_hearts(enemy), 1, "Un solo cuoricino, una volta")
	var heart = enemy.get_parent().get_children().filter(func(n): return n is KissProjectile)[0]
	assert_true(heart.harmless, "Il cuoricino e' innocuo")
	assert_false(enemy.dead_kiss_pending, "Il bacio e' stato dato")
	heart._land()
	assert_eq(hits.size(), 0, "All'arrivo nessun attack_target")
	sm.attack_target.disconnect(count_hit)
	enemy.get_parent().queue_free()


func test_dead_kiss_defaults() -> void:
	if _in_editor():
		return
	var enemy = _burst_enemy([], [])
	enemy.hp = 0
	enemy.dead()
	assert_eq(enemy.dead_timer.wait_time, 1.7, "Senza dead_linger vale il valore di sempre")
	enemy.animations.frame = 5
	assert_eq(_hearts(enemy), 0, "Senza dead_kiss_frame nessun bacio")
	enemy.get_parent().queue_free()

func test_final_wave_never_gives_the_base() -> void:
	for i in 100:
		assert_true(EnemyClasses.pick(Formulas.FINAL_WAVE, {}, true).id != "base", "Ondata finale, anche la prima")


func test_new_classes_unlock_at_15_20_25() -> void:
	assert_false(_drawn(14, {}, false).has("surfer"), "Surfista prima della 15")
	assert_true(_drawn(15, {}, false).has("surfer"), "Surfista dalla 15")
	assert_false(_drawn(19, {}, false).has("milf"), "MILF prima della 20")
	assert_false(_drawn(24, {}, false).any(func(id): return id.begins_with("lifeguard")), "Bagnina prima della 25")
	assert_true(_drawn(25, {}, false).any(func(id): return id.begins_with("lifeguard")), "Bagnina dalla 25")


func test_lifeguard_is_a_small_boss_close_or_far() -> void:
	var melee = EnemyClasses.by_id("lifeguard_melee")
	var ranged = EnemyClasses.by_id("lifeguard_ranged")
	assert_eq(melee.attack, "melee", "Una Bagnina attacca solo da vicino")
	assert_eq(ranged.attack, "kiss", "L'altra solo da lontano")
	assert_eq(ranged.attack_frames, [5, 14], "Due baci per raffica")
	assert_eq(ranged.ring_radius, 450.0, "Anello largo")
	assert_eq(melee.boss, 0, "Non e' una boss")
	assert_true(melee.health_mult < EnemyClasses.by_id("boss_melee").health_mult, "Meno resistente della boss")
	assert_eq(EnemyClasses.by_id("surfer").attack_intro_anim, "plant", "La Surfista pianta la tavola")
