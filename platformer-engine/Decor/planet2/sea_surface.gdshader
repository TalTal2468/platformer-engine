shader_type canvas_item;
// The waterline, as ARCADIA's water has it: a rippling pale line, a lit band under it, square glints drifting by.
varying vec2 world;
float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
void vertex() { world = (MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0)).xy; }
void fragment() {
	vec2 p = floor(world / 2.0) * 2.0;
	float wave = floor((sin(p.x * 0.045 + TIME * 1.4) + sin(p.x * 0.11 - TIME * 2.2) * 0.6) * 1.2 + 0.5) * 2.0;
	float y = p.y - wave;
	vec4 c = vec4(0.0);
	if (y >= 0.0 && y < 2.0) c = vec4(0.78, 0.94, 0.92, 1.0);
	else if (y >= 2.0) {
		if (p.y < 0.0) c = vec4(0.35, 0.67, 0.69, 1.0);
		if (y < 6.0) c = vec4(0.62, 0.86, 0.86, 0.75);
		vec2 cell = vec2(floor((p.x + TIME * 10.0) / 14.0), floor(y / 6.0));
		if (y < 70.0 && hash(cell) > 0.94 && fract((p.x + TIME * 10.0) / 14.0) < 0.45) c = vec4(0.78, 0.94, 0.92, 0.75);
	}
	COLOR = c;
}
