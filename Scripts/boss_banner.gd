extends Control
class_name BossBanner

# Avviso d'arrivo della boss (il suono è il jingle di inizio ondata in versione cupa, lo suona il livello): una scritta sotto la banda alta che entra, resta qualche secondo ed esce. Non ferma il gioco.
const MESSAGE := "Attenzione, sta arrivando una delle regine della spiaggia!"
const TOP_MARGIN := 70.0
const FADE_IN_TIME := 0.25
const HOLD_TIME := 2.6
const FADE_OUT_TIME := 0.45
const POP_SCALE := 1.25

var _label: Label
var _tween: Tween

func _ready():
	process_mode = Node.PROCESS_MODE_PAUSABLE
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	visible = false
	_label = Label.new()
	_label.theme_type_variation = &"AnnouncementLabel"
	_label.text = MESSAGE
	_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_label.add_theme_font_size_override("font_size", 30)
	_label.add_theme_color_override("font_color", Color(1, 0.95, 0.84))
	_label.add_theme_color_override("font_outline_color", Color(0.227, 0.078, 0.094))
	_label.add_theme_constant_override("outline_size", 10)
	_label.set_anchors_preset(Control.PRESET_CENTER_TOP)
	_label.anchor_left = 0.15
	_label.anchor_right = 0.85
	_label.offset_left = 0.0
	_label.offset_right = 0.0
	_label.offset_top = TOP_MARGIN
	_label.grow_horizontal = Control.GROW_DIRECTION_BOTH
	add_child(_label)

func play():
	if _tween:
		_tween.kill()
	show()
	_label.modulate.a = 0.0
	_label.pivot_offset = Vector2(_label.size.x * 0.5, 0.0)
	_label.scale = Vector2.ONE * POP_SCALE
	_tween = create_tween()
	_tween.set_parallel(true)
	_tween.tween_property(_label, "modulate:a", 1.0, FADE_IN_TIME)
	_tween.tween_property(_label, "scale", Vector2.ONE, FADE_IN_TIME).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_tween.chain().tween_interval(HOLD_TIME)
	_tween.chain().tween_property(_label, "modulate:a", 0.0, FADE_OUT_TIME)
	_tween.chain().tween_callback(hide)
