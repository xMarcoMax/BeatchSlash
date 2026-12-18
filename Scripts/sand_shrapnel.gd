class_name SandShrapnel
extends Node2D
## Sabbia Scoppiettante: dal punto d'impatto di una palla un cerchio di frammenti si espande e ferisce una sola volta ogni nemica che tocca
## (tranne quella già colpita dalla palla). I frammenti non fanno critici e non ne generano altri.

const RADIUS := 260.0
const DURATION := 0.45
const FRAGMENTS := 14
const FRAGMENT_SIZE := 9.0
const SAND_COLOR := Color(0.93, 0.8, 0.5)
const RING_COLOR := Color(0.93, 0.8, 0.5, 0.55)

var damage := 0
var _elapsed := 0.0
var _hit := {}

## Crea l'effetto in `parent` sul punto `at` (coordinate globali); `ignored` è la nemica che la palla ha già colpito
static func burst(parent: Node, at: Vector2, fragment_damage: int, ignored: Node) -> void:
	var shrapnel := SandShrapnel.new()
	shrapnel.damage = fragment_damage
	shrapnel._hit[ignored.get_instance_id()] = true
	shrapnel.z_index = 40
	parent.add_child(shrapnel)
	shrapnel.global_position = at

func _physics_process(delta: float) -> void:
	_elapsed += delta
	var radius := RADIUS * minf(_elapsed / DURATION, 1.0)
	if not Global.game_over_sequence and not Global.intro_sequence:
		for enemy in get_tree().get_nodes_in_group("enemy"):
			if enemy.hp > 0 and not _hit.has(enemy.get_instance_id()) and enemy.global_position.distance_to(global_position) <= radius:
				_hit[enemy.get_instance_id()] = true
				enemy.take_damage(damage, enemy.global_position - global_position, 0.3, "fragment")
	queue_redraw()
	if _elapsed >= DURATION:
		queue_free()

func _draw() -> void:
	var progress := minf(_elapsed / DURATION, 1.0)
	var radius := RADIUS * progress
	var fade := 1.0 - progress
	draw_arc(Vector2.ZERO, radius, 0.0, TAU, 48, Color(RING_COLOR, RING_COLOR.a * fade), 6.0)
	for index in FRAGMENTS:
		var angle := TAU * index / FRAGMENTS
		draw_circle(Vector2.from_angle(angle) * radius, FRAGMENT_SIZE * (0.6 + 0.4 * fade), Color(SAND_COLOR, fade))
