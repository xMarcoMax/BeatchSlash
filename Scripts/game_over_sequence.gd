class_name GameOverSequence
extends Node
## Scenetta di game over: il ragazzo se ne va con la nemica che ha dato l'ultimo colpo.
## La crea il livello quando la fedeltà arriva a zero (Global.game_over_sequence è già vero, quindi nemiche,
## Player, spawn e proiettili sono fermi). Muove ragazzo, nemica e Player e sceglie le loro animazioni;
## emette `finished` FINAL_WAIT secondi dopo che la coppia è uscita dall'inquadratura.

signal finished

const KISS_HEART = preload("res://Assets/Effects/Hearts/kiss_heart.png")
const SMALL_HEART = preload("res://Assets/Effects/Hearts/small_heart.png")

## Sosta della coppia sotto il punto di partenza del ragazzo: lui a sinistra, lei a destra
const STAGE_OFFSET = Vector2(0, 300)
const STAGE_HALF_GAP = 90.0
## La sosta resta a questa distanza dai bordi dell'inquadratura
const STAGE_MARGIN = Vector2(200, 120)
## Passo della coppia rispetto alla `speed` della nemica base, uguale per ogni vincitrice (la sua camminata
## accelera o rallenta in proporzione; quella del ragazzo è disegnata per questo passo)
const COUPLE_PACE = 1.6
## Uscita in diagonale verso il basso a destra, più svelta del passo della coppia
const EXIT_DIRECTION = Vector2(1, 1)
const EXIT_PACE = 1.4
## Dall'inizio del bacio mandato al momento in cui lui si avvicina: bacio, cuoricino, reazione di lei
const KISS_TIME = 2.0
## Frame di `kiss_right` in cui il braccio si distende e parte il cuoricino
const KISS_RELEASE_FRAME = 6
## Frame di `kiss_right` in cui parte lo schiocco del bacio (poco prima del cuoricino)
const KISS_SMACK_FRAME = 4
## Cuoricino: dalla mano di lui al petto di lei (offset dalle origini), durata del volo, ampiezza dell'arco
const HEART_FROM = Vector2(70, -75)
const HEART_TO = Vector2(-10, -70)
const HEART_FLIGHT = 0.5
const HEART_ARC = 40.0
## Due cuoricini piccoli sopra di lei: partono dalla testa e salgono in diagonale sfumando
const SMALL_HEARTS_FROM = Vector2(0, -140)
const SMALL_HEARTS_RISE = Vector2(55, -80)
const SMALL_HEARTS_LIFETIME = 0.9
## Scala dei pixel come i personaggi; sopra tutti i personaggi
const PIXEL_SCALE = 4.0
const EFFECT_Z = 50
## Dopo il bacio lui si avvicina fino a questa distanza, poi le lascia prendere il vantaggio
const APPROACH_GAP = 70.0
const FOLLOW_GAP = 90.0
## Margine oltre il bordo raggiunto in diagonale, per far sparire tutta la sagoma
const EXIT_MARGIN = 200.0
const FINAL_WAIT = 1.0
## Boss che vince: si avvicina al ragazzo fino a questa distanza e lo bacia; frame di `win_kiss_anim` in cui le labbra si toccano (partono lo schiocco e i cuoricini)
const CONQUEST_GAP = 56.0
const CONQUEST_CONTACT_FRAME = 9
const CONQUEST_PAUSE = 0.1
## Animazioni del ragazzo quando lei vince: subisce il bacio, poi cammina tenuto per mano
const BOY_KISSED = "kissed"
const BOY_WALK_HAND = "walk_hand"
const BOY_READY = "hand_ready"
const BOY_TAKE = "hand_take"
## Voltarsi sul posto, prendendole la mano, dalla posa del bacio alla direzione di uscita: un passo di direzione ogni TURN_STEP secondi
const TURN_STEP = 0.1
## Fotogramma di `win_take_anim` mostrato a ogni passo della virata: il braccio si allunga, afferra la mano, la solleva (la presa avviene mentre si gira)
const TURN_TAKE_FRAMES = [2, 4, 6]
## Cuoricini che escono uno alla volta dalla testa del ragazzo come fumo: salgono ondeggiando e sfumano restando dove sono nati
const SMOKE_FROM = Vector2(0, -150)
const SMOKE_RISE = 95.0
const SMOKE_SWAY = 16.0
const SMOKE_LIFETIME = 1.2
const SMOKE_INTERVAL = 0.35
const ARRIVE_RADIUS = 4.0

var player
var boy
var girl
var _couple_speed := 0.0
## Corpo in cammino -> {points, index, speed}; finito il percorso il corpo esce dal dizionario
var _walks := {}
## Il Player guarda il ragazzo quando non cammina, fino al pianto
var _player_watches_boy := false
var _pathfinder: Pathfinder

