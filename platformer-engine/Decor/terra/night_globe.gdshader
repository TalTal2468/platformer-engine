shader_type canvas_item;
// Terra from orbit, mostly on its night side: the planet of planet_sphere.gdshader with the lights of its cities on.
uniform sampler2D surface : filter_nearest, repeat_enable;
uniform sampler2D clouds : filter_nearest, repeat_enable;
uniform sampler2D lights : filter_nearest, repeat_enable;
uniform float pixels = 160.0;
uniform float spin = 0.0;
uniform float turn = 0.0;            // which side of it we see
uniform vec2 flow = vec2(1.0, 0.0);
uniform vec3 sun = vec3(-0.5, -0.6, 0.62);
uniform vec4 atmosphere : source_color = vec4(0.45, 0.72, 1.0, 1.0);
uniform vec4 night : source_color = vec4(0.03, 0.04, 0.11, 1.0);
uniform float air = 3.0;
uniform float room = 1.0;

void fragment() {
	vec2 uv = (floor(UV * pixels) + 0.5) / pixels;
	vec2 p = (uv * 2.0 - 1.0) * room;
	float r2 = dot(p, p);
	float rim = 1.0 + 2.0 * air / pixels;
	if (r2 > rim * rim) discard;
	if (r2 > 1.0) {
		COLOR = vec4(atmosphere.rgb, 0.55);
	} else {
		vec3 n = vec3(p.x, p.y, sqrt(1.0 - r2));
		vec3 axis = normalize(vec3(flow.y, -flow.x, 0.0));
		vec3 m = n * cos(spin) + cross(axis, n) * sin(spin) + axis * dot(axis, n) * (1.0 - cos(spin));
		vec2 at = vec2(atan(m.x, m.z) / 6.2831853, asin(clamp(m.y, -1.0, 1.0)) / 3.14159265 + 0.5);
		at.x += turn;
		vec3 col = texture(surface, at).rgb;
		float cl = texture(clouds, vec2(at.x + spin * 0.05 + 0.3, at.y)).a;
		col = mix(col, vec3(0.96, 0.99, 1.0), cl);
		float light = dot(n, normalize(sun));
		float band = light > 0.5 ? 0.95 : (light > 0.25 ? 0.7 : (light > 0.05 ? 0.42 : (light > -0.15 ? 0.22 : 0.13)));
		col = mix(night.rgb, col, band);
		vec4 l = texture(lights, at);
		vec2 d = vec2(1.0 / 512.0, 1.0 / 256.0);
		vec3 halo = vec3(0.0);
		for (int i = -1; i <= 1; i++) for (int j = -1; j <= 1; j++) { vec4 q = texture(lights, at + d * vec2(float(i), float(j)) * 1.6); halo += q.rgb * q.a; }
		float dark = 1.0 - smoothstep(0.05, 0.4, light);
		col += (l.rgb * l.a * 0.62 + halo * 0.045) * dark * (1.0 - cl * 0.75);
		float edge = 1.0 - n.z;
		col = mix(col, atmosphere.rgb, smoothstep(0.55, 1.0, edge) * 0.6);
		COLOR = vec4(col, 1.0);
	}
}
