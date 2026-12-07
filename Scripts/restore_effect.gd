extends Node2D
class_name RestoreEffect

const DURATION := 1.3
const COLORS := [Color(0.25, 0.72, 1.0), Color(1.0, 0.28, 0.32), Color(1.0, 0.78, 0.23)]
var elapsed := 0.0
var is_player := false

static func show_on(character: Node2D, player_effect: bool) -> void:
	var effect := RestoreEffect.new()
	effect.is_player = player_effect
	if player_effect:
		var collision := character.get_node("CollisionShape2D") as CollisionShape2D
		var rect := collision.shape as RectangleShape2D
		effect.position.y = collision.position.y + rect.size.y * 0.5
	character.add_child(effect)

func _ready() -> void:
	z_as_relative = false
	z_index = -1

func _process(delta: float) -> void:
	elapsed += delta
	if elapsed >= DURATION:
		queue_free()
	else:
		queue_redraw()

func _draw() -> void:
	if is_player:
		for i in 3:
			var progress := (elapsed - i * 0.10) / 0.85
			if progress >= 0.0 and progress <= 1.0:
				_ring(lerpf(25.0, 150.0, progress), COLORS[i], (1.0 - progress) * 0.8, 4.0)
	_glow(COLORS[2] if is_player else COLORS[0], -18.0 if not is_player else 0.0)
	if not is_player:
		_glow(COLORS[1], 18.0)

func _ring(radius: float, color: Color, alpha: float, width: float, offset := 0.0) -> void:
	var points := PackedVector2Array()
	for i in 49:
		var angle := TAU * i / 48.0
		points.append(Vector2(offset + cos(angle) * radius, sin(angle) * radius * 0.42))
	draw_polyline(points, Color(color, alpha), width, true)

func _glow(color: Color, offset: float) -> void:
	var alpha := minf(elapsed / 0.15, 1.0) * (1.0 - elapsed / DURATION)
	for i in 3:
		_ring(23.0 + i * 10.0, color, alpha * 0.12, 9.0, offset)
	for i in 5:
		var x := offset + sin(i * 2.4) * 42.0
		var y := -10.0 - fposmod(elapsed * 75.0 + i * 20.0, 105.0)
		var size := 3.5 + (i % 2) * 2.0
		draw_line(Vector2(x - size, y), Vector2(x + size, y), Color(color, alpha), 3.0)
		draw_line(Vector2(x, y - size), Vector2(x, y + size), Color(color, alpha), 3.0)
