extends AnimatedSprite2D
## Uses the animated parent's current frame, so the shadow cannot drift.

func _ready() -> void:
	var source := get_parent() as AnimatedSprite2D
	assert(source != null)
	source.frame_changed.connect(_sync)
	source.animation_changed.connect(_sync)
	source.sprite_frames_changed.connect(_sync)
	_sync()

func _sync() -> void:
	var source := get_parent() as AnimatedSprite2D
	if source == null:
		return
	sprite_frames = source.sprite_frames
	animation = source.animation
	centered = source.centered
	offset = source.offset
	flip_h = source.flip_h
	flip_v = source.flip_v
	var frames := source.sprite_frames
	if frames != null and frames.has_animation(source.animation) and source.frame < frames.get_frame_count(source.animation):
		set_frame_and_progress(source.frame, source.frame_progress)
