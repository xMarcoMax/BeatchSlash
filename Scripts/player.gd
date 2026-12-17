extends CharacterBody2D


@export var ball : PackedScene
@onready var ray_cast: RayCast2D = $RayCast2D
@onready var animations: AnimatedSprite2D = $AnimatedSprite2D
@onready var moving_throw: Sprite2D = $MovingThrow
@onready var throw_sound: AudioStreamPlayer = $ThrowSound
@onready var melee_sound: AudioStreamPlayer = $MeleeSound
@onready var abilities: BeachAbilities = $BeachAbilities
# Damage of the sand ball and of the melee weapon (the Racchettone); each one grows with its own shop items and with the all-damage one
@export var damage = 10
@export var melee_damage = 20

# Part of the screen between the HUD bands, in global coordinates (set by the level): the player cannot leave it.
# The body extents are the visible sprite around its origin, so no part of the body goes under a band.
var play_area := Rect2()
const BODY_HALF_WIDTH = 40.0
const BODY_TOP = 95.0
const BODY_BOTTOM = 77.0

# Frame 3: the hand releases after 3 frames: 0.094 s at 32 FPS (fastest level), 0.375 s at 8 FPS (slowest).
@export_range(0, 7) var throw_release_frame: int = 3
# A new press is ignored (no throw, no animation) until the previous throw reaches this point (frame + progress):
# 5.5 is the arm about 30 degrees from the body, just before the arm-down frames 6-7.
@export_range(0.0, 8.0) var throw_recovery_frame: float = 5.5
signal throw_released

# Both attacks start at the same FPS and double their own speed on each upgrade.
const ATTACK_FPS_LEVELS = [8.0, 16.0, 32.0]
const SAND_BURST_ANGLE := PI / 3.0
const SAND_BURST_SPEED_FACTOR := 1.8
const SAND_BURST_RANGE_FACTOR := 0.5
var throw_speed_level = 0
# Secchiello Senza Fondo: holding the throw button keeps throwing at the normal rate
var has_continuous_fire = false

# Melee weapon (Racchettone, bought in the shop): left click swings it in a half circle towards the mouse; if her movement direction
# changes during the swing, the swing turns to the new movement direction.
const MELEE_CONTACT = preload("res://Assets/Characters/Player/racket_contact_frames.tres")
const MELEE_HURTBOX_MASK = 2
# Push of a hit (share of Enemy.HIT_KNOCKBACK) by purchases of the damage item of the weapon (ball_damage, melee_damage; the reward
# item that raises both does not count): none without it, barely visible with the first, the full push with the last of its 5.
const PUSH_BY_LEVEL = [0.0, 0.2, 0.4, 0.6, 0.8, 1.0]
var ball_damage_level := 0
var melee_damage_level := 0
# A melee click during a throw whose ball has not left yet is kept this long (seconds)
const MELEE_QUEUE_TIME = 0.4
# The whoosh starts a little before the sweep (the sound swells for about a tenth of a second before its peak)
const MELEE_SOUND_AT = 1.5
var has_melee = false
# Polsino Instancabile: holding the melee button keeps swinging as soon as the previous swing allows it
var has_continuous_melee = false
# The melee button went down on the field (not on a HUD control or an ability aim) and has not been released
var _melee_held := false
var melee_speed_level = 0
var attack_kind := ""
# Enemies already hit by the swing in progress (one hit each)
var _melee_hit := {}
var _melee_shape := ConvexPolygonShape2D.new()
var _melee_query := PhysicsShapeQueryParameters2D.new()
var _previous_blade := PackedVector2Array()
var _previous_blade_direction := -1
var _previous_blade_frame := -1
var _melee_sound_played = false
var _melee_queued = 0.0
# Movement direction name the swing last followed ("" while standing): a different one turns the swing
var _melee_heading := ""

# Walking speed (the run key doubles it)
const WALK_SPEED = 350.0
var speed = WALK_SPEED
var damage_base
var melee_damage_base

