shader_type canvas_item;
// Sfondo dei pannelli a tutto schermo (pausa, game over, vittoria): sfoca la scena sotto, la vela con un colore caldo
// e scurisce i bordi con una vignetta.

uniform sampler2D screen_tex : hint_screen_texture, filter_linear_mipmap;
uniform float blur_lod : hint_range(0.0, 6.0) = 2.6;
uniform vec4 tint : source_color = vec4(0.18, 0.08, 0.20, 0.38);
uniform vec4 vignette_color : source_color = vec4(0.07, 0.02, 0.10, 1.0);
uniform float vignette : hint_range(0.0, 1.0) = 0.55;

void fragment() {
	vec3 c = textureLod(screen_tex, SCREEN_UV, blur_lod).rgb;
	c = mix(c, tint.rgb, tint.a);
	float d = distance(SCREEN_UV, vec2(0.5)) * 1.25;
	c = mix(c, vignette_color.rgb, smoothstep(0.35, 0.95, d) * vignette);
	COLOR = vec4(c, 1.0);
}
