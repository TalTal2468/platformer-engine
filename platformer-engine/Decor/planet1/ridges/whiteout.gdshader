shader_type canvas_item;
// Snow in the air: clear round the cadet, then white, in steps of a few pixels; and flakes that go along with the wind.
uniform vec2 size = vec2(1920.0, 1080.0);
uniform vec2 eye = vec2(960.0, 540.0);
uniform float reach = 400.0;
uniform float much = 0.0;
uniform float clock = 0.0;
uniform float push = 0.0;
uniform vec4 tone : source_color = vec4(1.0);
float h(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float n(vec2 p) { vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f); return mix(mix(h(i), h(i + vec2(1.0, 0.0)), f.x), mix(h(i + vec2(0.0, 1.0)), h(i + vec2(1.0, 1.0)), f.x), f.y); }
void fragment() {
	vec2 p = floor(UV * size / 4.0) * 4.0;
	float d = length((p - eye) * vec2(0.8, 1.0)) / reach;
	float drift = n(p / 90.0 + vec2(clock * (0.7 + 5.0 * push), clock * 0.25)) * 0.35;
	float a = smoothstep(0.6, 1.5, d + drift);
	a = floor(a * 9.0) / 9.0 * 0.97;
	float f = 0.0;
	for (int k = 0; k < 3; k++) {
		float s = 26.0 + float(k) * 17.0;
		vec2 q = p + vec2(clock * (150.0 + 900.0 * push) * (1.0 + float(k) * 0.4), -clock * (70.0 + float(k) * 30.0));
		vec2 c = floor(q / s);
		vec2 o = floor(vec2(h(c + float(k)), h(c + 9.0 + float(k))) * (s - 8.0) / 4.0) * 4.0;
		vec2 r = q - c * s - o;
		if (r.x >= 0.0 && r.x < 4.0 + 20.0 * push && r.y >= 0.0 && r.y < 4.0 && h(c + 3.3) > 0.45) f = 0.85;
	}
	vec3 col = mix(vec3(0.80, 0.88, 0.95), vec3(0.90, 0.95, 0.99), drift * 2.0) * tone.rgb;
	COLOR = vec4(mix(col, vec3(1.0) * tone.rgb, f), max(a, f * 0.8) * much);
}
