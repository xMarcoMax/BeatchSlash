extends Node2D

@onready var player: CharacterBody2D = $Player
@onready var target: CharacterBody2D = get_node("Boyfriend")
@onready var spawn_area: Area2D = $World/EnemySpawn
@onready var hud: CanvasLayer = $UI/HUD
@onready var game_over: CanvasLayer = $UI/GameOver
@onready var pause_menu: CanvasLayer = $UI/PauseMenu
@onready var next_wave: RichTextLabel = $UI/HUD/NextWave
@onready var next_wave_timer: Timer = $NextWaveTimer
const SkipBoard = preload("res://Scripts/skip_board.gd")
var wave_wait := 20.0   # durata della pausa tra le ondate, letta da NextWaveTimer (start(tempo) cambia la durata del timer: va sempre ripassata)
var skip_wait_board: Control   # «Salta»: salta il conto alla rovescia della pausa e fa partire subito l'ondata

const base_enemy_health = 50
const base_enemy_damage = 5
const base_enemy_number = 3
const base_enemy_points = 10

# Negli ultimi secondi del conto alla rovescia ogni numero ha il suo tic
const COUNTDOWN_TICKS = 5
# Un'ondata con più nemiche di così le fa nascere una alla volta, a un intervallo che scende con le ondate (Formulas.spawn_interval); fino a SPAWN_STAGGER_ABOVE nascono tutte insieme
const SPAWN_STAGGER_ABOVE = 4
# A boss is born as the second enemy of every EnemyClasses.BOSS_EVERY-th wave (two bosses, the second and third enemies, from EnemyClasses.DOUBLE_BOSS_FROM; counted in the wave's enemies, not in the on-screen limit); when she falls the boyfriend's bars
# and the player's Fatigue are refilled by this share
const BOSS_RESTORE = 0.25
var enemy = preload("res://Characters/enemy.tscn")
var bonus_popup = preload("res://Objects/wave_bonus_popup.tscn").instantiate()
var boss_banner := BossBanner.new()
var pathfinder := Pathfinder.new()
var total_enemies = base_enemy_number
var wave = 1
var defeated_total = 0
var defeated_level = 0
var spawn_number
var spawn_wait = 0.0        # secondi che mancano alla prossima nascita (solo nelle ondate scaglionate)
var remain
var wave_counts: Dictionary = {}   # nemiche non boss ancora da far nascere, per classe (vedi _plan_wave)
var ranged_spawned := 0
var planned_counts: Dictionary = {}   # il piano completo dell'ondata in corso: dà il minimo per classe a quello dell'ondata dopo

var points = 0
var point_multiplier
var currency_multiplier
var _last_countdown_second := 0   # ultimo numero mostrato dal conto alla rovescia, per dare un tic solo al cambio
var wave_currency = 0       # monete accreditate dalle nemiche nell'ondata in corso (gli acquisti non contano)
var wave_was_hit := false    # resta vero anche se il Frullato ripristina le barre durante l'ondata
var wave_boss_defeated = false   # la boss dell'ondata è caduta: aggiunge il bonus regina a fine ondata
# Telo dell'ombrellone del Player: punto di partenza della partita e meta nella scenetta di game over
var player_home: Vector2

