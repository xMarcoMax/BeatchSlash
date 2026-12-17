class_name IntroSequence
extends Node
## Scenetta introduttiva della partita: la coppia arriva alla postazione rossa, il ragazzo si sdraia,
## la protagonista si mette la crema e manda via le nemiche che si avvicinano; poi la camera mostra la zona B
## e torna all'inquadratura di gioco. Muove i personaggi direttamente (Global.intro_sequence ferma le loro logiche).

signal finished
# La transizione dal nero al gioco comincia: il livello fa partire il jingle e la prima ondata
signal gameplay_start

const INTRO_SPEED := 320.0
const WALK_CYCLE := 0.8
const CAMERA_ZOOM_START := 0.6
const CAMERA_ZOOM_ZONE_A := 0.7
const CAMERA_ZOOM_ZONE_B := 0.6
const CAMERA_ZOOM_FOLLOW_BOY := 0.56 # abbastanza largo da non mostrare gli ombrelloni a destra (x>1470) quando il ragazzo è a 408
const CAMERA_ZOOM_GAME := 0.4
const CAMERA_GAME_POS := Vector2(408, 287)
# Dove sta la protagonista rispetto alla nemica quando la manda via (sopra a sinistra, mai addosso al ragazzo)
const SHOO_OFFSET := Vector2(-60, -110)
# Ai piedi del ragazzo (lato opposto alla testa, oltre il telo), girata verso di lui, quando lo rimprovera e gli indica il centro della mappa
const BOY_SIDE_OFFSET := Vector2(-150, 0)
const TO_CENTER := Vector2(1.0, -0.3)
const FOLLOW_RATE := 3.0       # velocità con cui la camera raggiunge il punto seguito (1/s)
const FOLLOW_RAMP := 1.0       # secondi per arrivare alla velocità piena
const FOLLOW_ZOOM_SPEED := 0.15
const FOLLOW_RIGHT_LIMIT := 1250.0
const MAP_RECT := Rect2(-1576, -1057, 3968, 2688)
# Bordo sinistro massimo della telecamera nella scenetta (poco a sinistra del bordo sinistro dell'inquadratura di gioco)
const CAMERA_LEFT_LIMIT := -1070.0
const ZONE_A_CENTER := Vector2(-440, 600)
const ZONE_B_CENTER := Vector2(1470, 580)
const BOY_LIE_POS := Vector2(-300, 665)
const GIRL_SPOT := Vector2(-220, 520)
const COUPLE_START_BOY := Vector2(-440, 90)
const COUPLE_START_GIRL := Vector2(-360, 60)
const FADE_TIME := 0.65
const BEAT := 0.5
const SKIP_TEXT := "intro_skip"
const ADAPTIVE_BOARD := preload("res://Scripts/menu_adaptive_board.gd")
const FONT := preload("res://Assets/Fonts/LuckiestGuy-Regular.ttf")
const SIGN_EXCLAMATION := preload("res://Assets/Effects/Signs/sign_exclamation.png")
const SIGN_QUESTION := preload("res://Assets/Effects/Signs/sign_question.png")
const SIGN_SCALE := 5.0
const ENEMY_SCENE := preload("res://Characters/enemy.tscn")

var level
var player
var boy
var camera
var hud
var pathfinder

var _walks := {}
var _cinematic_enemies: Array = []
var _zone_b: Array = []
var _watch = null
var _signs: Array = []
var _follow_time := 0.0
var _ball: AnimatedSprite2D
var _leaving := {}
var _follow_bodies: Array = []
var _follow_zoom := CAMERA_ZOOM_START
var _camera_zoom := CAMERA_ZOOM_START
var _loop_anims := {}
var _band_offsets := {}
var _bands_hidden := false
var _cancelled := false
var _skipping := false
var _finished := false
var _fade_layer: CanvasLayer
var _fade_rect: ColorRect
var _skip_layer: CanvasLayer
var _skip_button: Button

func play(level_node, player_body, boy_body, camera_node, hud_node, pathfinder_node) -> void:
	level = level_node
	player = player_body
	boy = boy_body
	camera = camera_node
	hud = hud_node
	pathfinder = pathfinder_node
	# Il livello è già fermo (Global.intro_sequence) prima che la scena compaia: niente lampo di gameplay
	player.stop_acting()
	player.velocity = Vector2.ZERO
	player.animations.speed_scale = 1.0
	boy.scripted = true
	boy.animations.speed_scale = 1.0
	_camera_zoom = CAMERA_ZOOM_START
	_set_camera(Vector2(-420, 150), CAMERA_ZOOM_START)
	boy.global_position = COUPLE_START_BOY
	player.global_position = COUPLE_START_GIRL
	_face(boy, Vector2.DOWN)
	_face(player, Vector2.DOWN)
	_hide_bands()
	_create_overlays()
	_spawn_zone_b()
	_run()

