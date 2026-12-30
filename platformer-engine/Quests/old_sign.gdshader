shader_type canvas_item;
render_mode unshaded;
// THREE OLD SIGNS: the stone, in art pixels. The map: r natural relief, g the builders' marks, b grain, a bolts.
uniform sampler2D map : filter_nearest, repeat_disable;
uniform vec2 cells = vec2(200.0, 62.0);
uniform int kind = 0;
uniform float clock = 0.0;
uniform float low = 0.0;        // sun: how low it is (0 high .. 1 on the edge), and on which side
uniform float side = 1.0;
uniform float night = 0.0;
uniform float lamp = 0.5;       // water: where the lamp hangs
uniform float rough = 0.0;      // and how much the last drop still moves it
uniform float drop_at = 0.5;
uniform vec2 open = vec2(0.0);  // sand: the left and the right shutter
uniform float found = 0.0;

vec4 at(vec2 c) { return texture(map, (clamp(c, vec2(0.0), cells - 1.0) + 0.5) / cells); }
float hash(vec2 p) { return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453); }
float bayer(vec2 c) { vec2 m = mod(c, 2.0); return (m.x + m.y * 2.0 - 4.0 * m.x * m.y * 0.5 + 0.5) / 4.0; }
vec3 stone(float t) {
	t = floor(clamp(t, 0.0, 0.999) * 7.0);
	if (t < 1.0) return vec3(0.09, 0.09, 0.14);
	if (t < 2.0) return vec3(0.16, 0.16, 0.23);
	if (t < 3.0) return vec3(0.25, 0.25, 0.33);
	if (t < 4.0) return vec3(0.34, 0.33, 0.42);
	if (t < 5.0) return vec3(0.44, 0.43, 0.52);
	if (t < 6.0) return vec3(0.56, 0.54, 0.62);
	return vec3(0.7, 0.68, 0.74);
}
float slope(vec2 c, float s, float own) { return (at(c - vec2(s, 0.0)).r - at(c + vec2(s, 0.0)).r) + own * (at(c + vec2(s, 0.0)).g - at(c - vec2(s, 0.0)).g); }

void fragment() {
	vec2 c = floor(UV * cells);
	vec4 m = at(c);
	vec3 col;
	vec3 teal = vec3(0.45, 0.95, 0.85);
	if (kind == 0) {
		float half_ = c.x < cells.x * 0.5 ? -1.0 : 1.0;
		float rake = half_ == side ? low : 0.0;
		float t = 0.6 + (m.b - 0.5) * 0.22 + (m.r - 0.5) * 0.45;
		t += slope(c, side, rake * rake * 0.55) * (0.35 + 0.9 * rake);
		t += (at(c + vec2(0.0, 1.0)).g - at(c - vec2(0.0, 1.0)).g) * 0.3 * rake * rake;
		for (float k = 1.0; k < 3.0; k++) if (rake > 0.6 && m.g > 0.5 && at(c + vec2(side * k, 0.0)).g < 0.5) t -= 0.2 * (rake - 0.6) / 0.4;
		if (half_ != side) t -= 0.3 * low;
		if (abs(c.x - cells.x * 0.5) < 1.0) t += 0.12;
		t = mix(t, t * 0.42, night);
		col = stone(t + (bayer(c) - 0.5) * 0.09);
		col *= mix(vec3(1.05, 1.04, 1.0), vec3(1.32, 0.98, 0.74), rake);
		col = mix(col, col * vec3(0.7, 0.85, 1.25), night);
		if (found > 0.0 && m.g > 0.5) col = mix(col, teal, 0.85 * found);
	} else if (kind == 1) {
		float d = distance(c, vec2(drop_at * cells.x, 30.0));
		float ring = rough * smoothstep(60.0, 0.0, abs(d - (1.0 - rough) * 90.0));
		float amp = 1.0 + 4.0 * ring;
		vec2 q = c + vec2(floor(sin(c.y * 0.55 + clock * 2.1) * amp + 0.5), floor(sin(c.x * 0.16 + clock * 1.3) * amp * 0.5 + 0.5));
		q.y = cells.y - 1.0 - q.y;
		m = at(q);
		float l = clamp(1.25 - abs(q.x - lamp * cells.x) / 27.0, 0.0, 1.0);
		l = floor((l + (bayer(c) - 0.5) * 0.22) * 4.0) / 4.0;
		col = mix(vec3(0.03, 0.06, 0.12), vec3(0.06, 0.13, 0.22), step(0.0, sin(c.y * 0.9 + sin(c.x * 0.07 + clock * 0.7) * 2.0)));
		col = mix(col, stone(0.2 + 0.32 * l + (m.b - 0.5) * 0.2 + (m.r - 0.5) * 0.3) * vec3(0.72, 0.9, 1.12), 0.2 + 0.6 * max(l, 0.0));
		if (m.a < 0.5) col = mix(col, vec3(1.0, 0.62, 0.3), 0.9 * max(l, 0.0));
		if (m.g > 0.5) col = mix(col, teal, max(0.92 * max(l, 0.0), found));
		if (hash(vec2(floor(c.x / 7.0), c.y) + floor(clock * 1.5)) > 0.986) col += 0.16;
	} else {
		float t = 0.52 + (m.b - 0.5) * 0.22 + (m.r - 0.5) * 0.5 + slope(c, 1.0, 0.3);
		col = stone(t) * vec3(1.12, 0.98, 0.84);
		if (m.g > 0.5) col = mix(col * 0.4, teal, 0.5 + 0.5 * found);
		float x = c.x;
		float bare = open.x * (1.0 - open.y) * smoothstep(90.0, 74.0, x);
		bare = max(bare, open.y * (1.0 - open.x) * smoothstep(124.0, 140.0, x));
		bare = max(bare, open.x * open.y * smoothstep(54.0, 68.0, x) * smoothstep(140.0, 128.0, x));
		bare = max(bare, found);
		float w = at(vec2(mod(c.x * 0.6 + 31.0, cells.x), c.y)).r;
		if (bare * 1.25 - 0.12 < w * 0.5 + 0.5 * at(vec2(c.y * 2.0, c.x * 0.3)).b) {
			float drift = (open.x - open.y) * clock * 9.0;
			float rip = sin((c.x - drift) * 0.33 + sin(c.y * 0.35) * 1.6 + c.y * 0.5);
			float s = 0.5 + rip * 0.28 + (m.b - 0.5) * 0.3;
			col = s < 0.35 ? vec3(0.71, 0.42, 0.33) : (s < 0.62 ? vec3(0.85, 0.55, 0.39) : (s < 0.76 ? vec3(0.94, 0.68, 0.46) : vec3(1.0, 0.8, 0.56)));
			if (at(c - vec2(0.0, 1.0)).g > 0.5 && false) col *= 0.9;
		}
		float gust = max(open.x, open.y);
		float dir = open.x >= open.y ? 1.0 : -1.0;
		if (open.x * open.y > 0.5) dir = c.x < cells.x * 0.5 ? 1.0 : -1.0;
		if (hash(vec2(floor((c.x - dir * floor(clock * 90.0)) / 9.0), c.y)) > 1.0 - 0.045 * gust) col = mix(col, vec3(1.0, 0.86, 0.66), 0.55);
	}
	COLOR = vec4(col, 1.0);
}
