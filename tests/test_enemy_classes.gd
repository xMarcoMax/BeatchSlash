@tool
extends "res://addons/godot_ai/testing/test_suite.gd"

# Catalogo delle classi di nemiche (Files/enemy_classes.csv) e composizione delle ondate (Files/wave_mix.csv, EnemyClasses.wave_counts) e scelta della classe di ogni nuova nemica (EnemyClasses.draw).

const DRAWS = 2000


func suite_name() -> String:
	return "enemy_classes"


func test_catalog_has_the_decided_values() -> void:
	var expected = {
		"base": [100.0, 1.0, 1.0, 1.4, 18, 1],
		"heavy": [60.0, 2.5, 2.5, 2.8, 36, 6],
		"fast": [220.0, 0.55, 0.5, 0.7, 13, 6],
		"influencer": [120.0, 1.1, 0.8, 2.0, 24, 10],
		"surfer": [190.0, 1.4, 2.6, 3.6, 34, 16],
		"milf": [110.0, 0.9, 1.4, 2.4, 34, 16],
		"lifeguard_melee": [205.0, 1.6, 1.3, 2.0, 40, 21],
		"lifeguard_ranged": [205.0, 1.6, 0.9, 2.5, 40, 21],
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
	assert_eq(heavy.hair_variants, ["biondo"], "Capelli della Pesante oltre ai suoi")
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
			assert_true(look.hair.name != look.costume.name or look == own, id + ": stesso colore su capelli e costume")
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


func test_only_base_up_to_wave_5() -> void:
	for wave in range(1, 6):
		assert_eq(EnemyClasses.wave_counts(wave, 8), {"base": 8}, "Ondata %d" % wave)


func test_base_is_capped_late_and_gone_from_wave_25() -> void:
	for wave in range(20, 31):
		var counts = EnemyClasses.wave_counts(wave, 20)
		var cap = 0 if wave >= 25 else 2
		assert_true(counts.get("base", 0) <= cap, "Ondata %d: al massimo %d base" % [wave, cap])
	assert_eq(EnemyClasses.wave_counts(25, 20).get("base", 0), 0, "Nessuna base dalla 25")


func test_counts_always_add_up_to_the_total() -> void:
	for wave in range(1, 31):
		for total in [3, 7, 12, 25]:
			var counts = EnemyClasses.wave_counts(wave, total)
			var sum = 0
			for column in counts:
				assert_true(counts[column] >= 0, "Nessun conteggio negativo (ondata %d)" % wave)
				sum += counts[column]
			assert_eq(sum, total, "Ondata %d con %d nemiche" % [wave, total])


func test_classes_appear_at_their_wave() -> void:
	assert_eq(EnemyClasses.wave_counts(5, 20).get("fast", 0), 0, "Veloci prima della 6")
	assert_true(EnemyClasses.wave_counts(6, 20).get("fast", 0) > 0, "Veloci dalla 6")
	assert_true(EnemyClasses.wave_counts(6, 20).get("heavy", 0) > 0, "Pesanti dalla 6")
	assert_eq(EnemyClasses.wave_counts(9, 20).get("influencer", 0), 0, "Influencer prima della 10")
	assert_true(EnemyClasses.wave_counts(10, 20).get("influencer", 0) > 0, "Influencer dalla 10")
	assert_eq(EnemyClasses.wave_counts(15, 20).get("surfer", 0) + EnemyClasses.wave_counts(15, 20).get("milf", 0), 0, "Surfista e MILF prima della 16")
	assert_true(EnemyClasses.wave_counts(16, 20).get("surfer", 0) > 0 and EnemyClasses.wave_counts(16, 20).get("milf", 0) > 0, "Surfista e MILF dalla 16")
	assert_eq(EnemyClasses.wave_counts(20, 20).get("lifeguard", 0), 0, "Bagnina prima della 21")
	assert_true(EnemyClasses.wave_counts(21, 20).get("lifeguard", 0) > 0, "Bagnina dalla 21")


func test_rounding_up_then_down() -> void:
	# 7 nemiche all'ondata 6: la base è limitata a 3, l'eccesso va a Veloci e Pesanti
	assert_eq(EnemyClasses.wave_counts(6, 7), {"fast": 2, "heavy": 2, "base": 3})
	# 10 nemiche all'ondata 16, con Surfista e MILF in gioco: Veloci 1,3 e Influencer 1,4 per difetto, Pesanti 0,9 per difetto (0), le nuove per eccesso (0,6 -> 1)
	var counts = EnemyClasses.wave_counts(16, 10)
	assert_eq([counts.get("fast", 0), counts.get("heavy", 0), counts.get("influencer", 0), counts.get("surfer", 0), counts.get("milf", 0), counts.base], [1, 0, 1, 1, 1, 6])


func test_counts_never_go_the_wrong_way_from_one_wave_to_the_next() -> void:
	var formulas = load("res://Scripts/Autoload/Formulas.gd").new()
	var previous = {}
	for wave in range(1, Formulas.FINAL_WAVE):
		var total = formulas.calculate("enemies", wave, 3) - EnemyClasses.boss_count(wave)
		var counts = EnemyClasses.wave_counts(wave, total, previous)
		if wave >= EnemyClasses.BASE_MAX_FROM_WAVE and wave < EnemyClasses.BASE_FALLS_FROM_WAVE:
			assert_true(counts.base * 2 <= total, "La base non supera metà delle non boss (ondata %d)" % wave)
		for id in EnemyClasses.ROUND_UP_IDS:
			assert_true(counts.get(id, 0) >= previous.get(id, 0), "%s non cala (ondata %d)" % [id, wave])
		for id in ["fast", "heavy", "influencer"]:
			if wave < 16:
				assert_true(counts.get(id, 0) >= previous.get(id, 0), "%s non cala prima delle classi forti (ondata %d)" % [id, wave])
			elif wave > 16:
				assert_true(counts.get(id, 0) <= previous.get(id, 0), "%s non cresce con le classi forti (ondata %d)" % [id, wave])
		if wave >= EnemyClasses.BASE_FALLS_FROM_WAVE:
			assert_true(counts.base <= previous.base, "La base non cresce (ondata %d)" % wave)
		previous = counts
	formulas.free()


func test_final_wave_has_only_the_strongest_classes() -> void:
	# 24 nemiche non boss: 8 + 6 + 11 superano il totale, la più numerosa cede una (la Bagnina), e la base non c'è
	var counts = EnemyClasses.wave_counts(Formulas.FINAL_WAVE, 24)
	assert_eq([counts.surfer, counts.milf, counts.lifeguard, counts.base], [8, 6, 10, 0])
	for id in ["fast", "heavy", "influencer"]:
		assert_eq(counts.get(id, 0), 0, id + " non nasce nell'ondata finale")


func test_draw_empties_the_counts_and_never_gives_a_boss() -> void:
	var counts = EnemyClasses.wave_counts(25, 20)
	var born = {}
	for i in 20:
		var entry = EnemyClasses.draw(counts, {}, 25)
		assert_eq(entry.boss, 0, "Nessuna boss dal sorteggio")
		born[entry.id] = born.get(entry.id, 0) + 1
	assert_true(EnemyClasses.draw(counts, {}, 25).is_empty(), "Finite le nemiche non nasce più nessuno")
	var expected = EnemyClasses.wave_counts(25, 20)
	assert_eq(born.get("base", 0), expected.base, "Nascono tante basi quante previste")
	assert_eq(born.get("surfer", 0), expected.get("surfer", 0), "Nascono tante Surfiste quante previste")


func test_draw_respects_max_alive_and_waits() -> void:
	var counts = {"heavy": 3}
	assert_true(EnemyClasses.draw(counts, {"heavy": 2}, 20).is_empty(), "Con 2 Pesanti vive non nasce la terza")
	assert_eq(counts["heavy"], 3, "La quota non cala se non nasce nessuna")
	counts = {"lifeguard": 3}
	assert_true(EnemyClasses.draw(counts, {"lifeguard_melee": 2, "lifeguard_ranged": 2}, 25).is_empty(), "Le due Bagnine al limite")
	assert_eq(EnemyClasses.draw(counts, {"lifeguard_melee": 2}, 25).id, "lifeguard_ranged", "Nasce il tipo sotto il limite")
	counts = {"heavy": 3, "base": 1}
	assert_eq(EnemyClasses.draw(counts, {"heavy": 2}, 20).id, "base", "Se una classe è bloccata nasce un'altra")


func test_draw_holds_back_the_fast_classes_until_the_wave_is_underway() -> void:
	var counts = {"base": 3, "heavy": 2, "fast": 3}
	for i in 40:
		assert_true(EnemyClasses.draw(counts.duplicate(), {}, 10, true, 0.0).id != "fast", "La Veloce non apre l'ondata")
	var seen := {}
	for i in 80:
		seen[EnemyClasses.draw(counts.duplicate(), {}, 10, true, 0.7).id] = true
	assert_true(seen.has("fast"), "Con l'ondata avviata la Veloce può nascere")
	assert_eq(EnemyClasses.draw({"fast": 2}, {}, 10, true, 0.0).id, "fast", "Se resta solo lei nasce lo stesso")
	assert_true(EnemyClasses.draw({"heavy": 2, "fast": 1}, {"heavy": 2}, 10, true, 0.0).is_empty(), "Se una più lenta aspetta il suo limite, la Veloce aspetta")
	var late := {"surfer": 1, "lifeguard": 1, "milf": 1}
	for i in 30:
		assert_eq(EnemyClasses.draw(late.duplicate(), {}, 25, true, 0.0).id, "milf", "Nelle ondate alte la più lenta nasce per prima")


func test_boss_classes_and_aura_bonuses() -> void:
	for id in ["boss_melee", "boss_ranged"]:
		var entry = EnemyClasses.by_id(id)
		assert_eq(entry.boss, 1, id + " e' una boss")
		assert_eq(entry.min_wave, 5, id + " compare dall'ondata 5")
		assert_eq(entry.health_mult, 2.8, id + " health_mult")
		assert_eq(entry.coins, 200, id + " coins")
		assert_eq(entry.ability_percent_mult, 0.25, id + " subisce un quarto del danno percentuale delle abilita'")
	assert_eq(EnemyClasses.by_id("boss_melee").attack, "melee", "Boss da vicino")
	assert_eq(EnemyClasses.by_id("boss_ranged").attack, "kiss", "Boss da lontano")
	assert_true(EnemyClasses.by_id("boss_ranged").damage_mult > EnemyClasses.by_id("influencer").damage_mult, "Piu' danno dell'Influencer da lontano")
	assert_true(EnemyClasses.by_id("boss_ranged").attack_time > EnemyClasses.by_id("influencer").attack_time, "Un po' meno frequente dell'Influencer")
	var seen := {}
	for i in DRAWS:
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
	# MILF: scuote la testa e porta la mano alla fronte una volta (sad_in), poi tiene la posa da diva (sad)
	var milf = EnemyClasses.by_id("milf")
	assert_eq([milf.lose_anim, milf.lose_hold_anim, milf.lose_wait_anim], ["sad_in", "sad", ""], "milf: delusione da diva")
	var milf_frames: SpriteFrames = ResourceLoader.load("res://Assets/Characters/Enemy/enemy_milf_frames.tres", "SpriteFrames", ResourceLoader.CACHE_MODE_IGNORE_DEEP)
	for direction in ["up", "down", "right", "left", "up_right", "up_left", "down_right", "down_left"]:
		assert_false(milf_frames.get_animation_loop("sad_in_" + direction), "sad_in della MILF non ripete")
		assert_true(milf_frames.get_animation_loop("sad_" + direction), "sad della MILF ripete")
	# Surfista: pianta la tavola e ci appoggia la fronte (sad_in), poi resta cosi' (sad), sempre di profilo (direzione fissa)
	var surfer = EnemyClasses.by_id("surfer")
	assert_eq([surfer.lose_anim, surfer.lose_hold_anim, surfer.lose_dir], ["sad_in", "sad", "up"], "surfer: fronte sulla tavola, direzione fissa")
	var surfer_frames: SpriteFrames = ResourceLoader.load("res://Assets/Characters/Enemy/enemy_surfer_frames.tres", "SpriteFrames", ResourceLoader.CACHE_MODE_IGNORE_DEEP)
	assert_false(surfer_frames.get_animation_loop("sad_in_up"), "sad_in della Surfista non ripete")
	assert_true(surfer_frames.get_animation_loop("sad_up"), "sad della Surfista ripete")
	for id in ["base", "heavy", "fast", "influencer", "milf"]:
		assert_eq(EnemyClasses.by_id(id).lose_dir, "", id + ": nella sconfitta guarda il ragazzo")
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
