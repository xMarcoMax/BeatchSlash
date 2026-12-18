extends Node2D
class_name BeachAbilities

signal cooldown_blocked(id: String, seconds: int)
signal ability_notice(text: String)

const TOWEL_MAX_RADIUS := 210.0
# The towel deals its damage while it stays fully open (from the key frame until it starts to fold), to each enemy once
const TOWEL_DAMAGE_TIME := TowelWhip.FOLD_START - TowelWhip.UNFOLD_TIME
const BASE_MAX_FATIGUE := 100.0
const BASE_RECOVERY := 1.5
# Seconds after the Fatica is spent before it starts to recover
const FATIGUE_RECOVERY_DELAY := 3.0
const RESTORE_PAID_WAIT := 5.0
const WHISTLE_FIRST_MIN_ENEMIES := 5
# The abilities aimed with a preview and thrown at the second click (the others start at once)
const AIMED := ["sand_burst"]
const PREVIEW_COLOR := Color(0.23, 0.08, 0.09, 0.58)
const PREVIEW_RINGS := 10
const PREVIEW_SLICES := 16
# Share of the reach and of the half-width where the shadow starts to fade (the sides fade only over their last few percent, so the
# visible width is the fan: the outer balls fly along its two sides)
const PREVIEW_SOLID := 0.55
const PREVIEW_SIDE_SOLID := 0.93

var fatigue := BASE_MAX_FATIGUE
var max_fatigue := BASE_MAX_FATIGUE
# Maximum without the Pettorale da Maratona multiplier: the shop items add to it, the pact multiplies the total
var _raw_max_fatigue := BASE_MAX_FATIGUE
var recovery := BASE_RECOVERY
var definitions: Dictionary = {}
var _levels := {}
var _cooldowns := {}
# Id of the ability waiting for the aiming click (empty = none)
var aiming := ""
# The right click that cancelled the aiming must not throw a ball either, even held down with the Secchiello Senza Fondo
var throw_blocked := false
# Ability chosen and waiting for its gesture to reach the key frame (the player calls apply_pending then): id, aim, target
var _pending := {}
var _recovery_pause := 0.0
var _restore_paid_wait := 0.0
# Wave whose whistle gate is open: from the moment WHISTLE_FIRST_MIN_ENEMIES enemies were seen at once, the whistle works for the rest of that wave
var _whistle_open_wave := -1
var _towel_left := 0.0
var _towel_radius := 0.0
var _towel_damage := 0
var _towel_hit := {}

func _ready():
	process_physics_priority = -10
	Global.whistle_left = 0.0
	SignalManager.item_player_purchased.connect(_on_purchase)
	SignalManager.perk_acquired.connect(_on_perk)
	SignalManager.defeated.connect(_on_enemy_defeated)

func _exit_tree():
	Global.whistle_left = 0.0

func _process(_delta: float):
	if aiming != "":
		queue_redraw()

func _physics_process(delta: float):
	if Global.intro_sequence:
		cancel_aim()
		return
	if Global.game_over_sequence:
		cancel_aim()
		return
	# Fatigue, cooldowns and the whistle keep running with the shop open; only using an ability is blocked there
	if Global.is_in_purchase:
		cancel_aim()
	if _recovery_pause > 0.0:
		_recovery_pause -= delta
	else:
		fatigue = minf(fatigue + recovery * delta, max_fatigue)
	for id in _cooldowns:
		_cooldowns[id] = maxf(_cooldowns[id] - delta, 0.0)
	_restore_paid_wait = maxf(_restore_paid_wait - delta, 0.0)
	Global.whistle_left = maxf(Global.whistle_left - delta, 0.0)
	if is_owned("whistle"):
		_first_whistle_needs_enemies()
	if _towel_left > 0.0:
		_towel_left -= delta
		_hit_towel()

func restore_fatigue(fraction: float):
	fatigue = minf(fatigue + max_fatigue * fraction, max_fatigue)

func cooldown_left(id: String) -> float:
	return float(_cooldowns.get(id, 0.0))

func has_any() -> bool:
	return not _levels.is_empty()

func is_owned(id: String) -> bool:
	return _levels.has(id)

# Number key (1-4) of an ability: its position among the slots, whether or not it is already bought
func slot_number(id: String) -> int:
	return definitions.keys().find(id) + 1

