extends CharacterBody2D

@onready var dead_timer: Timer =$Timer/DeadTimer
@onready var attack_cooldown: Timer =$Timer/AttackCooldown
@onready var health: Label = $HP
@onready var progress_bar: LiquidBar = $ProgressBar
@onready var animations: AnimatedSprite2D = $AnimatedSprite2D

@export var speed = 100
@export var target: CharacterBody2D
@export var hp = 100
# Shield over the health (bosses only): damage takes it first; it does not regenerate
var shield := 0
var shield_bar: LiquidBar
@export var damage = 10

const REPATH_INTERVAL = 0.5
const WAYPOINT_RADIUS = 30.0
const SEPARATION_RADIUS = 110.0
const SEPARATION_WEIGHT = 1.5
#Each enemy walks to its own "slot" on the edge of the target's hit zone (radius 185 in boyfriend.tscn), not to the target's centre
const SLOT_RADIUS = 185.0
const SLOT_STEP = PI / 6.0
#Attackers stand at about 230 px from the target, so a slot is taken by whoever is within this arc of it and this distance
const SLOT_ARC = SLOT_STEP * 0.8
const SLOT_RING_MAX = 320.0
#Same margin beyond the ring for classes with a wider ring (EnemyClasses `ring_radius`)
const SLOT_RING_MARGIN = SLOT_RING_MAX - SLOT_RADIUS
#An enemy attacking from her ring (attack "kiss") stops and walks back to her slot when pushed this far from it
const RING_LEAVE_DISTANCE = 60.0
#With no free slot the enemy keeps walking until it is this close to an attacker or to an enemy already waiting, then stands still
const WAIT_GAP = 80.0
#Walking for STUCK_TIME seconds while shortening the path to its slot by less than this fraction of what it should: move to another slot
const STUCK_TIME = 0.6
const STUCK_PROGRESS_RATIO = 0.3
const MOTION_SMOOTHING = 6.0
const HIT_FLASH_TIME = 0.1
const HIT_STUN_TIME = 0.15
const HIT_KNOCKBACK = 220.0
const KNOCKBACK_DECAY = 1400.0
#Time from death to the puff: fall animation (8 frames at 12 FPS) plus about 1 s lying on the sand
const DEAD_LINGER_TIME = 1.7
#The puff hides the body, then the enemy is removed
const PUFF_COVER_TIME = 0.2
const PUFF_OFFSET = Vector2(0, 8)
const PUFF = preload("res://Objects/puff.tscn")
const DAMAGE_TEXT_COLOR = Color(1.0, 0.92, 0.35)
const SHIELD_TEXT_COLOR = Color(0.55, 0.8, 1.0)
const BODY_SHADER = preload("res://Assets/Characters/Enemy/enemy_body.gdshader")
#Look of the classes without their own sprites yet (EnemyClasses `placeholder_scale` set)
const PLACEHOLDER_TEXTURE = preload("res://Assets/icon.svg")

#Placeholder SpriteFrames, built once from the real ones and shared by every placeholder enemy
static var _placeholder_frames: SpriteFrames
# Alpha samples are shared between instances and loaded only for frames that approach the screen.
static var _screen_frame_pixels := {}
static var _screen_frame_has_body := {}
static var _screen_atlas_images := {}

#Set by level.gd at spawn; without it the enemy walks straight to the target
var pathfinder: Pathfinder
var path = PackedVector2Array()
var path_index = 0
var repath_timer = 0.0
var slot_angle = NAN
#No free slot: walks towards the ring on its own side (`slot_angle`) and, once `parked`, waits there until a slot frees up
var waiting = false
var parked = false
var stuck_time = 0.0
var stuck_remaining = 0.0
var blocked_normal = Vector2.ZERO
#Same side for the whole life, so every blocked enemy goes around obstacles the same way
var slide_side = 1.0 if randf() < 0.5 else -1.0
var move_speed = 0.0
#Seconds of the game-over losing animation played so far (when it ends, enemy_class.lose_hold_anim takes over)
var _lose_time := 0.0
var flash_left = 0.0
var stun_left = 0.0
var knockback = Vector2.ZERO
var hit_material: ShaderMaterial
#Hair and costume colours: set by level.gd before the enemy enters the tree, otherwise picked in _ready (EnemyPalette.pick())
var look: Dictionary
var facing = Vector2.ZERO
var is_attacking = false
#Game over scene: everyone stands still looking at the target, then takes this pose, still turned to him (empty = idle);
#the girl who leaves with him is `scripted`: GameOverSequence moves her and picks her animations
var game_over_pose = ""
var scripted = false
#Row of Files/enemy_classes.csv (EnemyClasses): set by set_spawn_values, the base class otherwise
var enemy_class: Dictionary
#A boss is alive: this enemy gets the aura bonuses of her class (EnemyClasses aura_*); a ring on the sand shows it
var aura_on := false
#Seconds left of the Sabbia Appiccicosa slow-down
var slow_left := 0.0
#Hearts of the current burst not thrown yet: indexes into enemy_class.attack_frames
var burst_pending: Array = []
#Her fall still has to throw the last kiss (EnemyClasses dead_kiss_frame)
var dead_kiss_pending := false
#Intro of her attack (EnemyClasses attack_intro_anim, played once when she starts attacking, e.g. the surfer planting her board):
#seconds left, -1 = not started, and whether it is over (the attacks wait for it)
var intro_left := -1.0
var intro_done := false

