shader_type canvas_item;

// Mare vivo senza toccare l'atlante: i riflessi chiari dell'acqua e la striscia chiara della battigia lampeggiano a caso (luccichio), la spuma
// bianca arretra e torna in onde che corrono lungo la riva. Tutto a passi di un pixel d'arte (art_pixel schermo), come il resto del gioco.
uniform float art_pixel = 4.0;
uniform float twinkle_speed = 1.4;
uniform float wave_speed = 1.3;
uniform float wave_spacing = 0.28;
uniform vec3 water_color : source_color = vec3(0.3098, 0.8627, 0.8157);   // (79, 220, 208)
uniform vec3 glint_color : source_color = vec3(0.6118, 0.9333, 0.902);    // (156, 238, 230)

varying vec2 world_pos;

void vertex() {
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0)).xy;
}

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453);
}

bool near(vec3 a, vec3 b) {
	return distance(a, b) < 0.03;
}

void fragment() {
	vec4 c = texture(TEXTURE, UV);
	vec2 cell = floor(world_pos / art_pixel);
	if (near(c.rgb, glint_color)) {
		// riflessi e frangia chiara: accesi e spenti a caso, ognuno con la sua fase
		float on = sin(TIME * twinkle_speed + hash(cell) * 6.2832);
		if (on < -0.35) {
			c.rgb = water_color;
		}
	} else if (c.r > 0.95 && c.g > 0.95 && c.b > 0.95) {
		// spuma: un'onda che corre lungo la riva la fa arretrare (si scurisce in frangia) e ritornare
		float w = sin((cell.x + cell.y) * wave_spacing - TIME * wave_speed);
		if (w < -0.3) {
			c.rgb = glint_color;
		}
	}
	COLOR = c;
}
