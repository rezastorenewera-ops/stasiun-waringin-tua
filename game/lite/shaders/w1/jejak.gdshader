// written by tools/build_dunia.gd from ../jejak.gdshader
shader_type spatial;
#define WORLD 1
// a wet footprint on the platform: darker than the floor, with a little of the morning sky lying in it
render_mode unshaded, fog_disabled, shadows_disabled, blend_mix, depth_draw_never;
#include "res://lite/shaders/common.gdshaderinc"
varying vec3 wpos; varying float wet;
void vertex() { wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; wet = INSTANCE_CUSTOM.r; }
void fragment() {
	vec2 p = (UV - 0.5) * vec2(2.0, 2.0); float sole = 1.0 - smoothstep(0.75, 1.0, length((p - vec2(0.06, -0.28)) / vec2(0.62, 0.46))); float heel = 1.0 - smoothstep(0.72, 1.0, length((p - vec2(-0.02, 0.62)) / vec2(0.44, 0.32))); float arch = 1.0 - smoothstep(0.7, 1.0, length((p - vec2(0.24, 0.22)) / vec2(0.26, 0.48))); float m = max(sole, max(heel, arch * 0.9));
	for (int i = 0; i < 5; i++) { float a = float(i); m = max(m, 1.0 - smoothstep(0.6, 1.0, length((p - vec2(-0.46 + a * 0.235, -0.80 - 0.10 * sin((a + 0.3) * 0.75))) / vec2(0.115, 0.125)))); }
	vec3 v = normalize(CAMERA_POSITION_WORLD - wpos); float fr = 0.04 + 0.96 * pow(1.0 - max(v.y, 0.0), 5.0); vec3 col = lamps_ext[3].rgb * (0.010 + fr * 0.16) + dawn.rgb * fr * 7.0 + lamps_ext[1].rgb * (glint(vec3(0.0, 1.0, 0.0), v, normalize(vec3(0.55, 2.80, 3.55) - wpos), 0.42, 0.04) + glint(vec3(0.0, 1.0, 0.0), v, normalize(vec3(0.55, 2.85, 10.5) - wpos), 0.42, 0.04)) * 0.55 + torch_beam.rgb * smoothstep(0.90, 0.985, dot(normalize(wpos - torch_at), torch_dir)) * 0.0006;
	ALBEDO = finish(air(col, wpos, CAMERA_POSITION_WORLD), SCREEN_UV); ALPHA = m * wet;
}
