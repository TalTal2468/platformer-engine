// The colours of TRITUS's water by depth, in wavy-edged bands, and the bare peaks standing far off in it.
// Shared by the open sea (ocean_back) and what the laboratory's windows look out on (lab_view), so they always match.
vec3 water(float y) {
	vec3 a = vec3(0.35, 0.67, 0.69), b = vec3(0.2, 0.47, 0.53), c = vec3(0.115, 0.32, 0.41), d = vec3(0.062, 0.19, 0.27), e = vec3(0.036, 0.11, 0.165), f = vec3(0.02, 0.062, 0.1);
	if (y < 300.0) return mix(a, b, y / 300.0);
	if (y < 800.0) return mix(b, c, (y - 300.0) / 500.0);
	if (y < 1500.0) return mix(c, d, (y - 800.0) / 700.0);
	if (y < 2200.0) return mix(d, e, (y - 1500.0) / 700.0);
	return mix(e, f, clamp((y - 2200.0) / 800.0, 0.0, 1.0));
}
// which band of water a point is in: its depth, in steps
float band_at(vec2 w, float time) {
	float y = w.y + floor(sin(w.x * 0.045 + time * 0.7) + 0.7 * sin(w.x * 0.017 - time * 0.5) + 0.5) * 2.0;
	return floor(max(y, 0.0) / 58.0) * 58.0;
}
// a line of peaks with straight sides; y: its height 0..1, x: +1 on faces turned to the light
vec2 peaks(float p, float seed) {
	float i = floor(p), f = fract(p);
	float a = h21(vec2(i, seed)) * (mod(i, 2.0) < 1.0 ? 1.0 : 0.45), b = h21(vec2(i + 1.0, seed)) * (mod(i, 2.0) < 1.0 ? 0.45 : 1.0);
	return vec2(b > a ? 1.0 : -1.0, mix(a, b, f));
}
// the colour of a peak of row i standing in that water; top: how far under its edge the point is
vec3 peak_color(float bandy, float row, bool lit_face, float under) {
	vec3 c = mix(water(max(bandy, 0.0)), vec3(0.03, 0.12, 0.17), 0.14 + 0.2 * row) * (lit_face ? 1.06 : 0.97);
	return under < 3.0 ? c * 1.1 : c;
}