func _create_overlays() -> void:
	_fade_layer = CanvasLayer.new()
	_fade_layer.layer = 20
	add_child(_fade_layer)
	_fade_rect = ColorRect.new()
	_fade_rect.color = Color.BLACK
	_fade_rect.modulate.a = 1.0
	_fade_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_fade_layer.add_child(_fade_rect)
	_fade_rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	_skip_layer = CanvasLayer.new()
	_skip_layer.layer = 10
	add_child(_skip_layer)
	# Tavola adattabile: i chiodi sono sprite separati, mai deformati dalla dimensione; sopra c'è un pulsante trasparente
	var board := PanelContainer.new()
	board.set_script(ADAPTIVE_BOARD)
	board.custom_minimum_size = Vector2(224, 67)
	_skip_layer.add_child(board)
	board.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	board.offset_left = -244.0
	board.offset_top = -87.0
	board.offset_right = -20.0
	board.offset_bottom = -20.0
	board.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	board.grow_vertical = Control.GROW_DIRECTION_BEGIN
	var label := Label.new()
	label.text = SKIP_TEXT
	label.add_theme_font_override("font", FONT)
	label.add_theme_font_size_override("font_size", 27)
	label.add_theme_color_override("font_color", Color(0.98, 0.84, 0.55))
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	# Il font ha molto spazio sopra le lettere: il testo va abbassato per risultare centrato nella tavola
	var slot := Control.new()
	slot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	board.add_child(slot)
	slot.add_child(label)
	label.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	label.offset_top = 7.0
	label.offset_bottom = 7.0
	_skip_button = Button.new()
	_skip_button.flat = true
	_skip_button.focus_mode = Control.FOCUS_NONE
	_skip_button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	_skip_button.pressed.connect(_on_skip_pressed)
	_skip_button.mouse_entered.connect(func(): board.modulate = Color(1.15, 1.1, 1.0))
	_skip_button.mouse_exited.connect(func(): board.modulate = Color.WHITE)
	board.add_child(_skip_button)

# Bande HUD fuori schermo durante l'intro; le posizioni originali sono salvate per il rientro
func _hide_bands() -> void:
	_bands_hidden = true
	for band in [hud.top_band, hud.bottom_band]:
		_band_offsets[band] = Vector2(band.offset_top, band.offset_bottom)
	hud.top_band.offset_top = -hud.top_band.size.y - 8.0
	hud.top_band.offset_bottom = -8.0
	var h := get_viewport().get_visible_rect().size.y
	hud.bottom_band.offset_top = h + 8.0
	hud.bottom_band.offset_bottom = h + hud.bottom_band.size.y + 8.0

func _restore_bands() -> void:
	if not _bands_hidden:
		return
	_bands_hidden = false
	var tween := create_tween().set_parallel(true)
	for band in _band_offsets:
		var offsets: Vector2 = _band_offsets[band]
		tween.tween_property(band, "offset_top", offsets.x, 0.5).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		tween.tween_property(band, "offset_bottom", offsets.y, 0.5).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)

func _run() -> void:
	# La camminata parte subito, già sotto la dissolvenza dal nero; se la griglia non è pronta si va diretti
	_walk(boy, BOY_LIE_POS, INTRO_SPEED, "walk", false, Vector2.RIGHT)
	_walk(player, GIRL_SPOT, INTRO_SPEED, "walk", false, BOY_LIE_POS - GIRL_SPOT)
	_follow_bodies = [boy, player]
	_follow_zoom = CAMERA_ZOOM_START
	_fade_in()
	_music(MusicManager.INTRO_CALM, MusicManager.FADE)
	while _walks.has(boy) or _walks.has(player):
		await get_tree().physics_frame
		if _cancelled:
			return
	_follow_bodies.clear()
	_face(boy, Vector2.RIGHT)
	_face(player, BOY_LIE_POS - GIRL_SPOT)

	_play(boy, "rest_stretch_down")
	if not await _camera_move(ZONE_A_CENTER, CAMERA_ZOOM_ZONE_A, 0.8):
		return
	if not await _wait_anim(boy, "rest_stretch_down"):
		return
	# Lui si è preso il sole sul telo: solo ora lei si volta a sinistra e si spalma la crema
	_play(boy, "rest_look_down")
	_cream()
	if not await _wait(BEAT):
		return

	# Le nemiche arrivano dal bordo destro appena lo zoom sulla zona A è finito
	await _base_sequence()
	if _cancelled:
		return
	await _three_sequence()
	if _cancelled:
		return
	await _zone_b_sequence()
	if _cancelled:
		return
	await _final_sequence()

