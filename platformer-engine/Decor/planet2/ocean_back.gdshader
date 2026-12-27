shader_type canvas_item;
// Everything behind the level, in ARCADIA's flat, banded style: the sky with its clouds, the swell rolling behind
// the waterline, and under it the water in wavy-edged bands, darker with depth, with bare peaks standing far off.
#include "sea_rock.gdshaderinc"
#include "sea_water.gdshaderinc"
uniform sampler2D heights : filter_nearest, repeat_disable;
uniform sampler2D clouds : filter_nearest, repeat_disable;
uniform float x0 = 0.0;
uniform float step_px = 32.0;
uniform float count = 2.0;
uniform vec2 cam = vec2(0.0);       // the middle of the view, in the world
uniform vec2 view = vec2(1152.0, 648.0);   // how much of the world is in view
uniform vec3 top_color = vec3(0.33, 0.66, 0.76);
uniform vec3 horizon_color = vec3(0.80, 0.91, 0.86);
uniform vec3 light = vec3(1.0);     // the time of day's tint
uniform vec2 sun = vec2(0.6, 300.0);       // across the view (0..1), and px over the waterline

float height(float x) {
	float u = clamp((x - x0) / step_px, 0.0, count - 1.001);
	int i = int(floor(u));
	return mix(texelFetch(heights, ivec2(i, 0), 0).r, texelFetch(heights, ivec2(i + 1, 0), 0).r, fract(u));
}
void fragment() {
	vec2 w = floor((cam + (UV - 0.5) * view) / 2.0) * 2.0;
	vec3 col;
	if (w.y < 0.0) {
		float h = -w.y;
		col = mix(horizon_color, top_color, floor(clamp(h / 560.0, 0.0, 1.0) * 12.0) / 12.0);
		vec2 s = vec2(w.x - cam.x - (sun.x - 0.5) * view.x, h - sun.y);
		float r = length(floor(s / 4.0) * 4.0);
		if (r < 30.0) col = vec3(1.0, 0.97, 0.84); else if (r < 52.0) col = mix(col, vec3(1.0, 0.95, 0.78), 0.3);
		vec2 cs = vec2(textureSize(clouds, 0));
		vec2 q = floor(vec2(w.x - cam.x * 0.95 + TIME * 6.0, 470.0 - h) / 2.0);
		if (q.y >= 0.0 && q.y < cs.y) {
			vec4 c = texelFetch(clouds, ivec2(int(mod(q.x, cs.x)), int(q.y)), 0);
			if (c.a > 0.5) col = c.rgb * mix(light, vec3(1.0), 0.15);
		}
		// the swell behind the waterline: row before row, each rolling its own way
		for (int i = 0; i < 5; i++) {
			float f = float(i);
			float p = w.x - cam.x * (0.88 - 0.17 * f);
			float roll = sin(p * (0.036 - 0.005 * f) + TIME * (0.5 + 0.16 * f) + f * 2.1) + 0.6 * sin(p * 0.021 - TIME * (0.4 + 0.1 * f) + f);
			float t = 46.0 - f * 9.0 + floor(roll * (0.6 + 0.32 * f) + 0.5) * 2.0;
			if (h < t) {
				col = mix(vec3(0.56, 0.79, 0.79), vec3(0.35, 0.67, 0.69), f / 4.0) * light;
				if (h >= t - 2.0) col = mix(col, vec3(0.78, 0.94, 0.92) * light, 0.2 + 0.16 * f);
				else if (h21(vec2(floor((p + TIME * 8.0) / 16.0), f * 7.0 + floor(TIME * 0.7))) > 0.88 && fract((p + TIME * 8.0) / 16.0) < 0.4 && h >= t - 6.0) col = mix(col, vec3(0.78, 0.94, 0.92), 0.5);
			}
		}
	} else {
		float bandy = band_at(w, TIME);
		col = water(bandy);
		// peaks of the seabed, far and nearer, standing a little over the ground here
		for (int i = 0; i < 2; i++) {
			float f = float(i);
			float p = w.x - cam.x * (0.78 - 0.26 * f);
			vec2 k = peaks(p / (150.0 - 30.0 * f), 3.0 + f);
			float t = height(mix(cam.x, w.x, 0.5 + 0.25 * f)) - 190.0 + f * 110.0 - floor((k.y * 170.0 + vnoise(vec2(p / 12.0, f)) * 14.0) / 2.0) * 2.0 + (cam.y - height(cam.x)) * (0.2 - 0.1 * f);
			if (w.y > t) {
				col = peak_color(bandy, f, peaks((p + (w.y - t) * 0.55) / (150.0 - 30.0 * f), 3.0 + f).x > 0.0 && w.y - t < 260.0, w.y - t);
			}
		}
		// shafts of light, faint, swaying
		float slant = w.x + w.y * 0.38 - cam.x * 0.25 + sin(TIME * 0.4) * 12.0;
		float cell = floor(slant / 210.0);
		float in_cell = slant - cell * 210.0;
		float wide = 22.0 + 46.0 * h21(vec2(cell, 5.0));
		if (in_cell < wide + w.y * 0.05) col += vec3(0.05, 0.065, 0.06) * (1.0 - clamp(bandy / 1000.0, 0.0, 1.0)) * (0.7 + 0.3 * sin(TIME * 0.8 + cell));
		col *= mix(light, vec3(1.0), clamp(bandy / 1500.0, 0.0, 1.0));
	}
	COLOR = vec4(col, 1.0);
}
