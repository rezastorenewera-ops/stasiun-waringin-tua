// written by tools/build_dunia.gd from ../glow.gdshader
shader_type spatial;
#define WORLD 2
render_mode unshaded, fog_disabled, shadows_disabled;
#include "res://lite/shaders/common.gdshaderinc"
uniform vec3 colour = vec3(1.0); uniform float energy = 1.0;
void fragment() { float f = clamp(dot(normalize(NORMAL), VIEW), 0.0, 1.0); ALBEDO = finish(lin(colour) * energy * mix(0.55, 1.0, f), SCREEN_UV); }
