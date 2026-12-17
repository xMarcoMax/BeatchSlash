extends "res://Scripts/menu_adaptive_board.gd"
## Tavola «Salta»: tavola adattabile con chiodi sempre tondi, la scritta centrata e un pulsante trasparente sopra.
## Posizione e ancore le decide chi la crea; il clic è gestito dalla tavola stessa (tutta la sua area). Usata dalla scenetta introduttiva e dall'attesa tra le ondate.

signal pressed

# Valori modificabili prima di aggiungere la tavola all'albero (di base la tavola grande della scenetta)
var board_min := Vector2(224, 84)
var font_size := 27
var text_drop := 7.0

const TEXT := "intro_skip"
const FONT := preload("res://Assets/Fonts/LuckiestGuy-Regular.ttf")


func _ready() -> void:
	minimum_board_size = board_min
	super._ready()
	var label := Label.new()
	label.text = TEXT
	label.add_theme_font_override("font", FONT)
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", Color(0.98, 0.84, 0.55))
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	# Il font ha molto spazio sopra le lettere: il testo va abbassato per risultare centrato nella tavola
	var slot := Control.new()
	slot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(slot)
	slot.add_child(label)
	label.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	label.offset_top = text_drop
	label.offset_bottom = text_drop
	# Il clic vale solo sulla tavola: nessun altro punto dello schermo lo attiva
	mouse_filter = Control.MOUSE_FILTER_STOP
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	mouse_entered.connect(func(): modulate = Color(1.15, 1.1, 1.0))
	mouse_exited.connect(func(): modulate = Color.WHITE)


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
		accept_event()
		pressed.emit()