# Keys 1-4 do the same as a click on the slot
func _unhandled_input(event: InputEvent):
	if Global.intro_sequence:
		return
	for id in definitions:
		if event.is_action_pressed("ability_%d" % slot_number(id)):
			activate(id)
			get_viewport().set_input_as_handled()
			return

func level_of(id: String) -> int:
	return int(_levels.get(id, 0))

func describe(id: String) -> String:
	return AbilityCatalog.describe(definitions[id], _levels.get(id, 1))

func fatigue_cost(id: String, level: int = 0) -> int:
	return AbilityCatalog.fatigue_cost(definitions[id], level if level > 0 else level_of(id))

func cooldown_duration(id: String) -> float:
	return (float(definitions[id]["cooldown"]) + maxi(level_of(id) - 1, 0)) * Perks.cooldown_mult()

func restore_price() -> int:
	var level := level_of("restore")
	var coins := AbilityCatalog.restore_coin_cost(level)
	return coins + (2 * fatigue_cost("restore") if cooldown_left("restore") > 0.0 else 0)

func restore_fatigue_cost() -> float:
	return fatigue_cost("restore") * (0.5 if cooldown_left("restore") > 0.0 else 1.0)

func restore_paid_wait() -> float:
	return _restore_paid_wait

func wave_active() -> bool:
	var level = get_parent().get_parent()
	return level.next_wave_timer.is_stopped() and level.defeated_level < level.total_enemies

func _restore_useful() -> bool:
	var boy = get_parent().get_parent().get_node("Boyfriend")
	return boy.hp < boy.max_hp or boy.shield < boy.max_shield or fatigue < max_fatigue

func _first_whistle_needs_enemies() -> bool:
	var level = get_parent().get_parent()
	if not wave_active() or _whistle_open_wave == level.wave:
		return false
	if _enough_visible_enemies(get_tree().get_nodes_in_group("enemy")):
		_whistle_open_wave = level.wave
		return false
	return true

static func _enough_visible_enemies(enemies: Array) -> bool:
	var visible_count := 0
	for enemy in enemies:
		if enemy.hp > 0 and enemy.is_sprite_on_screen():
			visible_count += 1
			if visible_count >= WHISTLE_FIRST_MIN_ENEMIES:
				return true
	return false

func is_ready(id: String) -> bool:
	# Between waves every ability is off (cooldowns and Fatigue keep running); it is usable again as the next wave starts
	if not is_owned(id) or not wave_active() or Global.is_in_purchase or Global.game_over_sequence or Global.intro_sequence or get_tree().paused or not _pending.is_empty():
		return false
	if id == "restore":
		return wave_active() and _restore_useful() and Global.currency >= restore_price() \
			and fatigue >= restore_fatigue_cost() and (cooldown_left(id) <= 0.0 or _restore_paid_wait <= 0.0)
	if id == "whistle":
		if not wave_active():
			return false
		if cooldown_left(id) <= 0.0 and fatigue >= fatigue_cost(id) and _first_whistle_needs_enemies():
			return false
	return cooldown_left(id) <= 0.0 and fatigue >= fatigue_cost(id)

func cooldown_progress(id: String) -> float:
	return 1.0 - float(_cooldowns.get(id, 0.0)) / cooldown_duration(id)

# Slot click. A fan ability enters aiming (nothing is spent yet); clicking its slot again, or another slot, or the throw button cancels the aiming.
func activate(id: String) -> bool:
	if Global.intro_sequence:
		return false
	if aiming != "":
		var was_same := aiming == id
		cancel_aim()
		if was_same:
			return false
	if id == "restore" and is_owned(id) and not Global.is_in_purchase and not Global.game_over_sequence and not get_tree().paused:
		if not wave_active():
			ability_notice.emit(tr("skill_restore_wave_only"))
		elif not _restore_useful():
			ability_notice.emit(tr("skill_restore_full"))
		elif cooldown_left(id) > 0.0:
			var remaining := ceili(cooldown_left(id))
			var paid := ceili(_restore_paid_wait)
			ability_notice.emit(tr("skill_restore_wait") % [remaining, paid] if paid > 0 else tr("skill_restore_wait_paid_ready") % remaining)
	if not is_ready(id):
		if id == "whistle" and is_owned(id) and not Global.is_in_purchase and not Global.game_over_sequence and not get_tree().paused and not wave_active():
			ability_notice.emit(tr("skill_whistle_wave_only"))
		elif id == "whistle" and is_owned(id) and not Global.is_in_purchase and not Global.game_over_sequence and not get_tree().paused and _first_whistle_needs_enemies():
			ability_notice.emit(tr("skill_whistle_min_enemies") % WHISTLE_FIRST_MIN_ENEMIES)
		elif id != "restore" and is_owned(id) and not Global.is_in_purchase and not Global.game_over_sequence and not get_tree().paused and cooldown_left(id) > 0.0:
			cooldown_blocked.emit(id, ceili(cooldown_left(id)))
		return false
	if id in AIMED:
		aiming = id
		queue_redraw()
		return true
	if not get_parent().can_start_ability():
		return false
	_request(id, Vector2.ZERO, Vector2.ZERO)
	return true