func _base_sequence() -> void:
	var view := _view_rect()
	var base = _spawn_enemy("base", Vector2(view.end.x + 80.0, boy.global_position.y + 20.0))
	_walk(base, boy.global_position + Vector2(130, 0), INTRO_SPEED, "walk", true, Vector2.LEFT)
	if not await _wait_walk(base):
		return
	_face(base, Vector2.LEFT)
	_play(base, "blush_left")
	_music(MusicManager.INTRO_TENSION)
	if not await _wait(BEAT):
		return
	_play(boy, "glance_right")
	_sign("!", boy.global_position + Vector2(0, -150))
	if not await _wait(BEAT):
		return
	_surprise()
	if not await _wait(0.9):
		return
	_walk(player, base.global_position + SHOO_OFFSET, INTRO_SPEED, "walk", true, -SHOO_OFFSET)
	if not await _wait_walk(player):
		return
	_shoo(base)
	if not await _wait(0.5):
		return
	_leave(base)
	if not await _wait_removed(base):
		return
	_music(MusicManager.INTRO_CALM)
	_walk(player, GIRL_SPOT, INTRO_SPEED, "walk", true, Vector2.LEFT)
	if not await _wait_walk(player):
		return
	_cream()
	_play(boy, "rest_look_down")
	if not await _wait(1.0):
		return

func _three_sequence() -> void:
	var view := _view_rect()
	var ids := ["heavy", "fast", "influencer"]
	var offsets := [Vector2(150, -80), Vector2(170, 0), Vector2(150, 80)]
	var enemies := []
	for i in 3:
		var enemy = _spawn_enemy(ids[i], Vector2(view.end.x + 80.0 + i * 60.0, boy.global_position.y + offsets[i].y))
		enemies.append(enemy)
		_walk(enemy, boy.global_position + offsets[i], INTRO_SPEED, "walk", true, Vector2.LEFT)
	for enemy in enemies:
		if not await _wait_walk(enemy):
			return
	for enemy in enemies:
		_face(enemy, Vector2.LEFT)
		_play(enemy, "blush_left")
	_music(MusicManager.INTRO_TENSION)
	if not await _wait(BEAT):
		return
	_play(boy, "glance_right")
	_sign("!", boy.global_position + Vector2(0, -150))
	if not await _wait(BEAT):
		return
	_surprise()
	if not await _wait(0.9):
		return
	var mid := Vector2.ZERO
	for enemy in enemies:
		mid += enemy.global_position
	mid /= 3.0
	_walk(player, mid + SHOO_OFFSET, INTRO_SPEED, "walk", true, -SHOO_OFFSET)
	if not await _wait_walk(player):
		return
	for enemy in enemies:
		_shoo(enemy)
		if not await _wait(0.45):
			return
		_leave(enemy)
		if not await _wait(0.55):
			return
	for enemy in enemies:
		if not await _wait_removed(enemy):
			return
	_music(MusicManager.INTRO_PREP, MusicManager.SLOW_FADE)
	# Lei si mette a sinistra del ragazzo, girata verso di lui: rimprovero col dito, poi gli indica dove andare
	_walk(player, boy.global_position + BOY_SIDE_OFFSET, INTRO_SPEED, "walk", true, Vector2.RIGHT)
	if not await _wait_walk(player):
		return
	# Lui si volta verso di lei (è alla sua sinistra) e la guarda mentre lo rimprovera
	_play(boy, "glance_left")
	_loop_anims.erase(player)
	player.last_animation = "right"
	_play(player, "victory_scold_right")
	if not await _wait(2.0):
		return
	_point(TO_CENTER)
	if not await _wait(0.6):
		return
	# Lui fa ok con il braccio teso (segnaposto: `hand_ready_left`), poi va nella direzione indicata
	_play(boy, "hand_ready_left", true)
	if not await _wait(1.2):
		return
	# Il ragazzo va al centro mentre lei lo guarda
	_follow_bodies = [boy]
	_follow_zoom = CAMERA_ZOOM_FOLLOW_BOY
	_watch = boy
	_walk(boy, CAMERA_GAME_POS, INTRO_SPEED, "walk", false, Vector2.DOWN)
	if not await _wait_walk(boy):
		return
	_watch = null
	_follow_bodies.clear()
	_face(boy, Vector2.DOWN)
	_play(boy, "idle_down")
	if not await _wait(BEAT):
		return
	# Solo ora lei raggiunge il punto di inizio gioco, mentre la camera passa alla zona B
	_walk(player, level.player_home, INTRO_SPEED, "walk", false, Vector2.RIGHT)

