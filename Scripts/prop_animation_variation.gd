extends AnimatedSprite2D
## Optional independent phase and playback speed for each instance.

@export var random_start := false
@export var minimum_speed := 1.0
@export var maximum_speed := 1.0
@export var minimum_pause := 6.0
@export var maximum_pause := 14.0

var _pause_left := 0.0

func _ready() -> void:
	assert(minimum_speed > 0.0 and maximum_speed >= minimum_speed)
	speed_scale = randf_range(minimum_speed, maximum_speed)
	if random_start and sprite_frames != null and sprite_frames.has_animation(animation):
		var count := sprite_frames.get_frame_count(animation)
		if count > 0:
			set_frame_and_progress(randi_range(0, count - 1), 0.0)
	animation_looped.connect(_rest)
	_rest()

func _process(delta: float) -> void:
	if _pause_left > 0.0:
		_pause_left -= delta
		if _pause_left <= 0.0:
			play()

func _rest() -> void:
	pause()
	_pause_left = randf_range(minimum_pause, maximum_pause)
