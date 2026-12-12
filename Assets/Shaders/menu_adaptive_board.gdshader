shader_type canvas_item;

uniform sampler2D wood : source_color, filter_linear, repeat_disable;
uniform vec2 board_size = vec2(160.0, 84.0);

// Returns a mirrored coordinate and an end-aligned coordinate with its blend weight.
vec3 axis_mapping(float position, float extent, float source_size, float margin) {
	const float art_scale = 0.38;
	float border = margin * art_scale;
	if (position <= border) {
		float value = position / art_scale;
		return vec3(value, value, 0.0);
	}
	if (position >= extent - border) {
		float value = source_size - (extent - position) / art_scale;
		return vec3(value, value, 0.0);
	}
	float span = source_size - 2.0 * margin;
	float offset = (position - border) / art_scale;
	float loop_position = mod(offset, span * 2.0);
	float mirrored = margin + (loop_position <= span ? loop_position : span * 2.0 - loop_position);
	float remaining = extent - border - position;
	float end_aligned = source_size - margin - remaining / art_scale;
	float blend = 1.0 - smoothstep(0.0, 45.0, remaining);
	return vec3(mirrored, end_aligned, blend);
}

void fragment() {
	vec2 source_size = vec2(textureSize(wood, 0));
	vec2 position = UV * board_size;
	vec3 x = axis_mapping(position.x, board_size.x, source_size.x, 140.0);
	vec3 y = axis_mapping(position.y, board_size.y, source_size.y, 72.0);
	vec4 top = mix(texture(wood, vec2(x.x, y.x) / source_size), texture(wood, vec2(x.y, y.x) / source_size), x.z);
	vec4 bottom = mix(texture(wood, vec2(x.x, y.y) / source_size), texture(wood, vec2(x.y, y.y) / source_size), x.z);
	COLOR = mix(top, bottom, y.z);
}