# Moving attack atlases: eight columns (attack frames), rows by speed, facing and gait frame.
const GAIT_FRAMES = 8
const ATTACK_FRAMES = 8
const FACINGS = ["up", "down", "right", "left", "up_right", "up_left", "down_right", "down_left"]
const ATLAS_DIRECTIONS = 4
# After a throw ends while she walks, she keeps facing the aim (arm in its last pose) for this long, so throwing fast while
# walking the other way does not flash the walk of the movement direction between two throws
const AIM_HOLD_TIME := 0.4
const MOVING_THROW_DIAGONAL = preload("res://Assets/Characters/Player/player_diagonals_moving_throw.png")
const MOVING_MELEE_CARDINAL = preload("res://Assets/Characters/Player/player_moving_melee.png")
const MOVING_MELEE_DIAGONAL = preload("res://Assets/Characters/Player/player_diagonals_moving_melee.png")
# Moving atlases of the drawn ability gestures: [cardinal, diagonal]
const GESTURE_ATLASES := {
	"whistle": [preload("res://Assets/Characters/Player/player_moving_whistle.png"), preload("res://Assets/Characters/Player/player_diagonals_moving_whistle.png")],
	"restore": [preload("res://Assets/Characters/Player/player_moving_restore.png"), preload("res://Assets/Characters/Player/player_diagonals_moving_restore.png")],
	"sand_burst": [preload("res://Assets/Characters/Player/player_moving_sand_burst.png"), preload("res://Assets/Characters/Player/player_diagonals_moving_sand_burst.png")],
	"towel": [preload("res://Assets/Characters/Player/player_moving_towel.png"), preload("res://Assets/Characters/Player/player_diagonals_moving_towel.png")],
}
@onready var moving_throw_cardinal: Texture2D = moving_throw.texture

var nominal_speed = speed
var last_animation := "down"
var is_attacking := false
var _throw_released := false
var _attack_progress := 0.0
var _attack_fps := 0.0
var _gait_phase := 0.0
var _aim_direction := Vector2.DOWN
# Global point aimed at when the current attack started; the ball is released towards it
var _attack_target := Vector2.ZERO
var aim_hold := 0.0

# Gesture of a BeachAbilities ability: she keeps walking, but throws and swings are blocked until it ends. The effect starts at the
# key frame. Placeholder times in seconds until each ability has its animation.
const ABILITY_KEY_TIME := 0.35
const ABILITY_TIME := 0.6
# Abilities with a drawn gesture (animation `<id>_<direction>` of 8 frames, like the attacks): playing speed in frames per second and
# frame at which the effect starts. The gesture keeps the direction she faces when it starts.
# `hold_from`..`hold_to` frames repeat back and forth for `hold_time` seconds (the effort of a long whistle), then the gesture goes on.
const ABILITY_GESTURES := {
	"whistle": {"fps": 14.0, "key_frame": 3, "hold_from": 3, "hold_to": 5, "hold_time": 0.6},
	"restore": {"fps": 14.0, "key_frame": 3},
	"sand_burst": {"fps": 14.0, "key_frame": 3},
	"towel": {"fps": 14.0, "key_frame": TowelWhip.UNFOLD_TIME * TowelWhip.GESTURE_FPS},   # the effect starts when the towel is fully open
}
var ability_id := ""
var _ability_time := 0.0
var _ability_applied := false
var _burst_range := -1.0

func _ready():
	Global.is_in_purchase = false
	damage_base = damage
	melee_damage_base = melee_damage
	SignalManager.item_player_purchased.connect(_on_item_purchased)
	_melee_query.shape = _melee_shape
	_melee_query.collision_mask = MELEE_HURTBOX_MASK
	_melee_query.collide_with_bodies = false
	_melee_query.collide_with_areas = true
	animations.play("idle_" + last_animation)

