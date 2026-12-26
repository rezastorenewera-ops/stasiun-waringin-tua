// written by tools/build_dunia.gd from ../lewat_tanah.gdshader
shader_type spatial;
#define WORLD 1
// the land the train runs through: gravel, sleepers, rails, wet grass, all sliding past under one plane
render_mode unshaded, fog_disabled, shadows_disabled;
#include "res://lite/shaders/common.gdshaderinc"
uniform sampler2D noise_tex : filter_linear_mipmap, repeat_enable;
varying vec3 wpos;
void vertex() { wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	vec2 g = vec2(wpos.x, wpos.z - train.x); vec3 n = texture(noise_tex, g * 0.23).rgb, n2 = texture(noise_tex, g * 1.1).rgb; float ax = abs(wpos.x); float blur = clamp(fwidth(g.y) * 1.2 + torch_state.y, 0.0, 1.0);
	vec3 col = mix(vec3(0.050, 0.046, 0.042) * (0.5 + n2.r), vec3(0.020, 0.030, 0.013) * (0.4 + 1.3 * n.g), smoothstep(1.75, 2.3, ax + 0.5 * n.r - 0.25)); float sl = smoothstep(0.5, 0.42, abs(fract(g.y / 0.62) - 0.5) * 2.6); col = mix(col, vec3(0.040, 0.026, 0.018), mix(sl, 0.35, blur) * step(ax, 1.25)); float rail = smoothstep(0.045, 0.03, abs(ax - 0.5335));
	col = mix(col, vec3(0.16, 0.15, 0.14), rail); mat4 L = lamps_of(wpos.z > -14.5 ? 1 : wpos.z > -31.5 ? 2 : wpos.z > -48.5 ? 3 : 4); vec3 win = (L[0].rgb + L[1].rgb * 0.5) * 0.010 * smoothstep(1.3, 2.4, ax) * exp(-max(ax - 2.2, 0.0) * 0.45) * (0.6 + 0.4 * sin(wpos.z * 3.88)) * step(-57.0, wpos.z);
	vec3 light = lamps_ext[3].rgb * 0.8 + win + train_light(wpos, vec3(0.0, 1.0, 0.0)) * (1.0 + 2.0 * rail);
	ALBEDO = finish(air(col * light, wpos, CAMERA_POSITION_WORLD), SCREEN_UV);
}
