extends Control
## Base delle sottopagine di Opzioni (Audio, Video, Gioco): titolo, scatola con le tavole e Indietro in fondo.
## Chi eredita costruisce le righe in `_build()`; Indietro emette `back_requested`.

signal back_requested

const ROWS := preload("res://Scripts/options_rows.gd")

@onready var box: VBoxContainer = $VBoxContainer
var back_button: Button


func _ready() -> void:
	_build()
	back_button = ROWS.engraved_button("menu_back")
	back_button.pressed.connect(back_requested.emit)
	box.add_child(back_button)


func _build() -> void:
	pass


## Primo controllo da selezionare quando si naviga con tastiera o joypad
func focus_first() -> void:
	for child in box.get_children():
		for control in child.find_children("*", "Control", true, false):
			if control.focus_mode == Control.FOCUS_ALL and not (control is BaseButton and control.disabled):
				control.grab_focus()
				return
		if child is Control and child.focus_mode == Control.FOCUS_ALL:
			child.grab_focus()
			return
