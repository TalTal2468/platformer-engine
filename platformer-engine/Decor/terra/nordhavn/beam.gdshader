shader_type canvas_item;
// A picture in the dark, until the light of the harbour goes over it.
uniform vec2 size = vec2(1152.0, 648.0);
uniform vec2 lamp = vec2(900.0, 200.0);
uniform float angle = 3.14;
uniform float wide = 0.16;
uniform float dark = 0.2;                       // what is left of it without the beam
uniform vec3 night = vec3(0.45, 0.62, 1.0);

void fragment() {
	vec2 d = floor(SCREEN_UV * size / 2.0) * 2.0 - lamp;
	float off = abs(atan(sin(atan(d.y, d.x) - angle), cos(atan(d.y, d.x) - angle)));
	float near = 1.0 - smoothstep(80.0, 1500.0, length(d));
	float lit = (1.0 - smoothstep(wide * 0.45, wide, off)) * (0.45 + 0.75 * near);
	lit = floor(lit * 6.0 + 0.5) / 6.0;
	vec3 low = COLOR.rgb * mix(night, vec3(1.0), dark) * dark;
	COLOR.rgb = mix(low, COLOR.rgb * vec3(1.12, 1.06, 0.92), clamp(lit * (1.0 - dark), 0.0, 1.0));
}
