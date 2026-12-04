shader_type canvas_item;

// Icona in scala di grigio e un po' scurita (schede del negozio non disponibili)
uniform float brightness : hint_range(0.0, 1.0) = 0.62;

void fragment() {
	vec4 c = texture(TEXTURE, UV);
	float gray = dot(c.rgb, vec3(0.299, 0.587, 0.114));
	COLOR = vec4(vec3(gray) * brightness, c.a);
}