#Set essential variables
func _ready():
	Global.game_over_sequence = false
	Global.intro_sequence = false
	Perks.reset()
	player_home = player.global_position
	player.play_area = _play_area()
	wave_wait = next_wave_timer.wait_time
	hud.add_child(bonus_popup)
	skip_wait_board = SkipBoard.new()
	skip_wait_board.board_min = Vector2(176, 60)   # piccola, appena sotto il testo del conto alla rovescia
	skip_wait_board.font_size = 21
	skip_wait_board.text_drop = 5.0
	skip_wait_board.visible = false
	hud.add_child(skip_wait_board)
	# In alto a destra, sotto la banda dell'HUD, lontano dal conto alla rovescia
	skip_wait_board.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	skip_wait_board.offset_left = -196.0
	skip_wait_board.offset_right = -20.0
	skip_wait_board.offset_top = 58.0
	skip_wait_board.offset_bottom = 118.0
	skip_wait_board.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	skip_wait_board.pressed.connect(_on_skip_wait_pressed)
	hud.add_child(boss_banner)
	hud.set_values(target.hp, target.shield)
	hud.set_wave(wave)
	player.abilities.definitions = $UI/UpgradesPurchase.ability_definitions
	hud.bind_abilities(player.abilities)
	set_hud()
	set_variables()
	_remember_wave_start()
	set_signals()
	add_child(pathfinder)
	pathfinder.build(_world_bounds())
	if Global.play_intro:
		Global.play_intro = false
		_start_intro()
	else:
		# Ricomincia: niente scenetta, parte subito la prima ondata con il suo jingle
		Sfx.play(Sfx.WAVE_START)
		MusicManager.after_jingle(Sfx.WAVE_START, "wave")

# Scenetta introduttiva: il livello resta fermo finché non arriva gameplay_start (fine scenetta o Salta)
func _start_intro():
	Global.intro_sequence = true
	var intro := IntroSequence.new()
	add_child(intro)
	intro.gameplay_start.connect(_begin_gameplay)
	intro.finished.connect(_on_intro_finished)
	intro.play(self, player, target, $Camera2D, hud, pathfinder)

func _begin_gameplay():
	Global.intro_sequence = false
	player.play_area = _play_area()
	Sfx.play(Sfx.WAVE_START)
	MusicManager.after_jingle(Sfx.WAVE_START, "wave")

func _on_intro_finished():
	Global.intro_sequence = false

#Part of the fixed camera view left free by the HUD bands, in global coordinates
func _play_area() -> Rect2:
	var camera: Camera2D = $Camera2D
	var view := get_viewport_rect().size / camera.zoom
	var top: float = hud.top_band.custom_minimum_size.y / camera.zoom.y
	var bottom: float = hud.bottom_band.custom_minimum_size.y / camera.zoom.y
	return Rect2(camera.global_position - view / 2.0 + Vector2(0.0, top), view - Vector2(0.0, top + bottom))

#Area covered by the map, the spawn zones and the target, in global coordinates
func _world_bounds() -> Rect2:
	var bounds := Rect2(target.global_position, Vector2.ZERO)
	for layer: TileMapLayer in [$World/TutorialMap/Ground]:
		var tile := Vector2(layer.tile_set.tile_size)
		var used := layer.get_used_rect()
		bounds = bounds.merge(layer.get_global_transform() * Rect2(Vector2(used.position) * tile, Vector2(used.size) * tile))
	for area: CollisionShape2D in spawn_area.spawn_areas:
		var size: Vector2 = area.shape.size
		bounds = bounds.merge(Rect2(area.global_position - size / 2.0, size))
	return bounds

#Enemis spawn and check of completed wave
func _process(delta):
	# Game over scene: no more spawns and no end of wave (the game over wins over a wave ending at the same time)
	if Global.game_over_sequence or Global.intro_sequence:
		return
	spawn_wait = maxf(spawn_wait - delta, 0.0)
	spawn_enemy()
	check_all_eliminated()
	if next_wave_timer.time_left > 0:
		update_timer_text()
	else:
		skip_wait_board.hide()

#Check if all enemies defeated and set timer to next wave
func check_all_eliminated():
	if(total_enemies == defeated_level and next_wave_timer.is_stopped()):
		Sfx.play(Sfx.WAVE_COMPLETE)
		_award_wave_bonus()
		if wave >= Formulas.FINAL_WAVE:
			MusicManager.fade_out()
			_win()
			return
		if Perks.has("love_letter"):
			target.restore_loyalty(Perks.LOVE_LETTER_SHARE)
		MusicManager.after_jingle(Sfx.WAVE_COMPLETE, "pause")
		next_wave.visible = true
		next_wave_timer.start(wave_wait)
		SignalManager.wave_purchase_item.emit(wave)
		update_timer_text()

