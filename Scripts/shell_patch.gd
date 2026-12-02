extends Node2D
class_name ShellPatch

# The zone left by the Borsa di Conchiglie: a shadow circle (while aiming and waiting for the throw), shells that fly in an arc and
# land at random inside it, the slow while they lie there, then they sink into the sand. Lives in the level, in world coordinates.
const SHADOW_COLOR := Color(0.23, 0.08, 0.09, 0.58)  # same shadow as the Secchiata preview
const SAND_COLOR := Color(0.86, 0.74, 0.52)
const RINGS := 10
const SLICES := 32
# Share of the radius where the shadow starts to blur: only the rim is soft, the whole circle and its edge stay visible
const SOLID := 0.94
# Ground area of each shell: the count follows the area, so the density is the same at every level
const SHELL_AREA := 4000.0
# Smallest distance between two landing points, so the shells do not look like a carpet
const MIN_GAP := 38.0
# Landing points stay this far from the rim, so the whole shell (up to about 13 px from its centre) is inside the circle
const SHELL_MARGIN := 16.0
const FLIGHT_TIME := 0.55
const MAX_LAUNCH_DELAY := 0.25
const ARC_HEIGHT := 140.0
const RETRACT_TIME := 0.45
const SINK_TIME := 0.9
# Atlas Assets/Effects/Shells/shells.png (Tools/pixelorama/shell_gen.py): a row per variant, column 0 = shell at rest, 1..4 = sinking
# under the sand. Art pixels are drawn at SPRITE_SCALE, like the rest of the game.
const SHELLS_TEXTURE := preload("res://Assets/Effects/Shells/shells.png")
const SPRITE_SCALE := 4.0
const CELL := Vector2(14, 12)
const FEET := Vector2(7, 10)
const VARIANTS := 6
const SINK_COLUMNS := 4
const GROUND_SHADOW := Color(0.227, 0.078, 0.094, 0.38)

enum Phase { WAIT, FLIGHT, ACTIVE }

var center := Vector2.ZERO
var radius := 0.0
var duration := 0.0
var speed_multiplier := 1.0
var _shells: Array = []
var _phase := Phase.WAIT
var _clock := 0.0
var _landed_at := 0.0
var _since_landed := 0.0
var _active_left := 0.0

static func shell_count(radius: float) -> int:
	return maxi(roundi(PI * radius * radius / SHELL_AREA), 1)

# Soft shadow disc, solid in the middle and fading towards the rim. `retract` 0..1 shrinks it towards its centre while it
# dissolves into the colour of the sand.
static func draw_shadow(item: CanvasItem, middle: Vector2, disc_radius: float, retract := 0.0):
	var scale_now := 1.0 - retract
	var color := SHADOW_COLOR.lerp(SAND_COLOR, retract * 0.6)
	color.a = SHADOW_COLOR.a * (1.0 - retract)
	if scale_now <= 0.0 or color.a <= 0.0:
		return
	for ring in RINGS:
		var r0 := float(ring) / RINGS
		var r1 := float(ring + 1) / RINGS
		for slice in SLICES:
			var a0 := TAU * slice / SLICES
			var a1 := TAU * (slice + 1) / SLICES
			var corners := [Vector2(0.0, 0.0), Vector2(r1, a0), Vector2(r1, a1)] if ring == 0 else [Vector2(r0, a0), Vector2(r1, a0), Vector2(r1, a1), Vector2(r0, a1)]
			var points := PackedVector2Array()
			var colors := PackedColorArray()
			for corner in corners:
				points.append(middle + Vector2.from_angle(corner.y) * disc_radius * scale_now * corner.x)
				colors.append(Color(color, color.a * (1.0 - smoothstep(SOLID, 1.0, corner.x))))
			item.draw_polygon(points, colors)

func _init():
	z_index = -1
	z_as_relative = false
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST

func setup(new_center: Vector2, new_radius: float, new_duration: float, new_speed_multiplier: float):
	center = new_center
	radius = new_radius
	duration = new_duration
	speed_multiplier = new_speed_multiplier
	_shells.clear()
	var targets: Array[Vector2] = []
	for index in shell_count(radius):
		var target := center
		# A few attempts to keep the gap; if the circle is crowded the last random point is accepted
		for attempt in 30:
			target = center + Vector2.from_angle(randf() * TAU) * (radius - SHELL_MARGIN) * sqrt(randf())
			if targets.all(func(other): return other.distance_to(target) >= MIN_GAP):
				break
		targets.append(target)
		_shells.append({"target": target, "start": center, "delay": randf() * MAX_LAUNCH_DELAY, "variant": randi() % VARIANTS, "flip": randf() < 0.5})
	queue_redraw()