#Set target and initial hp bar value
func _ready():
	if enemy_class.is_empty():
		enemy_class = EnemyClasses.base()
	target = get_node("../Boyfriend")
	progress_bar.max_value = hp;
	# One material per enemy: the flash and the hair and costume colours are its own
	hit_material = ShaderMaterial.new()
	hit_material.shader = BODY_SHADER
	if look.is_empty():
		look = EnemyPalette.pick()
	EnemyPalette.apply(hit_material, look)
	animations.material = hit_material
	animations.frame_changed.connect(_on_frame_changed)
	SignalManager.enemy_attacking.connect(_on_enemy_attacking)
	SignalManager.enemy_left_target.connect(_on_enemy_left_target)

func _process(delta):
	flash_left = maxf(flash_left - delta, 0.0)
	var aura = _boss_aura()
	if aura != aura_on:
		aura_on = aura
		queue_redraw()
	hit_material.set_shader_parameter("flash", 1.0 if flash_left > 0.0 else 0.0)
	health.text = tr("hud_health") + str(maxi(hp, 0))
	progress_bar.value = hp
	if shield_bar:
		shield_bar.value = shield
		shield_bar.visible = shield > 0 and hp > 0 and progress_bar.visible
	set_healthbar_color()
	if is_attacking and attack_cooldown.is_stopped() and not _in_intro():
		attack()

func get_max_health() -> float:
	return progress_bar.max_value

# Only the body pixels drawn by enemy_body.gdshader count: the health bar and the translucent ground shadow do not.
func is_sprite_on_screen() -> bool:
	if not is_inside_tree() or not animations.is_visible_in_tree() or animations.modulate.a <= 0.0:
		return false
	var frames := animations.sprite_frames
	if frames == null or not frames.has_animation(animations.animation) or frames.get_frame_count(animations.animation) == 0:
		return false
	var texture := frames.get_frame_texture(animations.animation, animations.frame)
	if texture == null:
		return false
	var view := _uncovered_screen()
	var transform := animations.get_global_transform_with_canvas()
	var local_rect := Rect2(animations.offset - texture.get_size() / 2.0 if animations.centered else animations.offset, texture.get_size())
	var outer := _screen_rect(transform, local_rect)
	if not outer.intersects(view):
		return false
	if view.encloses(outer):
		return _texture_has_body(texture)
	var pixels: PackedVector2Array = _visible_body_pixels(texture)
	var size := texture.get_size()
	for pixel in pixels:
		var x := size.x - pixel.x - 1.0 if animations.flip_h else pixel.x
		var y := size.y - pixel.y - 1.0 if animations.flip_v else pixel.y
		var pos := local_rect.position + Vector2(x, y)
		if _pixel_intersects_screen(transform, pos, view):
			return true
	return false

func _uncovered_screen() -> Rect2:
	var screen := get_viewport().get_visible_rect()
	var scene := get_tree().current_scene
	if scene == null:
		return screen
	var hud := scene.get_node_or_null("UI/HUD")
	if hud == null or not hud.visible:
		return screen
	var top := hud.get_node_or_null("TopBand") as Control
	var bottom := hud.get_node_or_null("BottomBand") as Control
	var top_edge := screen.position.y
	var bottom_edge := screen.end.y
	if top != null and top.is_visible_in_tree():
		top_edge = maxf(top_edge, _screen_rect(top.get_global_transform_with_canvas(), Rect2(Vector2.ZERO, top.size)).end.y)
	if bottom != null and bottom.is_visible_in_tree():
		bottom_edge = minf(bottom_edge, _screen_rect(bottom.get_global_transform_with_canvas(), Rect2(Vector2.ZERO, bottom.size)).position.y)
	return _screen_between_bands(screen, top_edge, bottom_edge)

static func _screen_between_bands(screen: Rect2, top: float, bottom: float) -> Rect2:
	var first := maxf(screen.position.y, top)
	var last := minf(screen.end.y, bottom)
	return Rect2(screen.position.x, first, screen.size.x, maxf(0.0, last - first))

