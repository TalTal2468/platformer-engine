shader_type canvas_item;
render_mode unshaded, blend_add;
// The northern lights: three curtains of rays, in square pixels and a few steps of light.
uniform vec2 size = vec2(1152.0, 648.0);
uniform float px = 2.0;
uniform float power = 1.0;
uniform float slide = 0.0;

float hash(float n) { return fract(sin(n * 91.345) * 47453.5453); }
float noise(float x, float s) { float i = floor(x); float f = smoothstep(0.0, 1.0, fract(x)); return mix(hash(i + s * 57.0), hash(i + 1.0 + s * 57.0), f); }

void fragment() {
	vec2 g = floor(UV * size / px);
	vec2 at = g * px / size.y;
	at.x += slide;
	float dots = mod(g.x + g.y, 2.0) * 0.5;
	vec3 sum = vec3(0.0);
	for (int i = 0; i < 3; i++) {
		float f = float(i);
		float foot = 0.56 - f * 0.13 + 0.075 * sin(at.x * (3.1 + f * 1.3) + TIME * (0.13 + 0.05 * f) + f * 2.1) + 0.028 * sin(at.x * 9.0 - TIME * 0.31 + f * 4.0);
		float ray = 0.45 + 0.55 * noise(at.x * (46.0 - f * 9.0) + TIME * (0.5 - f * 0.4), f + 1.0);
		ray *= 0.25 + 0.75 * noise(at.x * 3.4 - TIME * 0.11 + f * 5.0, f + 9.0);
		float up = (foot - at.y) / (0.16 + 0.34 * ray);
		float v = up < 0.0 ? exp(up * 26.0) : pow(1.0 - min(up, 1.0), 1.8);
		v = floor(v * ray * (1.25 - f * 0.25) * 9.0 + dots) / 9.0;
		vec3 c = mix(vec3(0.24, 0.98, 0.62), vec3(0.18, 0.72, 0.9), smoothstep(0.1, 0.5, up));
		c = mix(c, vec3(0.62, 0.3, 0.95), smoothstep(0.4, 0.95, up));
		sum += c * v;
	}
	COLOR = vec4(sum * power * 0.62, 1.0);
}
