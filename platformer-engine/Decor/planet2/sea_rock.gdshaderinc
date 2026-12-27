// TRITUS's ground is ARCADIA's own terrain picture (its strata, dots and tufts) in the colours of a seabed.
uniform sampler2D atlas : filter_nearest, repeat_disable;       // Assets/Planet1/terrain.png
float h21(vec2 p) { p = fract(p * vec2(123.34, 345.45)); p += dot(p, p + 34.345); return fract(p.x * p.y); }
float vnoise(vec2 p) {
	vec2 i = floor(p), f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(h21(i), h21(i + vec2(1, 0)), f.x), mix(h21(i + vec2(0, 1)), h21(i + vec2(1, 1)), f.x), f.y);
}
// row: the top of a 32 px row in the picture
vec4 tile(vec2 w, float row) { return texelFetch(atlas, ivec2(int(mod(w.x, 64.0)), int(row + mod(w.y, 32.0))), 0); }
// the strata: brown as on ARCADIA near the surface, slate further down
vec3 strata(vec2 w, float y) {
	vec3 c = tile(w, 96.0).rgb;
	if (c.g > c.r) c = vec3(0.275, 0.165, 0.133);
	float l = dot(c, vec3(0.4, 0.4, 0.2));
	return mix(c, l * vec3(0.95, 1.2, 1.32), clamp(floor(y / 150.0) * 150.0 / 1200.0, 0.0, 1.0));
}