static func _texture_image(texture: Texture2D) -> Dictionary:
	var source: Texture2D = texture
	var region := Rect2i(Vector2i.ZERO, Vector2i(texture.get_size()))
	var margin := Vector2i.ZERO
	if texture is AtlasTexture:
		var atlas := texture as AtlasTexture
		source = atlas.atlas
		region = Rect2i(atlas.region)
		margin = Vector2i(atlas.margin.position)
	if source == null:
		return {}
	if not _screen_atlas_images.has(source):
		var loaded := source.get_image()
		if loaded == null or loaded.is_empty():
			return {}
		if loaded.is_compressed():
			loaded.decompress()
		_screen_atlas_images[source] = loaded
	var image: Image = _screen_atlas_images[source]
	return {"image": image, "region": region, "clipped": region.intersection(Rect2i(Vector2i.ZERO, image.get_size())), "margin": margin}

static func _texture_has_body(texture: Texture2D) -> bool:
	if _screen_frame_has_body.has(texture):
		return _screen_frame_has_body[texture]
	var data := _texture_image(texture)
	if data.is_empty():
		return false
	var image: Image = data.image
	var clipped: Rect2i = data.clipped
	for y in range(clipped.position.y, clipped.end.y):
		for x in range(clipped.position.x, clipped.end.x):
			if image.get_pixel(x, y).a >= 0.5:
				_screen_frame_has_body[texture] = true
				return true
	_screen_frame_has_body[texture] = false
	return false

static func _visible_body_pixels(texture: Texture2D) -> PackedVector2Array:
	if _screen_frame_pixels.has(texture):
		return _screen_frame_pixels[texture]
	var pixels := PackedVector2Array()
	var data := _texture_image(texture)
	if data.is_empty():
		return pixels
	var image: Image = data.image
	var region: Rect2i = data.region
	var clipped: Rect2i = data.clipped
	var margin: Vector2i = data.margin
	for y in range(clipped.position.y, clipped.end.y):
		for x in range(clipped.position.x, clipped.end.x):
			if image.get_pixel(x, y).a >= 0.5:
				pixels.append(Vector2(x - region.position.x + margin.x, y - region.position.y + margin.y))
	_screen_frame_pixels[texture] = pixels
	_screen_frame_has_body[texture] = not pixels.is_empty()
	return pixels

static func _screen_rect(transform: Transform2D, rect: Rect2) -> Rect2:
	var result := Rect2(transform * rect.position, Vector2.ZERO)
	for p in [rect.position + Vector2(rect.size.x, 0), rect.end, rect.position + Vector2(0, rect.size.y)]:
		result = result.expand(transform * p)
	return result

static func _pixel_intersects_screen(transform: Transform2D, position: Vector2, screen: Rect2) -> bool:
	var p := transform * position
	var quad := [p, p + transform.x, p + transform.x + transform.y, p + transform.y]
	var corners := [screen.position, screen.position + Vector2(screen.size.x, 0), screen.end, screen.position + Vector2(0, screen.size.y)]
	for axis in [Vector2.RIGHT, Vector2.DOWN, transform.x.orthogonal(), transform.y.orthogonal()]:
		if axis.is_zero_approx():
			continue
		var a_min: float = INF
		var a_max: float = -INF
		var b_min: float = INF
		var b_max: float = -INF
		for v in quad:
			var n: float = v.dot(axis)
			a_min = minf(a_min, n)
			a_max = maxf(a_max, n)
		for v in corners:
			var n: float = v.dot(axis)
			b_min = minf(b_min, n)
			b_max = maxf(b_max, n)
		if a_max <= b_min or b_max <= a_min:
			return false
	return true

func set_healthbar_color():
	var rateo = hp/progress_bar.max_value
	if rateo >= 0.5:
		progress_bar.liquid_color = Color(0.2, 0.8, 0.2)
	elif rateo >= 0.25:
		progress_bar.liquid_color = Color(0.95, 0.62, 0.1)
	else:
		progress_bar.liquid_color = Color(0.88, 0.12, 0.18)

#Melee: the damage lands at once; from the ring: a flying kiss carries it to the target.
#With `attack_frame` the attack animation jumps to its key gesture (blown kiss...) at every attack: one cycle lasts attack_time.
#A burst class (`attack_frames`) plays its group from frame 0 and throws one heart at each of those frames (see _on_frame_changed)
func attack():
	if (Global.whistle_left > 0.0 and not is_boss()) or Global.game_over_sequence or Global.intro_sequence:
		return
	if is_burst():
		burst_pending = range(enemy_class.attack_frames.size())
		animations.play(_attack_anim_name())
		animations.set_frame_and_progress(0, 0.0)
		attack_cooldown.start(enemy_class.attack_time / (enemy_class.aura_rate if aura_on else 1.0))
		return
	if enemy_class.attack_frame >= 0:
		animations.play(_attack_anim_name())
		animations.frame = enemy_class.attack_frame
	var dealt = _attack_damage()
	if attacks_from_ring():
		KissProjectile.launch(self, target, dealt)
	else:
		SignalManager.attack_target.emit(dealt, self)
	attack_cooldown.start(enemy_class.attack_time / (enemy_class.aura_rate if aura_on else 1.0))

