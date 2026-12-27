shader_type canvas_item;
render_mode unshaded;
// Paving after rain: matt slabs, with a few flat puddles that hold the city in big square pixels and few colours.
// On a ColorRect whose top edge is the ground line.
uniform sampler2D screen : hint_screen_texture, repeat_disable, filter_nearest;
uniform float height = 420.0;      // of the rect
uniform float shine = 0.5;
const vec2 BLOCK = vec2(6.0, 4.0);
varying vec2 world;
varying mat4 to_screen;

float hash(vec2 p) { return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453); }

void vertex() {
	world = VERTEX;
	to_screen = SCREEN_MATRIX * CANVAS_MATRIX * MODEL_MATRIX;
}

// > 0 inside a puddle: one in most stretches of street, longer than it is deep
float puddle(vec2 w) {
	float best = -1.0;
	for (int row = 0; row < 3; row++) {
		float wide = 330.0 + float(row) * 90.0;
		float x = w.x + float(row) * 170.0;
		float i = floor(x / wide);
		float h = hash(vec2(i, float(row) + 4.0));
		if (h < 0.3) continue;
		vec2 mid = vec2((i + 0.35 + 0.3 * hash(vec2(i, float(row)))) * wide, 34.0 + float(row) * 38.0);
		vec2 size = vec2(50.0 + 62.0 * h, 8.0 + 6.0 * h);
		vec2 d = (vec2(x, w.y) - mid) / size;
		d.x += 0.18 * sin(w.y * 0.35 + h * 20.0);
		best = max(best, 1.0 - dot(d, d));
	}
	return best;
}

void fragment() {
	vec2 w = floor(world / 2.0) * 2.0;
	vec3 c = texture(screen, SCREEN_UV).rgb;
	float in_it = puddle(w);
	if (in_it > 0.0) {
		vec2 b = floor(w / BLOCK) * BLOCK;
		b.x += BLOCK.x * floor(1.5 * sin(b.y * 0.6 + floor(TIME * 5.0) * 0.5) + 0.5);       // it moves in whole steps
		vec4 q = to_screen * vec4(b.x, -b.y * 2.2 - 6.0, 0.0, 1.0);
		vec3 up = texture(screen, clamp(q.xy * 0.5 + 0.5, vec2(0.0), vec2(1.0))).rgb;
		up = floor(up * 5.0 + 0.5) / 5.0;
		c = c * 0.55 + up * shine;
		float t = floor(fract(TIME * 0.8 + hash(floor(w / vec2(40.0, 16.0)))) * 8.0);         // drops landing
		vec2 cell = (floor(w / vec2(40.0, 16.0)) + 0.5) * vec2(40.0, 16.0);
		if (t < 4.0 && abs(abs(w.x - cell.x) - t * 4.0) < 2.0 && abs(w.y - cell.y) < 2.0) c += vec3(0.16, 0.22, 0.26);
		if (puddle(w + vec2(0.0, -2.0)) <= 0.0) c = c * 0.5;                                  // its far lip, in shadow
		else if (puddle(w + vec2(0.0, 2.0)) <= 0.0) c += vec3(0.10, 0.16, 0.22);              // and the near one, catching light
	}
	COLOR = vec4(c, 1.0);
}
