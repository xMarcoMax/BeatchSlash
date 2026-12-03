extends Node2D
class_name TowelWhip

# The towel of the Telo Schioccante while the protagonist spins: a striped cloth held by her hands that unfolds along a bent curve until
# its tip reaches the edge of the area of effect, trails behind the turn and folds back into her hands exactly when the turn ends.
# Always bent, never straight: the lag of the tip behind the hands grows with the speed of the spin, like the ribbon of a gymnast.
# The cloth is drawn as a 3D ribbon seen from above: a ground path (G), a height above it (lifts the cloth and its drawing, the ground
# shadow stays on G) and a twist that turns the ribbon along its length, which sets the visible width and the tone of each piece (lit face,
# edge, shaded back). The pieces on the near side of the player are drawn over her, the others behind her, so the towel goes around her.
# Drawn at the pixel scale of the art into two small SubViewports and shown at SPRITE_SCALE, so it looks like the rest of the sprites.
# Child of BeachAbilities (so of the player), created when the gesture starts; it removes itself when it has folded back.
const SPIN_DEGREES := [0.0, 30.0, 80.0, 140.0, 205.0, 270.0, 330.0, 360.0]  # same turn as the sprites (Tools/blender/telo_presa.py)
const GESTURE_FPS := 14.0
const SPRITE_SCALE := 4.0
const VIEW_SIZE := 150
const HAND_DISTANCE := 6.5     # art pixels from the centre to the hands, in the direction she faces
const HAND_RISE := 8.0         # the hands are above the ground circle of the effect
const NODES := 40
const STRIPE_NODES := 5
const UNFOLD_TIME := 0.26
const FOLD_START := 0.40      # the towel stays open from UNFOLD_TIME to here: that is when it deals damage
const LIFETIME := 8.0 / GESTURE_FPS    # the gesture lasts 8 frames: the towel is back in her hands when it ends
const MIN_EXTENT := 0.03
const MIN_LAG := 55.0
const SPIN_LAG := 55.0
const FULL_SPEED := 1000.0     # degrees per second at which the lag is maximal
const RIPPLE := 2.2
const FLUTTER := 2.4           # art pixels of lift of the cloth waves
const TWIST_TURNS := 0.9       # turns of the twist along the cloth
const TWIST_SPEED := 14.0      # radians per second the twist travels towards the tip
const WIDTH_HELD := 5.0        # art pixels: the cloth is gathered in her hands
const WIDTH_TOWEL := 10.0      # art pixels: width of the open towel
const WIDTH_TIP := 9.0
const GATHER := 0.22           # share of the length over which the cloth opens from her hands to its full width
const ATTACH_SPAN := 0.4       # share of the length over which the root follows the hands of the sprite instead of the circle
const MIN_WIDTH := 0.4         # share of the width that stays visible when the cloth is seen edge-on
const LIT_FROM := 0.45         # cos of the twist above which the face is lit, below -DARK_FROM it is in shade
const DARK_FROM := 0.25
const SHADOW_COLOR := Color(0.227, 0.078, 0.094, 97.0 / 255.0)   # the colour and opacity of the shadow of the sprites
const SHADOW_DROP := 12.0      # art pixels from the ground circle of the effect to the sand under her feet, where the shadow falls
const OUTLINE := Color("5a1e28")
const TONES_A := [Color("f77b8c"), Color("f05a6e"), Color("b8384e")]   # lit, mid, shade of the red stripe
const TONES_B := [Color("fffaf0"), Color("fff0d7"), Color("d8b894")]   # same for the cream stripe
# Where her hands (the midpoint of the two, which hold the same end of the cloth) are in each drawn frame of the gesture, per drawn
# direction, in art pixels from the origin of the player (x right, y down). Measured on the rig with the camera of the sprites
# (Tools/blender/telo_mani.py): the root of the cloth follows these points frame by frame, so the hands never hold the void.
const HANDS := {
	"up": [Vector2(0.09, -7.97), Vector2(-3.5, -9.51), Vector2(-6.87, -10.47), Vector2(-4.51, -8.67), Vector2(2.92, -8.24), Vector2(6.98, -10.91), Vector2(3.84, -8.95), Vector2(0, -3.09)],
	"up_right": [Vector2(5.01, -7.08), Vector2(1.81, -9.8), Vector2(-4.02, -12.38), Vector2(-6.95, -10.68), Vector2(-2.42, -8.16), Vector2(4.91, -8.83), Vector2(7.83, -6.91), Vector2(3.53, -2.47)],
	"right": [Vector2(7, -4.98), Vector2(6.06, -8.43), Vector2(1.18, -12.88), Vector2(-5.32, -12.83), Vector2(-6.34, -9.69), Vector2(-0.04, -7.97), Vector2(7.23, -4.27), Vector2(4.99, -0.98)],
	"down_right": [Vector2(4.88, -2.9), Vector2(6.76, -6.18), Vector2(5.69, -11.67), Vector2(-0.57, -13.86), Vector2(-6.54, -11.95), Vector2(-4.96, -8.85), Vector2(2.4, -2.58), Vector2(3.53, 0.51)],
	"down": [Vector2(-0.09, -2.06), Vector2(3.5, -4.39), Vector2(6.87, -9.47), Vector2(4.51, -13.17), Vector2(-2.92, -13.6), Vector2(-6.98, -10.94), Vector2(-3.84, -2.83), Vector2(0, 1.13)],
	"down_left": [Vector2(-5.01, -2.95), Vector2(-1.81, -4.09), Vector2(4.02, -7.57), Vector2(6.95, -11.16), Vector2(2.42, -13.69), Vector2(-4.91, -13.02), Vector2(-7.83, -4.88), Vector2(-3.53, 0.51)],
	"left": [Vector2(-7, -5.06), Vector2(-6.06, -5.47), Vector2(-1.18, -7.07), Vector2(5.32, -9.02), Vector2(6.34, -12.16), Vector2(0.04, -13.87), Vector2(-7.23, -7.52), Vector2(-4.99, -0.98)],
	"up_left": [Vector2(-4.88, -7.14), Vector2(-6.76, -7.71), Vector2(-5.69, -8.28), Vector2(0.57, -7.98), Vector2(6.54, -9.9), Vector2(4.96, -13), Vector2(-2.4, -9.2), Vector2(-3.53, -2.47)],
}
const FACING_ANGLES := {"right": 0.0, "down_right": PI / 4.0, "down": PI / 2.0, "down_left": 3.0 * PI / 4.0, "left": PI,
		"up_left": -3.0 * PI / 4.0, "up": -PI / 2.0, "up_right": -PI / 4.0}