func _attack_damage() -> int:
	return ceili(snappedf(damage * enemy_class.aura_damage, 0.001)) if aura_on else damage

func is_burst() -> bool:
	return not enemy_class.attack_frames.is_empty()

func _in_intro() -> bool:
	return enemy_class.attack_intro_anim != "" and not intro_done

#Plays the attack intro once (turning with her direction); true while it lasts
func _play_attack_intro(delta) -> bool:
	if not _in_intro():
		return false
	var direction = Formulas.direction_name(target.position - position)
	var frames = animations.sprite_frames
	var group: String = enemy_class.attack_intro_anim
	if not frames.has_animation(group + "_" + direction):
		intro_done = true
		return false
	if intro_left < 0.0:
		intro_left = frames.get_frame_count(group + "_" + direction) / frames.get_animation_speed(group + "_" + direction)
	intro_left -= delta
	if intro_left <= 0.0:
		intro_done = true
		return false
	Formulas.play_turning(animations, group, direction)
	return true

#Attack animation of this direction: the class group, or "flirt" when its sprites do not have that group
func _attack_anim_name() -> String:
	var group: String = enemy_class.attack_anim
	var dir = Formulas.direction_name(target.position - position)
	if group != "flirt" and not animations.sprite_frames.has_animation(group + "_" + dir):
		group = "flirt"
	return group + "_" + dir

#Each frame of the attack group listed in `attack_frames` throws its heart once; a skipped frame throws it at the next one.
#Nothing flies once she is dead, the game over scene runs or she stopped attacking
func _on_frame_changed():
	if dead_kiss_pending:
		_dead_kiss_check()
	if burst_pending.is_empty():
		return
	if hp <= 0 or Global.game_over_sequence or not is_attacking or not _in_attack_anim():
		burst_pending.clear()
		return
	for index in burst_pending.duplicate():
		if enemy_class.attack_frames[index] <= animations.frame:
			burst_pending.erase(index)
			KissProjectile.launch(self, target, _attack_damage(), index)

#Her last kiss: from the frame `dead_kiss_frame` of the fall (or the first one after it) a harmless heart flies to the target
func _dead_kiss_check():
	var anim = String(animations.animation)
	if hp > 0 or not anim.begins_with("dead_"):
		return
	if animations.frame < enemy_class.dead_kiss_frame:
		return
	dead_kiss_pending = false
	if Global.game_over_sequence:
		return
	var offsets: Array = enemy_class.dead_kiss_from
	var count = EnemyClasses.DIRECTIONS.size()
	var offset = KissProjectile.FROM_OFFSET
	var dir = EnemyClasses.DIRECTIONS.find(anim.trim_prefix("dead_"))
	if offsets.size() >= count and dir >= 0:
		offset = offsets[dir]
	KissProjectile.launch_harmless(self, target, offset)

func _in_attack_anim() -> bool:
	var name = String(animations.animation)
	return name.begins_with(enemy_class.attack_anim + "_") or name.begins_with("flirt_")

#Where her flying kiss starts: the hand stretched out in the attack frame for the direction she faces (EnemyClasses kiss_from).
#A burst class can have one block of 8 offsets per heart: heart `index` uses block `index` (the last one when there are fewer)
func kiss_offset(index := 0) -> Vector2:
	var offsets: Array = enemy_class.get("kiss_from", [])
	var count = EnemyClasses.DIRECTIONS.size()
	if offsets.size() < count:
		return KissProjectile.FROM_OFFSET
	var block = mini(index, offsets.size() / count - 1)
	return offsets[block * count + EnemyClasses.DIRECTIONS.find(Formulas.direction_name(target.position - position))]

#Classes that attack from their own wider ring and never through the target's hit zone
func attacks_from_ring() -> bool:
	return enemy_class.attack == "kiss"

