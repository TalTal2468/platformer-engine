shader_type canvas_item;
// The light of the hour on a city. Its pictures are painted at one time of day; this turns them to any other, and
// lets the lamps in the windows go on and off one by one. CityDay sets it all.
uniform vec3 gain = vec3(1.0);
uniform float curve = 1.0;                   // under 1 lifts what is dark
uniform float colour = 1.0;                  // how strong the colours are
uniform float lamps = 1.0;                   // how many of the lit windows are on
uniform float seek = 1.0;                    // 0: there are none in these pictures, it is all just things
uniform float bright = 0.78;               // and what counts as lit
uniform float pale = 0.2;                  // how little colour it may have
uniform vec3 glass = vec3(0.5, 0.68, 0.84);  // and a dark window in the light of day

float hash(vec2 p) { return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453); }

void fragment() {
	vec3 c = COLOR.rgb;
	float hi = max(c.r, max(c.g, c.b));
	float lo = min(c.r, min(c.g, c.b));
	float lit = seek * smoothstep(bright, bright + 0.12, hi) * smoothstep(pale, pale + 0.14, (hi - lo) / max(hi, 0.001));
	vec2 room = floor(UV / TEXTURE_PIXEL_SIZE / vec2(9.0, 11.0));
	float on = step(hash(room), lamps * 1.02 - 0.01);
	vec3 day = pow(c, vec3(curve)) * gain;
	day = mix(vec3(dot(day, vec3(0.3, 0.55, 0.15))), day, colour);
	vec3 pane = glass * (0.8 + 0.3 * hash(room + 3.0));
	COLOR.rgb = mix(day, mix(pane, c, on), lit);
}