var radius := 210.0
var _start := PI / 2.0
var _direction := "down"
var _time := 0.0
var _back: Node2D
var _front: Node2D
var _ring: TowelRing

# Screen angle of a drawn direction ("down", "up_right"...)
static func facing_angle(direction: String) -> float:
	return FACING_ANGLES.get(direction, PI / 2.0)

func setup(new_radius: float, direction: String):
	radius = new_radius
	_start = facing_angle(direction)
	_direction = direction

func _ready():
	_back = _make_layer(-1, false)
	_front = _make_layer(1, true)
	_ring = TowelRing.new()
	add_child(_ring)

# One SubViewport and the sprite that shows it; `front` tells which pieces of the cloth it draws
func _make_layer(z: int, front: bool) -> Node2D:
	var viewport := SubViewport.new()
	viewport.size = Vector2i(VIEW_SIZE, VIEW_SIZE)
	viewport.transparent_bg = true
	viewport.disable_3d = true
	viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(viewport)
	var canvas := Node2D.new()
	canvas.position = Vector2(VIEW_SIZE, VIEW_SIZE) / 2.0
	canvas.draw.connect(_paint.bind(canvas, front))
	viewport.add_child(canvas)
	var sprite := Sprite2D.new()
	sprite.texture = viewport.get_texture()
	sprite.scale = Vector2.ONE * SPRITE_SCALE
	sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	sprite.z_index = z
	add_child(sprite)
	return canvas

