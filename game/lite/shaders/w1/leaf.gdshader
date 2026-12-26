// written by tools/build_dunia.gd from ../leaf.gdshader
shader_type spatial;
#define WORLD 1
render_mode unshaded, fog_disabled, shadows_disabled, cull_disabled;
#include "res://lite/shaders/common.gdshaderinc"
varying float shade; varying vec4 tint; varying vec4 e; varying vec3 wpos;
void vertex() { vec3 w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; float h = clamp(w.y * 0.35, 0.0, 1.6); float g = sin(scene_time * 1.1 + w.x * 0.6 + w.z * 0.45) * 0.55 + sin(scene_time * 2.7 + w.z * 1.7 + w.x) * 0.22; VERTEX += vec3(0.030, -0.012, 0.018) * g * h; wpos = w; shade = 0.7 + 0.6 * hash21(floor(w.xz * 3.0)); tint = CUSTOM0; e = COLOR; }
void fragment() {
	vec3 light = (lamps_ext * lamp_e(e)).rgb; vec3 d = wpos - torch_at; float len = length(d), c = dot(d, torch_dir) / max(len, 0.05); if (c > 0.892) light += torch_beam.rgb * 0.5 * pow(max(len, 0.05), -1.45) * smoothstep(0.892, 0.97, c);
	ALBEDO = finish(air(tint.rgb * shade * light, wpos, CAMERA_POSITION_WORLD), SCREEN_UV);
}
