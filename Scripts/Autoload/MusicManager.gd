extends Node
## Musica del gioco: menù, scenetta introduttiva, ondate, pause tra le ondate e boss.
## Due player si danno il cambio con una dissolvenza incrociata. I brani di ondata e di pausa partono da un punto casuale
## (i file sono in loop senza stacco), boss e clip della scenetta sempre dall'inizio.

const FADE := 0.6            # dissolvenza normale
const QUICK_FADE := 0.5      # cambio di clip durante la scenetta
const SLOW_FADE := 0.9       # dalla tensione alla preparazione (le nemiche sono appena uscite)
const AFTER_JINGLE_DELAY := 0.5   # la musica riparte mezzo secondo dopo la fine del jingle
const SILENT_DB := -60.0
const DUCK_DB := -28.0       # volume della musica mentre suona un jingle
const DUCK_TIME := 0.3

const INTRO_CALM = preload("res://Assets/Music/Intro/intro_calm.ogg")
const INTRO_TENSION = preload("res://Assets/Music/Intro/intro_tension.ogg")
const INTRO_PREP = preload("res://Assets/Music/Intro/intro_prep.ogg")

# Gruppi di brani: a ogni richiesta se ne sceglie uno a caso (mai lo stesso due volte di fila)
const GROUPS := {
	"wave": [
		preload("res://Assets/Music/Wave/wave_1.ogg"),
		preload("res://Assets/Music/Wave/wave_2.ogg"),
		preload("res://Assets/Music/Wave/wave_3.ogg"),
	],
	"pause": [
		preload("res://Assets/Music/Pause/pause_1.ogg"),
		preload("res://Assets/Music/Pause/pause_2.ogg"),
		preload("res://Assets/Music/Pause/pause_3.ogg"),
		preload("res://Assets/Music/Pause/pause_4.ogg"),
	],
	"boss": [preload("res://Assets/Music/Boss/boss.ogg")],
}
const RANDOM_START_GROUPS := ["wave", "pause"]

var music_player: AudioStreamPlayer      # il player della musica del menù e del brano in corso
var _players: Array[AudioStreamPlayer] = []
var _tweens := {}
var _active := 0
var _token := 0                           # cambia a ogni comando: annulla le ripartenze ritardate
var _last_pick := {}

func _ready():
	process_mode = Node.PROCESS_MODE_ALWAYS
	for i in 2:
		var player := AudioStreamPlayer.new()
		player.bus = &"Music"
		add_child(player)
		_players.append(player)
	music_player = _players[0]
	SignalManager.game_started.connect(_on_game_started)

func load_menu_music():
	var music = preload("res://Assets/Music/Menu/summer-funky-dance-314907.mp3")
	_token += 1
	_stop_all()
	music_player = _players[0]
	_active = 0
	music_player.stream = music
	music_player.volume_db = 0.0
	music_player.play()

func start_music():
	music_player.play()

func stop_music():
	_token += 1
	_stop_all()

func is_music_playing():
	for player in _players:
		if player.playing:
			return true
	return false

# Riproduce un brano con dissolvenza incrociata; `random_start` lo fa partire da un punto casuale
func play(stream: AudioStream, fade := FADE, random_start := false) -> void:
	_token += 1
	_start(stream, fade, random_start)

# Un brano a caso del gruppo ("wave", "pause", "boss")
func play_group(group: String, fade := FADE) -> void:
	_token += 1
	_start_group(group, fade)

# Dissolve la musica in corso e la ferma
func fade_out(time := FADE) -> void:
	_token += 1
	for i in _players.size():
		if _players[i].playing:
			_fade_player(i, SILENT_DB, time, true)

# Mentre suona il jingle la musica si abbassa al minimo senza fermarsi, alla sua fine si dissolve del tutto e,
# mezzo secondo dopo, parte un brano del gruppo
func after_jingle(jingle: AudioStream, group: String) -> void:
	_token += 1
	var token := _token
	for i in _players.size():
		if _players[i].playing:
			_fade_player(i, DUCK_DB, DUCK_TIME, false)
	await get_tree().create_timer(jingle.get_length(), true).timeout
	if token != _token:
		return
	for i in _players.size():
		if _players[i].playing:
			_fade_player(i, SILENT_DB, FADE, true)
	await get_tree().create_timer(AFTER_JINGLE_DELAY, true).timeout
	if token == _token:
		_start_group(group, FADE)

func _start_group(group: String, fade: float) -> void:
	var streams: Array = GROUPS[group]
	var index := randi() % streams.size()
	if streams.size() > 1 and index == _last_pick.get(group, -1):
		index = (index + 1 + randi() % (streams.size() - 1)) % streams.size()
	_last_pick[group] = index
	_start(streams[index], fade, group in RANDOM_START_GROUPS)

func _start(stream: AudioStream, fade: float, random_start: bool) -> void:
	if "loop" in stream:
		stream.loop = true
	var next := 1 - _active
	for i in _players.size():
		if i != next and _players[i].playing:
			_fade_player(i, SILENT_DB, fade, true)
	_active = next
	var player := _players[next]
	if _tweens.has(next):
		_tweens[next].kill()
	music_player = player
	player.stream = stream
	player.volume_db = SILENT_DB
	player.play(randf() * stream.get_length() if random_start else 0.0)
	_fade_player(next, 0.0, fade, false)

func _fade_player(index: int, to_db: float, time: float, stop_at_end: bool) -> void:
	if _tweens.has(index):
		_tweens[index].kill()
	var player := _players[index]
	var tween := create_tween()
	_tweens[index] = tween
	tween.tween_property(player, "volume_db", to_db, time)
	if stop_at_end:
		tween.tween_callback(player.stop)

func _stop_all() -> void:
	for i in _players.size():
		if _tweens.has(i):
			_tweens[i].kill()
		_players[i].stop()
		_players[i].volume_db = 0.0

func _on_game_started():
	stop_music()