func cancel_aim():
	if aiming != "":
		aiming = ""
		queue_redraw()

# Aiming: the left click on the field (not on a HUD control) confirms and does not swing the racket; the throw button cancels
# without throwing, so the ability is kept
func _input(event: InputEvent):
	if event.is_action_released("shoot_sand"):
		throw_blocked = false
	if aiming == "":
		return
	if event.is_action_pressed("shoot_sand"):
		cancel_aim()
		throw_blocked = true
		get_viewport().set_input_as_handled()
		return
	if not (event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT):
		return
	if get_viewport().gui_get_hovered_control() != null:
		return
	get_viewport().set_input_as_handled()
	# Still busy with a throw that has not left the hand: keep aiming, the player clicks again
	if not get_parent().can_start_ability():
		return
	var id := aiming
	cancel_aim()
	if is_ready(id):
		var aim: Vector2 = get_global_mouse_position() - get_parent().burst_origin()
		_request(id, aim.normalized() if not aim.is_zero_approx() else Vector2.RIGHT, Vector2.ZERO)

# Radius of the Telo Schioccante: the level scales the area of the circle, so its radius scales with the square root
func towel_radius(level: int) -> float:
	return float(floori(TOWEL_MAX_RADIUS * sqrt(AbilityCatalog.level_at(definitions["towel"], level)["area_fraction"])))

# The choice is made: the player starts the gesture and calls apply_pending at its key frame. Fatica and cooldown are spent there.
func _request(id: String, aim: Vector2, target: Vector2):
	_pending = {"id": id, "aim": aim, "target": target}
	if id == "restore":
		_pending["fatigue_cost"] = restore_fatigue_cost()
		_pending["price"] = restore_price()
	get_parent().begin_ability(id, aim)
	if id == "towel":
		# The spin starts at once: the towel unfolds with it (the gesture has just set the direction she faces)
		var whip := TowelWhip.new()
		add_child(whip)
		whip.setup(towel_radius(_levels[id]), get_parent().last_animation)
		Sfx.play(Sfx.TOWEL_SPIN)

func apply_pending():
	if _pending.is_empty():
		return
	var id: String = _pending["id"]
	var aim: Vector2 = _pending["aim"]
	var cost: float = _pending.get("fatigue_cost", fatigue_cost(id))
	var coin_price: int = _pending.get("price", 0)
	_pending = {}
	if id == "restore" and (not wave_active() or not _restore_useful()):
		return
	var definition: Dictionary = definitions[id]
	var rank := AbilityCatalog.level_at(definition, _levels[id])
	if id == "restore":
		Global.currency -= coin_price
	if id != "restore":
		fatigue = maxf(fatigue - cost, 0.0)
	_recovery_pause = FATIGUE_RECOVERY_DELAY
	_cooldowns[id] = cooldown_duration(id)
	match id:
		"towel":
			_towel_radius = towel_radius(_levels[id])
			_towel_damage = rank["damage_percent"]
			_towel_hit.clear()
			_towel_left = TOWEL_DAMAGE_TIME
			_hit_towel()
			Sfx.play(Sfx.TOWEL_SNAP)
		"sand_burst":
			get_parent().launch_sand_burst(rank["damage_percent"], rank["projectile_count"], aim)
			Sfx.play(Sfx.SAND_BUCKET_TOSS)
		"whistle":
			Global.whistle_left = rank["duration"]
			Sfx.play(Sfx.WHISTLE_BLOW)
		"restore":
			_restore_paid_wait = RESTORE_PAID_WAIT
			var fraction: float = rank["damage_percent"] / 100.0
			var boyfriend: Node2D = get_parent().get_parent().get_node("Boyfriend")
			boyfriend.restore_bars(fraction)
			restore_fatigue(fraction)
			fatigue = maxf(fatigue - cost, 0.0)
			RestoreEffect.show_on(get_parent(), true)
			RestoreEffect.show_on(boyfriend, false)
			Sfx.play(Sfx.RESTORE_WAVE)
			Sfx.play(Sfx.RESTORE_SPARKLE)
	SignalManager.ability_used.emit(id, _levels[id], fatigue)

