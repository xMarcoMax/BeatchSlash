extends CanvasLayer

@onready var points_label: Label = %PointsValue

func set_points(value: int) -> void:
	points_label.text = tr("hud_score") % value

#Victory (placeholder): same panel, victory title
func set_victory(value: int) -> void:
	$GameOver.text = "menu_victory"
	$GameOver._update_artwork()
	# Sfondo dorato, appena più scuro del tono pieno per non risultare troppo acceso
	var backdrop: ShaderMaterial = $Backdrop.material
	backdrop.set_shader_parameter("tint", Color(0.81, 0.53, 0.15, 0.38))
	backdrop.set_shader_parameter("vignette_color", Color(0.29, 0.12, 0.02))
	set_points(value)

func _on_restart_pressed():
	Global.play_intro = false
	if not ScreenFade.busy:
		MusicManager.fade_out(ScreenFade.FADE_TIME)   # la musica sfuma insieme al video
	ScreenFade.change_scene(get_tree(), "res://Scenes/level.tscn")

func _on_back_menu_pressed():
	MusicManager.stop_music()
	ScreenFade.change_scene(get_tree(), "res://Scenes/main_menu.tscn", true)

func _on_exit_pressed():
	get_tree().paused = false
	get_tree().quit()
