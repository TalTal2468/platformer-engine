shader_type canvas_item;
// Near the storm canyon the ground under the grass is granite, like the canyon's walls: full strength over
// zone.y .. zone.z (world x), breaking up in patches out to zone.x and zone.w. Green (grass) stays as it is.

uniform sampler2D rock : repeat_enable, filter_nearest;
uniform vec4 zone = vec4(5120.0, 9600.0, 16000.0, 19008.0);
uniform float tile = 192.0;

varying vec2 world;

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0)).xy;
}

float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }

float vnoise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x), f.y);
}

void fragment() {
	vec4 c = COLOR;                 // (already the texture times the modulate)
	if (c.a > 0.0 && c.r > c.g + 0.01) {
		float w = clamp(min((world.x - zone.x) / (zone.y - zone.x), (zone.w - world.x) / (zone.w - zone.z)), 0.0, 1.0);
		vec2 px = floor(world / 3.0);
		float n = vnoise(vec2(px.x / 16.0, px.y / 4.0)) * 0.7 + vnoise(px / 40.0 + 21.0) * 0.22 + hash(px) * 0.08;   // long beds of rock showing through the earth
		if (w > n) {
			// the beds wander from tile to tile, and whole stretches of rock are lighter or darker, so it never looks stamped
			vec2 q = px + vec2(floor(vnoise(px / 47.0 + 3.0) * 20.0), floor(vnoise(px / 23.0 + 9.0) * 6.0));
			vec3 r = texture(rock, (q * 3.0 + 0.5) / tile).rgb;
			r *= 0.88 + 0.2 * vnoise(px / 31.0 + 17.0) - 0.05 * step(0.93, hash(px + 7.0));
			if (vnoise(vec2(px.x / 3.0, px.y / 40.0) + 5.0) > 0.82) r *= 0.86;      // dark streaks running down
			float lum = dot(c.rgb, vec3(0.299, 0.587, 0.114));
			if (lum < 0.09) r *= 0.45;                                   // the dark outline stays dark
			if (w - n < 0.05) r *= 0.7;                                  // a dark rim round each patch of rock
			c.rgb = r;
		}
	}
	COLOR = c;
}
