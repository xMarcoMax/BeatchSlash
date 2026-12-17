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
