shader_type spatial;
// station, as the flashlight's shadow map sees it
render_mode unshaded, fog_disabled, shadows_disabled;
global uniform vec3 torch_at; global uniform vec3 torch_dir;
varying float d;
void vertex() { d = dot((MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz - torch_at, torch_dir) / 24.0; }
void fragment() { ALBEDO = vec3(floor(clamp(d, 0.0, 1.0) * 255.0) / 255.0, fract(clamp(d, 0.0, 0.9999) * 255.0), 0.0); }
