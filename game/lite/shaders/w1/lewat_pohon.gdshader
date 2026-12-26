// written by tools/build_dunia.gd from ../lewat_pohon.gdshader
shader_type spatial;
#define WORLD 1
// a row of trees against the night, sliding past; its outline comes from noise, its depth from where the row stands
render_mode unshaded, fog_disabled, shadows_disabled, cull_disabled;
#include "res://lite/shaders/common.gdshaderinc"
uniform sampler2D noise_tex : filter_linear_mipmap, repeat_enable; uniform float tall = 5.0; uniform float seed = 0.0;
varying vec3 wpos;
void vertex() { wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
#if WORLD == 2
	float x = wpos.x + wpos.z + seed * 31.0;
#else
	float x = wpos.z - train.x + seed * 31.0;
#endif
	 float y = wpos.y + 1.3; float a = texture(noise_tex, vec2(x * 0.011, seed)).r, b = texture(noise_tex, vec2(x * 0.045, seed + 0.31)).g, c = texture(noise_tex, vec2(x * 0.21, y * 0.21 + seed)).b, e = texture(noise_tex, vec2(x * 0.9, y * 0.9)).r;
	float top = tall * (0.18 + 0.9 * smoothstep(0.30, 0.72, a) + 0.45 * (b - 0.5)) + (texture(noise_tex, vec2(x * 0.17, seed + 0.7)).b - 0.5) * 1.3 + (texture(noise_tex, vec2(x * 0.8, y * 0.35)).r - 0.5) * 0.7; if (y > top) discard; float gap = smoothstep(0.62, 0.70, c) * smoothstep(0.8, 2.0, y) * step(e, 0.55); if (gap > 0.5) discard;
#if WORLD == 2
	vec3 col = vec3(0.016, 0.026, 0.012) * (0.35 + 1.4 * e) * (0.5 + 0.8 * c); vec3 d = wpos - lamp_place(); vec3 light = lamps_ext[3].rgb * 0.9 + (lamps_ext[0].rgb + vec3(40.0, 37.0, 32.0) * train.w) * smoothstep(0.86, 0.99, dot(normalize(d), lamp_way())) * 1.6 / (60.0 + dot(d, d)) + train_light(wpos, normalize(CAMERA_POSITION_WORLD - wpos)) * 0.6;
#else
	vec3 col = vec3(0.016, 0.026, 0.012) * (0.35 + 1.4 * e) * (0.5 + 0.8 * c); mat4 L = lamps_of(wpos.z > -14.5 ? 1 : wpos.z > -31.5 ? 2 : wpos.z > -48.5 ? 3 : 4); vec3 win = (L[0].rgb + L[1].rgb * 0.5) * 0.030 * exp(-abs(wpos.x) * 0.28) * exp(-y * 0.25) * step(-57.0, wpos.z);
	vec3 light = lamps_ext[3].rgb * 0.45 + win; vec3 d = wpos - vec3(0.0, 1.4, -57.2); if (d.z < 0.0) light += lamps_ext[0].rgb * smoothstep(0.86, 0.99, -normalize(d).z) * 90.0 / (60.0 + dot(d, d));
#endif
	ALBEDO = finish(air(col * light, wpos, CAMERA_POSITION_WORLD), SCREEN_UV);
}
