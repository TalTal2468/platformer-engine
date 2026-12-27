shader_type canvas_item;
// A plant rooted at the bottom of its picture, bending in the current by whole art pixels.
uniform float reach = 6.0;        // how far its tip moves (art pixels)
uniform float slow = 1.0;
varying float phase;
void vertex() { phase = MODEL_MATRIX[3].x * 0.013; }
void fragment() {
	vec2 size = 1.0 / TEXTURE_PIXEL_SIZE;
	float up = 1.0 - UV.y;
	float bend = sin(TIME * 0.9 * slow + phase + up * 3.0) + 0.4 * sin(TIME * 1.7 * slow + phase * 2.3 + up * 6.0);
	vec2 uv = UV;
	uv.x -= floor(bend * reach * up + 0.5) / size.x;
	COLOR = (uv.x < 0.0 || uv.x > 1.0) ? vec4(0.0) : texture(TEXTURE, uv) * COLOR;
}