func _physics_process(delta: float):
	# Game over scene: GameOverSequence moves her and picks her animations
	if Global.game_over_sequence:
		return
	if Global.intro_sequence:
		return
	if Global.is_in_purchase:
		_finish_ability()
		if is_attacking or not velocity.is_zero_approx():
			stop_acting()
			update_animation()
		return
	get_input()
	move_and_slide()
	if play_area.has_area():
		global_position = global_position.clamp(play_area.position + Vector2(BODY_HALF_WIDTH, BODY_TOP), play_area.end - Vector2(BODY_HALF_WIDTH, BODY_BOTTOM))
	_advance_gait(delta)
	_tick_attack(delta)
	_tick_ability(delta)
	_tick_continuous_fire(delta, get_global_mouse_position())
	_tick_aim_hold(delta)
	update_animation()

#Shop purchases for the player: damage items add a fraction of the weapon's starting damage, speed items go up one level
func _on_item_purchased(data: Dictionary):
	match data["effect"]:
		"ball_damage":
			damage += roundi(damage_base * data["bonus"])
			ball_damage_level += 1
		"melee_damage":
			melee_damage += roundi(melee_damage_base * data["bonus"])
			melee_damage_level += 1
		"all_damage":
			damage += roundi(damage_base * data["bonus"])
			melee_damage += roundi(melee_damage_base * data["bonus"])
		"throw_speed":
			throw_speed_level = mini(throw_speed_level + 1, ATTACK_FPS_LEVELS.size() - 1)
		"melee_speed":
			melee_speed_level = mini(melee_speed_level + 1, ATTACK_FPS_LEVELS.size() - 1)
		"continuous_fire":
			has_continuous_fire = true
		"melee_unlock":
			has_melee = true
		"continuous_melee":
			has_continuous_melee = true

#Input events (shoot, attack, etc.)
func _input(event):
	if Global.game_over_sequence:
		return
	if Global.intro_sequence:
		return
	if(event.is_action_pressed("shoot_sand")):
		var mouse_position = get_global_mouse_position()
		start_throw(mouse_position)

# The melee click goes through _unhandled_input: a left click on a button (shop, menus) never swings the weapon
func _unhandled_input(event):
	if Global.game_over_sequence:
		return
	if Global.intro_sequence:
		return
	if event.is_action_pressed("melee"):
		_melee_held = true
		start_melee(get_global_mouse_position())

# With the Secchiello Senza Fondo, holding the throw button throws again as soon as the previous throw allows it
func _tick_continuous_fire(delta: float, mouse: Vector2):
	# A melee click kept during a throw goes first
	if _melee_queued > 0.0:
		_melee_queued -= delta
		start_melee(mouse, false)
		if is_attacking and attack_kind == "melee":
			return
	var abilities = get_node_or_null("BeachAbilities")
	_melee_held = _melee_held and Input.is_action_pressed("melee")
	if has_continuous_melee and _melee_held and (abilities == null or abilities.aiming == ""):
		start_melee(mouse, false)
	if has_continuous_fire and Input.is_action_pressed("shoot_sand") and not (abilities != null and abilities.throw_blocked):
		start_throw(mouse)

func _tick_attack(delta: float):
	if not is_attacking:
		return
	_attack_progress += delta * _attack_fps
	if attack_kind == "melee":
		if not _melee_sound_played and _attack_progress >= MELEE_SOUND_AT:
			_melee_sound_played = true
			melee_sound.play()
		# Keep the swing's frame while following a change of the player's movement.
		var heading := _movement_heading()
		if heading != _melee_heading:
			_melee_heading = heading
			if heading != "":
				_aim_at(global_position + velocity)
		_tick_melee()
	elif attack_kind == "throw":
		_release_throw()
	elif not _ability_applied and _attack_progress >= ABILITY_GESTURES[attack_kind]["key_frame"]:
		_ability_applied = true
		abilities.apply_pending()
	if _attack_progress >= _attack_length():
		is_attacking = false
		if ABILITY_GESTURES.has(attack_kind):
			ability_id = ""
		# The swing ends with the racket lowered: back to the walk at once
		elif attack_kind == "throw" and not velocity.is_zero_approx():
			aim_hold = AIM_HOLD_TIME

