shader_type canvas_item;
render_mode unshaded;
// The sea at dawn, in square pixels: rows of swell getting bigger towards us, the sun's road down the middle of it.
// On a ColorRect; its top edge is the horizon.
uniform vec2 size = vec2(3000.0, 200.0);     // of the rect
uniform float px = 2.0;
uniform float sun_x = 0.3;                   // across the screen
uniform float slide = 0.0;                   // how far we have travelled (px)
uniform vec4 far_color : source_color = vec4(0.86, 0.47, 0.45, 1.0);
uniform vec3 glint_color = vec3(1.0, 0.86, 0.6);
uniform vec4 near_color : source_color = vec4(0.13, 0.14, 0.31, 1.0);

float hash(vec2 p) { return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453); }

void fragment() {
	vec2 w = floor(UV * size / px);
	float down = w.y * px / size.y;
	float row = floor(w.y / 2.0);                                            // a ripple is one art pixel high, every other row
	float crest = step(mod(w.y, 2.0), 0.5);
	float big = 5.0 + floor(down * 22.0);                                    // how long they are
	float x = w.x + floor(slide / px * (0.15 + down)) + floor(TIME * (1.0 + hash(vec2(row, 3.0)) * 2.0)) * (mod(row, 2.0) * 2.0 - 1.0) + floor(hash(vec2(row, 7.0)) * 90.0);
	float wave = hash(vec2(floor(x / big), row));
	float step_down = floor(pow(down, 0.7) * 10.0 + 0.5 * mod(w.x + w.y, 2.0)) / 10.0;
	vec3 c = mix(far_color.rgb, near_color.rgb, clamp(step_down, 0.0, 1.0));
	if (crest > 0.5 && wave > 0.8) c = mix(c, far_color.rgb, 0.45);
	if (crest > 0.5 && wave < 0.14) c *= 0.8;
	float off = abs(SCREEN_UV.x - sun_x) / (0.02 + down * 0.07);
	float glint = hash(vec2(floor(x / (big * 0.5)), row + floor(TIME * 2.0) * 7.0));
	if (crest > 0.5 && glint > 0.3 + off * 0.45) c = mix(c, glint_color, 0.9 - 0.4 * down);
	COLOR = vec4(c, 1.0);
}
