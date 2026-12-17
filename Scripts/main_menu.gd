extends Control

const BEACH = preload("res://Scripts/menu_beach.gd")
const OPTIONS = preload("res://Scenes/options.tscn")
const TUTORIAL = preload("res://Scenes/tutorial.tscn")
const TRAVEL_TIME := 1.25
const LOGO := preload("res://Assets/Images/beatch-slash-logo.png")

var menu_logo: TextureRect

var beach: Node2D
var pages: Dictionary = {}
var current_page := "menu"
var view := Vector2.ZERO
var travel_from := Vector2.ZERO
var travel_to := Vector2.ZERO
var travel_elapsed := 0.0
var travelling := false
var keyboard_navigation := false
var _starting := false

func _ready():
	if !MusicManager.is_music_playing():
		MusicManager.load_menu_music()
	beach = BEACH.new()
	add_child(beach)
	move_child(beach, 0)
	for entry in [["options", OPTIONS], ["tutorial", TUTORIAL]]:
		var page: Control = entry[1].instantiate()
		page.hide()
		add_child(page)
		page.back_requested.connect(_show_menu)
		pages[entry[0]] = page
		_add_logo(page, 0.75 if entry[0] == "options" else 0.25, 0.27 if entry[0] == "options" else 0.28, Vector2(460, 230))
	$Title.hide()
	menu_logo = _add_logo(self, 0.5, 0.0, Vector2(390, 195))
	view = _destination("menu")
	beach.position = -view


func _input(event: InputEvent) -> void:
	if event is InputEventMouseButton or (event is InputEventMouseMotion and event.relative != Vector2.ZERO):
		if keyboard_navigation:
			keyboard_navigation = false
			var focused := get_viewport().gui_get_focus_owner()
			if focused:
				focused.release_focus()
	elif event is InputEventKey or event is InputEventJoypadButton or event is InputEventJoypadMotion:
		for action in ["ui_up", "ui_down", "ui_left", "ui_right", "ui_focus_next", "ui_focus_prev", "ui_accept"]:
			if event.is_action_pressed(action):
				keyboard_navigation = true
				if not travelling and get_viewport().gui_get_focus_owner() == null:
					_focus_current_page()
					get_viewport().set_input_as_handled()
				break


func _focus_current_page() -> void:
	if current_page == "menu":
		$MotionPreview.buttons[0].grab_focus()
	else:
		var first_control: Control = pages[current_page].get_node("VBoxContainer/VolumeOptions/HSlider" if current_page == "options" else "VBoxContainer/Back")
		first_control.grab_focus()


func _add_logo(parent: Control, anchor_x: float, anchor_y: float, logo_size: Vector2) -> TextureRect:
	var logo := TextureRect.new()
	logo.texture = LOGO
	logo.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	logo.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	logo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(logo)
	logo.set_anchors_preset(Control.PRESET_TOP_LEFT)
	logo.anchor_left = anchor_x
	logo.anchor_right = anchor_x
	logo.anchor_top = anchor_y
	logo.anchor_bottom = anchor_y
	logo.offset_left = -logo_size.x * 0.5
	logo.offset_right = logo_size.x * 0.5
	logo.offset_top = 0.0 if anchor_y == 0.0 else -logo_size.y * 0.5
	logo.offset_bottom = logo.offset_top + logo_size.y
	return logo


func _destination(page: String) -> Vector2:
	var available := (BEACH.ART_SIZE - get_viewport_rect().size).max(Vector2.ZERO)
	match page:
		"options": return Vector2(0.0, available.y * 0.35)
		"tutorial": return Vector2(available.x * 0.9, available.y * 0.15)
		_: return Vector2(available.x, available.y * 0.85)


func _open_page(page: String) -> void:
	if travelling:
		return
	if current_page == "menu":
		menu_logo.hide()
		$MotionPreview.hide()
	else:
		pages[current_page].hide()
	travel_from = view
	travel_to = _destination(page)
	travel_elapsed = 0.0
	current_page = page
	travelling = true


func _show_menu() -> void:
	_open_page("menu")


func _process(delta: float) -> void:
	if not travelling:
		return
	travel_elapsed = minf(travel_elapsed + delta, TRAVEL_TIME)
	var t := travel_elapsed / TRAVEL_TIME
	var eased_t := t * t * (3.0 - 2.0 * t)
	var arc := 4.0 * eased_t * (1.0 - eased_t) * 60.0
	var available := (BEACH.ART_SIZE - get_viewport_rect().size).max(Vector2.ZERO)
	view = travel_from.lerp(travel_to, eased_t) + Vector2(0.0, arc)
	view = view.clamp(Vector2.ZERO, available)
	beach.position = -view
	if t >= 1.0:
		travelling = false
		if current_page == "menu":
			menu_logo.show()
			$MotionPreview.show()
		else:
			pages[current_page].show()
		if keyboard_navigation:
			_focus_current_page()

func _on_exit_pressed():
	get_tree().quit()

func _on_new_game_pressed():
	if _starting:
		return
	_starting = true
	MusicManager.stop_music()
	SignalManager.game_started.emit()
	Global.play_intro = true
	if not await ScreenFade.change_scene(get_tree(), "res://Scenes/level.tscn", true, false):
		Global.play_intro = false
		_starting = false

func _on_options_pressed():
	_open_page("options")

func _on_tutorial_pressed():
	_open_page("tutorial")


func _on_motion_selected(index: int) -> void:
	match index:
		0: _on_new_game_pressed()
		1: _on_options_pressed()
		2: _on_tutorial_pressed()
		3: _on_exit_pressed()
