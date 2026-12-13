// The distant lake, drawn like the water in the level (water.gdshader) but far away: a rippling light
// surface line, glints drifting the same way, and each row of the reflections swaying by a whole pixel.
shader_type canvas_item;

uniform float waterline = 0.16;   // where the water starts, as a fraction of the picture's height
uniform vec4 surface_color : source_color = vec4(0.78, 0.92, 0.9, 1.0);
uniform float speed = 1.4;

float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }

void fragment() {
	vec2 tex_size = 1.0 / TEXTURE_PIXEL_SIZE;
	vec2 p = floor(UV * tex_size);                // art pixel
	float wl = floor(waterline * tex_size.y);
	vec2 uv = UV;
	float y = p.y - wl;
	if (y > 0.0) {
		float shift = floor(sin(TIME * speed + p.y * 0.85) * 1.4 + 0.5);
		uv.x = fract(uv.x + shift * TEXTURE_PIXEL_SIZE.x);
	}
	vec4 c = texture(TEXTURE, uv);
	// the surface line, rippling like the level's water (at half the size: it is further away)
	float wave = floor((sin(p.x * 0.09 + TIME * 1.4) + sin(p.x * 0.22 - TIME * 2.2) * 0.6) * 0.6 + 0.5);
	if (y == wave) {
		c = surface_color;
	} else if (y > max(wave, 0.0) + 1.0) {
		// glints: short light dashes drifting sideways, like the level's water, thinning out with distance down
		float drift = p.x + TIME * 5.0;
		vec2 cell = vec2(floor(drift / 9.0), floor(y / 4.0));
		if (hash(cell) > 0.9 - y * 0.001 && fract(drift / 9.0) < 0.4 && mod(y, 4.0) == 1.0) {
			c.rgb = mix(c.rgb, surface_color.rgb, 0.6);
		}
	}
	COLOR = c;
}