# Query the projected blade at its current pose. Checking every physics tick also catches enemies moving into a held frame.
func _tick_melee():
	var direction := FACINGS.find(last_animation)
	var frame := mini(int(_attack_progress), ATTACK_FRAMES - 1)
	var gait := _attack_gait_row()
	var stances := 1 + GAIT_FRAMES * 2
	var blade: PackedVector2Array = MELEE_CONTACT.polygons[(direction * stances + gait) * ATTACK_FRAMES + frame]
	var sprite_transform := animations.transform if gait == 0 else moving_throw.transform
	var offset := animations.offset if gait == 0 else moving_throw.offset
	var points := PackedVector2Array()
	for point in blade:
		points.append(sprite_transform * (point + offset))

	_melee_shape.points = points
	# Bridge consecutive frames of the sweep. A mouse turn jumps to the new pose without drawing a hit across skipped sectors.
	if direction == _previous_blade_direction and frame == _previous_blade_frame + 1:
		var swept := Geometry2D.convex_hull(_previous_blade + points)
		swept.remove_at(swept.size() - 1)
		_melee_shape.points = swept
	_previous_blade = points
	_previous_blade_direction = direction
	_previous_blade_frame = frame

	_melee_query.transform = global_transform
	var max_hits := get_tree().get_node_count_in_group("enemy")
	if max_hits == 0:
		return
	for hit in get_world_2d().direct_space_state.intersect_shape(_melee_query, max_hits):
		var enemy = hit["collider"].get_parent()
		if not enemy.is_in_group("enemy") or enemy.hp <= 0 or _melee_hit.has(enemy) or not enemy.is_sprite_on_screen():
			continue
		_melee_hit[enemy] = true
		enemy.take_damage(melee_damage, enemy.global_position - global_position, _push_at(melee_damage_level), "melee")

func _aim_at(mouse: Vector2):
	var aim := mouse - global_position
	if not aim.is_zero_approx():
		_aim_direction = aim.normalized()
		last_animation = Formulas.direction_name(aim)

func _movement_heading() -> String:
	return "" if velocity.is_zero_approx() else Formulas.direction_name(velocity)

func _advance_gait(delta: float):
	if velocity.is_zero_approx():
		return
	var gait_fps := 12.0 if nominal_speed > speed else 8.0
	_gait_phase = fposmod(_gait_phase + delta * gait_fps, GAIT_FRAMES)

# Aim hold over (time up, or she stopped): back to the plain walk or idle
func _tick_aim_hold(delta: float):
	if aim_hold <= 0.0:
		return
	aim_hold -= delta
	if velocity.is_zero_approx():
		aim_hold = 0.0

func update_animation():
	if is_attacking or aim_hold > 0.0:
		_show_attack_frame()
		return
	moving_throw.hide()
	animations.show()
	if velocity.is_zero_approx():
		animations.play("idle_" + last_animation)
		return
	last_animation = Formulas.direction_name(velocity)
	var action := "dash" if nominal_speed > speed else "walk"
	animations.animation = action + "_" + last_animation
	animations.pause()
	animations.set_frame_and_progress(int(_gait_phase), fposmod(_gait_phase, 1.0))

# An ability may start when she is free, or while a throw has already left her hand
func can_start_ability() -> bool:
	return ability_id == "" and not Global.is_in_purchase and not Global.game_over_sequence and not Global.intro_sequence 		and (not is_attacking or (attack_kind == "throw" and _throw_released))

func begin_ability(id: String, aim: Vector2):
	is_attacking = false
	aim_hold = 0.0
	_melee_queued = 0.0
	ability_id = id
	_ability_time = 0.0
	_ability_applied = false
	if not aim.is_zero_approx():
		_aim_direction = aim
		last_animation = Formulas.direction_name(aim)
	if ABILITY_GESTURES.has(id):
		_attack_progress = 0.0
		_attack_fps = ABILITY_GESTURES[id]["fps"]
		attack_kind = id
		is_attacking = true
		_show_attack_frame()

func _tick_ability(delta: float):
	if ability_id == "" or ABILITY_GESTURES.has(ability_id):
		return
	_ability_time += delta
	if not _ability_applied and _ability_time >= ABILITY_KEY_TIME:
		_ability_applied = true
		abilities.apply_pending()
	if _ability_time >= ABILITY_TIME:
		ability_id = ""

