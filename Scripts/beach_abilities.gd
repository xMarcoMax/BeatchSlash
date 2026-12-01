extends Node2D
class_name BeachAbilities

const TOWEL_RADIUS := 210.0
const SHELLS_MAX_RADIUS := 260.0
const BASE_MAX_FATIGUE := 100.0
const BASE_RECOVERY := 6.0
# The ability that is aimed with a preview and thrown at the second click (the others fire at once)
const AIMED := "sand_burst"
const PREVIEW_COLOR := Color(0.23, 0.08, 0.09, 0.58)
const PREVIEW_RINGS := 10
const PREVIEW_SLICES := 16
# Share of the reach and of the half-width where the shadow starts to fade (the sides fade only over their last few percent, so the
# visible width is the fan: the outer balls fly along its two sides)
const PREVIEW_SOLID := 0.55
const PREVIEW_SIDE_SOLID := 0.93

var fatigue := BASE_MAX_FATIGUE
var max_fatigue := BASE_MAX_FATIGUE
var recovery := BASE_RECOVERY
var definitions: Dictionary = {}
var _levels := {}
var _cooldowns := {}
# Id of the ability waiting for the aiming click (empty = none)
var aiming := ""
# The right click that cancelled the aiming must not throw a ball either, even held down with the Secchiello Senza Fondo
var throw_blocked := false
var _shells_center := Vector2.ZERO
var _shells_left := 0.0
var _shells_radius := 0.0
var _shells_speed_multiplier := 1.0

func _ready():
	process_physics_priority = -10
	Global.whistle_left = 0.0
	SignalManager.item_player_purchased.connect(_on_purchase)

func _exit_tree():
	Global.whistle_left = 0.0

func _process(_delta: float):
	if aiming != "":
		queue_redraw()

func _physics_process(delta: float):
	if Global.is_in_purchase or Global.game_over_sequence:
		cancel_aim()
		return
	fatigue = minf(fatigue + recovery * delta, max_fatigue)
	for id in _cooldowns:
		_cooldowns[id] = maxf(_cooldowns[id] - delta, 0.0)
	Global.whistle_left = maxf(Global.whistle_left - delta, 0.0)
	if _shells_left > 0.0:
		_shells_left = maxf(_shells_left - delta, 0.0)
		_update_shells_slow()

func restore_fatigue(fraction: float):
	fatigue = minf(fatigue + max_fatigue * fraction, max_fatigue)

func cooldown_left(id: String) -> float:
	return float(_cooldowns.get(id, 0.0))

func has_any() -> bool:
	return not _levels.is_empty()

func is_owned(id: String) -> bool:
	return _levels.has(id)

func describe(id: String) -> String:
	return AbilityCatalog.describe(definitions[id], _levels.get(id, 1))

func is_ready(id: String) -> bool:
	return is_owned(id) and not Global.is_in_purchase and not Global.game_over_sequence \
		and not get_tree().paused and float(_cooldowns.get(id, 0.0)) <= 0.0 and fatigue >= definitions[id]["cost"]

func cooldown_progress(id: String) -> float:
	return 1.0 - float(_cooldowns.get(id, 0.0)) / definitions[id]["cooldown"]

# Slot click. A fan ability enters aiming (nothing is spent yet); clicking its slot again, or another slot, or the throw button cancels the aiming.
func activate(id: String) -> bool:
	if aiming != "":
		var was_same := aiming == id
		cancel_aim()
		if was_same:
			return false
	if not is_ready(id):
		return false
	if id == AIMED:
		aiming = id
		queue_redraw()
		return true
	_fire(id, Vector2.ZERO)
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
	var id := aiming
	cancel_aim()
	if is_ready(id):
		var aim: Vector2 = get_global_mouse_position() - get_parent().burst_origin()
		_fire(id, aim.normalized() if not aim.is_zero_approx() else Vector2.RIGHT)

func _fire(id: String, aim: Vector2):
	var definition: Dictionary = definitions[id]
	var rank := AbilityCatalog.level_at(definition, _levels[id])
	fatigue -= definition["cost"]
	_cooldowns[id] = definition["cooldown"]
	match id:
		"towel":
			var damage_percent: int = rank["damage_percent"]
			for enemy in get_tree().get_nodes_in_group("enemy"):
				if enemy.hp > 0 and global_position.distance_squared_to(enemy.global_position) <= TOWEL_RADIUS * TOWEL_RADIUS:
					var damage: int = enemy.percent_damage(damage_percent)
					if damage > 0:
						enemy.take_damage(damage, enemy.global_position - global_position, 0.5, "towel")
		"sand_burst":
			get_parent().launch_sand_burst(rank["damage_percent"], rank["projectile_count"], aim)
		"whistle":
			Global.whistle_left = rank["duration"]
		"shells":
			_shells_center = global_position
			_shells_left = rank["duration"]
			# The level scales the area of the patch, so its radius scales with the square root.
			_shells_radius = float(floori(SHELLS_MAX_RADIUS * sqrt(rank["area_fraction"])))
			_shells_speed_multiplier = 1.0 - AbilityCatalog.slow_percent(rank) / 100.0
			_update_shells_slow()
	SignalManager.ability_used.emit(id, _levels[id], fatigue)

func _update_shells_slow():
	for enemy in get_tree().get_nodes_in_group("enemy"):
		var inside: bool = _shells_left > 0.0 and enemy.hp > 0 and not enemy.is_boss() \
			and _shells_center.distance_squared_to(enemy.global_position) <= _shells_radius * _shells_radius
		enemy.shells_slow_multiplier = _shells_speed_multiplier if inside else 1.0
	queue_redraw()

# The patch stays on the sand while the player moves.
func _draw():
	if aiming != "":
		_draw_burst_preview()
	if _shells_left <= 0.0:
		return
	var center := to_local(_shells_center)
	draw_circle(center, _shells_radius, Color(0.67, 0.35, 0.16, 0.16))
	draw_arc(center, _shells_radius, 0.0, TAU, 64, Color(0.43, 0.21, 0.13, 0.70), 3.0, true)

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
			max_fatigue += roundi(BASE_MAX_FATIGUE * data["bonus"])
		"fatigue_recovery":
			recovery += BASE_RECOVERY * data["bonus"]
