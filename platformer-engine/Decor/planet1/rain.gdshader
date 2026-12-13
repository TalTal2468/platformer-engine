// Rain over the whole view, drawn in the world so it stays put as the camera moves: thin slanted streaks in
// whole art pixels, a near layer (long, quick, brighter) and a far one (short, slower, fainter), and a grey-blue
// tint that dims everything while it rains. intensity 0..1 fades it all in and out. Rain (rain.gd) keeps
// origin and size matched to the view.
shader_type canvas_item;

uniform float intensity = 0.0;
uniform vec2 origin = vec2(0.0);           // world position of the rect's top-left corner
uniform vec2 size = vec2(1152.0, 648.0);   // the rect's size in world pixels
uniform float px = 2.0;                    // one art pixel, in world pixels
uniform float slant = 0.22;                // sideways per pixel of fall (the wind)
uniform vec4 drop_color : source_color = vec4(0.8, 0.88, 0.93, 1.0);
uniform vec4 tint : source_color = vec4(0.16, 0.2, 0.28, 0.3);

float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }

// 1 where a streak of this layer covers art pixel p. Streaks run along slanted columns; each column has a drop
// once every `period` pixels at most, `density` of the time.
float streaks(vec2 p, float speed, float period, float len, float density, float seed) {
	float col = floor(p.x - p.y * slant);
	float h = hash(vec2(col, seed));
	float local = (p.y - TIME * speed + h * period) / period;
	float cycle = floor(local);
	float into = fract(local) * period;
	return step(into, len) * step(hash(vec2(col, cycle * 1.37 + seed * 11.0)), density * intensity);
}

void fragment() {
	vec2 p = floor((origin + UV * size) / px);
	float near = streaks(p, 120.0, 41.0, 6.0, 0.26, 1.0);
	float far = streaks(p + vec2(23.0, 0.0), 70.0, 25.0, 3.0, 0.4, 2.0);
	vec4 c = vec4(tint.rgb, tint.a * intensity);
	if (far > 0.5) c = vec4(mix(tint.rgb, drop_color.rgb, 0.55), max(c.a, 0.3 * intensity));
	if (near > 0.5) c = vec4(drop_color.rgb, 0.5 * intensity);
	COLOR = c;
}
