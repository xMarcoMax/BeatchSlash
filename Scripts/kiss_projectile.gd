class_name KissProjectile
extends Sprite2D

#Flying kiss of the enemies that attack from their ring: a heart from her stretched hand to the target along a small arc.
#When it lands it hits like a melee attack (SignalManager.attack_target), even if she died meanwhile, unless no enemy is left alive.
#No collision shape: sand balls fly through it. Gone without damage once the game over scene starts.

const TEXTURE = preload("res://Assets/Effects/Hearts/kiss_heart.png")
const FLIGHT_TIME = 0.45
const ARC_HEIGHT = 40.0
#From her hand (EnemyClasses kiss_from, per direction; this head offset when the class has none) to his chest
const FROM_OFFSET = Vector2(0, -110)
const TO_OFFSET = Vector2(0, -40)
#Pixel scale of the characters; above every body
const PIXEL_SCALE = 4.0
const EFFECT_Z = 50
const POP_TIME = 0.15

var damage = 0
var attacker
#The kiss of a defeated enemy: pops on him like the others but hits for nothing
var harmless := false

#`index`: which heart of a burst, for its own starting point (enemy.kiss_offset)
static func launch(from_enemy: Node2D, to_target: Node2D, damage_value, index := 0) -> void:
	_start(from_enemy, to_target, from_enemy.kiss_offset(index), damage_value, false)

#Last kiss of a defeated enemy: same flight and pop, but it does no damage and does not need her alive (it lives in the level)
static func launch_harmless(from_enemy: Node2D, to_target: Node2D, from_offset: Vector2) -> void:
	_start(from_enemy, to_target, from_offset, 0, true)

static func _start(from_enemy: Node2D, to_target: Node2D, from_offset: Vector2, damage_value, no_damage: bool) -> void:
	var kiss = KissProjectile.new()
	kiss.damage = damage_value
	kiss.harmless = no_damage
	kiss.attacker = from_enemy
	from_enemy.get_parent().add_child(kiss)
	Sfx.play(Sfx.KISS)       # lo schiocco del bacio del ragazzo nella scenetta di game over
	kiss._fly(from_enemy.global_position + from_offset, to_target)

func _init():
	texture = TEXTURE
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	scale = Vector2.ONE * PIXEL_SCALE
	z_index = EFFECT_Z

func _process(_delta):
	if Global.game_over_sequence or Global.intro_sequence:
		queue_free()

func _fly(from: Vector2, to_target: Node2D) -> void:
	global_position = from
	var flight = create_tween()
	flight.tween_method(func(k: float):
		global_position = from.lerp(to_target.global_position + TO_OFFSET, k) + Vector2(0, -ARC_HEIGHT * sin(PI * k)),
		0.0, 1.0, FLIGHT_TIME)
	flight.tween_callback(_land)

#Hits and pops; with no living enemy left on the beach (she was the last and fell meanwhile) it just fades on him, harmless
func _land() -> void:
	if Global.game_over_sequence or Global.intro_sequence:
		queue_free()
		return
	var pop = create_tween().set_parallel(true)
	if harmless or _any_enemy_alive():
		if not harmless:
			SignalManager.attack_target.emit(damage, attacker if is_instance_valid(attacker) else null)
		pop.tween_property(self, "scale", Vector2.ONE * PIXEL_SCALE * 1.6, POP_TIME)
	pop.tween_property(self, "modulate:a", 0.0, POP_TIME)
	pop.chain().tween_callback(queue_free)

func _any_enemy_alive() -> bool:
	for enemy in get_tree().get_nodes_in_group("enemy"):
		if enemy.hp > 0:
			return true
	return false