# The shop opened during the gesture: the effect is not lost
func _finish_ability():
	if ability_id != "" and not _ability_applied:
		abilities.apply_pending()
	ability_id = ""

func start_throw(mouse_position: Vector2):
	if Global.is_in_purchase or ball == null or ability_id != "":
		return
	# A swing in progress is never interrupted; a throw in progress allows the next one only from the recovery point
	if is_attacking and (attack_kind != "throw" or not _throw_released or _attack_progress < throw_recovery_frame):
		return
	_throw_released = false
	_begin_attack("throw", mouse_position, ATTACK_FPS_LEVELS[throw_speed_level])
	_release_throw()

# A new melee click is ignored until the whole swing (and its wait) is over.
func start_melee(mouse_position: Vector2, queue := true):
	if Global.is_in_purchase or not has_melee or ability_id != "":
		return
	# Not during a swing; during a throw only once the ball has left. A click before that waits for it for a moment (with the
	# Secchiello held down she is always throwing, so the swing must be able to start between two throws)
	if is_attacking and not (attack_kind == "throw" and _throw_released):
		if queue:
			_melee_queued = MELEE_QUEUE_TIME if attack_kind == "throw" else 0.0
		return
	_melee_queued = 0.0
	_melee_hit.clear()
	_melee_sound_played = false
	_previous_blade_direction = -1
	_begin_attack("melee", mouse_position, ATTACK_FPS_LEVELS[melee_speed_level])

# Attack and gait keep their own phase when the mouse selects a different view.
func _begin_attack(kind: String, mouse_position: Vector2, fps: float):
	_aim_at(mouse_position)
	_melee_heading = _movement_heading()
	_attack_target = mouse_position
	aim_hold = 0.0
	_attack_progress = 0.0
	_attack_fps = fps
	is_attacking = true
	attack_kind = kind
	_show_attack_frame()

func _release_throw():
	if _throw_released or _attack_progress < throw_release_frame:
		return
	_throw_released = true
	shoot_sand(global_position + _aim_direction if _attack_target.is_equal_approx(global_position) else _attack_target)
	throw_released.emit()

# Index 0 is the stationary attack, then eight walk and eight run poses.
func _attack_gait_row() -> int:
	if velocity.is_zero_approx():
		return 0
	var action := 1 if nominal_speed > speed else 0
	return 1 + action * GAIT_FRAMES + int(_gait_phase)

# Length of the current attack in frames: the 8 drawn ones, plus the frames repeated while a gesture holds
func _attack_length() -> float:
	var gesture: Dictionary = ABILITY_GESTURES.get(attack_kind, {})
	if not gesture.has("hold_time"):
		return float(ATTACK_FRAMES)
	return ATTACK_FRAMES + gesture["hold_time"] * gesture["fps"] - (gesture["hold_to"] - gesture["hold_from"] + 1)

# Drawn frame for the current progress. A holding gesture bounces between its hold frames, then continues after the last one.
func _attack_frame() -> int:
	var gesture: Dictionary = ABILITY_GESTURES.get(attack_kind, {})
	if gesture.has("hold_time"):
		var from: int = gesture["hold_from"]
		var to: int = gesture["hold_to"]
		var hold_frames: float = gesture["hold_time"] * gesture["fps"]
		if _attack_progress >= from and _attack_progress < from + hold_frames:
			var steps := to - from
			var phase := int(fposmod(_attack_progress - from, 2.0 * steps))
			return from + (phase if phase <= steps else 2 * steps - phase)
		if _attack_progress >= from + hold_frames:
			return mini(to + 1 + int(_attack_progress - from - hold_frames), ATTACK_FRAMES - 1)
	return mini(int(_attack_progress), ATTACK_FRAMES - 1)

# Seconds of the drawn gesture played so far (what an effect that follows the sprite, like the towel, synchronises with)
func gesture_seconds() -> float:
	return _attack_progress / _attack_fps

