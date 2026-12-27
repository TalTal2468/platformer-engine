shader_type canvas_item;
// The seabed: everything under a line of heights. A band of sand where ARCADIA has grass, strata under it; bare
// strata where it is steep.
#include "sea_rock.gdshaderinc"
uniform sampler2D heights : filter_nearest, repeat_disable;
uniform float x0 = 0.0;
uniform float step_px = 32.0;
uniform float count = 2.0;
varying vec2 world;

float height(float x) {
	float u = clamp((x - x0) / step_px, 0.0, count - 1.001);
	int i = int(floor(u));
	return mix(texelFetch(heights, ivec2(i, 0), 0).r, texelFetch(heights, ivec2(i + 1, 0), 0).r, fract(u));
}
vec3 sand(vec3 g, float d, float y) {
	vec3 c = g.g < 0.45 ? vec3(0.5, 0.44, 0.32) : (g.g < 0.54 ? vec3(0.63, 0.55, 0.39) : (g.g < 0.6 ? vec3(0.714, 0.62, 0.43) : vec3(0.8, 0.714, 0.52)));
	if (d < 2.0) c = vec3(0.88, 0.81, 0.62);
	vec3 wet = dot(c, vec3(0.4, 0.4, 0.2)) * vec3(0.66, 0.84, 0.84);             // grey-green, like the lake's
	return mix(c, wet, clamp(floor(y / 100.0) * 100.0 / 1100.0, 0.0, 0.9));
}
void vertex() { world = (MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0)).xy; }
void fragment() {
	vec2 w = floor(world) + 0.5;
	float top = floor(height(w.x));
	float d = floor(w.y - top);
	if (d < 0.0) discard;
	float slope = abs(height(w.x + 24.0) - height(w.x - 24.0)) / 48.0;
	float deep = 58.0 * (1.0 - smoothstep(0.75, 1.3, slope)) + floor(vnoise(vec2(w.x / 9.0, 3.0)) * 9.0);   // how thick the sand lies
	vec3 c;
	if (d < deep - 6.0 || (d < deep && mod(floor(w.x / 2.0) + floor(d / 2.0), 2.0) < 1.0)) {
		vec4 g = d < 32.0 ? tile(vec2(w.x, d), 0.0) : tile(vec2(w.x, d), 160.0);
		if (g.g <= g.r || g.a < 0.5) g = vec4(0.1, 0.596, 0.486, 1.0);
		c = sand(g.rgb, d, top);
	} else {
		c = strata(vec2(w.x, slope > 0.9 ? w.y : d), w.y);
		if (d < 3.0) c *= 1.5;
	}
	c *= mix(1.0, 0.3, smoothstep(120.0, 520.0, floor(d / 32.0) * 32.0));
	COLOR = vec4(c, 1.0);
}
