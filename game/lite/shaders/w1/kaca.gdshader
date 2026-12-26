// written by tools/build_dunia.gd from ../kaca.gdshader
shader_type spatial;
#define WORLD 1
// carriage window: rain creeping along it, the room mirrored faintly in the dark
render_mode unshaded, fog_disabled, shadows_disabled, blend_mix, depth_draw_never, cull_disabled;
#include "res://lite/shaders/common.gdshaderinc"
#include "res://lite/shaders/torch.gdshaderinc"
uniform sampler2D noise_tex : filter_linear_mipmap, repeat_enable; uniform int zone = 1;
varying vec3 wpos; varying vec3 wn;
void vertex() { wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; wn = normalize(mat3(MODEL_MATRIX) * NORMAL); }
void fragment() {
	vec2 u = abs(wn.x) > 0.5 ? vec2(wpos.z, wpos.y) : vec2(wpos.x, wpos.y); float run = scene_time * (abs(wn.x) > 0.5 ? 0.9 : 0.0);      // drops are blown back along the side windows
	vec2 q = vec2(u.x + u.y * 0.55, u.y - u.x * 0.10); float a = texture(noise_tex, vec2(q.x * 0.8 - run * 0.40, q.y * 13.0)).r, b = texture(noise_tex, vec2(q.x * 2.1 - run * 0.9, q.y * 23.0)).g; float c = texture(noise_tex, u * 7.0).b, m = texture(noise_tex, u * 0.9).r;
	float streak = smoothstep(0.60, 0.74, a) * smoothstep(0.42, 0.62, b) + 0.35 * smoothstep(0.72, 0.84, c); float mist = smoothstep(0.35, 0.8, m) * 0.5; mat4 L = lamps_of(zone); vec3 lit = (L[0].rgb + L[1].rgb + L[2].rgb) * 0.0011 + lamps_ext[3].rgb * 0.55; vec3 l; vec3 t = torch_light(wpos, normalize(wn * sign(dot(wn, CAMERA_POSITION_WORLD - wpos))), l);
	float f = pow(1.0 - abs(dot(normalize(CAMERA_POSITION_WORLD - wpos), wn)), 3.0);
	ALBEDO = finish((lit + t * 0.08) * (0.35 + 1.6 * streak + 0.3 * mist) + (L[0].rgb + L[1].rgb) * 0.0014 * f, SCREEN_UV); ALPHA = clamp(0.14 + 0.45 * streak + 0.16 * mist + 0.35 * f, 0.0, 0.85);
}
