extends Button

const ICON_SHADER = preload("res://Assets/Shaders/ability_icon.gdshader")
const CLICK_FLASH_TIME := 0.14

var controller: BeachAbilities
var ability_id: String
var ability_data: Dictionary
var icon_material: ShaderMaterial
var click_flash := 0.0

func setup(ability_controller: BeachAbilities, id: String, data: Dictionary):
	controller = ability_controller
	ability_id = id
	ability_data = data

func _ready():
	custom_minimum_size = Vector2(31, 31)
	flat = true
	focus_mode = Control.FOCUS_NONE
	mouse_filter = Control.MOUSE_FILTER_STOP
	visible = controller.is_owned(ability_id)

	var icon := TextureRect.new()
	icon.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	icon.texture = ability_data["icon"]
	icon_material = ShaderMaterial.new()
	icon_material.shader = ICON_SHADER
	icon.material = icon_material
	add_child(icon)
	# Number of the key that activates the slot, on its top left corner
	var key := Label.new()
	key.text = str(controller.slot_number(ability_id))
	key.position = Vector2(2, -2)
	key.mouse_filter = Control.MOUSE_FILTER_IGNORE
	key.add_theme_font_size_override("font_size", 12)
	key.add_theme_color_override("font_outline_color", Color.BLACK)
	key.add_theme_constant_override("outline_size", 4)
	add_child(key)
	pressed.connect(_on_pressed)

func _process(delta: float):
	if not is_instance_valid(controller):
		return
	visible = controller.is_owned(ability_id)
	if not visible:
		return
	# Between waves the slot is fully dark; at the next wave it shows what is left of the cooldown (or is lit at once if already charged)
	var active := controller.wave_active()
	var progress := controller.cooldown_progress(ability_id) if active else 0.0
	var ready := controller.is_ready(ability_id)
	click_flash = maxf(click_flash - delta, 0.0)
	var flashing := click_flash > 0.0
	var brightness := 1.0
	if flashing or controller.aiming == ability_id or (ready and is_pressed()):
		brightness = 1.45
	elif ready and is_hovered():
		brightness = 1.2
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND if ready else Control.CURSOR_ARROW
	icon_material.set_shader_parameter("progress", 1.0 if flashing else progress)
	icon_material.set_shader_parameter("affordable", active and (flashing or ready or progress < 1.0))
	icon_material.set_shader_parameter("brightness", brightness)

func _on_pressed():
	if controller.activate(ability_id):
		click_flash = CLICK_FLASH_TIME
