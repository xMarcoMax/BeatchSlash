shader_type canvas_item;

uniform float cycle = 0.0;
uniform float shimmer = 0.0;

void fragment() {
	vec2 pixel = UV / TEXTURE_PIXEL_SIZE;
	float dx = 3.0 * sin(pixel.y * 0.055 + cycle) + 1.5 * sin(pixel.x * 0.022 - 2.0 * cycle);
	float dy = 1.5 * sin(pixel.x * 0.028 - cycle + pixel.y * 0.018);
	vec2 uv = UV + vec2(dx, dy) * TEXTURE_PIXEL_SIZE;
	vec4 color = texture(TEXTURE, uv);
	float glint = 0.5 + 0.5 * sin(pixel.x * 0.025 + pixel.y * 0.07 - cycle);
	color.a *= 1.0 - shimmer * glint;
	COLOR = color;
}