# Each enemy inside the open towel is hit once while the damage window lasts
func _hit_towel():
	for enemy in get_tree().get_nodes_in_group("enemy"):
		if enemy.hp > 0 and not _towel_hit.has(enemy.get_instance_id()) and global_position.distance_squared_to(enemy.global_position) <= _towel_radius * _towel_radius:
			_towel_hit[enemy.get_instance_id()] = true
			var damage: int = enemy.percent_damage(_towel_damage)
			if damage > 0:
				enemy.take_damage(damage, enemy.global_position - global_position, 0.5, "towel")

# The aiming preview of the active ability (the patch itself is a ShellPatch in the level)
func _draw():
	if aiming == "sand_burst":
		_draw_burst_preview()

# Soft shadow shaped like a circle sector from the throwing hand towards the pointer: as wide as the fan and as long as the balls fly.
# It stays solid near the hand and fades out before the arc and the side rays, so no edge shows.
func _draw_burst_preview():
	var player = get_parent()
	var origin: Vector2 = player.burst_origin()
	var aim: Vector2 = get_global_mouse_position() - origin
	var angle := aim.angle() if not aim.is_zero_approx() else 0.0
	var half: float = player.SAND_BURST_ANGLE * 0.5
	var reach: float = player.burst_range()
	for ring in PREVIEW_RINGS:
		var r0 := float(ring) / PREVIEW_RINGS
		var r1 := float(ring + 1) / PREVIEW_RINGS
		for slice in PREVIEW_SLICES:
			var a0 := lerpf(-1.0, 1.0, float(slice) / PREVIEW_SLICES)
			var a1 := lerpf(-1.0, 1.0, float(slice + 1) / PREVIEW_SLICES)
			# At the hand the two inner corners coincide: a triangle, not a degenerate quad
			var corners := [Vector2(0.0, 0.0), Vector2(r1, a0), Vector2(r1, a1)] if ring == 0 else [Vector2(r0, a0), Vector2(r1, a0), Vector2(r1, a1), Vector2(r0, a1)]
			var points := PackedVector2Array()
			var colors := PackedColorArray()
			for corner in corners:
				points.append(to_local(origin + Vector2.from_angle(angle + corner.y * half) * reach * corner.x))
				var fade := (1.0 - smoothstep(PREVIEW_SOLID, 1.0, corner.x)) * (1.0 - smoothstep(PREVIEW_SIDE_SOLID, 1.0, absf(corner.y)))
				colors.append(Color(PREVIEW_COLOR, PREVIEW_COLOR.a * fade))
			draw_polygon(points, colors)

func _on_purchase(data: Dictionary):
	match data["effect"]:
		"ability":
			var id: String = data["id"]
			if definitions.has(id):
				_levels[id] = data["ability_level"]
		"fatigue_max":
			_raw_max_fatigue += roundi(BASE_MAX_FATIGUE * data["bonus"])
			_refresh_max_fatigue()
		"fatigue_recovery":
			recovery += BASE_RECOVERY * data["bonus"]

func _refresh_max_fatigue():
	max_fatigue = roundi(_raw_max_fatigue * Perks.fatigue_max_mult())

func _on_perk(id: String, _level: int):
	if id == "marathon_bib":
		_refresh_max_fatigue()

# Spuntino da Campione: ogni nemica sconfitta restituisce una quota della Fatica massima
func _on_enemy_defeated(_enemy):
	var share := Perks.snack_share()
	if share > 0.0:
		restore_fatigue(share)