## `home` è la meta del Player, `view` l'inquadratura libera dalle bande dell'HUD (coordinate globali)
func play(player_body, boy_body, last_attacker, home: Vector2, view: Rect2, pathfinder: Pathfinder) -> void:
	player = player_body
	boy = boy_body
	girl = _pick_winner(last_attacker)
	_pathfinder = pathfinder
	player.stop_acting()
	boy.scripted = true
	# A scene, not a fight: no flirting and no health bars over the characters
	for enemy in get_tree().get_nodes_in_group("enemy"):
		enemy.is_attacking = false
		enemy.progress_bar.hide()
	if girl == null:
		finished.emit.call_deferred()
		return
	girl.scripted = true
	# The losers whose class has a waiting pose (the boss, stunned) take it at once
	for enemy in get_tree().get_nodes_in_group("enemy"):
		if enemy != girl and enemy.hp > 0:
			enemy.game_over_pose = enemy.enemy_class.lose_wait_anim
	_couple_speed = EnemyClasses.base().speed * COUPLE_PACE
	_player_watches_boy = true
	# Down to the stage, at once while the player walks to her beach umbrella; the kiss waits for all three
	var stage := _stage_point(view)
	_walk(boy, stage - Vector2(STAGE_HALF_GAP, 0), _couple_speed, "walk", false, Vector2.RIGHT)
	_walk(girl, stage + Vector2(STAGE_HALF_GAP, 0), _couple_speed, "walk", false, Vector2.LEFT)
	_walk(player, home, player.speed)
	while not _walks.is_empty():
		await get_tree().physics_frame
	_face(boy, Vector2.RIGHT)
	_face(girl, Vector2.LEFT)

	# He blows a kiss, the heart flies to her, she blushes with two small hearts over her head
	var kiss_end := Time.get_ticks_msec() + int(KISS_TIME * 1000.0)
	boy.animations.play("kiss_right")
	# The stunned loser breaks down the moment the kiss starts: her losing animation (the boss's rage) starts now
	for enemy in get_tree().get_nodes_in_group("enemy"):
		if enemy != girl and enemy.hp > 0 and enemy.enemy_class.lose_wait_anim != "":
			enemy.game_over_pose = enemy.enemy_class.lose_anim
	while boy.animations.animation == "kiss_right" and boy.animations.frame < KISS_SMACK_FRAME:
		await get_tree().process_frame
	Sfx.play(Sfx.KISS)
	while boy.animations.animation == "kiss_right" and boy.animations.frame < KISS_RELEASE_FRAME:
		await get_tree().process_frame
	await _send_heart(boy.global_position + HEART_FROM, girl.global_position + HEART_TO)
	var conquest: bool = girl.enemy_class.win_kiss_anim != ""
	girl.animations.play(girl.enemy_class.win_react_anim + "_left")
	if not conquest:
		_small_hearts(girl.global_position + SMALL_HEARTS_FROM)
	while Time.get_ticks_msec() < kiss_end:
		await get_tree().process_frame

	if conquest:
		await _conquest()
	else:
		_walk(boy, girl.global_position - Vector2(APPROACH_GAP, 0), _couple_speed)
		while _walks.has(boy):
			await get_tree().physics_frame

	# She leads, he follows: as they go the player turns to the camera and cries,
	# the other girls play the losing animation of their class (slump, or the boss's rage) while still watching the couple walk away
	var exit_speed := _couple_speed * EXIT_PACE
	var direction := EXIT_DIRECTION.normalized()
	var hand_walk: String = girl.enemy_class.win_walk_anim
	_walk(girl, _exit_point(girl.global_position, view), exit_speed, hand_walk if hand_walk != "" else "walk")
	_player_watches_boy = false
	player.animations.play("cry_down")
	for enemy in get_tree().get_nodes_in_group("enemy"):
		if enemy != girl and enemy.hp > 0 and enemy.enemy_class.lose_wait_anim == "":
			enemy.game_over_pose = enemy.enemy_class.lose_anim
	if hand_walk != "":
		# Hand in hand: he leaves with her at once and hearts come out of his head like smoke
		_walk(boy, _exit_point(boy.global_position, view), exit_speed, BOY_WALK_HAND)
		boy.animations.speed_scale = EXIT_PACE
		_heart_smoke()
	else:
		while _walks.has(girl) and (girl.global_position - boy.global_position).dot(direction) < FOLLOW_GAP:
			await get_tree().physics_frame
		_walk(boy, _exit_point(boy.global_position, view), exit_speed)
		boy.animations.speed_scale = EXIT_PACE
	while _walks.has(girl) or _walks.has(boy):
		await get_tree().physics_frame
	boy.hide()
	girl.hide()
	await _wait(FINAL_WAIT)
	finished.emit()

