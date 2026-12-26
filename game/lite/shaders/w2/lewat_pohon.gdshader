// written by tools/build_dunia.gd from ../lewat_pohon.gdshader
shader_type spatial;
#define WORLD 2
// a row of trees against the night, sliding past; its outline comes from noise, its depth from where the row stands.  The slow parts are worked out per corner, and near rows are drawn first, so that what they cover costs nothing
render_mode unshaded, fog_disabled, shadows_disabled, cull_disabled;
#include "res://lite/shaders/common.gdshaderinc"
uniform sampler2D noise_tex : filter_linear_mipmap, repeat_enable; uniform float tall = 5.0; uniform float seed = 0.0;
varying vec3 wpos; varying float top_; varying vec3 light_; varying vec2 at;
void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
#if WORLD == 2
	at.x = wpos.x + wpos.z + seed * 31.0;
#else
	at.x = wpos.z - train.x + seed * 31.0;
#endif
	at.y = wpos.y + 1.3; float a = textureLod(noise_tex, vec2(at.x * 0.011, seed), 3.0).r, b = textureLod(noise_tex, vec2(at.x * 0.045, seed + 0.31), 5.0).g;
	top_ = tall * (0.18 + 0.9 * smoothstep(0.30, 0.72, a) + 0.45 * (b - 0.5));
#if WORLD == 2
	top_ *= smoothstep(0.0, 0.16, UV.x) * (1.0 - smoothstep(0.84, 1.0, UV.x));      // the row thins out instead of ending in a straight cut
	vec3 d = wpos - lamp_place(); light_ = lamps_ext[3].rgb * 0.9 + (lamps_ext[0].rgb + vec3(40.0, 37.0, 32.0) * train.w) * smoothstep(0.86, 0.99, dot(normalize(d), lamp_way())) * 1.6 / (60.0 + dot(d, d)) + train_light(wpos, normalize(CAMERA_POSITION_WORLD - wpos)) * 0.6;
#else
	light_ = lamps_ext[3].rgb * 0.45;
#endif
}
void fragment() {
	float x = at.x, y = at.y, leaf = texture(noise_tex, vec2(x * 0.55, y * 0.55 + seed)).b, edge = texture(noise_tex, vec2(x * 0.17, y * 0.09 + seed + 0.7)).b; if (y + (leaf - 0.5) * 1.3 > top_ + (edge - 0.5) * 1.5) discard;
	float e = texture(noise_tex, vec2(x * 0.9, y * 0.9)).r; if (leaf > 0.66 && y > top_ * 0.62 && e < 0.6) discard;      // sky between the outer branches only
	vec3 col = vec3(0.016, 0.026, 0.012) * (0.35 + 1.4 * e) * (0.5 + 0.8 * edge), light = light_;
#if WORLD != 2
	mat4 L = lamps_of(wpos.z > -14.5 ? 1 : wpos.z > -31.5 ? 2 : wpos.z > -48.5 ? 3 : 4); light += (L[0].rgb + L[1].rgb * 0.5) * 0.030 * exp(-abs(wpos.x) * 0.28) * exp(-y * 0.25) * step(-57.0, wpos.z);
	vec3 d = wpos - vec3(0.0, 1.4, -57.2); if (d.z < 0.0) light += lamps_ext[0].rgb * smoothstep(0.86, 0.99, -normalize(d).z) * 90.0 / (60.0 + dot(d, d));
#endif
	ALBEDO = finish(air(col * light, wpos, CAMERA_POSITION_WORLD), SCREEN_UV);
}