#Follow the path to the target, going around obstacles and other enemies
func _physics_process(delta):
	if Global.intro_sequence:
		velocity = Vector2.ZERO
		return
	var frozen := hp > 0 and Global.whistle_left > 0.0 and not Global.game_over_sequence and not is_boss()
	attack_cooldown.paused = frozen
	if Global.game_over_sequence:
		velocity = Vector2.ZERO
		knockback = Vector2.ZERO
		if not scripted:
			update_animation(delta)
		return
	stun_left = maxf(stun_left - delta, 0.0)
	slow_left = maxf(slow_left - delta, 0.0)
	if frozen:
		velocity = Vector2.ZERO
		knockback = knockback.move_toward(Vector2.ZERO, KNOCKBACK_DECAY * delta)
		_play_frozen_pose()
		return
	if attacks_from_ring() and hp > 0 and not is_nan(slot_angle):
		# Attacks once on her slot, keeps attacking unless pushed RING_LEAVE_DISTANCE away from it
		var from_slot = global_position.distance_to(_slot_point(slot_angle))
		is_attacking = from_slot <= RING_LEAVE_DISTANCE if is_attacking else (not waiting and from_slot < WAYPOINT_RADIUS)
	if hp <= 0 or is_attacking or stun_left > 0.0:
		velocity = Vector2.ZERO
		stuck_time = 0.0
	else:
		velocity = _steer(delta) * _walk_speed()
	knockback = knockback.move_toward(Vector2.ZERO, KNOCKBACK_DECAY * delta)
	velocity += knockback
	move_and_slide()
	blocked_normal = get_slide_collision(0).get_normal() if get_slide_collision_count() > 0 else Vector2.ZERO
	update_animation(delta)

#Walking speed with the boss aura, the pacts (Lingotto d'Oro) and the Sabbia Appiccicosa slow-down
func _walk_speed() -> float:
	var sticky := 1.0 - Perks.STICKY_SLOW if slow_left > 0.0 else 1.0
	return speed * (enemy_class.aura_speed if aura_on else 1.0) * Perks.enemy_speed_mult() * sticky

#Sabbia Appiccicosa: a ball that hits slows her for a few seconds (never a boss)
func apply_sticky_slow():
	if not is_boss():
		slow_left = Perks.STICKY_TIME

func is_boss() -> bool:
	return enemy_class.boss > 0

#True while another enemy of a boss class is alive
func _boss_aura() -> bool:
	if is_boss() or hp <= 0:
		return false
	for boss in get_tree().get_nodes_in_group("boss"):
		if boss.hp > 0:
			return true
	return false

#Damage of an ability that works on a share of the maximum health; a boss takes only a part of it (EnemyClasses ability_percent_mult)
func percent_damage(percent: int) -> int:
	return floori(get_max_health() * percent * enemy_class.ability_percent_mult / 100.0)

#Ring on the sand under an enemy that has the boss aura
func _draw():
	if aura_on:
		var feet: Vector2 = $CollisionShape2D.position
		draw_set_transform(feet, 0.0, Vector2(1.0, 0.42))
		draw_circle(Vector2.ZERO, 62.0, Color(1.0, 0.31, 0.66, 0.22))
		draw_arc(Vector2.ZERO, 62.0, 0.0, TAU, 40, Color(1.0, 0.31, 0.66, 0.85), 5.0, true)

#Whistle: every living enemy stands in her blush pose (the one of the game over scene) looking at the player, wherever the player walks.
#Only a new direction starts the animation again, so it keeps its own pace
func _play_frozen_pose():
	var player = get_tree().get_first_node_in_group("player")
	var look = (player.global_position if player else target.global_position) - global_position
	animations.speed_scale = 1.0
	var pose := "blush_" + Formulas.direction_name(look)
	if animations.animation != pose:
		animations.play(pose)

#Direction to the next waypoint of the path to the slot (straight to the slot while the path is unavailable), pushed away from nearby enemies
func _steer(delta) -> Vector2:
	if parked:
		stuck_time = 0.0
	else:
		if stuck_time == 0.0:
			stuck_remaining = _path_remaining()
		stuck_time += delta
		if stuck_time > STUCK_TIME:
			if stuck_remaining - _path_remaining() < _walk_speed() * stuck_time * STUCK_PROGRESS_RATIO:
				_choose_slot(slot_angle)
				repath_timer = 0.0
				# Waiting and not getting anywhere (jammed in the crowd): stop instead of shuffling
				parked = waiting
			stuck_time = 0.0
	repath_timer -= delta
	if repath_timer <= 0.0:
		repath_timer = REPATH_INTERVAL + randf() * 0.2
		if waiting or is_nan(slot_angle) or _slot_taken(slot_angle):
			_choose_slot()
		path = pathfinder.find_path(global_position, _slot_point(slot_angle), _blockers()) if pathfinder else PackedVector2Array()
		path_index = 0
	parked = waiting and (parked or _near_waiting_group() or global_position.distance_to(_slot_point(slot_angle)) < WAYPOINT_RADIUS)
	if parked:
		return Vector2.ZERO
	while path_index < path.size() - 1 and global_position.distance_to(path[path_index]) < WAYPOINT_RADIUS:
		path_index += 1
	var goal = path[path_index] if path_index < path.size() else _slot_point(slot_angle)
	var direction = (global_position.direction_to(goal) + _separation() * SEPARATION_WEIGHT).limit_length(1.0)
	# Pushing into something (player, enemy): move along its surface at full speed instead of crawling
	if blocked_normal != Vector2.ZERO and direction.dot(blocked_normal) < 0.0:
		# Side of the surface the goal lies on, however small the offset; only an exactly head-on push uses the enemy's own side
		var tangent = blocked_normal.orthogonal()
		var side = signf(direction.dot(tangent))
		direction = tangent * (side if side != 0.0 else slide_side)
	return direction

