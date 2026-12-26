// written by tools/build_dunia.gd from ../sky.gdshader
shader_type spatial;
#define WORLD 1
// everything behind the last tree: a dark sky and what the lamps leave in the air in front of it
render_mode unshaded, fog_disabled, shadows_disabled, cull_disabled, depth_draw_never;
#include "res://lite/shaders/common.gdshaderinc"
void vertex() { POSITION = vec4(VERTEX.xy, -0.99999, 1.0); }      // OpenGL keeps the far end at -1
void fragment() {
	vec4 v = INV_PROJECTION_MATRIX * vec4(SCREEN_UV * 2.0 - 1.0, 0.5, 1.0); vec3 d = normalize((INV_VIEW_MATRIX * vec4(v.xyz, 0.0)).xyz);
	#if WORLD > 0
	vec3 base = lamps_ext[3].rgb * (0.55 + 0.35 * smoothstep(0.25, 0.0, d.y));
	#else
	vec3 base = vec3(0.0012, 0.0020, 0.0030) + dawn.rgb * (0.6 + 1.5 * smoothstep(0.35, -0.02, d.y));
	#endif
	ALBEDO = finish(air(base, CAMERA_POSITION_WORLD + d * 90.0, CAMERA_POSITION_WORLD), SCREEN_UV);
}
