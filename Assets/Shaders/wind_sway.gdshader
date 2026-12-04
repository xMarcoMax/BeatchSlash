shader_type canvas_item;

// Vento leggero su palme e ombrelloni: il fusto e il palo restano fermi; solo la parte alta (le fronde, la calotta) si sposta di uno o due pixel d'arte,
// con un respiro lento e un fremito più veloce che varia con l'altezza e con la colonna, così le fronde sembrano muoversi una per una e la calotta
// dell'ombrellone ruota appena. Contiene anche la separazione corpo/ombra di ground_split (il corpo scarta i pixel semitrasparenti dell'atlante).
uniform float amplitude = 1.0;      // pixel d'arte di spostamento massimo (lento e fremito, ognuno circa ±amplitude)
uniform float speed = 1.0;
uniform float phase = 0.0;
uniform float crown_from = 0.55;    // quota (0 piedi, 1 cima dello sprite) da cui la parte alta inizia a muoversi
uniform float sprite_height = 80.0; // altezza dello sprite sopra i piedi, in pixel d'arte

varying float height_above_feet;
varying float local_x;

void vertex() {
	height_above_feet = -VERTEX.y;
	local_x = VERTEX.x;
}

void fragment() {
	float k = smoothstep(crown_from, 1.0, clamp(height_above_feet / sprite_height, 0.0, 1.0));
	float t = TIME * speed + phase;
	float slow = sin(t) * 0.6;
	float flutter = sin(t * 3.1 + height_above_feet * 0.5 + local_x * 0.3) * 0.7;
	float shift = floor((slow + flutter) * amplitude * k + 0.5);
	vec4 c = texture(TEXTURE, UV + vec2(shift * TEXTURE_PIXEL_SIZE.x, 0.0));
	if (c.a < 0.5) {
		discard;
	}
	COLOR = c;
}