#Standing bodies the path must go around: attacking enemies and the player
func _blockers() -> PackedVector2Array:
	var blockers = PackedVector2Array()
	for other in get_tree().get_nodes_in_group("enemy"):
		if other != self and other.is_attacking and other.hp > 0:
			blockers.append(other.global_position)
	for other in get_tree().get_nodes_in_group("player"):
		blockers.append(other.global_position)
	return blockers

#Length of the path still to walk to the slot (straight line while there is no path)
func _path_remaining() -> float:
	if path_index >= path.size():
		return global_position.distance_to(_slot_point(slot_angle))
	var remaining = global_position.distance_to(path[path_index])
	for i in range(path_index, path.size() - 1):
		remaining += path[i].distance_to(path[i + 1])
	return remaining

func _slot_point(angle) -> Vector2:
	return target.global_position + Vector2.from_angle(angle) * enemy_class.ring_radius

#Enemies on another ring (EnemyClasses `ring_radius`) neither take this enemy's slots nor make her wait
func _same_ring(other) -> bool:
	return other.enemy_class.ring_radius == enemy_class.ring_radius

#A slot is taken by the player, by any enemy of the same ring already attacking, or by a living enemy of the same ring near it that is closer to the target than this one
func _slot_taken(angle) -> bool:
	var center = target.global_position
	for other in get_tree().get_nodes_in_group("player"):
		if _blocks_slot(other, center, angle):
			return true
	for other in get_tree().get_nodes_in_group("enemy"):
		if other == self or other.hp <= 0 or not _same_ring(other):
			continue
		var closer = other.global_position.distance_to(center) < global_position.distance_to(center)
		if (other.is_attacking or closer) and _blocks_slot(other, center, angle):
			return true
	return false

func _blocks_slot(body, center, angle) -> bool:
	var offset = body.global_position - center
	return offset.length() < enemy_class.ring_radius + SLOT_RING_MARGIN and absf(angle_difference(offset.angle(), angle)) < SLOT_ARC

#Take the first free slot; with none free, wait on the ring on the side the enemy comes from
func _choose_slot(excluded = NAN):
	var angle = _pick_slot(excluded)
	waiting = is_nan(angle)
	slot_angle = target.global_position.angle_to_point(global_position) if waiting else angle

#True when an attacker or an enemy already parked, of the same ring, is within WAIT_GAP
func _near_waiting_group() -> bool:
	for other in get_tree().get_nodes_in_group("enemy"):
		if other != self and other.hp > 0 and _same_ring(other) and (other.is_attacking or other.parked) and global_position.distance_to(other.global_position) < WAIT_GAP:
			return true
	return false

#First free slot starting from the side the enemy comes from, then alternating around the ring; skips `excluded` (a slot that did not work); NAN when every slot is taken
func _pick_slot(excluded = NAN) -> float:
	var base = target.global_position.angle_to_point(global_position)
	for i in range(13):
		var angle = base + ((i + 1) >> 1) * SLOT_STEP * (slide_side if i % 2 == 1 else -slide_side)
		if not _slot_taken(angle) and (is_nan(excluded) or absf(angle_difference(angle, excluded)) >= SLOT_ARC):
			return angle
	return NAN

#Push away from nearby living enemies and from the player, with a sideways component so two bodies facing each other slide past
func _separation() -> Vector2:
	var push = Vector2.ZERO
	for other in get_tree().get_nodes_in_group("enemy") + get_tree().get_nodes_in_group("player"):
		if other == self or (other.is_in_group("enemy") and other.hp <= 0):
			continue
		var offset = global_position - other.global_position
		var distance = offset.length()
		if distance > 0.0 and distance < SEPARATION_RADIUS:
			push += (offset + offset.orthogonal() * 0.5) / distance * (1.0 - distance / SEPARATION_RADIUS)
	return push