# The throw: every shell leaves the hand almost together, each with its own small delay
func launch(from: Vector2):
	_phase = Phase.FLIGHT
	_clock = 0.0
	for shell in _shells:
		shell["start"] = from + Vector2(randf_range(-10.0, 10.0), randf_range(-10.0, 10.0))
		_landed_at = maxf(_landed_at, shell["delay"] + FLIGHT_TIME)

func active_left() -> float:
	return _active_left

func _physics_process(delta: float):
	match _phase:
		Phase.FLIGHT:
			_clock += delta
			# Each shell clicks on the sand when it lands (Sfx.play drops repeats within 60 ms, so a crowd does not pile up)
			for shell in _shells:
				if not shell.get("landed", false) and _clock >= shell["delay"] + FLIGHT_TIME:
					shell["landed"] = true
					Sfx.play(Sfx.SHELL_LAND)
			if _clock >= _landed_at:
				_phase = Phase.ACTIVE
				_active_left = duration
		Phase.ACTIVE:
			_since_landed += delta
			_active_left -= delta
			if _active_left <= 0.0:
				queue_free()
				return
	_update_slow()
	queue_redraw()

func _update_slow():
	for enemy in get_tree().get_nodes_in_group("enemy"):
		var inside: bool = _phase == Phase.ACTIVE and enemy.hp > 0 and not enemy.is_boss() \
			and center.distance_squared_to(enemy.global_position) <= radius * radius
		enemy.shells_slow_multiplier = speed_multiplier if inside else 1.0

func _exit_tree():
	for enemy in get_tree().get_nodes_in_group("enemy"):
		enemy.shells_slow_multiplier = 1.0

func _draw():
	# The shadow stays until every shell has landed, then retracts towards its centre
	var retract := 0.0
	if _phase == Phase.ACTIVE:
		retract = ease(clampf(_since_landed / RETRACT_TIME, 0.0, 1.0), 2.0)
	draw_shadow(self, center - global_position, radius, retract)
	if _phase == Phase.WAIT:
		return
	# Sinking: column 1..4 of the atlas, the last mound dissolves
	var sink := clampf(1.0 - _active_left / SINK_TIME, 0.0, 1.0) if _phase == Phase.ACTIVE else 0.0
	var sink_steps := sink * SINK_COLUMNS
	var column := 0 if sink <= 0.0 else mini(1 + int(sink_steps), SINK_COLUMNS)
	var alpha := 1.0 if sink_steps < SINK_COLUMNS - 1 else clampf(SINK_COLUMNS - sink_steps, 0.0, 1.0)
	for shell in _shells:
		if _phase == Phase.FLIGHT and _clock < shell["delay"]:
			continue
		var t := clampf((_clock - shell["delay"]) / FLIGHT_TIME, 0.0, 1.0) if _phase == Phase.FLIGHT else 1.0
		var ground: Vector2 = (shell["start"] as Vector2).lerp(shell["target"], t) - global_position
		# Shadow on the sand, smaller while the shell is high
		var shadow_scale := 1.0 - 0.5 * sin(PI * t)
		draw_set_transform(ground + Vector2(0.0, 2.0), 0.0, Vector2(14.0 * shadow_scale, 6.0 * shadow_scale))
		draw_circle(Vector2.ZERO, 1.0, Color(GROUND_SHADOW, GROUND_SHADOW.a * (alpha if t >= 1.0 else 1.0)))
		var height := sin(PI * t) * ARC_HEIGHT
		_draw_shell(ground - Vector2(0.0, height), shell["variant"], shell["flip"], column if t >= 1.0 else 0, alpha if t >= 1.0 else 1.0)
	draw_set_transform(Vector2.ZERO)

func _draw_shell(position_now: Vector2, variant: int, flip: bool, column: int, alpha: float):
	draw_set_transform(position_now, 0.0, Vector2(-SPRITE_SCALE if flip else SPRITE_SCALE, SPRITE_SCALE))
	draw_texture_rect_region(SHELLS_TEXTURE, Rect2(-FEET, CELL), Rect2(Vector2(column, variant) * CELL, CELL), Color(1.0, 1.0, 1.0, alpha))