# Quota di monete in più rispetto a quelle guadagnate nell'ondata, secondo lo stato del ragazzo a ondata finita (WaveBonus)
func wave_bonus_rate() -> float:
	return WaveBonus.rate(target.hp, target.max_hp, target.shield, target.max_shield)

# Quota in più se il ragazzo non è mai stato colpito durante l'ondata.
func wave_clean_bonus_rate() -> float:
	return WaveBonus.clean_rate(wave_bonus_rate(), not wave_was_hit)

func _remember_wave_start():
	wave_was_hit = false

func _on_wave_attack(damage, _attacker):
	if damage > 0 and not Global.game_over_sequence:
		wave_was_hit = true

func _award_wave_bonus():
	var rate = wave_bonus_rate()
	var clean_rate = wave_clean_bonus_rate()
	var boss_rate = WaveBonus.BOSS if wave_boss_defeated else 0.0
	var bonus = roundi(wave_currency * (rate + boss_rate + clean_rate))
	if bonus <= 0:
		return
	Global.currency += bonus
	if wave >= Formulas.FINAL_WAVE:
		return
	# Una riga per ogni quota che si applica; se ce n'è una sola sta sul titolo
	var lines = []
	if rate > 0.0:
		lines.append(tr("wave_bonus") % roundi(rate * 100))
	if boss_rate > 0.0:
		lines.append(tr("wave_boss_bonus") % roundi(boss_rate * 100))
	if clean_rate > 0.0:
		lines.append(tr("wave_no_hit_bonus") % roundi(clean_rate * 100))
	bonus_popup.play(lines[0], tr("wave_bonus_coins") % bonus, "\n".join(lines.slice(1)))

# The celebration starts after the final bonus is credited without a popup.
func _win():
	Global.game_over_sequence = true   # stops spawns, end-of-wave checks and the pause menu, as in the game over
	SignalManager.wave_purchase_item.emit(wave)   # for the PlaytestLog WAVE_END line
	SignalManager.victory.emit()
	var sequence = preload("res://Scripts/victory_sequence.gd").new()
	add_child(sequence)
	sequence.play_victory(player, target, _play_area(), pathfinder)
	await sequence.finished
	Sfx.play(Sfx.VICTORY)
	game_over.set_victory(points)
	game_over.visible = true
	get_tree().paused = true

func update_timer_text():
	var seconds := ceili(next_wave_timer.time_left)
	# Un tic a ogni secondo del conto alla rovescia finale (5, 4, 3, 2, 1); poi il fischio all'inizio dell'ondata
	if seconds != _last_countdown_second and seconds <= COUNTDOWN_TICKS:
		Sfx.play(Sfx.COUNTDOWN_TICK)
	_last_countdown_second = seconds
	next_wave.text = tr("wave_countdown") % seconds
	# Il pulsante salta tutto il conto alla rovescia e fa partire subito l'ondata
	skip_wait_board.visible = next_wave.visible and not Global.is_in_purchase

func _on_skip_wait_pressed() -> void:
	skip_wait_board.hide()
	next_wave_timer.stop()
	_on_next_wave_timer_timeout()

func spawn_enemy():
	if spawn_number <= 0 or spawn_wait > 0.0:
		return
	var boss_slot = spawn_number >= total_enemies - EnemyClasses.boss_count(wave) and spawn_number < total_enemies
	var allow_ranged := ranged_spawned < floori(total_enemies * 0.4)
	var enemy_class: Dictionary
	if boss_slot:
		#The bosses never count for the on-screen limit: they are born even when it is reached
		enemy_class = EnemyClasses.pick_boss(wave, allow_ranged)
	else:
		if _alive_count() >= Formulas.max_alive(wave):
			return
		enemy_class = EnemyClasses.draw(wave_counts, _alive_by_class(), wave, allow_ranged, float(total_enemies - spawn_number) / total_enemies)
		if enemy_class.is_empty():
			return
	_spawn_one(enemy_class, spawn_number == total_enemies)
	if total_enemies > SPAWN_STAGGER_ABOVE:
		spawn_wait = Formulas.spawn_interval(wave)