# Si spalma la crema di profilo verso sinistra (animazione ciclica)
func _cream() -> void:
	player.last_animation = "left"
	_play(player, "sunscreen_left", true)

# Cambia la clip musicale della scenetta con una dissolvenza brevissima
func _music(stream: AudioStream, fade := MusicManager.QUICK_FADE) -> void:
	if not _cancelled:
		MusicManager.play(stream, fade)

# La protagonista fa cenno a una nemica di andarsene, girata verso di lei
func _shoo(enemy) -> void:
	_gesture("shoo_", enemy.global_position - player.global_position)

func _point(direction: Vector2) -> void:
	_gesture("point_", direction)

# Gesto della protagonista nella direzione data (animazioni `<gesto>_<direzione>`)
func _gesture(prefix: String, direction: Vector2) -> void:
	var dir_name: String = Formulas.direction_name(direction)
	_loop_anims.erase(player)
	player.last_animation = dir_name
	player.animations.speed_scale = 1.0
	player.animations.play(prefix + dir_name)

# Sorpresa: si volta verso la scena (verso di noi) con le braccia alzate e il punto interrogativo
func _surprise() -> void:
	_gesture("surprise_", Vector2.DOWN)
	_sign("?", player.global_position + Vector2(0, -150))
	Sfx.play(Sfx.INTRO_ALERT)

# Le nemiche della zona B sono già sul posto, fuori dall'inquadratura, prima che la camera vi arrivi
func _spawn_zone_b() -> void:
	_zone_b = [
		_spawn_enemy("surfer", Vector2(1490, 480)),
		_spawn_enemy("milf", Vector2(1552, 627)),
		_spawn_enemy("lifeguard_melee", Vector2(1505, 775)),
		_spawn_enemy("boss_melee", Vector2(1392, 627)),
	]
	for enemy in _zone_b.slice(0, 3):
		_play(enemy, "blush_left", true)

func _zone_b_sequence() -> void:
	if not await _camera_move(ZONE_B_CENTER, CAMERA_ZOOM_ZONE_B, 1.2):
		return
	var surf = _zone_b[0]
	var milf = _zone_b[1]
	var lifeguard = _zone_b[2]
	var boss = _zone_b[3]
	if not await _wait(BEAT):
		return
	_play(boss, "react_left")
	if not await _wait_anim(boss, "react_left"):
		return
	if not await _wait(BEAT):
		return
	var group := [surf, milf, lifeguard, boss]
	for enemy in group:
		_leave(enemy)
		if not await _wait(0.25):
			return
	# La camera torna verso la protagonista mezzo secondo dopo che il gruppo ha iniziato ad allontanarsi
	if not await _wait(BEAT):
		return

func _final_sequence() -> void:
	if _walks.has(player):
		if not await _wait_walk(player):
			return
	_face(player, Vector2.RIGHT)
	if not await _camera_move(level.player_home, 0.6, 0.8):
		return
	if not await _wait(BEAT):
		return
	if not await _sand_toss():
		return
	# Posizione iniziale di gioco: lei a destra, la camera torna all'inquadratura della partita
	_face(player, Vector2.RIGHT)
	if not await _camera_move(CAMERA_GAME_POS, CAMERA_ZOOM_GAME, 0.8):
		return
	_face(player, Vector2.RIGHT)
	_face(boy, Vector2.DOWN)
	_play(boy, "idle_down")
	# La camera è in posizione di gioco: jingle e prima ondata partono qui
	gameplay_start.emit()
	_finish(false)

