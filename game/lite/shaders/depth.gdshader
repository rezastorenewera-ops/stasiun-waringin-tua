shader_type spatial;
// station, as the flashlight's shadow map sees it
render_mode unshaded, fog_disabled, shadows_disabled;
global uniform vec3 torch_at; global uniform vec3 torch_dir;
#include "res://lite/shaders/far.gdshaderinc"
varying float d;
void vertex() { d = dot((MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz - torch_at, torch_dir) / 24.0; }
void fragment() { ALBEDO = far_out(d); }
