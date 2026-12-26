// written by tools/build_dunia.gd from ../torch_glass.gdshader
shader_type spatial;
#define WORLD 2
render_mode unshaded, fog_disabled, cull_disabled, shadows_disabled;
#include "res://lite/shaders/common.gdshaderinc"
uniform sampler2D bones : filter_nearest, repeat_disable;
varying float e;
void vertex() {      // all of it hangs on one bone
	e = UV2.x; int k = int(CUSTOM1.x + 0.5); vec4 r0 = texelFetch(bones, ivec2(k, 0), 0), r1 = texelFetch(bones, ivec2(k, 1), 0), r2 = texelFetch(bones, ivec2(k, 2), 0); vec4 v = vec4(VERTEX, 1.0); VERTEX = vec3(dot(r0, v), dot(r1, v), dot(r2, v)); NORMAL = normalize(vec3(dot(r0.xyz, NORMAL), dot(r1.xyz, NORMAL), dot(r2.xyz, NORMAL)));
}
void fragment() { float f = clamp(dot(normalize(NORMAL), VIEW), 0.0, 1.0); ALBEDO = finish(mix(vec3(0.012, 0.014, 0.016), vec3(1.0, 0.95, 0.86) * e * (0.25 + 0.75 * f * f * f), torch_state.x), SCREEN_UV); }