# Si volta verso il basso (verso di noi), lancia una palla di sabbia in aria, la riprende e la lancia verso sud.
# Il gesto è `sand_toss_down` (10 fps): rilascio in aria al fotogramma 5, ripresa al 10, lancio al 15. La palla non è nel disegno:
# la mostra il gioco e segue la mano fotogramma per fotogramma (TOSS_HAND, calcolata in Blender dalla posa).
const TOSS_RELEASE := 5.0
const TOSS_CATCH := 10.0
const TOSS_THROW := 15
const TOSS_APEX := 110.0
# Posizione della mano destra per ogni fotogramma di `sand_toss_down`, in pixel del disegno dal centro della cella (x a destra, y in basso)
const TOSS_HAND: Array[Vector2] = [
	Vector2(-9.5, 2.8), Vector2(-9.8, 2.7), Vector2(-12.7, 0.5), Vector2(-13.6, -5.5), Vector2(-11.9, -9.6), Vector2(-10.6, -11.7),
	Vector2(-10.3, -12), Vector2(-10.8, -11), Vector2(-12.1, -7.4), Vector2(-11.3, -1.7), Vector2(-8.2, 1.8), Vector2(-8.3, 3.9),
	Vector2(-8.5, -5.8), Vector2(2.5, -12.5), Vector2(2.5, -8.2), Vector2(4.2, -5), Vector2(2.9, 2), Vector2(-1.8, 5.6),
	Vector2(-7, 4.4), Vector2(-7.1, 4)]

# Mano della protagonista (mondo) al fotogramma frazionario f dell'animazione corrente
func _hand_at(f: float) -> Vector2:
	var sprite: AnimatedSprite2D = player.animations
	var i := clampi(int(floorf(f)), 0, TOSS_HAND.size() - 1)
	var j := mini(i + 1, TOSS_HAND.size() - 1)
	var pixel: Vector2 = TOSS_HAND[i].lerp(TOSS_HAND[j], clampf(f - i, 0.0, 1.0))
	return sprite.global_position + (sprite.offset + pixel) * sprite.global_scale

func _sand_toss() -> bool:
	_face(player, Vector2.DOWN)
	if not await _wait(0.4):
		return false
	_ball = _make_ball()
	_ball.visible = false     # compare solo quando è già sulla mano
	player.last_animation = "down"
	_play(player, "sand_toss_down")
	var release_pos := Vector2.ZERO
	var catch_pos := Vector2.ZERO
	var thrown := false
	while player.animations.animation == "sand_toss_down" and player.animations.is_playing():
		await get_tree().process_frame
		if _cancelled:
			return false
		var f: float = float(player.animations.frame) + player.animations.frame_progress
		_ball.visible = true
		if f < TOSS_RELEASE or (f >= TOSS_CATCH and f < TOSS_THROW):
			_ball.global_position = _hand_at(f)
		elif f < TOSS_CATCH:
			# In aria: dalla mano del rilascio a quella della ripresa lungo un arco
			if release_pos == Vector2.ZERO:
				release_pos = _hand_at(TOSS_RELEASE)
				catch_pos = _hand_at(TOSS_CATCH)
				Sfx.play(Sfx.INTRO_TOSS_UP)
			var u := (f - TOSS_RELEASE) / (TOSS_CATCH - TOSS_RELEASE)
			_ball.global_position = release_pos.lerp(catch_pos, u) + Vector2(0, -TOSS_APEX * 4.0 * u * (1.0 - u))
		elif not thrown:
			thrown = true
			Sfx.play(Sfx.SAND_THROW)
			var out := _ball.create_tween()
			out.tween_property(_ball, "global_position", _ball.global_position + Vector2(0, 700), 0.8).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
			out.tween_property(_ball, "modulate:a", 0.0, 0.2)
	if not thrown and is_instance_valid(_ball):
		thrown = true
		Sfx.play(Sfx.SAND_THROW)
		var late := _ball.create_tween()
		late.tween_property(_ball, "global_position", _ball.global_position + Vector2(0, 700), 0.8).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	if not await _wait(1.0):
		return false
	if is_instance_valid(_ball):
		_ball.queue_free()
	_ball = null
	return true

# Sprite della palla di sabbia presa dal proiettile del gioco (solo immagine, nessuna fisica)
func _make_ball() -> AnimatedSprite2D:
	var proto = player.ball.instantiate()
	var source: AnimatedSprite2D = proto.get_node("AnimatedSprite2D")
	var ball := AnimatedSprite2D.new()
	ball.sprite_frames = source.sprite_frames
	ball.scale = source.scale
	ball.z_index = 50
	proto.free()
	level.add_child(ball)
	ball.play(&"flight")
	return ball

