extends CanvasLayer

@onready var points_label: Label = %PointsValue

func set_points(value: int) -> void:
	points_label.text = tr("hud_score") % value

#Victory (placeholder): same panel, victory title
func set_victory(value: int) -> void:
	$GameOver.text = "menu_victory"
	$GameOver._update_artwork()
	set_points(value)

func _on_restart_pressed():
	get_tree().paused = false
	Global.play_intro = false
	get_tree().change_scene_to_file("res://Scenes/level.tscn")

func _on_back_menu_pressed():
	MusicManager.stop_music()
	ScreenFade.change_scene(get_tree(), "res://Scenes/main_menu.tscn")

func _on_exit_pressed():
	get_tree().paused = false
	get_tree().quit()