#Walk while moving, flirt when attacking, idle when stopped (target reached or blocked by another enemy)
func update_animation(delta):
	if hp <= 0:
		return
	var to_target = target.position - position
	if Global.game_over_sequence:
		animations.speed_scale = 1.0
		var direction = Formulas.direction_name(to_target)
		var pose = game_over_pose if game_over_pose != "" else "idle"
		# A class with a fixed losing direction (lose_dir) does not follow the boyfriend while it plays its losing groups
		if enemy_class.get("lose_dir", "") != "" and pose in [enemy_class.lose_anim, enemy_class.lose_hold_anim]:
			direction = enemy_class.lose_dir
		if pose == enemy_class.lose_anim and enemy_class.lose_hold_anim != "":
			_lose_time += delta
			var frames = animations.sprite_frames
			var lose_name = pose + "_" + direction
			if _lose_time >= frames.get_frame_count(lose_name) / frames.get_animation_speed(lose_name):
				pose = enemy_class.lose_hold_anim
		# The boyfriend walks away, so her direction changes: turning must not restart the one-shot losing animation
		Formulas.play_turning(animations, pose, direction)
		return
	if not is_attacking:
		intro_left = -1.0
		intro_done = false
	var moved = get_real_velocity() - knockback
	var walking_speed = _walk_speed()
	# Smoothed so sliding jitter does not flip walk/idle or the facing direction every frame
	move_speed = lerpf(move_speed, moved.length(), 1.0 - exp(-MOTION_SMOOTHING * delta))
	if moved.length() > walking_speed * 0.1:
		facing = moved.normalized() if facing == Vector2.ZERO else facing.lerp(moved.normalized(), 1.0 - exp(-MOTION_SMOOTHING * delta))
	if is_attacking:
		animations.speed_scale = 1.0
		if _play_attack_intro(delta):
			return
		var attack_anim = _attack_anim_name()
		if is_burst() and animations.animation != attack_anim and _in_attack_anim():
			# Direction changed mid-burst: the new animation goes on from the same frame and progress
			var frame = animations.frame
			var progress = animations.frame_progress
			animations.play(attack_anim)
			animations.set_frame_and_progress(frame, progress)
		else:
			animations.play(attack_anim)
	elif move_speed < walking_speed * 0.1 or facing == Vector2.ZERO:
		animations.speed_scale = 1.0
		animations.play("idle_" + Formulas.direction_name(to_target))
	else:
		animations.speed_scale = _walk_speed() / enemy_class.speed
		animations.play("walk_" + Formulas.direction_name(facing))

#Set useful values for the enemy: health and damage of the base enemy at this wave, scaled by her class (EnemyClasses row; the base class when empty)
func set_spawn_values(target_body, hp_value, damage_value, class_data := {}, wave := 1):
	target = target_body
	if not class_data.is_empty():
		enemy_class = class_data
	speed = enemy_class.speed * Formulas.enemy_speed_multiplier(wave, enemy_class)
	if enemy_class.boss > 0:
		add_to_group("boss")
	hp = roundi(hp_value * enemy_class.health_mult)
	# snapped: 5 * 0.8 must give 4, not 5 through a float error
	damage = ceili(snappedf(damage_value * enemy_class.damage_mult * Perks.enemy_damage_mult(), 0.001))
	progress_bar.max_value = hp
	shield = roundi(hp * enemy_class.shield_mult)
	if shield > 0:
		_add_shield_bar()
	attack_cooldown.wait_time = enemy_class.attack_time
	if enemy_class.frames != "":
		animations.sprite_frames = load(enemy_class.frames)
	elif enemy_class.placeholder_scale > 0.0:
		_use_placeholder()
	# A class with its own sprites: its concept colours or one of its natural variants over the tones of its atlas
	var atlas = EnemyClasses.atlas_look(enemy_class)
	if not atlas.is_empty():
		look = EnemyPalette.pick_variant(atlas, enemy_class.hair_variants, enemy_class.costume_variants)
		EnemyPalette.apply(hit_material, look, atlas)

#Class without its sprites yet: the tinted Godot icon in every frame of every animation, about as tall as the hurtbox.
#Same animation names, frame counts, speeds and loops as the real sprites, so the one-shot fall and every pose keep their timing
func _use_placeholder():
	if _placeholder_frames == null:
		_placeholder_frames = _placeholder_frames_from(animations.sprite_frames)
	animations.sprite_frames = _placeholder_frames
	var hurtbox_height = ($Hurtbox/CollisionShape2D.shape as RectangleShape2D).size.y
	animations.scale = Vector2.ONE * hurtbox_height / PLACEHOLDER_TEXTURE.get_height() * enemy_class.placeholder_scale
	animations.modulate = enemy_class.placeholder_tint

static func _placeholder_frames_from(source: SpriteFrames) -> SpriteFrames:
	var frames = SpriteFrames.new()
	frames.remove_animation("default")
	for anim in source.get_animation_names():
		frames.add_animation(anim)
		frames.set_animation_speed(anim, source.get_animation_speed(anim))
		frames.set_animation_loop(anim, source.get_animation_loop(anim))
		for i in source.get_frame_count(anim):
			frames.add_frame(anim, PLACEHOLDER_TEXTURE, source.get_frame_duration(anim, i))
	return frames

