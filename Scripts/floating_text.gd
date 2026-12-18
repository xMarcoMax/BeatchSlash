class_name FloatingText
extends Label

# Number that rises from a character and fades out: damage taken by an enemy, damage or healing of the boyfriend
# The label's top-left corner starts here and the text is about 90 px tall: it begins just above the head
# (and above the enemy health bar) so it never covers the sprite
const HEAD_OFFSET = Vector2(0, -230)
const WIDTH = 200.0
const RISE = 90.0
const LIFETIME = 0.9
# The level camera is fixed and zoomed to 0.4, so the size is multiplied by 2.5 to read like the HUD text
const FONT_SIZE = 75

# Colpo critico: numero più grande, giallo, con alone, che trema, compare con un piccolo rimbalzo e con raggi di luce che partono dal suo centro, e sfuma alla fine
const CRIT_COLOR := Color(1.0, 0.85, 0.15)
const CRIT_GLOW := Color(1.0, 0.45, 0.0, 0.9)
const CRIT_SIZE := 1.6
const CRIT_LIFETIME := 1.3
const CRIT_TREMBLE := 6.0

var text_width := WIDTH
var text_font_size := FONT_SIZE
var lifetime := LIFETIME
var is_crit := false

static func spawn(parent: Node, at: Vector2, value: String, color: Color, width := WIDTH, font_size := FONT_SIZE, duration := LIFETIME):
	var label := FloatingText.new()
	label.text = value
	label.text_width = width
	label.text_font_size = font_size
	label.lifetime = duration
	# Centered on the point, with a little random jitter so simultaneous hits do not overlap exactly
	label.position = at + Vector2(randf_range(-20.0, 20.0) - width / 2.0, 0.0)
	label.add_theme_color_override("font_color", color)
	parent.add_child(label)

static func spawn_crit(parent: Node, at: Vector2, value: String):
	var label := FloatingText.new()
	label.is_crit = true
	label.text = value
	label.text_width = WIDTH * CRIT_SIZE
	label.text_font_size = roundi(FONT_SIZE * CRIT_SIZE)
	label.lifetime = CRIT_LIFETIME
	label.position = at + Vector2(randf_range(-20.0, 20.0) - label.text_width / 2.0, -40.0)
	label.add_theme_color_override("font_color", CRIT_COLOR)
	parent.add_child(label)

func _process(_delta):
	# Tremolio del numero critico
	if is_crit:
		rotation = deg_to_rad(randf_range(-CRIT_TREMBLE, CRIT_TREMBLE))

func _ready():
	custom_minimum_size.x = text_width
	horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	z_index = 100
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_theme_font_size_override("font_size", text_font_size)
	add_theme_color_override("font_outline_color", Color.BLACK)
	add_theme_constant_override("outline_size", 14)
	set_process(is_crit)
	if is_crit:
		_start_crit_effects()
	var tween := create_tween().set_parallel(true)
	tween.tween_property(self, "position:y", position.y - RISE, lifetime).set_ease(Tween.EASE_OUT)
	tween.tween_property(self, "modulate:a", 0.0, lifetime * 0.5).set_delay(lifetime * 0.5)
	tween.chain().tween_callback(queue_free)

# Alone arancione, rimbalzo d'ingresso e raggi di luce che si aprono dal centro del numero
func _start_crit_effects():
	add_theme_color_override("font_outline_color", CRIT_GLOW)
	add_theme_constant_override("outline_size", 26)
	pivot_offset = Vector2(text_width * 0.5, text_font_size * 0.6)
	scale = Vector2.ONE * 0.3
	create_tween().tween_property(self, "scale", Vector2.ONE, 0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	var rays := CritRays.new()
	rays.position = pivot_offset
	add_child(rays)

# Raggi di luce di un critico: strisce affusolate che partono dal centro del numero, si allungano e si staccano dal centro mentre sfumano.
# Dietro il testo, in fusione additiva, così sulla sabbia chiara restano luce e non macchie.
class CritRays extends Node2D:
	const COUNT := 14
	const LENGTH := 300.0
	const BASE_HALF_WIDTH := 15.0
	const TIME := 0.45
	const COLOR := Color(1.0, 0.96, 0.62)
	var _elapsed := 0.0
	var _angle_offset := randf() * TAU
	var _lengths := []

	func _init():
		show_behind_parent = true
		var blend := CanvasItemMaterial.new()
		blend.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
		material = blend
		for i in COUNT:
			_lengths.append(randf_range(0.55, 1.0))

	func _process(delta):
		_elapsed += delta
		queue_redraw()
		if _elapsed >= TIME:
			queue_free()

	func _draw():
		var progress := minf(_elapsed / TIME, 1.0)
		var grow := 1.0 - pow(1.0 - progress, 3.0)
		var alpha := pow(1.0 - progress, 1.5)
		for i in COUNT:
			var direction := Vector2.from_angle(_angle_offset + TAU * i / COUNT)
			var side := direction.orthogonal() * BASE_HALF_WIDTH * (1.0 - progress * 0.6)
			var length: float = LENGTH * _lengths[i]
			var start := direction * length * 0.3 * progress
			var tip := direction * length * grow
			draw_polygon(PackedVector2Array([start + side, tip, start - side]),
				PackedColorArray([Color(COLOR, alpha * 0.9), Color(COLOR, 0.0), Color(COLOR, alpha * 0.9)]))
