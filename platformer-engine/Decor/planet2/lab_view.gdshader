shader_type canvas_item;
render_mode unshaded;
// What the laboratory's windows look out on: the same water as outside at that depth (sea_water), the same bare peaks,
// and, not too deep, the builders' drowned towers with a lamp or two still lit.
#include "sea_rock.gdshaderinc"
#include "sea_water.gdshaderinc"
uniform vec2 cam = vec2(0.0);       // the middle of the view, in the world
uniform vec4 box = vec4(0.0);       // this pane in the world: x, y, width, height
uniform float towers = 1.0;         // 0: none (the deep windows)
uniform float ground = 330.0;       // how far under the pane's top the far seabed lies

void fragment() {
	vec2 w = floor((box.xy + UV * box.zw) / 2.0) * 2.0;
	float y = w.y - box.y;
	float bandy = band_at(w, TIME);
	vec3 col = water(bandy);
	for (int i = 0; i < 3; i++) {
		float f = float(i);
		float p = w.x - cam.x * (0.86 - 0.16 * f);
		float wide = 190.0 - 34.0 * f;
		float t = ground - 120.0 + f * 46.0 - floor((peaks(p / wide, 3.0 + f).y * (96.0 - 16.0 * f) + vnoise(vec2(p / 12.0, f)) * 14.0) / 2.0) * 2.0;
		if (y > t) col = peak_color(bandy, f * 0.8, peaks((p + (y - t) * 0.55) / wide, 3.0 + f).x > 0.0 && y - t < 200.0, y - t) * (0.95 - 0.09 * f);
		if (i == 1 && towers > 0.0) {                 // the drowned city, on the middle ridge
			float cell = 118.0;
			float n = floor(p / cell), at = floor((p - n * cell - 59.0) / 2.0) * 2.0, r = h21(vec2(n, 11.0));
			float tip = ground - 74.0 - floor(r * 38.0) * 2.0;
			float half_w = 8.0 + 2.0 * floor(5.0 * h21(vec2(n, 2.0)));
			float d = abs(at + 1.0);
			// stepped: a mast, a cap, the body, a broad foot
			float part = y < tip ? (y > tip - 18.0 ? 2.0 : 0.0) : (y < tip + 6.0 ? half_w - 6.0 : (y < tip + 12.0 ? half_w - 2.0 : (y > tip + 70.0 ? half_w + 6.0 : half_w)));
			if (r > 0.45 && d < part) {
				col = peak_color(bandy, 1.7, false, 99.0) * 0.7;
				if (at > part - 5.0 && y > tip) col *= 1.22;
				if (y > tip + 12.0 && mod(y - tip, 22.0) < 2.0) col *= 0.82;
				vec2 q = floor(vec2(at, y - tip) / vec2(6.0, 11.0));
				if (y > tip + 16.0 && d < half_w - 4.0 && h21(q + n * 3.0) > 0.84 && mod(y - tip, 11.0) < 4.0 && mod(at, 6.0) < 2.0) col = mix(col, vec3(0.3, 0.72, 0.66), 0.75);
			}
		}
	}
	// what drifts down for ever, thinly
	vec2 s = vec2(w.x - cam.x * 0.5 + sin(TIME * 0.4) * 8.0, w.y - TIME * 7.0);
	vec2 sc = floor(s / 70.0);
	vec2 sp = floor(vec2(h21(sc), h21(sc + 7.0)) * 33.0) * 2.0;
	if (h21(sc + 3.0) > 0.55 && all(lessThan(abs(s - sc * 70.0 - sp - 1.0), vec2(1.1)))) col = mix(col, vec3(0.4, 0.55, 0.58), 0.45);
	COLOR = vec4(col, 1.0);
}
