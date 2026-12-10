extends Control

signal back_requested

func _on_back_pressed():
	if back_requested.get_connections().is_empty():
		get_tree().change_scene_to_file("res://Scenes/main_menu.tscn")
	else:
		back_requested.emit()
