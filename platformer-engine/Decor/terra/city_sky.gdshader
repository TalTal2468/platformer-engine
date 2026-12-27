shader_type canvas_item;
render_mode unshaded;
// The sky over a city, in dithered bands: `stops` from its top down to where the land begins. CityDay sets the colours.
uniform vec3 stops[7];
uniform vec2 size = vec2(1152.0, 648.0);     // of the rect
uniform float top = 0.0;                     // where in it the bands begin (px)
uniform float foot = 600.0;                  // and end
uniform float px = 2.0;
const float BANDS = 30.0;

float bayer(vec2 p) {
	ivec2 q = ivec2(mod(p, 4.0));
	int m[16] = {0, 8, 2, 10, 12, 4, 14, 6, 3, 11, 1, 9, 15, 7, 13, 5};
	return (float(m[q.y * 4 + q.x]) + 0.5) / 16.0;
}

void fragment() {
	vec2 w = floor(UV * size / px);
	float t = clamp((w.y * px - top) / max(foot - top, 1.0), 0.0, 1.0);
	t = clamp(floor(t * BANDS + bayer(w)) / BANDS, 0.0, 1.0) * 6.0;
	int i = min(int(t), 5);
	COLOR = vec4(mix(stops[i], stops[i + 1], t - float(i)), 1.0);
}
