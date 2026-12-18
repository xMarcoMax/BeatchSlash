extends Area2D

@export var speed = 400
#At the end of its flight the ball slows down by this much per second while it drops onto the sand
const LAND_DECEL = 1500.0
var damage
var push_strength := 0.0
var _check_ignored_contacts := false
var is_impacting := false
var is_landing := false
var _burst_damage_percent := 0
var _burst_distance_left := 0.0
# Occhiali da Mira: la palla (non quelle della Secchiata) curva un poco verso la nemica più vicina davanti a lei
const AIM_RADIUS := 650.0
const AIM_TURN_RATE := 2.2
const AIM_CONE := deg_to_rad(55.0)
var _homing := false

@onready var animations: AnimatedSprite2D = $AnimatedSprite2D

# Called before adding the projectile to the tree, so the autostart timer uses the adjusted duration.
func configure_burst(damage_percent: int, speed_factor: float, range_factor: float):
	var timer: Timer = $Used
	_burst_damage_percent = damage_percent
	_burst_distance_left = speed * timer.wait_time * range_factor
	speed *= speed_factor
	timer.wait_time *= range_factor / speed_factor

func _ready():
	animations.play(&"flight")
	_homing = _burst_damage_percent == 0 and randf() < Perks.aim_chance()
	# The launch transform is assigned after add_child(): read the direction once it is set.
	_face_upright.call_deferred()

# When thrown leftwards the node is rotated ~180 degrees: flip the sprite vertically so
# the top-left lighting stays on top. The impact frames face +x, i.e. the enemy, in every direction.
func _face_upright():
	animations.flip_v = global_transform.x.x < 0.0

func _physics_process(delta):
	if is_impacting:
		return
	# A contact started off screen may still overlap when its sprite enters view.
	if _check_ignored_contacts and not is_landing:
		for body in get_overlapping_bodies():
			_on_body_entered(body)
		for area in get_overlapping_areas():
			_on_area_entered(area)
		if is_impacting:
			return
	if is_landing:
		if _burst_damage_percent > 0:
			return
		speed = maxf(speed - LAND_DECEL * delta, 0.0)
	if _homing and not is_landing:
		_steer_towards_enemy(delta)
	var travel = speed * delta
	if _burst_damage_percent > 0:
		travel = minf(travel, _burst_distance_left)
		_burst_distance_left -= travel
	position = position + transform.x * travel
	if _burst_damage_percent > 0 and _burst_distance_left <= 0.0:
		_on_used_timeout()

#Detects if the bullet hit an enemy or something solid (shop, props): the ball bursts against it instead of flying through
func _on_body_entered(body):
	if is_impacting or is_landing:
		return
	if body.is_in_group("upgrades") or body.is_in_group("solid_prop"):
		_impact()
	# During the game over scene balls pass through the girls without any effect
	elif body.is_in_group("enemy") and body.hp > 0 and not Global.game_over_sequence and not Global.intro_sequence:
		if not body.is_sprite_on_screen():
			_check_ignored_contacts = true
			return
		_impact()
		var hit_damage = damage
		if _burst_damage_percent > 0:
			hit_damage = body.percent_damage(_burst_damage_percent)
		if hit_damage > 0:
			body.take_damage(hit_damage, transform.x, push_strength, "burst" if _burst_damage_percent > 0 else "ball")
			if Perks.has("sticky_sand"):
				body.apply_sticky_slow()
			# Sabbia Scoppiettante: solo le palle normali, con la probabilità del livello
			if _burst_damage_percent == 0 and Perks.has("sand_shrapnel") and randf() < Perks.shrapnel_chance():
				var fragment_damage := maxi(1, roundi(hit_damage * Perks.shrapnel_damage_share()))
				SandShrapnel.burst(get_parent(), global_position, fragment_damage, body)

# Sterza di poco verso la nemica viva più vicina nel cono davanti alla palla (non è un inseguimento: la rotazione al secondo è limitata)
func _steer_towards_enemy(delta: float):
	var best: Node2D = null
	var best_distance := AIM_RADIUS
	for enemy in get_tree().get_nodes_in_group("enemy"):
		if enemy.hp <= 0 or not enemy.is_sprite_on_screen():
			continue
		var to_enemy: Vector2 = enemy.global_position - global_position
		if absf(transform.x.angle_to(to_enemy)) <= AIM_CONE and to_enemy.length() < best_distance:
			best = enemy
			best_distance = to_enemy.length()
	if best != null:
		var difference := global_transform.x.angle_to(best.global_position - global_position)
		global_rotation += clampf(difference, -AIM_TURN_RATE * delta, AIM_TURN_RATE * delta)

# Lock the hit before damage/death signals can trigger another contact.
func _impact():
	is_impacting = true
	set_physics_process(false)
	set_deferred("monitoring", false)
	set_deferred("monitorable", false)
	$CollisionShape2D.set_deferred("disabled", true)
	$Used.stop()
	animations.play(&"impact")

#The enemy's Hurtbox (full-body area) receives hits; its body shape only sits at the feet
func _on_area_entered(area):
	_on_body_entered(area.get_parent())

#End of the flight: the ball drops onto the sand and scatters (no more hits while it falls)
func _on_used_timeout():
	if is_impacting or is_landing:
		return
	is_landing = true
	set_deferred("monitoring", false)
	set_deferred("monitorable", false)
	$CollisionShape2D.set_deferred("disabled", true)
	animations.play(&"land")

func _on_animation_finished():
	if animations.animation == &"impact" or animations.animation == &"land":
		queue_free()
