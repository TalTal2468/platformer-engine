shader_type canvas_item;
// Sky for planet 1: one colour at the top of the screen fading to another at the horizon.
uniform vec4 top_color : source_color = vec4(0.33, 0.66, 0.76, 1.0);
uniform vec4 horizon_color : source_color = vec4(0.80, 0.91, 0.86, 1.0);
uniform float horizon : hint_range(0.0, 1.0) = 0.8;
void fragment() {
	float t = clamp(UV.y / horizon, 0.0, 1.0);
	t = floor(t * 12.0) / 12.0;   // banded, like pixel art
	COLOR = mix(top_color, horizon_color, t);
}