## She walks up to him, holds his chin and kisses him; at the touch of the lips the kiss sounds and hearts rise over his head
func _conquest() -> void:
	# For the whole scene their collision shapes must not matter: nothing pushes them while she walks up to him
	for body in [girl, boy]:
		body.collision_layer = 0
		body.collision_mask = 0
	# Her reaction to the heart plays to the end first, then she holds the pose for a moment
	var react_anim: String = girl.enemy_class.win_react_anim + "_left"
	if girl.animations.animation == react_anim and girl.animations.is_playing():
		await girl.animations.animation_finished
	await _wait(CONQUEST_PAUSE)
	_walk(girl, boy.global_position + Vector2(CONQUEST_GAP, 0), _couple_speed, "walk", true, Vector2.LEFT)
	while _walks.has(girl):
		await get_tree().physics_frame
	_face(boy, Vector2.RIGHT)
	var kiss_anim: String = girl.enemy_class.win_kiss_anim + "_left"
	girl.animations.play(kiss_anim)
	boy.animations.play(BOY_KISSED + "_right")
	while girl.animations.animation == kiss_anim and girl.animations.frame < CONQUEST_CONTACT_FRAME:
		await get_tree().process_frame
	Sfx.play(Sfx.KISS)
	_small_hearts(boy.global_position + SMOKE_FROM)
	if girl.animations.animation == kiss_anim and girl.animations.is_playing():
		await girl.animations.animation_finished
	await _wait(CONQUEST_PAUSE)
	await _turn_hand_in_hand()

## After the kiss they turn on the spot, hand in hand, step by step towards the way out (the drawings have eight directions): she from
## the left to the exit through the in-between directions, he from the right
func _turn_hand_in_hand() -> void:
	var ready: String = girl.enemy_class.win_ready_anim
	var take: String = girl.enemy_class.win_take_anim
	if ready == "" and take == "":
		return
	var exit_name := Formulas.direction_name(EXIT_DIRECTION)
	var girl_steps := ["down_left", "down", exit_name]
	var boy_steps := ["right", "right", exit_name]
	for i in girl_steps.size():
		if take != "":
			# One quick movement: she turns and, while turning, reaches for his hand, grabs it and lifts it; then the walk starts at once
			_show_frame(girl, take + "_" + girl_steps[i], TURN_TAKE_FRAMES[i])
			_show_frame(boy, BOY_TAKE + "_" + boy_steps[i], TURN_TAKE_FRAMES[i])
		else:
			girl.animations.play(ready + "_" + girl_steps[i])
			boy.animations.play(BOY_READY + "_" + boy_steps[i])
		await _wait(TURN_STEP)

## A still frame of an animation of a character (the next `play` resumes the sprite)
func _show_frame(body, animation: String, frame: int) -> void:
	body.animations.play(animation)
	body.animations.pause()
	body.animations.set_frame_and_progress(frame, 0.0)

## While the couple walks away: a heart leaves his head every SMOKE_INTERVAL, rises swaying and fades where it was born
func _heart_smoke() -> void:
	while _walks.has(girl) or _walks.has(boy):
		var origin: Vector2 = boy.global_position + SMOKE_FROM
		var heart := _effect_sprite(SMALL_HEART, origin)
		var tween := heart.create_tween().set_parallel(true)
		tween.tween_method(func(k: float): heart.global_position = origin + Vector2(SMOKE_SWAY * sin(k * TAU * 1.5), -SMOKE_RISE * k), 0.0, 1.0, SMOKE_LIFETIME)
		tween.tween_property(heart, "modulate:a", 0.0, SMOKE_LIFETIME * 0.4).set_delay(SMOKE_LIFETIME * 0.6)
		tween.chain().tween_callback(heart.queue_free)
		await _wait(SMOKE_INTERVAL)

func _physics_process(delta: float) -> void:
	for body in _walks.keys():
		# A body freed during the scene (the winner, if something removes her) just ends its walk instead of breaking the loop
		if is_instance_valid(body):
			_step_walk(body, delta)
		else:
			_walks.erase(body)
	if _player_watches_boy and not _walks.has(player):
		_face(player, boy.global_position - player.global_position)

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
		_face(body, end_facing if not end_facing.is_zero_approx() else ((points[points.size() - 1] - points[maxi(points.size() - 2, 0)]) if points.size() > 1 else Vector2.DOWN))

func _move_toward(body, target: Vector2, step: float, anim: String = "walk") -> void:
	var direction: Vector2 = target - body.global_position
	body.global_position = body.global_position.move_toward(target, step)
	if not direction.is_zero_approx():
		body.animations.play(anim + "_" + Formulas.direction_name(direction))

