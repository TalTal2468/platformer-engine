shader_type canvas_item;
// The cadet in the colours of a suit: every ink of the picture has its paint (see SuitArt). Bright pixels with visor on
// both sides are the eyes, or the glint on the glass.
uniform vec3 inks[20];
uniform vec3 paints[20];
uniform vec3 eye;
varying vec4 tint;

void vertex() { tint = COLOR; }

bool glass(vec4 c) {
	return c.a > 0.5 && max(c.r, max(c.g, c.b)) < 0.1;
}

void fragment() {
	vec4 c = texture(TEXTURE, UV);
	vec3 col = c.rgb;
	if (c.a > 0.1) {
		vec2 x = vec2(TEXTURE_PIXEL_SIZE.x, 0.0);
		vec2 y = vec2(0.0, TEXTURE_PIXEL_SIZE.y);
		float hi = max(c.r, max(c.g, c.b));
		float lo = min(c.r, min(c.g, c.b));
		if (hi > 0.5 && ((glass(texture(TEXTURE, UV - x)) && glass(texture(TEXTURE, UV + x))) || (glass(texture(TEXTURE, UV - y)) && glass(texture(TEXTURE, UV + y))))) {
			if (hi - lo > 0.3) col = eye;
		} else {
			float best = 0.004;
			for (int i = 0; i < 20; i++) {
				vec3 d = c.rgb - inks[i];
				float far = dot(d, d);
				if (far < best) { best = far; col = paints[i]; }
			}
		}
	}
	COLOR = vec4(col, c.a) * tint;
}
