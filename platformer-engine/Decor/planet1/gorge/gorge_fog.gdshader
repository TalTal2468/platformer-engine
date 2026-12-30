shader_type canvas_item;
// The fog in the gorge, in big square pixels that lie still in the world. It thins round every light (xy where, z how far, w how warm).
uniform vec4 lights[16];
uniform int many = 0;
uniform vec2 corner;
uniform vec2 size;
uniform float time = 0.0;
uniform float depth = 0.6;
uniform vec2 bank = vec2(300.0, 900.0);        // from here down it gets thicker, until here
uniform float thick = 0.0;                     // in the hall: thick everywhere
uniform vec3 pale : source_color = vec3(0.74, 0.83, 0.91);
uniform vec3 deep : source_color = vec3(0.4, 0.5, 0.64);

float dice(vec2 p) { return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453); }
float cloud(vec2 p) {
	vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(dice(i), dice(i + vec2(1.0, 0.0)), f.x), mix(dice(i + vec2(0.0, 1.0)), dice(i + vec2(1.0, 1.0)), f.x), f.y);
}

void fragment() {
	vec2 w = floor((corner + UV * size) / 8.0) * 8.0;
	float n = 0.6 * cloud(w / vec2(420.0, 130.0) + vec2(time * 0.05, 0.0)) + 0.4 * cloud(w / vec2(170.0, 60.0) - vec2(time * 0.09, 0.3));
	float a = depth * smoothstep(bank.x, bank.y, w.y + (n - 0.5) * 500.0);
	a = max(a * (0.55 + 0.75 * n), thick * (0.9 + 0.1 * n));
	float open = 0.0; float warm = 0.0;
	for (int i = 0; i < many; i++) {
		float d = distance(w, lights[i].xy) / lights[i].z;
		open = max(open, 1.0 - smoothstep(0.45, 1.0, d + (n - 0.5) * 0.25));
		warm += lights[i].w * max(0.0, 1.0 - d * 0.8);
	}
	a *= 1.0 - 0.94 * open;
	a = floor(a * 14.0 + 0.5) / 14.0;
	vec3 c = mix(pale, deep, clamp(w.y / 2600.0, 0.0, 1.0) * 0.8 + thick * 0.2);
	c = mix(c, vec3(1.0, 0.8, 0.5), floor(clamp(warm, 0.0, 1.0) * 6.0) / 6.0 * 0.45);
	COLOR = vec4(c * COLOR.rgb, clamp(a, 0.0, 0.97) * COLOR.a);
}
