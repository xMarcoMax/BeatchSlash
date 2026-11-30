shader_type canvas_item;

uniform float progress : hint_range(0.0, 1.0) = 1.0;
uniform bool affordable = true;
uniform float brightness = 1.0;

float rounded_square(vec2 uv, float half_size, float corner) {
	vec2 q = abs(uv - vec2(0.5)) - vec2(half_size - corner);
	float distance_to_edge = length(max(q, vec2(0.0))) + min(max(q.x, q.y), 0.0) - corner;
	return 1.0 - smoothstep(-0.009, 0.009, distance_to_edge);
}

void fragment() {
	float outline = rounded_square(UV, 0.483, 0.16);
	float rim_mask = rounded_square(UV, 0.438, 0.125);
	float recess_mask = rounded_square(UV, 0.370, 0.085);
	float face_mask = rounded_square(UV, 0.343, 0.070);
	vec3 rim = mix(vec3(0.99, 0.77, 0.42), vec3(0.67, 0.34, 0.16), UV.y);
	vec3 face = mix(vec3(0.19, 0.47, 0.51), vec3(0.07, 0.20, 0.26), UV.y);
	float wave = 0.64 + 0.045 * sin((UV.x + 0.1) * 17.0);
	face += vec3(0.13, 0.23, 0.20) * (1.0 - smoothstep(0.008, 0.033, abs(UV.y - wave)));
	vec3 tile = mix(vec3(0.21, 0.09, 0.07), rim, rim_mask);
	tile = mix(tile, vec3(0.14, 0.21, 0.22), recess_mask);
	tile = mix(tile, face, face_mask);

	vec2 illustration_uv = (UV - vec2(0.15)) / 0.70;
	vec4 illustration = texture(TEXTURE, clamp(illustration_uv, vec2(0.0), vec2(1.0)));
	float in_art = step(0.0, min(illustration_uv.x, illustration_uv.y))
		* step(max(illustration_uv.x, illustration_uv.y), 1.0);
	tile = mix(tile, illustration.rgb, illustration.a * in_art);

	float gray = dot(tile, vec3(0.299, 0.587, 0.114));
	float fill_edge = 1.0 - progress;
	float filled = affordable ? step(fill_edge, UV.y) : 0.0;
	float edge_glint = filled * (1.0 - smoothstep(0.0, 0.025, UV.y - fill_edge));
	COLOR = vec4(mix(vec3(gray) * 0.48, tile, filled) * brightness + edge_glint * 0.10, outline);
}
