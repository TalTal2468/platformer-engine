shader_type canvas_item;
// Pixel-art water for a ColorRect: a rippling surface line, darker with depth, small glints drifting by.
// size must be the rect's size in pixels (WaterPool sets it).

uniform vec2 size = vec2(256.0, 256.0);
uniform float pixel = 2.0;
uniform vec4 surface_color : source_color = vec4(0.78, 0.94, 0.92, 1.0);
uniform vec4 shallow_color : source_color = vec4(0.376, 0.694, 0.71, 0.88);   // the colour at the bottom of the lake in the background
uniform vec4 deep_color : source_color = vec4(0.2, 0.47, 0.52, 0.97);
uniform float depth_fade = 220.0;

float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }

void fragment() {
	vec2 p = floor(UV * size / pixel) * pixel;          // snap to the art's pixel grid
	float wave = floor((sin(p.x * 0.045 + TIME * 1.4) + sin(p.x * 0.11 - TIME * 2.2) * 0.6) * 1.2 + 0.5) * pixel;
	float y = p.y - 4.0 - wave;
	if (y < 0.0) {
		COLOR = vec4(0.0);
	} else if (y < pixel) {
		COLOR = surface_color;
	} else {
		float d = clamp(y / depth_fade, 0.0, 1.0);
		d = floor(d * 5.0) / 5.0;                        // banded, like the sky
		vec4 c = mix(shallow_color, deep_color, d);
		if (y < pixel * 3.0) c.rgb = mix(c.rgb, surface_color.rgb, 0.3);      // a lit band just under the surface
		// glints: short light dashes that drift sideways, only near the top
		vec2 cell = vec2(floor((p.x + TIME * 10.0) / 14.0), floor(y / 6.0));
		if (y < 70.0 && hash(cell) > 0.93 && fract((p.x + TIME * 10.0) / 14.0) < 0.45) {
			c.rgb = mix(c.rgb, surface_color.rgb, 0.75);
		}
		COLOR = c;
	}
}