func _show_attack_frame():
	var frame := _attack_frame()
	animations.animation = attack_kind + "_" + last_animation
	animations.pause()
	animations.set_frame_and_progress(frame, fposmod(_attack_progress, 1.0))
	var gait := _attack_gait_row()
	if gait == 0:
		moving_throw.hide()
		animations.show()
		return
	var direction := FACINGS.find(last_animation)
	var diagonal := direction >= ATLAS_DIRECTIONS
	if GESTURE_ATLASES.has(attack_kind):
		moving_throw.texture = GESTURE_ATLASES[attack_kind][1 if diagonal else 0]
	elif attack_kind == "melee":
		moving_throw.texture = MOVING_MELEE_DIAGONAL if diagonal else MOVING_MELEE_CARDINAL
	else:
		moving_throw.texture = MOVING_THROW_DIAGONAL if diagonal else moving_throw_cardinal
	var action := 1 if gait > GAIT_FRAMES else 0
	var stride_frame := (gait - 1) % GAIT_FRAMES
	var atlas_row := (action * ATLAS_DIRECTIONS + direction % ATLAS_DIRECTIONS) * GAIT_FRAMES + stride_frame
	moving_throw.frame = atlas_row * ATTACK_FRAMES + frame
	moving_throw.show()
	animations.hide()

#Game over scene: a throw in progress ends at once without releasing the ball, then GameOverSequence takes over
func stop_acting():
	ability_id = ""
	is_attacking = false
	aim_hold = 0.0
	_melee_queued = 0.0
	_throw_released = true
	velocity = Vector2.ZERO
	moving_throw.hide()
	animations.show()

#Input movement direction
func get_input():
	# Not Input.get_vector: it reads raw axis values and applies the deadzone only to the whole vector,
	# so a drifting gamepad stick leaks into the other axis while a key is held (the player walks crooked).
	# get_action_strength applies each action's own deadzone.
	var direction = Vector2(
		Input.get_action_strength("ui_right") - Input.get_action_strength("ui_left"),
		Input.get_action_strength("ui_down") - Input.get_action_strength("ui_up")
	).limit_length(1.0)
	nominal_speed = speed * 2 if Input.is_action_pressed("run") else speed
	velocity = direction * nominal_speed

#Shooting sand ball
func shoot_sand(mouse_position):
	var b: Area2D = ball.instantiate()
	b.damage = damage
	b.push_strength = _ball_push_strength()
	ray_cast.look_at(mouse_position)
	_launch_projectile(b, ray_cast.global_transform)
	throw_sound.play()

# `aim` is the unit direction chosen with the burst preview (BeachAbilities); the fan is centred on it.
func launch_sand_burst(damage_percent: int, count: int, aim: Vector2):
	var origin := ray_cast.global_transform
	var center := aim.angle()
	var spread_step := SAND_BURST_ANGLE / maxi(count - 1, 1)
	for index in count:
		var angle := center + (index - (count - 1) * 0.5) * spread_step
		var projectile: Area2D = ball.instantiate()
		projectile.push_strength = _ball_push_strength()
		projectile.configure_burst(damage_percent, SAND_BURST_SPEED_FACTOR, SAND_BURST_RANGE_FACTOR)
		_launch_projectile(projectile, Transform2D(angle, origin.get_scale(), origin.get_skew(), origin.origin))
	throw_sound.play()

func _ball_push_strength() -> float:
	return _push_at(ball_damage_level)

func _push_at(level: int) -> float:
	return PUSH_BY_LEVEL[mini(level, PUSH_BY_LEVEL.size() - 1)]

# Where the burst starts and how far its balls fly: the aim preview of BeachAbilities draws both
func burst_origin() -> Vector2:
	return ray_cast.global_position

func burst_range() -> float:
	if _burst_range < 0.0:
		var probe: Area2D = ball.instantiate()
		_burst_range = probe.speed * probe.get_node("Used").wait_time * SAND_BURST_RANGE_FACTOR
		probe.free()
	return _burst_range

func _launch_projectile(projectile: Area2D, launch_transform: Transform2D):
	# The base Player scene can also be run directly with F6 (no scene owner).
	var projectile_parent = owner if owner != null else get_parent()
	projectile_parent.add_child(projectile)
	projectile.global_transform = launch_transform