func _spawn_one(enemy_class: Dictionary, first_of_wave: bool):
	if enemy_class.attack == "kiss":
		ranged_spawned += 1
	var spawn_point = spawn_area.calculate_spawn_point()
	var spawn = enemy.instantiate()
	spawn.position = to_local(spawn_point)
	var selected_look := _choose_wave_look(enemy_class, first_of_wave, _occupied_looks(enemy_class))
	spawn.look = selected_look
	add_child(spawn)
	spawn.pathfinder = pathfinder
	spawn.set_spawn_values(target,
		Formulas.calculate("health", wave, base_enemy_health),
		Formulas.calculate("damage", wave, base_enemy_damage),
		enemy_class,
		wave
	)
	spawn.look = selected_look
	EnemyPalette.apply(spawn.hit_material, spawn.look, EnemyClasses.atlas_look(enemy_class))
	spawn_number -= 1

func _look_family(enemy_class: Dictionary) -> String:
	var id: String = enemy_class.id
	return "boss" if enemy_class.boss > 0 else ("lifeguard" if id.begins_with("lifeguard_") else id)

func _occupied_looks(enemy_class: Dictionary) -> Array:
	var used := []
	var family := _look_family(enemy_class)
	for other in get_tree().get_nodes_in_group("enemy"):
		if other.hp > 0 and _look_family(other.enemy_class) == family:
			used.append(_look_key(other.look))
	return used

func _choose_wave_look(enemy_class: Dictionary, first_of_wave: bool, used: Array) -> Dictionary:
	var id: String = enemy_class.id
	var atlas := EnemyClasses.atlas_look(enemy_class)
	var variants: Array
	if enemy_class.boss > 0:
		# Almeno una boss presente ha sempre la colorazione base: la prima che nasce, se nessuna in campo ce l'ha già
		if not used.has(_look_key(atlas)):
			return atlas
		variants = EnemyPalette.boss_variants(atlas)
	elif id == EnemyClasses.BASE_ID:
		variants = EnemyPalette.base_variants()
	else:
		variants = EnemyPalette.variants(atlas, enemy_class.hair_variants, enemy_class.costume_variants)
	var available := variants.filter(func(look): return not used.has(_look_key(look)))
	if available.is_empty():
		push_warning("Palette esaurita per %s nell'ondata %d" % [_look_family(enemy_class), wave])
		available = variants
	return EnemyPalette.original() if first_of_wave and id == EnemyClasses.BASE_ID else available.pick_random()

func _look_key(look: Dictionary) -> Array:
	return [look.hair.tones, look.costume.tones]

#Living enemies in the field that count for the on-screen limit (Formulas.max_alive): the bosses do not
func _alive_count() -> int:
	var total = 0
	for other in get_tree().get_nodes_in_group("enemy"):
		if other.hp > 0 and not other.is_boss():
			total += 1
	return total

#Living enemies per class id (EnemyClasses), for the max_alive limit
func _alive_by_class() -> Dictionary:
	var counts = {}
	for other in get_tree().get_nodes_in_group("enemy"):
		if other.hp > 0:
			counts[other.enemy_class.id] = counts.get(other.enemy_class.id, 0) + 1
	return counts