func _finish(_skipped: bool) -> void:
	if _finished:
		return
	_finished = true
	_cancelled = true
	_walks.clear()
	_follow_bodies.clear()
	_loop_anims.clear()
	_remove_cinematic_enemies()
	if is_instance_valid(_ball):
		_ball.queue_free()
	for sign_sprite in _signs:
		if is_instance_valid(sign_sprite):
			sign_sprite.queue_free()
	_signs.clear()
	if _skip_layer:
		_skip_layer.visible = false
	_restore_bands()
	player.global_position = level.player_home
	player.velocity = Vector2.ZERO
	player.last_animation = "right"
	player.animations.speed_scale = 1.0
	player.animations.play("idle_right")
	boy.global_position = CAMERA_GAME_POS
	boy.scripted = false
	boy.animations.speed_scale = 1.0
	boy.animations.play("idle_down")
	boy.look = "down"
	camera.global_position = CAMERA_GAME_POS
	camera.zoom = Vector2(CAMERA_ZOOM_GAME, CAMERA_ZOOM_GAME)
	# Il salto annuncia l'inizio del gioco quando parte la dissolvenza dal nero
	if _skipped:
		gameplay_start.emit()
	finished.emit()

# Esc ha la stessa funzione del pulsante Salta
func _input(event: InputEvent) -> void:
	if event.is_action_pressed("esc") and not _skipping and not _finished:
		get_viewport().set_input_as_handled()
		_on_skip_pressed()

func _on_skip_pressed() -> void:
	if _skipping or _finished:
		return
	_skipping = true
	var start := _fade_rect.modulate.a
	var t := 0.0
	while t < FADE_TIME:
		await get_tree().process_frame
		t += get_process_delta_time()
		_fade_rect.modulate.a = lerpf(start, 1.0, clampf(t / FADE_TIME, 0.0, 1.0))
	_fade_rect.modulate.a = 1.0
	if not _finished:
		_finish(true)
	t = 0.0
	while t < FADE_TIME:
		await get_tree().process_frame
		t += get_process_delta_time()
		_fade_rect.modulate.a = 1.0 - clampf(t / FADE_TIME, 0.0, 1.0)
	_fade_rect.modulate.a = 0.0

func _fade_in() -> void:
	var t := 0.0
	while t < FADE_TIME:
		await get_tree().process_frame
		if _skipping or _cancelled:
			return
		t += get_process_delta_time()
		_fade_rect.modulate.a = 1.0 - clampf(t / FADE_TIME, 0.0, 1.0)
	if not _skipping and not _cancelled:
		_fade_rect.modulate.a = 0.0

func _physics_process(delta: float) -> void:
	if _cancelled:
		return
	for body in _walks.keys():
		_step_walk(body, delta)
	for body in _loop_anims.keys():
		if is_instance_valid(body) and body.animations.animation == _loop_anims[body] and not body.animations.is_playing():
			body.animations.play(_loop_anims[body])
	if not _follow_bodies.is_empty():
		var mid := Vector2.ZERO
		var count := 0
		for body in _follow_bodies:
			if is_instance_valid(body):
				mid += body.global_position
				count += 1
		if count > 0:
			mid /= count
			_camera_zoom = move_toward(_camera_zoom, _follow_zoom, delta * FOLLOW_ZOOM_SPEED)
			# La zona B (tavole, teli, ombrelloni) non deve entrare nell'inquadratura mentre la camera segue
			mid.x = minf(mid.x, FOLLOW_RIGHT_LIMIT - get_viewport().get_visible_rect().size.x / (2.0 * _camera_zoom))
			# La camera insegue il punto con una rampa in partenza: niente scatto quando comincia a seguire
			_follow_time += delta
			var k := 1.0 - exp(-delta * FOLLOW_RATE * _ease(_follow_time / FOLLOW_RAMP))
			_set_camera(camera.global_position.lerp(mid, k), _camera_zoom)
	else:
		_follow_time = 0.0
	if is_instance_valid(_watch) and not _walks.has(player):
		var look_at: String = Formulas.direction_name(_watch.global_position - player.global_position)
		if look_at != player.last_animation or player.animations.animation != "idle_" + look_at:
			_face(player, _watch.global_position - player.global_position)
	var view := _view_rect()
	for enemy in _cinematic_enemies.duplicate():
		if not is_instance_valid(enemy):
			_cinematic_enemies.erase(enemy)
			_leaving.erase(enemy)
			continue
		if _leaving.get(enemy, false) and enemy.global_position.x - _half_width(enemy) > view.end.x:
			_walks.erase(enemy)
			_leaving.erase(enemy)
			_cinematic_enemies.erase(enemy)
			enemy.queue_free()

func _ease(x: float) -> float:
	x = clampf(x, 0.0, 1.0)
	return x * x * (3.0 - 2.0 * x)

