extends "res://Scripts/game_over_sequence.gd"
## The final wave ends with the couple reunited at the same stage as the game-over scene.

## Seconds on each frame of victory_cheer_down: crouch (0-1), take-off and flight (2-5), landing (6-7), pose (8, held)
const CHEER_FRAME_TIMES := [0.08, 0.14, 0.07, 0.12, 0.14, 0.12, 0.12, 0.1, 0.0]
const CHEER_LIFT_FRAME := 2   # first frame in the air
const CHEER_LAND_FRAME := 6   # first frame back on the ground
const CHEER_HEIGHT = 40.0
const CHEER_PAUSE = 0.5
const SCOLD_TIME = 3.0

func play_victory(player_body, boy_body, view: Rect2, pathfinder: Pathfinder) -> void:
	player = player_body
	boy = boy_body
	_pathfinder = pathfinder
	player.stop_acting()
	boy.scripted = true
	var stage := _stage_point(view)
	var boy_place := stage + Vector2(STAGE_HALF_GAP, 0)
	var player_place := stage - Vector2(STAGE_HALF_GAP, 0)
	var couple_speed: float = EnemyClasses.base().speed * COUPLE_PACE
	_walk(boy, boy_place, couple_speed, "walk", false, Vector2.LEFT)
	_play_or_idle(player, "victory_cheer_down", Vector2.DOWN)
	await _cheer_jump(player.animations)
	await _wait(CHEER_PAUSE)
	_walk(player, player_place, player.speed, "walk", false, Vector2.RIGHT)
	while not _walks.is_empty():
		await get_tree().physics_frame
	_face(player, Vector2.RIGHT)
	_face(boy, Vector2.LEFT)
	_play_or_idle(player, "victory_scold_right", Vector2.RIGHT)
	_play_or_idle(boy, "victory_scratch_down_left", Vector2(-1, 1))
	await _wait(SCOLD_TIME)
	var exit_speed := couple_speed * EXIT_PACE
	_walk(player, _exit_point(player.global_position, view), exit_speed, "walk", true)
	_walk(boy, _exit_point(boy.global_position, view), exit_speed, "walk", true)
	while not _walks.is_empty():
		await get_tree().physics_frame
	player.hide()
	boy.hide()
	await _wait(FINAL_WAIT)
	finished.emit()

## One tween drives both the cheer frame and the jump height, so take-off and touchdown fall exactly on their frames.
## The ground shadow moves down by the same height and stays on the sand.
func _cheer_jump(sprite: AnimatedSprite2D) -> void:
	if sprite.animation != &"victory_cheer_down":
		return
	sprite.stop()
	var starts: Array[float] = []
	var total := 0.0
	for time in CHEER_FRAME_TIMES:
		starts.append(total)
		total += time
	var lift: float = starts[CHEER_LIFT_FRAME]
	var air: float = starts[CHEER_LAND_FRAME] - lift
	var shadow: Sprite2D = sprite.get_node_or_null("GroundShadow")
	var sprite_y := sprite.position.y
	var shadow_y := shadow.position.y if shadow != null else 0.0
	var jump := create_tween()
	jump.tween_method(func(t: float):
		var frame := starts.size() - 1
		while frame > 0 and t < starts[frame]:
			frame -= 1
		sprite.frame = frame
		var height := CHEER_HEIGHT * sin(PI * clampf((t - lift) / air, 0.0, 1.0))
		sprite.position.y = sprite_y - height
		if shadow != null:
			shadow.position.y = shadow_y + height / sprite.scale.y
	, 0.0, total, total)
	await jump.finished
	sprite.frame = starts.size() - 1
	sprite.position.y = sprite_y
	if shadow != null:
		shadow.position.y = shadow_y

func _play_or_idle(body, animation: String, facing: Vector2) -> void:
	if body.animations.sprite_frames.has_animation(animation):
		body.animations.play(animation)
	else:
		_face(body, facing)