#Coins of the enemy's class (EnemyClasses `coins`), same points for every class
func _on_defeated(defeated_enemy):
	defeated_total += 1
	defeated_level += 1
	remain -= 1
	points = points + (point_multiplier * base_enemy_points)
	var earned = roundi((currency_multiplier + Perks.coin_bonus()) * defeated_enemy.enemy_class.coins)
	Global.currency += earned
	wave_currency += earned
	if defeated_enemy.enemy_class.boss > 0:
		wave_boss_defeated = true
		if remain > 0:
			# La boss cade con l'ondata ancora in corso: jingle di vittoria sulla boss e poi un brano d'ondata normale
			Sfx.play_jingle(Sfx.BOSS_DEFEAT)
			MusicManager.after_jingle(Sfx.BOSS_DEFEAT, "wave")
		var shield_before: float = target.shield
		var hp_before: float = target.hp
		var fatigue_before: float = player.abilities.fatigue
		target.restore_bars(BOSS_RESTORE)
		player.abilities.restore_fatigue(BOSS_RESTORE)
		hud.show_boss_bonus(target.shield - shield_before, target.hp - hp_before, player.abilities.fatigue - fatigue_before)
	hud.set_defeated(defeated_total)
	hud.set_remain(remain)

func _on_next_wave_timer_timeout():
	# Con una boss in arrivo il jingle di inizio ondata è la sua versione cupa e compare l'avviso
	if EnemyClasses.boss_count(wave + 1) > 0:
		Sfx.play(Sfx.WAVE_START_BOSS)
		MusicManager.after_jingle(Sfx.WAVE_START_BOSS, "boss")
		boss_banner.play()
	else:
		Sfx.play(Sfx.WAVE_START)
		MusicManager.after_jingle(Sfx.WAVE_START, "wave")
	next_wave.visible = false
	set_next_wave()

#The boyfriend leaves with the girl who made the last attack; the panel appears when the scene ends
func _on_game_over(last_attacker):
	MusicManager.fade_out()
	next_wave_timer.stop()
	next_wave.visible = false
	skip_wait_board.hide()
	var sequence := GameOverSequence.new()
	add_child(sequence)
	sequence.finished.connect(_show_game_over)
	sequence.play(player, target, last_attacker, player_home, _play_area(), pathfinder)

func _show_game_over():
	MusicManager.stop_music()
	Sfx.play(Sfx.GAME_OVER)
	game_over.set_points(points)
	game_over.visible = true
	get_tree().paused = true


#Enemies still to be born per class (EnemyClasses.wave_counts), worked out from Files/wave_mix.csv as the wave starts; the bosses are not in it
func _plan_wave():
	ranged_spawned = 0
	planned_counts = EnemyClasses.wave_counts(wave, total_enemies - EnemyClasses.boss_count(wave), planned_counts)
	wave_counts = planned_counts.duplicate()

func set_next_wave():
	wave += 1
	hud.set_wave(wave)
	total_enemies = Formulas.calculate("enemies", wave, base_enemy_number)
	total_enemies += Perks.extra_enemies(total_enemies)
	remain = total_enemies
	hud.set_remain(remain)
	spawn_number = total_enemies
	_plan_wave()
	defeated_level = 0
	wave_currency = 0
	wave_boss_defeated = false
	_remember_wave_start()
	if Global.is_in_purchase:
		Global.is_in_purchase = false

func set_signals():
	SignalManager.game_over.connect(_on_game_over)
	SignalManager.defeated.connect(_on_defeated)
	SignalManager.attack_target.connect(_on_wave_attack)
	SignalManager.item_bonus_purchased.connect(_on_bonus_purchased)
	SignalManager.item_expired.connect(_on_item_expired)

# Acquisto Bonus: la percentuale si somma al moltiplicatore delle monete (1.0 = 100%)
func _on_bonus_purchased(data: Dictionary):
	if data["effect"] == "coin_bonus":
		currency_multiplier += data["bonus"]

# Un bonus temporaneo sulle monete è finito: si toglie la percentuale che aveva aggiunto
func _on_item_expired(data: Dictionary):
	if data["category"] == "Bonus" and data["effect"] == "coin_bonus":
		currency_multiplier -= data["bonus"]

func set_variables():
	total_enemies = base_enemy_number
	spawn_number = base_enemy_number
	remain = base_enemy_number
	_plan_wave()
	point_multiplier = 1
	currency_multiplier = 1.0
	Global.currency = 0

func set_hud():
	hud.set_defeated(defeated_total)
	hud.set_remain(total_enemies)
