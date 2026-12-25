shader_type spatial;
// the flashlight's cone in the mist
render_mode unshaded, fog_disabled, blend_add, depth_draw_never, cull_disabled, shadows_disabled;
global uniform vec4 torch_state; global uniform float scene_time;
uniform sampler2D noise_tex : filter_linear_mipmap, repeat_enable; uniform float gain = 1.0; uniform float len = 4.0; uniform float r0 = 0.021; uniform float slope = 0.30;
varying vec3 lp; varying vec3 wp;
void vertex() { lp = VERTEX; wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	float k = clamp(lp.y / len, 0.0, 1.0); float f = abs(dot(normalize(NORMAL), VIEW)); float r = r0 + slope * lp.y; float body = f * f * (r0 / r) * (0.35 + 0.65 * (r0 / r)); float n = texture(noise_tex, vec2(wp.x + wp.y * 0.6, wp.z - wp.y * 0.4) * 0.22 + scene_time * vec2(0.008, 0.013)).g;
	ALBEDO = vec3(1.0, 0.93, 0.80) * torch_state.x * gain * body * (0.55 + 0.9 * n) * (1.0 - smoothstep(0.55, 1.0, k));
}
