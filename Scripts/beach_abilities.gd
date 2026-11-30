extends Node2D
class_name BeachAbilities

const TOWEL_RADIUS := 210.0
const SHELLS_MAX_RADIUS := 260.0
const BASE_MAX_FATIGUE := 100.0
const BASE_RECOVERY := 6.0

var fatigue := BASE_MAX_FATIGUE
var max_fatigue := BASE_MAX_FATIGUE
var recovery := BASE_RECOVERY
var definitions: Dictionary = {}
var _levels := {}
var _cooldowns := {}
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

func _physics_process(delta: float):
	if Global.is_in_purchase or Global.game_over_sequence:
		return
	fatigue = minf(fatigue + recovery * delta, max_fatigue)
	for id in _cooldowns:
		_cooldowns[id] = maxf(_cooldowns[id] - delta, 0.0)
	Global.whistle_left = maxf(Global.whistle_left - delta, 0.0)
	if _shells_left > 0.0:
		_shells_left = maxf(_shells_left - delta, 0.0)
		_update_shells_slow()

func is_owned(id: String) -> bool:
	return _levels.has(id)

func describe(id: String) -> String:
	return AbilityCatalog.describe(definitions[id], _levels.get(id, 1))

func is_ready(id: String) -> bool:
	return is_owned(id) and not Global.is_in_purchase and not Global.game_over_sequence \
		and not get_tree().paused and float(_cooldowns.get(id, 0.0)) <= 0.0 and fatigue >= definitions[id]["cost"]

func cooldown_progress(id: String) -> float:
	return 1.0 - float(_cooldowns.get(id, 0.0)) / definitions[id]["cooldown"]

func activate(id: String) -> bool:
	if not is_ready(id):
		return false
	var definition: Dictionary = definitions[id]
	var rank := AbilityCatalog.level_at(definition, _levels[id])
	fatigue -= definition["cost"]
	_cooldowns[id] = definition["cooldown"]
	match id:
		"towel":
			var damage_percent: int = rank["damage_percent"]
			for enemy in get_tree().get_nodes_in_group("enemy"):
				if enemy.hp > 0 and global_position.distance_squared_to(enemy.global_position) <= TOWEL_RADIUS * TOWEL_RADIUS:
					var damage := floori(enemy.get_max_health() * damage_percent / 100.0)
					if damage > 0:
						enemy.take_damage(damage, enemy.global_position - global_position, 0.5)
		"sand_burst":
			get_parent().launch_sand_burst(rank["damage_percent"], rank["projectile_count"])
		"whistle":
			Global.whistle_left = rank["duration"]
		"shells":
			_shells_center = global_position
			_shells_left = rank["duration"]
			# The level scales the area of the patch, so its radius scales with the square root.
			_shells_radius = float(floori(SHELLS_MAX_RADIUS * sqrt(rank["area_fraction"])))
			_shells_speed_multiplier = 1.0 - AbilityCatalog.slow_percent(rank) / 100.0
			_update_shells_slow()
	return true

func _update_shells_slow():
	for enemy in get_tree().get_nodes_in_group("enemy"):
		var inside: bool = _shells_left > 0.0 and enemy.hp > 0 \
			and _shells_center.distance_squared_to(enemy.global_position) <= _shells_radius * _shells_radius
		enemy.shells_slow_multiplier = _shells_speed_multiplier if inside else 1.0
	queue_redraw()

# The patch stays on the sand while the player moves.
func _draw():
	if _shells_left <= 0.0:
		return
	var center := to_local(_shells_center)
	draw_circle(center, _shells_radius, Color(0.67, 0.35, 0.16, 0.16))
	draw_arc(center, _shells_radius, 0.0, TAU, 64, Color(0.43, 0.21, 0.13, 0.70), 3.0, true)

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
