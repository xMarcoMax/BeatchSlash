extends Control

const BEACH = preload("res://Scripts/menu_beach.gd")
const OPTIONS = preload("res://Scenes/options.tscn")
const TUTORIAL = preload("res://Scenes/tutorial.tscn")
const TRAVEL_TIME := 1.25

var beach: Node2D
var pages: Dictionary = {}
var current_page := "menu"
var view := Vector2.ZERO
var travel_from := Vector2.ZERO
var travel_to := Vector2.ZERO
var travel_elapsed := 0.0
var travelling := false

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
	view = _destination("menu")
	beach.position = -view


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
		$Title.hide()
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
			$Title.show()
			$MotionPreview.show()
		else:
			pages[current_page].show()

func _on_exit_pressed():
	get_tree().quit()

func _on_new_game_pressed():
	MusicManager.stop_music()
	SignalManager.game_started.emit()
	get_tree().change_scene_to_file("res://Scenes/level.tscn")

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