# Metà larghezza (in mondo) dell'immagine corrente: la nemica sparisce solo quando anche l'ultimo pixel è fuori inquadratura
func _half_width(enemy) -> float:
	var sprite: AnimatedSprite2D = enemy.animations
	if sprite.sprite_frames == null or not sprite.sprite_frames.has_animation(sprite.animation):
		return 150.0
	var texture: Texture2D = sprite.sprite_frames.get_frame_texture(sprite.animation, sprite.frame)
	if texture == null:
		return 150.0
	return texture.get_size().x * absf(sprite.global_scale.x) * 0.5 + absf(sprite.offset.x * sprite.global_scale.x)

func _step_walk(body, delta: float) -> void:
	var walk: Dictionary = _walks[body]
	var points: PackedVector2Array = walk.points
	var budget: float = walk.speed * delta
	while budget > 0.0 and walk.index < points.size():
		var target: Vector2 = points[walk.index]
		var distance: float = body.global_position.distance_to(target)
		if distance <= budget:
			body.global_position = target
			budget -= distance
			walk.index += 1
		else:
			_move_toward(body, target, budget, walk.anim)
			budget = 0.0
	if walk.index >= points.size():
		_walks.erase(body)
		body.animations.speed_scale = 1.0
		var end_facing: Vector2 = walk.end_facing
		var direction := end_facing
		if direction.is_zero_approx():
			direction = (points[points.size() - 1] - points[maxi(points.size() - 2, 0)]) if points.size() > 1 else Vector2.DOWN
		if body == player:
			player.last_animation = Formulas.direction_name(direction)
		_face(body, direction)

func _move_toward(body, target: Vector2, step: float, anim: String) -> void:
	var direction: Vector2 = target - body.global_position
	body.global_position = body.global_position.move_toward(target, step)
	if not direction.is_zero_approx():
		_loop_anims.erase(body)
		var walk_anim := anim + "_" + Formulas.direction_name(direction)
		body.animations.speed_scale = _walk_scale(body, walk_anim)
		body.animations.play(walk_anim)

# Passo delle gambe uguale per tutti: ogni camminata dura WALK_CYCLE secondi, qualunque sia il suo FPS scritto
func _walk_scale(body, anim: String) -> float:
	var frames: SpriteFrames = body.animations.sprite_frames
	if frames == null or not frames.has_animation(anim):
		return 1.0
	var fps: float = frames.get_animation_speed(anim)
	var count: int = frames.get_frame_count(anim)
	if fps <= 0.0 or count <= 0:
		return 1.0
	return (count / fps) / WALK_CYCLE

func _walk(body, to: Vector2, speed: float, anim: String = "walk", direct: bool = false, end_facing: Vector2 = Vector2.ZERO) -> void:
	var points := PackedVector2Array()
	if not direct and pathfinder != null and pathfinder.built:
		points = pathfinder.find_path(body.global_position, to, PackedVector2Array())
	if points.is_empty() or points[points.size() - 1].distance_to(to) > 4.0:
		points.append(to)
	_walks[body] = {"points": points, "index": 0, "speed": speed, "anim": anim, "end_facing": end_facing}

func _wait_walk(body) -> bool:
	while _walks.has(body):
		await get_tree().physics_frame
		if _cancelled:
			return false
	return true

func _wait(seconds: float) -> bool:
	var t := 0.0
	while t < seconds:
		await get_tree().process_frame
		if _cancelled:
			return false
		t += get_process_delta_time()
	return true

func _wait_anim(body, anim: String) -> bool:
	while is_instance_valid(body) and body.animations.animation == anim and body.animations.is_playing():
		await get_tree().process_frame
		if _cancelled:
			return false
	return true

func _wait_removed(enemy) -> bool:
	while is_instance_valid(enemy):
		await get_tree().physics_frame
		if _cancelled:
			return false
	return true

func _camera_move(to: Vector2, zoom: float, duration: float) -> bool:
	var from_pos: Vector2 = camera.global_position
	var from_zoom: float = camera.zoom.x
	var t := 0.0
	while t < duration:
		await get_tree().process_frame
		if _cancelled:
			return false
		t += get_process_delta_time()
		var k := clampf(t / duration, 0.0, 1.0)
		var eased := k * k * (3.0 - 2.0 * k)
		_camera_zoom = lerpf(from_zoom, zoom, eased)
		_set_camera(from_pos.lerp(to, eased), _camera_zoom)
	_camera_zoom = zoom
	_set_camera(to, zoom)
	return true

