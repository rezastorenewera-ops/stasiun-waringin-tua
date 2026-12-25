shader_type spatial;
// light caught by the wet air around a lamp; added after the tone curve, so the strength is in screen brightness
render_mode unshaded, fog_disabled, blend_add, depth_draw_never, shadows_disabled, cull_disabled;
uniform vec3 colour = vec3(1.0); uniform float energy = 1.0; uniform float size = 1.0;
void vertex() { MODELVIEW_MATRIX = VIEW_MATRIX * mat4(INV_VIEW_MATRIX[0], INV_VIEW_MATRIX[1], INV_VIEW_MATRIX[2], MODEL_MATRIX[3]); VERTEX *= size; }
void fragment() { float r = length(UV * 2.0 - 1.0); float f = max(1.0 - r, 0.0); ALBEDO = colour * energy * (f * f * 0.30 + pow(f, 6.0)); }
