extends Node
## Effetti sonori del gioco, un suono per evento. Si chiama `Sfx.play(Sfx.NOME)`.
## Ogni chiamata crea un AudioStreamPlayer usa e getta: i suoni possono sovrapporsi e restano udibili con il gioco in pausa
## (il pannello di game over mette in pausa l'albero). Il lancio della palla ha il suo player nel Player.

const ENEMY_HIT = preload("res://Assets/Sfx/enemy_hit_randomizer.tres")
const ENEMY_DEFEAT = preload("res://Assets/Sfx/enemy_defeat.wav")
# Colpo critico: il tonfo dell'impatto (più grave), lo schiocco del Telo e il tintinnio del Frullato, mixati; sostituisce ENEMY_HIT
const CRIT_HIT = preload("res://Assets/Sfx/crit_hit.wav")
const WAVE_COMPLETE = preload("res://Assets/Sfx/wave_complete.wav")
const WAVE_START = preload("res://Assets/Sfx/wave_start.wav")
const WAVE_START_BOSS = preload("res://Assets/Sfx/wave_start_boss.wav")
const COUNTDOWN_TICK = preload("res://Assets/Sfx/countdown_tick.wav")
const PURCHASE = preload("res://Assets/Sfx/purchase_randomizer.tres")
const GAME_OVER = preload("res://Assets/Sfx/game_over.wav")
const KISS = preload("res://Assets/Sfx/kiss.wav")
const HEARTS_SPARKLE = preload("res://Assets/Sfx/hearts_sparkle.wav")
const RESTORE_WAVE = preload("res://Assets/Sfx/restore_wave.wav")
const RESTORE_SPARKLE = preload("res://Assets/Sfx/restore_sparkle.wav")
const WHISTLE_BLOW = preload("res://Assets/Sfx/whistle_blow.wav")
const SAND_BUCKET_TOSS = preload("res://Assets/Sfx/sand_bucket_toss.wav")
const TOWEL_SPIN = preload("res://Assets/Sfx/towel_spin.wav")
const TOWEL_SNAP = preload("res://Assets/Sfx/towel_snap.wav")
const BOSS_DEFEAT = preload("res://Assets/Sfx/boss_defeat.wav")
const VICTORY = preload("res://Assets/Sfx/victory.wav")
# Scenetta introduttiva
const INTRO_ALERT = preload("res://Assets/Sfx/intro_alert.wav")
const INTRO_TOSS_UP = preload("res://Assets/Sfx/intro_toss_up.wav")
const SAND_THROW = preload("res://Assets/Sfx/sand_throw_randomizer.tres")

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS

# Lo stesso suono non riparte prima di questo intervallo: un colpo ad area che prende più nemiche insieme farebbe suonare
# lo stesso suono più volte nello stesso istante (volume sommato)
const MIN_REPEAT_MS = 60
var _last_played := {}
# Durante un jingle che deve spiccare (`play_jingle`) gli effetti che partono dopo suonano più piano, così non lo coprono
const JINGLE_DUCK_DB = -12.0
var _duck_until_ms := 0

# `pitch` e `volume_db` permettono una variante dello stesso suono (es. il colpo critico)
func play(stream: AudioStream, pitch := 1.0, volume_db := 0.0) -> void:
	var now := Time.get_ticks_msec()
	if now - _last_played.get(stream, -MIN_REPEAT_MS) < MIN_REPEAT_MS:
		return
	_last_played[stream] = now
	var player := AudioStreamPlayer.new()
	player.stream = stream
	player.bus = &"SFX"
	player.pitch_scale = pitch
	player.volume_db = volume_db
	if now < _duck_until_ms:
		player.volume_db += JINGLE_DUCK_DB
	player.finished.connect(player.queue_free)
	add_child(player)
	player.play()

# Come `play`, ma per la durata del jingle abbassa gli effetti successivi (i colpi dello scontro in corso)
func play_jingle(stream: AudioStream) -> void:
	play(stream)
	_duck_until_ms = Time.get_ticks_msec() + int(stream.get_length() * 1000.0)
