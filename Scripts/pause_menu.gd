extends CanvasLayer

var _options: Control

func _input(event):
	if _options != null and event.is_action_pressed("esc"):
		_close_options()
		get_viewport().set_input_as_handled()
		return
	if event.is_action_pressed("esc") and not Global.game_over_sequence and not Global.intro_sequence and not ScreenFade.busy:
		if !Global.purchase_just_closed:
			_on_resume_pressed()
		Global.purchase_just_closed = false

func _on_restart_pressed():
	Global.play_intro = false
	ScreenFade.change_scene(get_tree(), "res://Scenes/level.tscn")

func _on_back_menu_pressed():
	MusicManager.stop_music()
	ScreenFade.change_scene(get_tree(), "res://Scenes/main_menu.tscn", true)

func _on_resume_pressed():
	get_tree().paused = !get_tree().paused
	self.visible = !self.visible

# Le opzioni sono la stessa pagina del menù principale con le tavole ferme; sostituiscono titolo e pulsanti della pausa
func _on_options_pressed():
	_options = preload("res://Scripts/options.gd").create_static()
	add_child(_options)
	for node_name in ["Title", "VBoxContainer"]:
		var node: Control = _options.get_node(node_name)
		node.anchor_left = 0.5
		node.anchor_right = 0.5
	_options.back_requested.connect(_close_options)
	$Pause.hide()
	$VBoxContainer.hide()

func _close_options():
	_options.queue_free()
	_options = null
	$Pause.show()
	$VBoxContainer.show()
