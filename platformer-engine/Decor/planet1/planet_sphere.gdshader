shader_type canvas_item;
// A turning pixel-art planet drawn on a square: the surface map wrapped round a sphere, a cloud layer turning a
// little faster, shading in bands from a sun, and a thin glow of atmosphere round the edge.

uniform sampler2D surface : filter_nearest, repeat_enable;
uniform sampler2D clouds : filter_nearest, repeat_enable;
uniform float pixels = 160.0;        // art pixels across the planet
uniform float spin = 0.0;            // how far the surface has slid by (radians)
uniform vec2 flow = vec2(1.0, 0.0);  // the way the surface slides across the screen
uniform vec3 sun = vec3(-0.5, -0.6, 0.62);
uniform vec4 atmosphere : source_color = vec4(0.55, 0.92, 0.95, 1.0);
uniform vec4 night : source_color = vec4(0.03, 0.05, 0.1, 1.0);
uniform float locked = 0.0;           // 1 = a dim blue ghost of itself (a planet not open yet, on the star map)
uniform float air = 3.0;              // how thick the glow past the edge is (art pixels)
uniform float room = 1.0;             // over 1 leaves room for that glow inside the square

void fragment() {
	vec2 uv = (floor(UV * pixels) + 0.5) / pixels;
	vec2 p = (uv * 2.0 - 1.0) * room;
	float r2 = dot(p, p);
	float rim = 1.0 + 2.0 * air / pixels;
	if (r2 > rim * rim) discard;
	if (r2 > 1.0) {
		COLOR = vec4(mix(atmosphere.rgb, vec3(0.2, 0.35, 0.5), locked), 0.55);         // the atmosphere showing past the edge
	} else {
		vec3 n = vec3(p.x, p.y, sqrt(1.0 - r2));
		vec3 axis = normalize(vec3(flow.y, -flow.x, 0.0));     // turning about this slides the surface along flow
		vec3 m = n * cos(spin) + cross(axis, n) * sin(spin) + axis * dot(axis, n) * (1.0 - cos(spin));
		float lon = atan(m.x, m.z) / 6.2831853;
		float lat = asin(clamp(m.y, -1.0, 1.0)) / 3.14159265 + 0.5;
		vec3 col = texture(surface, vec2(lon, lat)).rgb;
		float cl = texture(clouds, vec2(lon + spin * 0.05 + 0.3, lat)).a;
		col = mix(col, vec3(0.96, 0.99, 1.0), cl);
		float light = dot(n, normalize(sun));
		float band = light > 0.45 ? 1.0 : (light > 0.15 ? 0.8 : (light > -0.1 ? 0.55 : 0.25));
		col = mix(night.rgb, col, band);
		float edge = 1.0 - n.z;
		col = mix(col, atmosphere.rgb, smoothstep(0.55, 1.0, edge) * 0.6);
		float grey = dot(col, vec3(0.3, 0.55, 0.15));
		col = mix(col, vec3(0.05, 0.09, 0.17) + grey * vec3(0.16, 0.26, 0.36), locked);
		COLOR = vec4(col, 1.0);
	}
}
