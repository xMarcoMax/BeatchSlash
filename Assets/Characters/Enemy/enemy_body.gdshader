shader_type canvas_item;

// Corpo della nemica: ricolora capelli e costume e dà il lampo del colpo.
// L'ombra semitrasparente viene disegnata dal nodo GroundShadow.
uniform float flash : hint_range(0.0, 1.0) = 0.0;
// Colori di arrivo dei tre toni (scuro, medio, chiaro); vedi EnemyPalette.
uniform vec3 hair_to[3] : source_color;
uniform vec3 costume_to[3] : source_color;

// Toni dipinti nell'atlante da sostituire (quelli della nemica base o di una classe con i propri sprite); vedi EnemyPalette.apply.
// Tolleranza: i PNG hanno toni sbagliati di ±1/255.
uniform vec3 hair_from[3] : source_color;
uniform vec3 costume_from[3] : source_color;
uniform bool wetsuit_enabled = false;
uniform vec3 wetsuit_from[3] : source_color;
uniform vec3 wetsuit_to[3] : source_color;
const float TOLERANCE = 0.01;

// Colore del vertice, che contiene il modulate del nodo (tinta dei segnaposto delle classi); bianco per la nemica base.
varying vec4 tint;

void vertex() {
	tint = COLOR;
}

void fragment() {
	vec4 c = texture(TEXTURE, UV);
	if (c.a < 0.5) {
		discard;
	}
	for (int i = 0; i < 3; i++) {
		if (distance(c.rgb, hair_from[i]) < TOLERANCE) {
			c.rgb = hair_to[i];
			break;
		}
		if (distance(c.rgb, costume_from[i]) < TOLERANCE) {
			c.rgb = costume_to[i];
			break;
		}
		if (wetsuit_enabled && distance(c.rgb, wetsuit_from[i]) < TOLERANCE) {
			c.rgb = wetsuit_to[i];
			break;
		}
	}
	c *= tint;
	if (c.a > 0.9) {
		c.rgb = mix(c.rgb, vec3(1.0), flash);
	}
	COLOR = c;
}
