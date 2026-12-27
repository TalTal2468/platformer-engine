shader_type canvas_item;
// Grey stone, as ARCADIA's boulders.
#include "sea_rock.gdshaderinc"
uniform bool ground = false;       // the seabed's own strata instead
varying vec2 world;
void vertex() { world = (MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0)).xy; }
void fragment() {
	vec2 w = floor(world / 2.0) * 2.0 + 1.0;
	float r = tile(floor(w / 2.0), 96.0).r;
	vec3 c = r > 0.4 ? vec3(0.55, 0.58, 0.58) : (r > 0.26 ? vec3(0.33, 0.36, 0.376) : (r > 0.23 ? vec3(0.38, 0.41, 0.42) : vec3(0.255, 0.28, 0.3)));
	if (vnoise(w / vec2(90.0, 44.0)) > 0.56) c *= 1.16;
	if (ground) c = strata(floor(world) + 0.5, world.y) * 0.8;
	COLOR = vec4(c, 1.0);
}