#Damage with a white flash, a push away from the hit and a short stun (no push and no stun while she attacks, so she stays on her place and the attack is not cancelled; a boss is never stunned).
#`push` scales the push of the weapon: 1 = the full HIT_KNOCKBACK, 0 = none (Player.PUSH_BY_LEVEL)
func take_damage(amount, from_direction = Vector2.ZERO, push := 1.0, source := ""):
	if hp <= 0 or Global.intro_sequence:
		return
	# Cornetto Portafortuna: il critico raddoppia il colpo; su chi ha ancora lo scudo (la boss) il colpo va allo scudo come sempre e in più
	# la salute perde una quota a caso del danno (tra CRIT_MIN_SHARE e il tetto del livello), ignorando lo scudo
	var crit := Perks.roll_crit(source)
	var crit_extra := 0
	if crit:
		Perks.crit_count += 1
		if shield > 0:
			crit_extra = maxi(1, roundi(amount * Perks.crit_health_share()))
		else:
			amount *= 2
	var absorbed := mini(int(amount), shield)
	shield -= absorbed
	hp -= amount - absorbed + crit_extra
	SignalManager.enemy_damaged.emit(self, amount + crit_extra, source)
	# Il critico ha il suo suono al posto di quello del colpo normale (se è anche il colpo che la sconfigge suona pure la caduta)
	if crit:
		Sfx.play(Sfx.CRIT_HIT)
	if hp <= 0:
		Sfx.play(Sfx.ENEMY_DEFEAT)
	elif not crit:
		Sfx.play(Sfx.ENEMY_HIT)
	if not Settings.hide_damage_numbers:
		if crit:
			FloatingText.spawn_crit(get_parent(), position + FloatingText.HEAD_OFFSET, "-%d" % (amount + crit_extra))
		else:
			FloatingText.spawn(get_parent(), position + FloatingText.HEAD_OFFSET, "-%d" % amount, SHIELD_TEXT_COLOR if absorbed > 0 else DAMAGE_TEXT_COLOR)
	flash_left = HIT_FLASH_TIME
	knockback = Vector2.ZERO if is_attacking else from_direction.normalized() * HIT_KNOCKBACK * enemy_class.knockback_mult * push
	if hp <= 0:
		dead()
	elif not is_attacking and not is_boss():
		stun_left = HIT_STUN_TIME

#Fall on the sand facing the direction she was looking at, then puff away after `dead_linger` of her class (DEAD_LINGER_TIME by default)
func dead():
	var looking = target.position - position if is_attacking or facing == Vector2.ZERO else facing
	velocity = Vector2.ZERO
	is_attacking = false
	animations.speed_scale = 1.0
	$CollisionShape2D.set_deferred("disabled", true)
	progress_bar.hide()
	dead_kiss_pending = enemy_class.dead_kiss_frame >= 0
	animations.play("dead_" + Formulas.direction_name(looking))
	dead_timer.start(enemy_class.dead_linger if enemy_class.dead_linger > 0.0 else DEAD_LINGER_TIME)
	SignalManager.defeated.emit(self)

#Puff of dust over the body, then delete the dead enemy
func _on_dead_timer_timeout():
	var puff = PUFF.instantiate()
	puff.position = position + PUFF_OFFSET
	if enemy_class.puff_scale > 0.0:
		puff.scale *= enemy_class.puff_scale
	get_parent().add_child(puff)
	await get_tree().create_timer(PUFF_COVER_TIME).timeout
	queue_free()

#Thin bar over the health bar for the shield, born full and emptied by the damage that takes it
func _add_shield_bar():
	shield_bar = LiquidBar.new()
	shield_bar.offset_left = progress_bar.offset_left
	shield_bar.offset_right = progress_bar.offset_right
	shield_bar.offset_top = progress_bar.offset_top - 28.0
	shield_bar.offset_bottom = progress_bar.offset_top - 3.0
	shield_bar.max_value = shield
	shield_bar.value = shield
	shield_bar.liquid_color = Color(0.25, 0.78, 1.0)
	shield_bar.border_width = progress_bar.border_width
	add_child(shield_bar)

#Hit zone of the target: melee attacks only (a ring attacker pushed inside keeps her own state)
func _on_enemy_attacking(attacker):
	if attacker == self and not Global.game_over_sequence and not Global.intro_sequence and not attacks_from_ring():
		is_attacking = true

func _on_enemy_left_target(enemy):
	if enemy == self and not attacks_from_ring():
		is_attacking = false
