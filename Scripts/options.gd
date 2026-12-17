extends Control
## Pagina Opzioni: elenco delle categorie (Audio, Video, Gioco), Ripristina predefiniti e Indietro. Ogni categoria è una
## sottopagina che prende il posto di questa finché non si torna indietro.

signal back_requested

const HANGING_BOARDS = preload("res://Scripts/menu_hanging_boards.gd")
const ROWS := preload("res://Scripts/options_rows.gd")
const SUBPAGES := {
	"audio": preload("res://Scenes/options_audio.tscn"),
	"video": preload("res://Scenes/options_video.tscn"),
	"game": preload("res://Scenes/options_game.tscn"),
}

# Con le tavole ferme (menu di pausa) le sottopagine nascono ferme e centrate come la pagina principale
var is_static := false
var _sub: Control = null
var _sub_opener: Button = null
var _keyboard := false


# Pagina per il menu di pausa: stesse voci, ma tavole e corde ferme come nel resto della pausa (senza il movimento del menù
# principale). Lo script della scatola va cambiato prima che la scena entri nell'albero, così quello animato non parte mai.
static func create_static() -> Control:
	var page: Control = load("res://Scenes/options.tscn").instantiate()
	page.is_static = true
	_make_static(page)
	return page


static func _make_static(page: Control) -> void:
	page.get_node("VBoxContainer").set_script(HANGING_BOARDS)
	for node_name in ["Title", "VBoxContainer"]:
		var node: Control = page.get_node(node_name)
		node.anchor_left = 0.5
		node.anchor_right = 0.5


func _ready() -> void:
	var box: VBoxContainer = $VBoxContainer
	for entry in [["audio", "settings_audio"], ["video", "settings_video"], ["game", "settings_game"]]:
		var button := ROWS.engraved_button(entry[1])
		button.name = entry[0].capitalize()
		button.pressed.connect(_open_sub.bind(entry[0], button))
		box.add_child(button)
	var reset := ROWS.engraved_button("settings_reset")
	reset.name = "Reset"
	reset.pressed.connect(_on_reset_pressed)
	box.add_child(reset)
	var back := ROWS.engraved_button("menu_back")
	back.name = "Back"
	back.pressed.connect(back_requested.emit)
	box.add_child(back)


func _input(event: InputEvent) -> void:
	if event is InputEventKey or event is InputEventJoypadButton or event is InputEventJoypadMotion:
		_keyboard = true
	elif event is InputEventMouseButton or event is InputEventMouseMotion:
		_keyboard = false


## Indietro di un livello: chiude la sottopagina aperta, altrimenti esce da Opzioni (Esc nel menu di pausa)
func go_back() -> void:
	if _sub != null:
		_close_sub()
	else:
		back_requested.emit()


func focus_first() -> void:
	if _sub != null:
		_sub.focus_first()
	else:
		$VBoxContainer/Audio.grab_focus()


func _open_sub(name: String, opener: Button) -> void:
	if _sub != null:
		return
	var page: Control = SUBPAGES[name].instantiate()
	if is_static:
		_make_static(page)
	page.back_requested.connect(_close_sub)
	_sub_opener = opener
	_sub = page
	$Title.hide()
	$VBoxContainer.hide()
	add_child(page)
	if _keyboard:
		page.focus_first()


func _close_sub() -> void:
	if _sub == null:
		return
	_sub.queue_free()
	_sub = null
	$Title.show()
	$VBoxContainer.show()
	if _keyboard and _sub_opener != null:
		_sub_opener.grab_focus()


func _on_reset_pressed() -> void:
	Settings.reset_defaults()
	Global.set_language("auto")
	Sfx.play(Sfx.PURCHASE)