## Walking path around the props (pathfinder) and, when possible, around the girls standing still
func _walk(body, to: Vector2, speed: float, anim: String = "walk", direct: bool = false, end_facing: Vector2 = Vector2.ZERO) -> void:
	var blockers := PackedVector2Array()
	for enemy in get_tree().get_nodes_in_group("enemy"):
		if enemy != body and enemy != girl and enemy.hp > 0:
			blockers.append(enemy.global_position)
	var points := PackedVector2Array() if direct or not _pathfinder else _pathfinder.find_path(body.global_position, to, blockers)
	if points.is_empty() or points[points.size() - 1].distance_to(to) > ARRIVE_RADIUS:
		points.append(to)
	# The walk cycle is drawn for the character's own pace: faster pace, faster steps
	var reference_speed: float = EnemyClasses.base().speed if body == girl else (body.speed if "speed" in body else speed)
	body.animations.speed_scale = speed / reference_speed
	_walks[body] = {"points": points, "index": 0, "speed": speed, "anim": anim, "end_facing": end_facing}

## Below the boyfriend, inside the view, so the kiss is always on screen
func _stage_point(view: Rect2) -> Vector2:
	var area := view.grow_individual(-STAGE_MARGIN.x, -STAGE_MARGIN.y, -STAGE_MARGIN.x, -STAGE_MARGIN.y)
	return (boy.global_position + STAGE_OFFSET).clamp(area.position, area.end)

## La diagonale raggiunge per primo il bordo destro o quello inferiore.
func _exit_point(from: Vector2, view: Rect2) -> Vector2:
	var distance := minf(view.end.x - from.x, view.end.y - from.y)
	return from + EXIT_DIRECTION * (distance + EXIT_MARGIN)

func _face(body, direction: Vector2) -> void:
	if not direction.is_zero_approx():
		body.animations.play("idle_" + Formulas.direction_name(direction))

## Heart in flight along a small arc, then a quick pop where it lands; returns when it lands
func _send_heart(from: Vector2, to: Vector2) -> void:
	var heart := _effect_sprite(KISS_HEART, from)
	var flight := heart.create_tween()
	flight.tween_method(func(k: float): heart.global_position = from.lerp(to, k) + Vector2(0, -HEART_ARC * sin(PI * k)), 0.0, 1.0, HEART_FLIGHT)
	await flight.finished
	var pop := heart.create_tween().set_parallel(true)
	pop.tween_property(heart, "scale", Vector2.ONE * PIXEL_SCALE * 1.6, 0.15)
	pop.tween_property(heart, "modulate:a", 0.0, 0.15)
	pop.chain().tween_callback(heart.queue_free)

## Two small hearts from the centre, rising diagonally left and right and fading, like the damage numbers
func _small_hearts(at: Vector2) -> void:
	Sfx.play(Sfx.HEARTS_SPARKLE)
	for side in [-1.0, 1.0]:
		var heart := _effect_sprite(SMALL_HEART, at)
		var tween := heart.create_tween().set_parallel(true)
		tween.tween_property(heart, "global_position", at + Vector2(SMALL_HEARTS_RISE.x * side, SMALL_HEARTS_RISE.y), SMALL_HEARTS_LIFETIME).set_ease(Tween.EASE_OUT)
		tween.tween_property(heart, "modulate:a", 0.0, SMALL_HEARTS_LIFETIME * 0.5).set_delay(SMALL_HEARTS_LIFETIME * 0.5)
		tween.chain().tween_callback(heart.queue_free)

func _effect_sprite(texture: Texture2D, at: Vector2) -> Sprite2D:
	var sprite := Sprite2D.new()
	sprite.texture = texture
	sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	sprite.scale = Vector2.ONE * PIXEL_SCALE
	sprite.z_index = EFFECT_Z
	boy.get_parent().add_child(sprite)
	sprite.global_position = at
	return sprite

## Chi ha fatto l'ultimo colpo, o una nemica viva se è già caduta. Se ci sono boss vive e l'ultima non è una boss, il ragazzo sceglie
## a sorte (50 e 50) tra lei e una boss viva a caso
func _pick_winner(last_attacker):
	var attacker = last_attacker if is_instance_valid(last_attacker) and last_attacker.hp > 0 else _any_living_enemy()
	if attacker == null or attacker.is_boss():
		return attacker
	var bosses = get_tree().get_nodes_in_group("enemy").filter(func(enemy): return enemy.hp > 0 and enemy.is_boss())
	if bosses.is_empty() or randf() < 0.5:
		return attacker
	return bosses.pick_random()

func _any_living_enemy():
	for enemy in get_tree().get_nodes_in_group("enemy"):
		if enemy.hp > 0:
			return enemy
	return null

func _wait(seconds: float) -> Signal:
	return get_tree().create_timer(seconds).timeout
