shader_type spatial;
render_mode diffuse_lambert, specular_schlick_ggx, cull_disabled;
#include "res://shaders/common.gdshaderinc"
uniform sampler2D tex_col : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2D tex_nrm : filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2D tex_orm : filter_linear_mipmap_anisotropic, repeat_disable;
uniform float wet = 0.5;
varying vec3 wpos; varying vec3 wnrm;
void vertex() { wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; wnrm = normalize(mat3(MODEL_MATRIX) * NORMAL); }
void fragment() {
	if (CAMERA_POSITION_WORLD.y < 0.0 && wpos.y < -0.015) discard;
	vec3 N = normalize(NORMAL); vec3 n = perturb(N, VERTEX, UV, unpack_n(texture(tex_nrm, UV), 1.0)); NORMAL = n;
	ALBEDO = texture(tex_col, UV).rgb * mix(0.80, 0.62, wet); ROUGHNESS = clamp(texture(tex_orm, UV).g * mix(1.0, 0.55, wet), 0.08, 1.0); SPECULAR = 0.5;
	vec3 Wn = normalize((INV_VIEW_MATRIX * vec4(n, 0.0)).xyz); vec3 V = normalize((INV_VIEW_MATRIX * vec4(VIEW, 0.0)).xyz);
	IRRADIANCE = vec4(gi_volume(wpos, Wn), 1.0); RADIANCE = vec4(gi_volume(wpos, reflect(-V, Wn)), 1.0);
}