# The towel is a child of BeachAbilities, which is a child of the player: it follows the gesture of the sprite, frame by frame
func _process(delta: float):
	var player := get_parent().get_parent()
	if player == null or not player.has_method("gesture_seconds"):
		show_at(_time + delta)
	# A throw can start the moment the gesture ends: it is not the towel's gesture
	elif player.is_attacking and player.attack_kind == "towel":
		show_at(player.gesture_seconds())
	else:
		queue_free()

# Shows the towel as it is `seconds` after the start of the gesture (also used to render single frames)
func show_at(seconds: float):
	_time = seconds
	if _time >= LIFETIME:
		queue_free()
		return
	_back.queue_redraw()
	_front.queue_redraw()
	var cloth := nodes_at(seconds)
	_ring.show_at(cloth["tip"] * SPRITE_SCALE, cloth["tip_angle"], smoothstep(0.0, UNFOLD_TIME, seconds), smoothstep(FOLD_START, LIFETIME, seconds),
			seconds >= UNFOLD_TIME and seconds < FOLD_START)

# Catmull-Rom through the angles of the sprite frames, one per 1/GESTURE_FPS seconds
static func spin_at(seconds: float) -> float:
	var count := SPIN_DEGREES.size()
	var u := clampf(seconds * GESTURE_FPS, 0.0, count - 1.0)
	var i := mini(int(u), count - 2)
	var f := u - i
	var p0: float = SPIN_DEGREES[maxi(i - 1, 0)]
	var p1: float = SPIN_DEGREES[i]
	var p2: float = SPIN_DEGREES[i + 1]
	var p3: float = SPIN_DEGREES[mini(i + 2, count - 1)]
	return 0.5 * ((2.0 * p1) + (-p0 + p2) * f + (2.0 * p0 - 5.0 * p1 + 4.0 * p2 - p3) * f * f + (-p0 + 3.0 * p1 - 3.0 * p2 + p3) * f * f * f)

# The cloth at `seconds`: for each node the position on the ground in art pixels from the centre of the effect ("ground"), the height above
# it ("height") and the twist of the ribbon ("twist", radians). The screen position of a node is ground - (0, height).
func nodes_at(seconds: float) -> Dictionary:
	var turn_speed := absf(spin_at(seconds + 0.01) - spin_at(seconds - 0.01)) / 0.02
	var speed := minf(turn_speed / FULL_SPEED, 1.0)
	var facing := _start - deg_to_rad(spin_at(seconds))
	var reach := (radius / SPRITE_SCALE)
	var extent := maxf((0.04 + 0.96 * smoothstep(0.0, UNFOLD_TIME, seconds)) * (1.0 - smoothstep(FOLD_START, LIFETIME, seconds)), MIN_EXTENT)
	var tip := HAND_DISTANCE + (reach - HAND_DISTANCE) * extent
	var lag := deg_to_rad(MIN_LAG + SPIN_LAG * speed)
	var ground := PackedVector2Array()
	var height := PackedFloat32Array()
	var twist := PackedFloat32Array()
	var hands: Vector2 = HANDS[_direction][mini(int(seconds * GESTURE_FPS), HANDS[_direction].size() - 1)]
	var attach := Vector2.ZERO
	for k in NODES:
		var s := float(k) / (NODES - 1)
		var distance := HAND_DISTANCE + (tip - HAND_DISTANCE) * s
		var angle := facing + lag * pow(s, 1.4)
		var wave := s * (1.0 - 0.3 * s) * (0.4 + speed)
		var ripple := RIPPLE * sin(s * 8.0 - seconds * 20.0) * wave
		var point := Vector2(distance, ripple).rotated(angle)
		if k == 0:
			attach = hands + Vector2(0.0, HAND_RISE + 0.6) - point
		ground.append(point + attach * pow(1.0 - minf(s / ATTACH_SPAN, 1.0), 2.0))
		height.append(HAND_RISE * (1.0 - s) * (1.0 - s) + FLUTTER * sin(s * 7.0 - seconds * 18.0) * wave + 0.6)
		twist.append(TAU * TWIST_TURNS * s - seconds * TWIST_SPEED)
	return {"tip": tip, "tip_angle": facing + lag, "ground": ground, "height": height, "twist": twist, "open": 0.5 + 0.5 * smoothstep(0.0, 0.5, extent)}

