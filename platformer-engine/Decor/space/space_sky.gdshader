shader_type canvas_item;
render_mode unshaded;
// The original star tile, repeated forever with each tile randomly flipped (as before), at three
// depths. SpaceBackground turns the tile into star_map: for every texel, its nearest star as
// (centre x, centre y, half size, random 0..1). Knowing each star lets it stay a crisp square while
// moving smoothly, twinkle on its own and now and then flash a little pixel cross.

uniform sampler2D star_map : filter_nearest, repeat_disable;
uniform float tile = 64.0;
uniform vec3 space_color;
uniform vec3 star_color;
uniform vec2 scroll;      // camera position, pixels
uniform vec2 drift;       // slow constant motion, pixels
uniform float clock;
uniform vec2 half_size;

uniform float twinkle : hint_range(0.0, 1.0) = 0.75;
uniform float sparkle : hint_range(0.0, 1.0) = 1.0;

// shooting star: head position and direction (view pixels), tail length, brightness (0 = none)
uniform vec2 comet_head;
uniform vec2 comet_dir = vec2(1.0, 0.0);
uniform float comet_tail = 60.0;
uniform float comet_light = 0.0;

varying vec2 pos;

void vertex() {
	pos = VERTEX - half_size;
}

vec4 hash42(vec2 p) {
	vec4 q = fract(p.xyxy * vec4(0.1031, 0.1030, 0.0973, 0.1099));
	q += dot(q, q.wzxy + 33.33);
	return fract((q.xxyz + q.yzzw) * q.zywx);
}

// Coverage of a box, softened over exactly one screen pixel so edges stay sharp but never shimmer.
float box(vec2 d, vec2 half_extent, float px) {
	vec2 c = clamp((half_extent - abs(d)) / px + 0.5, 0.0, 1.0);
	return c.x * c.y;
}

// keep: share of stars drawn; only_big: 1 = just the two-pixel stars
float stars(vec2 p, float seed, float keep, float only_big, float px) {
	vec2 id = floor(p / tile);
	vec2 local = p - id * tile;
	vec4 h = hash42(id + seed);
	if (h.x > 0.5) local.x = tile - local.x;
	if (h.y > 0.5) local.y = tile - local.y;
	vec4 star = texture(star_map, local / tile);
	vec4 r = hash42(id + seed + star.w * 917.0);
	float big = step(0.75, star.z);
	if (r.x > keep || big < only_big) return 0.0;
	vec2 d = local - star.xy;
	float light = box(d, vec2(star.z), px);
	// about half of the stars twinkle, each at its own pace
	float amount = twinkle * smoothstep(0.45, 1.0, r.y);
	light *= 1.0 - amount * (0.5 + 0.5 * sin(clock * mix(0.7, 2.6, r.z) + r.w * 6.2832));
	// some of the bigger stars flash a pixel cross every few seconds
	float flash = pow(max(sin(clock * mix(0.35, 0.8, r.w) + r.z * 6.2832), 0.0), 40.0) * sparkle * big * step(r.y, 0.22);
	float reach = star.z + 2.0 * flash;
	light = max(light, max(box(d, vec2(reach, 0.5), px), box(d, vec2(0.5, reach), px)) * step(0.02, flash) * 0.9);
	return light;
}

void fragment() {
	float px = max(fwidth(pos.x), fwidth(pos.y));
	float light = stars(pos + scroll * 0.07 + drift * 0.5, 41.0, 0.55, 0.0, px) * 0.38;    // far, dim
	light = max(light, stars(pos + scroll * 0.15 + drift, 0.0, 1.0, 0.0, px));             // the original layer
	light = max(light, stars(pos + scroll * 0.27 + drift * 1.8, 97.0, 0.16, 1.0, px));     // a few close ones

	if (comet_light > 0.0) {
		vec2 grid = floor(pos) + 0.5 - comet_head;   // drawn on the same one-pixel grid as the stars
		float back = -dot(grid, comet_dir);
		float side = abs(dot(grid, vec2(-comet_dir.y, comet_dir.x)));
		float along = clamp(back / comet_tail, 0.0, 1.0);
		float streak = step(-1.0, back) * step(back, comet_tail) * step(side, back < 6.0 ? 1.2 : 0.75);
		light = max(light, streak * ceil((1.0 - along) * 5.0) / 5.0 * comet_light);
	}
	COLOR = vec4(mix(space_color, star_color, light), 1.0);
}
