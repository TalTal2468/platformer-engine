shader_type canvas_item;
render_mode blend_add, unshaded;
// What shines in Retrania's pictures (<layer>_neon.png): the colour as it is drawn, and in its alpha HOW it shines -
// 1.0 steady, 0.9 a window (someone switches it on and off), 0.8 light running up, 0.7 light running down, 0.6 breathing,
// 0.5 a tired sign flickering, 0.4 a screen with pictures on it, 0.3 a red beacon.
uniform float power = 1.0;

float hash(vec2 p) { return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453); }

void fragment() {
	vec4 t = texture(TEXTURE, UV);
	if (t.a < 0.2) discard;
	vec2 px = floor(UV / TEXTURE_PIXEL_SIZE);
	float k = 0.95;
	vec3 c = t.rgb;
	if (t.a < 0.35) {
		k = step(0.55, fract(TIME * 0.6 + hash(floor(px / 30.0)))) * 1.3;
	} else if (t.a < 0.45) {
		vec2 q = floor(px / 2.0);
		float show = floor(TIME * 0.12 + hash(floor(px / 160.0)) * 3.0);
		float kind = mod(show, 3.0);
		float s = kind < 1.0 ? sin(q.x * 0.35 + TIME * 1.4) + sin(q.y * 0.3 - TIME * 1.9)
			: (kind < 2.0 ? 2.0 * sin(length(q - floor(q / 40.0) * 40.0 - 20.0) * 0.55 - TIME * 3.0)
			: 2.0 * sin(q.y * 0.5 + floor(sin(q.x * 0.6) * 3.0) - TIME * 4.0));
		c = s > 0.7 ? mix(c, vec3(1.0), 0.55) : (s > -0.5 ? c : c.brg * 0.45);
		k = 0.8 * (mod(px.y, 3.0) < 1.0 ? 0.6 : 1.0) * (0.55 + 0.45 * step(0.03, fract(TIME * 0.12)));
	} else if (t.a < 0.55) {
		k = hash(vec2(floor(TIME * 11.0), floor(px.x / 60.0))) < 0.13 ? 0.2 : 1.0;
	} else if (t.a < 0.65) {
		k = 0.65 + 0.4 * sin(TIME * 1.8 + px.x * 0.013);
	} else if (t.a < 0.75) {
		k = 0.35 + 0.9 * pow(fract(-px.y / 70.0 + TIME * 0.55), 3.0);
	} else if (t.a < 0.85) {
		k = 0.35 + 0.9 * pow(fract(px.y / 70.0 + TIME * 0.55), 3.0);
	} else if (t.a < 0.95) {
		vec2 cell = floor(px / vec2(4.0, 5.0));
		k = fract(hash(cell) + TIME * (0.015 + 0.03 * hash(cell + 7.0))) < 0.75 ? 1.0 : 0.08;
	}
	COLOR = vec4(c * k * power, 1.0);
}
