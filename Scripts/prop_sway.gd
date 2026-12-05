extends Sprite2D
class_name PropSway

# Vento leggero su palme e ombrelloni: dà allo sprite del corpo il materiale `wind_sway.gdshader`, che sposta di pochi pixel solo la parte alta
# (fronde, calotta), non il fusto. La fase dipende dalla posizione, così le piante vicine non si muovono insieme.
const SHADER = preload("res://Assets/Shaders/wind_sway.gdshader")

@export var amplitude := 1.0      # pixel d'arte di spostamento massimo
@export var speed := 1.0
@export var crown_from := 0.55    # da che quota dello sprite (0 piedi, 1 cima) si muove la parte alta

func _ready():
	# Movimento spento: i props restano fermi (con il materiale della scena) finché non si rifanno le animazioni (Docs/PIANO_PROPS_PROTEZIONI_ONDATE.md §1)
	return
	var mat := ShaderMaterial.new()
	mat.shader = SHADER
	mat.set_shader_parameter("amplitude", amplitude)
	mat.set_shader_parameter("speed", speed)
	mat.set_shader_parameter("phase", global_position.x * 0.0137 + global_position.y * 0.0071)
	mat.set_shader_parameter("crown_from", crown_from)
	mat.set_shader_parameter("sprite_height", -offset.y)   # i piedi sono nell'origine: l'offset è meno l'altezza sopra i piedi
	material = mat
