shader_type canvas_item;
// Pixel-art waterfall for a ColorRect: streaks of light and dark water pouring down, a foamy lip at the top,
// darker ragged edges. size must be the rect's size in pixels.

uniform vec2 size = vec2(192.0, 768.0);
uniform float pixel = 2.0;
uniform float speed = 260.0;
uniform vec4 dark : source_color = vec4(0.2, 0.47, 0.52, 1.0);
uniform vec4 mid : source_color = vec4(0.376, 0.694, 0.71, 1.0);
uniform vec4 light : source_color = vec4(0.80, 0.95, 0.94, 1.0);

float hash(float n) { return fract(sin(n * 91.345) * 47453.25); }

void fragment() {
	vec2 p = floor(UV * size / pixel) * pixel;
	float col = floor(p.x / (pixel * 2.0));               // streaks two art pixels wide
	float r = hash(col);
	float len = 40.0 + r * 90.0;
	float v = fract((p.y - TIME * speed * (0.85 + 0.3 * r)) / len + r);
	vec4 c = mid;
	if (v < 0.22) c = light;
	else if (v > 0.7) c = dark;
	// edges: ragged and darker
	float edge = min(p.x, size.x - pixel - p.x);
	float wobble = floor(hash(floor((p.y - TIME * speed) / 8.0) + col * 0.1) * 3.0) * pixel;
	if (edge < wobble) { COLOR = vec4(0.0); }
	else {
		if (edge < wobble + 6.0) c = mix(c, dark, 0.6);
		// the lip: water curling over the top in white
		float lip = 10.0 + floor(sin(p.x * 0.09 + TIME * 3.0) * 2.0) * pixel;
		if (p.y < lip) c = light;
		else if (p.y < lip + 6.0 && v < 0.6) c = light;
		COLOR = c;
	}
}
