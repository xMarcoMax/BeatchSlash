extends CanvasLayer

func _input(event):
	if event.is_action_pressed("esc") and not Global.game_over_sequence and not Global.intro_sequence and not ScreenFade.busy:
		if !Global.purchase_just_closed:
			_on_resume_pressed()
		Global.purchase_just_closed = false

func _on_restart_pressed():
	get_tree().paused = false
	Global.play_intro = false
	get_tree().change_scene_to_file("res://Scenes/level.tscn")

func _on_back_menu_pressed():
	MusicManager.stop_music()
	ScreenFade.change_scene(get_tree(), "res://Scenes/main_menu.tscn")

func _on_resume_pressed():
	get_tree().paused = !get_tree().paused
	self.visible = !self.visible