func _set_camera(pos: Vector2, zoom: float) -> void:
	var view_size := get_viewport().get_visible_rect().size
	var half := view_size / (2.0 * zoom)
	var min_pos := MAP_RECT.position + half
	min_pos.x = maxf(min_pos.x, CAMERA_LEFT_LIMIT + half.x)
	var max_pos := MAP_RECT.end - half
	camera.global_position = pos.clamp(min_pos, max_pos)
	camera.zoom = Vector2(zoom, zoom)

func _view_rect() -> Rect2:
	var view_size := get_viewport().get_visible_rect().size
	var half: Vector2 = view_size / (2.0 * camera.zoom.x)
	return Rect2(camera.global_position - half, half * 2.0)

func _spawn_enemy(id: String, pos: Vector2):
	var enemy_class: Dictionary = EnemyClasses.by_id(id)
	var enemy = ENEMY_SCENE.instantiate()
	enemy.enemy_class = enemy_class
	# Sempre i colori originali della classe, mai casuali
	var atlas: Dictionary = EnemyClasses.atlas_look(enemy_class)
	enemy.look = EnemyPalette.original() if atlas.is_empty() else atlas
	enemy.position = level.to_local(pos)
	level.add_child(enemy)
	enemy.global_position = pos
	enemy.scripted = true
	enemy.hp = 1
	enemy.progress_bar.hide()
	enemy.health.hide()
	enemy.collision_layer = 0
	enemy.collision_mask = 0
	enemy.get_node("CollisionShape2D").set_deferred("disabled", true)
	var hurtbox = enemy.get_node_or_null("Hurtbox")
	if hurtbox:
		hurtbox.monitoring = false
		hurtbox.monitorable = false
		hurtbox.get_node("CollisionShape2D").set_deferred("disabled", true)
	if enemy_class.frames != "":
		enemy.animations.sprite_frames = load(enemy_class.frames)
	EnemyPalette.apply(enemy.hit_material, enemy.look, EnemyClasses.atlas_look(enemy_class))
	enemy.animations.speed_scale = 1.0
	_cinematic_enemies.append(enemy)
	_face(enemy, Vector2.LEFT)
	return enemy

func _remove_cinematic_enemies() -> void:
	for enemy in _cinematic_enemies:
		if is_instance_valid(enemy):
			enemy.queue_free()
	_cinematic_enemies.clear()
	_leaving.clear()

func _leave(enemy) -> void:
	_leaving[enemy] = true
	# Meta oltre il bordo destro della mappa: anche se la camera si sposta, la nemica esce e viene rimossa
	var exit_x := maxf(_view_rect().end.x, MAP_RECT.end.x) + 300.0
	_walk(enemy, Vector2(exit_x, enemy.global_position.y), INTRO_SPEED, "walk", true, Vector2.RIGHT)

func _play(body, anim: String, loop: bool = false) -> void:
	_loop_anims.erase(body)
	if loop:
		_loop_anims[body] = anim
	body.animations.speed_scale = 1.0
	body.animations.play(anim)

func _face(body, direction: Vector2) -> void:
	if direction.is_zero_approx():
		return
	_loop_anims.erase(body)
	if body == player:
		player.last_animation = Formulas.direction_name(direction)
	body.animations.speed_scale = 1.0
	body.animations.play("idle_" + Formulas.direction_name(direction))

# Segno di sorpresa ("!" o "?") sopra un personaggio: sprite pixel art che compare con un piccolo rimbalzo, sale e svanisce
func _sign(text: String, at: Vector2) -> void:
	var sign_sprite := Sprite2D.new()
	sign_sprite.texture = SIGN_EXCLAMATION if text == "!" else SIGN_QUESTION
	sign_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	sign_sprite.z_index = 60
	level.add_child(sign_sprite)
	_signs.append(sign_sprite)
	sign_sprite.global_position = at
	sign_sprite.scale = Vector2.ZERO
	var tween := sign_sprite.create_tween()
	tween.tween_property(sign_sprite, "scale", Vector2.ONE * SIGN_SCALE * 1.25, 0.12).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tween.tween_property(sign_sprite, "scale", Vector2.ONE * SIGN_SCALE, 0.08)
	tween.set_parallel(true)
	tween.tween_property(sign_sprite, "position:y", sign_sprite.position.y - 40.0, 0.9).set_ease(Tween.EASE_OUT)
	tween.tween_property(sign_sprite, "modulate:a", 0.0, 0.4).set_delay(0.5)
	tween.chain().tween_callback(sign_sprite.queue_free)
