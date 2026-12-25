shader_type spatial;
// mist lit by the flashlight close to the lens, where the fog froxels are too coarse to hold a narrow cone
render_mode unshaded, fog_disabled, blend_add, depth_draw_never, cull_disabled, shadows_disabled;
#include "res://shaders/common.gdshaderinc"
global uniform vec4 torch_state;
uniform float gain = 1.0; uniform float len = 3.2; uniform float r0 = 0.021; uniform float slope = 0.30;
varying vec3 lp; varying vec3 wp;
void vertex() { lp = VERTEX; wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	if (CAMERA_POSITION_WORLD.y < 0.0) discard;
	float k = clamp(lp.y / len, 0.0, 1.0); float f = abs(dot(normalize(NORMAL), VIEW)); float r = r0 + slope * lp.y;
	float body = pow(f, 2.2) * (r0 / r) * (0.35 + 0.65 * (r0 / r)); float n = texture(noise_tex, vec2(wp.x + wp.y * 0.6, wp.z - wp.y * 0.4) * 0.22 + scene_time * vec2(0.008, 0.013)).g;
	ALBEDO = vec3(1.0, 0.93, 0.80) * torch_state.x * gain * body * (0.55 + 0.9 * n) * (1.0 - smoothstep(0.55, 1.0, k)); ALPHA = 1.0;
}