# Full width of the cloth at the node k (before the twist): gathered in her hands, then open, a little narrower at the tip
static func width_at(k: int, open: float) -> float:
	var s := float(k) / (NODES - 1)
	return lerpf(WIDTH_HELD, lerpf(WIDTH_TOWEL, WIDTH_TIP, s) * open, smoothstep(0.0, GATHER, s))

func _paint(canvas: Node2D, front: bool):
	var cloth := nodes_at(_time)
	var ground: PackedVector2Array = cloth["ground"]
	var height: PackedFloat32Array = cloth["height"]
	var twist: PackedFloat32Array = cloth["twist"]
	var open: float = cloth["open"]
	var line := PackedVector2Array()
	for k in NODES:
		line.append(ground[k] - Vector2(0.0, height[k]))
	var left := PackedVector2Array()
	var right := PackedVector2Array()
	var outer_left := PackedVector2Array()
	var outer_right := PackedVector2Array()
	for k in NODES:
		var before := line[maxi(k - 1, 0)]
		var after := line[mini(k + 1, NODES - 1)]
		var along := (after - before).normalized()
		var normal := along.orthogonal()
		var half := width_at(k, open) / 2.0 * (MIN_WIDTH + (1.0 - MIN_WIDTH) * absf(cos(twist[k])))
		var cap := along if k == NODES - 1 else Vector2.ZERO
		left.append(line[k] + normal * half)
		right.append(line[k] - normal * half)
		outer_left.append(line[k] + normal * (half + 1.0) + cap)
		outer_right.append(line[k] - normal * (half + 1.0) + cap)
	var pieces := PackedInt32Array()
	for k in NODES - 1:
		if (ground[k].y + ground[k + 1].y > 0.0) == front and _is_drawable(left, right, k):
			pieces.append(k)
	if not front:
		_paint_shadow(canvas, ground, twist, open)
	# The outlines of all the pieces first, then the cloth: the outline of a piece never covers its neighbour
	for k in pieces:
		_quad(canvas, outer_left[k], outer_left[k + 1], outer_right[k + 1], outer_right[k], OUTLINE)
	for k in pieces:
		var shade := cos(0.5 * (twist[k] + twist[k + 1]))
		var tone := 0 if shade > LIT_FROM else (2 if shade < -DARK_FROM else 1)
		var tones: Array = TONES_A if (k / STRIPE_NODES) % 2 == 0 else TONES_B
		_quad(canvas, left[k], left[k + 1], right[k + 1], right[k], tones[tone])

# A quad as two triangles: a bent or twisted piece can be a bow tie, which a single polygon refuses
func _quad(canvas: Node2D, a: Vector2, b: Vector2, c: Vector2, d: Vector2, color: Color):
	for triangle in [[a, b, c], [a, c, d]]:
		if absf((triangle[1] - triangle[0]).cross(triangle[2] - triangle[0])) > 0.001:
			canvas.draw_colored_polygon(PackedVector2Array(triangle), color)

func _is_drawable(left: PackedVector2Array, right: PackedVector2Array, k: int) -> bool:
	var a := left[k + 1] - left[k]
	var b := right[k] - left[k]
	return absf(a.cross(b)) > 0.05

# The shadow of the cloth on the sand: the ground path, as wide as the cloth is
func _paint_shadow(canvas: Node2D, ground: PackedVector2Array, twist: PackedFloat32Array, open: float):
	for k in NODES - 1:
		var along := (ground[k + 1] - ground[k])
		if along.length() < 0.05:
			continue
		var normal := along.normalized().orthogonal()
		var half := width_at(k, open) * 0.5 * (MIN_WIDTH + (1.0 - MIN_WIDTH) * absf(cos(twist[k])))
		var drop := Vector2(0.0, SHADOW_DROP)
		_quad(canvas, ground[k] + normal * half + drop, ground[k + 1] + normal * half + drop, ground[k + 1] - normal * half + drop, ground[k] - normal * half + drop, SHADOW_COLOR)
