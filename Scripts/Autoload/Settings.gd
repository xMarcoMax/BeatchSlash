extends Node
## Impostazioni dell'utente (audio, video, gioco), salvate in `user://settings.cfg` a ogni modifica. La lingua resta in `Global`.
## Deve stare prima di MusicManager e Sfx tra gli autoload: i loro player usano i bus Music e SFX.

signal changed

const FILE := "user://settings.cfg"
## Il bus Master parte da -6,58 dB (livello storico del gioco): il valore 100 dell'interfaccia corrisponde a quel livello
const MASTER_TRIM_DB := -6.5751
const BUSES := ["Master", "Music", "SFX"]
## Schermo intero esclusivo, schermo intero finestrato (senza bordi), finestra: l'ordine è quello della tendina
const WINDOW_MODES := [DisplayServer.WINDOW_MODE_EXCLUSIVE_FULLSCREEN, DisplayServer.WINDOW_MODE_FULLSCREEN, DisplayServer.WINDOW_MODE_WINDOWED]
const DEFAULT_WINDOW_MODE := 2

var volume := {"Master": 100, "Music": 100, "SFX": 100}      # 0-100
var muted := {"Master": false, "Music": false, "SFX": false}
var window_mode := DEFAULT_WINDOW_MODE                       # indice in WINDOW_MODES
var hide_damage_numbers := false

var _video_saved := false


func _ready() -> void:
	_load()
	for bus in BUSES:
		_apply_bus(bus)
	if _video_saved:
		apply_video()


func set_volume(bus: String, value: int) -> void:
	volume[bus] = clampi(value, 0, 100)
	_apply_bus(bus)
	_save()


func set_muted(bus: String, value: bool) -> void:
	muted[bus] = value
	_apply_bus(bus)
	_save()


func set_window_mode(index: int) -> void:
	window_mode = clampi(index, 0, WINDOW_MODES.size() - 1)
	_video_saved = true
	apply_video()
	_save()


func set_hide_damage_numbers(value: bool) -> void:
	hide_damage_numbers = value
	_save()


## Rimette tutto ai valori di partenza (la lingua la ripristina il chiamante con `Global.set_language("auto")`)
func reset_defaults() -> void:
	for bus in BUSES:
		volume[bus] = 100
		muted[bus] = false
		_apply_bus(bus)
	window_mode = DEFAULT_WINDOW_MODE
	hide_damage_numbers = false
	apply_video()
	_video_saved = false
	_save()


func apply_video() -> void:
	DisplayServer.window_set_mode(WINDOW_MODES[window_mode])
	changed.emit()


func _apply_bus(bus: String) -> void:
	var index := AudioServer.get_bus_index(bus)
	if index < 0:
		return
	var linear: float = volume[bus] / 100.0
	AudioServer.set_bus_volume_db(index, linear_to_db(maxf(linear, 0.0001)) + (MASTER_TRIM_DB if bus == "Master" else 0.0))
	AudioServer.set_bus_mute(index, muted[bus] or volume[bus] == 0)
	changed.emit()


func _load() -> void:
	var config := ConfigFile.new()
	if config.load(FILE) != OK:
		return
	for bus in BUSES:
		volume[bus] = clampi(int(config.get_value("audio", "volume_" + bus, 100)), 0, 100)
		muted[bus] = bool(config.get_value("audio", "muted_" + bus, false))
	_video_saved = config.has_section("video")
	window_mode = clampi(int(config.get_value("video", "window_mode", DEFAULT_WINDOW_MODE)), 0, WINDOW_MODES.size() - 1)
	hide_damage_numbers = bool(config.get_value("game", "hide_damage_numbers", false))


func _save() -> void:
	var config := ConfigFile.new()
	for bus in BUSES:
		config.set_value("audio", "volume_" + bus, volume[bus])
		config.set_value("audio", "muted_" + bus, muted[bus])
	if _video_saved:
		config.set_value("video", "window_mode", window_mode)
	config.set_value("game", "hide_damage_numbers", hide_damage_numbers)
	config.save(FILE)
