extends Control
class_name BossBanner

# Avviso al centro, sincronizzato al jingle e senza rotazioni.
const MESSAGE := "Attenzione! Miss Spiaggia in arrivo!"
const GROW_TIME := 0.3
const SETTLE_TIME := 0.2
const FADE_IN_TIME := 0.08
const EXIT_TIME := 0.6
const EXTRA_TIME := 0.4
const PEAK_SCALE := 1.15

var _label: Label
var _pivot: Control
var _tween: Tween

func _ready():
	process_mode = Node.PROCESS_MODE_PAUSABLE
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	visible = false
	_pivot = Control.new()
	_pivot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_pivot)
	_pivot.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	_label = Label.new()
	_label.theme_type_variation = &"AnnouncementLabel"
	_label.text = MESSAGE
	_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_label.add_theme_font_size_override("font_size", 30)
	_label.add_theme_color_override("font_color", Color(1, 0.95, 0.84))
	_label.add_theme_color_override("font_outline_color", Color(0.227, 0.078, 0.094))
	_label.add_theme_constant_override("outline_size", 10)
	_label.position = Vector2(-460.0, -35.0)
	_label.size = Vector2(920.0, 70.0)
	_pivot.add_child(_label)

func play():
	if _tween:
		_tween.kill()
	show()
	_pivot.modulate.a = 0.0
	_pivot.scale = Vector2.ZERO
	_tween = create_tween()
	_tween.set_parallel(true)
	_tween.tween_property(_pivot, "modulate:a", 1.0, FADE_IN_TIME)
	_tween.tween_property(_pivot, "scale", Vector2.ONE * PEAK_SCALE, GROW_TIME).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	_tween.chain().tween_property(_pivot, "scale", Vector2.ONE, SETTLE_TIME)
	var hold := maxf(0.0, Sfx.WAVE_START_BOSS.get_length() + EXTRA_TIME - GROW_TIME - SETTLE_TIME - EXIT_TIME)
	_tween.chain().tween_interval(hold)
	_tween.chain().tween_property(_pivot, "scale", Vector2.ZERO, EXIT_TIME).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
	_tween.tween_property(_pivot, "modulate:a", 0.0, EXIT_TIME * 0.45).set_delay(EXIT_TIME * 0.55)
	_tween.chain().tween_callback(hide)
