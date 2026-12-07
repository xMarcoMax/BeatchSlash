extends Node

# Crescita per ondata, con n = ondata - 1 (l'ondata 1 vale esattamente la base). Valori da ritoccare dopo le prove.
# Ultima ondata: finita questa, la partita si vince
const FINAL_WAVE = 30
const ENEMIES_PER_WAVE = 0.8    # nemiche in più a ogni ondata (lineare, senza tetto)
const HEALTH_LINEAR = 0.06      # salute: crescita lineare
const HEALTH_QUADRATIC = 0.003  # salute: termine che accelera la crescita nelle ondate avanzate
const DAMAGE_LINEAR = 0.05      # danno: cresce più piano della salute

func enemy_speed_multiplier(wave: int, enemy_class: Dictionary) -> float:
	if enemy_class.boss > 0:
		return 1.0
	var end_wave := 15 if enemy_class.id == "base" else (FINAL_WAVE if enemy_class.min_wave >= 16 else 22)
	return 1.0 + 0.5 * clampf(float(wave - enemy_class.min_wave) / float(end_wave - enemy_class.min_wave), 0.0, 1.0)

func calculate(type, wave_real, base):
	var n = wave_real - 1
	match type:
		"enemies":
			return base + floori(ENEMIES_PER_WAVE * n)
		"health":
			return ceili(base * (1.0 + HEALTH_LINEAR * n + HEALTH_QUADRATIC * n * n))
		"damage":
			return ceili(base * (1.0 + DAMAGE_LINEAR * n))
	push_error("Formulas.calculate: tipo sconosciuto '%s'" % type)
	return base

# Intervallo tra due nascite nelle ondate con tante nemiche (secondi): 1,5 fino all'ondata 4, 1,0 all'ondata 8, 0,8 dalla 20 in poi
const SPAWN_INTERVAL_START = 1.5
const SPAWN_INTERVAL_MID = 1.0
const SPAWN_INTERVAL_END = 0.8

func spawn_interval(wave_real) -> float:
	if wave_real <= 8:
		return lerpf(SPAWN_INTERVAL_START, SPAWN_INTERVAL_MID, clampf((wave_real - 4) / 4.0, 0.0, 1.0))
	return lerpf(SPAWN_INTERVAL_MID, SPAWN_INTERVAL_END, clampf((wave_real - 8) / 12.0, 0.0, 1.0))

# Nemiche vive insieme in campo al massimo: raggiunto il limite non ne nascono altre finché una non cade. Parte da MAX_ALIVE_BASE e
# sale di 1 ogni MAX_ALIVE_EVERY ondate, fino a MAX_ALIVE_CAP. Le boss non contano: sono in più rispetto al limite.
const MAX_ALIVE_BASE = 6
const MAX_ALIVE_EVERY = 4
const MAX_ALIVE_CAP = 12

func max_alive(wave_real) -> int:
	return mini(MAX_ALIVE_BASE + floori(wave_real / float(MAX_ALIVE_EVERY)), MAX_ALIVE_CAP)

# 8 direzioni degli sprite: diagonale se l'asse minore supera tan(22.5°) di quello maggiore.
func direction_name(v: Vector2) -> String:
	var horizontal = "left" if v.x < 0 else "right"
	var vertical = "up" if v.y < 0 else "down"
	var ax = absf(v.x)
	var ay = absf(v.y)
	if minf(ax, ay) > 0.414 * maxf(ax, ay):
		return vertical + "_" + horizontal
	return horizontal if ax > ay else vertical

const DIRECTIONS = ["up", "down", "left", "right", "up_left", "up_right", "down_left", "down_right"]

# Plays "<group>_<direction>"; if another direction of the same group is already playing, the new one carries on from the same frame
# instead of restarting (a turn must not replay a one-shot animation from the start). Every direction of a group has the same frames.
func play_turning(sprite: AnimatedSprite2D, group: String, direction: String):
	var anim = group + "_" + direction
	var turning = sprite.animation != anim and sprite.animation.begins_with(group + "_") and sprite.animation.trim_prefix(group + "_") in DIRECTIONS
	var frame = sprite.frame
	var progress = sprite.frame_progress
	sprite.play(anim)
	if turning:
		sprite.set_frame_and_progress(frame, progress)
