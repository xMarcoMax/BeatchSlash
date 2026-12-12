extends Node2D

const ART_SIZE := Vector2(2172, 1222)
const IMAGE_DIR := "res://Assets/Images/Menu/"
const SEA_MOTION := preload("res://Assets/Shaders/menu_sea_motion.gdshader")
const ORIGINS := {
	"bush_left": Vector2(65, 763), "bush_right": Vector2(1769, 885),
	"bush_small": Vector2(1664, 831), "clouds": Vector2(700, 86),
	"foam": Vector2(0, 565), "ocean": Vector2(0, 353),
	"rock_foam_near": Vector2(1215, 720),
	"rock_foam_sea_left": Vector2(1610, 640), "rock_foam_sea_right": Vector2(1753, 683),
	"palm_a": Vector2(537, 0), "palm_b": Vector2(192, 0),
	"water": Vector2(0, 552),
}

var elapsed := 0.0
var clouds: Array[Sprite2D] = []
var water: Sprite2D
var foam: Sprite2D
var rock_foams: Array[Dictionary] = []
var plants: Array[Dictionary] = []


func _ready() -> void:
	_image("sky")
	clouds.append(_image("clouds"))
	clouds.append(_image("clouds"))
	_image("ocean")
	water = _image("water")
	foam = _image("foam")
	for layer in [water, foam]:
		var sea_material := ShaderMaterial.new()
		sea_material.shader = SEA_MOTION
		sea_material.set_shader_parameter("shimmer", 0.2 if layer == water else 0.0)
		layer.material = sea_material
	_plant("palm_a", Vector2(715, 115), 3.5, 6.0, 0.8)
	_plant("palm_b", Vector2(400, 70), 3.0, 6.0, 0.0)
	_image("foreground")
	for spec in [["rock_foam_near", 756.0], ["rock_foam_sea_left", 681.0], ["rock_foam_sea_right", 704.0]]:
		var rock_foam := _image(spec[0])
		var origin: Vector2 = ORIGINS[spec[0]]
		rock_foam.offset.y = origin.y - spec[1]
		rock_foam.position = Vector2(origin.x, spec[1] - 5.0)
		rock_foams.append({"sprite": rock_foam, "height": spec[1] - origin.y})
	_plant("bush_left", Vector2(250, 1115), 2.0, 6.0, 1.2)
	_plant("bush_right", Vector2(2015, 1160), 2.2, 5.0, 1.9)
	_plant("bush_small", Vector2(1680, 900), 2.0, 6.0, 2.5)


func _image(layer_name: String) -> Sprite2D:
	var sprite := Sprite2D.new()
	sprite.centered = false
	sprite.texture = load(IMAGE_DIR + layer_name + ".png")
	sprite.position = ORIGINS.get(layer_name, Vector2.ZERO)
	add_child(sprite)
	return sprite


func _plant(layer_name: String, pivot: Vector2, degrees: float, cycles: float, phase: float) -> void:
	var joint := Node2D.new()
	joint.position = pivot
	add_child(joint)
	var sprite := Sprite2D.new()
	sprite.centered = false
	sprite.texture = load(IMAGE_DIR + layer_name + ".png")
	sprite.position = ORIGINS.get(layer_name, Vector2.ZERO) - pivot
	joint.add_child(sprite)
	plants.append({"node": joint, "angle": deg_to_rad(degrees), "cycles": cycles, "phase": phase})


func _process(delta: float) -> void:
	elapsed += delta
	var cloud_x := fposmod(elapsed * ART_SIZE.x / 36.0, ART_SIZE.x)
	clouds[0].position.x = ORIGINS.clouds.x + cloud_x
	clouds[1].position.x = ORIGINS.clouds.x + cloud_x - ART_SIZE.x
	var cycle := TAU * elapsed / 6.0
	water.material.set_shader_parameter("cycle", cycle)
	foam.material.set_shader_parameter("cycle", cycle)
	var wave := sin(cycle)
	water.position = ORIGINS.water + Vector2(18.0 * sin(cycle + 1.0), 3.0 * wave)
	foam.position = ORIGINS.foam + Vector2(6.0 * wave, 15.0 * wave)
	var rise := (1.0 - wave) * 0.5
	for entry in rock_foams:
		var rock_foam: Sprite2D = entry.sprite
		rock_foam.scale.y = 1.0 + 8.0 * rise / entry.height
	for plant in plants:
		plant.node.rotation = plant.angle * sin(TAU * elapsed * plant.cycles / 36.0 + plant.phase)
